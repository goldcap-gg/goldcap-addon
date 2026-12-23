local helper = require("spec.spec_helper")

-- WoW: Forever (Core/ForeverLowered.lua, which only GoldCap_Camelot.toc loads): a suffixed piece that
-- keeps coming back unsold, and is asked far over what players really paid for it, goes up cheaper on
-- its own. Prices are copper: 3g is 30000, 4s is 400.
describe("the price of gear that keeps coming back (WoW: Forever)", function()
  local GC, real, returns

  local LINK = "|cff1eff00|Hitem:6267::::::::60::::1:12744:::::|h[Disciple's Pants of Shadow Protection]|h|r"
  local KEY = "item:6267:20:14299:0"
  local CONTEXT = { char = "Aya-Firemaw", region = "eu" }
  local NOW = 1800000000

  before_each(function()
    real, returns = 400, 3
    GC = helper.loadModule("Core/Acquisitions.lua")
    for _, m in ipairs({ "Core/Flips.lua", "Core/QuoteCache.lua", "Core/SellPositions.lua", "Core/PostQueue.lua",
      "Core/CancelQueue.lua", "Core/ForeverItemMarket.lua", "Core/ForeverGear.lua", "Core/ForeverLowered.lua" }) do
      helper.loadModule(m, GC)
    end
    GC.db = { settings = { sniper = {} } }
    GC.Data = { ForeverRealSale = function(itemID, version)
      return itemID == 6267 and version == "12744" and real or nil
    end }
    GC.ForeverListings = { Returns = function() return returns end }
  end)

  describe("the step", function()
    local function unit(fields)
      local o = { returns = 3, normal = 30000, real = 400 }
      for k, v in pairs(fields or {}) do o[k] = v end
      return GC.ForeverLowered.Unit(o)
    end

    it("halves with every return from the third, down to what players paid", function()
      assert.equal(15000, unit())
      assert.equal(7500, unit({ returns = 4 }))
      assert.equal(400, unit({ returns = 12 }))
      assert.equal(400, unit({ returns = 5000 }))
    end)

    it("never goes under what gives the money back", function()
      assert.equal(1000, unit({ returns = 12, breakeven = 1000 }))
      assert.is_nil(unit({ returns = 12, breakeven = 30000 }))
      assert.is_nil(unit({ returns = 12, breakeven = 45000 }))
    end)

    it("is on whole silver, rounded up", function()
      assert.equal(3800, unit({ normal = 30000, returns = 5 }))   -- 37s 50c
      assert.equal(1100, unit({ returns = 12, breakeven = 1053 }))
    end)

    it("leaves a price alone before the third return, near what players paid, or with no such price", function()
      assert.is_nil(unit({ returns = 2 }))
      assert.is_nil(unit({ normal = 800 }))
      assert.equal(500, unit({ normal = 900 }))
      local o = { returns = 9, normal = 30000 }
      assert.is_nil(GC.ForeverLowered.Unit(o))
    end)
  end)

  -- Item 6267 "of Shadow Protection": one in the bags, or with `listed` up at that price, under the
  -- cheapest other lot at `ask`.
  local function build(opts)
    opts = opts or {}
    local listed, ask = opts.listed, opts.ask or 30000
    local levels = { { unitPrice = ask, quantity = 1 } }
    if listed then
      levels[#levels + 1] = { unitPrice = listed, quantity = 1, ownerQty = 1, ownerItem = true }
      table.sort(levels, function(a, b) return a.unitPrice < b.unitPrice end)
    end
    return GC.SellPositions.Build({
      acquisitions = opts.paid and { { id = "acq:1", source = "goldcap", itemID = 6267, positionKey = KEY,
        remainingQty = 1, remainingTotal = opts.paid, acquiredAt = NOW - 86400, character = CONTEXT.char,
        region = CONTEXT.region } } or {},
      ownedLots = listed and { { itemID = 6267, positionKey = KEY, quantity = 1, unitPrice = listed, itemLink = LINK,
        auctionID = 555, firstSeenAt = NOW - 86400 } } or {},
      bagStock = listed and {} or { { positionKey = KEY, itemID = 6267, quoteKey = KEY, quantity = 1,
        itemName = "Disciple's Pants of Shadow Protection", stacks = { { bag = 0, slot = 1, quantity = 1, link = LINK } } } },
      quotes = { [KEY] = { unit = ask, at = NOW - 1, levels = levels } },
      statsByItemID = {}, context = CONTEXT, now = NOW, oneLevelPerItem = true, defaultPrice = opts.default,
      chosenUnits = opts.chosen and { [KEY] = opts.chosen } or nil,
      rules = opts.rule and { ruleFor = function() return opts.rule end, roundsFor = function() return 0 end } or nil,
      gearFlipFor = opts.flip and function() return { post = 25000, named = 25000, days = 1 } end or nil,
      cancelForfeit = function() return 10 end, relistDeposit = function() return 10 end,
      loweredFor = not opts.off and GC.ForeverLowered.ForPosition or nil,
    })[1]
  end

  local function plan(p, override)
    return GC.SellPositions.BuildPostPlan(p, { itemID = 6267, exactQty = 1, positionKey = KEY },
      { unit = p.freshMarketUnit, fresh = true }, override and { overrideUnit = override } or nil)
  end

  it("is what the row shows and what POST lists at", function()
    local p = build()
    assert.same({ 15000, "lowered", false }, { p.postRecommendation.unit, p.postRecommendation.mode,
      p.postRecommendation.belowCost })
    assert.same({ unit = 15000, normal = 30000, real = 400, returns = 3 }, p.lowered)
    assert.equal(15000, plan(p).unitPrice)
  end)

  it("starts from the seller's default price, and says no default set it", function()
    local p = build({ default = "under" })
    assert.same({ 15000, "lowered" }, { p.postRecommendation.unit, p.postRecommendation.mode })
    assert.is_nil(p.postRecommendation.defaultId)
  end)

  it("keeps to what the piece cost", function()
    returns = 12
    local p = build({ paid = 9500 })
    assert.equal(10000, p.postRecommendation.unit)
    assert.is_false(p.postRecommendation.belowCost)
    assert.equal(10000, plan(p).unitPrice)
  end)

  it("gives way to a price the seller typed", function()
    local p = build({ chosen = 28000 })
    assert.same({ 28000, "chosen" }, { p.postRecommendation.unit, p.postRecommendation.mode })
    assert.is_nil(p.lowered)
    assert.equal(28000, plan(p, 28000).unitPrice)
  end)

  it("leaves a followed group's item and a gear flip to their own prices", function()
    local ruled = build({ rule = { floorUnit = 100 } })
    assert.is_nil(ruled.lowered)
    assert.equal(30000, ruled.postRecommendation.unit)
    local flip = build({ flip = true })
    assert.is_nil(flip.lowered)
    assert.equal(25000, flip.postRecommendation.unit)
  end)

  it("changes nothing with it off, before the third return, or where nobody's sales are known", function()
    local before = build({ off = true })
    assert.is_nil(before.lowered)
    assert.equal(30000, before.postRecommendation.unit)
    returns = 2
    assert.same(before, build())
    returns, real = 9, nil
    assert.same(before, build())
  end)

  -- Its own lot at the lowered price stands under dearer ones on purpose: pulling it would put it up at
  -- the same price again, a deposit lost every round.
  it("lets a lot stand at the lowered price", function()
    local without = build({ listed = 15000, off = true })
    assert.is_true(without.facts.underpriced)
    local p = build({ listed = 15000 })
    assert.is_false(p.facts.underpriced)
    assert.is_nil(p.underpricedUnit)
    assert.is_nil(p.facts.raise)
    assert.is_nil(p.ownedLots[1].raisePct)
    assert.is_nil(p.lowered)   -- nothing in the bags to post: no price was lowered
  end)

  it("still says so of a lot far under what players really paid", function()
    real = 5000
    assert.is_true(build({ listed = 1000 }).facts.underpriced)
  end)
end)
