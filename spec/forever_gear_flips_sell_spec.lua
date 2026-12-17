local helper = require("spec.spec_helper")

-- SELL's gear flips on WoW: Forever (Core/SellPositions.lua's `gearFlipFor`, answered by
-- Core/ForeverGearFlips.lua's ForPosition). A piece this character bought from a gear flip row, and
-- so has a record of, opens at its buy day's post price for 24 hours, whatever the seller's default
-- price or GoldCap's own would say; once it has been held its hold it goes a step under the cheapest
-- other lot, never over its post, at a loss if need be, but never under its bound: 5% of its usual
-- price, or with a vendor price known the least a sale beats the vendor by. A price the seller typed
-- still wins. MY LOTS
-- and the CANCEL queue weigh its lots against that same price, so nothing pulls a lot POST would put
-- back where it stood. A piece with no record is SELL's exactly as before. The figures are the site's
-- test: a usual price of 200g and a post price of 190g, held 5 days, bought at 130g. Prices are
-- copper on the silver grid (100).
describe("SELL's gear flips (WoW: Forever)", function()
  local GC, root, gear
  local CHAR = "Aya-Firemaw"
  local CONTEXT = { char = CHAR, region = "eu" }
  local KEY = "item:30001:60:14299:0"
  local DAY, NOW = 86400, 1800000000
  local POST = 1900000
  local BOOK = { { unitPrice = 1500000, quantity = 1 }, { unitPrice = 2100000, quantity = 2 } }
  -- What a cancel loses and a relist puts up: one 24-hour deposit.
  local DEPOSIT = 1197

  local function copy(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
  end

  -- Item 30001, one piece bought `bought` days ago for `paid` through the Deals board: in the bags,
  -- or with `listed` up at that price (then put it in `levels` as the player's own). Its own key's
  -- book `levels`, quoted fresh at `ask`, else at its cheapest; `levels = false`: nothing up and no
  -- quote.
  local function build(opts)
    opts = opts or {}
    local levels = opts.levels == nil and BOOK or opts.levels or nil
    local listed = opts.listed
    local batch = { id = "acq:1", source = "goldcap", itemID = 30001, positionKey = KEY, remainingQty = 1,
      remainingTotal = opts.paid or 1300000, acquiredAt = NOW - (opts.bought or 2) * DAY, character = CHAR,
      region = "eu" }
    return GC.SellPositions.Build({ acquisitions = { batch },
      ownedLots = listed and { { itemID = 30001, positionKey = KEY, quantity = 1, unitPrice = listed,
        auctionID = 555, firstSeenAt = NOW - DAY } } or {},
      bagStock = listed and {} or { { positionKey = KEY, itemID = 30001, quoteKey = KEY, itemName = "Gleaming Blade",
        quantity = 1, stacks = opts.stacks } },
      quotes = levels and { [KEY] = { unit = opts.ask or levels[1].unitPrice, at = NOW - 1,
        levels = not opts.bookless and levels or nil, bookless = opts.bookless } } or {},
      statsByItemID = opts.stats or {}, context = CONTEXT, now = NOW, oneLevelPerItem = true,
      chosenUnits = opts.chosen and { [KEY] = opts.chosen } or nil, defaultPrice = opts.default,
      salesFor = opts.salesFor,
      rules = opts.rule and { ruleFor = function() return copy(opts.rule) end, roundsFor = function() return 0 end } or nil,
      cancelForfeit = function() return DEPOSIT end, relistDeposit = function() return DEPOSIT end,
      gearFlipFor = not opts.noFlip and function(position, now)
        return GC.ForeverGearFlips.ForPosition(position, now, opts.empty)
      end or nil,
    })
  end

  local function one(opts) return build(opts)[1] end

  -- The same build with and without the gear flips, for "as before".
  local function both(opts)
    local without = copy(opts)
    without.noFlip = true
    return build(opts), build(without)
  end

  local function plan(p)
    return GC.SellPositions.BuildPostPlan(p, { itemID = 30001, exactQty = p.bagQty, positionKey = KEY },
      { unit = p.freshMarketUnit, fresh = true })
  end

  local function record(daysAgo, post)
    GC.ForeverGearFlips.Record(CHAR, 30001, post or POST, 5, NOW - daysAgo * DAY)
  end

  -- Our lot at `unit` among `others` (each { unitPrice, quantity }), cheapest first.
  local function withOurs(unit, others)
    local levels = { { unitPrice = unit, quantity = 1, ownerQty = 1, ownerItem = true } }
    for _, level in ipairs(others) do levels[#levels + 1] = level end
    table.sort(levels, function(a, b) return a.unitPrice < b.unitPrice end)
    return levels
  end

  before_each(function()
    root = {}
    gear = { [30001] = { usual = 2000000, buy = 1400000, post = POST } }
    GC = helper.loadModule("Core/Acquisitions.lua")
    for _, m in ipairs({ "Core/Flips.lua", "Core/QuoteCache.lua", "Core/SellPositions.lua", "Core/PostQueue.lua",
      "Core/CancelQueue.lua", "Core/ForeverItemMarket.lua", "Core/Holdings.lua" }) do
      helper.loadModule(m, GC)
    end
    GC.db = { settings = { sniper = {} } }
    GC.ForeverScan = { Root = function() return root end }
    GC.Data = { ForeverGear = function(id) return gear[id] end,
      ForeverGearRule = function() return { buyPct = 70, postPct = 95, holdDays = 5 } end }
    helper.loadModule("Core/ForeverGearFlips.lua", GC)
    GC.ForeverGearFlips.Char = function() return CHAR end
  end)

  describe("within its hold", function()
    before_each(function() record(2) end)

    it("opens at its post on the grid, over the cheapest ask, for 24 hours", function()
      local p = one()
      assert.same({ POST, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
        p.postRecommendation.belowCost })
      assert.equal(3, p.flipDurationIndex)
      assert.equal(POST, plan(p).unitPrice)
    end)

    it("opens at its buy day's post whatever G says today, and says the days it has been held", function()
      record(2, 1800000)
      gear[30001].post = 2000000
      local p = one()
      assert.equal(1800000, p.postRecommendation.unit)
      assert.same({ 2, false }, { p.gearFlip.days, p.gearFlip.pastHold })
      assert.equal(1800000, plan(p).unitPrice)
    end)

    for _, default in ipairs({ "match", "under", "market" }) do
      it("opens at its post whatever the seller's default price, " .. default .. ", says", function()
        local rec = one({ default = default }).postRecommendation
        assert.same({ POST, "gearflip" }, { rec.unit, rec.mode })
        assert.is_nil(rec.defaultId)
      end)
    end

    it("opens at its post where a lone suffixed piece would go at 90% of its version's median", function()
      local link = "|cffa335ee|Hitem:30001::::::::60:::1:12729:::::|h[Gleaming Blade of the Bear]|h|r"
      local sold = function(_, l) return l and { units = 14, sales = 14, median = 1000000, perDay = 2, hours = 168 } end
      local stacks = { { bag = 0, slot = 1, quantity = 1, link = link } }
      assert.equal(900000, one({ levels = false, stacks = stacks, salesFor = sold, noFlip = true }).postRecommendation.unit)
      assert.equal(POST, one({ levels = false, stacks = stacks, salesFor = sold }).postRecommendation.unit)
    end)

    it("a lone piece of a version seldom sold goes at 90% of what the site says it is worth", function()
      local link = "|cffa335ee|Hitem:30001::::::::60:::1:12729:::::|h[Gleaming Blade of the Bear]|h|r"
      local stacks = { { bag = 0, slot = 1, quantity = 1, link = link } }
      for _, sales in ipairs({ 3, 6 }) do
        local sold = function(_, l)
          return l and { units = sales, sales = sales, median = 90000, rare = 50000, perDay = sales / 7, hours = 168 }
        end
        assert.equal(45000, one({ levels = false, stacks = stacks, salesFor = sold, noFlip = true }).postRecommendation.unit)
      end
    end)

    it("gives way to a price the seller typed", function()
      local p = one({ chosen = 1750000 })
      assert.same({ 1750000, "chosen" }, { p.postRecommendation.unit, p.postRecommendation.mode })
    end)

    it("is posted by the queue however often it came back, whatever its deposit and a group's floor", function()
      local p = one()
      p.returnRounds = 3
      local opts = { returnHold = 3, minimumProfit = 2000000, depositFor = function() return 1500000 end }
      local entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #skipped)
      assert.equal(POST, entries[1].unitPrice)
      p.rule = { name = "Gear", play = "flip", floorUnit = 1800000 }
      entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #skipped)
      assert.equal(POST, entries[1].unitPrice)
      -- Without the gear flip, the same position is held.
      p.gearFlip = nil
      entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #entries)
      assert.equal("below_rule_floor", skipped[1].reason)
    end)

    -- Up on the auction house: its lot is weighed against its post, as the piece would be priced in
    -- the bags, so neither MY LOTS nor the CANCEL queue pulls a lot POST would put back where it was.
    describe("with its lot up", function()
      local cheaper = { { unitPrice = 1500000, quantity = 1 } }
      local cases = {
        { name = "under a cheaper lot", levels = withOurs(POST, cheaper) },
        { name = "under dearer lots that would raise it", ask = 2500000,
          levels = withOurs(POST, { { unitPrice = 2500000, quantity = 2 } }) },
        { name = "far under what the item is worth", levels = withOurs(POST, cheaper),
          stats = { [30001] = { mv = 4000000 } } },
        { name = "in a followed group with a floor", levels = withOurs(POST, cheaper),
          rule = { name = "Gear", play = "flip", durationIndex = 3, floorPct = 50, floorUnit = 1000000,
            usualUnit = 2000000 } },
      }
      for _, case in ipairs(cases) do
        it("holds it at its post " .. case.name .. ", and CANCEL queues nothing", function()
          local positions = build({ listed = POST, levels = case.levels, ask = case.ask, stats = case.stats,
            rule = case.rule })
          local p = positions[1]
          assert.same({ "hold", POST }, { p.recommendation.action, p.recommendation.rec.unit })
          assert.is_false(p.ownedLots[1].cancelWorth)
          assert.is_nil(p.ownedLots[1].raisePct)
          assert.equal(0, #GC.CancelQueue.Build(positions))
        end)
      end

      it("weighs a lot over its post against its post", function()
        local positions = build({ listed = 2000000, levels = withOurs(2000000, cheaper) })
        local p = positions[1]
        assert.same({ "repost", POST }, { p.recommendation.action, p.recommendation.rec.unit })
        local entries = GC.CancelQueue.Build(positions)
        assert.same({ 1, 555 }, { #entries, entries[1] and entries[1].auctionID })
        assert.is_nil(entries[1].raise)
      end)
    end)
  end)

  -- A record that also keeps the strategy's post of its buy day and what the piece cost: the day it was
  -- bought it goes up at the price its Check named, and each later day, within its hold, at a price for
  -- the lots up then: a step under the cheapest other one, never over the strategy's post and never
  -- under what gives the money back after the cut (1300000 / 95%, on the grid: 1368500). Its lots up are
  -- left alone all the hold.
  describe("priced again each day of its hold", function()
    local NAMED, EVEN = 1599900, 1368500

    local function bought(daysAgo)
      assert.is_true(GC.ForeverGearFlips.Record(CHAR, 30001, NAMED, 5, NOW - daysAgo * DAY, POST, 1300000))
    end

    local function at(unit) return { { unitPrice = unit, quantity = 1 }, { unitPrice = 2400000, quantity = 2 } } end

    local cases = {
      { name = "the day it was bought, at the price its Check named", days = 0, cheapest = 1500000, unit = NAMED },
      { name = "the day it was bought, whatever dearer lot is the cheapest", days = 0, cheapest = 2100000, unit = NAMED },
      { name = "a step under a copy that went lower", days = 1, cheapest = 1500000, unit = 1499900 },
      { name = "a step under a dearer copy, the cheap one gone", days = 2, cheapest = 1750000, unit = 1749900 },
      { name = "at the strategy's post, every copy dearer", days = 2, cheapest = 2100000, unit = POST },
      { name = "at what gives its money back, under a copy near its cost", days = 4, cheapest = 1368500, unit = EVEN },
      { name = "at what gives its money back, over a lot of a silver", days = 4, cheapest = 100, unit = EVEN },
      { name = "past its hold, under any copy", days = 5, cheapest = 1200000, unit = 1199900 },
      { name = "past its hold, at the bound of the strategy's post", days = 5, cheapest = 100, unit = 100000 },
      { name = "past its hold, at the strategy's post under dearer copies", days = 6, cheapest = 2100000, unit = POST },
    }
    for _, case in ipairs(cases) do
      it("goes " .. case.name, function()
        bought(case.days)
        local p = one({ levels = at(case.cheapest) })
        assert.same({ case.unit, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
          p.postRecommendation.belowCost })
        assert.equal(case.unit, plan(p).unitPrice)
        local entries = GC.PostQueue.Build({ p }, {})
        assert.equal(case.unit, entries[1] and entries[1].unitPrice)
      end)
    end

    it("goes at the price its Check named until its lots are read: no quote, or one kept from before a reload", function()
      bought(2)
      assert.equal(NAMED, one({ levels = false }).postRecommendation.unit)
      assert.equal(NAMED, one({ levels = at(2100000), bookless = true }).postRecommendation.unit)
    end)

    it("goes at the strategy's post when the auction house answered that nobody has one up", function()
      bought(2)
      assert.equal(POST, one({ levels = false, empty = true }).postRecommendation.unit)
      bought(0)
      assert.equal(NAMED, one({ levels = false, empty = true }).postRecommendation.unit)
    end)

    it("gives way to a price the seller typed", function()
      bought(2)
      assert.equal(1450000, one({ chosen = 1450000 }).postRecommendation.unit)
    end)

    for _, listed in ipairs({ NAMED, POST }) do
      it(("leaves its lot up at %d when a cheaper copy appears, and CANCEL queues nothing"):format(listed), function()
        bought(2)
        local positions = build({ listed = listed, levels = withOurs(listed, at(1400000)) })
        assert.equal("hold", positions[1].recommendation.action)
        assert.equal(POST, positions[1].recommendation.rec.unit)
        assert.is_false(positions[1].ownedLots[1].cancelWorth)
        assert.equal(0, #GC.CancelQueue.Build(positions))
      end)
    end

    for _, unread in ipairs({ { name = "no quote", levels = false },
      { name = "a quote kept from before a reload", levels = withOurs(POST, at(1500000)), bookless = true } }) do
      it("is not pulled past its hold before its lots are read: " .. unread.name, function()
        bought(5)
        local positions = build({ listed = POST, levels = unread.levels, bookless = unread.bookless })
        assert.same({ "hold", POST }, { positions[1].recommendation.action, positions[1].recommendation.rec.unit })
        assert.is_false(positions[1].ownedLots[1].cancelWorth)
        assert.equal(0, #GC.CancelQueue.Build(positions))
      end)
    end

    it("is pulled by CANCEL from over the cheapest other lot once past its hold, as before", function()
      bought(5)
      local positions = build({ listed = POST, levels = withOurs(POST, at(1500000)) })
      assert.same({ "repost", 1499900 }, { positions[1].recommendation.action, positions[1].recommendation.rec.unit })
      assert.equal(1, #GC.CancelQueue.Build(positions))
    end)
  end)

  describe("held its hold", function()
    before_each(function() record(5) end)

    it("goes a step under the cheapest other lot, at a loss if need be, for 24 hours", function()
      local p = one({ paid = 1600000 })
      assert.same({ 5, true }, { p.gearFlip.days, p.gearFlip.pastHold })
      assert.same({ 1499900, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
        p.postRecommendation.belowCost })
      assert.equal(3, p.flipDurationIndex)
      assert.equal(1499900, plan(p).unitPrice)
      local entries, skipped = GC.PostQueue.Build({ p }, {})
      assert.same({ 1, 0 }, { #entries, #skipped })
    end)

    -- Never under its bound (ForPosition's): 5% of its usual price, 100000 here, read back from its
    -- post; with a vendor price known, the least that beats selling it to the vendor after the cut
    -- and one 24-hour deposit, when that is more. A lot of a silver, or a cheap piece of another
    -- version on the same key, does not take it down with it.
    for _, bait in ipairs({ 100, 200, 50000 }) do
      it(("goes at its bound under a lot at %d, not a step under that lot"):format(bait), function()
        local p = one({ levels = { { unitPrice = bait, quantity = 1 }, { unitPrice = 2100000, quantity = 2 } } })
        assert.same({ 100000, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
          p.postRecommendation.belowCost })
        assert.equal(100000, plan(p).unitPrice)
        local opts = { returnHold = 3, minimumProfit = 2000000, depositFor = function() return 1500000 end }
        local entries, skipped = GC.PostQueue.Build({ p }, opts)
        assert.same({ 1, 0 }, { #entries, #skipped })
        assert.equal(100000, entries[1].unitPrice)
      end)
    end

    it("goes a step under a lot between its bound and its post", function()
      assert.equal(149900, one({ levels = { { unitPrice = 150000, quantity = 1 } } }).postRecommendation.unit)
      assert.equal(100000, one({ levels = { { unitPrice = 100100, quantity = 1 } } }).postRecommendation.unit)
    end)

    it("goes no lower than a sale that beats the vendor, when the vendor price is known", function()
      local bait = { { unitPrice = 100, quantity = 1 } }
      assert.equal(100000, one({ levels = bait }).postRecommendation.unit)
      -- (200000 + a 24-hour deposit of 120000) / 95%, on the grid, up.
      GC.ForeverValue = { VendorUnit = function() return 200000 end }
      assert.equal(336900, one({ levels = bait }).postRecommendation.unit)
      assert.equal(399900, one({ levels = { { unitPrice = 400000, quantity = 1 } } }).postRecommendation.unit)
      -- A vendor price under the 5% bound changes nothing.
      GC.ForeverValue = { VendorUnit = function() return 1991 end }
      assert.equal(100000, one({ levels = bait }).postRecommendation.unit)
    end)

    it("is pulled by CANCEL from over a lot of a silver, to go at its bound, and held there", function()
      local bait = { { unitPrice = 100, quantity = 1 } }
      local positions = build({ listed = POST, levels = withOurs(POST, bait) })
      assert.same({ "repost", 100000 }, { positions[1].recommendation.action, positions[1].recommendation.rec.unit })
      local entries = GC.CancelQueue.Build(positions)
      assert.same({ 1, 555 }, { #entries, entries[1] and entries[1].auctionID })
      positions = build({ listed = 100000, levels = withOurs(100000, bait) })
      assert.same({ "hold", 100000 }, { positions[1].recommendation.action, positions[1].recommendation.rec.unit })
      assert.is_false(positions[1].ownedLots[1].cancelWorth)
      assert.equal(0, #GC.CancelQueue.Build(positions))
    end)

    -- Past the days the record holds the item against a second buy, it still prices the piece.
    it("still goes at market at day 8, with no hold for what it loses", function()
      record(8)
      local p = one({ paid = 1600000 })
      assert.same({ 8, true }, { p.gearFlip.days, p.gearFlip.pastHold })
      assert.same({ 1499900, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
        p.postRecommendation.belowCost })
      local entries, skipped = GC.PostQueue.Build({ p }, {})
      assert.same({ 1, 0 }, { #entries, #skipped })
      local positions = build({ listed = POST, levels = withOurs(POST, { { unitPrice = 1500000, quantity = 1 } }) })
      assert.equal(1, #GC.CancelQueue.Build(positions))
    end)

    it("never goes over its post: under a dearer cheapest lot it stays at its post", function()
      assert.equal(POST, one({ levels = { { unitPrice = 2500000, quantity = 1 } } }).postRecommendation.unit)
    end)

    it("goes at its post with no other lot up, not at SELL's own price", function()
      local mine = { { unitPrice = 2400000, quantity = 1, ownerQty = 1 } }
      assert.is_not.equal(POST, one({ levels = mine, noFlip = true }).postRecommendation.unit)
      assert.equal(POST, one({ levels = mine }).postRecommendation.unit)
      assert.equal(POST, one({ levels = false }).postRecommendation.unit)
    end)

    it("is pulled by CANCEL from over the cheapest other lot, to go a step under it", function()
      local positions = build({ listed = POST, levels = withOurs(POST, { { unitPrice = 1500000, quantity = 1 } }) })
      local p = positions[1]
      assert.same({ "repost", 1499900 }, { p.recommendation.action, p.recommendation.rec.unit })
      local entries = GC.CancelQueue.Build(positions)
      assert.same({ 1, 555 }, { #entries, entries[1] and entries[1].auctionID })
      assert.is_nil(entries[1].raise)
    end)

    it("stays up where it is the cheapest, and is never raised", function()
      local positions = build({ listed = POST, ask = 2500000,
        levels = withOurs(POST, { { unitPrice = 2500000, quantity = 2 } }) })
      local p = positions[1]
      assert.same({ "hold", POST }, { p.recommendation.action, p.recommendation.rec.unit })
      assert.is_nil(p.ownedLots[1].raisePct)
      assert.equal(0, #GC.CancelQueue.Build(positions))
    end)
  end)

  -- No record: the piece was not bought from a gear flip row (another row, the BUY tab, Blizzard's
  -- window, a drop), or its record has ended. SELL, MY LOTS and both queues are as before.
  describe("with no record", function()
    it("prices a piece G lists as SELL would, and holds it back the same way", function()
      local with, without = both({ bought = 10, paid = 2600000,
        levels = { { unitPrice = 1500000, quantity = 1 }, { unitPrice = 2800000, quantity = 1 } } })
      local p, q = with[1], without[1]
      assert.is_nil(p.gearFlip)
      assert.is_nil(p.flipDurationIndex)
      assert.same({ q.postRecommendation.unit, q.postRecommendation.mode, q.postRecommendation.belowCost },
        { p.postRecommendation.unit, p.postRecommendation.mode, p.postRecommendation.belowCost })
      local opts = { minimumProfit = 20, returnHold = 3, depositFor = function() return DEPOSIT end }
      local _, skipped = GC.PostQueue.Build(with, opts)
      local _, before = GC.PostQueue.Build(without, opts)
      assert.equal("below_breakeven", before[1].reason)
      assert.equal(before[1].reason, skipped[1].reason)
    end)

    it("leaves its lots to MY LOTS and the CANCEL queue as before", function()
      local with, without = both({ listed = POST, levels = withOurs(POST, { { unitPrice = 1500000, quantity = 1 } }) })
      assert.equal(without[1].recommendation.action, with[1].recommendation.action)
      assert.equal(#GC.CancelQueue.Build(without), #GC.CancelQueue.Build(with))
      assert.equal(1, #GC.CancelQueue.Build(with))
    end)

    it("once its record has ended, 30 days after the buy", function()
      record(30)
      assert.is_nil(one().gearFlip)
    end)
  end)

  -- G reaches the addon only in the Companion's payload, and a market can lose it overnight. The board
  -- is silent then; a piece already bought is still sold by its record.
  describe("without G", function()
    local function unlisted()
      gear = {}
      GC.Data.ForeverGearRule = function() return nil end
    end
    before_each(function() record(1) end)

    it("prices a recorded piece as it did with G: its post, 24 hours, its days held", function()
      local listed = one({ bought = 1 })
      unlisted()
      local p = one({ bought = 1 })
      assert.same({ POST, "gearflip", 3 }, { p.postRecommendation.unit, p.postRecommendation.mode, p.flipDurationIndex })
      assert.same(listed.gearFlip, p.gearFlip)
    end)

    it("gives its lots the same advice, and no cancel inside the hold", function()
      local opts = { listed = POST, levels = withOurs(POST, { { unitPrice = 1500000, quantity = 1 } }) }
      local listed = build(opts)
      unlisted()
      local now = build(opts)
      assert.equal(listed[1].recommendation.action, now[1].recommendation.action)
      assert.equal(0, #GC.CancelQueue.Build(now))
    end)

    it("leaves a piece no gear flip row bought to SELL", function()
      unlisted()
      GC.ForeverGearFlips.Sold(30001, NOW, CONTEXT)
      assert.is_nil(one({ bought = 1 }).gearFlip)
    end)

    it("still prices it by its record under a G that lists no item today", function()
      GC.Data.ForeverGearRule = function() return { buyPct = 70, postPct = 95, holdDays = 5 } end
      assert.equal(POST, one().postRecommendation.unit)
    end)
  end)
end)
