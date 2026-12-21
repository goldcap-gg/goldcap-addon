local helper = require("spec.spec_helper")

describe("ForeverDeals", function()
  local GC, D, vendor, commodity

  local function ctx(over)
    local c = {
      vendorFor = function(id) return vendor[id] end,
      isCommodity = function(id) return commodity[id] end,
      depositFor = function() return nil end,
      minimumProfit = 20,
      watchPins = {},
    }
    for k, v in pairs(over or {}) do c[k] = v end
    return c
  end

  local function fold(items) return { at = 5000, items = items } end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/FullScan.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    D = GC.ForeverDeals
    vendor, commodity = {}, {}
  end)

  -- The owner's board (beta, 2026-09-27 11:13) showed five SAFE rows with no kind on them, one at a
  -- 2% discount, and read them as retail verdicts. Both kinds make exactly those figures.
  describe("the owner's board of 2026-09-27", function()
    it("a 2% discount is a vendor row: 32 at 49c, a vendor pays 50c, +1c each", function()
      vendor[1081], commodity[1081] = 50, true            -- Crisp Spider Meat
      local rows = D.Build(fold({ [1081] = "49,727,50,;0x32 1x695|0,1,2" }), ctx())
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("vendor", r.forever)
      assert.equal(32, r.qty); assert.equal(1568, r.capTotal); assert.equal(32, r.profit)
      assert.equal(2, math.floor(r.discount * 100 + 0.5))
    end)

    -- Resold as the Check resells (review 2026-11-06): one copper under the 15c level the buy
    -- leaves, 14c, not the AH value's 18c.
    it("a 44% discount is a market row: 165 at 10c, measured at 18c (half-way under its AH value), +3c each", function()
      vendor[765], commodity[765] = 1, true               -- Silverleaf; a vendor pays under the AH
      local rows = D.Build(fold({ [765] = "10,4062,200,;0x165 5x100 8x3797|0,8,15" }),
        ctx({ depositFor = function() return 0 end }))
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("market", r.forever)
      assert.equal(165, r.qty); assert.equal(1650, r.capTotal); assert.equal(544, r.profit) -- 14c x165 - 5% - 1650
      assert.equal(44, math.floor(r.discount * 100 + 0.5))
    end)
  end)

  -- A player and the owner, 2026-12-05: "Below vendor" offered Blinding Powder under the 1s25 the
  -- client answers for it, and no merchant would take a stack. The board's vendor price is
  -- GC.ForeverValue.VendorUnit, here with the client's answer kept as the owner's saved data kept
  -- it; the same answer for an item merchants do buy still makes its row.
  describe("an item no merchant buys", function()
    it("is never a Below vendor row, whatever the client answers for it", function()
      helper.loadModule("Core/ForeverValue.lua", GC)
      helper.loadModule("Data/ForeverNoVendor.lua", GC)
      GC.db = { foreverItemInfo = { [5530] = 125 * 8 + 1, [1081] = 125 * 8 + 1 } }
      commodity[5530], commodity[1081] = true, true
      local book = "49,727,50,;0x32 1x695|0,1,2"
      local function vendorFor(id) return GC.ForeverValue.VendorUnit(id, false) end
      assert.same({}, D.Build(fold({ [5530] = book }), ctx({ vendorFor = vendorFor })))
      local rows = D.Build(fold({ [1081] = book }), ctx({ vendorFor = vendorFor }))
      assert.equal(1, #rows)
      assert.equal("vendor", rows[1].forever)
    end)

    -- An item the list does not name (the game sent it at runtime, or a patch flagged it): the
    -- client's own answer (GC.ForeverValue.MerchantBuys) decides, and while it cannot say, no row.
    it("is never a Below vendor row when the client says no merchant buys it, nor before it can say", function()
      vendor[1081], commodity[1081] = 50, true
      local book = "49,727,50,;0x32 1x695|0,1,2"
      for _, case in ipairs({ { false, 0 }, { nil, 0 }, { true, 1 } }) do
        local rows = D.Build(fold({ [1081] = book }), ctx({ merchantBuys = function() return case[1] end }))
        assert.equal(case[2], #rows)
      end
    end)
  end)

  -- ClickUp 869fpab6a: once goldcap.gg reads what the house sold, a market row is measured against
  -- the price lots sold at, only for what sells, and takes no more than two days of it.
  describe("Build, measured against what sold", function()
    -- 30 units at 50c under 170 at 100c: the cheap lot holds over a tenth of the units, so it IS
    -- the AH value, and two prices are under the thin-market guard's three (review 2026-11-07).
    local UNDERCUT = "50,200,10,;0x30 50x170|50,50,2"
    local function sold(sales, perDay, median)
      return function() return { units = perDay * 7, sales = sales, median = median or 100, p25 = 95, perDay = perDay, hours = 168 } end
    end

    it("finds a big undercut the listings alone never show", function()
      commodity[1] = true
      assert.equal(0, #D.Build(fold({ [1] = UNDERCUT }), ctx({ depositFor = function() return 0 end })))
      local rows = D.Build(fold({ [1] = UNDERCUT }), ctx({ depositFor = function() return 0 end, salesFor = sold(300, 120) }))
      assert.equal(1, #rows)
      local r = rows[1]
      assert.same({ "market", 30, 1500, 100, "sold", 120, 30 },
        { r.forever, r.qty, r.capTotal, r.refUnit, r.refSource, r.soldPerDay, r.maxUnits })
      assert.equal(1321, r.profit) -- resold at 99c, under the 100c level left: 2970 - 149 cut - 1500
    end)

    it("lists nothing sold under 40 times a day, however cheap", function()
      commodity[765] = true
      local silverleaf = { [765] = "10,4062,200,;0x165 5x100 8x3797|0,8,15" }
      local zero = function() return 0 end
      assert.equal(1, #D.Build(fold(silverleaf), ctx({ depositFor = zero })))  -- no tape: the listings
      -- A week of tape: 279 sales is 39.9 a day, 280 is 40.
      assert.equal(0, #D.Build(fold(silverleaf), ctx({ depositFor = zero, salesFor = sold(279, 700, 30) })))
      assert.equal(1, #D.Build(fold(silverleaf), ctx({ depositFor = zero, salesFor = sold(280, 700, 30) })))
      -- Two days of tape: 80 sales is 40 a day already.
      assert.equal(1, #D.Build(fold(silverleaf), ctx({ depositFor = zero,
        salesFor = function() return { units = 1400, sales = 80, median = 30, perDay = 700, hours = 48 } end })))
      assert.equal(0, #D.Build(fold(silverleaf), ctx({ depositFor = zero,
        salesFor = function() return { units = 0, sales = 0, perDay = 0 } end })))
    end)

    -- 30 units at 80c under 170 at 100c, sold at 100c: 80% of what it sells for.
    it("takes a lot at up to 85% of the sold price for an item sold 100 times a day, 70% for a slower one", function()
      commodity[1] = true
      local zero = function() return 0 end
      local near = { [1] = "80,200,10,;0x30 20x170|80,80,2" }
      -- A week of tape: 699 sales is 99.9 a day, 700 is 100.
      assert.equal(0, #D.Build(fold(near), ctx({ depositFor = zero, salesFor = sold(699, 120) })))
      local rows = D.Build(fold(near), ctx({ depositFor = zero, salesFor = sold(700, 120) }))
      assert.equal(1, #rows)
      assert.same({ "market", 30, 2400, 100 }, { rows[1].forever, rows[1].qty, rows[1].capTotal, rows[1].refUnit })
      assert.equal(421, rows[1].profit) -- resold at 99c: 2970 - 149 cut - 2400
      -- 86c is over the line for either.
      assert.equal(0, #D.Build(fold({ [1] = "86,200,10,;0x30 14x170|86,86,2" }), ctx({ depositFor = zero, salesFor = sold(700, 120) })))
    end)

    it("takes no more than a quarter of a day of what sells", function()
      commodity[1] = true
      local zero = function() return 0 end
      -- 119 a day: 29 units at most, and the cheapest level alone holds 30.
      assert.equal(0, #D.Build(fold({ [1] = UNDERCUT }), ctx({ depositFor = zero, salesFor = sold(300, 119) })))
      assert.equal(1, #D.Build(fold({ [1] = UNDERCUT }), ctx({ depositFor = zero, salesFor = sold(300, 120) })))
    end)
  end)

  -- Owner's evening of 2026-11-06: every full dump came back cut at 1023 rows, the browse pass
  -- priced 1525 items by their lowest price alone, and the board said "deals 0".
  describe("Build, floor-only entries (the server cut the full dump short)", function()
    it("makes a one-unit vendor row from an item's lowest price, and counts the floor-only entries", function()
      vendor[1], commodity[1] = 999, true
      local rows, _, _, floorOnly = D.Build(fold({ [1] = "500,2,,b;", [3] = "8,355,5,;0x5 1x10" }), ctx())
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("vendor", r.forever)
      assert.equal(1, r.qty); assert.equal(2, r.avail)          -- one unit proven, two listed
      assert.equal(500, r.unitPrice); assert.equal(499, r.profit)
      assert.equal(1, floorOnly)
    end)

    it("tells the readout when at least half the scan's items had only their lowest price", function()
      GC.ForeverScan = { Enabled = function() return true end,
        Fold = function() return GC._fold end }
      GC.ForeverValue = { VendorUnit = function() return nil end, CommodityDepositUnit = function() return nil end }
      GC.db = { settings = { sniper = {} }, commodityByItem = {} }
      GC._fold = { at = 5000, rev = 1, itemCount = 3,
        items = { [1] = "500,2,,b;", [2] = "600,2,,b;", [3] = "8,355,5,;0x5 1x10" } }
      D.Rows(6000)
      assert.is_true(D.MostlyFloors())
      GC._fold = { at = 7000, rev = 2, itemCount = 3,
        items = { [1] = "500,2,,b;", [2] = "8,355,5,;0x5", [3] = "8,355,5,;0x5 1x10" } }
      D.Rows(8000)
      assert.is_false(D.MostlyFloors())
    end)

    it("wants the minimum profit from that one unit", function()
      vendor[1], commodity[1] = 510, true
      assert.equal(0, #D.Build(fold({ [1] = "500,2000,,b;" }), ctx()))   -- +10c, not 20c
    end)

    local function crowd(value, at)
      return function() return { value = value, source = "crowd", at = at, scanners = 3 } end
    end

    it("measures a commodity's lowest price against the crowd's AH value: one unit", function()
      commodity[2] = true
      local rows = D.Build(fold({ [2] = "300,40,,b;" }),
        ctx({ depositFor = function() return 10 end, referenceFor = crowd(1000, 4000) }))
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("market", r.forever)
      assert.equal(1, r.qty); assert.equal("crowd", r.refSource)
      assert.equal(1000 - 50 - 300 - 10, r.profit)                     -- resold at 1000, 5% cut, deposit
    end)

    it("never measures it against its own figure, a crowd much older than the scan, or a thin book", function()
      commodity[2] = true
      local deposit = function() return 0 end
      local entry = { [2] = "300,40,,b;" }
      assert.equal(0, #D.Build(fold(entry), ctx({ depositFor = deposit,
        referenceFor = function() return { value = 1000, source = "own" } end })))
      assert.equal(0, #D.Build(fold(entry), ctx({ depositFor = deposit,
        referenceFor = crowd(1000, 5000 - D.C.FLOOR_CROWD_MAX_AGE_SECONDS - 1) })))
      assert.equal(1, #D.Build(fold(entry), ctx({ depositFor = deposit,
        referenceFor = crowd(1000, 5000 - D.C.FLOOR_CROWD_MAX_AGE_SECONDS) })))
      assert.equal(0, #D.Build(fold({ [2] = "300,19,,b;" }), ctx({ depositFor = deposit,
        referenceFor = crowd(1000, 4000) })))                              -- under 20 units listed
      assert.equal(0, #D.Build(fold(entry), ctx({ depositFor = deposit,     -- the crowd saw under 20
        referenceFor = function() return { value = 1000, source = "crowd", at = 4000, scanners = 1, qty = 19 } end })))
    end)
  end)

  describe("Build, a lot under the vendor price on an item that resells for far more", function()
    -- 5 at 8c, 100 at 20c, 300 at 1s; a vendor pays 13c and it sells at 1s, 420 a day.
    local DEEP = "8,405,5,;0x5 12x100 80x300|12,92,3"
    local sells = function() return { sales = 300, median = 100, perDay = 420, hours = 168 } end

    it("is the market row when that pays more than the five units a vendor would take", function()
      vendor[2589], commodity[2589] = 13, true
      local rows = D.Build(fold({ [2589] = DEEP }),
        ctx({ depositFor = function() return 0 end, salesFor = sells }))
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("market", r.forever)
      assert.equal(105, r.qty)          -- the vendor's 5 and the 100 at 20c
      assert.equal(2040, r.capTotal)
      assert.equal(7835, r.profit)      -- 99c x105 - 5% - 2040
    end)

    it("stays the vendor row when the resale pays less", function()
      vendor[2589], commodity[2589] = 13, true
      local rows = D.Build(fold({ [2589] = DEEP }), ctx({ depositFor = function() return 0 end,
        salesFor = function() return { sales = 300, median = 100, perDay = 1, hours = 168 } end }))
      assert.equal(1, #rows)
      assert.equal("vendor", rows[1].forever)
      assert.equal(25, rows[1].profit)
    end)
  end)

  describe("Build, kind vendor", function()
    -- Linen-shaped: 8c x5, 9c x10, 12c x40, 13c x100, 15c x200; a vendor pays 13c.
    local LINEN = "8,355,5,;0x5 1x10 3x40 1x100 2x200"

    it("lists the levels strictly under the vendor price, with the exact cost and profit", function()
      vendor[2589], commodity[2589] = 13, true
      local rows, missing = D.Build(fold({ [2589] = LINEN }), ctx())
      assert.equal(0, #missing)
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("vendor", r.forever)
      assert.equal(12, r.ceiling)        -- vendor - 1
      assert.equal(13, r.refUnit)
      assert.equal(8, r.unitPrice)       -- the cheapest level
      assert.equal(55, r.qty)            -- 5 + 10 + 40
      assert.equal(355, r.avail)
      assert.equal(610, r.capTotal)      -- 40 + 90 + 480
      assert.equal(105, r.profit)        -- 5*5 + 4*10 + 1*40, no cut, no fee
      assert.equal(105, r.estProfit)
      assert.equal(13, r.mv)
      assert.is_true(math.abs(r.discount - (1 - 8 / 13)) < 1e-9)
      assert.is_true(r.isCommodity)
      assert.equal("commodities", r.board)
      assert.equal("WATCH", r.status); assert.equal("Check", r.action)
      assert.is_false(r.buyable); assert.is_true(r.stale)
      assert.equal("live_verification_required", r.reason)
    end)

    it("makes no row when nothing is under the vendor price", function()
      vendor[4000] = 20
      assert.equal(0, #D.Build(fold({ [4000] = "20,10,1,;0x10" }), ctx()))
    end)

    it("makes no row under the Forever minimum, and one when the player lowered theirs", function()
      vendor[3000] = 10
      local f = fold({ [3000] = "9,3,1,;0x3" })            -- 3 units x 1c profit = 3c
      assert.equal(0, #D.Build(f, ctx()))
      assert.equal(1, #D.Build(f, ctx({ minimumProfit = 1 })))
    end)

    it("never guesses a vendor price: no row, and the item is named as missing", function()
      local rows, missing = D.Build(fold({ [2589] = LINEN }), ctx())
      assert.equal(0, #rows)
      assert.same({ 2589 }, missing)
    end)

    it("puts known non-commodities and gear on the Items board, unknown on Commodities", function()
      vendor[10], vendor[11], vendor[12] = 500, 500, 500
      commodity[10], commodity[11] = false, nil
      local rows = D.Build(fold({ [10] = "100,1,1,;0x1", [11] = "100,1,1,;0x1", [12] = "100,1,1,g;0x1" }), ctx())
      local board = {}
      for _, r in ipairs(rows) do board[r.itemID] = r.board end
      assert.equal("items", board[10])
      assert.equal("commodities", board[11])
      assert.equal("items", board[12])   -- the fold's gear flag
    end)

    -- Review, 2026-11-06: an Items-board buy is one lot (PlaceBid), so the minimum profit per buy
    -- is met by one lot or not at all. 53 Training Swords at 6c profit each summed to 318c.
    describe("the minimum profit per buy on the Items board", function()
      local SWORDS = "94,53,53,g;0x53"                    -- 53 lots of one, 94c each

      it("refuses gear whose every lot makes less than the minimum, however many lots there are", function()
        vendor[2495] = 100
        assert.equal(0, #D.Build(fold({ [2495] = SWORDS }), ctx()))
      end)

      it("lists it once one lot clears the minimum, with the row's totals as they were", function()
        vendor[2495] = 100
        local rows = D.Build(fold({ [2495] = SWORDS }), ctx({ minimumProfit = 6 }))
        assert.equal(1, #rows)
        assert.equal("items", rows[1].board)
        assert.equal(53, rows[1].qty)
        assert.equal(318, rows[1].profit)
        assert.equal(318, rows[1].estProfit)
      end)

      it("measures the cheapest lot: one lot clearing the minimum lists the whole row", function()
        vendor[2495] = 100
        local rows = D.Build(fold({ [2495] = "70,11,11,g;0x1 24x10" }), ctx()) -- 30c, then 10 at 6c
        assert.equal(1, #rows)
        assert.equal(90, rows[1].profit)
      end)

      it("holds a known non-commodity that is not gear to one lot too", function()
        vendor[6000], commodity[6000] = 100, false
        assert.equal(0, #D.Build(fold({ [6000] = "94,53,53,;0x53" }), ctx()))
      end)

      it("keeps the summed rule for a commodity, whose one buy takes many units", function()
        vendor[6000], commodity[6000] = 100, true
        local rows = D.Build(fold({ [6000] = "99,30,3,;0x30" }), ctx())  -- 30 units at 1c profit each
        assert.equal(1, #rows)
        assert.equal("commodities", rows[1].board)
      end)

      it("keeps the summed rule for an item the client has not named yet, rather than wait", function()
        vendor[6000] = 100
        local rows, _, unsure = D.Build(fold({ [6000] = "94,53,53,;0x53" }), ctx())
        assert.equal(1, #rows)
        assert.equal("commodities", rows[1].board)
        assert.same({ 6000 }, unsure)
      end)

      it("still lists a pinned item, as BoardAdmits does everywhere", function()
        vendor[2495] = 100
        assert.equal(1, #D.Build(fold({ [2495] = SWORDS }), ctx({ watchPins = { 2495 } })))
      end)
    end)

    it("skips garbage", function()
      vendor[2] = 999
      assert.equal(0, #D.Build(fold({ [2] = "junk" }), ctx()))
    end)

    it("keeps the hundred best per board", function()
      local items = {}
      for id = 1, 150 do
        items[id] = ("%d,1,1,;0x1"):format(100)
        vendor[id] = 100 + id              -- profit grows with id
        commodity[id] = true
      end
      local rows = D.Build(fold(items), ctx())
      assert.equal(100, #rows)
      assert.equal(150, rows[1].itemID)
    end)
  end)

  describe("Build, kind market", function()
    -- 30c x3, 40c x3, 100c x24, 110c x30, 120c x40: 100 units, p25 100c, p50 110c, five levels.
    -- AH value 100c: the cheapest tenth (10 units) reaches the 1s band; the six cheap units do not.
    local WOOL = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5"

    -- ctx() with a deposit of 2c a unit for a post, the answer GC.ForeverValue.CommodityDeposit
    -- gives a commodity whose post is past the 1s floor.
    local function marketCtx(over)
      local o = { depositFor = function(_, quantity) return 2 * quantity end }
      for k, v in pairs(over or {}) do o[k] = v end
      return ctx(o)
    end

    it("lists the levels at or under 70% of the AH value, net of the cut and the deposit", function()
      commodity[2592] = true
      local rows, missing = D.Build(fold({ [2592] = WOOL }), marketCtx())
      assert.same({ 2592 }, missing)          -- no vendor price: asked for, and market still judged
      local r = rows[1]
      assert.equal("market", r.forever)
      assert.equal(70, r.ceiling)             -- min(floor(100 * 0.70), 95 - 1)
      assert.equal(100, r.refUnit)            -- the AH value, not the half-way 1s10c
      assert.equal(6, r.qty)
      assert.equal(210, r.capTotal)
      assert.equal(342, r.profit)             -- under the 1s level left: 99c x6 = 594, -30 cut, -210, -12 deposit
      assert.equal(2, r.depositUnit)
      assert.is_true(math.abs(r.discount - 0.7) < 1e-9)
      assert.equal(99, r.exitUnit)            -- the stress exit the profit is priced at
      assert.equal(600 - 30 - 210 - 12, r.targetProfit)   -- the same 6 sold at the AH value
    end)

    -- The owner's beta board (WoW: Forever, 2026-09-27 11:23): Linen Cloth "Under market", 73% off,
    -- +2g29s, from 4,843 units at 66-82c while half the units listed asked 3s or more -- asks
    -- nobody pays. Measured against its AH value (82c) the cheapest lots are ordinary stock.
    it("makes no row of ordinary stock under an inflated half-way price (Linen: 66c, AH value 82c, p50 3s)", function()
      commodity[2589], vendor[2589] = true, 13
      -- 66c x300, 70c x100, 82c x200, 90c x300, 100c x500 of 4,843; p25 1s50c, p50 3s, 40 prices.
      local linen = "66,4843,900,;0x300 4x100 12x200 8x300 10x500|84,234,40"
      local e = GC.ForeverFold.Decode(linen)
      assert.equal(82, e.value); assert.equal(300, e.p50)
      assert.equal(0, #D.Build(fold({ [2589] = linen }), marketCtx({ depositFor = function() return 1 end })))
    end)

    it("still finds a few lots 30% under a thick AH-value band", function()
      commodity[4] = true
      -- 70c x30 under 600 units at 1s and 370 at 1s01c: AH value 1s, half-way 1s.
      local rows = D.Build(fold({ [4] = "70,1000,40,;0x30 30x600 1x370|30,30,3" }), marketCtx())
      assert.equal(1, #rows)
      local r = rows[1]
      assert.equal("market", r.forever)
      assert.equal(100, r.refUnit); assert.equal(70, r.ceiling)
      assert.equal(30, r.qty); assert.equal(661, r.profit)   -- 99c x30 = 2970, -149 cut, -2100, -60 deposit
    end)

    -- The owner's board (WoW: Forever, 2026-11-07): two Rough Crocolisk Scales, a grey, at 2s
    -- "Under market" against 80 more listed at 4s43 and up that nobody buys.
    it("makes no market row of a poor (grey) item, nor of one whose quality has not loaded", function()
      commodity[2592] = true
      local quality = {}
      local c = marketCtx({ qualityFor = function(id) return quality[id] end })
      assert.equal(0, #D.Build(fold({ [2592] = WOOL }), c))     -- not loaded yet
      quality[2592] = 0
      assert.equal(0, #D.Build(fold({ [2592] = WOOL }), c))     -- poor
      quality[2592] = 1
      local rows = D.Build(fold({ [2592] = WOOL }), c)          -- common
      assert.equal(1, #rows); assert.equal("market", rows[1].forever)
    end)

    -- The player's lowest item quality (settings.sniper.lowestQuality, Common when unset) in place
    -- of the Common that was written in: a pin is listed whatever its quality.
    it("holds a market row to the player's lowest item quality, a pin excepted", function()
      commodity[2592] = true
      local function c(over)
        local o = { qualityFor = function() return 2 end }
        for k, v in pairs(over) do o[k] = v end
        return marketCtx(o)
      end
      assert.equal(1, #D.Build(fold({ [2592] = WOOL }), c({ lowestQuality = 2 })))
      assert.equal(0, #D.Build(fold({ [2592] = WOOL }), c({ lowestQuality = 3 })))
      assert.equal(1, #D.Build(fold({ [2592] = WOOL }), c({ lowestQuality = 3, watchPins = { 2592 } })))
      assert.equal(1, #D.Build(fold({ [2592] = WOOL }), c({ lowestQuality = 0, qualityFor = function() return 0 end })))
      assert.equal(0, #D.Build(fold({ [2592] = WOOL }), c({ lowestQuality = 0, qualityFor = function() return nil end })))
    end)

    it("still lists a poor item bought under what a vendor pays for it", function()
      commodity[2592], vendor[2592] = true, 41
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx({ qualityFor = function() return 0 end }))
      assert.equal(1, #rows); assert.equal("vendor", rows[1].forever)
    end)

    -- The owner's board of 2026-11-07: 47 units at 40s measured against a crowd AH value of 79s98
    -- the crowd took from two units listed.
    it("takes no crowd AH value from a book of under 20 units: the item's own stands instead", function()
      commodity[2592] = true
      local function crowdOf(qty)
        return function() return { value = 1000, source = "crowd", scanners = 1, at = 6000, qty = qty } end
      end
      local thin = D.Build(fold({ [2592] = WOOL }), marketCtx({ referenceFor = crowdOf(19) }))
      assert.equal(1, #thin)
      assert.equal(100, thin[1].refUnit); assert.equal("own", thin[1].refSource)
      local thick = D.Build(fold({ [2592] = WOOL }), marketCtx({ referenceFor = crowdOf(20) }))
      assert.equal(1000, thick[1].refUnit); assert.equal("crowd", thick[1].refSource)
    end)

    it("takes the resale when both hold and it pays more", function()
      -- A vendor pays 41c: 6 units make 36c there. Resold under the 1s level they make far more.
      commodity[2592], vendor[2592] = true, 41
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx())
      assert.equal(1, #rows)
      assert.equal("market", rows[1].forever)
      assert.is_true(rows[1].profit > 36)
    end)

    it("prefers a vendor deal when both hold and it pays no less", function()
      -- A vendor pays 95c: the same 6 units make 360c there, more than their resale.
      commodity[2592], vendor[2592] = true, 95
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx())
      assert.equal(1, #rows)
      assert.equal("vendor", rows[1].forever)
      assert.equal(360, rows[1].profit)
    end)

    it("falls through to a market row when the vendor row fails the minimum profit", function()
      -- vendor 31: only the 30c level qualifies (3 units * 1c profit = 3c), under the 20c minimum.
      commodity[2592], vendor[2592] = true, 31
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx())
      assert.equal(1, #rows)
      assert.equal("market", rows[1].forever)
    end)

    it("emits nothing when neither the vendor nor the market row clears the minimum", function()
      -- Same too-small vendor row as above, and the market candidate is refused too (no deposit).
      commodity[2592], vendor[2592] = true, 31
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx({ depositFor = function() return nil end }))
      assert.equal(0, #rows)
    end)

    it("needs 20 units, 3 price levels, a known commodity and a deposit", function()
      commodity[1], commodity[2], commodity[3], commodity[4] = true, true, nil, true
      local f = fold({
        [1] = "30,19,5,;0x1 60x4 10x5 10x5 10x4|60,70,5",   -- 19 units
        [2] = "30,100,2,;0x5 70x95|70,70,2",                  -- 2 levels
        [3] = WOOL,                                           -- commodity unknown
      })
      local rows, _, unsure = D.Build(f, marketCtx())
      assert.equal(0, #rows)
      assert.same({ 3 }, unsure)                              -- waiting on the client's answer
      assert.equal(0, #D.Build(fold({ [4] = WOOL }), marketCtx({ depositFor = function() return nil end })))
    end)

    -- The client answers "is this a commodity" by item key, and an uncached key is a server
    -- request (UI/SniperFrame.lua, getKeyInfo). A fold holds a couple of thousand items; the
    -- question goes only to an item with a row to place or lots under its market, never to
    -- gear (never a commodity), and once per item.
    it("asks whether an item is a commodity only where a row hangs on the answer", function()
      local asked = {}
      local function counting(id) asked[id] = (asked[id] or 0) + 1; return commodity[id] end
      commodity[1], commodity[2], commodity[3] = true, true, true
      vendor[4] = 500
      local rows, _, unsure = D.Build(fold({
        [1] = WOOL,                                           -- lots under its market: asked
        [2] = "100,100,3,;0x40 10x30 10x30|10,10,3",          -- nothing under 70c of 1s: not asked
        [3] = "30,100,5,g;0x3 10x3 60x24 10x30 10x40|70,80,5", -- gear: not asked
        [4] = "100,1,1,;0x1",                                 -- a vendor row to place: asked, unknown
      }), marketCtx({ isCommodity = counting }))
      assert.same({ [1] = 1, [4] = 1 }, asked)
      assert.equal(2, #rows)
      assert.same({ 4 }, unsure)
    end)

    it("makes no market row from a version-1 fold", function()
      commodity[2592] = true
      assert.equal(0, #D.Build(fold({ [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40" }), marketCtx()))
    end)

    -- WoW: Forever charges a post at least 1s, whatever its size (owner's client, 2026-11-07:
    -- Linen Cloth 1s for 1 unit, 1s for 10, 2s for 100). Taken once per unit, that floor sank
    -- every cheap commodity: 6 units here would have paid 6s.
    it("takes the deposit once for the post the buy makes, so a 1s floor does not sink a cheap stack", function()
      commodity[5] = true
      local asked = {}
      local rows = D.Build(fold({ [5] = WOOL }), marketCtx({ depositFor = function(_, quantity)
        asked[#asked + 1] = quantity
        return math.max(100, 2 * quantity)
      end }))
      assert.same({ 3, 6 }, asked)            -- one quote per buy the board weighs
      local r = rows[1]
      assert.equal(70, r.ceiling)             -- the deposit no longer comes off a unit's price
      assert.equal(6, r.qty)
      assert.equal(254, r.profit)             -- 99c x6 = 594, -30 cut, -210, -100 for the one post
      assert.equal(17, r.depositUnit)         -- 100c over 6 units, rounded up
    end)

    it("measures against the half-way price when a reference's is the lower of the two", function()
      commodity[2592] = true
      local rows = D.Build(fold({ [2592] = WOOL }), marketCtx({
        referenceFor = function() return { value = 100, p50 = 80, source = "crowd", scanners = 2 } end,
      }))
      assert.equal(80, rows[1].refUnit); assert.equal(56, rows[1].ceiling)
    end)

    -- AH value not a multiple of 20, so 0.70 x value and 0.95 x value are not already whole
    -- numbers: a math.floor dropped from either formula would leave the ceiling non-integer or a
    -- copper too high, and these three fail on it. Each book: 4 + 4 cheap units under 92 at the
    -- AH value, which the cheapest tenth (10 units) reaches.

    it("floors the 0.70 x value share (AH value 37, the deposit branch not binding)", function()
      -- floor(37 * 0.70) = 25 (37 * 0.7 = 25.9); net - deposit - 1 = 35 - 0 - 1 = 34 does not bind.
      commodity[6] = true
      local f = fold({ [6] = "10,100,3,;0x4 15x4 12x92|27,27,3" })  -- 10c x4, 25c x4, 37c x92
      local rows = D.Build(f, marketCtx({ depositFor = function() return 0 end }))
      assert.equal(25, rows[1].ceiling)
      assert.equal(8, rows[1].qty)           -- the 10c and 25c levels
      assert.equal(133, rows[1].profit)      -- under the 37c level left: 36c x8 = 288, -15 cut, -140
    end)

    it("floors the 0.70 x value share and pays one post's deposit (AH value 101)", function()
      -- floor(101 * 0.70) = 70 (101 * 0.7 = 70.7); net - 1 = 95 - 1 = 94 does not bind.
      commodity[7] = true
      local f = fold({ [7] = "20,100,3,;0x4 40x4 41x92|81,81,3" })  -- 20c x4, 60c x4, 101c x92
      local rows = D.Build(f, marketCtx({ depositFor = function() return 32 end }))
      assert.equal(70, rows[1].ceiling)
      assert.equal(8, rows[1].qty)           -- the 20c and 60c levels
      assert.equal(408, rows[1].profit)      -- under the 101c level left: 100c x8 = 800, -40 cut, -320, -32
    end)

    it("floors the 0.70 x value share again at a larger scale (AH value 143)", function()
      -- floor(143 * 0.70) = 100 (143 * 0.7 = 100.1); net - deposit - 1 = 135 - 0 - 1 = 134 does not bind.
      commodity[8] = true
      local f = fold({ [8] = "50,100,3,;0x4 50x4 43x92|93,93,3" })  -- 50c x4, 100c x4, 143c x92
      local rows = D.Build(f, marketCtx({ depositFor = function() return 0 end }))
      assert.equal(100, rows[1].ceiling)
      assert.equal(8, rows[1].qty)           -- the 50c and 100c levels
      assert.equal(479, rows[1].profit)      -- under the 143c level left: 142c x8 = 1136, -57 cut, -600
    end)
  end)

  -- ClickUp 1an60dzy9nt: an item that is not a commodity, measured against what it sold for
  -- (GC.ForeverItemMarket). Gear is the gear loop's, per version; the fold holds versions together.
  describe("Build, an item under what it sells for", function()
    local function sold(sales, median)
      return function() return { units = sales, sales = sales, median = median, p25 = median, hours = 168, perDay = sales / 7 } end
    end
    local function c(over)
      local base = { salesFor = sold(70, 1000), qualityFor = function() return 2 end }
      for k, v in pairs(over or {}) do base[k] = v end
      return ctx(base)
    end

    it("lists the lots at half the median or under, resold at 90% of it after the cut and a deposit", function()
      commodity[5762], vendor[5762] = false, 100
      local rows = D.Build(fold({ [5762] = "400,3,3,;0x1 100x1 600x1" }), c())  -- 400, 500, 1100
      assert.equal(1, #rows)
      local r = rows[1]
      assert.same({ "market", "items", true, 1000, 500, 2, 900 }, { r.forever, r.board, r.item, r.refUnit, r.ceiling, r.qty, r.exitUnit })
      assert.equal(20, r.depositUnit)            -- 20% of the 100c vendor price, one 8-hour post
      assert.equal(2 * (900 - 45 - 20) - 900, r.profit)
      assert.equal(900 - 45 - 20 - 400, r.firstProfit)
      assert.same({ 10, 5, "sold" }, { r.soldPerDay, r.maxUnits, r.refSource }) -- room: half a day's sales
      assert.equal(60, math.floor(r.discount * 100 + 0.5))
    end)

    it("counts on 90% of the price a quarter of its sales went under, and lists nothing that leaves no profit", function()
      commodity[5762], vendor[5762] = false, 100
      local function at(p25)
        return c({ salesFor = function() return { units = 70, sales = 70, median = 1000, p25 = p25, hours = 168, perDay = 10 } end })
      end
      local r = D.Build(fold({ [5762] = "400,1,1,;0x1" }), at(600))[1]
      assert.same({ 1000, 500, 540, 540 - 27 - 20 - 400 }, { r.refUnit, r.ceiling, r.exitUnit, r.firstProfit })
      assert.equal(0, #D.Build(fold({ [5762] = "400,1,1,;0x1" }), at(450)))
    end)

    it("takes no more than half a day of its sales, and has the resale beat the lot it leaves", function()
      commodity[5762] = false
      local rows = D.Build(fold({ [5762] = "300,3,3,;0x1 100x1 50x1" }), c({ salesFor = sold(35, 1000) })) -- 300, 400, 450
      local r = rows[1]
      assert.same({ 2, 449, 2 }, { r.maxUnits, r.exitUnit, r.qty })
      -- The player already holds one: room for one more, which the 400c lot it leaves undercuts.
      rows = D.Build(fold({ [5762] = "300,3,3,;0x1 100x1 50x1" }),
        c({ salesFor = sold(35, 1000), roomFor = function() return 2 - 1 end }))
      assert.same({ 1, 399 }, { rows[1].qty, rows[1].exitUnit })
      assert.equal(0, #D.Build(fold({ [5762] = "300,1,1,;0x1" }),
        c({ salesFor = sold(35, 1000), roomFor = function() return 0 end })))
    end)

    it("lists nothing sold under 35 times a week, over half its median, grey, or a commodity", function()
      commodity[5762] = false
      local cheap = { [5762] = "400,1,1,;0x1" }
      assert.equal(0, #D.Build(fold(cheap), c({ salesFor = sold(34, 1000) })))
      assert.equal(0, #D.Build(fold({ [5762] = "501,1,1,;0x1" }), c()))
      assert.equal(0, #D.Build(fold(cheap), c({ qualityFor = function() return 0 end })))
      commodity[5762] = true
      assert.equal(0, #D.Build(fold(cheap), c()))
    end)

    it("holds an item row to the player's lowest item quality as well", function()
      commodity[5762], vendor[5762] = false, 100
      local cheap = { [5762] = "400,1,1,;0x1" }
      assert.equal(1, #D.Build(fold(cheap), c({ lowestQuality = 2 })))
      assert.equal(0, #D.Build(fold(cheap), c({ lowestQuality = 3 })))
    end)

    it("leaves gear to the gear loop: a fold entry holds every version of it together", function()
      commodity[15210] = false
      assert.equal(0, #D.Build(fold({ [15210] = "400,1,1,g;0x1" }), c()))
    end)

    it("is admitted by what one press makes, and beats a vendor row only by paying more", function()
      commodity[5762], vendor[5762] = false, 450
      -- One lot at 400: a vendor pays 450 (+50 each); the resale makes 900 - 45 - 90 deposit - 400 = 365.
      local rows = D.Build(fold({ [5762] = "400,1,1,;0x1" }), c())
      assert.equal("market", rows[1].forever)
      -- With 400c the minimum, one press making 365c is not enough, and the 50c vendor row neither.
      assert.equal(0, #D.Build(fold({ [5762] = "400,1,1,;0x1" }), c({ minimumProfit = 400 })))
    end)
  end)

  describe("MinimumProfit", function()
    it("is 20c on either board unless the player set its field; retail's own field never applies", function()
      for _, board in ipairs({ "commodities", "items" }) do
        assert.equal(20, D.MinimumProfit({ minimumProfitCopper = 50000 }, board))
        assert.equal(20, D.MinimumProfit({}, board))
        assert.equal(20, D.MinimumProfit(nil, board))
        -- A retail minimum the player changed is a gold figure (1g at least): never Forever's.
        assert.equal(20, D.MinimumProfit({ minimumProfitCopper = 20000 }, board))
        assert.equal(20, D.MinimumProfit({ minimumProfitCopper = 0 }, board))
      end
    end)

    it("takes foreverMinimumProfitCopper for ITEMS once it holds a number, never for COMMODITIES", function()
      assert.equal(500, D.MinimumProfit({ foreverMinimumProfitCopper = 500, minimumProfitCopper = 30000 }, "items"))
      assert.equal(0, D.MinimumProfit({ foreverMinimumProfitCopper = 0, minimumProfitCopper = 30000 }, "items"))
      assert.equal(12, D.MinimumProfit({ foreverMinimumProfitCopper = 12.7 }, "items"))
      assert.equal(20, D.MinimumProfit({ foreverMinimumProfitCopper = -5, minimumProfitCopper = 30000 }, "items"))
      assert.equal(20, D.MinimumProfit({ foreverMinimumProfitCopper = 0 / 0 }, "items"))
      assert.equal(20, D.MinimumProfit({ foreverMinimumProfitCopper = 4000 }, "commodities"))
    end)

    it("takes foreverCommodityMinimumProfitCopper for COMMODITIES, never for ITEMS", function()
      local settings = { foreverCommodityMinimumProfitCopper = 7, foreverMinimumProfitCopper = 4000 }
      assert.equal(7, D.MinimumProfit(settings, "commodities"))
      assert.equal(4000, D.MinimumProfit(settings, "items"))
      assert.equal(0, D.MinimumProfit({ foreverCommodityMinimumProfitCopper = 0 }, "commodities"))
      assert.equal(20, D.MinimumProfit({ foreverCommodityMinimumProfitCopper = -1 }, "commodities"))
    end)

    it("refuses a call that names no board, rather than hand it either board's minimum", function()
      assert.has_error(function() D.MinimumProfit({}) end)
      assert.has_error(function() D.MinimumProfit({}, "deals") end)
    end)
  end)

  describe("Rows, CeilingFor, Drop, Due", function()
    local saved, requests, clock, realTime

    before_each(function()
      requests, clock = {}, 1000
      -- The client's clock: OnItemInfo reads it for whether a wait has run out.
      realTime = _G.time
      _G.time = function() return clock end
      saved = { at = 5000, items = { [2589] = "8,355,5,;0x5 1x10 3x40 1x100 2x200" } }
      GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
      GC.db = { settings = { sniper = { minimumProfitCopper = 50000, watchPins = {} } }, commodityByItem = { [2589] = true } }
      GC.ForeverValue = { VendorUnit = function(id) return vendor[id] end, CommodityDepositUnit = function() return nil end }
      _G.C_Item = { RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end }
    end)

    after_each(function() _G.C_Item, _G.time = nil, realTime end)

    it("answers nothing on retail", function()
      GC.ForeverScan.Enabled = function() return false end
      vendor[2589] = 13
      assert.is_false(D.Refresh(clock))
      assert.same({}, D.Rows(clock))
      assert.is_nil(D.CeilingFor(2589))
    end)

    it("asks for missing item data once, then builds the row a later rebuild can price", function()
      assert.equal(0, #D.Rows(clock))
      assert.same({ 2589 }, requests)
      assert.is_false(D.Due(clock + 1))
      D.Rows(clock + 1)
      assert.equal(1, #requests)           -- cached: no second request, no rebuild
      vendor[2589] = 13
      assert.is_false(D.Refresh(clock + 5)) -- loaded, but nothing said so yet
      D.OnItemInfo(2589)                   -- GET_ITEM_INFO_RECEIVED
      -- A render does not build for a vendor price (it may run in the auction house ticker);
      -- the board's own clock does, through Refresh.
      assert.equal(0, #D.Rows(clock + 5))
      assert.is_true(D.Refresh(clock + 5))
      assert.equal(1, #D.Rows(clock + 5))
      assert.equal(1, #requests)
      assert.is_false(D.Refresh(clock + 6)) -- nothing left to wait for
    end)

    -- Owner's client, 2026-11-13 (diag/deals-stutter-probe): the clock rebuilt the whole scan every
    -- 5 s while anything was outstanding, 90-130 ms a build, for a minute after every scan.
    it("builds an item it waits on again only once the client hands it over, and stops waiting", function()
      D.Rows(clock)
      assert.is_false(D.Refresh(clock + 5)) -- nothing arrived: nothing to build
      D.OnItemInfo(2589)                   -- arrived, still with no vendor price
      assert.is_true(D.Refresh(clock + 1))
      assert.is_false(D.Refresh(clock + 2)) -- the arrival was spent on that patch
      D.OnItemInfo(2589)                   -- the patch waits for it again, inside the same wait
      assert.is_true(D.Refresh(clock + 2))
      clock = clock + 40
      D.OnItemInfo(2589)                   -- asked 40 s ago: treated as no vendor price
      assert.is_false(D.Refresh(clock))
    end)

    -- Owner's client, 2026-12-09 (diag/ah-open-lag): an arrival rebuilt the whole board, 115-155 ms.
    it("builds again only the item an answer came for: every other row stays the one shown", function()
      vendor[2590] = 13
      saved = { at = 5000, items = { [2589] = saved.items[2589], [2590] = saved.items[2589] } }
      GC.db.commodityByItem[2590] = true
      local shown = D.Rows(clock)
      assert.equal(1, #shown)
      local other = shown[1]
      vendor[2589] = 13
      D.OnItemInfo(2589)
      assert.is_true(D.Refresh(clock + 1))
      local byItem = {}
      for _, r in ipairs(D.Rows(clock + 1)) do byItem[r.itemID] = r end
      assert.equal(8, byItem[2589].unitPrice)
      assert.equal(other, byItem[2590])
    end)

    -- GC.ForeverValue.MerchantBuys could not say while the client did not hold the item; it reads
    -- the answer when the item arrives (GC.ForeverValue.OnItemInfo), and the board builds the item
    -- again then, even past its own wait: a later build may find the item forgotten again.
    it("builds again an item whose merchant answer arrives, however long it has waited", function()
      vendor[2589] = 13
      local buys, arrived = nil, false
      GC.ForeverValue.MerchantBuys = function() return buys end
      GC.ForeverValue.OnItemInfo = function() return arrived end
      assert.equal(0, #D.Rows(clock))
      assert.same({ 2589 }, requests)
      clock = clock + 40                   -- past the board's wait
      buys, arrived = true, true
      D.OnItemInfo(2589)
      assert.is_true(D.Refresh(clock))
      assert.equal(1, #D.Rows(clock))
      assert.equal("vendor", D.Rows(clock)[1].forever)
    end)

    it("builds nothing for a merchant answer about an item the fold does not hold", function()
      vendor[2589] = 13
      assert.equal(1, #D.Rows(clock))
      GC.ForeverValue.OnItemInfo = function() return true end
      D.OnItemInfo(4242)
      assert.is_false(D.Refresh(clock + 5))
    end)

    it("is not made due by an item its last build did not wait for", function()
      vendor[2589] = 13
      assert.equal(1, #D.Rows(clock))
      D.OnItemInfo(2589)                   -- priced already: not waited for
      D.OnItemInfo(4242)                   -- not on the board at all
      assert.is_false(D.Refresh(clock + 5))
    end)

    it("rebuilds when a new fold lands", function()
      vendor[2589] = 13
      assert.equal(1, #D.Rows(clock))
      saved = { at = 6000, items = {} }
      assert.is_true(D.Due(clock + 1))
      assert.equal(0, #D.Rows(clock + 1))
    end)

    -- Final review I2b: Core/ForeverScan.lua's browse top-up can add items to a fold while
    -- keeping its `at` pinned to the dump's own honest stamp -- `at` alone can no longer tell
    -- every changed fold apart, so a same-`at` fold with a different `itemCount` must still
    -- count as due.
    it("rebuilds on a same-`at` fold whose itemCount moved, even though `at` did not", function()
      vendor[2589] = 13
      saved.itemCount = 1
      assert.equal(1, #D.Rows(clock))
      assert.is_false(D.Due(clock + 1))
      saved = { at = saved.at, itemCount = 2, items = saved.items }
      assert.is_true(D.Due(clock + 1))
    end)

    -- Review, 2026-11-06: a merge that only overwrote entries keeps both `at` and `itemCount`;
    -- the fold's `rev` (Core/ForeverScan.lua, bumped on every write) still moves.
    it("rebuilds on a fold whose rev moved while `at` and itemCount did not", function()
      vendor[2589] = 13
      saved = { at = 5000, itemCount = 1, rev = 3, items = saved.items }
      assert.equal(8, D.Rows(clock)[1].unitPrice)
      assert.is_false(D.Due(clock + 1))
      saved = { at = 5000, itemCount = 1, rev = 4, items = { [2589] = "9,350,4,;0x10 3x40 1x100 2x200" } }
      assert.is_true(D.Due(clock + 1))
      assert.equal(9, D.Rows(clock + 1)[1].unitPrice)
    end)

    it("brings a dropped row back when a write under the same `at` gives its item a newer entry", function()
      vendor[2589] = 13
      saved = { at = 5000, itemCount = 1, rev = 1, items = saved.items }
      D.Rows(clock)
      D.Drop(2589)
      saved = { at = 5000, itemCount = 1, rev = 2, items = { [2589] = "9,350,4,;0x10 3x40 1x100 2x200" } }
      assert.equal(1, #D.Rows(clock + 1))
    end)

    -- Review 2026-11-07: the count left after a partial buy lived on the row object, and the next
    -- rebuild (every 5 s while vendor prices load) made a new one from the same fold: whole again.
    it("keeps a partial buy's remainder through rebuilds from the same entry", function()
      vendor[2589] = 13
      saved = { at = 5000, itemCount = 1, rev = 1, items = saved.items }
      local row = D.Rows(clock)[1]
      assert.same({ 55, 610, 105 }, { row.qty, row.capTotal, row.profit })
      D.Bought(2589, 15)
      assert.equal(40, D.Rows(clock)[1].qty)
      saved = { at = 5000, itemCount = 1, rev = 2, items = saved.items } -- same entry, rebuilt
      row = D.Rows(clock + 1)[1]
      assert.same({ 40, 444, 76 }, { row.qty, row.capTotal, row.profit }) -- 610 and 105 x 40/55
      assert.equal(76, row.estProfit)
      D.Bought(2589, 40)                                                  -- the rest of it
      assert.equal(0, #D.Rows(clock + 1))
      saved = { at = 5000, itemCount = 1, rev = 3, items = saved.items }
      assert.equal(0, #D.Rows(clock + 2))
      -- The item's entry changed (a new scan saw it): its row is whole again.
      saved = { at = 5000, itemCount = 1, rev = 4, items = { [2589] = "9,350,4,;0x10 3x40 1x100 2x200" } }
      assert.equal(50, D.Rows(clock + 3)[1].qty)
    end)

    it("drops a row it cannot count a buy against", function()
      vendor[2589] = 13
      D.Rows(clock)
      D.Bought(2589, nil)
      assert.equal(0, #D.Rows(clock))
      D.Bought(4242, 3) -- no row for it: nothing to change
    end)

    -- A browse-only top-up keeps the saved entry of every item it shares with the fold: the lead
    -- the player just bought is still that entry, and must not come straight back.
    it("keeps a dropped row off through a write that kept its item's entry", function()
      vendor[2589], vendor[3000] = 13, 50
      saved = { at = 5000, itemCount = 1, rev = 1, items = saved.items }
      D.Rows(clock)
      D.Drop(2589)
      saved = { at = 5000, itemCount = 2, rev = 2,
        items = { [2589] = saved.items[2589], [3000] = "40,2,1,;0x2" } }
      local rows = D.Rows(clock + 1)
      assert.equal(1, #rows)
      assert.equal(3000, rows[1].itemID)
    end)

    -- The reviewer's case end to end (review, 2026-11-06): each scan's dump is read whole, and
    -- the player opens a Deals row while its browse pass runs, which aborts the pass.
    it("shows each fresh whole scan's prices when a Deals row aborted its browse pass", function()
      helper.loadModule("Core/Game.lua", GC)
      helper.loadModule("Core/ForeverGear.lua", GC)
      helper.loadModule("Core/ForeverScan.lua", GC)
      local store, timers, dumpRows, t = {}, {}, {}, 100000
      GC.ForeverScan.Enabled = function() return true end
      GC.ForeverScan.Fold = function() return store.fold end
      GC.ForeverValue.CommodityDeposit = function() return 0 end
      GC.db.commodityByItem[5471] = true
      local drv = {
        now = function() return t end,
        after = function(sec, fn) timers[#timers + 1] = { s = sec, fn = fn } end,
        replicate = function() return true end,
        numRows = function() return #dumpRows end,
        rowInfo = function(i) local r = dumpRows[i + 1]; if not r then return nil end; return r[1], r[2], r[3], r[4] end,
        isGear = function() return false end,
        startBrowse = function() return "started" end,
        store = function() return store end,
        passport = function() return { interface = 16001, region = 3, realm = "R", faction = "Horde" } end,
        notify = function() end,
      }
      local function scan(cheap, abort)
        store.requestedAt = nil
        dumpRows = {}
        for _ = 1, 10 do dumpRows[#dumpRows + 1] = { 5471, 1, cheap, true } end
        for i = 1, 200 do dumpRows[#dumpRows + 1] = { 5471, 1, 199 + (i % 5), true } end
        local s = GC.ForeverScan.New(drv)
        s:OnAuctionHouseShow()
        while #timers > 0 and (s:State() == "reading" or s:State() == "waiting") do table.remove(timers, 1).fn() end
        if abort then s:OnBrowsePassAbandoned({}) else s:OnBrowsePassDone({}) end
        timers = {}
      end
      scan(133, false)
      assert.equal(133, D.Rows(t)[1].unitPrice)
      t = t + 1200
      scan(120, true)                            -- 20 minutes on, 120c lots; a row opened
      assert.equal(120, D.Rows(t)[1].unitPrice)
      t = t + 1200
      scan(110, true)
      assert.equal(110, D.Rows(t)[1].unitPrice)
    end)

    it("names the units a day's sales allow, for the live Check to hold its buy to", function()
      GC.Data = { ForeverSales = function() return { units = 420, sales = 300, median = 20, p25 = 18, perDay = 60, hours = 168 } end }
      GC.ForeverValue.CommodityDeposit = function() return 0 end
      local ceiling = (function() D.Rows(clock); return D.CeilingFor(2589) end)()
      assert.equal("market", ceiling.kind)
      assert.equal(15, ceiling.maxUnits) -- a quarter of 60 a day
      assert.equal(20, ceiling.exitUnit)
    end)

    -- The player's "Min discount %" (Discord 2026-12-11): the ceiling comes down to that far under
    -- the price the row's discount is measured on; a vendor row's stays, its profit being exact.
    it("lowers a market row's ceiling to the player's Min discount, never a vendor row's", function()
      helper.loadModule("Core/SniperDecision.lua", GC)
      GC.Data = { ForeverSales = function() return { units = 420, sales = 300, median = 20, p25 = 18, perDay = 60, hours = 168 } end }
      GC.ForeverValue.CommodityDeposit = function() return 0 end
      D.Rows(clock)
      local plain = D.CeilingFor(2589).ceilingUnit
      GC.db.settings.sniper.minDiscountPct = 75
      local market = D.CeilingFor(2589)
      assert.equal("market", market.kind)
      assert.equal(math.min(plain, 5), market.ceilingUnit) -- a quarter of the 20c it sells for
      GC.db.settings.sniper.minDiscountPct = 99
      assert.equal(1, D.CeilingFor(2589).ceilingUnit) -- never under a copper
    end)

    it("leaves a vendor row's ceiling at the vendor price whatever the Min discount", function()
      helper.loadModule("Core/SniperDecision.lua", GC)
      vendor[2589] = 13
      GC.db.settings.sniper.minDiscountPct = 75
      D.Rows(clock)
      assert.equal(12, D.CeilingFor(2589).ceilingUnit)
    end)

    it("names the ceiling a live Check is held to, and drops a row until the next fold", function()
      vendor[2589] = 13
      D.Rows(clock)
      assert.same({ ceilingUnit = 12, kind = "vendor", exitUnit = 13, depositUnit = nil, minimumProfit = 20 },
        D.CeilingFor(2589))
      D.Drop(2589)
      assert.equal(0, #D.Rows(clock + 1))
      assert.is_nil(D.CeilingFor(2589))
      saved = { at = 7000, items = saved.items }
      assert.equal(1, #D.Rows(clock + 2))
    end)

    -- ClickUp 1an60dzy9nt: an item under what it sells for. The Check prices one lot against the
    -- median, sells under the lots it leaves, and stops at half a day of the item's sales held.
    it("hands a live Check an item row's median, deposit and room, and counts what was bought", function()
      GC.db.commodityByItem[5762] = false
      vendor[5762] = 100
      saved = { at = 5000, items = { [5762] = "400,2,2,;0x1 100x1" } }
      GC.Data = { ForeverSales = function() return { units = 70, sales = 70, median = 1000, p25 = 900, perDay = 10, hours = 168 } end }
      local held = 0
      _G.C_Item = { RequestLoadItemDataByID = function() end, GetItemCount = function() return held end }
      D.Rows(clock)
      assert.same({ ceilingUnit = 500, kind = "market", exitUnit = 1000, refUnit = 1000, depositUnit = 20,
        minimumProfit = 20, maxUnits = 5, item = true, perDay = 10, resaleUnit = 810 }, D.CeilingFor(5762))
      assert.equal(5, D.Room(5762, 10))
      held = 2
      assert.equal(3, D.Room(5762, 10))
      D.Bought(5762, 1)                     -- in the mail, not the bags, until it is collected
      assert.equal(2, D.Room(5762, 10))
      held = 9
      assert.equal(0, D.Room(5762, 10))
    end)

    -- The client, shaped as it is (AuctionHouseDocumentation, live and forever alike):
    -- GetItemCommodityStatus takes an ItemLocation, a bag slot, and refuses an item ID;
    -- GetItemKeyInfo answers an item key, and nothing until the client has cached it.
    local function clientAH(isCommodity, cached)
      return {
        GetItemCommodityStatus = function(location)
          if type(location) ~= "table" then
            error("bad argument #1 to 'GetItemCommodityStatus' (ItemLocation expected)")
          end
          return 0
        end,
        MakeItemKey = function(itemID)
          return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
        end,
        GetItemKeyInfo = function(key)
          if not cached[key.itemID] then return nil end
          return { itemID = key.itemID, isCommodity = isCommodity[key.itemID] == true }
        end,
        CalculateCommodityDeposit = function() return 2 end,
      }
    end

    -- The real deposit path (Flips -> CalculateCommodityDeposit) under a client-shaped AH; a vendor
    -- pays 1c, so no item waits on a vendor price and no vendor row competes.
    local function withClient(isCommodity, cached)
      helper.loadModule("Core/Flips.lua", GC)
      helper.loadModule("Core/ForeverValue.lua", GC)
      GC.ForeverValue.VendorUnit = function() return 1 end
      GC.ForeverValue.Quality = function() return 1 end     -- loaded with the vendor price, common
      _G.C_AuctionHouse = clientAH(isCommodity, cached)
      return _G.C_AuctionHouse
    end

    -- Final review I2 (plan 3c): the deposit of a commodity is the client's to quote from the
    -- item alone (C_AuctionHouse.CalculateCommodityDeposit), so an Under market row needs no
    -- stack of it ever seen in the bags by the Sell tab -- only the client's word that it is
    -- a commodity. Its word comes by item key, as the Sell tab asks for it (Services/Sell/
    -- Bags.lua): asked with an item ID, GetItemCommodityStatus refused every item the Sell tab
    -- had never seen, and WoW: Forever's board showed no Under market row at all (2026-11-06).
    it("builds a market row for a commodity the client names by its item key, never held in the bags", function()
      local ah = withClient({ [2592] = true }, { [2592] = true })
      local asked = {}
      ah.CalculateCommodityDeposit = function(id, _, qty) asked[#asked + 1] = { id, qty }; return 2 * qty end
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      assert.is_nil(GC.db.commodityByItem[2592])
      D.Rows(clock)
      assert.same({ { 2592, 3 }, { 2592, 6 } }, asked)   -- the post of each buy the board weighs
      assert.same({ ceilingUnit = 70, kind = "market", exitUnit = 100, depositUnit = 2, minimumProfit = 20 },
        D.CeilingFor(2592))
      assert.is_true(GC.db.commodityByItem[2592])   -- remembered, as the Sell tab remembers it
      -- The client stops quoting: the quotes it gave for these buys stand (GC.ForeverValue's
      -- session memory), and the row with them.
      _G.C_AuctionHouse.CalculateCommodityDeposit = function() return nil end
      saved = { at = 6000, items = saved.items }
      D.Rows(clock + 1)
      assert.equal(2, D.CeilingFor(2592).depositUnit)
      -- A buy it never quoted has no deposit, and no row: still fail-closed.
      saved = { at = 7000, items = { [2592] = "30,100,5,;0x4 10x3 60x24 10x30 10x40|70,80,5" } }
      D.Rows(clock + 2)
      assert.is_nil(D.CeilingFor(2592))
      _G.C_AuctionHouse = nil
    end)

    it("waits for an item key the client has not cached, then builds the row", function()
      local cached = {}
      withClient({ [2592] = true }, cached)
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      assert.equal(0, #D.Rows(clock))
      assert.is_nil(GC.db.commodityByItem[2592])
      assert.is_false(D.Due(clock + 1))
      cached[2592] = true                           -- ITEM_KEY_ITEM_INFO_RECEIVED
      D.OnItemInfo(2592)
      assert.is_true(D.Refresh(clock + 5))
      assert.equal("market", D.CeilingFor(2592).kind)
      _G.C_AuctionHouse = nil
    end)

    it("stops waiting for an item key that never comes", function()
      withClient({}, {})
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      D.Rows(clock)
      assert.is_false(D.Refresh(clock + 5))         -- no answer: nothing to build
      clock = clock + 40
      D.OnItemInfo(2592)                            -- one past the wait changes nothing
      assert.is_false(D.Refresh(clock))
      _G.C_AuctionHouse = nil
    end)

    -- Review, 2026-11-06: GetItemKeyInfo sends the server its question only at the auction
    -- house. A client whose answer comes only for a key asked there, a few ms later.
    local function askedOnlyAtTheAH(isCommodity)
      local ah = withClient(isCommodity, {})
      local state = { open = false, cached = {}, pending = {} }
      ah.GetItemKeyInfo = function(key)
        if state.cached[key.itemID] then return { itemID = key.itemID, isCommodity = isCommodity[key.itemID] == true } end
        if state.open then state.pending[key.itemID] = true end
        return nil
      end
      function state.answer() for id in pairs(state.pending) do state.cached[id] = true end end
      return state
    end

    it("asks again at the auction house for an item key a build away from it left unsure", function()
      local client = askedOnlyAtTheAH({ [2592] = true })
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      assert.equal(0, #D.Rows(clock))              -- the window opened from the minimap
      assert.is_false(D.Due(clock + 40))           -- its wait ran out; nobody was asked
      client.open = true                           -- 20 minutes later, the auction house
      clock = clock + 1200
      D.OnAuctionHouseShow()
      assert.is_false(D.Due())                     -- that item alone, not the whole board
      assert.is_true(D.Refresh(clock))             -- the board clock asks, now for real
      assert.is_nil(D.CeilingFor(2592))
      client.answer()                              -- ITEM_KEY_ITEM_INFO_RECEIVED
      D.OnItemInfo(2592)
      assert.is_true(D.Refresh(clock + 5))         -- inside the new wait
      assert.equal("market", D.CeilingFor(2592).kind)
      _G.C_AuctionHouse = nil
    end)

    it("gives a new fold's unsure items a wait of their own, whatever an earlier fold asked", function()
      local client = askedOnlyAtTheAH({ [2592] = true })
      local items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" }
      saved = { at = 5000, items = items }
      D.Rows(clock)                                -- asked away from the auction house
      client.open = true
      saved = { at = 6200, items = items }         -- the scan on opening lands a new fold
      assert.equal(0, #D.Rows(clock + 1200))       -- asked; the answer is not in yet
      client.answer()
      D.OnItemInfo(2592)
      assert.is_true(D.Refresh(clock + 1205))
      assert.equal("market", D.CeilingFor(2592).kind)
      _G.C_AuctionHouse = nil
    end)

    it("leaves the board alone at the auction house when its last build left nothing unsure", function()
      vendor[2589] = 13
      assert.equal(1, #D.Rows(clock))
      D.OnAuctionHouseShow()
      assert.is_false(D.Due(clock + 60))
      assert.is_false(D.Refresh(clock + 60))
    end)

    it("does nothing at the auction house on retail", function()
      withClient({ [2592] = true }, {})
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      D.Rows(clock)
      GC.ForeverScan.Enabled = function() return false end
      D.OnAuctionHouseShow()
      assert.is_false(D.Refresh(clock + 60))
      _G.C_AuctionHouse = nil
    end)

    it("takes a known non-commodity from the Sell tab's memory without asking", function()
      withClient({}, {}).GetItemKeyInfo = function() error("asked") end
      GC.db.commodityByItem[2592] = false
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      assert.equal(0, #D.Rows(clock))
      assert.is_false(D.Due(clock + 5))
      _G.C_AuctionHouse = nil
    end)

    -- With the clock rebuilding only on an arrival, a buy the client would not quote a deposit for
    -- would have stayed off the board for the session: its item is waited for like a vendor price.
    it("waits for an item whose deposit the client would not quote, and builds its row once it comes", function()
      local ah = withClient({ [2592] = true }, { [2592] = true })
      local quotes = false
      ah.CalculateCommodityDeposit = function() if quotes then return 2 end return nil end
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      assert.equal(0, #D.Rows(clock))
      assert.same({ 2592 }, requests)
      quotes = true
      D.OnItemInfo(2592)
      assert.is_true(D.Refresh(clock + 5))
      assert.equal("market", D.CeilingFor(2592).kind)
      _G.C_AuctionHouse = nil
    end)

    it("hands out a market ceiling with its deposit", function()
      saved = { at = 5000, items = { [2592] = "30,100,5,;0x3 10x3 60x24 10x30 10x40|70,80,5" } }
      GC.db.commodityByItem[2592] = true
      GC.ForeverValue.CommodityDeposit = function(_, quantity) return 2 * quantity end
      D.Rows(clock)
      assert.same({ ceilingUnit = 70, kind = "market", exitUnit = 100, depositUnit = 2, minimumProfit = 20 },
        D.CeilingFor(2592))
    end)
  end)

  describe("BuyLimits", function()
    local function config(share)
      return { maxCapitalShare = share, maxDailyDemandShare = 0.02, maxQuantity = 200,
        minimumProfitCopper = 50000, minimumRoi = 0.10 }
    end

    before_each(function()
      helper.loadModule("Core/SniperDecision.lua", GC)
    end)

    it("gives a vendor row half the wallet when the player kept the shipped 5% share", function()
      local limits = D.BuyLimits(config(0.05), 10000, "vendor")
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50 }, limits)
    end)

    -- Review, 2026-11-06: only the shipped 5% itself used to qualify, so raising the share to
    -- 10% gave a vendor row 10% of the wallet where the default gave it half.
    it("gives a vendor row half the wallet when the player raised the share", function()
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50 }, D.BuyLimits(config(0.10), 10000, "vendor"))
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50 }, D.BuyLimits(config(0.20), 10000, "vendor"))
      -- Above the 50% the settings allow, the share is clamped first, as everywhere else.
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50 }, D.BuyLimits(config(0.90), 10000, "vendor"))
    end)

    it("leaves a vendor row the share a player lowered", function()
      assert.same({ maxQuantity = 200, budget = 300, share = 0.03 }, D.BuyLimits(config(0.03), 10000, "vendor"))
    end)

    -- Owner, WoW: Forever 2026-11-06: at 5% nearly every Under market row read "needs 2g" -- a
    -- new character's whole wallet buys nothing. A quarter while the shipped share stands; a
    -- resale is a bet, so less than a vendor row's half.
    it("gives a market row a quarter of the wallet when the player kept the shipped 5% share", function()
      local limits = D.BuyLimits(config(0.05), 10000, "market")
      assert.same({ maxQuantity = 200, budget = 2500, share = 0.25 }, limits)
    end)

    it("gives a market row a quarter of the wallet when the player raised the share", function()
      assert.same({ maxQuantity = 200, budget = 2500, share = 0.25 }, D.BuyLimits(config(0.10), 10000, "market"))
      assert.same({ maxQuantity = 200, budget = 2500, share = 0.25 }, D.BuyLimits(config(0.20), 10000, "market"))
    end)

    -- A player with 2,000g, 2026-12-14: from 5% to 20%, the most there was, a market row got the same quarter.
    it("gives a market row the player's own share once it is over a quarter", function()
      assert.same({ maxQuantity = 200, budget = 4000, share = 0.40 }, D.BuyLimits(config(0.40), 10000, "market"))
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50 }, D.BuyLimits(config(0.90), 10000, "market"))
    end)

    it("leaves a market row the share a player lowered", function()
      assert.same({ maxQuantity = 200, budget = 300, share = 0.03 }, D.BuyLimits(config(0.03), 10000, "market"))
    end)

    -- The player's "Max gold per buy" (Discord 2026-12-11) is a sum of gold: no wider share of the
    -- wallet raises it.
    it("holds a vendor row's half of the wallet to Max gold per buy", function()
      local capped = config(0.05)
      capped.maxBuyCopper = 1200
      assert.same({ maxQuantity = 200, budget = 1200, share = 0.50, cap = 1200, capped = true },
        D.BuyLimits(capped, 10000, "vendor"))
      capped.maxBuyCopper = 9000
      assert.same({ maxQuantity = 200, budget = 5000, share = 0.50, cap = 9000 }, D.BuyLimits(capped, 10000, "vendor"))
    end)

    it("leaves a row of no Forever kind the player's own share, as SniperDecision.BuyLimits gives it", function()
      assert.same({ maxQuantity = 200, budget = 1000, share = 0.10 }, D.BuyLimits(config(0.10), 10000, nil))
    end)

    it("answers nothing when the wallet is bad, exactly like SniperDecision.BuyLimits", function()
      assert.is_nil(D.BuyLimits(config(0.05), 0 / 0, "vendor"))
      assert.is_nil(D.BuyLimits(nil, 10000, "vendor"))
    end)
  end)

  -- The kinds menu on ITEMS (Core/ForeverKinds.lua): no row of a kind the player unticked, a pin
  -- excepted, and COMMODITIES as it is. Items 1, 2 and 3 are one vendor row each: 1 and 2 at 51c a
  -- unit over the 20c ITEMS holds each unit to, 3 a commodity at 1c a unit, 32c in all.
  describe("the kinds ticked on ITEMS", function()
    local ENTRY = "49,727,50,;0x32 1x695|0,1,2"
    local KIND = { "weapons", "recipes", "other" }
    local function kindOf(id) return KIND[id] end
    local function boards(rows)
      local out = {}
      for _, r in ipairs(rows) do out[r.itemID] = r.board end
      return out
    end
    local function three() return fold({ [1] = ENTRY, [2] = ENTRY, [3] = ENTRY }) end

    before_each(function()
      vendor = { [1] = 100, [2] = 100, [3] = 50 }
      commodity = { [1] = false, [2] = false, [3] = true }
    end)

    it("shows every kind with nothing unticked", function()
      assert.same({ [1] = "items", [2] = "items", [3] = "commodities" },
        boards(D.Build(three(), ctx({ kindOf = kindOf }))))
    end)

    it("leaves an unticked kind off ITEMS, and COMMODITIES as it is", function()
      assert.same({ [1] = "items", [3] = "commodities" },
        boards(D.Build(three(), ctx({ kindOf = kindOf, kinds = { weapons = true } }))))
    end)

    it("shows a pinned item whatever its kind", function()
      assert.same({ [1] = "items", [2] = "items", [3] = "commodities" },
        boards(D.Build(three(), ctx({ kindOf = kindOf, kinds = { weapons = true }, watchPins = { 2 } }))))
    end)

    it("counts no unticked kind under the ITEMS minimum", function()
      local _, _, _, _, _, under = D.Build(three(), ctx({ kindOf = kindOf, kinds = { weapons = true },
        minimumProfit = { commodities = 20, items = 100000 } }))
      assert.equal(51, under.items[1]) -- what it would make
      assert.is_nil(under.items[2])
    end)
  end)
end)

-- Owner's client, 2026-11-13 (diag/deals-stutter-probe): a build asked the client about every item
-- of a 5,800-item scan, and the client loaded again every one it had dropped since the last build,
-- ~3,800 items, with two or three 130-200 ms frames after each build. A kept answer is read
-- without asking, and the rest are asked about a bounded number at a time.
describe("ForeverDeals, what a build asks the client", function()
  local GC, D, saved, infoAsked, requests, loaded, realTime

  local function bigFold(n)
    local items = {}
    for id = 1, n do items[id] = "100,10,1,;0x10" end
    return { at = 5000, items = items, itemCount = n }
  end

  local function distinct(t) local k = 0 for _ in pairs(t) do k = k + 1 end return k end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/FullScan.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverValue.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    D = GC.ForeverDeals
    saved = bigFold(5000)
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.db = { settings = { sniper = { watchPins = {} } }, commodityByItem = {} }
    infoAsked, requests, loaded = {}, {}, {}
    _G.C_Item = {
      GetItemInfo = function(id)
        infoAsked[id] = (infoAsked[id] or 0) + 1
        if loaded[id] then return "Thing", nil, 1, 1, 1, "Misc", "Junk", 20, "", 1, 3 end
        return nil
      end,
      RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end,
    }
    realTime = _G.time
    _G.time = function() return 1000 end
  end)

  after_each(function() _G.C_Item, _G.time = nil, realTime end)

  it("asks about at most ASKS_PER_BUILD items with no kept answer, and requests at most REQUEST_PER_BUILD", function()
    D.Rows(1000)
    local asked = distinct(infoAsked)
    assert.is_true(asked > 0)
    assert.is_true(asked <= D.C.ASKS_PER_BUILD, asked)
    assert.is_true(#requests <= D.C.REQUEST_PER_BUILD, #requests)
  end)

  it("asks nothing about an item whose answer is kept", function()
    GC.db.foreverItemInfo = {}
    for id = 1, 5000 do GC.db.foreverItemInfo[id] = 5 * 8 + 1 end
    D.Rows(1000)
    assert.equal(0, distinct(infoAsked))
    assert.equal(0, #requests)
    assert.is_false(D.Refresh(1005))
  end)

  -- An arrival used to rebuild the whole board, and that rebuild asked about the next items; with
  -- an arrival building only its own item, the items past the budgets are asked about on a clock
  -- of their own, no faster than the client saw them before.
  it("asks about the items past its budgets later, ASKS_PER_BUILD at a time, once every FEED_SECONDS", function()
    D.Rows(1000)
    local first = infoAsked
    assert.equal(D.C.ASKS_PER_BUILD, distinct(first))
    infoAsked, requests = {}, {}
    assert.is_false(D.Refresh(1000 + D.C.FEED_SECONDS - 1))
    assert.equal(0, distinct(infoAsked))
    assert.is_true(D.Refresh(1000 + D.C.FEED_SECONDS))
    assert.equal(D.C.ASKS_PER_BUILD, distinct(infoAsked))
    for id in pairs(infoAsked) do assert.is_nil(first[id]) end -- none the build asked about
    assert.equal(D.C.REQUEST_PER_BUILD, #requests)
    assert.is_false(D.Refresh(1000 + D.C.FEED_SECONDS + 1))
  end)

  it("takes a kept answer with no vendor price for an answer: nothing requested, nothing waited for", function()
    saved = bigFold(1)
    GC.db.foreverItemInfo = { [1] = 0 * 8 + 1 }
    D.Rows(1000)
    assert.equal(0, #requests)
    D.OnItemInfo(1)
    assert.is_false(D.Refresh(1005))
  end)

  it("keeps an arrival's answer and makes the board due for it", function()
    saved = bigFold(1)
    D.Rows(1000)
    assert.same({ 1 }, requests)
    loaded[1] = true
    D.OnItemInfo(1)                       -- GET_ITEM_INFO_RECEIVED
    assert.equal(3 * 8 + 1, GC.db.foreverItemInfo[1])
    assert.is_true(D.Refresh(1005))
    infoAsked = {}
    D.Rows(1006)
    assert.equal(0, distinct(infoAsked)) -- kept now: not asked again
  end)
end)

-- A player and the owner, 2026-12-08 (#bug-reports, "Below Vendor"): DEALS listed Maker's Spark
-- (273128) "Below vendor 73%, +65g" at 60s each. The owner's save kept its vendor price at 2g50s
-- (25000 * 8 + 2) on 1.60.1; the client answered 50s and a merchant paid 50s, a hotfix having
-- repriced it with the game version unchanged. A "Below vendor" row stands only on the price the
-- client gives this session; until it answers, the item has no such row.
describe("ForeverDeals, a vendor price kept from before the session", function()
  local SPARK = 273128
  -- 30 at 60s under 20 at 1g; two prices, so no "Under market" row competes.
  local BOOK = "6000,50,5,;0x30 4000x20|0,4000,2"
  local GC, D, saved, held, answer, infoCalls, requests, realTime

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    for _, m in ipairs({ "Core/DealMath.lua", "Core/FullScan.lua", "Core/ForeverFold.lua", "Core/Flips.lua",
      "Core/ForeverValue.lua", "Core/ForeverDeals.lua" }) do
      helper.loadModule(m, GC)
    end
    D = GC.ForeverDeals
    saved = { at = 5000, items = { [SPARK] = BOOK }, itemCount = 1 }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.db = { settings = { sniper = { watchPins = {} } }, commodityByItem = { [SPARK] = true },
      foreverItemInfo = { [SPARK] = 25000 * 8 + 2 } }
    held, answer, infoCalls, requests = false, 5000, 0, {}
    _G.C_Item = {
      IsItemDataCachedByID = function(id) return id == SPARK and held end,
      GetItemInfo = function(id)
        infoCalls = infoCalls + 1
        if id ~= SPARK or not held then return nil end
        return "Maker's Spark", "|cff1eff00|Hitem:273128::::::::60:::::|h[Maker's Spark]|h|r", 2, 60, 1,
          "Tradeskill", "Other", 200, "", 7137590, answer, 7, 11, 0, 0, nil, true
      end,
      RequestLoadItemDataByID = function(id) requests[#requests + 1] = id end,
    }
    realTime = _G.time
    _G.time = function() return 1000 end
  end)

  after_each(function() _G.C_Item, _G.time = nil, realTime end)

  -- { what, the client holds it, what it answers, a "Below vendor" row }
  local cases = {
    { "the client answers 50s: no row", true, 5000, false },
    { "the client answers 2g50s: the row, up to 2g49s99", true, 25000, true },
    { "the client has not answered yet: no row this build", false, 25000, false },
  }
  for _, c in ipairs(cases) do
    it(c[1], function()
      held, answer = c[2], c[3]
      D.Rows(1000)
      local row = D.CeilingFor(SPARK)
      if c[4] then
        assert.same({ "vendor", 24999 }, { row.kind, row.ceilingUnit })
      else
        assert.is_nil(row)
      end
    end)
  end

  for _, c in ipairs({ { 5000, false }, { 25000, true } }) do
    it(("asks the client, waits for it, and builds on its answer of %d"):format(c[1]), function()
      D.Rows(1000)
      assert.is_nil(D.CeilingFor(SPARK))
      assert.equal(1, infoCalls)                  -- the build's one question about it
      assert.same({ SPARK }, requests)
      held, answer = true, c[1]
      D.OnItemInfo(SPARK)                         -- GET_ITEM_INFO_RECEIVED
      assert.equal(c[1] * 8 + 2, GC.db.foreverItemInfo[SPARK])
      assert.is_true(D.Refresh(1005))
      assert.equal(c[2], D.CeilingFor(SPARK) ~= nil)
    end)
  end

  -- Retail loads this file and builds no board: nothing here reaches the client there.
  it("asks the client nothing on retail", function()
    GC.ForeverScan.Enabled = function() return false end
    held = true
    assert.same({}, D.Rows(1000))
    assert.is_false(D.Refresh(1005))
    D.OnItemInfo(SPARK)
    assert.equal(0, infoCalls)
    assert.same({}, requests)
    assert.equal(25000 * 8 + 2, GC.db.foreverItemInfo[SPARK])
  end)

  it("asks nothing about an item the kept price makes no row of", function()
    saved = { at = 5000, items = { [SPARK] = "26000,50,5,;0x30 4000x20|0,4000,2" }, itemCount = 1 }
    D.Rows(1000)
    assert.is_nil(D.CeilingFor(SPARK))
    assert.equal(0, infoCalls)
    assert.same({}, requests)
  end)
end)

-- The same guarantee as 2026-11-13's, with the client's IsItemDataCachedByID there: of a scan
-- whose every kept price would make a row, a build asks no more than its budgets allow.
describe("ForeverDeals, kept prices the client has not given this session", function()
  it("are asked about within ASKS_PER_BUILD, and requested within REQUEST_PER_BUILD", function()
    local GC = helper.loadModule("Core/Util.lua")
    for _, m in ipairs({ "Core/DealMath.lua", "Core/FullScan.lua", "Core/ForeverFold.lua", "Core/Flips.lua",
      "Core/ForeverValue.lua", "Core/ForeverDeals.lua" }) do
      helper.loadModule(m, GC)
    end
    local items, kept, asked, requests = {}, {}, {}, 0
    for id = 1, 5000 do
      items[id] = "100,10,1,;0x10"
      kept[id] = 200 * 8 + 1
    end
    local saved = { at = 5000, items = items, itemCount = 5000 }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.db = { settings = { sniper = { watchPins = {} } }, commodityByItem = {}, foreverItemInfo = kept }
    _G.C_Item = {
      IsItemDataCachedByID = function() return false end,
      GetItemInfo = function(id) asked[id] = true; return nil end,
      RequestLoadItemDataByID = function() requests = requests + 1 end,
    }
    GC.ForeverDeals.Rows(1000)
    local n = 0
    for _ in pairs(asked) do n = n + 1 end
    assert.equal(GC.ForeverDeals.C.ASKS_PER_BUILD, n)
    assert.equal(GC.ForeverDeals.C.REQUEST_PER_BUILD, requests)
    assert.same({}, GC.ForeverDeals.Rows(1000))
    _G.C_Item = nil
  end)
end)
