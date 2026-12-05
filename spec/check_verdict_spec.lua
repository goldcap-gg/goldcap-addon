local helper = require("spec.spec_helper")

-- What the check panel SAYS, decided away from the panel that draws it.
--
-- UI/SniperFrame.lua is 6,400 lines and several specs reach into it through
-- debug.getupvalue chains, so every content decision made in there is one nothing can
-- test directly. These are content decisions -- which figure leads, in what unit, which
-- four facts back it, whether there is anything left to act on -- and they are exactly
-- the ones the owner's in-game session found wrong: a panel that reserved 94px for a
-- number a refusal never has, printed the same sentence three times, and showed a
-- quantity box on a verdict where nothing could be bought.
describe("CheckVerdict", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/SniperDecision.lua", GC)
    helper.loadModule("Core/CheckVerdict.lua", GC)
  end)

  local function decision(over)
    local d = {
      status = "AVOID", buyable = false, reasons = {}, quantity = 200,
      entryTotal = 6220000, entryUnitDisplay = 31100, exitUnit = 27700,
      stressProfit = nil, informational = nil,
    }
    for k, v in pairs(over or {}) do d[k] = v end
    return d
  end

  -- `pairs` skips a nil value, so an override table cannot UNSET a field -- which quietly
  -- made "no sales rate" a test against the default rate of 412. NONE is the sentinel.
  local NONE = {}

  local function market(over)
    local m = { marketValue = 30400, stressUnit = 27700, soldPerDay = 412,
      sellThroughBps = 8800, liquidityConfidence = 90, listings = 17, currentQty = 707550 }
    for k, v in pairs(over or {}) do m[k] = (v ~= NONE) and v or nil end
    return m
  end

  local function factById(verdict, id)
    for _, fact in ipairs(verdict.facts) do if fact.id == id then return fact end end
  end

  describe("tone", function()
    it("is clear when the engine will buy the whole requested lot", function()
      local v = GC.CheckVerdict.Build(decision({ status = "SAFE", buyable = true, stressProfit = 2180000 }), market())
      assert.equal("clear", v.tone)
      assert.is_true(v.actionable)
    end)

    -- The engine caps quantity by itself and files demand_limit as a NOTE (severity 0,
    -- see SniperDecision's own `add`), leaving the decision SAFE with a smaller number.
    -- The panel says nothing about that today: the player asked for 200, is buying 46,
    -- and is never told which -- or why.
    it("is adjust when the engine quietly bought less than the maximum", function()
      local v = GC.CheckVerdict.Build(decision({
        status = "SAFE", buyable = true, quantity = 46, stressProfit = 611000,
        reasons = { "demand_limit" }, informational = { demand_limit = true },
      }), market({ soldPerDay = 46 }))
      assert.equal("adjust", v.tone)
      assert.is_true(v.actionable)
      assert.same({ kind = "units", quantity = 46 }, v.hero)
    end)

    -- Nothing on a refusal can be acted on, so the quantity box and its quick-fill chips
    -- have nothing to do -- they are the bulk of what the panel makes a player read past.
    it("is refuse when the engine will not buy, and nothing is actionable", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "price_history_sparse" } }), market())
      assert.equal("refuse", v.tone)
      assert.is_false(v.actionable)
    end)

    it("leads with the reason that refused, never with an informational note", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "demand_limit", "stress_profit_below_buffer" },
        informational = { demand_limit = true },
      }), market())
      assert.equal("stress_profit_below_buffer", v.reason)
    end)
  end)

  -- The hero answers one question -- what happens to my gold -- and changes UNIT rather
  -- than going blank, which is what the old panel did on every refusal: four cards of
  -- dashes and a 94px hole where the figure would have been.
  describe("hero", function()
    it("is the loss, in gold, when the exit is known and does not clear the floor", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "stress_profit_below_buffer" }, stressProfit = -1240000,
      }), market())
      assert.same({ kind = "gold", copper = -1240000 }, v.hero)
    end)

    it("is the profit, in gold, when the trade is clear", function()
      local v = GC.CheckVerdict.Build(decision({ status = "SAFE", buyable = true, stressProfit = 2180000 }), market())
      assert.same({ kind = "gold", copper = 2180000 }, v.hero)
    end)

    -- Gold is the wrong unit for a liquidity refusal: the price may be fine and the trap
    -- is the months you would hold it. 200 units at 3 a day is 66.6 -> 66 whole days.
    it("is time, not gold, when the trap is how slowly it sells", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "velocity_too_low" }, stressProfit = 184000,
      }), market({ soldPerDay = 3 }))
      assert.same({ kind = "days", days = 66 }, v.hero)
    end)

    -- The owner's own screenshot: HOT at -81%, refused because the value cannot be
    -- trusted. Printing a loss figure here would invent precision out of the very number
    -- being refused, so the hero says what is true instead.
    it("refuses to put a figure on a value it has just called untrustworthy", function()
      for _, reason in ipairs({ "price_history_sparse", "listings_too_low",
          "market_value_estimated", "source_stale", "bundled_data_unverified" }) do
        local v = GC.CheckVerdict.Build(decision({ reasons = { reason }, stressProfit = -1240000 }), market())
        assert.same({ kind = "unpriceable" }, v.hero, reason .. " should not print a figure")
      end
    end)

    it("falls back to unpriceable when no exit was ever worked out", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "stress_exit_missing" } }), market())
      assert.same({ kind = "unpriceable" }, v.hero)
    end)

    -- A hold measured in whole days is only a meaningful headline when there IS one:
    -- 200 units at 412 a day floors to "0 days", which reads as instant rather than as
    -- fast. Anything under a day falls back rather than printing a zero.
    it("does not put a zero on the clock", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "sell_through_too_low" }, stressProfit = -1000,
      }), market({ soldPerDay = 412 }))
      assert.same({ kind = "gold", copper = -1000 }, v.hero)
    end)

    -- "No sales data" is a refusal about SPEED, not about price: the exit was worked out,
    -- so the loss figure is real and worth showing. What it must not do is manufacture a
    -- hold time out of a rate it does not have.
    it("does not divide by a sales rate it does not have", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "velocity_missing" }, stressProfit = -1000,
      }), market({ soldPerDay = NONE }))
      assert.equal("gold", v.hero.kind)
    end)

    it("has nothing to say when neither the price nor the speed is known", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "velocity_missing" } }),
        market({ soldPerDay = NONE }))
      assert.same({ kind = "unpriceable" }, v.hero)
    end)
  end)

  -- A meter is only honest where a scale is real: a percentage, a threshold the engine
  -- itself applies, or a pair sharing one ceiling. Everything else gets no bar, which is
  -- what stops the meters from competing with the figure above them.
  describe("facts", function()
    it("meters the seller count against the engine's own floor of three", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "listings_too_low" } }), market({ listings = 2 }))
      local sellers = factById(v, "sellers")
      assert.equal(2, sellers.count)
      assert.equal("bad", sellers.tone)
      assert.is_truthy(sellers.meter)
      assert.is_true(sellers.meter.at < sellers.meter.gate)
    end)

    it("meters sell-through as the percentage it already is", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "sell_through_too_low" } }), market({ sellThroughBps = 4100 }))
      local through = factById(v, "sellThrough")
      assert.equal(4100, through.bps)
      assert.is_near(0.41, through.meter.at, 0.001)
      assert.is_near(0.60, through.meter.gate, 0.001)
    end)

    -- In versus out, on one ceiling, so the shortfall is visible before either number is
    -- read rather than being arithmetic the player has to do.
    it("puts what you pay and what you get back on a shared ceiling", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "stress_profit_below_buffer" }, entryTotal = 6220000, stressProfit = -960000,
      }), market())
      local pay, get = factById(v, "youPay"), factById(v, "youGet")
      assert.equal(6220000, pay.copper)
      assert.equal(5260000, get.copper)
      assert.equal(1, pay.meter.at)
      assert.is_near(5260000 / 6220000, get.meter.at, 0.0001)
      assert.equal("bad", get.tone)
    end)

    -- The refusal IS a comparison, so the floor the trade fell short of sits right under
    -- what came back -- "+38g" against "Your minimum 150g" -- instead of the player having to
    -- open Settings to remember which number the engine was holding them to.
    it("names the profit floor on a profit refusal", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "stress_profit_below_buffer" }, entryTotal = 150000000,
        stressProfit = 380000, requiredProfit = 15000000,
      }), market())
      assert.same({ kind = "gold", copper = 380000 }, v.hero)
      local floor = factById(v, "yourMinimum")
      assert.equal(15000000, floor.copper)
      assert.equal("youPay", v.facts[1].id)
      assert.equal("youGet", v.facts[2].id)
      assert.equal("yourMinimum", v.facts[3].id)
    end)

    it("skips an absent fact without dropping the ones offered after it", function()
      -- No requiredProfit on the decision: the "Your minimum" slot is empty, and the market
      -- facts behind it must still fill the block.
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "stress_profit_below_buffer" }, entryTotal = 6220000, stressProfit = -960000,
      }), market())
      assert.equal(4, #v.facts)
      assert.is_nil(factById(v, "yourMinimum"))
      assert.equal("sellThrough", v.facts[3].id)
    end)

    it("gives a figure with no natural ceiling no meter at all", function()
      local v = GC.CheckVerdict.Build(decision({
        reasons = { "velocity_too_low" }, stressProfit = 184000,
      }), market({ soldPerDay = 3 }))
      assert.is_nil(factById(v, "goldTiedUp").meter)
    end)

    it("never offers more than four, so the block cannot outgrow the panel", function()
      for _, reason in ipairs({ "price_history_sparse", "stress_profit_below_buffer",
          "velocity_too_low", "listings_too_low", "capital_limit" }) do
        local v = GC.CheckVerdict.Build(decision({ reasons = { reason }, stressProfit = -1000 }), market())
        assert.is_true(#v.facts <= 4, reason .. " offered " .. #v.facts)
        assert.is_true(#v.facts > 0, reason .. " offered none")
      end
    end)

    it("skips a fact the market cannot answer rather than showing a dash", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "price_history_sparse" } }),
        market({ listings = NONE, liquidityConfidence = NONE, marketValue = NONE }))
      for _, fact in ipairs(v.facts) do
        assert.is_truthy(fact.count or fact.copper or fact.bps or fact.days or fact.text,
          fact.id .. " carries no value")
      end
    end)
  end)

  -- The board tiers off the imported snapshot; this panel reads the live book. When they
  -- disagree the player is owed the reconciliation rather than two contradictory badges
  -- 320 pixels apart.
  describe("reconcile", function()
    it("is offered when a refusal contradicts the tier the board showed", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "price_history_sparse" } }), market(), { tier = "HOT" })
      assert.is_true(v.reconcile)
    end)

    it("is not offered when the verdict agrees with the board", function()
      local v = GC.CheckVerdict.Build(decision({ status = "SAFE", buyable = true, stressProfit = 1 }), market(), { tier = "HOT" })
      assert.is_false(v.reconcile)
    end)

    it("is not offered when the board never tiered it", function()
      local v = GC.CheckVerdict.Build(decision({ reasons = { "price_history_sparse" } }), market(), {})
      assert.is_false(v.reconcile)
    end)
  end)

  -- Sniper phase 2. A realm lot the live check found under its region reference is neither a
  -- refusal nor an approval: the price comparison is real and the dialog offers the buy, but
  -- nothing measures how fast the item sells, so the panel must not print "Won't buy" over an
  -- enabled buy button -- nor "Clear to buy", which would be the bigger lie.
  describe("an unverified realm lot", function()
    local function realmDecision(over)
      local d = {
        status = "WATCH", buyable = false, reasons = { "realm_item_unverified" },
        quantity = 1, entryTotal = 750000, entryUnitDisplay = 750000,
        reference = 1000000, estProfit = 200000,
        candidate = { auctionID = 8801, buyout = 750000, itemLevel = 623, quantity = 1 },
      }
      for k, v in pairs(over or {}) do d[k] = v end
      return d
    end

    it("gets its own tone, and is actionable", function()
      local v = GC.CheckVerdict.Build(realmDecision(), market({ soldPerDay = NONE,
        sellThroughBps = NONE, liquidityConfidence = NONE, listings = NONE }))
      assert.equal("unverified", v.tone)
      assert.is_true(v.actionable)
      assert.is_false(v.reconcile)
    end)

    it("leads with what the lot clears against the reference, in its own unit", function()
      local v = GC.CheckVerdict.Build(realmDecision(), market())
      assert.equal("reference", v.hero.kind)
      assert.equal(200000, v.hero.copper)
    end)

    it("shows only the two facts a realm item honestly has", function()
      local v = GC.CheckVerdict.Build(realmDecision(), market({ soldPerDay = NONE,
        sellThroughBps = NONE, liquidityConfidence = NONE, listings = NONE }))
      assert.equal(2, #v.facts)
      assert.equal(750000, factById(v, "youPayFlat").copper)
      assert.equal(1000000, factById(v, "regionPrice").copper)
      assert.equal("muted", factById(v, "regionPrice").tone)
    end)

    -- Owner, 2026-10-25: SHOW DETAILS on a realm lot opened ten rows of a commodity's figures,
    -- every one a dash. A realm lot's panel offers none; a commodity's keeps them.
    it("offers no SHOW DETAILS on a realm lot", function()
      assert.is_false(GC.CheckVerdict.Build(realmDecision(), market(), { realm = true }).details)
      assert.is_true(GC.CheckVerdict.Build(decision(), market()).details)
    end)

    it("says how often it sold this week across the region, when goldcap.gg counted it", function()
      local v = GC.CheckVerdict.Build(realmDecision(), market(), { sold = { sales7d = 18, realms = 11, ref = 1 } })
      assert.same({ sales7d = 18, realms = 11 }, v.sold)
      assert.is_nil(GC.CheckVerdict.Build(realmDecision(), market(), { sold = { sales7d = 0, realms = 0 } }).sold)
      assert.is_nil(GC.CheckVerdict.Build(decision(), market(), { sold = { sales7d = 18, realms = 11 } }).sold)
    end)

    -- No region reference means no candidate, so the "Your call" tone must not apply: there is
    -- nothing to buy on, nothing to put in the headline figure, and no BUY button.
    it("is not the unverified tone when there is no region reference", function()
      local v = GC.CheckVerdict.Build(
        decision({ status = "WATCH", reasons = { "realm_no_reference" }, stressProfit = nil }),
        market())
      assert.equal("refuse", v.tone)
      assert.is_false(v.actionable)
      assert.equal("unpriceable", v.hero.kind)
      assert.equal("realm_no_reference", v.reason)
    end)

    it("stays a refusal when the check named no lot to buy", function()
      local v = GC.CheckVerdict.Build(
        decision({ status = "AVOID", reasons = { "no_comparable_lot" } }), market())
      assert.equal("refuse", v.tone)
      assert.is_false(v.actionable)
    end)

    -- Where a flip sells (Core/SellRoute.lua, worked out by the panel's caller): the two rows a
    -- realm lot left empty say where to sell it and whether this realm is among the cheapest.
    describe("with a route", function()
      local KAZZAK = { realm = "Kazzak", copper = 22000000, days = 2.4 }

      it("says where it sells best, and that this realm is among the five cheapest", function()
        local v = GC.CheckVerdict.Build(realmDecision(), market(), { route = { target = KAZZAK, cheapRealms = 24 } })
        assert.equal(4, #v.facts)
        assert.same({ id = "sellOn", realm = "Kazzak", copper = 22000000, days = 2.4, tone = "plain" }, factById(v, "sellOn"))
        assert.same({ id = "cheapRealms", count = 24, tone = "good" }, factById(v, "cheapRealms"))
      end)

      it("says to sell here", function()
        local v = GC.CheckVerdict.Build(realmDecision(), market(),
          { route = { target = { here = true, copper = 19000000, days = 0.6 } } })
        assert.same({ id = "sellOn", here = true, copper = 19000000, days = 0.6, tone = "plain" }, factById(v, "sellOn"))
        assert.equal(3, #v.facts)
      end)

      -- No realm of the player's to sell it on: the cheap row and the better realm both fit.
      it("names the cheapest realms and a better one when there is no realm of the player's to sell on", function()
        local route = { cheapRealms = 52, suggest = { realm = "Blackmoore", copper = 778100000, days = 2 } }
        local v = GC.CheckVerdict.Build(realmDecision(), market(), { route = route })
        local ids = {}
        for _, fact in ipairs(v.facts) do ids[#ids + 1] = fact.id end
        assert.same({ "youPayFlat", "regionPrice", "cheapRealms", "betterOn" }, ids)
      end)

      it("names a realm with no character on it when this one is not among the cheapest", function()
        local route = { target = KAZZAK, suggest = { realm = "Silvermoon", copper = 40000000, days = 3 } }
        local v = GC.CheckVerdict.Build(realmDecision(), market(), { route = route })
        assert.same({ id = "betterOn", realm = "Silvermoon", copper = 40000000, days = 3, tone = "muted" }, factById(v, "betterOn"))
        route.cheapRealms = 24
        v = GC.CheckVerdict.Build(realmDecision(), market(), { route = route })
        assert.is_nil(factById(v, "betterOn")) -- the cheap row is the buy's own question
      end)

      it("no longer says how fast it sells is measured nowhere", function()
        local v = GC.CheckVerdict.Build(realmDecision(), market(), { route = { target = KAZZAK } })
        assert.equal("routed", v.sentence)
        assert.is_nil(GC.CheckVerdict.Build(realmDecision(), market()).sentence)
      end)

      it("says nothing of a route on any other verdict", function()
        local v = GC.CheckVerdict.Build(decision({ reasons = { "no_comparable_lot" } }), market(),
          { route = { target = KAZZAK, cheapRealms = 24 } })
        assert.is_nil(factById(v, "sellOn"))
        assert.is_nil(v.sentence)
      end)
    end)
  end)

  -- Caps fixes 2b. A cap decision is the player's own rule -- "this item at or under this
  -- price" -- and it has no resale figure of its own. The commodity one led with a "+saving"
  -- hero over a caption about selling every unit back into the live book (false: nothing was
  -- measured about selling), and the realm one read "Can't price this" over a lot whose price is
  -- known to the copper. What a cap does have is what the player pays and the price they set.
  describe("a live price cap", function()
    local function commodityCap(over)
      local d = { status = "SAFE", buyable = true, cap = true, quantity = 20,
        entryTotal = 29000000, entryUnitDisplay = 1450000, unit = 1000000, capUnit = 2000000 }
      for k, v in pairs(over or {}) do d[k] = v end
      return d
    end

    local function realmCap()
      return { status = "WATCH", cap = true, quantity = 1, entryTotal = 800000,
        entryUnitDisplay = 800000, unit = 800000, capUnit = 1000000,
        candidate = { auctionID = 9, buyout = 800000, quantity = 1, itemLevel = 615 } }
    end

    it("answers in the player's own terms, with nothing to act on withheld", function()
      local v = GC.CheckVerdict.Build(commodityCap(), market())
      assert.equal("cap", v.tone)
      assert.is_true(v.actionable)
      assert.is_false(v.reconcile)
    end)

    it("leads with what one unit costs, not with a profit nobody measured", function()
      local v = GC.CheckVerdict.Build(commodityCap(), market())
      assert.same({ kind = "cap", copper = 1450000, cap = 2000000 }, v.hero)
    end)

    it("shows what the player pays and the price they set", function()
      local v = GC.CheckVerdict.Build(commodityCap(), market())
      assert.equal(29000000, factById(v, "youPayFlat").copper)
      assert.equal(2000000, factById(v, "yourPrice").copper)
      assert.is_nil(factById(v, "worstCaseBack"))
      assert.is_nil(factById(v, "youGet"))
    end)

    it("prices a realm cap lot instead of saying it cannot", function()
      local v = GC.CheckVerdict.Build(realmCap(), market({ marketValue = NONE, soldPerDay = NONE,
        sellThroughBps = NONE, liquidityConfidence = NONE, listings = NONE }))
      assert.equal("cap", v.tone)
      assert.same({ kind = "cap", copper = 800000, cap = 1000000 }, v.hero)
      assert.equal(800000, factById(v, "youPayFlat").copper)
      assert.equal(1000000, factById(v, "yourPrice").copper)
      assert.is_nil(factById(v, "snapshotValue")) -- no market value, so no dash either
    end)

    it("keeps the market's own value beside the cap when there is one, as a reference", function()
      local v = GC.CheckVerdict.Build(commodityCap(), market())
      assert.equal("muted", factById(v, "regionPrice").tone)
      assert.is_nil(factById(v, "snapshotValue"))
    end)

    -- Owner, 2026-10-25: a followed group's row said "the price you set on goldcap.gg" and
    -- repeated it in Reason. It is the group's price, and the panel names the group.
    it("names a followed group's price as the group's, and the group where the tone's word goes", function()
      local v = GC.CheckVerdict.Build(commodityCap({ followed = true }), market(), { group = "Plate Transmog" })
      assert.equal("cap", v.tone)
      assert.equal("Plate Transmog", v.group)
      assert.equal("capGroup", v.sentence)
      assert.is_true(v.hero.group)
      assert.equal(2000000, factById(v, "groupPrice").copper)
      assert.is_nil(factById(v, "yourPrice"))
      local own = GC.CheckVerdict.Build(commodityCap(), market(), { group = "Test caps" })
      assert.is_nil(own.group)
      assert.is_nil(own.sentence)
      assert.is_nil(own.hero.group)
      assert.is_string(GC.CheckVerdict.TONE_SENTENCE.capGroup)
      assert.is_string(GC.CheckVerdict.HERO_CAPTION.cap_group)
      assert.is_string(GC.CheckVerdict.FACT_LABEL.groupPrice)
      assert.is_string(GC.CheckVerdict.FACT_LABEL.regionPrice)
    end)

    it("has its words in every table the panel reads", function()
      assert.is_string(GC.CheckVerdict.TONE_WORD.cap)
      assert.is_string(GC.CheckVerdict.TONE_SENTENCE.cap)
      assert.is_string(GC.CheckVerdict.HERO_CAPTION.cap)
      assert.is_string(GC.CheckVerdict.FACT_LABEL.yourPrice)
    end)
  end)

  -- A Check the wallet limit alone refused (SniperDecision.Evaluate's `needsGold`): every other
  -- gate passed, and the plan it would make with the gold rides along. Its own answer -- not
  -- "Won't buy", which a character with no gold read on every row of a market full of deals.
  describe("a deal that needs gold", function()
    local function needsGold()
      return decision({ reasons = { "capital_limit" }, needsGold = 31100000, walletShare = 0.20,
        stressProfit = 1540000, requiredProfit = 622000 })
    end

    it("gets its own tone, with nothing to act on until there is gold", function()
      local v = GC.CheckVerdict.Build(needsGold(), market())
      assert.equal("gold", v.tone)
      assert.is_false(v.actionable)
      assert.is_false(v.reconcile)
    end)

    -- Both figures: the gold the character must hold leads, and what the buy costs and the share
    -- that turns one into the other come with it.
    it("leads with the gold the character needs, with the cost and the share beside it", function()
      local v = GC.CheckVerdict.Build(needsGold(), market())
      assert.same({ kind = "needs", copper = 31100000, cost = 6220000, share = 0.20 }, v.hero)
    end)

    it("shows what the buy would cost and bring back", function()
      local v = GC.CheckVerdict.Build(needsGold(), market())
      assert.equal(6220000, factById(v, "youPay").copper)
      assert.equal(6220000 + 1540000, factById(v, "youGet").copper)
    end)

    it("has its words in every table the panel reads", function()
      assert.is_string(GC.CheckVerdict.TONE_WORD.gold)
      assert.is_string(GC.CheckVerdict.TONE_SENTENCE.gold)
      assert.is_string(GC.CheckVerdict.HERO_CAPTION.needs)
    end)
  end)

  -- WoW: Forever rows (plan 3c), routed by the row's own kind (context.forever). No market
  -- engine measured them, so no retail tone may speak for them: not "Clear to buy" with its
  -- "worst case, selling all back" caption, not "Your call" with its region reference.
  describe("a WoW: Forever row", function()
    local function vendorPass()
      return { status = "SAFE", buyable = true, reasons = {}, quantity = 55, entryTotal = 610,
        entryUnitDisplay = 11, unit = 12, ceiling = 12, forever = "vendor", exitUnit = 13,
        deposit = 0, stressProfit = 105, requiredProfit = 20 }
    end

    local function vendorLot()
      return { status = "WATCH", buyable = false, reasons = {}, quantity = 1, entryTotal = 60,
        entryUnitDisplay = 60, unit = 60, ceiling = 99, forever = "vendor", exitUnit = 100,
        stressProfit = 40, estProfit = 40, reference = 100,
        candidate = { auctionID = 9, buyout = 60, quantity = 1, itemLevel = 18 } }
    end

    local function marketPass()
      return { status = "SAFE", buyable = true, reasons = {}, quantity = 55, entryTotal = 610,
        entryUnitDisplay = 11, unit = 12, ceiling = 12, forever = "market", exitUnit = 20,
        deposit = 0, stressProfit = 435, requiredProfit = 20 }
    end

    -- Forever's own market snapshot is the player's scan: no sales, no sell-through.
    local scanMarket = market({ soldPerDay = NONE, sellThroughBps = NONE, liquidityConfidence = NONE })

    it("says a vendor deal in its own words: what a vendor pays, and the sure profit", function()
      local v = GC.CheckVerdict.Build(vendorPass(), scanMarket, { forever = "vendor" })
      assert.equal("vendor", v.tone)
      assert.is_true(v.actionable)
      assert.same({ kind = "forever", forever = "vendor", copper = 105, ref = 13 }, v.hero)
      assert.equal("Below vendor", GC.CheckVerdict.TONE_WORD.vendor)
      assert.is_truthy(GC.CheckVerdict.HERO_CAPTION.vendor:find("a vendor pays", 1, true))
      assert.is_truthy(GC.CheckVerdict.HERO_CAPTION.vendor:find("sure profit", 1, true))
    end)

    it("shows what the buy costs and what the vendor gives back, and nothing about a market", function()
      local v = GC.CheckVerdict.Build(vendorPass(), scanMarket, { forever = "vendor" })
      assert.equal(2, #v.facts)
      assert.equal(610, factById(v, "youPay").copper)
      assert.equal(715, factById(v, "youGet").copper)
    end)

    it("answers a vendor lot as a vendor deal, not as \"Your call\"", function()
      local v = GC.CheckVerdict.Build(vendorLot(), scanMarket, { forever = "vendor" })
      assert.equal("vendor", v.tone)
      assert.is_true(v.actionable)
      assert.same({ kind = "forever", forever = "vendor", copper = 40, ref = 100 }, v.hero)
      assert.is_nil(factById(v, "snapshotValue"))
    end)

    it("says a market deal is a resale at the scan's AH value after the cut, speed unknown", function()
      local v = GC.CheckVerdict.Build(marketPass(), scanMarket, { forever = "market" })
      assert.equal("market", v.tone)
      assert.same({ kind = "forever", forever = "market", copper = 435, ref = 20 }, v.hero)
      assert.equal("Under market", GC.CheckVerdict.TONE_WORD.market)
      local caption = GC.CheckVerdict.HERO_CAPTION.market
      assert.is_truthy(caption:find("AH value", 1, true))
      assert.is_truthy(caption:find("cut", 1, true))
      assert.is_truthy(caption:find("speed unknown", 1, true))
    end)

    -- Review 2026-11-06: EvaluateCeiling holds a market resale one copper under the asks the buy
    -- leaves on the live book (`exitUnit`), under the board's AH value (`refUnit`). The caption
    -- would call that price the AH value, so the hero says it has none.
    it("does not call a resale the live book priced under the AH value the AH value", function()
      local live = marketPass()
      live.refUnit, live.exitUnit, live.stressProfit = 20, 15, 173  -- 825 - 42 cut - 610
      local v = GC.CheckVerdict.Build(live, scanMarket, { forever = "market" })
      assert.equal("market", v.tone)
      assert.same({ kind = "forever", forever = "market", copper = 173, ref = 15, liveExit = true }, v.hero)
      assert.equal(783, factById(v, "youGet").copper)
      -- At the AH value itself, the caption stands.
      local atValue = marketPass()
      atValue.refUnit = 20
      assert.is_nil(GC.CheckVerdict.Build(atValue, scanMarket, { forever = "market" }).hero.liveExit)
    end)

    it("keeps a refusal a refusal, with the Forever figure rather than the resale caption", function()
      local refused = vendorPass()
      refused.status, refused.buyable, refused.reasons = "AVOID", false, { "profit_below_minimum" }
      refused.stressProfit = 5
      local v = GC.CheckVerdict.Build(refused, scanMarket, { forever = "vendor" })
      assert.equal("refuse", v.tone)
      -- Marked refused (final review m6): the panel shows the figure without the "sure profit"
      -- caption, which read as an endorsement under a red REFUSED.
      assert.same({ kind = "forever", forever = "vendor", copper = 5, ref = 13, refused = true }, v.hero)
      assert.equal(20, factById(v, "yourMinimum").copper)
    end)

    -- A Forever buy the wallet limit alone refused (SniperDecision.EvaluateCeiling's
    -- `needsGold`, owner report 2026-10-16): the retail gold answer, not the Forever figure,
    -- and still only what the buy costs and brings back.
    it("says a deal that needs gold needs gold, with the Forever share in the caption", function()
      local needs = vendorPass()
      needs.status, needs.buyable, needs.reasons = "AVOID", false, { "capital_limit" }
      needs.quantity, needs.entryTotal, needs.stressProfit = 4, 32, 20
      needs.needsGold, needs.walletShare = 64, 0.5
      local v = GC.CheckVerdict.Build(needs, scanMarket, { forever = "vendor" })
      assert.equal("gold", v.tone)
      assert.is_false(v.actionable)
      assert.same({ kind = "needs", copper = 64, cost = 32, share = 0.5 }, v.hero)
      assert.equal(2, #v.facts)
      assert.equal(32, factById(v, "youPay").copper)
      assert.equal(52, factById(v, "youGet").copper)
    end)

    it("leaves a row with no Forever kind to the retail tones", function()
      assert.equal("clear", GC.CheckVerdict.Build(vendorPass(), scanMarket).tone)
      assert.equal("unverified", GC.CheckVerdict.Build(vendorLot(), scanMarket, {}).tone)
    end)

    -- A piece goldcap.gg's gear flips buy (Core/ForeverGearFlips.lua): resold at the strategy's post,
    -- under its usual price by design, so the caption stands; never a vendor's sure profit.
    it("says a gear flip in its own words: posted on SELL for 24 hours, after the cut and the deposit", function()
      local lot = vendorLot()
      lot.forever, lot.ceiling, lot.exitUnit, lot.refUnit, lot.reference = "gearflip", 1400000, 1900000, 2000000, 2000000
      lot.entryTotal, lot.entryUnitDisplay, lot.unit, lot.stressProfit = 1300000, 1300000, 1300000, 503803
      local v = GC.CheckVerdict.Build(lot, scanMarket, { forever = "gearflip" })
      assert.equal("gearflip", v.tone)
      assert.is_true(v.actionable)
      assert.same({ kind = "forever", forever = "gearflip", copper = 503803, ref = 1900000 }, v.hero)
      assert.equal("Under market", GC.CheckVerdict.TONE_WORD.gearflip)
      assert.equal(GC.CheckVerdict.TONE_SENTENCE.market, GC.CheckVerdict.TONE_SENTENCE.gearflip)
      local caption = GC.CheckVerdict.HERO_CAPTION.gearflip
      assert.is_truthy(caption:find("24 hours", 1, true))
      assert.is_nil(caption:find("vendor", 1, true))
      assert.equal(1300000, factById(v, "youPay").copper)
      assert.equal(1803803, factById(v, "youGet").copper)
    end)

    it("has its words in every table the panel reads", function()
      for _, kind in ipairs({ "vendor", "market", "gearflip" }) do
        assert.is_string(GC.CheckVerdict.TONE_WORD[kind])
        assert.is_string(GC.CheckVerdict.TONE_SENTENCE[kind])
        assert.is_string(GC.CheckVerdict.HERO_CAPTION[kind])
      end
    end)
  end)

  -- The fact is the sales tape's own certainty that listings which vanished were sold rather
  -- than left to expire. Labelled "Confidence", it read "Confidence: high" beside "Won't buy --
  -- can't price this" (in game 2026-09-23), as if it were about the verdict or the price. Its
  -- label says what it measures, and is not "Sell-through", which another fact already is.
  it("names the sold-or-expired certainty for what it measures", function()
    assert.equal("Sales evidence", GC.CheckVerdict.FACT_LABEL.confidence)
    assert.are_not.equal(GC.CheckVerdict.FACT_LABEL.sellThrough, GC.CheckVerdict.FACT_LABEL.confidence)
  end)

  -- Evidence is strong or weak, not high or low: the reading agrees with the label it sits beside.
  it("reads the sales evidence as weak, fair or strong", function()
    assert.same({ low = "weak", fair = "fair", high = "strong" }, GC.CheckVerdict.CONFIDENCE_WORD)
  end)

  it("survives a decision it cannot read rather than erroring on the buy path", function()
    assert.is_table(GC.CheckVerdict.Build(nil, nil))
    assert.equal("refuse", GC.CheckVerdict.Build(nil, nil).tone)
    assert.is_table(GC.CheckVerdict.Build({}, {}).facts)
  end)
end)
