local helper = require("spec.spec_helper")

-- WoW: Forever's gear flips on the Items board (Core/ForeverDeals.lua's "gearflip" rows, from
-- Core/ForeverGearFlips.lua's sightings) and their live Check (GC.SniperDecision.EvaluateCeilingLot,
-- kind "gearflip"). The figures are the site's test: a usual price of 200g, a buy line of 140g, a
-- post price of 190g, held 5 days; a vendor price of 19s91c, so one 24-hour deposit of 11s97c.
describe("Forever gear flips", function()
  local GC, D, F, saved, clock, gear, carried, vendor, unanswered, askedWith
  local CHAR = "Aya-Firemaw"
  local POST, DEPOSIT = 1900000, 1197

  -- What Core/ForeverGearFlips.lua's Sighting answers for item 30001, with the key it was seen under.
  local function info(fields)
    local i = { kind = "gearflip", usual = 2000000, buy = 1400000, floor = 100000, post = POST, deposit = DEPOSIT,
      holdDays = 5, key = { itemLevel = 60, itemSuffix = 14299 } }
    for k, v in pairs(fields or {}) do i[k] = v end
    return i
  end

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
    for _, m in ipairs({ "Core/Book.lua", "Core/Caps.lua", "Core/Trigger.lua", "Core/SniperDecision.lua",
      "Core/DealMath.lua", "Core/FullScan.lua", "Core/ForeverFold.lua", "Core/Flips.lua",
      "Core/ForeverItemMarket.lua", "Core/ForeverDeals.lua", "Core/Holdings.lua" }) do
      helper.loadModule(m, GC)
    end
    D = GC.ForeverDeals
    saved = { at = 4000, items = {} }
    vendor = { [30001] = 1991, [30002] = 500000 }
    gear = { [30001] = { usual = 2000000, buy = 1400000, post = POST } }
    carried = {}
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end,
      Root = function() return {} end }
    -- A kept price the client has not given this session is in `unanswered`.
    unanswered = {}
    GC.ForeverValue = { VendorUnit = function(id) return vendor[id] end, CommodityDepositUnit = function() return nil end,
      ConfirmedVendorUnit = function(id, ask)
        askedWith = ask
        if unanswered[id] then return nil, false end
        return vendor[id], true
      end }
    GC.Data = { ForeverGear = function(id) return gear[id] end,
      ForeverGearRule = function() return { buyPct = 70, postPct = 95, holdDays = 5 } end }
    GC.db = { settings = { sniper = {} }, commodityByItem = {} }
    helper.loadModule("Core/ForeverGearFlips.lua", GC)
    F = GC.ForeverGearFlips
    F.Char = function() return CHAR end
    F.CountOf = function(id) return carried[id] or 0 end
  end)

  describe("a row", function()
    it("is a lead of its own on the Items board: one piece, priced on the post, that still needs its Check", function()
      assert.equal("new", D.LiveGearFlip(30001, 1300000, 2, info(), clock))
      local r = rowOf(30001)
      assert.same({ "gearflip", "items", true, false, "Check", false, true },
        { r.forever, r.board, r.live, r.isCommodity, r.action, r.buyable, r.stale })
      assert.same({ 1300000, 1, 2, 1, 1400000, 2000000 }, { r.unitPrice, r.qty, r.avail, r.maxUnits, r.ceiling, r.refUnit })
      assert.same({ 100000, POST, POST, DEPOSIT, 5 }, { r.floorUnit, r.postUnit, r.exitUnit, r.depositUnit, r.holdDays })
      assert.equal(1805000 - 1300000 - DEPOSIT, r.profit)
      assert.same({ 60, 14299 }, { r.keyLevel, r.keySuffix })
    end)

    it("takes any suffix and needs no version: the screen has read none", function()
      assert.equal("new", D.LiveGearFlip(30001, 1400000, 1, info({ key = { itemLevel = 60, itemSuffix = 0 } }), clock))
      assert.is_nil(rowOf(30001).version)
    end)

    describe("is not made", function()
      local cases = {
        { name = "over the buy line", unit = 1400001 },
        { name = "under the floor", unit = 99999 },
        { name = "from a price that is not whole", unit = 1300000.5 },
        { name = "with nothing up", unit = 1300000, qty = 0 },
        { name = "from a sighting with no post price", unit = 1300000, info = { post = 0 } },
        { name = "when the post makes nothing after the deposit", unit = 1300000, info = { deposit = 600000 } },
        { name = "from a sighting with no deposit (a vendor price nobody knows)", unit = 1300000, info = { deposit = 0 } },
      }
      for _, case in ipairs(cases) do
        it(case.name, function()
          assert.is_nil(D.LiveGearFlip(30001, case.unit, case.qty or 1, info(case.info), clock))
          assert.is_nil(rowOf(30001))
        end)
      end

      it("under the player's own minimum profit", function()
        GC.db.settings.sniper.foreverMinimumProfitCopper = 600000
        assert.is_nil(D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      end)

      it("while a piece is held", function()
        carried[30001] = 1
        assert.is_nil(D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      end)

      it("without a scan to stand on", function()
        GC.ForeverScan.Fold = function() return nil end
        assert.is_nil(D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      end)

      it("without the gear flips module (retail)", function()
        GC.ForeverGearFlips = nil
        assert.is_nil(D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      end)
    end)

    it("leaves the board at the next build once a piece is held", function()
      D.LiveGearFlip(30001, 1300000, 1, info(), clock)
      carried[30001] = 1
      saved = { at = 4100, items = {} }
      assert.is_nil(rowOf(30001))
    end)

    -- The deposit is part of what the round saw: a vendor price learnt since makes a new row.
    it("is made again when its deposit changes, and kept as it was while nothing does", function()
      assert.equal("new", D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      assert.equal("same", D.LiveGearFlip(30001, 1300000, 1, info(), clock))
      assert.equal("new", D.LiveBest(30001, { { kind = "gearflip", unit = 1300000, qty = 1, info = info({ deposit = 1500 }) } },
        clock))
      assert.equal(1500, rowOf(30001).depositUnit)
      assert.equal(1805000 - 1300000 - 1500, rowOf(30001).profit)
    end)

    it("competes with a vendor sighting of the same item by what each makes", function()
      local sightings = {
        { unit = 1300000, qty = 1, vendor = 1350000 },
        { kind = "gearflip", unit = 1300000, qty = 1, info = info() },
      }
      assert.equal("new", D.LiveBest(30001, sightings, clock))
      assert.equal("gearflip", rowOf(30001).forever)
      sightings[1].vendor = 1900000
      assert.equal("new", D.LiveBest(30001, sightings, clock))
      assert.equal("vendor", rowOf(30001).forever)
    end)
  end)

  describe("its Check", function()
    local function lot(auctionID, buyout, ver, suffix)
      return { auctionID = auctionID, buyout = buyout, quantity = 1, ver = ver, itemLevel = 60,
        itemSuffix = suffix or 14299 }
    end

    -- The input UI/SniperFrame.lua's _DecideCeilingLot builds from CeilingFor, with the player's own
    -- lots of the same search.
    -- `otherKey`: the cheapest lot of the item's other keys the gear loop read lately; `stale`: the
    -- loop has not read the item's class whole lately.
    -- `oneKey`: the search read the piece's whole market (a piece with no random suffix).
    local function decide(lots, own, otherKey, stale, oneKey)
      local ceiling = D.CeilingFor(30001)
      return GC.SniperDecision.EvaluateCeilingLot({ ceilingUnit = ceiling.ceilingUnit, kind = ceiling.kind,
        exitUnit = ceiling.exitUnit, lots = lots, ownLots = own or {}, otherKeyUnit = otherKey,
        marketFresh = not stale, oneKey = oneKey, minimumProfit = ceiling.minimumProfit, flip = ceiling.flip })
    end

    before_each(function()
      D.LiveGearFlip(30001, 1300000, 1, info(), clock)
    end)

    it("is handed the window, the post, its deposit and whether a piece is held, read when it runs", function()
      local ceiling = D.CeilingFor(30001)
      assert.equal("gearflip", ceiling.kind)
      assert.equal(1400000, ceiling.ceilingUnit)
      assert.same({ floorUnit = 100000, postUnit = POST, refUnit = 2000000, depositUnit = DEPOSIT, held = false },
        ceiling.flip)
      F.Bought({ char = CHAR, region = "eu" }, { itemID = 30001 }, 1, clock)
      assert.is_true(D.CeilingFor(30001).flip.held)
    end)

    it("reads the vendor price as it runs, and keeps the row's while nobody knows it", function()
      vendor[30001] = 2500
      assert.equal(1500, D.CeilingFor(30001).flip.depositUnit)
      vendor[30001] = nil
      assert.equal(DEPOSIT, D.CeilingFor(30001).flip.depositUnit)
    end)

    -- A price kept from an earlier session may be from before a hotfix (2026-12-08): only the one
    -- the client gave this session moves the deposit, and the Check asks the client nothing.
    it("keeps the row's deposit over a kept price the client has not given this session", function()
      vendor[30001], unanswered[30001] = 2500, true
      assert.equal(DEPOSIT, D.CeilingFor(30001).flip.depositUnit)
      assert.is_false(askedWith)
    end)

    it("buys the lot in the window, one piece, of whatever version, with every other lot at or over the post", function()
      local d = decide({ lot(1, 2000000, "12729"), lot(3, 1200000, "12731"), lot(4, POST, "12729") },
        { lot(9, POST) })
      assert.same({ "WATCH", false, 3, 1, 1200000 }, { d.status, d.buyable, d.candidate.auctionID, d.quantity, d.entryTotal })
      assert.same({ "gearflip", 1400000, POST, 2000000 }, { d.forever, d.ceiling, d.exitUnit, d.refUnit })
      assert.equal(1805000 - 1200000 - DEPOSIT, d.stressProfit)
      assert.equal(d.stressProfit, d.estProfit)
      assert.same({}, d.reasons)
    end)

    local refusals = {
      { name = "every lot over the buy line", reason = "price_rose", lots = { lot(1, 1400001) } },
      { name = "every lot under the floor", reason = "price_rose", lots = { lot(1, 99999) } },
      { name = "no lot at all", reason = "price_rose", lots = {} },
      { name = "a piece held", reason = "demand_limit", lots = { lot(1, 1300000) }, held = true },
      { name = "a post under the minimum profit", reason = "profit_below_minimum", lots = { lot(1, 1300000) },
        minimum = 600000 },
      -- Posted under another copy of the piece, the buy makes too little.
      { name = "a second lot under the buy line", reason = "cheaper_lots_up",
        lots = { lot(1, 1300000), lot(2, 1350000) } },
      { name = "a lot under the floor", reason = "cheaper_lots_up", lots = { lot(1, 1300000), lot(2, 100) } },
      { name = "the player's own lot under the post", reason = "demand_limit", lots = { lot(1, 1300000) },
        own = { lot(9, 1700000) } },
      { name = "a row of the lot it would buy that stands for two auctions", reason = "cheaper_lots_up",
        lots = { (function() local l = lot(1, 1300000); l.listed = 2; return l end)() } },
      -- WoW: Forever files a random-suffix piece under one key per suffix, and the search reads one.
      { name = "another key of the item the browse read near the lot's own price", reason = "cheaper_lots_up",
        lots = { lot(1, 1300000) }, otherKey = 1350000 },
      -- The other keys unknown: a refusal that waits for the gear loop's next read of the class.
      { name = "a lone lot while the item's class has not been read whole lately", reason = "market_unread",
        lots = { lot(1, 1300000) }, stale = true, waiting = true },
    }
    for _, case in ipairs(refusals) do
      it("refuses " .. case.name .. " as " .. case.reason, function()
        if case.held then carried[30001] = 1 end
        if case.minimum then GC.db.settings.sniper.foreverMinimumProfitCopper = case.minimum end
        local d = decide(case.lots, case.own, case.otherKey, case.stale)
        assert.equal("AVOID", d.status)
        assert.same({ case.reason }, d.reasons)
        assert.is_nil(d.candidate)
        assert.equal(case.waiting, d.waiting)
      end)
    end

    -- Another copy of the piece is up for less than the post, and a silver under it the buy still pays:
    -- the piece is bought, and that price is the one the window names and SELL posts it at.
    local under = {
      { name = "a copy just under the post", lots = { lot(1, 1300000), lot(2, POST - 100) }, post = POST - 200 },
      { name = "the cheapest of several", lots = { lot(1, 1300000), lot(2, 1800000), lot(3, 1700000) }, post = 1699900 },
      { name = "a copy of another suffix", lots = { lot(1, 1300000), lot(2, 1800000, "12730", 14300) }, post = 1799900 },
      { name = "another key of the item", lots = { lot(1, 1300000) }, otherKey = 1700000, post = 1699900 },
      { name = "another key under the search's own copy", lots = { lot(1, 1300000), lot(2, 1800000) },
        otherKey = 1700000, post = 1699900 },
      { name = "a copy with copper in its price, on the silver grid", lots = { lot(1, 1300000), lot(2, 1700055) },
        post = 1700000 },
    }
    for _, case in ipairs(under) do
      it("posts under " .. case.name, function()
        local d = decide(case.lots, {}, case.otherKey)
        assert.same({ "WATCH", 1, {} }, { d.status, d.candidate and d.candidate.auctionID, d.reasons })
        assert.same({ case.post, case.post, 2000000 }, { d.exitUnit, d.candidate.postUnit, d.refUnit })
        assert.equal(F.Profit(case.post, 1300000, DEPOSIT), d.stressProfit)
        assert.equal(d.stressProfit, d.estProfit)
      end)
    end

    it("hands the strategy's post on to SELL only when the search read every copy of the piece", function()
      local lots = { lot(1, 1300000), lot(2, 1700000) }
      local d = decide(lots, {}, nil, false, true)
      assert.same({ 1699900, POST }, { d.candidate.postUnit, d.candidate.topUnit })
      d = decide(lots, {}, 1800000, false, false)
      assert.equal(1699900, d.candidate.postUnit)
      assert.is_nil(d.candidate.topUnit)
    end)

    it("names the strategy's own post with no cheaper copy up", function()
      local d = decide({ lot(1, 1300000), lot(2, POST) })
      assert.same({ POST, POST }, { d.exitUnit, d.candidate.postUnit })
    end)

    it("asks a tenth of the lot, or the player's minimum when that is more, of a piece posted under a copy", function()
      -- 1,475,000c after the cut, the lot and the deposit: 100,053c, under a tenth of 1,300,000c.
      local d = decide({ lot(1, 1300000), lot(2, 1475100) })
      assert.same({ "AVOID", { "cheaper_lots_up" }, 100053, 130000 }, { d.status, d.reasons, d.stressProfit, d.requiredProfit })
      GC.db.settings.sniper.foreverMinimumProfitCopper = 400000
      d = decide({ lot(1, 1300000), lot(2, 1700000) })
      assert.same({ "AVOID", { "cheaper_lots_up" }, 313708, 400000 }, { d.status, d.reasons, d.stressProfit, d.requiredProfit })
    end)

    -- The row and the window say what the refused buy would really make, not the figure the board
    -- worked out before it knew of the other copy ("AVOID" beside "+12g").
    it("carries what the refused buy would make, and names no lot to buy", function()
      local d = decide({ lot(1, 1300000), lot(2, 1350000) })
      assert.same({ 1, 1300000, 1349900, F.Profit(1349900, 1300000, DEPOSIT) },
        { d.quantity, d.entryTotal, d.exitUnit, d.stressProfit })
      assert.is_true(d.stressProfit < 0)
      assert.is_nil(d.candidate)
    end)

    it("waits for the other keys when the search's own copies still leave a buy", function()
      local d = decide({ lot(1, 1300000), lot(2, 1700000) }, {}, nil, true)
      assert.same({ { "market_unread" }, true }, { d.reasons, d.waiting })
    end)

    it("passes a lone lot under the buy line with everything else at or over the post, the player's own too", function()
      local alone = lot(1, 1300000)
      alone.listed = 1
      local d = decide({ alone, lot(2, POST), lot(3, 2500000, "12730", 14300) }, { lot(9, POST) })
      assert.same({ "WATCH", 1, {} }, { d.status, d.candidate.auctionID, d.reasons })
    end)

    -- 30.11.2026: a wand with no suffix waited for the class read while its own buy window held the loop.
    it("passes a piece whose search read its whole market without a fresh read of its class", function()
      local d = decide({ lot(1, 1300000, nil, 0) }, {}, nil, true, true)
      assert.same({ "WATCH", 1, {} }, { d.status, d.candidate.auctionID, d.reasons })
      d = decide({ lot(1, 1300000, nil, 0), lot(2, 1350000, nil, 0) }, {}, nil, true, true)
      assert.same({ "cheaper_lots_up" }, d.reasons)
    end)

    it("passes with the item's other keys at or over the post, and with none read", function()
      for _, otherKey in ipairs({ POST, 2500000, false }) do
        local d = decide({ lot(1, 1300000) }, {}, otherKey or nil)
        assert.same({ "WATCH", 1, {} }, { d.status, d.candidate.auctionID, d.reasons })
      end
    end)

    it("names the reason in words", function()
      assert.equal("Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk.",
        GC.SniperDecision.ReasonText("cheaper_lots_up"))
      assert.equal("Waiting for a fresh look at this piece's market.", GC.SniperDecision.ReasonText("market_unread"))
    end)

    it("refuses the item's own lots under the post before it waits for the other keys", function()
      local d = decide({ lot(1, 1300000), lot(2, 1350000) }, {}, nil, true)
      assert.same({ { "cheaper_lots_up" }, nil }, { d.reasons, d.waiting })
    end)

    it("fails closed without its window", function()
      local d = GC.SniperDecision.EvaluateCeilingLot({ ceilingUnit = 1400000, kind = "gearflip", lots = {},
        minimumProfit = 20 })
      assert.same({ "invalid_input" }, d.reasons)
    end)

    it("fails closed without a deposit", function()
      for _, deposit in ipairs({ 0, false }) do
        local flip = { floorUnit = 100000, postUnit = POST, refUnit = 2000000, depositUnit = deposit or nil, held = false }
        local d = GC.SniperDecision.EvaluateCeilingLot({ ceilingUnit = 1400000, kind = "gearflip",
          lots = { lot(1, 1300000) }, minimumProfit = 20, flip = flip })
        assert.same({ "invalid_input" }, d.reasons)
      end
    end)
  end)

  describe("the wallet", function()
    local cases = {
      { name = "spends the whole wallet at the shipped share", share = 0.05, kind = "gearflip", budget = 1000000 },
      { name = "spends the whole wallet for a player who raised the share", share = 0.10, kind = "gearflip",
        budget = 1000000 },
      { name = "keeps the share of a player who lowered it", share = 0.02, kind = "gearflip", budget = 20000 },
      { name = "leaves a vendor row at half", share = 0.05, kind = "vendor", budget = 500000 },
      { name = "leaves a market row at a quarter", share = 0.05, kind = "market", budget = 250000 },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        local limits = D.BuyLimits({ maxCapitalShare = case.share, maxDailyDemandShare = 0.02, maxQuantity = 200,
          minimumProfitCopper = 50000, minimumRoi = 0.10 }, 1000000, case.kind)
        assert.equal(case.budget, limits.budget)
      end)
    end
  end)
end)
