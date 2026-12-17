local helper = require("spec.spec_helper")

-- WoW: Forever, 0.43.0: each DEALS board holds its rows to its own minimum profit. COMMODITIES to
-- settings.sniper.foreverCommodityMinimumProfitCopper (per buy), ITEMS to foreverMinimumProfitCopper
-- (per item). One minimum for both made 40s for gear empty COMMODITIES with not a word why (two
-- players and the owner, 2026-12-01). A row meets one minimum on the board, in the Check
-- (CeilingFor) and in SELL; the board says how many items its minimum keeps off (UnderMinimum).
describe("Forever's minimum profit, one a board", function()
  local GC, D, saved, vendor, clock, sniper

  -- Crisp Spider Meat, a commodity: 32 at 49c that a vendor pays 50c for, 32c the buy.
  local MEAT, MEAT_ENTRY = 1081, "49,727,50,;0x32 1x695|0,1,2"
  -- A blade, no commodity: one at 20s that a vendor pays 50s for, 30s the piece.
  local BLADE, BLADE_ENTRY = 2495, "2000,1,1,;0x1"

  local function rowOf(itemID)
    for _, r in ipairs(D.Rows(clock)) do
      if r.itemID == itemID then return r end
    end
    return nil
  end

  before_each(function()
    clock = 5000
    _G.time = function() return clock end
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/FullScan.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    D = GC.ForeverDeals
    vendor = { [MEAT] = 50, [BLADE] = 5000 }
    saved = { at = 4000, items = { [MEAT] = MEAT_ENTRY, [BLADE] = BLADE_ENTRY } }
    sniper = { foreverCommodityMinimumProfitCopper = 20, foreverMinimumProfitCopper = 4000, watchPins = {} }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.ForeverValue = { VendorUnit = function(id) return vendor[id] end, CommodityDepositUnit = function() return nil end }
    GC.db = { settings = { sniper = sniper }, commodityByItem = { [MEAT] = true, [BLADE] = false } }
  end)

  after_each(function() _G.time = nil end)

  describe("Build", function()
    local function ctx(minimum)
      return { vendorFor = function(id) return vendor[id] end, isCommodity = function(id) return GC.db.commodityByItem[id] end,
        depositFor = function() return nil end, minimumProfit = minimum, watchPins = {} }
    end

    it("holds a commodity to COMMODITIES' minimum and an item to ITEMS'", function()
      local rows, _, _, _, cands, under = D.Build(saved, ctx({ commodities = 20, items = 4000 }))
      assert.equal(1, #rows)
      assert.equal(MEAT, rows[1].itemID)
      assert.equal("commodities", rows[1].board)
      assert.equal(32, rows[1].profit)                -- 32c, over 20c though under 40s
      assert.is_nil(cands.items[BLADE])               -- 30s the piece, under 40s
      assert.same({ [BLADE] = 3000 }, under.items)      -- what it would make
      assert.same({}, under.commodities)

      rows, _, _, _, _, under = D.Build(saved, ctx({ commodities = 40, items = 2000 }))
      assert.equal(1, #rows)
      assert.equal(BLADE, rows[1].itemID)
      assert.equal("items", rows[1].board)
      assert.same({ [MEAT] = 32 }, under.commodities)
      assert.same({}, under.items)
    end)

    it("holds an item the client has not answered for to COMMODITIES' minimum, as its row's board", function()
      GC.db.commodityByItem[MEAT] = nil
      local rows, _, unsure = D.Build({ at = 4000, items = { [MEAT] = MEAT_ENTRY } }, ctx({ commodities = 20, items = 4000 }))
      assert.equal("commodities", rows[1].board)
      assert.same({ MEAT }, unsure)
    end)

    it("asks the client nothing about an item that makes no candidate at all", function()
      local asked = 0
      local c = ctx({ commodities = 20, items = 20 })
      c.isCommodity = function() asked = asked + 1 return nil end
      vendor[MEAT] = 40                               -- every level over what a vendor pays
      local rows, _, unsure = D.Build({ at = 4000, items = { [MEAT] = MEAT_ENTRY } }, c)
      assert.equal(0, #rows)
      assert.equal(0, asked)
      assert.same({}, unsure)
    end)

    it("still takes one minimum for both boards", function()
      local rows = D.Build(saved, ctx(20))
      assert.equal(2, #rows)
    end)

    it("never counts a pinned item under the minimum: its row stays", function()
      local c = ctx({ commodities = 20, items = 4000 })
      c.watchPins = { BLADE }
      local rows, _, _, _, _, under = D.Build(saved, c)
      assert.equal(2, #rows)
      assert.same({}, under.items)
    end)
  end)

  describe("the board", function()
    it("shows each row by its own board's minimum, and the Check gets that minimum", function()
      assert.is_not_nil(rowOf(MEAT))
      assert.is_nil(rowOf(BLADE))
      assert.equal(20, D.CeilingFor(MEAT).minimumProfit)
      sniper.foreverMinimumProfitCopper = 2000
      assert.is_true(D.Refresh(clock))
      assert.equal(2000, D.CeilingFor(BLADE).minimumProfit)
      assert.equal(20, D.CeilingFor(MEAT).minimumProfit)
    end)

    it("is built again the moment either minimum changes in SETTINGS, not at the next scan", function()
      D.Rows(clock)
      assert.is_false(D.Due(clock))
      sniper.foreverCommodityMinimumProfitCopper = 40
      assert.is_true(D.Due(clock))
      D.Refresh(clock)
      assert.is_nil(rowOf(MEAT))
      assert.is_false(D.Due(clock))
      sniper.foreverMinimumProfitCopper = 0
      assert.is_true(D.Due(clock))
      D.Refresh(clock)
      assert.is_not_nil(rowOf(BLADE))
    end)

    it("holds a live row to ITEMS' minimum", function()
      saved.items = {}
      D.Rows(clock)
      sniper.foreverCommodityMinimumProfitCopper = 0
      -- 2,200 against a vendor's 2,426: 226c the piece, under 40s, over 2s.
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))
      sniper.foreverMinimumProfitCopper = 200
      assert.equal("new", D.Live(3021, 2200, 1, 2426, clock))
      assert.equal(200, D.CeilingFor(3021).minimumProfit)
    end)
  end)

  describe("UnderMinimum", function()
    it("counts the items each board's minimum keeps off, and names that minimum", function()
      D.Rows(clock)
      assert.same({ 0, 20 }, { D.UnderMinimum("commodities") })
      assert.same({ 1, 4000 }, { D.UnderMinimum("items") })
      sniper.foreverCommodityMinimumProfitCopper = 40
      D.Refresh(clock)
      assert.same({ 1, 40 }, { D.UnderMinimum("commodities") })
    end)

    it("counts an empty board the same as one with rows", function()
      sniper.foreverCommodityMinimumProfitCopper = 4000
      D.Rows(clock)
      assert.equal(0, #D.Rows(clock))
      assert.same({ 1, 4000 }, { D.UnderMinimum("commodities") })
      assert.same({ 1, 4000 }, { D.UnderMinimum("items") })
    end)

    it("does not count a pinned item", function()
      sniper.watchPins = { BLADE }
      D.Rows(clock)
      assert.is_not_nil(rowOf(BLADE))
      assert.equal(0, (D.UnderMinimum("items")))
    end)

    it("counts the live sightings ITEMS' minimum turned away, once an item, until a round no longer sees them", function()
      saved.items = { [BLADE] = BLADE_ENTRY }
      D.Rows(clock)
      assert.equal(1, (D.UnderMinimum("items")))
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))
      assert.is_nil(D.Live(BLADE, 2000, 1, 2426, clock)) -- the fold's item too: still one
      assert.equal(2, (D.UnderMinimum("items")))
      assert.equal(0, (D.UnderMinimum("commodities")))
      D.LiveKeep({ [BLADE] = true })
      assert.equal(1, (D.UnderMinimum("items")))
    end)

    it("stops counting an item whose settled round finds nothing under the minimum", function()
      saved.items = {}
      D.Rows(clock)
      assert.is_nil(D.LiveBest(3021, { { unit = 2200, qty = 1, vendor = 2426 } }, clock))
      assert.equal(1, (D.UnderMinimum("items")))
      -- The next round sees the item at or over what a vendor pays: no row, and nothing under.
      assert.is_nil(D.LiveBest(3021, { { unit = 2500, qty = 1, vendor = 2426 } }, clock))
      D.LiveKeep({ [3021] = true })
      assert.equal(0, (D.UnderMinimum("items")))
    end)

    it("shows a sighting the minimum turned away once the minimum comes down, and stops counting it", function()
      saved.items = {}
      D.Rows(clock)
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))
      assert.equal(1, (D.UnderMinimum("items")))
      sniper.foreverMinimumProfitCopper = 200
      D.Refresh(clock)
      assert.is_not_nil(rowOf(3021))
      assert.equal(0, (D.UnderMinimum("items")))
    end)

    it("is a patch's as a build's: by item, never twice", function()
      D.Rows(clock)
      assert.equal(1, (D.UnderMinimum("items")))
      -- A browse pass reads the blade a silver cheaper: the patch builds its row again, still under.
      D.OnBrowsePass({ [BLADE] = { floor = 1900, qty = 1, kind = "wide" } }, false)
      assert.is_true(D.Refresh(clock))
      assert.equal(1, (D.UnderMinimum("items")))
      -- At 5s: 45s the piece, over 40s, on the board and counted no more.
      D.OnBrowsePass({ [BLADE] = { floor = 500, qty = 1, kind = "wide" } }, false)
      D.Refresh(clock)
      assert.is_not_nil(rowOf(BLADE))
      assert.equal(0, (D.UnderMinimum("items")))
    end)

    it("counts only what makes a given amount, the fold's and the live sightings' alike", function()
      D.Rows(clock)                                           -- the blade makes 30s
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))       -- 226c
      assert.equal(2, (D.UnderMinimum("items")))
      assert.equal(2, (D.UnderMinimum("items", 226)))
      assert.equal(1, (D.UnderMinimum("items", 227)))
      assert.equal(1, (D.UnderMinimum("items", 3000)))
      assert.equal(0, (D.UnderMinimum("items", 3001)))
    end)

    it("holds an item's amount to one piece of it, as its row is", function()
      -- 53 swords at 6c each: 318c the row, 6c the press.
      vendor[2495] = 506
      saved.items = { [BLADE] = "500,53,1,;0x53" }
      D.Rows(clock)
      assert.equal(1, (D.UnderMinimum("items", 6)))
      assert.equal(0, (D.UnderMinimum("items", 7)))
    end)

    it("is 0 without a scan, and on retail", function()
      saved = nil
      assert.same({ 0, 4000 }, { D.UnderMinimum("items") })
      GC.ForeverScan.Enabled = function() return false end
      assert.equal(0, (D.UnderMinimum("commodities")))
    end)
  end)

  -- The empty board's button (GC.Sniper's "Show deals from 10s") and the ALL ITEMS menu.
  describe("a lower minimum", function()
    it("is 10s for ITEMS while something under the minimum makes that much", function()
      D.Rows(clock)
      assert.equal(1000, D.LowerMinimum("items"))
    end)

    it("is the built-in 20c when nothing found makes 10s, and none when nothing makes that either", function()
      saved.items = {}
      D.Rows(clock)
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))       -- 226c
      assert.equal(20, D.LowerMinimum("items"))
      assert.is_nil(D.Live(3021, 2411, 1, 2426, clock))       -- 15c
      assert.equal(1, (D.UnderMinimum("items")))
      assert.is_nil(D.LowerMinimum("items"))
    end)

    it("is never at or over the minimum in force", function()
      sniper.foreverMinimumProfitCopper = 1000
      saved.items = {}
      D.Rows(clock)
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))
      assert.equal(20, D.LowerMinimum("items"))
      sniper.foreverMinimumProfitCopper = nil                 -- the built-in 20c
      D.Refresh(clock)
      assert.is_nil(D.LowerMinimum("items"))
    end)

    it("is the built-in 20c for COMMODITIES, whose buys make less", function()
      sniper.foreverCommodityMinimumProfitCopper = 4000
      D.Rows(clock)
      assert.equal(20, D.LowerMinimum("commodities"))
    end)

    it("is none without a scan", function()
      saved = nil
      assert.is_nil(D.LowerMinimum("items"))
    end)

    it("set, brings the rows up at the next refresh, with no new sighting", function()
      saved.items = { [BLADE] = BLADE_ENTRY }
      D.Rows(clock)
      assert.is_nil(D.Live(3021, 10000, 1, 12426, clock))     -- 24s26c
      assert.equal(0, #D.Rows(clock))
      assert.is_true(D.SetMinimum("items", D.LowerMinimum("items")))
      assert.equal(1000, sniper.foreverMinimumProfitCopper)
      assert.equal(20, sniper.foreverCommodityMinimumProfitCopper) -- the other board keeps its own
      D.Refresh(clock)
      assert.is_not_nil(rowOf(BLADE))
      assert.is_not_nil(rowOf(3021))
    end)

    it("refuses an amount that is none, and writes nothing without a save", function()
      assert.is_false(D.SetMinimum("items", -1))
      assert.is_false(D.SetMinimum("items", "10s"))
      assert.equal(4000, sniper.foreverMinimumProfitCopper)
      GC.db = nil
      assert.is_false(D.SetMinimum("items", 1000))
    end)

    it("is picked from a short list that always holds the one in force", function()
      assert.same({ 20, 500, 1000, 2500, 4000, 5000, 10000 }, D.MinimumChoices("items")) -- 40s typed in Settings
      sniper.foreverMinimumProfitCopper = 2500
      assert.same({ 20, 500, 1000, 2500, 5000, 10000 }, D.MinimumChoices("items"))
      sniper.foreverMinimumProfitCopper = 30000
      assert.same({ 20, 500, 1000, 2500, 5000, 10000, 30000 }, D.MinimumChoices("items"))
    end)
  end)
end)
