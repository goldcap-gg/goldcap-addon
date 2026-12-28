local helper = require("spec.spec_helper")
local Font = require("spec.support.font_metrics")

-- The Sell tab's action column is 86px wide and its button is sized to the pixel: UI/Sell/Row.lua
-- comments the choice as "the largest width that still leaves >=2px clearance" for "Cancel lot?".
-- Nothing checked that once. English is the only language whose action labels were ever short
-- enough, so eight locales shipped labels that drew straight across the price columns to the left
-- of the button -- "Set cost" as "Задати собівартість". Theme.Button now bounds its FontString to
-- the button's own edges (spec/theme_button_contract_spec.lua), so the damage is contained to a
-- clipped label; this spec is the other half, keeping the label short enough not to clip.
--
-- The fixed-width row buttons are measured in the faces that draw them, from the shipped files
-- (spec/support/font_metrics.lua): a skin's heading face at its size, a display face at 11 at
-- least, and, where a label runs wider than its button in that, Fira Sans Condensed Bold at 10,
-- the face and size goldcap draws it in (Theme.Button and Theme.FitHeading,
-- spec/skins_button_fit_spec.lua). Korean and Chinese draw in the client's own face, which is not on
-- disk here, so they keep a character budget, one Han or Hangul glyph about two Latin ones.
describe("row button labels fit the button", function()
  local MEDIA = "GoldCap/Media/"
  local FIRA = "FiraSansCondensed-Bold.ttf"
  local faces = {}
  local function face(file)
    if not faces[file] then faces[file] = Font.load(MEDIA .. file) end
    return faces[file]
  end

  -- Each fixed-width row button, its room in px and the labels its code can put on it, drawn as
  -- written and in capitals (the Sell row's position and cancel buttons and the Deals button draw
  -- capitals):
  --   row.action:SetSize(86, 18)          -- UI/Sell/Row.lua, showRowAction
  --   COLUMNS { key = "buy", w = 64 }     -- UI/SniperFrame.lua, setRowDeal
  -- A button that is posting shares its width with the client's spinner (Theme.Button's SetBusy: a
  -- 12px ring 2px in from the edge, the label 1px after it), so its label has 15px less:
  --   row.action (86px)                    -- the row's Post while its post is out
  --   queueButton:SetSize(136, 26)         -- the dock's POST while a post is out
  -- `budget` is the character budget Korean and Chinese keep (7.8px a character at 1.3).
  local ROW_BUTTONS = {
    { what = "the 86px Sell action button", width = 86, room = 86, budget = 11,
      keys = { "Set cost", "Post", "Cancel lot", "Cancel lot?", "Remove", "Remove?", "Confirm", "Pricing…" } },
    { what = "the 64px Deals buy button", width = 64, room = 64, budget = 8, keys = { "Buy", "Check", "Avoid" } },
    { what = "the 86px Sell action button beside its spinner", width = 86, room = 86 - 15, busy = true,
      budget = 9, keys = { "Posting…" } },
    { what = "the 136px dock POST button beside its spinner", width = 136, room = 136 - 15, busy = true,
      budget = 15, keys = { "POSTING…" } },
  }
  local SCALE = 1.3

  -- Theme.Button as the client builds it, in skin `id` at SCALE, its FontStrings measured in the face
  -- each was given (W.FACE_WIDTH). `measure(width, busy, shown)` answers how wide `shown` draws on a
  -- row button `width` wide, posting when `busy`. Classic draws in the client's own face, which is
  -- not on disk, so it is measured only through the Fira it falls back to.
  local W = require("spec.support.wow_frames")
  local function inSkin(id, code, run)
    local restore = W.install()
    W.FACE_WIDTH = function(path, text, size) return face(tostring(path):match("[^\\]+$")):width(text, size) end
    _G.UIParent = { CreateFontString = function() return { SetFont = function() return true end } end }
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    local ok, err = pcall(function()
      local GC = helper.loadModule("Core/Util.lua")
      helper.loadModule("UI/Theme.lua", GC)
      GC.Theme.RefreshFonts(code)
      GC.Kit.Skins.Apply(id)
      GC.Theme.SetScale(SCALE)
      _G.CreateFrame = function(kind, name, parent, template)
        if template == "SpinnerTemplate" then return W.CreateFrame("Frame", name, parent) end
        return W.CreateFrame(kind, name, parent)
      end
      run(function(width, busy, shown)
        local button = GC.Theme.Button(W.CreateFrame("Frame"), "ghost", "badge")
        button:SetSize(width, 18)
        if busy then button:SetBusy(true) end
        button:SetLabel(shown)
        return button.text:GetUnboundedStringWidth()
      end)
    end)
    W.FACE_WIDTH, _G.UIParent, _G.CreateColor = nil, nil, nil
    restore()
    assert(ok, err)
  end

  local upper = helper.loadModule("Core/Util.lua").Util.Upper
  local CJK = { koKR = true, zhCN = true, zhTW = true }

  -- Codepoints, not bytes: string.len on UTF-8 counts bytes, so "Витрати" would score 14 and
  -- every Cyrillic locale would fail on encoding alone. Full-width CJK/Hangul counts double,
  -- because one of those glyphs is about two Latin characters wide.
  local function displayWidth(text)
    local width, i = 0, 1
    while i <= #text do
      local byte = text:byte(i)
      local size = (byte < 0x80 and 1) or (byte < 0xE0 and 2) or (byte < 0xF0 and 3) or 4
      local code = byte
      if size == 2 then code = (byte - 0xC0) * 64 + (text:byte(i + 1) - 0x80)
      elseif size == 3 then
        code = (byte - 0xE0) * 4096 + (text:byte(i + 1) - 0x80) * 64 + (text:byte(i + 2) - 0x80)
      end
      local wide = (code >= 0x1100 and code <= 0x11FF) or (code >= 0x2E80 and code <= 0x9FFF)
        or (code >= 0xAC00 and code <= 0xD7AF) or (code >= 0xFF00 and code <= 0xFF60)
      width = width + (wide and 2 or 1)
      i = i + size
    end
    return width
  end

  it("measures with a check that can fail: the mono budget's own case reads too wide for 64px", function()
    assert.is_true(face(FIRA):width("CANCEL LOT?", 10 * SCALE) > 64)
    assert.is_true(face(FIRA):width("CANCEL LOT?", 10 * SCALE) <= 86)
  end)

  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps every %s row-button label inside its button at %.1f, in every skin"):format(code, SCALE), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      -- The locale TABLE, not GC.L: GC.L's metatable falls back to the key, so reading a
      -- translation through it silently measures the English string for every language that
      -- happens to be missing the key -- which is how the first draft of this spec passed
      -- against all twelve locales while measuring nothing.
      local translations = GC.Locales[code]
      assert.is_truthy(translations, code .. " registered no locale table")
      local function each(fn)
        for _, button in ipairs(ROW_BUTTONS) do
          local seen = 0
          for _, key in ipairs(button.keys) do
            local label = translations[key]
            if label then
              seen = seen + 1
              for _, shown in ipairs({ label, upper(label) }) do fn(button, shown) end
            end
          end
          -- Every locale carries every one of these; a locale that suddenly measures none has
          -- been renamed or gutted, and a spec that quietly checks nothing is worse than none.
          assert.equal(#button.keys, seen, code .. " is missing labels for " .. button.what)
        end
      end
      if CJK[code] then
        each(function(button, shown)
          assert.is_true(displayWidth(shown) <= button.budget, ("%s: %q is %d wide, over the %d %s holds"):format(
            code, shown, displayWidth(shown), button.budget, button.what))
        end)
        return
      end
      -- In Fira, the face every skin falls back to.
      each(function(button, shown)
        local fira = face(FIRA):width(shown, 10 * SCALE)
        assert.is_true(fira <= button.room, ("%s: %q is %.1fpx in Fira, over the %dpx of %s"):format(
          code, shown, fira, button.room, button.what))
      end)
      -- In each skin: drawn in its own face where it fits there, else in Fira.
      for _, id in ipairs({ "goldcap", "forever", "pixel", "parchment", "horde", "alliance", "midnight", "leather" }) do
        inSkin(id, code, function(measure)
          each(function(button, shown)
            local drawn = measure(button.width, button.busy, shown)
            assert.is_true(drawn <= button.room, ("%s %s: %q is %.1fpx in %s"):format(
              id, code, shown, drawn, button.what))
          end)
        end)
      end
    end)
  end

  -- The cases the skins brought (final review C1): too wide for their button in Horde's and
  -- Leather's faces at the largest scale, so Theme.Button draws them in Fira, where they fit.
  it("needs Fira for Russian Подтвердить and ПРОВЕРКА at 1.3 under horde and leather, and they fit", function()
    local GC = helper.loadModule("Locale/Core.lua")
    helper.loadModule("Locale/ruRU.lua", GC)
    local ru = GC.Locales.ruRU
    for _, file in ipairs({ "RuslanDisplay-Regular.ttf", "OldStandard-Bold.ttf" }) do
      for _, case in ipairs({ { upper(ru["Confirm"]), 86 }, { upper(ru["Check"]), 64 } }) do
        assert.is_true(face(file):width(case[1], 11 * SCALE) > case[2], file .. " " .. case[1])
        assert.is_true(face(FIRA):width(case[1], 10 * SCALE) <= case[2], case[1])
      end
    end
  end)

  -- The labels whose room is not one fixed button: budgets for the room they leave others, at the
  -- mono metric (7.8px a character at 1.3).
  local BUTTONS = {
    -- UI/BuyFrame.lua's dock button (BUY 2.0) is as wide as its label in the player's language
    -- (fitButton, measured by the client), so nothing here can clip it. What this pins is that the
    -- label stays short enough to leave the dock's own two lines their room beside it: 25 at 1.3,
    -- the plan's 200px. The countdown is on the dock's second line, never on the button.
    { what = "the BUY dock button", budget = 25,
      keys = { "CONFIRM", "waiting...", "buying...", "confirming...", "BUY %d", "set a cap first",
        "not enough gold" } },
    -- A gear line's press (BUY 2.0 week 2): the words before the lot's price.
    { what = "the BUY dock button's lot, before its price", budget = 17, strip = "%%s",
      keys = { "BUY ONE · %s" } },
    -- Its raise: the words before the price, which is up to about eight characters of its own.
    { what = "the BUY dock button's raise, before its price", budget = 17, strip = "%%s",
      keys = { "RAISE CAP TO %s", "SET CAP TO %s" } },
    { what = "the BUY dock's second button", budget = 12, keys = { "Cancel", "Skip" } },
    -- UI/BuyVendorPanel.lua: the vendor panel's button is as wide as its label, up to the 200px the
    -- panel's column leaves it -- 25 at 1.3 -- and the price takes about eight of those.
    { what = "the vendor panel's button, before its price", budget = 17, strip = "%%s",
      keys = { "BUY · %s", "BUY %d · %s" } },
    -- UI/SniperFrame.lua: WIN.FOREVER_TIER_W (112) less the TierMark's 6px dot and 5px gap leaves 101px
    -- of mono-10 bold at 1.3 (7.8px a character) -- 12. Owner, beta 2026-09-30: "Ниже цены торговца"
    -- read "Ниже це..." in the 80px column.
    { what = "the WoW: Forever verdict cell", budget = 12,
      keys = { "Below vendor", "Under market" } },
    -- WoW: Forever's duration buttons (UI/SellPace_Camelot.lua) are fitted to the widest of the
    -- three by the client; this pins that the hour label stays short, so the row of three and its
    -- head still fit the item column: "24 Std." is 7 wide.
    { what = "the Forever duration buttons", budget = 7, keys = { "%d h" } },
  }

  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps every %s dock and verdict label inside its budget"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local translations = GC.Locales[code]
      assert.is_truthy(translations, code .. " registered no locale table")
      for _, button in ipairs(BUTTONS) do
        local seen = 0
        for _, key in ipairs(button.keys) do
          local label = translations[key]
          if label and button.strip then label = label:gsub(button.strip, "") end
          if label then
            seen = seen + 1
            assert.is_true(displayWidth(label) <= button.budget,
              ("%s: %q is %d wide, over the %d %s holds"):format(
                code, label, displayWidth(label), button.budget, button.what))
          end
        end
        assert.equal(#button.keys, seen, code .. " is missing labels for " .. button.what)
      end
    end)
  end

  -- THE BOOK's marker note runs from the bar's start to the count's right edge: ~210px at mono-10,
  -- 7.8px a character at Theme.Scale() 1.3 -- 26 characters, the number included. The words
  -- "your price · … units ahead of you" were 36 in English and cut the NUMBER in Russian and
  -- Ukrainian (review M1). Measured formatted, with a four-character count. The gap line is
  -- drawn in the same place: "1.1k Stück auf 93 Preise verteilt" ran 33 (final review M3).
  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps every %s marker note inside THE BOOK's line, the number first"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local translations = GC.Locales[code]
      for _, key in ipairs({ "%s ahead", "%s+ ahead", "first in line", "tied with %s", "%s units in %d prices" }) do
        local label = translations[key]
        assert.is_truthy(label, code .. " is missing " .. key)
        local shown = label:gsub("%%s", "5.6k"):gsub("%%d", "93")
        assert.is_true(displayWidth(shown) <= 26, ("%s: %q is %d wide"):format(code, shown, displayWidth(shown)))
      end
    end)
  end

  -- The addon's measured monospace metric: 0.6 em a character, an em of `size` x Theme.Scale()
  -- pixels. A cell of `width` px in a mono-`size` face holds floor(width / (0.6 * size * scale)).
  local function holds(width, size, scale) return math.floor(width / (0.6 * size * scale)) end

  local source
  local function sellSource()
    if not source then source = helper.sellSource() end
    return source
  end

  -- The line under THE BOOK: 294px (the panel's 340, less its scroll gutter and edges), mono-10.
  -- Two cells on it -- what the price's place means, then "yours ×N" in the blue of your own
  -- levels, right-aligned -- and neither is ever cut: the longest of the words with the longest
  -- key, formatted with the widest figures each can carry, fit side by side at 1.0 and at 1.3
  -- (final review I1: "past the first 100 prices read (5.6k units)" plus "yours ×300" ran off the
  -- line in every Latin and Cyrillic language, and the count was the part cut).
  it("draws the line under THE BOOK in the mono-10 face both of its cells are budgeted in", function()
    assert.is_truthy(sellSource():find("row.drawerStand = Theme.Num(row, 10)", 1, true))
    assert.is_truthy(sellSource():find("row.drawerOwn = Theme.Num(row, 10)", 1, true))
  end)

  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps the %s line under THE BOOK whole, its count and yours ×N, at 1.0 and 1.3"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local translations = GC.Locales[code]
      local words = {
        { "~%dh to reach you", "23" }, { "~%dd to reach you", "99" },
        { "%s+, %d prices read", "12.3k", "100" }, { "price stands %d of %d", "8", "100" },
      }
      -- Five-character counts (load-bearing round M-4): a deep book reads "12.3k+", and a wall of
      -- your own "×12.3k". "5.6k" measured one character short of both.
      local own = assert(translations["yours ×%s"], code .. " is missing yours ×%s"):gsub("%%s", "12.3k")
      for _, entry in ipairs(words) do
        local label = assert(translations[entry[1]], code .. " is missing " .. entry[1])
        local i = 1
        local shown = label:gsub("%%[sd]", function() i = i + 1 return entry[i] end)
        for _, scale in ipairs({ 1.0, 1.3 }) do
          local width = displayWidth(shown) + 1 + displayWidth(own)
          assert.is_true(width <= holds(294, 10, scale), ("%s at %.1f: %q + %q is %d, over %d"):format(
            code, scale, shown, own, width, holds(294, 10, scale)))
        end
      end
    end)
  end

  -- "wall" at the start of its level's bar, mono-9, in a tag of WALL_TAG_W pixels (less 2 for air)
  -- when the client cannot measure it: every language's word fits at 1.3 (final review I2 --
  -- "стена" was 35px in a 28px tag).
  for _, code in ipairs(helper.localeCodes()) do
    it(("fits the %s wall word in its tag at 1.3"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local tagW = tonumber(sellSource():match("WALL_TAG_W = (%d+)"))
      local word = assert(GC.Locales[code]["wall"], code .. " is missing wall")
      assert.is_true(displayWidth(word) <= holds(tagW - 2, 9, 1.3), ("%s: %q in %dpx"):format(code, word, tagW))
    end)
  end

  -- The dock's second line beside POST: ~254px of mono-9 at the default window, 47 characters
  -- at 1.0. The late-answer notes were 54 and 68 in English and lost the "a minute" that is
  -- their point in nearly every language (final review M2).
  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps the %s late-answer notes on the dock's line"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      for _, key in ipairs({ "No answer yet, listening for a minute", "Last post may still go up. Wait a minute" }) do
        local label = assert(GC.Locales[code][key], code .. " is missing " .. key)
        assert.is_true(displayWidth(label) <= holds(254, 9, 1.0), ("%s: %q is %d wide"):format(
          code, label, displayWidth(label)))
      end
    end)
  end

  -- The check pane's facts: Theme.Label(factsBlock, 11) in a DG.FACT_LABEL_W column, one line, no
  -- wrap (UI/SniperFrame.lua, createDialog). Measured at the default scale with the mono metric:
  -- exact for the bundled mono face ukUA and ruRU labels are drawn in away from a Russian client
  -- (Theme.RefreshFonts), an upper bound for a client's own face. The yardstick is the column's
  -- own: in each language, the longest label already in it that fits. "Sales evidence" is new
  -- there and must be no longer than that, in English too, and whole words: a label cut to fit
  -- ("Надёжн.") is not a wording. Its reading (weak/fair/strong) sits in the value cell beside it,
  -- Theme.Num(factsBlock, 11) in DG.FACT_VALUE_W.
  local FACT_KEYS = { "Sellers", "Sold per day", "Sell-through", "Live ask", "Snapshot value",
    "You would pay", "You would get", "Gold tied up", "If it clears", "You pay", "Worst case back",
    "Your minimum", "Your price" }
  local sniper
  local function sniperSource()
    if not sniper then
      local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
      sniper = file:read("*a")
      file:close()
    end
    return sniper
  end

  for _, code in ipairs(helper.localeCodes()) do
    it(("fits the %s Sales evidence label and its readings in the check pane's facts"):format(code), function()
      assert.is_truthy(sniperSource():find("rowFacts.label = Theme.Label(factsBlock, 11)", 1, true))
      assert.is_truthy(sniperSource():find("rowFacts.value = Theme.Num(factsBlock, 11)", 1, true))
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local translations = GC.Locales[code]
      local budget = holds(tonumber(sniperSource():match("DG.FACT_LABEL_W = (%d+)")), 11, 1.0)
      local yardstick = 0
      for _, key in ipairs(FACT_KEYS) do
        local width = displayWidth(translations[key] or key)
        if width <= budget and width > yardstick then yardstick = width end
      end
      local label = assert(translations["Sales evidence"], code .. " is missing Sales evidence")
      assert.is_true(displayWidth(label) <= yardstick, ("%s: %q is %d wide, the column's longest fitting label %d"):format(
        code, label, displayWidth(label), yardstick))
      assert.is_nil(label:find(".", 1, true), ("%s: %q is abbreviated"):format(code, label))
      local valueBudget = holds(tonumber(sniperSource():match("DG.FACT_VALUE_W = (%d+)")), 11, 1.0)
      for _, key in ipairs({ "weak", "fair", "strong" }) do
        local word = assert(translations[key], code .. " is missing " .. key)
        assert.is_true(displayWidth(word) <= valueBudget, ("%s: %q is %d wide"):format(code, word, displayWidth(word)))
      end
    end)
  end

  -- A deal only the wallet limit refused. Its verdict cell is the tier column's TierMark, mono-10
  -- bold: 80px less the 11px its dot and gap take (COLUMNS in UI/SniperFrame.lua), the same
  -- eleven characters "SAFE +9999g" was sized to -- measured with the same four-figure amount.
  -- Its line at the top of the board is Theme.Label(10) between the ITEMS chip and the window's
  -- right gutter: at the default 720px window, 688 - 332 = 356px.
  for _, code in ipairs(helper.localeCodes()) do
    it(("fits the %s needs-gold cell and the not-enough-gold line"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local translations = GC.Locales[code]
      local needs = assert(translations["needs %s"], code .. " is missing needs %s"):gsub("%%s", "9999g")
      assert.is_true(displayWidth(needs) <= holds(69, 10, 1.0), ("%s: %q is %d wide"):format(
        code, needs, displayWidth(needs)))
      -- A bid from the list, in the same cell while it is on its way (WoW: Forever).
      local buying = assert(translations["Buying"], code .. " is missing Buying")
      assert.is_true(displayWidth(buying) <= holds(69, 10, 1.0), ("%s: %q is %d wide"):format(
        code, buying, displayWidth(buying)))
      local key = "Not enough gold on this character to buy what GoldCap finds"
      local line = assert(translations[key], code .. " is missing " .. key)
      assert.is_true(displayWidth(line) <= holds(356, 10, 1.0), ("%s: %q is %d wide"):format(
        code, line, displayWidth(line)))
    end)
  end

  -- The needs-gold pane's caption: Theme.Label(10) across the hero (DG.WIDTH less its two margins,
  -- 296px), two lines tall (DG.HERO_CAPTION_H = 26) and nothing drawn past them. Laid out word by
  -- word as the client wraps it, with the widest figures a real buy carries -- a 9,999g buy at 20%,
  -- and the 199,980g it takes at the default 5% -- every language stays on its two lines.
  local function glyphs(text)
    local out, i = {}, 1
    while i <= #text do
      local byte = text:byte(i)
      local size = (byte < 0x80 and 1) or (byte < 0xE0 and 2) or (byte < 0xF0 and 3) or 4
      out[#out + 1] = text:sub(i, i + size - 1)
      i = i + size
    end
    return out
  end
  local function wrappedLines(text, width)
    local lines, used = 1, 0
    for word in text:gmatch("%S+") do
      -- A word wider than the line (CJK has no spaces) breaks between its glyphs.
      local pieces = displayWidth(word) > width and glyphs(word) or { word }
      for i, piece in ipairs(pieces) do
        local w = displayWidth(piece)
        local need = used == 0 and w or used + ((#pieces > 1 and i > 1) and 0 or 1) + w
        if need > width then lines, used = lines + 1, w else used = need end
      end
    end
    return lines
  end

  -- Settings (UI/SettingsFrame.lua): a row's name and sentence wrap, and on a narrow row its control goes
  -- under them, so the one thing that cannot give is a row of choices in one track (UI/SettingsControls.lua's
  -- SC.Choices: each choice its words and 12 either side, 2 inside the track's edge). The widest must fit
  -- the rows' width at the narrowest window and the largest text size, in every language. A choice's label
  -- is SC.CHOICE_SIZE, and 0.6 em a character is an upper bound for it; CJK counts double. Every
  -- figure is read off the source: the window's RESIZE_MIN_WIDTH, less the rail, the sections' narrow
  -- column, its pad and the scroll gutter (640: 410), and the text size's most, 130.
  do
    local function read(path)
      local f = assert(io.open(path, "r"))
      local text = f:read("*a")
      f:close()
      return text
    end
    local settings = read("GoldCap/UI/SettingsFrame.lua")
    local controls = read("GoldCap/UI/SettingsControls.lua")
    local theme = read("GoldCap/UI/Theme.lua")
    local minWidth = tonumber(read("GoldCap/UI/SniperFrame.lua"):match("WIN%.RESIZE_MIN_WIDTH = (%d+)"))
    local rail = tonumber(theme:match("T%.RAIL_W = (%d+)"))
    local nav = tonumber(settings:match("NAV_NARROW = (%d+)"))
    local pad = tonumber(settings:match("PAD_NARROW = (%d+)"))
    local gutter = tonumber(settings:match("SCROLL_GUTTER = (%d+)"))
    local maxScale = tonumber(settings:match("math%.min%((%d+), math%.floor%(v %+ 0%.5%)%)")) / 100
    local inner = tonumber(controls:match("local w = math%.ceil%(words%) %+ (%d+)"))
    local edge = tonumber(controls:match("self:SetSize%(x %+ (%d+), SC%.CONTROL_H%)"))
    local size = tonumber(controls:match("SC%.CHOICE_SIZE = (%d+)"))
    -- The tracks of choices the sheet builds, each a list of keys (a format with the widest value it takes).
    local TRACKS = {
      { { "%d h", 48 }, { "%d h", 48 }, { "%d h", 48 } },
      { { "GoldCap" }, { "Match" }, { "Undercut" }, { "Market" } },
      { { "One line" }, { "Two lines" } },
      { { "Best" }, { "Vendor" }, { "Auction" } },
    }

    it("reads the rows' budget off the sources", function()
      for name, v in pairs({ minWidth = minWidth, rail = rail, nav = nav, pad = pad, gutter = gutter,
          maxScale = maxScale, inner = inner, edge = edge, size = size }) do
        assert.is_number(v, name)
      end
      assert.equal(1.3, maxScale)
      for _, track in ipairs(TRACKS) do
        for _, key in ipairs(track) do
          if key[1] ~= "GoldCap" then
            assert.is_truthy(settings:find('GC.L["' .. key[1] .. '"]', 1, true), key[1])
          end
        end
      end
    end)

    for _, code in ipairs(helper.localeCodes()) do
      it(("fits every %s row of choices in the narrowest window at the largest text size"):format(code), function()
        local GC = helper.loadModule("Locale/Core.lua")
        helper.loadModule("Locale/" .. code .. ".lua", GC)
        local room = minWidth - rail - nav - pad - gutter
        for _, track in ipairs(TRACKS) do
          local width, said = edge, {}
          for _, key in ipairs(track) do
            local words = key[1] == "GoldCap" and "GoldCap"
              or assert(GC.Locales[code][key[1]], code .. " is missing " .. key[1])
            if key[2] then words = words:format(key[2]) end
            said[#said + 1] = words
            width = width + math.ceil(displayWidth(words) * 0.6 * size * maxScale) + inner
          end
          assert.is_true(width <= room, ("%s: %s is %d wide, over the %d a row has"):format(
            code, table.concat(said, " | "), width, room))
        end
      end)
    end
  end

  for _, code in ipairs(helper.localeCodes()) do
    it(("keeps the %s needs-gold caption on its two lines"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      local key = "Costs %s. With your %d%% per-buy limit you need %s on this character."
      local caption = assert(GC.Locales[code][key], code .. " is missing the caption"):format("9999g", 20, "199980g")
      assert.is_true(wrappedLines(caption, holds(296, 10, 1.0)) <= 2, ("%s: %q"):format(code, caption))
    end)

    -- The same hero caption slot, on a WoW: Forever row (Core/CheckVerdict.lua's HERO_CAPTION
    -- vendor/market), with the widest price a Forever copper economy prints per unit below 1g.
    it(("keeps the %s WoW: Forever captions on their two lines"):format(code), function()
      local GC = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", GC)
      for _, key in ipairs({ "sure profit: a vendor pays %s each",
        "resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown" }) do
        local caption = assert(GC.Locales[code][key], code .. " is missing " .. key):format("99s 99c")
        assert.is_true(wrappedLines(caption, holds(296, 10, 1.0)) <= 2, ("%s: %q"):format(code, caption))
      end
    end)
  end
end)
