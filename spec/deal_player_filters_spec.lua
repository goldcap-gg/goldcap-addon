local helper = require("spec.spec_helper")

-- The player's own two DEALS filters (Discord 2026-12-11: "a 10g limit on all purchases, a discount
-- starting from 75%"): "Max gold per buy" and "Min discount %" (settings.sniper.maxBuyCopper and
-- minDiscountPct, 0 off). Read in one place (GC.SniperDecision.PlayerFilters), held by the per-buy
-- limits every decision reads, by the Check's quantity and by the board.
describe("the player's DEALS filters", function()
  local GC, S

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    for _, file in ipairs({ "Core/Book.lua", "Core/Caps.lua", "Core/SniperDecision.lua", "Core/DealMath.lua",
      "Core/DealCard.lua", "Core/BuyOverLimit.lua" }) do
      helper.loadModule(file, GC)
    end
    S = GC.SniperDecision
  end)

  after_each(function() _G.GetCoinTextureString = nil end)

  local function config(over)
    local c = { maxCapitalShare = 0.05, maxDailyDemandShare = 0.02, maxQuantity = 200,
      minimumProfitCopper = 1000000, minimumRoi = 0.10 }
    for k, v in pairs(over or {}) do c[k] = v end
    return c
  end

  -- SniperDecision's own fixture: a 300g market value, 200 units listed at 100g and one just over
  -- the market, a wallet far past any limit.
  local function input(over, levels)
    return {
      now = 100000,
      market = {
        kind = "region_commodity", source = "import", sourceAt = 92800,
        marketValue = 3000000, stressUnit = 3000000, soldPerDay = 100000,
        sellThroughBps = 7000, liquidityConfidence = 70, currentQty = 0,
        listings = 3, observations = 12, madBps = 0, trend24hPct = -9,
      },
      live = { itemID = 42, levels = levels
        or { { unitPrice = 1000000, quantity = 200 }, { unitPrice = 3000001, quantity = 1 } } },
      walletCopper = 10000000000,
      depositForQuantity = function() return 0 end,
      config = config(over),
    }
  end

  local function has(result, reason)
    for _, got in ipairs(result.reasons) do if got == reason then return true end end
    return false
  end

  describe("PlayerFilters", function()
    local CASES = {
      { "nothing set", {}, nil, nil },
      { "both at 0", { maxBuyCopper = 0, minDiscountPct = 0 }, nil, nil },
      { "10g and 75%", { maxBuyCopper = 100000, minDiscountPct = 75 }, 100000, 0.75 },
      { "the cap alone", { maxBuyCopper = 100000 }, 100000, nil },
      { "the discount alone, at its top", { minDiscountPct = 99 }, nil, 0.99 },
    }
    for _, case in ipairs(CASES) do
      it("reads " .. case[1], function()
        local cap, discount = S.PlayerFilters(case[2])
        assert.equal(case[3], cap)
        assert.equal(case[4], discount)
      end)
    end

    it("reads a value the panel never writes as false, and every decision fails closed on it", function()
      for _, bad in ipairs({ { maxBuyCopper = -1 }, { maxBuyCopper = 1.5 }, { maxBuyCopper = "10" },
          { minDiscountPct = 100 }, { minDiscountPct = -5 }, { minDiscountPct = 0.5 } }) do
        assert.is_false((S.PlayerFilters(bad)))
        assert.is_nil(S.BuyLimits(config(bad), 1000000))
        assert.is_false(S.Evaluate(input(bad)).buyable)
      end
    end)
  end)

  describe("Max gold per buy", function()
    it("holds the budget under the wallet share, and says it is the tighter limit", function()
      local limits = S.BuyLimits(config({ maxBuyCopper = 100000 }), 10000000000)
      assert.equal(100000, limits.budget)
      assert.equal(100000, limits.cap)
      assert.is_true(limits.capped)
    end)

    it("leaves the wallet share the budget where that is the tighter", function()
      local limits = S.BuyLimits(config({ maxBuyCopper = 100000000 }), 1000000)
      assert.equal(50000, limits.budget)
      assert.is_nil(limits.capped)
    end)

    it("changes nothing while it is off", function()
      assert.same({ maxQuantity = 200, budget = 500000000, share = 0.05 },
        S.BuyLimits(config({ maxBuyCopper = 0 }), 10000000000))
    end)

    it("makes a commodity buy smaller to fit, rather than refusing it", function()
      local result = S.Evaluate(input({ maxBuyCopper = 50000000 })) -- 5,000g: 50 of the 100g units
      assert.is_true(result.buyable)
      assert.is_true(result.quantity <= 50)
      assert.is_true(result.entryTotal <= 50000000)
    end)

    it("names itself when even one unit costs more, with no gold to ask for", function()
      local result = S.Evaluate(input({ maxBuyCopper = 500000 })) -- 50g, under one 100g unit
      assert.is_false(result.buyable)
      assert.is_true(has(result, "buy_cap"))
      assert.is_false(has(result, "capital_limit"))
      assert.is_nil(result.needsGold)
      assert.equal("Costs more than the gold one buy may take.", S.ReasonText("buy_cap"))
    end)

    it("names itself over a wallet too small as well, since no wallet would buy it", function()
      local over = input({ maxBuyCopper = 500000 })
      over.walletCopper = 1000000 -- 100g: its 5% is 5g, and the 50g cap holds past that
      local result = S.Evaluate(over)
      assert.is_true(has(result, "buy_cap"))
      assert.is_false(has(result, "capital_limit"))
      assert.is_nil(result.needsGold)
    end)

    it("still asks for gold where the wallet share is what stands in the way", function()
      local over = input({ maxBuyCopper = 100000000 }) -- 10,000g: room for 100 units
      over.walletCopper = 1000000
      local result = S.Evaluate(over)
      assert.is_true(has(result, "capital_limit"))
      assert.is_true(type(result.needsGold) == "number" and result.needsGold > 1000000)
    end)

    it("names itself on a WoW: Forever row too", function()
      local d = S.EvaluateCeiling({ ceilingUnit = 2285, kind = "market", exitUnit = 3500,
        levels = { { unitPrice = 2100, quantity = 1 }, { unitPrice = 2200, quantity = 4 } },
        limits = { maxQuantity = 200, budget = 2000, cap = 2000, capped = true }, minimumProfit = 100,
        depositForQuantity = function() return 0 end })
      assert.equal("buy_cap", d.reasons[1])
    end)
  end)

  describe("Min discount %", function()
    it("refuses a buy none of whose units is that far under the market", function()
      local result = S.Evaluate(input({ minDiscountPct = 75 })) -- 100g against 300g is 67% off
      assert.is_false(result.buyable)
      assert.is_true(has(result, "price_rose"))
    end)

    it("leaves a buy alone whose units all are", function()
      local result = S.Evaluate(input({ minDiscountPct = 60 }))
      assert.is_true(result.buyable)
      assert.equal(200, result.quantity)
    end)

    it("buys only the units at or under its price", function()
      local result = S.Evaluate(input({ minDiscountPct = 75 }, {
        { unitPrice = 600000, quantity = 100 }, { unitPrice = 1000000, quantity = 100 },
        { unitPrice = 3000001, quantity = 1 } }))
      assert.is_true(result.buyable)
      assert.is_true(result.quantity <= 100)
    end)

    it("refuses a quantity already chosen that reaches past those units", function()
      local over = input({ minDiscountPct = 75 }, {
        { unitPrice = 600000, quantity = 100 }, { unitPrice = 1000000, quantity = 100 } })
      over.live.fixedQuantity = 150
      local result = S.Evaluate(over)
      assert.is_false(result.buyable)
      assert.is_true(has(result, "price_rose"))
    end)
  end)

  describe("on the board (GC.DealMath.FiltersAdmit)", function()
    local ID = 4242
    local function admits(deal, over)
      local cfg = { watchPins = {} }
      for k, v in pairs(over) do cfg[k] = v end
      return GC.DealMath.FiltersAdmit(deal, cfg)
    end

    it("keeps off a row not as far under the market as the setting, by the discount it shows", function()
      local ok, why = admits({ itemID = ID, discount = 0.70, unitPrice = 100 }, { minDiscountPct = 75 })
      assert.is_false(ok)
      assert.equal("discount", why)
      assert.is_true(admits({ itemID = ID, discount = 0.75, unitPrice = 100 }, { minDiscountPct = 75 }))
      assert.is_true(admits({ itemID = ID, discount = 0.70, unitPrice = 100 }, { minDiscountPct = 0 }))
    end)

    it("never keeps off for the discount a row not measured against the market, or a pin", function()
      local low = 0.05
      for _, row in ipairs({
        { itemID = ID, discount = low, forever = "vendor" },
        { itemID = ID, discount = low, cap = 100 },
        { itemID = ID, discount = low, capFollowed = true },
        { itemID = ID, discount = low, refSource = "group" },
      }) do
        assert.is_true(admits(row, { minDiscountPct = 75 }))
      end
      assert.is_true(admits({ itemID = ID, discount = low }, { minDiscountPct = 75, watchPins = { ID } }))
    end)

    it("keeps off a row whose one unit costs more than Max gold per buy", function()
      local ok, why = admits({ itemID = ID, unitPrice = 100001, discount = 0.9 }, { maxBuyCopper = 100000 })
      assert.is_false(ok)
      assert.equal("cap", why)
      assert.is_true(admits({ itemID = ID, unitPrice = 100000, discount = 0.9 }, { maxBuyCopper = 100000 }))
      assert.is_true(admits({ itemID = ID, unitPrice = 0, priceUnknown = true }, { maxBuyCopper = 100000 }))
      assert.is_true(admits({ itemID = ID, unitPrice = 100001 }, { maxBuyCopper = 100000, watchPins = { ID } }))
    end)

    it("reads a setting the panel never writes as off", function()
      assert.is_true(admits({ itemID = ID, unitPrice = 100001, discount = 0.1 },
        { maxBuyCopper = -1, minDiscountPct = 75 }))
    end)
  end)

  describe("the warning on a buy past it", function()
    it("names the gold one buy may take, and not the wallet share the buy is under", function()
      local d = GC.BuyOverLimit.Mark({ entryTotal = 200000 }, { quantity = 1, under = 1, gold = 10000000,
        budget = 100000, share = 0.05, cap = 100000, lot = true })
      assert.equal("This buy costs " .. GC.Util.FormatMoney(200000) .. ". One buy may take "
        .. GC.Util.FormatMoney(100000) .. ".", GC.BuyOverLimit.Text(d.over))
    end)

    it("names both when the buy is past both", function()
      local d = GC.BuyOverLimit.Mark({ entryTotal = 200000 }, { quantity = 1, under = 1, gold = 1000000,
        budget = 50000, share = 0.05, cap = 100000, lot = true })
      local text = GC.BuyOverLimit.Text(d.over)
      assert.truthy(text:find("of your gold. One buy may take 5% of it.", 1, true))
      assert.truthy(text:find("This buy costs", 1, true))
    end)
  end)
end)
