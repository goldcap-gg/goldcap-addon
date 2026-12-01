local helper = require("spec.spec_helper")

-- Core/BuyOverLimit.lua and the two engine entries it rides on: a buy the player chooses to make
-- past their own limits ("Buy anyway"), past the price a row is measured against ("your limit")
-- and past "Max wallet per buy %", never past the gold the character holds. The decisions come
-- from the engines that make every other (GC.SniperDecision, GC.Caps); this file says what is
-- past the limits and in what words.
describe("Buy past the player's limits", function()
  local GC, BOL, S

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    for _, file in ipairs({ "Core/Book.lua", "Core/Caps.lua", "Core/SniperDecision.lua", "Core/DealMath.lua",
      "Core/DealCard.lua", "Core/BuyOverLimit.lua" }) do
      helper.loadModule(file, GC)
    end
    BOL, S = GC.BuyOverLimit, GC.SniperDecision
  end)

  after_each(function() _G.GetCoinTextureString = nil end)

  -- dustin's book on WoW: Forever, 30.11 (Sealed Artisan's Writ): 21s x1 and 22s x4 under his
  -- limit of 22s85c, then 25s x1, 30s x1 and 57s83c x5. The window offered 5 and no more.
  local WRIT = { { unitPrice = 2100, quantity = 1 }, { unitPrice = 2200, quantity = 4 },
    { unitPrice = 2500, quantity = 1 }, { unitPrice = 3000, quantity = 1 }, { unitPrice = 5783, quantity = 5 } }

  local function writ(over)
    local input = { ceilingUnit = 2285, kind = "market", exitUnit = 3500, levels = WRIT,
      limits = { maxQuantity = 200, budget = 1000000 }, minimumProfit = 100,
      depositForQuantity = function() return 0 end }
    for k, v in pairs(over or {}) do input[k] = v end
    return input
  end

  describe("past a WoW: Forever ceiling", function()
    it("buys under the limit what the window offers as ALL", function()
      local d = S.EvaluateCeiling(writ())
      assert.is_true(d.buyable)
      assert.equal(5, d.quantity)
      assert.equal(10900, d.entryTotal)
    end)

    local cases = {
      -- what the player raised it to, what it costs, how many are past the limit, the dearest
      { 6, 13400, 1, 2500 },
      { 7, 16400, 2, 3000 },
      { 9, 27966, 4, 5783 },
    }
    for _, c in ipairs(cases) do
      it(("buys %d, the cheapest first, with %d past the limit at up to %dc"):format(c[1], c[3], c[4]), function()
        local d = S.EvaluateCeilingPast(writ({ fixedQuantity = c[1], gold = 1000000 }))
        assert.equal("SAFE", d.status)
        assert.is_true(d.buyable)
        assert.equal(c[1], d.quantity)
        assert.equal(c[2], d.entryTotal)
        assert.equal(2285, d.ceiling) -- the row still names the limit it is past
        assert.equal("market", d.forever)
        local marked = BOL.Mark(d, { quantity = c[1], under = 5, levels = WRIT, gold = 1000000,
          budget = 250000, share = 0.25, ahValue = 3500 })
        assert.equal(d, marked)
        assert.equal(c[3], d.over.units)
        assert.equal(c[4], d.over.dearest)
        assert.is_false(d.over.walletPast)
        -- Sold at the AH value, after the 5% cut: the same figure the panel gives a market buy.
        assert.equal(GC.DealCard.AtPrice(c[1], c[2], 3500), d.over.profit)
      end)
    end

    it("prices the figures with the engine's own resale, profit floor or not", function()
      local d = S.EvaluateCeilingPast(writ({ fixedQuantity = 12, gold = 1000000 }))
      assert.is_true(d.buyable) -- 5 at 57s83c lose money; the player's call, said in the warning
      assert.equal(12, d.quantity)
      assert.is_true(d.stressProfit < 100)
      assert.equal(3500, d.refUnit)
    end)

    it("never past the gold the character holds, nor past what is listed", function()
      assert.is_false(S.EvaluateCeilingPast(writ({ fixedQuantity = 6, gold = 13399 })).buyable)
      assert.is_false(S.EvaluateCeilingPast(writ({ fixedQuantity = 13, gold = 1000000 })).buyable)
    end)

    it("holds a server quote to what the units cost on the book", function()
      assert.is_true(S.EvaluateCeilingPast(writ({ fixedQuantity = 6, gold = 1000000, quotedTotal = 13400 })).buyable)
      assert.same({ "requote_broke_safety" },
        S.EvaluateCeilingPast(writ({ fixedQuantity = 6, gold = 1000000, quotedTotal = 13401 })).reasons)
    end)
  end)

  describe("the warning", function()
    it("says how many are past the limit, at what price, and what they make at the AH value", function()
      local d = BOL.Mark({ entryTotal = 13400, deposit = 0 }, { quantity = 6, under = 5, levels = WRIT,
        gold = 1000000, budget = 250000, share = 0.25, ahValue = 3500 })
      assert.equal("1 past your limit, the dearest at " .. GC.Util.FormatMoney(2500) .. ". Sold at the AH value of "
        .. GC.Util.FormatMoney(3500) .. ", the 6 make +" .. GC.Util.FormatMoney(d.over.profit) .. ". After this buy the"
        .. " next listing is " .. GC.Util.FormatMoney(3000) .. ". Posted a copper under it, the 6 make +"
        .. GC.Util.FormatMoney(d.over.afterProfit) .. ".", BOL.Text(d.over))
    end)

    -- The owner's Turtle Meat on WoW: Forever, 01.12: 1s25c x5 and 1s99c x33 under the limit of
    -- 2s8c, then 2s30c x2, 2s65c x23, 2s67c x69. 40 bought clear the way to 2s65c.
    it("names the listing the buy leaves first in line, and what a post a copper under it makes", function()
      local turtle = { { unitPrice = 125, quantity = 5 }, { unitPrice = 199, quantity = 33 },
        { unitPrice = 230, quantity = 2 }, { unitPrice = 265, quantity = 23 }, { unitPrice = 267, quantity = 69 } }
      assert.equal(265, BOL.After(turtle, 40))
      assert.equal(230, BOL.After(turtle, 38))       -- the 2s30c lots are still up
      assert.equal(230, BOL.After(turtle, 39))       -- one of them is
      assert.is_nil(BOL.After(turtle, 132))          -- the whole book
      local d = BOL.Mark({ entryTotal = 7652, deposit = 696 }, { quantity = 40, under = 38, levels = turtle,
        gold = 2272779, budget = 454555, share = 0.2, ahValue = 245 })
      assert.equal(265, d.over.after)
      assert.equal(1684, d.over.afterProfit)         -- 40 at 2s64c, less the 5% cut, the cost and the deposit
      assert.equal(962, d.over.profit)               -- the window's own figure at the AH value
    end)

    it("says what share of the gold the buy spends against the player's limit", function()
      local d = BOL.Mark({ entryTotal = 2001 }, { quantity = 2, under = 2, gold = 10000, budget = 500, share = 0.05 })
      assert.equal("This buy spends 21% of your gold. Your Max wallet per buy % is 5%.", BOL.Text(d.over))
    end)

    it("is nothing when nothing is past the limits", function()
      assert.is_nil(BOL.Mark({ entryTotal = 500 }, { quantity = 2, under = 2, gold = 10000, budget = 500, share = 0.05 }))
      assert.is_nil(BOL.Mark({}, { quantity = 2, under = 0 }))
    end)
  end)

  describe("the amount the player may raise it to", function()
    local cases = {
      { "every unit listed, with the gold for all of them", 1000000, 12 },
      { "what the gold pays for, cheapest first", 13400, 6 },
      { "nothing, with no gold", 0, 0 },
    }
    for _, c in ipairs(cases) do
      it("is " .. c[1], function() assert.equal(c[3], BOL.Top(WRIT, c[2])) end)
    end

    it("never takes a unit the book does not have", function()
      assert.is_nil(BOL.Dearest(WRIT, 13))
      assert.equal(2200, BOL.Dearest(WRIT, 5))
    end)
  end)

  describe("past a YOUR PRICE cap", function()
    local LADDER = { { unitPrice = 100, quantity = 10 }, { unitPrice = 190, quantity = 10 }, { unitPrice = 250, quantity = 10 } }
    local cap = { c = 200, l = 0 }

    it("buys exactly what was asked, past the price, and keeps the cap's price to name", function()
      local d = BOL.CapPast(cap, LADDER, 25, 100000)
      assert.is_true(d.buyable)
      assert.is_true(d.cap)
      assert.equal(25, d.quantity)
      assert.equal(1000 + 1900 + 1250, d.entryTotal)
      assert.equal(200, d.capUnit)
    end)

    it("refuses what the gold cannot pay and a quote above the book", function()
      assert.is_nil(BOL.CapPast(cap, LADDER, 25, 4149))
      assert.is_nil(BOL.CapPast(cap, LADDER, 25, 100000, 4151))
      assert.equal(4100, BOL.CapPast(cap, LADDER, 25, 100000, 4100).entryTotal)
    end)
  end)

  describe("past the wallet share on a market row", function()
    local function input(wallet, budget)
      return {
        now = 100000,
        market = { kind = "region_commodity", source = "import", sourceAt = 92800, marketValue = 3000000,
          stressUnit = 3000000, soldPerDay = 100000, sellThroughBps = 7000, liquidityConfidence = 70,
          currentQty = 0, listings = 3, observations = 12, madBps = 0, trend24hPct = -9 },
        live = { itemID = 42, fixedQuantity = 200,
          levels = { { unitPrice = 1000000, quantity = 200 }, { unitPrice = 3000001, quantity = 1 } } },
        walletCopper = wallet, budget = budget,
        depositForQuantity = function() return 0 end,
        config = { maxCapitalShare = 0.05, maxDailyDemandShare = 0.02, maxQuantity = 200,
          minimumProfitCopper = 1000000, minimumRoi = 0.10 },
      }
    end

    it("is a buy when only the share refuses and the gold pays for it", function()
      local plain = S.Evaluate(input(2000000000))
      assert.is_false(plain.buyable)
      local lifted = S.Evaluate(input(2000000000, 2000000000))
      local d = BOL.PastWallet(plain, lifted)
      assert.equal(lifted, d)
      assert.equal(200, d.quantity)
      assert.is_true(BOL.Mark(d, { quantity = 200, under = 200, gold = 2000000000, budget = 100000000,
        share = 0.05 }).over.walletPast)
    end)

    it("is no buy when the gold itself is short", function()
      local plain = S.Evaluate(input(150000000))
      assert.is_nil(BOL.PastWallet(plain, S.Evaluate(input(150000000, 150000000))))
    end)

    it("is no buy when the share never refused it", function()
      local plain = S.Evaluate(input(10000000000))
      assert.is_true(plain.buyable)
      assert.is_nil(BOL.PastWallet(plain, S.Evaluate(input(10000000000, 10000000000))))
    end)

    it("refuses a budget that is not a whole number of copper", function()
      assert.equal("invalid_input", S.Evaluate(input(2000000000, 1.5)).reasons[1])
    end)
  end)

  describe("a pane the share alone refused", function()
    local cases = {
      { "the gold pays for it", { needsGold = 400000, entryTotal = 20000 }, 100000, true },
      { "the gold does not", { needsGold = 400000, entryTotal = 20000 }, 19999, false },
      { "another reason refused it", { entryTotal = 20000 }, 100000, false },
      { "it is a buy already", { buyable = true, needsGold = 400000, entryTotal = 20000 }, 100000, false },
    }
    for _, c in ipairs(cases) do
      it((c[4] and "may" or "may not") .. " be raised when " .. c[1], function()
        assert.equal(c[4], BOL.Raisable(c[2], c[3]))
      end)
    end
  end)

  describe("a single lot", function()
    local function lot()
      return BOL.Mark({ entryTotal = 800000, candidate = { auctionID = 9, buyout = 800000 } },
        { quantity = 1, under = 1, gold = 10000000, budget = 500000, share = 0.05, lot = true })
    end

    it("warns on its first click and buys on the second", function()
      local d = lot()
      assert.is_false(BOL.Shown(d))
      assert.is_true(BOL.FirstClick(d))
      assert.is_true(BOL.Shown(d))
      assert.is_false(BOL.FirstClick(d))
      assert.is_false(BOL.FirstClick(d))
    end)

    it("starts over on a new decision", function()
      local d = lot()
      BOL.FirstClick(d)
      assert.is_true(BOL.FirstClick(lot()))
    end)

    it("never asks a second click of a commodity, nor of a buy under the limits", function()
      local commodity = BOL.Mark({ entryTotal = 13400 }, { quantity = 6, under = 5, levels = WRIT })
      assert.is_true(BOL.Shown(commodity))
      assert.is_false(BOL.FirstClick(commodity))
      assert.is_false(BOL.FirstClick({ entryTotal = 100 }))
    end)
  end)

  it("lets neither the DEALS key nor the wheel press a buy past the limits", function()
    assert.is_false(BOL.KeyMayPress(BOL.Mark({ entryTotal = 13400 }, { quantity = 6, under = 5, levels = WRIT })))
    assert.is_true(BOL.KeyMayPress({ entryTotal = 10900, quantity = 5 }))
    assert.is_true(BOL.KeyMayPress(nil))
  end)
end)
