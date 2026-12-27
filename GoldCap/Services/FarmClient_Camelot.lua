local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc): reads the client for the farm session
-- (Core/ForeverFarm.lua) and the loot card (UI/LootCard_Camelot.lua), on an event frame of its
-- own, so retail registers nothing new. Every read is guarded; no protected call.
--
-- What reached the bags, not what dropped: the window is read at LOOT_READY (and LOOT_OPENED fills
-- in a slot that read missed), and a slot is credited once, at its LOOT_SLOT_CLEARED: coin from the
-- coin slot's sources, an item with the quantity the window showed. A locked slot (someone else's,
-- or a roll) and a quest item are not credited. The read is kept until the next window opens, in
-- case a clear arrives after LOOT_CLOSED; a clear no read held counts in the session's `miss`.
-- Blizzard's own loot window (forever branch, Blizzard_UIPanels_Game/Mainline/LootFrame.lua) reads
-- the same calls and hides a slot on the same event. The client's order of these events and
-- whether a group's split coin reads as the whole is not measured yet: the in-game check asks.
--
-- The clock: each loot, and a look every POLL_SECONDS whether the player moves (IsPlayerMoving),
-- fights (UnitAffectingCombat) or casts (UnitCastingInfo, UnitChannelInfo). Standing still counts
-- for half a minute, then the clock stands (Farm.C.STILL_SECONDS).
--
-- What was looted and where: the window's sources as the loot recorder counts them
-- (GC.ForeverLoot.Fresh), at the player's place on the zone's map. C_Map.GetPlayerMapPosition is in
-- Blizzard's own Forever source (build 71346: their world map, flight map and minimap ask the same);
-- what it answers an addon in the game is not measured.
GC.FarmClient = GC.FarmClient or {}
local FC = GC.FarmClient
local Farm = GC.ForeverFarm
local ask = GC.Util.Ask

local function plain(v)
  local secret = _G.issecretvalue
  if v == nil or type(secret) ~= "function" then return v end
  local ok, yes = pcall(secret, v)
  if ok and not yes then return v end
  return nil
end

local function settings() return GC.db and GC.db.settings and GC.db.settings.sniper or nil end

-- The character's farm record; nil away from WoW: Forever or before the client names the character.
function FC.Record()
  local p = GC.ForeverScan and GC.ForeverScan.Prefs and GC.ForeverScan.Prefs() or nil
  if not p then return nil end
  return Farm.Record(p, plain(ask(_G.UnitGUID, "player")))
end

-- An item's vendor price and AH value a unit, as the tooltip reads them.
function FC.Price(itemID)
  local vendor = GC.ForeverValue and GC.ForeverValue.VendorUnit(itemID) or nil
  local value = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(itemID) or nil
  return vendor, type(value) == "table" and value.mv or nil
end

-- The zone the player stands in: the uiMapID, a cave's or a building's (Enum.UIMapType Micro 5)
-- the zone around it.
function FC.Zone()
  local map = _G.C_Map
  if type(map) ~= "table" then return nil end
  local id = tonumber(plain(ask(map.GetBestMapForUnit, "player")))
  for _ = 1, 3 do
    local info = id and ask(map.GetMapInfo, id)
    if not (type(info) == "table" and info.mapType == 5 and (info.parentMapID or 0) > 0) then break end
    id = info.parentMapID
  end
  return id
end

-- Where the player stands on the zone's map: its uiMapID, x and y (0 to 1). nil when the client does
-- not say (an instance) or hands a secret.
function FC.Spot()
  local ok, map, x, y = pcall(function()
    local id = FC.Zone()
    local pos = id and plain(_G.C_Map.GetPlayerMapPosition(id, "player"))
    if not pos then return nil end
    return id, pos:GetXY()
  end)
  if not ok then return nil end
  x, y = plain(x), plain(y)
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  return map, x, y
end

-- The gathering professions by skill line: the profession's own, and its first tier's, whichever the
-- client answers with (SkillLine, build 71619).
local GATHERING = { [186] = "mining", [2946] = "mining", [182] = "herbalism", [2944] = "herbalism" }

-- { mining = 150, herbalism = 80 }, what the player can gather with now: the skill and what a race, a
-- tool or an enchant adds to it. Only the professions they know; nil for neither. The client's own
-- profession book reads the same two calls (Blizzard_ProfessionsBook/Camelot).
local function gathering()
  if type(_G.GetProfessions) ~= "function" or type(_G.GetProfessionInfo) ~= "function" then return nil end
  local ok, first, second = pcall(_G.GetProfessions)
  if not ok then return nil end
  local sk = {}
  for _, index in pairs({ plain(first), plain(second) }) do
    local read, _, _, rank, _, _, _, line, bonus = pcall(_G.GetProfessionInfo, index)
    rank, line, bonus = plain(rank), plain(line), plain(bonus)
    local name = read and type(line) == "number" and GATHERING[line]
    if name and type(rank) == "number" and rank > 0 then
      sk[name] = rank + (type(bonus) == "number" and bonus or 0)
    end
  end
  return next(sk) and sk or nil
end

-- Who loots and where, for the session (Core/ForeverFarm.lua's stamp). GetNumGroupMembers counts the
-- player, and is 0 alone.
function FC.Who()
  local lvl, class = plain(ask(_G.UnitLevel, "player")), plain(ask(_G.UnitClassBase, "player"))
  local members = plain(ask(_G.GetNumGroupMembers))
  return {
    lvl = (type(lvl) == "number" and lvl > 0) and lvl or nil,
    class = (type(class) == "string" and class ~= "") and class or nil,
    sk = gathering(),
    party = type(members) == "number" and math.max(1, members) or nil,
    inst = GC.ForeverLootNames and (GC.ForeverLootNames.Instance()) or nil,
  }
end

-- Sharing sessions with goldcap.gg: nil until the player was told, then true or false.
function FC.Share() return Farm.Share(GC.ForeverScan.Prefs()) end
function FC.SetShare(on)
  Farm.SetShare(GC.ForeverScan.Prefs(), on)
  if GC.Farm and GC.Farm.RefreshIfShown then pcall(GC.Farm.RefreshIfShown) end
end

-- At login: says once what is shared and how to stop it, and only then turns it on. Not at the login
-- the loot recorder's own first line is printed (`lootIntro`), and not while the player keeps the
-- recorder off. What the player turned off stays off.
local held = false
function FC.MaybeShareIntro(lootIntro)
  held = held or lootIntro == true
  local p = GC.ForeverScan and GC.ForeverScan.Prefs()
  if held or not p or p.lootOff or Farm.Share(p) ~= nil then return false end
  GC.Print(Farm.ShareLine())
  FC.SetShare(true)
  return true
end

-- Enum.ItemBind: on pickup, quest, and the account bindings: none go to the auction house.
local BOUND = { [1] = true, [4] = true, [7] = true, [8] = true, [9] = true }
local function bound(itemID)
  local item = _G.C_Item
  if type(item) ~= "table" or type(item.GetItemInfo) ~= "function" then return false end
  local ok, bindType = pcall(function() return select(14, item.GetItemInfo(itemID)) end)
  return ok and BOUND[plain(bindType)] == true
end

local window = { open = false, slots = {}, credited = {} }
FC._window = window

-- The Sold tab's farm card, the FARM tab (UI/FarmFrame.lua) and the farm window over the game
-- (UI/FarmMini_Camelot.lua), half a second after a loot: a window of loot clears its slots in one burst.
local refreshDue = false
local function refreshSold()
  if refreshDue then return end
  refreshDue = true
  local function run()
    refreshDue = false
    if GC.Sold and GC.Sold.RefreshIfShown then pcall(GC.Sold.RefreshIfShown) end
    if GC.Farm and GC.Farm.RefreshIfShown then pcall(GC.Farm.RefreshIfShown) end
    if GC.FarmMini and GC.FarmMini.RefreshIfShown then pcall(GC.FarmMini.RefreshIfShown) end
  end
  if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(0.5, run) else run() end
end

local function read()
  local ok, w = pcall(GC.ForeverLoot.ReadWindow)
  if not ok or type(w) ~= "table" then return end
  for _, slot in ipairs(w.slots) do
    local had = window.slots[slot.slot]
    if not had or (slot.kind == "item" and not had.itemID) then window.slots[slot.slot] = slot end
  end
  return w
end

local seenMarks = { list = {}, set = {} } -- the farm session's own, apart from the recorder's

local function countSources(s, w)
  local fresh = GC.ForeverLoot.Fresh(w, { spell = GC.ForeverLoot.WindowSpell() }, seenMarks)
  if #fresh > 0 then Farm.Sources(s, fresh, FC.Spot()) end
end

-- LOOT_READY and LOOT_OPENED: the first of a window starts or carries on the session.
function FC.OnLootOpen(now)
  local r = FC.Record()
  if not r then return end
  if not window.open then
    window.open, window.slots, window.credited = true, {}, {}
    Farm.Loot(r, now or time(), FC.Zone(), FC.Price, FC.Who())
    refreshSold()
  end
  local w = read()
  -- Under pcall: the kinds and the spots must not cost the window its coin and items.
  pcall(countSources, r.cur, w)
end

function FC.OnLootClosed() window.open = false end

-- LOOT_SLOT_CLEARED: what the slot held reached the player.
function FC.OnSlotCleared(slot, now)
  local r = FC.Record()
  local s = r and Farm.Current(r, now or time(), FC.Price)
  if not s or type(slot) ~= "number" or window.credited[slot] then return end
  window.credited[slot] = true
  local e = window.slots[slot]
  if not e then return end
  if e.kind == "money" then
    Farm.Coin(s, e.copper)
  elseif e.kind == "item" and type(e.itemID) == "number" and not e.quest and not e.locked then
    local units = (type(e.quantity) == "number" and e.quantity > 0) and e.quantity or 1
    local isBound = bound(e.itemID)
    Farm.Receive(s, e.itemID, units, e.quality, isBound)
    local cfg = settings()
    if Farm.CardOn(cfg) and GC.LootCard then
      local vendorUnit, mv = FC.Price(e.itemID)
      local worth = Farm.Worth(units, vendorUnit, mv, isBound)
      if Farm.Notable(worth, e.quality, Farm.CardMin(cfg)) then
        worth.id, worth.link, worth.texture, worth.quality = e.itemID, e.link, e.texture, e.quality
        -- Under pcall: a card that fails to draw must not stop the loot being counted.
        pcall(GC.LootCard.Push, worth)
      end
    end
  end
  refreshSold()
end

local function busy()
  local function yes(fn, unit)
    return type(fn) == "function" and plain(ask(fn, unit)) and true or false
  end
  return yes(_G.IsPlayerMoving) or yes(_G.UnitAffectingCombat, "player") or yes(_G.UnitCastingInfo, "player")
    or yes(_G.UnitChannelInfo, "player")
end

-- The look every POLL_SECONDS: the clock runs on while the player is at it.
function FC.OnPoll(now)
  local r = FC.Record()
  if not (r and r.cur) or not busy() then return end
  Farm.Activity(r, type(now) == "number" and now or time(), FC.Zone(), FC.Price)
end

-- PLAYER_ENTERING_WORLD: a login (not a reload) ends the session the logout left open, and the farm
-- window comes up if the player keeps it on.
function FC.OnEnteringWorld(isInitialLogin)
  local r = FC.Record()
  if r and isInitialLogin == true then Farm.Close(r, FC.Price) end
  if GC.FarmMini and GC.FarmMini.Apply then pcall(GC.FarmMini.Apply) end
  if not FC._ticker and _G.C_Timer and _G.C_Timer.NewTicker then
    FC._ticker = _G.C_Timer.NewTicker(Farm.C.POLL_SECONDS, function() FC.OnPoll() end)
  end
end

local function itemName(id)
  local item = _G.C_Item
  local ok, _, link = pcall(function() return item.GetItemInfo(id) end)
  link = ok and plain(link) or nil
  if type(link) == "string" then return link end
  return GC.Util.ItemName(id) or GC.L["Item %d"]:format(id)
end

local function zoneName(map)
  local info = _G.C_Map and ask(_G.C_Map.GetMapInfo, map)
  return type(info) == "table" and type(info.name) == "string" and info.name ~= "" and info.name or nil
end
FC.NAMES = { item = itemName, zone = zoneName }

-- The figures the Sold tab shows: the open session (its time as of now), else the last one; nil
-- before any.
function FC.Totals(now)
  now = now or time()
  local r = FC.Record()
  local s = r and Farm.Latest(r, now, FC.Price)
  return s and Farm.Totals(s, FC.Price, Farm.Basis(settings()), now) or nil
end

-- What the FARM tab shows (Core/FarmView.lua): nil away from WoW: Forever.
function FC.View(now)
  local r = FC.Record()
  if not r then return nil end
  local vm = GC.FarmView.Build(r, now or time(), FC.Price, settings(), FC.Zone())
  vm.share = FC.Share() == true
  return vm
end

-- Free slots in the plain bags, the backpack and bags 1 to NUM_BAG_SLOTS: a bag of another family
-- (a quiver, an ammo pouch, a soul or herb bag) takes no ordinary loot. nil when the client answers
-- for none of them.
function FC.FreeSlots()
  local container = _G.C_Container
  if type(container) ~= "table" or type(container.GetContainerNumFreeSlots) ~= "function" then return nil end
  local free, answered = 0, false
  for bag = 0, tonumber(_G.NUM_BAG_SLOTS) or 4 do
    local ok, n, family = pcall(container.GetContainerNumFreeSlots, bag)
    n, family = ok and plain(n) or nil, ok and plain(family) or nil
    if type(n) == "number" then
      answered = true
      if family == nil or family == 0 then free = free + n end
    end
  end
  return answered and free or nil
end

-- What the farm window over the game shows (Core/FarmView.lua's Mini), with the free bag slots; nil
-- away from WoW: Forever or before the client names the character.
function FC.Mini(now)
  local r = FC.Record()
  if not r then return nil end
  local m = GC.FarmView.Mini(r, now or time(), FC.Price, settings())
  m.bags = FC.FreeSlots()
  return m
end

-- /gc farm reset and the FARM tab's New session: the open session ends, and the next loot starts
-- another.
function FC.Reset()
  local r = FC.Record()
  if not r then return false end
  Farm.Close(r, FC.Price)
  refreshSold()
  return true
end

-- /gc farm [reset | mini]: the GoldCap window on its FARM tab; mini shows or hides the farm window over
-- the game. A line in chat only when the window cannot open there.
function FC.Slash(rest)
  if not FC.Record() then return end
  local word = (type(rest) == "string" and rest or ""):lower():match("^%s*(.-)%s*$")
  if word == "mini" then
    if GC.FarmMini and GC.FarmMini.Toggle then GC.FarmMini.Toggle() end
    return
  end
  if word == "reset" then
    FC.Reset()
    GC.Print(GC.L["The next loot starts a new farm session."])
    return
  end
  if GC.Farm and GC.Farm.Open and GC.Farm.Open() then return end
  local t = FC.Totals()
  GC.Print(t and Farm.Lines(t, FC.NAMES, GC.Util.CoinText)[1] or GC.L["No farm session yet: your next loot starts one."])
end

GC.slashHandlers = GC.slashHandlers or {}
GC.slashHandlers.farm = function(rest) FC.Slash(rest) end

if type(CreateFrame) == "function" then
  local events = CreateFrame("Frame")
  for _, event in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED", "PLAYER_ENTERING_WORLD",
      "BAG_UPDATE_DELAYED" }) do
    pcall(events.RegisterEvent, events, event)
  end
  events:SetScript("OnEvent", function(_, event, ...)
    if event == "LOOT_READY" or event == "LOOT_OPENED" then
      pcall(FC.OnLootOpen)
    elseif event == "LOOT_SLOT_CLEARED" then
      pcall(FC.OnSlotCleared, (...))
    elseif event == "LOOT_CLOSED" then
      FC.OnLootClosed()
    elseif event == "PLAYER_ENTERING_WORLD" then
      pcall(FC.OnEnteringWorld, (...))
    elseif event == "BAG_UPDATE_DELAYED" then
      -- The bags' free slots, on the farm window if it is up.
      if GC.FarmMini and GC.FarmMini.RefreshIfShown then pcall(GC.FarmMini.RefreshIfShown) end
    end
  end)
  FC._events = events
end
