local helper = require("spec.spec_helper")

describe("Util", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
  end)

  -- An item link's own quality, without the client's cache (HERO colours a piece by it first).
  describe("LinkQuality", function()
    local saved
    before_each(function() saved = _G.ITEM_QUALITY_COLORS end)
    after_each(function() _G.ITEM_QUALITY_COLORS = saved end)

    it("reads Forever's quality code and an older link's colour, and nothing from a bare item string", function()
      _G.ITEM_QUALITY_COLORS = nil
      local Q = GC.Util.LinkQuality
      assert.equal(3, Q("|cnIQ3:|Hitem:14188::::::::20:::::::::|h[Sentry Cloak]|h|r"))
      assert.equal(2, Q("|cnIQ2:|Hitem:5780::::|h[Murloc Scale Belt]|h|r"))
      assert.equal(4, Q("|cffa335ee|Hitem:19019::::|h[Thunderfury]|h|r"))
      assert.equal(1, Q("|cFFFFFFFF|Hitem:2589::::|h[Linen Cloth]|h|r"))
      assert.is_nil(Q("item:14188::::::::20"))
      assert.is_nil(Q("|cff123456|Hitem:1::::|h[Odd]|h|r"))
      assert.is_nil(Q(nil))
    end)

    it("matches an older link's colour to the client's own quality colours first", function()
      _G.ITEM_QUALITY_COLORS = { [5] = { r = 1, g = 0.5, b = 0, hex = "|cff123456" } }
      assert.equal(5, GC.Util.LinkQuality("|cff123456|Hitem:1::::|h[Odd]|h|r"))
    end)
  end)

  -- One guarded client call (the code review, 2026-10-27: six files carried a copy): its first
  -- answer, false kept as false; nil when the function is missing or raises.
  describe("WrapText", function()
    local SILVER = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t"
    local COPPER = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"

    it("breaks the Forever note into lines no wider than the limit", function()
      local text = "Buy at or under 1" .. SILVER .. " 83" .. COPPER .. ": the AH value, what the cheapest"
        .. " tenth of the units listed ask, is 1" .. SILVER .. " 83" .. COPPER .. ". Resale speed is"
        .. " unknown, so this is riskier than a vendor deal."
      local wrapped = GC.Util.WrapText(text, 40)
      assert.is_truthy(wrapped:find("\n"))
      for line in (wrapped .. "\n"):gmatch("(.-)\n") do
        local visible = line:gsub("|T.-|t", "xx")
        assert.is_true(#visible <= 40, line)
      end
      -- A coin string is never cut between its coins, and no word is lost.
      assert.is_truthy(wrapped:find("1" .. SILVER .. " 83" .. COPPER, 1, true))
      assert.equal(text, (wrapped:gsub("\n", " ")))
    end)

    it("leaves short text, colour codes and existing breaks alone", function()
      assert.equal("short", GC.Util.WrapText("short"))
      assert.equal("|cffff0000red|r one\n  two", GC.Util.WrapText("|cffff0000red|r one\n  two", 10))
      assert.equal("", GC.Util.WrapText(""))
      assert.equal(nil, GC.Util.WrapText(nil))
    end)

    it("keeps a line's leading indent on its first line", function()
      assert.equal("  aaa bbb\nccc", GC.Util.WrapText("  aaa bbb ccc", 9))
    end)
  end)

  describe("Ask", function()
    it("answers a call's first value, and nil for a missing or failing function", function()
      local U = GC.Util
      assert.equal(3, U.Ask(function(a, b) return a + b, "second" end, 1, 2))
      assert.is_false(U.Ask(function() return false end))
      assert.is_nil(U.Ask(nil, 1))
      assert.is_nil(U.Ask("not a function"))
      assert.is_nil(U.Ask(function() error("boom") end))
    end)
  end)

  -- The client's own answer whether the mailbox is open (C_PlayerInteractionManager's
  -- IsInteractingWithNpcOfType(Enum.PlayerInteractionType.MailInfo), live and forever): true or
  -- false, nil where it cannot say. One copy for the Send to alts window, the craft queue and the
  -- Deals board's mail pause, which each decide what an unknown answer means.
  describe("MailboxOpen", function()
    local saved
    before_each(function() saved = { _G.Enum, _G.C_PlayerInteractionManager } end)
    after_each(function() _G.Enum, _G.C_PlayerInteractionManager = saved[1], saved[2] end)

    it("answers the client, and nil where it cannot", function()
      local U = GC.Util
      local open = true
      _G.Enum = { PlayerInteractionType = { MailInfo = 17 } }
      _G.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function(kind) return kind == 17 and open end }
      assert.is_true(U.MailboxOpen())
      open = false
      assert.is_false(U.MailboxOpen())
      _G.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function() error("no") end }
      assert.is_nil(U.MailboxOpen())
      _G.C_PlayerInteractionManager = nil
      assert.is_nil(U.MailboxOpen())
      _G.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function() return true end }
      _G.Enum = {}
      assert.is_nil(U.MailboxOpen())
    end)
  end)

  describe("ApplyDefaults", function()
    it("fills missing keys recursively without clobbering existing", function()
      local dst = { settings = { tooltip = false } }
      GC.Util.ApplyDefaults(dst, { dbVersion = 1, settings = { tooltip = true, sound = true } })
      assert.equal(1, dst.dbVersion)
      assert.equal(false, dst.settings.tooltip) -- preserved
      assert.equal(true, dst.settings.sound)    -- filled
    end)

    it("replaces non-table values where a table is expected", function()
      local dst = { settings = "corrupt" }
      GC.Util.ApplyDefaults(dst, { settings = { tooltip = true } })
      assert.equal(true, dst.settings.tooltip)
    end)
  end)

  -- Depth for the tooltip: how long the shelf lasts at the rate the market is clearing it.
  -- Both numbers ride the import string's verification token, so either can be absent and
  -- neither may be trusted to be sane.
  -- Capitals in every cased language the addon ships (owner, 2026-10-09).
  -- Sales a day: the tenth under ten, whole and grouped from ten up (the tooltip's old local).
  describe("PerDay", function()
    it("keeps the decimal under ten and groups the rest", function()
      assert.equal("3.4", GC.Util.PerDay(3.4285714))
      assert.equal("10", GC.Util.PerDay(9.96))
      assert.equal("29,728", GC.Util.PerDay(29728))
      assert.equal("0.0", GC.Util.PerDay(0))
    end)
  end)

  describe("Upper", function()
    it("capitalises ASCII, Latin-1's accents and Cyrillic, and leaves the rest as written", function()
      assert.equal("POST", GC.Util.Upper("Post"))
      assert.equal("DÉFINIR LE COÛT", GC.Util.Upper("Définir le coût"))
      assert.equal("VERKAUFEN · ÜBERSPRINGEN", GC.Util.Upper("Verkaufen · überspringen"))
      assert.equal("ВЫСТАВИТЬ", GC.Util.Upper("Выставить"))
      assert.equal("ЁЖИК ЯРМАРКА", GC.Util.Upper("ёжик ярмарка"))
      assert.equal("ЇЖАК ЄДНІСТЬ ҐАНОК", GC.Util.Upper("їжак єдність ґанок"))
      assert.equal("3 ÷ 4", GC.Util.Upper("3 ÷ 4"))
      assert.equal("上架", GC.Util.Upper("上架"))
      assert.equal("게시", GC.Util.Upper("게시"))
    end)
  end)

  describe("TooltipText", function()
    it("joins with a comma where GoldCap's own frames use the middle dot", function()
      assert.equal("9c, 547 listed, just now", GC.Util.TooltipText("9c · 547 listed · just now"))
      assert.equal("sold today at 11:06, 14 × 75c", GC.Util.TooltipText("sold today at 11:06 · 14 × 75c"))
      assert.equal("Linen Cloth", GC.Util.TooltipText("Linen Cloth"))
      assert.is_nil(GC.Util.TooltipText(nil))
    end)
  end)

  describe("FormatSupplyDays", function()
    it("divides the shelf by the daily rate, floored like FormatAge", function()
      assert.equal("48d", GC.Util.FormatSupplyDays(4210, 86)) -- 48.95, not 49
    end)

    it("says <1d when the shelf turns over inside a day", function()
      assert.equal("<1d", GC.Util.FormatSupplyDays(40, 86))
      assert.equal("<1d", GC.Util.FormatSupplyDays(85, 86))
    end)

    it("keeps a shelf of exactly one day out of the <1d bucket", function()
      assert.equal("1d", GC.Util.FormatSupplyDays(86, 86))
    end)

    -- Past three months the figure stops carrying information: "400d" and "99d+" tell a
    -- player the same thing, and the short one does not stretch the tooltip.
    it("caps the display rather than printing a year of supply", function()
      assert.equal("99d", GC.Util.FormatSupplyDays(99 * 86 + 85, 86))
      assert.equal("99d+", GC.Util.FormatSupplyDays(100 * 86, 86))
    end)

    it("returns nil when there is no rate to divide by", function()
      assert.is_nil(GC.Util.FormatSupplyDays(4210, nil))
      assert.is_nil(GC.Util.FormatSupplyDays(4210, 0))
      assert.is_nil(GC.Util.FormatSupplyDays(4210, -3))
    end)

    it("returns nil when there is no shelf", function()
      assert.is_nil(GC.Util.FormatSupplyDays(0, 86))
      assert.is_nil(GC.Util.FormatSupplyDays(nil, 86))
    end)

    it("returns nil rather than a word for a corrupt number", function()
      assert.is_nil(GC.Util.FormatSupplyDays(0 / 0, 86))
      assert.is_nil(GC.Util.FormatSupplyDays(4210, 0 / 0))
      assert.is_nil(GC.Util.FormatSupplyDays(math.huge, 86))
      assert.is_nil(GC.Util.FormatSupplyDays("4210", 86))
    end)
  end)

  describe("FormatAge", function()
    it("formats sub-hour as <1h", function() assert.equal("<1h", GC.Util.FormatAge(59 * 60)) end)
    it("formats hours under 48h", function() assert.equal("5h", GC.Util.FormatAge(5 * 3600 + 120)) end)
    it("formats days from 48h", function() assert.equal("3d", GC.Util.FormatAge(3 * 86400 + 3600)) end)
  end)

  -- FormatAge above is deliberately coarse -- it answers "is my whole snapshot stale",
  -- where anything under an hour is equally fine. A freshness figure on a decision the
  -- player is one click from acting on is a different question: the check panel printed
  -- "3384s", which is both unreadable and, through FormatAge, would have collapsed to
  -- "<1h" and lost the very resolution that matters there.
  describe("FormatElapsed", function()
    it("keeps seconds while they are what the player is watching", function()
      assert.equal("0s", GC.Util.FormatElapsed(0))
      assert.equal("45s", GC.Util.FormatElapsed(45))
    end)

    it("switches to whole minutes at a minute", function()
      assert.equal("1m", GC.Util.FormatElapsed(60))
      assert.equal("56m", GC.Util.FormatElapsed(3384))
    end)

    it("switches to hours, then days", function()
      assert.equal("1h", GC.Util.FormatElapsed(3600))
      assert.equal("5h", GC.Util.FormatElapsed(5 * 3600 + 120))
      assert.equal("3d", GC.Util.FormatElapsed(3 * 86400 + 3600))
    end)

    it("floors rather than rounds up -- never claims fresher than it is", function()
      assert.equal("59s", GC.Util.FormatElapsed(59.9))
      assert.equal("1m", GC.Util.FormatElapsed(119))
    end)

    -- Final review m10 (plan 3c): set inside a translated sentence ("last live price %s ago"),
    -- "3m" is English. FormatElapsedWords is the same figure through GC.L; English unchanged.
    it("says the same figure in the player's language when asked to", function()
      for _, seconds in ipairs({ 0, 45, 60, 3384, 3600, 5 * 3600 + 120, 3 * 86400 + 3600 }) do
        assert.equal(GC.Util.FormatElapsed(seconds), GC.Util.FormatElapsedWords(seconds))
      end
      local russian = { ["%ds"] = "%d с", ["%dm"] = "%d мин", ["%dh"] = "%d ч", ["%dd"] = "%d дн." }
      GC.L = setmetatable({}, { __index = function(_, key) return russian[key] or key end })
      assert.equal("45 с", GC.Util.FormatElapsedWords(45))
      assert.equal("3 мин", GC.Util.FormatElapsedWords(188))
      assert.equal("5 ч", GC.Util.FormatElapsedWords(5 * 3600))
      assert.equal("3 дн.", GC.Util.FormatElapsedWords(3 * 86400))
      assert.is_nil(GC.Util.FormatElapsedWords(-1))
      GC.L = nil
    end)

    it("refuses a corrupt or negative number rather than printing one", function()
      assert.is_nil(GC.Util.FormatElapsed(-1))
      assert.is_nil(GC.Util.FormatElapsed(0 / 0))
      assert.is_nil(GC.Util.FormatElapsed(math.huge))
      assert.is_nil(GC.Util.FormatElapsed("60"))
    end)
  end)

  -- The panel printed a region-wide commodity's turnover as "856146.0": a trailing .0 on
  -- a figure whose last five digits carry no decision, in a 64px-wide cell.
  describe("FormatCount", function()
    it("prints small counts exactly -- three a day is a decision", function()
      assert.equal("0", GC.Util.FormatCount(0))
      assert.equal("3", GC.Util.FormatCount(3))
      assert.equal("999", GC.Util.FormatCount(999))
    end)

    it("drops a fraction rather than showing .0", function()
      assert.equal("3", GC.Util.FormatCount(3.0))
      assert.equal("3", GC.Util.FormatCount(3.4))
      assert.equal("4", GC.Util.FormatCount(3.6))
    end)

    it("compacts thousands and millions", function()
      assert.equal("1.2k", GC.Util.FormatCount(1234))
      assert.equal("12k", GC.Util.FormatCount(12345))
      assert.equal("856k", GC.Util.FormatCount(856146))
      assert.equal("1.4M", GC.Util.FormatCount(1420000))
    end)

    it("refuses a corrupt number rather than printing one", function()
      assert.is_nil(GC.Util.FormatCount(0 / 0))
      assert.is_nil(GC.Util.FormatCount(math.huge))
      assert.is_nil(GC.Util.FormatCount(-1))
      assert.is_nil(GC.Util.FormatCount("3"))
    end)
  end)

  -- The client's own sentence for what went wrong, where it has one. Blizzard's strings break
  -- paragraphs with |n, and the lines that show them here are one line tall.
  describe("ClientLine", function()
    it("flattens the client's paragraph breaks into one line", function()
      assert.equal("Items can't be posted right now. The auction house is about to undergo a major update.",
        GC.Util.ClientLine("Items can't be posted right now.|n|nThe auction house is about to undergo a major update."))
    end)

    it("answers nil for nothing to say", function()
      assert.is_nil(GC.Util.ClientLine(nil))
      assert.is_nil(GC.Util.ClientLine(""))
      assert.is_nil(GC.Util.ClientLine(" |n "))
      assert.is_nil(GC.Util.ClientLine(42))
    end)
  end)

  -- AUCTION_HOUSE_SHOW_ERROR carries an Enum.AuctionHouseError; the default UI prints
  -- AuctionHouseUtil.GetErrorText(error) for it, which answers "" for a code it cannot name.
  describe("AuctionHouseErrorText", function()
    after_each(function() _G.AuctionHouseUtil = nil end)

    it("reads the client's own words for the error", function()
      _G.AuctionHouseUtil = { GetErrorText = function(code) return code == 0 and "You don't have enough money." or "" end }
      assert.equal("You don't have enough money.", GC.Util.AuctionHouseErrorText(0))
    end)

    it("answers nil where the client has no words, no table, or a broken one", function()
      _G.AuctionHouseUtil = { GetErrorText = function() return "" end }
      assert.is_nil(GC.Util.AuctionHouseErrorText(99))
      _G.AuctionHouseUtil = nil
      assert.is_nil(GC.Util.AuctionHouseErrorText(0))
      _G.AuctionHouseUtil = { GetErrorText = function() error("boom") end }
      assert.is_nil(GC.Util.AuctionHouseErrorText(0))
    end)
  end)

  -- One parser for every price box in the addon (BUY's cap box, Road to 40's mount cost). A bare
  -- number is gold, as it is everywhere else in GoldCap; zero is not a price.
  describe("ParseMoney", function()
    local cases = {
      { "12g 50s", 125000 }, { " 12G50S ", 125000 }, { "90", 900000 }, { "0.5", 5000 },
      { "3s 20c", 320 }, { "1s 40c", 140 }, { "67c", 67 }, { "1g", 10000 },
    }
    for _, case in ipairs(cases) do
      it(("reads %q as %d copper"):format(case[1], case[2]), function()
        assert.equal(case[2], GC.Util.ParseMoney(case[1]))
      end)
    end
    for _, bad in ipairs({ "", "abc", "12g 5g", "0", "-5g", "12x", "5 x" }) do
      it(("refuses %q"):format(bad), function() assert.is_nil(GC.Util.ParseMoney(bad)) end)
    end
    -- Whitespace goes first, so a space inside an amount is harmless.
    it("reads a spaced unit", function() assert.equal(500, GC.Util.ParseMoney("5 s")) end)
    it("refuses a non-string", function() assert.is_nil(GC.Util.ParseMoney(nil)) end)
  end)

  -- Asked before every container move: a click while the cursor is busy casts or drops instead.
  describe("CursorBusy", function()
    local spell, cursor
    before_each(function()
      spell, cursor = function() return false end, function() return nil end
      _G.SpellIsTargeting = function() return spell() end
      _G.GetCursorInfo = function() return cursor() end
    end)
    after_each(function() _G.SpellIsTargeting, _G.GetCursorInfo = nil, nil end)

    it("is free with no spell waiting and nothing on the cursor", function()
      assert.is_false(GC.Util.CursorBusy())
    end)
    it("is busy while a spell waits for an item or the cursor carries something", function()
      spell = function() return true end
      assert.is_true(GC.Util.CursorBusy())
      spell, cursor = function() return false end, function() return "item", 2589 end
      assert.is_true(GC.Util.CursorBusy())
    end)
    it("counts an error from either read as busy", function()
      spell = function() error("no") end
      assert.is_true(GC.Util.CursorBusy())
      spell, cursor = function() return false end, function() error("no") end
      assert.is_true(GC.Util.CursorBusy())
    end)
  end)
end)

describe("GC.Util send count", function()
  local GC
  before_each(function() GC = helper.loadModule("Core/Util.lua") end)

  it("counts the queries of the last minute by sender, by the table", function()
    local sends = { { 0, "pass" }, { 10, "search" }, { 20, "keys" }, { 30, "pass" }, { 59.5, "caps" } }
    for _, send in ipairs(sends) do GC.Util.NoteSend(send[2], send[1]) end
    local cases = {
      -- now -> total, pass, search
      { 59.9, 5, 2, 1 },
      { 60, 4, 1, 1 },
      { 70.5, 3, 1, nil },
      { 200, 0, nil, nil },
    }
    for _, c in ipairs(cases) do
      local total, byWho = GC.Util.SendsPerMinute(c[1])
      assert.equal(c[2], total, "at " .. c[1])
      assert.equal(c[3], byWho.pass, "pass at " .. c[1])
      assert.equal(c[4], byWho.search, "search at " .. c[1])
    end
  end)

  it("says it in one line, senders in order", function()
    GC.Util.NoteSend("search", 5)
    GC.Util.NoteSend("pass", 6)
    GC.Util.NoteSend("search", 7)
    assert.equal("3/min (pass 1, search 2)", GC.Util.SendsLine(10))
    assert.equal("0/min ()", GC.Util.SendsLine(100))
  end)

  -- Every place the addon sends a query notes it: a send added without one would go uncounted.
  it("is noted wherever the addon sends a query", function()
    local calls = { "SendSearchQuery", "SendSellSearchQuery", "SendBrowseQuery", "RequestMoreBrowseResults",
      "SearchForItemKeys", "QueryOwnedAuctions", "ReplicateItems" }
    local files = { "UI/SniperFrame.lua", "UI/BuyFrame.lua", "UI/BuySearch.lua", "UI/SniperGearLoop_Camelot.lua",
      "Services/Sell/Owned.lua", "Services/Sell/Quotes.lua", "Core/ForeverCheck.lua", "Core/ForeverScan.lua" }
    -- Noted elsewhere: BUY's gear read by its caller (a field WoW: Forever replaces), and the gear
    -- loop's sends inside the one function that makes them (sendOurs).
    local function notedElsewhere(lines, i)
      return lines[i]:find("sendOurs(", 1, true) ~= nil
        or (lines[i - 1] or ""):find("function GC.Buy._SendLotRead", 1, true) ~= nil
    end
    for _, file in ipairs(files) do
      local f = assert(io.open("GoldCap/" .. file))
      local lines = {}
      for line in f:lines() do lines[#lines + 1] = line end
      f:close()
      for i, line in ipairs(lines) do
        for _, call in ipairs(calls) do
          local sends = not line:match("^%s*%-%-") and (line:find("C_AuctionHouse." .. call .. "(", 1, true)
            or line:find("ah." .. call .. ")", 1, true) or line:find("C_AuctionHouse." .. call .. ",", 1, true))
          if sends then
            local noted = false
            for j = i, math.min(#lines, i + 8) do
              if lines[j]:find("NoteSend", 1, true) then noted = true break end
            end
            assert.is_true(noted or notedElsewhere(lines, i), file .. ":" .. i .. " sends " .. call .. " without noting it")
          end
        end
      end
    end
  end)
end)

describe("GC.Util.SlashArgs", function()
  local GC
  before_each(function() GC = helper.loadModule("Core/Util.lua") end)

  it("splits the command word from the rest of the line, both trimmed", function()
    assert.same({ "Mount", "12g 50s" }, { GC.Util.SlashArgs("  Mount   12g 50s  ") })
    assert.same({ "sniper", "" }, { GC.Util.SlashArgs("sniper") })
    assert.same({ "weights", "STR 1 STA 0.5" }, { GC.Util.SlashArgs("weights STR 1 STA 0.5") })
    assert.same({ "", "" }, { GC.Util.SlashArgs("") })
    assert.same({ "", "" }, { GC.Util.SlashArgs(nil) })
  end)

  -- The client keeps about two thousand names and lets the rest go while a scan loads thousands:
  -- a sold-out Magic Resistance Potion read "Item 9036" on MY LOTS while the save held its name
  -- (in game 2026-11-22).
  describe("ItemName", function()
    local saved, now, known, asked
    local POTION, SHIRT = 9036, 3427

    before_each(function()
      saved = { C_Item = _G.C_Item, GetTime = _G.GetTime, GetLocale = _G.GetLocale }
      now, known, asked = 100, {}, {}
      _G.C_Item = {
        GetItemNameByID = function(id) return known[id] end,
        RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end,
      }
      _G.GetTime = function() return now end
      _G.GetLocale = function() return "enUS" end
    end)

    after_each(function()
      for k, v in pairs(saved) do _G[k] = v end
    end)

    it("says the client's name, and keeps saying it once the client has let it go", function()
      known[POTION] = "Magic Resistance Potion"
      assert.equal("Magic Resistance Potion", GC.Util.ItemName(POTION))
      known[POTION] = nil
      assert.equal("Magic Resistance Potion", GC.Util.ItemName(POTION))
      assert.same({}, asked)
    end)

    it("reads the name the Forever scan kept, in the client's language only", function()
      helper.loadModule("Core/ForeverNames.lua", GC)
      GC.db = { foreverNames = { v = 1, locale = "enUS", names = { [POTION] = "Magic Resistance Potion" } } }
      assert.equal("Magic Resistance Potion", GC.Util.ItemName(POTION))
      _G.GetLocale = function() return "deDE" end
      assert.is_nil(GC.Util.ItemName(SHIRT))
      GC.db.foreverNames.locale = "deDE"
      known[SHIRT] = "Stylisches schwarzes Hemd"
      assert.equal("Stylisches schwarzes Hemd", GC.Util.ItemName(SHIRT))
      -- What the client says is kept there too.
      assert.equal("Stylisches schwarzes Hemd", GC.db.foreverNames.names[SHIRT])
    end)

    it("asks the client to load a name nobody can say, once every few seconds", function()
      assert.is_nil(GC.Util.ItemName(POTION))
      assert.is_nil(GC.Util.ItemName(POTION))
      assert.same({ POTION }, asked)
      now = now + GC.Util.ITEM_NAME_ASK_AGAIN
      assert.is_nil(GC.Util.ItemName(POTION))
      assert.same({ POTION, POTION }, asked)
    end)

    it("is nil for no item, and without the Forever store (retail) asks the client alone", function()
      assert.is_nil(GC.Util.ItemName(nil))
      assert.is_nil(GC.Util.ItemName("9036"))
      GC.db = { foreverNames = { v = 1, locale = "enUS", names = { [POTION] = "Magic Resistance Potion" } } }
      assert.is_nil(GC.Util.ItemName(POTION))
      assert.same({ POTION }, asked)
    end)
  end)
end)
