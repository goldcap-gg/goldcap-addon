local helper = {}

-- WoW globals that pure-ish modules may touch at load time
_G.time = _G.time or os.time
-- WoW runs Lua 5.1, where `unpack` is a global. Newer runners moved it to table.unpack, so
-- provide it here rather than making the client's runtime carry a shim for the test bed.
_G.unpack = _G.unpack or rawget(table, "unpack")
-- The client's securecallfunction runs `fn` without letting it taint the caller; there is no
-- taint here, so it is a plain call. Errors propagate rather than going to an error handler, so
-- a spec sees them. spec/forever_taint_flow_spec.lua swaps in its own model and puts this back.
function helper.securecallfunction(fn, ...)
  return fn(...)
end
_G.securecallfunction = _G.securecallfunction or helper.securecallfunction

-- Every UI file reads the design tokens (UI/Kit/Tokens.lua), which both TOCs load before any other
-- UI file. A spec that builds its own GC and loads a UI file with loadfile gets the same: the
-- tokens are put on that GC first, unless it already has them.
-- The libraries (GoldCap/Libs) are left out of a spec that loads a whole TOC: they need a client with
-- a minimap, which such a spec does not build. helper.loadLibs loads them for the one that does.
local realLoadfile = loadfile
-- luacheck: push ignore 122 -- deliberately replacing loadfile itself; the wrapper is this block's job.
function loadfile(path, ...)
  if type(path) == "string" and path:match("^GoldCap/Libs/") then return function() end end
  local chunk, err = realLoadfile(path, ...)
  if chunk and type(path) == "string" and path:match("^GoldCap/UI/") and not path:match("^GoldCap/UI/Kit/Tokens%.lua$") then
    local inner = chunk
    chunk = function(name, GC, ...)
      if type(GC) == "table" and not (type(GC.Kit) == "table" and GC.Kit.Tokens) then
        assert(realLoadfile("GoldCap/UI/Kit/Tokens.lua"))(name, GC)
      end
      return inner(name, GC, ...)
    end
  end
  return chunk, err
end
-- luacheck: pop

--- UI/Kit/*.lua, in the order both TOCs load them, right before UI/Theme.lua
--- (spec/kit_structure_spec.lua holds the TOCs to this list). Theme.lua builds on them.
helper.KIT_FILES = { "UI/Kit/Tokens.lua", "UI/Kit/Skins.lua", "UI/Kit/Icons.lua", "UI/Kit/Fonts.lua", "UI/Kit/Textures.lua", "UI/Kit/Card.lua", "UI/Kit/Button.lua", "UI/Kit/Chip.lua",
  "UI/Kit/Parts.lua" }
--- Services/Sell/*.lua, in the order both TOCs load them: one block after Core/QuoteCache.lua and
--- before the first UI file (spec/sell_services_structure_spec.lua holds the TOCs to this list).
helper.SELL_FILES = { "Services/Sell/State.lua", "Services/Sell/Quotes.lua", "Services/Sell/Bags.lua", "Services/Sell/Compose.lua",
  "Services/Sell/Owned.lua", "Services/Sell/Walk.lua", "Services/Sell/Post.lua", "Services/Sell/Cancel.lua",
  "Services/Sell/Session.lua" }

--- The Sell tab's view, in the order both TOCs load it: one block right after UI/SellViewModel.lua
--- and before UI/SoldFrame.lua (spec/sell_ui_structure_spec.lua holds the TOCs to this list).
helper.SELL_UI_FILES = { "UI/Sell/Frame.lua", "UI/Sell/Book.lua", "UI/Sell/Row.lua", "UI/Sell/Look.lua", "UI/Sell/Tooltips.lua", "UI/Sell/Inspector.lua", "UI/Sell/List.lua", "UI/Sell/Window.lua", "UI/Sell/Sold.lua", "UI/Sell/CostDialog.lua", "UI/Sell/Toolbar.lua", "UI/Sell/Dock.lua", "UI/Sell/PostPanel.lua", "UI/Sell/Keys.lua" }

--- Other people's libraries GoldCap ships (GoldCap/Libs), in the order both TOCs load them, before
--- any file of GoldCap's (spec/minimap_button_spec.lua holds the TOCs to this list).
helper.LIB_FILES = { "Libs/LibStub.lua", "Libs/CallbackHandler-1.0.lua", "Libs/LibDataBroker-1.1.lua",
  "Libs/LibDBIcon-1.0.lua" }

--- Loads them fresh, as the client does at login: LibStub keeps what it has in a global, so a spec
--- clears it first. They read Minimap and CreateFrame as they load: put a spec's own there before.
--- The bare names they take from the client beyond Lua's are its string and maths aliases.
function helper.loadLibs()
  _G.strmatch = _G.strmatch or string.match
  math.atan2 = math.atan2 or math.atan -- luacheck: ignore 122
  _G.LibStub = nil
  for _, path in ipairs(helper.LIB_FILES) do assert(realLoadfile("GoldCap/" .. path))("GoldCap", {}) end
  return _G.LibStub
end

-- An amount in the Sell view's own coins (GC.Sell._FormatAmount), written the short way a spec
-- reads best: helper.money("1g90s") is "1[gold] 90[silver]", helper.money("2450g") is
-- "2,450[gold]", with the client's coin icons and the spec suite's comma grouping.
-- What a label reads with its colour escapes taken out: a heading's count is lit gold
-- (UI.fmt.count), and a spec about its words reads past the colour.
function helper.plain(text)
  return (tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- What one of SELL's two deck tabs says: its name, its count and, on MY LOTS, what has sold.
function helper.deck(button)
  local chip = button.chip
  local sold = chip and chip:IsShown() and " · " .. helper.plain(chip.text.text) or ""
  return helper.plain(button.label) .. " " .. helper.plain(button.count.text) .. sold
end

function helper.money(short)
  local gold, silver = short:match("^(%d+)g(%d*)s?$")
  assert(gold, "helper.money takes \"<gold>g\" or \"<gold>g<silver>s\", got " .. tostring(short))
  local grouped, found = gold, 1
  while found > 0 do grouped, found = grouped:gsub("^(%d+)(%d%d%d)", "%1,%2") end
  local text = grouped .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t"
  if silver ~= "" and tonumber(silver) > 0 then
    text = text .. " " .. tonumber(silver) .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
  end
  return text
end

function helper.loadModule(relPath, GC)
  GC = GC or {}
  -- Locale/Core.lua is the second entry in the TOC, so in the real client GC.L exists before
  -- any other file runs. Mirror that here instead of making every spec that loads a UI file
  -- remember to load it: a spec's job is the module under test, not the load order.
  if relPath ~= "Locale/Core.lua" and GC.L == nil then
    local localeChunk = assert(loadfile("GoldCap/Locale/Core.lua"))
    localeChunk("GoldCap", GC)
  end
  -- Core/Util.lua loads before every other file of GoldCap's in both TOCs (after the locale), and
  -- modules take its helpers at load (GC.Util.Ask). Same reasoning as the locale above. A spec that
  -- brought its own GC.Util keeps it.
  if relPath ~= "Core/Util.lua" and relPath ~= "Locale/Core.lua" and GC.Util == nil then
    local utilChunk = assert(loadfile("GoldCap/Core/Util.lua"))
    utilChunk("GoldCap", GC)
  end
  -- Core/Game.lua loads right after Util in both TOCs, and the realm name every module reads
  -- comes through it (GC.Game.RealmName). Same reasoning as the locale above.
  if relPath ~= "Core/Game.lua" and relPath ~= "Core/Util.lua" and relPath ~= "Locale/Core.lua"
      and GC.Game == nil then
    local gameChunk = assert(loadfile("GoldCap/Core/Game.lua"))
    gameChunk("GoldCap", GC)
  end
  -- Core/PurchaseCall.lua loads before every UI file in both TOCs; the purchase clicks in
  -- UI/SniperFrame.lua and UI/BuyFrame.lua go through it. Same reasoning as the locale above.
  if relPath:match("^UI/") and GC.PurchaseCall == nil then
    local callChunk = assert(loadfile("GoldCap/Core/PurchaseCall.lua"))
    callChunk("GoldCap", GC)
  end
  -- UI/Theme.lua builds on the kit, which loads right before it in both TOCs, and draws its
  -- headings and labels through Core/Util.lua's ClientText, which loads long before it. Same
  -- reasoning as the locale above: a spec loading Theme gets what the client would already have
  -- loaded. A spec that brought its own GC.Util keeps it.
  if relPath == "UI/Theme.lua" and GC.Kit == nil then
    if GC.Util == nil then
      local utilChunk = assert(loadfile("GoldCap/Core/Util.lua"))
      utilChunk("GoldCap", GC)
    end
    for _, kit in ipairs(helper.KIT_FILES) do
      local kitChunk = assert(loadfile("GoldCap/" .. kit))
      kitChunk("GoldCap", GC)
    end
  end
  local chunk, err = loadfile("GoldCap/" .. relPath)
  assert(chunk, err)
  chunk("GoldCap", GC)
  return GC
end

--- Every locale file that ships. Spelled out rather than globbed: the list IS the contract,
--- so adding a language without listing it here is a visible omission, and the specs stay
--- independent of the shell. Codes are added as their files land.
helper.LOCALE_CODES = { "deDE", "enUS", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU", "ukUA", "zhCN", "zhTW" }

function helper.localeCodes()
  return helper.LOCALE_CODES
end

local function readFile(path)
  local file = assert(io.open(path, "rb"))
  local text = file:read("*a")
  file:close()
  return text
end

--- The Sell tab as the client loads it: its services, then its view (helper.SELL_UI_FILES). Every
--- spec that drives the tab loads it through here, so a file either half gains is loaded everywhere.
function helper.loadSell(GC)
  GC = GC or {}
  for _, path in ipairs(helper.SELL_FILES) do helper.loadModule(path, GC) end
  for _, path in ipairs(helper.SELL_UI_FILES) do helper.loadModule(path, GC) end
  return GC
end

--- The Sell tab's source as one text, in load order: its services, then its view. For a spec that
--- checks the tab holds a piece of logic wherever that logic lives.
function helper.sellSource()
  local parts = {}
  for _, path in ipairs(helper.SELL_FILES) do parts[#parts + 1] = readFile("GoldCap/" .. path) end
  for _, path in ipairs(helper.SELL_UI_FILES) do parts[#parts + 1] = readFile("GoldCap/" .. path) end
  return table.concat(parts, "\n")
end

--- Whether a texture path the addon draws is shipped: a path under GC.Kit.MEDIA (`media`) is true only
--- when its file is in GoldCap/Media (a path without an extension is a .tga or .blp, as the client
--- reads it); any other path is the client's own art and answers nil.
function helper.shipsMedia(file, media)
  if type(file) ~= "string" or file:sub(1, #media) ~= media then return nil end
  local rel = "GoldCap/Media/" .. file:sub(#media + 1):gsub("\\", "/")
  local candidates = rel:find("%.%w+$") and { rel } or { rel .. ".tga", rel .. ".blp" }
  for _, path in ipairs(candidates) do
    local handle = io.open(path, "rb")
    if handle then handle:close() return true end
  end
  return false
end

--- A top-level function's text, from its `header` line to the `end` that closes it at column 0.
function helper.functionBody(text, header)
  local start = assert(text:find(header, 1, true), "missing " .. header)
  local stop = assert(text:find("\nend\n", start, true), "no column-0 end after " .. header)
  return text:sub(start, stop + 4)
end

return helper
