local helper = require("spec.spec_helper")

-- SELL's gear flips on WoW: Forever (Core/SellPositions.lua's `gearFlipFor`, answered by
-- Core/ForeverGearFlips.lua's ForPosition): a piece goldcap.gg's gear flips buy opens at the
-- strategy's post price for 24 hours, whatever the seller's default price or GoldCap's own would say,
-- and once it has been held its hold it goes at the cheapest other lot less one step, at a loss if need
-- be. A price the seller typed still wins. The figures are the site's test: a usual price of 200g and a
-- post price of 190g, held 5 days. Prices are copper on the silver grid (100).
describe("SELL's gear flips (WoW: Forever)", function()
  local GC, root, gear
  local CHAR = "Aya-Firemaw"
  local CONTEXT = { char = CHAR, region = "eu" }
  local KEY = "item:30001:60:14299:0"
  local DAY, NOW = 86400, 1800000000
  local BOOK = { { unitPrice = 1500000, quantity = 1 }, { unitPrice = 2100000, quantity = 2 } }

  -- One piece of item 30001 in the bags, its own key's book `levels`, quoted fresh at its cheapest;
  -- `levels = false`: nothing up and no quote.
  local function build(opts)
    opts = opts or {}
    local levels = opts.levels == nil and BOOK or opts.levels or nil
    return GC.SellPositions.Build({ acquisitions = {}, ownedLots = {},
      bagStock = { { positionKey = KEY, itemID = 30001, quoteKey = KEY, itemName = "Gleaming Blade", quantity = 1,
        stacks = opts.stacks } },
      quotes = levels and { [KEY] = { unit = levels[1].unitPrice, at = NOW - 1, levels = levels } } or {},
      statsByItemID = {}, context = CONTEXT, now = NOW, oneLevelPerItem = true,
      chosenUnits = opts.chosen and { [KEY] = opts.chosen } or nil, defaultPrice = opts.default,
      salesFor = opts.salesFor,
      gearFlipFor = not opts.noFlip and GC.ForeverGearFlips.ForPosition or nil,
    })[1]
  end

  local function plan(p)
    return GC.SellPositions.BuildPostPlan(p, { itemID = 30001, exactQty = p.bagQty, positionKey = KEY },
      { unit = p.freshMarketUnit, fresh = true })
  end

  before_each(function()
    root = {}
    gear = { [30001] = { usual = 2000000, buy = 1400000, post = 1900000 } }
    GC = helper.loadModule("Core/Acquisitions.lua")
    for _, m in ipairs({ "Core/Flips.lua", "Core/QuoteCache.lua", "Core/SellPositions.lua", "Core/PostQueue.lua",
      "Core/ForeverItemMarket.lua", "Core/Holdings.lua" }) do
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
    it("opens at today's post on the grid, over the cheapest ask, for 24 hours", function()
      local p = build()
      assert.same({ 1900000, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
        p.postRecommendation.belowCost })
      assert.equal(3, p.flipDurationIndex)
      assert.equal(1900000, plan(p).unitPrice)
    end)

    it("opens a recorded piece at its buy day's post, and says the days it has been held", function()
      GC.ForeverGearFlips.Record(CHAR, 30001, 1800000, 5, NOW - 2 * DAY)
      gear[30001].post = 2000000
      local p = build()
      assert.equal(1800000, p.postRecommendation.unit)
      assert.same({ 2, false }, { p.gearFlip.days, p.gearFlip.pastHold })
      assert.equal(1800000, plan(p).unitPrice)
    end)

    local defaults = { "match", "under", "market" }
    for _, default in ipairs(defaults) do
      it("opens at the post whatever the seller's default price, " .. default .. ", says", function()
        local rec = build({ default = default }).postRecommendation
        assert.equal(1900000, rec.unit)
        assert.equal("gearflip", rec.mode)
        assert.is_nil(rec.defaultId)
      end)
    end

    it("opens at the post where a lone suffixed piece would go at 90% of its version's median", function()
      local link = "|cffa335ee|Hitem:30001::::::::60:::1:12729:::::|h[Gleaming Blade of the Bear]|h|r"
      local sold = function(_, l) return l and { units = 14, sales = 14, median = 1000000, perDay = 2, hours = 168 } end
      local stacks = { { bag = 0, slot = 1, quantity = 1, link = link } }
      assert.equal(900000, build({ levels = false, stacks = stacks, salesFor = sold, noFlip = true }).postRecommendation.unit)
      assert.equal(1900000, build({ levels = false, stacks = stacks, salesFor = sold }).postRecommendation.unit)
    end)

    it("gives way to a price the seller typed", function()
      local p = build({ chosen = 1750000 })
      assert.same({ 1750000, "chosen" }, { p.postRecommendation.unit, p.postRecommendation.mode })
    end)

    it("is posted by the queue however often it came back, whatever its deposit and a group's floor", function()
      local p = build()
      p.returnRounds = 3
      local opts = { returnHold = 3, minimumProfit = 2000000, depositFor = function() return 1500000 end }
      local entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #skipped)
      assert.equal(1900000, entries[1].unitPrice)
      p.rule = { name = "Gear", play = "flip", floorUnit = 1800000 }
      entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #skipped)
      assert.equal(1900000, entries[1].unitPrice)
      -- Without the gear flip, the same position is held.
      p.gearFlip = nil
      entries, skipped = GC.PostQueue.Build({ p }, opts)
      assert.equal(0, #entries)
      assert.equal("below_rule_floor", skipped[1].reason)
    end)
  end)

  describe("held its hold", function()
    before_each(function()
      GC.ForeverGearFlips.Record(CHAR, 30001, 1900000, 5, NOW - 5 * DAY)
    end)

    it("goes a step under the cheapest other lot, at a loss if need be, for 24 hours", function()
      local p = build()
      assert.same({ 5, true }, { p.gearFlip.days, p.gearFlip.pastHold })
      assert.same({ 1499900, "gearflip", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
        p.postRecommendation.belowCost })
      assert.equal(3, p.flipDurationIndex)
      assert.equal(1499900, plan(p).unitPrice)
    end)

    it("goes at SELL's own price with no other lot up", function()
      local mine = { { unitPrice = 1900000, quantity = 1, ownerQty = 1 } }
      local own = build({ levels = mine, noFlip = true }).postRecommendation.unit
      assert.equal(own, build({ levels = mine }).postRecommendation.unit)
    end)
  end)

  it("leaves an item G does not list, with nothing recorded, as it was", function()
    gear[30001] = nil
    local p = build()
    assert.is_nil(p.gearFlip)
    assert.is_nil(p.flipDurationIndex)
    assert.is_not.equal("gearflip", p.postRecommendation.mode)
  end)
end)
