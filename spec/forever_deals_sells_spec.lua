local helper = require("spec.spec_helper")

-- WoW: Forever's DEALS list (owner, 01.12): SELLS in TREND's place, which nothing on Forever can
-- fill, saying how many of the row's version sell a day and how many lots sell; one kind of line
-- under every ITEMS row's name; and NEW in gold, where green read as part of an uncommon item's
-- green name. Retail keeps TREND and draws no SELLS. UI/SniperFrame.lua is loaded as both TOCs
-- load it, UI/SniperFrame_Camelot.lua after it on Forever only.
describe("Forever Deals: SELLS, the line under the name and NEW", function()
  local SWORD, STAFF = 15210, 4575
  local INFO = {
    [SWORD] = { "Raider Shortsword", "|Hitem:15210|h", 2, 16, 11, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON",
      135321, 825, 2, 7 },
    [STAFF] = { "Medicine Staff", "|Hitem:4575|h", 2, 17, 12, "Weapon", "Staves", 1, "INVTYPE_2HWEAPON",
      135145, 1487, 2, 10 },
  }
  local loaded -- items the client has answered for

  local function loadSniper(forever)
    loaded = { [SWORD] = true, [STAFF] = true }
    _G.GetTime = function() return 100 end
    _G.time = function() return 1000 end
    _G.GetMoney = function() return 0 end
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}
    _G.INVTYPE_WEAPON, _G.INVTYPE_2HWEAPON = "One-Hand", "Two-Hand"
    _G.C_Item = { GetItemInfo = function(what)
      if not (INFO[what] and loaded[what]) then return nil end
      return unpack(INFO[what])
    end }
    _G.PlaySound = function() end
    _G.SOUNDKIT = { READY_CHECK = 8960, MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.Enum = { ItemClass = { Tradegoods = 7, Consumable = 0, Gem = 3, ItemEnhancement = 8 },
      AuctionHouseSortOrder = { Buyout = 4, Price = 0, Name = 1 } }
    _G.C_AuctionHouse = { IsThrottledMessageSystemReady = function() return true end }

    local GC = { db = { commodityByItem = {}, settings = { sniper = { watchPins = {} } } } }
    for _, m in ipairs({ "Core/Util.lua", "UI/Kit/Tokens.lua", "Core/Book.lua", "Core/SniperDecision.lua",
      "Core/DealMath.lua", "Core/Trigger.lua", "Core/FullScan.lua", "Core/BookPass.lua", "Core/DrillQueue.lua",
      "Core/KeyPoll.lua", "Core/WatchSet.lua", "Core/AutoScan.lua", "Core/Caps.lua", "Core/ForeverGear.lua",
      "Core/BoardNew.lua", "Core/ItemsBoard.lua", "Core/DealCard.lua", "Core/DealWeek.lua" }) do
      helper.loadModule(m, GC)
    end
    GC.Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 12, s = 8, xs = 4 },
      tier = { HOT = { 1, 1, 1 }, GOOD = { 1, 1, 1 }, WATCH = { 1, 1, 1 } },
      color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 },
        fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 },
        gold = { 0.83, 0.64, 0.22 }, watch = { 0.35, 0.72, 0.90 } },
      ItemTooltipOutside = function() end }
    -- The payload's figures as Core/Data.lua hands them over: nil outside Forever.
    GC.Data = {
      GetItemValue = function() return nil end,
      GetWatchlist = function() return {} end,
      TargetIds = function() return {} end,
      ForeverSales = function(itemID)
        if not forever then return nil end
        if itemID == SWORD then return { units = 1090, sales = 1090, median = 900, p25 = 823, perDay = 1090 * 24 / 168 } end
        if itemID == STAFF then return { units = 300, sales = 300, median = 2355, perDay = 300 * 24 / 168 } end
        return { units = 2, sales = 2, perDay = 2 * 24 / 168 }
      end,
      ForeverVersionSales = function(itemID, version)
        if not forever then return nil end
        if itemID == SWORD and version == "12733" then
          return { units = 55, sales = 55, median = 4299, p25 = 3365, perDay = 55 * 24 / 168 }
        end
        if itemID == STAFF and version == "12728" then
          return { units = 40, sales = 40, median = 4000, p25 = 1499, perDay = 40 * 24 / 168 }
        end
        return nil
      end,
      ForeverSellChance = function(itemID)
        if not forever then return nil end
        return ({ [SWORD] = 44, [STAFF] = 41 })[itemID]
      end,
    }
    GC.Data.SellChance = GC.Data.ForeverSellChance -- the region payload's first, which Forever has none of
    GC.Sell = { Refresh = function() end, Reset = function() end, Hide = function() end, Show = function() end }
    GC.Print = function() end
    GC.AuctionHouseTab = { PlayerIsBusy = function() return false end }
    helper.loadModule("UI/SniperFrame.lua", GC)
    if forever then helper.loadModule("UI/SniperFrame_Camelot.lua", GC) end
    GC.Sniper._Board = function() return "items" end
    return GC
  end

  after_each(function()
    _G.GetTime, _G.time, _G.GetMoney, _G.GetCoinTextureString = nil, os.time, nil, nil
    _G.ITEM_QUALITY_COLORS, _G.C_Item, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.C_AuctionHouse, _G.Enum, _G.INVTYPE_WEAPON, _G.INVTYPE_2HWEAPON = nil, nil, nil, nil
  end)

  local function row(itemID, version, avail)
    return { itemID = itemID, unitPrice = 823, qty = 1, avail = avail, forever = "market", item = true,
      version = version, isCommodity = false }
  end

  -- The list less its rail and scrollbar gutter (88 + 32): 1100px wide (WIN.RESIZE_MAX_WIDTH),
  -- the docked auction house's 792px, and 1100px with the check panel open (332 more). createFrame
  -- widens the verdict column to WIN.FOREVER_TIER_W (112, not 80) on Forever, which these specs do
  -- not build: the list is that much narrower here.
  local TIER = 112 - 80
  local WIDE, DOCKED, OPEN = 1100 - 88 - 32 - TIER, 792 - 88 - 32 - TIER, 1100 - 88 - 32 - 332 - TIER

  describe("the columns", function()
    it("draws SELLS where TREND was on Forever, on a wide list and in the docked auction house", function()
      local hidden = loadSniper(true).Sniper._HiddenColumns(WIDE)
      assert.is_true(hidden.trend)
      assert.is_nil(hidden.sells)
      assert.is_nil(hidden.total)
      hidden = loadSniper(true).Sniper._HiddenColumns(DOCKED)
      assert.is_nil(hidden.sells)
      assert.is_true(hidden.total) -- PRICE goes first, as before
    end)

    it("keeps TREND and draws no SELLS on retail", function()
      local hidden = loadSniper(false).Sniper._HiddenColumns(WIDE)
      assert.is_nil(hidden.trend)
      assert.is_true(hidden.sells)
    end)

    it("leaves SELLS out while the buy window is open, as the other extra columns go", function()
      local GC = loadSniper(true)
      assert.is_true(GC.Sniper._HiddenColumns(OPEN, true).sells)
      assert.is_nil(GC.Sniper._HiddenColumns(OPEN, true).buy)
      assert.is_true(GC.Sniper._HiddenColumns(720 - 88 - 32 - TIER).sells) -- the window at its first size
    end)
  end)

  describe("SELLS", function()
    local function plain(text) return text and helper.plain(text) end

    it("says how many of the row's version sell a day, and how many lots sell", function()
      local GC = loadSniper(true)
      assert.equal("~8 a day\n44% of lots sell", plain(GC.Sniper._SellsCell(row(SWORD, "12733", 1))))
      assert.equal("~6 a day\n41% of lots sell", plain(GC.Sniper._SellsCell(row(STAFF, "12728", 6))))
    end)

    it("takes the whole item for a row with no version, and under one a day as words", function()
      local GC = loadSniper(true)
      assert.equal("~156 a day\n44% of lots sell", plain(GC.Sniper._SellsCell(row(SWORD, nil, 1))))
      assert.equal("under 1 a day", plain(GC.Sniper._SellsCell(row(7, nil, 1))))
    end)

    it("has nothing to say for a version the site does not tell apart, and nothing on retail", function()
      assert.is_nil(loadSniper(true).Sniper._SellsCell(row(7, "999", 1)))
      assert.is_nil(loadSniper(false).Sniper._SellsCell(row(SWORD, "12733", 1)))
    end)
  end)

  describe("the line under the name", function()
    it("is one kind of line on every ITEMS row: kind, item level, how many are up", function()
      local GC = loadSniper(true)
      assert.equal("\nOne-Handed Swords · item level 16 · 1 up", helper.plain(GC.Sniper._RowNotes(row(SWORD, "12733", 1))))
      assert.equal("\nTwo-Hand Staves · item level 17 · 6 up", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6))))
      -- The sell chance is SELLS' now, the bare form the same line.
      -- The short form, for a list the buy window narrows: no kind.
      assert.equal("\nitem level 16 · 1 up", helper.plain(GC.Sniper._RowNotes(row(SWORD, "12733", 1), true)))
    end)

    it("says how many are up alone while the client loads the item, never its id", function()
      local GC = loadSniper(true)
      loaded[STAFF] = nil
      assert.equal("\n6 up", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6))))
    end)

    it("takes how many are up off the name, and leaves the other board's line as it was", function()
      local GC = loadSniper(true)
      assert.is_true(GC.Sniper._UpInNotes(row(STAFF, "12728", 6)))
      assert.is_false(GC.Sniper._UpInNotes({ itemID = STAFF, pinPlaceholder = true }))
      assert.equal("\n41% of listings sell", helper.plain(GC.Sniper._RowNotes({ itemID = STAFF, pinPlaceholder = true })))
      GC.Sniper._Board = function() return "commodities" end
      assert.is_false(GC.Sniper._UpInNotes(row(STAFF, "12728", 6)))
      assert.equal("\n41% of listings sell", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6))))
    end)

    -- What goldcap.gg learned of the item on this market (Core/MarketNotes.lua): after the line on
    -- both boards, in its short form too, and nothing without a note or `quiet`.
    it("ends with how many GoldCap players sell the item here and that it sells out fast", function()
      local GC = loadSniper(true)
      local notes = { [SWORD] = "6 GoldCap players are already selling this here · sells out fast" }
      GC.MarketNotes = { RowText = function(itemID) return notes[itemID] end }
      assert.equal("\nOne-Handed Swords · item level 16 · 1 up · 6 GoldCap players are already selling this here"
        .. " · sells out fast", helper.plain(GC.Sniper._RowNotes(row(SWORD, "12733", 1))))
      assert.equal("\nitem level 16 · 1 up · " .. notes[SWORD], helper.plain(GC.Sniper._RowNotes(row(SWORD, "12733", 1), true)))
      assert.equal("\nitem level 16 · 1 up", helper.plain(GC.Sniper._RowNotes(row(SWORD, "12733", 1), true, true)))
      assert.equal("\nTwo-Hand Staves · item level 17 · 6 up", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6))))
      GC.Sniper._Board = function() return "commodities" end
      notes[STAFF] = "sells out fast"
      assert.equal("\n41% of listings sell · sells out fast", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6))))
      GC.Data.SellChance = function() return nil end
      assert.equal("\nsells out fast", helper.plain(GC.Sniper._RowNotes(row(STAFF, "12728", 6), true)))
      assert.equal("", GC.Sniper._RowNotes(row(STAFF, "12728", 6), true, true))
    end)

    it("keeps retail's line as it was", function()
      local GC = loadSniper(false)
      assert.is_nil(GC.Sniper._UpInNotes)
      assert.equal("", GC.Sniper._RowNotes(row(SWORD, "12733", 1)))
    end)
  end)

  -- Measured in the faces that draw them (spec/support/font_metrics.lua), in all twelve languages:
  -- SELLS' two lines in Fira Mono at 9 in its 100px column, each on one line; a tile's label in the
  -- heading face at 8, two lines at most in four tiles' 61px; a tile's figure in Fira Mono Bold at
  -- 11, its coins drawn as the game draws them (GC.Util.CoinText, no GetCoinTextureString here).
  it("fits SELLS and the buy window's receipt in every language, nothing cut", function()
    local Font = require("spec.support.font_metrics")
    local mono, bold = Font.load("GoldCap/Media/FiraMono-Medium.ttf"), Font.load("GoldCap/Media/FiraMono-Bold.ttf")
    local head = Font.load("GoldCap/Media/FiraSansCondensed-Bold.ttf")
    local CELL = 100
    -- The receipt on the narrowest panel (320 px, a pixel ring and 12 px each side): the icon and its
    -- gap, then the words, which wrap, then the amount, which never does.
    local INNER, ICON, WORDS = 320 - 2 - 2 * 12, 20 + 8, 120
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local L = loc.Locales[code]
      for _, text in ipairs({ L["under 1 a day"], L["~%s a day"]:format("156"), L["%d%% of lots sell"]:format(100) }) do
        assert.is_true(mono:width(text, 9) <= CELL, code .. ": " .. text)
      end
      -- A section's title is one line.
      for _, key in ipairs({ "THE PRICE", "HOW IT SELLS" }) do
        assert.is_true(head:width(L[key], 10) <= INNER, code .. ": " .. L[key])
      end
      -- Every word of a row's label fits the room the widest amount leaves it.
      for _, key in ipairs({ "You pay", "This version sells for", "Sells for", "A vendor pays", "Sold this week",
          "Listings that sell", "Listed now" }) do
        for word in L[key]:gmatch("%S+") do assert.is_true(head:width(word, 11) <= WORDS, code .. ": " .. word) end
      end
    end
    _G.GetCoinTextureString = nil
    local GC = helper.loadModule("Core/Util.lua")
    for _, copper in ipairs({ 9999, 999999, 99999999 }) do
      local text, icons = GC.Util.Money(copper):gsub("|T.-|t", "")
      local w = bold:width(text, 12) + icons * (12 + 2)
      assert.is_true(ICON + WORDS + 8 + w <= INNER, ("%s draws %.1f"):format(text, w))
    end
    assert.is_true(bold:width("+9999%", 16) <= 80)
  end)

  it("puts NEW in gold before the name, in both games", function()
    for _, forever in ipairs({ true, false }) do
      local GC = loadSniper(forever)
      local board = GC.Sniper._Board()
      GC.BoardNew.Note(board, { 101 }, 0)
      GC.BoardNew.Note(board, { 101, 202 }, 1)
      assert.equal(GC.Util.Colored(GC.Kit.Tokens.color.goldText, "NEW") .. " ", GC.Sniper._NewMark({ itemID = 202 }))
    end
  end)
end)
