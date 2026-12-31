local helper = require("spec.spec_helper")

describe("SniperDecision ceiling mode (WoW: Forever)", function()
  local GC, S
  before_each(function()
    GC = helper.loadModule("Core/Book.lua")
    helper.loadModule("Core/Caps.lua", GC)
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    S = GC.SniperDecision
  end)

  local BOOK = { { unitPrice = 8, quantity = 5 }, { unitPrice = 9, quantity = 10 },
    { unitPrice = 12, quantity = 40 }, { unitPrice = 13, quantity = 100 } }

  local function vendorInput(over)
    local i = { ceilingUnit = 12, kind = "vendor", exitUnit = 13, levels = BOOK,
      limits = { maxQuantity = 200, budget = 100000 }, minimumProfit = 20 }
    for k, v in pairs(over or {}) do i[k] = v end
    return i
  end

  describe("EvaluateCeiling", function()
    it("buys every unit at or under the ceiling, cheapest first, and says what it makes", function()
      local d = S.EvaluateCeiling(vendorInput())
      assert.equal("SAFE", d.status); assert.is_true(d.buyable)
      assert.equal(55, d.quantity)
      assert.equal(610, d.entryTotal)
      assert.equal(11, d.entryUnitDisplay)
      assert.equal(8, d.unit)
      assert.equal(12, d.ceiling); assert.equal("vendor", d.forever)
      assert.equal(13, d.exitUnit)
      assert.equal(105, d.stressProfit)    -- 13 * 55 - 610
      assert.equal(0, d.deposit)
      assert.equal(20, d.requiredProfit)
      assert.same({}, d.reasons)
    end)

    it("stops where the wallet limit bites", function()
      local d = S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = 200, budget = 100 } }))
      assert.equal(11, d.quantity)         -- 5 at 8c, then 6 at 9c: 94c
      assert.equal(94, d.entryTotal)
      assert.equal(49, d.stressProfit)
      assert.is_true(d.buyable)
    end)

    it("refuses when nothing is at or under the ceiling any more", function()
      local d = S.EvaluateCeiling(vendorInput({ levels = { { unitPrice = 13, quantity = 100 } } }))
      assert.equal("AVOID", d.status); assert.is_false(d.buyable)
      assert.same({ "price_rose" }, d.reasons)
    end)

    it("says the wallet limit when units are there but not one fits it", function()
      local d = S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = 200, budget = 5 } }))
      assert.same({ "capital_limit" }, d.reasons)
    end)

    -- Owner report 2026-10-16: a low character's Below vendor row came back AVOID and went to
    -- Hidden. A buy only the wallet limit refuses needs gold (Evaluate's `needsGold`), and the
    -- caller's limitsFor says what any wallet would allow: here half of it, as Forever's vendor
    -- rows get.
    describe("a buy only the wallet limit refuses", function()
      local function half(wallet)
        return { maxQuantity = 200, budget = math.floor(wallet * 0.5), share = 0.5 }
      end

      it("names the least gold that buys, and that buy's figures", function()
        local d = S.EvaluateCeiling(vendorInput({ limits = half(10), limitsFor = half }))
        assert.equal("AVOID", d.status); assert.is_false(d.buyable)
        assert.same({ "capital_limit" }, d.reasons)
        -- Four at 8c make the 20c minimum: 32c, which half the wallet covers from 64c.
        assert.equal(64, d.needsGold)
        assert.equal(0.5, d.walletShare)
        assert.equal(4, d.quantity); assert.equal(32, d.entryTotal); assert.equal(20, d.stressProfit)
        assert.is_true(S.EvaluateCeiling(vendorInput({ limits = half(64) })).buyable)
        assert.is_false(S.EvaluateCeiling(vendorInput({ limits = half(63) })).buyable)
      end)

      it("counts a buy the budget cut under the minimum as the wallet's, not the deal's", function()
        -- Half of 48c is 24c: three at 8c, 15c, under the 20c minimum.
        assert.same({ "profit_below_minimum" }, S.EvaluateCeiling(vendorInput({ limits = half(48) })).reasons)
        local d = S.EvaluateCeiling(vendorInput({ limits = half(48), limitsFor = half }))
        assert.same({ "capital_limit" }, d.reasons)
        assert.equal(64, d.needsGold)
      end)

      it("lands on a wallet the buy passes at, whatever the share rounds to", function()
        local function odd(wallet)
          return { maxQuantity = 7, budget = math.floor(wallet * 0.13), share = 0.13 }
        end
        -- Seven units make 33c: five at 8c and two at 9c, 58c, which 13% of a wallet holds from 447c.
        local d = S.EvaluateCeiling(vendorInput({ minimumProfit = 30, limits = odd(0), limitsFor = odd }))
        assert.equal(447, d.needsGold)
        assert.is_true(S.EvaluateCeiling(vendorInput({ minimumProfit = 30, limits = odd(d.needsGold) })).buyable)
        assert.is_false(S.EvaluateCeiling(vendorInput({ minimumProfit = 30, limits = odd(d.needsGold - 1) })).buyable)
      end)

      it("leaves a deal no gold would make a buy as the refusal it is", function()
        local d = S.EvaluateCeiling(vendorInput({ minimumProfit = 10000, limits = half(10), limitsFor = half }))
        assert.same({ "capital_limit" }, d.reasons)
        assert.is_nil(d.needsGold)
        d = S.EvaluateCeiling(vendorInput({ minimumProfit = 10000, limits = half(1000), limitsFor = half }))
        assert.same({ "profit_below_minimum" }, d.reasons)
        assert.is_nil(d.needsGold)
        d = S.EvaluateCeiling(vendorInput({ levels = { { unitPrice = 13, quantity = 100 } }, limitsFor = half }))
        assert.same({ "price_rose" }, d.reasons)
        assert.is_nil(d.needsGold)
      end)

      it("asks nothing of a typed quantity or a server quote", function()
        local d = S.EvaluateCeiling(vendorInput({ limits = half(10), limitsFor = half, fixedQuantity = 4 }))
        assert.same({ "book_exhausted" }, d.reasons)
        assert.is_nil(d.needsGold)
      end)

      it("names nothing while SAFE purchases are rolled back", function()
        S.SAFE_PURCHASES_ENABLED = false
        local d = S.EvaluateCeiling(vendorInput({ limits = half(10), limitsFor = half }))
        S.SAFE_PURCHASES_ENABLED = true
        assert.same({ "capital_limit" }, d.reasons)
        assert.is_nil(d.needsGold)
      end)
    end)

    it("holds a server quote to what those units cost on the book", function()
      assert.is_true(S.EvaluateCeiling(vendorInput({ fixedQuantity = 55, quotedTotal = 610 })).buyable)
      local d = S.EvaluateCeiling(vendorInput({ fixedQuantity = 55, quotedTotal = 611 }))
      assert.is_false(d.buyable)
      assert.same({ "requote_broke_safety" }, d.reasons)
    end)

    it("never fills a fixed quantity with units above the ceiling", function()
      local d = S.EvaluateCeiling(vendorInput({ fixedQuantity = 60 }))
      assert.is_false(d.buyable)
      assert.same({ "book_exhausted" }, d.reasons)
    end)

    it("refuses a buy under the minimum profit and still shows its figures", function()
      local d = S.EvaluateCeiling(vendorInput({ minimumProfit = 200 }))
      assert.is_false(d.buyable)
      assert.same({ "profit_below_minimum" }, d.reasons)
      assert.equal(55, d.quantity); assert.equal(105, d.stressProfit); assert.equal(200, d.requiredProfit)
    end)

    it("prices a market resale after the 5% cut and the deposit", function()
      local d = S.EvaluateCeiling({ ceilingUnit = 70, kind = "market", exitUnit = 100,
        levels = { { unitPrice = 60, quantity = 10 } }, limits = { maxQuantity = 200, budget = 100000 },
        depositForQuantity = function(q) return q * 2 end, minimumProfit = 20 })
      assert.is_true(d.buyable)
      assert.equal(20, d.deposit)
      assert.equal(330, d.stressProfit)    -- 1000 - 50 - 600 - 20
    end)

    it("refuses a market buy whose deposit the auction house would not quote", function()
      local d = S.EvaluateCeiling({ ceilingUnit = 70, kind = "market", exitUnit = 100,
        levels = { { unitPrice = 60, quantity = 10 } }, limits = { maxQuantity = 200, budget = 100000 },
        depositForQuantity = function() return nil end, minimumProfit = 20 })
      assert.same({ "deposit_missing" }, d.reasons)
    end)

    -- Review 2026-11-06: a market row resells into the live book, so the units its buy leaves
    -- there cap the resale one copper under the cheapest of them, whatever AH value the board's
    -- scan saw. The row from the owner's own save: the scan saw 55 units at 133c and an AH value of
    -- 199c (ceiling 139c); since then 300 units were listed at 135c.
    describe("a market resale held to the live book", function()
      local function marketInput(over)
        local i = { ceilingUnit = 139, kind = "market", exitUnit = 199,
          levels = { { unitPrice = 133, quantity = 55 }, { unitPrice = 135, quantity = 300 },
            { unitPrice = 199, quantity = 76 } },
          limits = { maxQuantity = 200, budget = 10000000 },
          limitsFor = function(wallet) return { maxQuantity = 200, budget = wallet } end,
          depositForQuantity = function() return 0 end, minimumProfit = 20 }
        for k, v in pairs(over or {}) do i[k] = v end
        return i
      end

      it("refuses a buy the asks left on the book undercut", function()
        local d = S.EvaluateCeiling(marketInput())
        assert.equal("AVOID", d.status); assert.is_false(d.buyable)
        assert.same({ "profit_below_minimum" }, d.reasons)
        assert.is_nil(d.needsGold)
        -- 55 at 133c and 145 of the 300 at 135c: 26,890c. The other 155 at 135c sell first.
        assert.equal(200, d.quantity); assert.equal(26890, d.entryTotal)
        assert.equal(134, d.exitUnit); assert.equal(199, d.refUnit)
        assert.equal(-1430, d.stressProfit)  -- 26,800 - 1,340 cut - 26,890; the scan's 199c said +10,920
        -- And the server's quote for those 200, at Confirm, is held to the same book.
        assert.same({ "profit_below_minimum" },
          S.EvaluateCeiling(marketInput({ fixedQuantity = 200, quotedTotal = 26890 })).reasons)
      end)

      it("reads the book cheapest first, in whatever order it came", function()
        local d = S.EvaluateCeiling(marketInput({ levels = { { unitPrice = 199, quantity = 76 },
          { unitPrice = 135, quantity = 300 }, { unitPrice = 133, quantity = 55 } } }))
        assert.same({ "profit_below_minimum" }, d.reasons)
        assert.equal(26890, d.entryTotal); assert.equal(134, d.exitUnit)
      end)

      it("keeps the board's AH value when the buy leaves nothing on the book", function()
        local d = S.EvaluateCeiling(marketInput({ levels = { { unitPrice = 133, quantity = 55 },
          { unitPrice = 135, quantity = 145 } } }))
        assert.equal("SAFE", d.status); assert.is_true(d.buyable)
        assert.equal(200, d.quantity)
        assert.equal(199, d.exitUnit); assert.equal(199, d.refUnit)
        assert.equal(10920, d.stressProfit)  -- 39,800 - 1,990 cut - 26,890
      end)

      it("changes nothing when what is left asks more than the board's AH value", function()
        for _, ask in ipairs({ 200, 250 }) do
          local d = S.EvaluateCeiling(marketInput({ levels = { { unitPrice = 133, quantity = 55 },
            { unitPrice = 135, quantity = 145 }, { unitPrice = ask, quantity = 76 } } }))
          assert.is_true(d.buyable)
          assert.equal(199, d.exitUnit); assert.equal(10920, d.stressProfit)
        end
      end)

      it("still buys when the resale one copper under the book clears the minimum", function()
        local d = S.EvaluateCeiling(marketInput({ levels = { { unitPrice = 133, quantity = 55 },
          { unitPrice = 180, quantity = 500 } } }))
        assert.is_true(d.buyable)
        assert.equal(55, d.quantity); assert.equal(7315, d.entryTotal)
        assert.equal(179, d.exitUnit); assert.equal(199, d.refUnit)
        assert.equal(2037, d.stressProfit)   -- 9,845 - 493 cut - 7,315
      end)

      -- The book EvaluateCeiling is handed carries no numOwnerItems: driver.commodityBook
      -- (UI/SniperFrame.lua, ownedUnits) took the player's own units out of each level already
      -- (spec/sniper_purchase_wiring_spec.lua, "leaves the player's own units out of the order
      -- book"). So when 155 of the 300 at 135c are the player's own, that level arrives as the
      -- other 145, the buy takes all of them, and nothing of the player's holds the resale down.
      it("never prices the resale against the player's own listings", function()
        local d = S.EvaluateCeiling(marketInput({ levels = { { unitPrice = 133, quantity = 55 },
          { unitPrice = 135, quantity = 145 }, { unitPrice = 250, quantity = 76 } } }))
        assert.is_true(d.buyable)
        assert.equal(200, d.quantity); assert.equal(199, d.exitUnit)
        assert.equal(10920, d.stressProfit)
      end)

      it("leaves a vendor row's resale at the vendor's price, whatever is left on the book", function()
        -- 20 units: five at 8c, ten at 9c, five of the forty at 12c, 190c, with 35 at 12c left.
        local limits = { maxQuantity = 20, budget = 100000 }
        local d = S.EvaluateCeiling(vendorInput({ limits = limits }))
        assert.is_true(d.buyable)
        assert.equal(20, d.quantity); assert.equal(190, d.entryTotal)
        assert.equal(13, d.exitUnit); assert.equal(13, d.refUnit)
        assert.equal(70, d.stressProfit)     -- 13 * 20 - 190: a vendor pays no matter who lists
        -- The same book as a market row: the 20-unit buy resells under the 35 it leaves at 12c, 11c,
        -- and loses; cut at the whole levels inside it, the first 15 units (8c and 9c, 130c) resell
        -- under the 12c level at 11c: 165, -9 cut, -130 = +26c, over the 20c minimum.
        d = S.EvaluateCeiling(vendorInput({ kind = "market", limits = limits,
          depositForQuantity = function() return 0 end }))
        assert.is_true(d.buyable)
        assert.equal(15, d.quantity); assert.equal(130, d.entryTotal)
        assert.equal(11, d.exitUnit); assert.equal(26, d.stressProfit)
      end)

      -- Review 2026-11-06: 10 at 50c, 100 at 135c, 50 at 190c under a 139c ceiling, AH value 199c.
      -- Everything under the ceiling (10 + 100; the 190c level is over it) resells under 190c; the
      -- first 10 alone resell under 135c. Whichever pays most is the buy, and a refusal never asks
      -- for gold the wallet already holds.
      it("buys the whole levels that pay most, and never asks for gold the wallet holds", function()
        local book = { { unitPrice = 50, quantity = 10 }, { unitPrice = 135, quantity = 100 },
          { unitPrice = 190, quantity = 50 } }
        local function limitsFor(wallet)
          return { maxQuantity = 200, budget = math.floor(wallet / 4), share = 0.25 }
        end
        local input = { kind = "market", ceilingUnit = 139, exitUnit = 199, levels = book,
          limits = limitsFor(60000), limitsFor = limitsFor, minimumProfit = 20,
          depositForQuantity = function() return 0 end }
        local d = S.EvaluateCeiling(input)
        assert.is_true(d.buyable)
        -- 110 units (10 at 50c, 100 at 135c, 14,000c) under 190c: 189 x 110 = 20,790, -1,040 cut
        -- = +5,750c; the first 10 alone under 135c: 1,340 - 67 - 500 = +773c. The 110 pay more.
        assert.equal(110, d.quantity); assert.equal(5750, d.stressProfit)
        -- 55,000c: its quarter, 13,750c, buys 98 of the 135c level, and the 2 left hold the resale
        -- at 134c, a loss. The cut at the first 10 is the buy (it asked this wallet for 2,000c).
        input.limits = limitsFor(55000)
        d = S.EvaluateCeiling(input)
        assert.is_true(d.buyable)
        assert.equal(10, d.quantity); assert.equal(773, d.stressProfit)
        assert.is_nil(d.needsGold)
      end)
    end)

    it("obeys the purchases kill switch like every SAFE answer", function()
      S.SAFE_PURCHASES_ENABLED = false
      local d = S.EvaluateCeiling(vendorInput())
      S.SAFE_PURCHASES_ENABLED = true
      assert.equal("WATCH", d.status); assert.is_false(d.buyable)
      assert.same({ "shadow_validation" }, d.reasons)
    end)

    it("fails closed on missing limits, a bad ceiling or an unknown kind", function()
      assert.same({ "invalid_input" }, S.EvaluateCeiling(vendorInput({ limits = false })).reasons)
      assert.same({ "invalid_input" }, S.EvaluateCeiling(vendorInput({ ceilingUnit = 0 })).reasons)
      assert.same({ "invalid_input" }, S.EvaluateCeiling(vendorInput({ kind = "retail" })).reasons)
      assert.same({ "invalid_input" }, S.EvaluateCeiling(nil).reasons)
    end)

    it("fails closed on a limits table missing or mistyping maxQuantity or budget", function()
      assert.same({ "invalid_input" },
        S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = 200 } })).reasons)     -- no budget
      assert.same({ "invalid_input" },
        S.EvaluateCeiling(vendorInput({ limits = { budget = 100000 } })).reasons)       -- no maxQuantity
      assert.same({ "invalid_input" },
        S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = 0, budget = 100000 } })).reasons)
      assert.same({ "invalid_input" },
        S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = "200", budget = 100000 } })).reasons)
      assert.same({ "invalid_input" },
        S.EvaluateCeiling(vendorInput({ limits = { maxQuantity = 200, budget = -1 } })).reasons)
    end)

    it("drops a malformed level instead of crashing, and still prices the good ones", function()
      local d = S.EvaluateCeiling(vendorInput({ levels = { "junk", { unitPrice = 8, quantity = 5 } } }))
      assert.is_true(d.buyable)
      assert.equal(5, d.quantity); assert.equal(40, d.entryTotal)
    end)

    it("refuses cleanly, never crashes, when every level is malformed", function()
      local d = S.EvaluateCeiling(vendorInput({ levels = { "junk", { quantity = 5 }, { unitPrice = -1, quantity = 5 } } }))
      assert.same({ "price_rose" }, d.reasons)
    end)

    it("fails closed on a negative or non-integer minimum profit", function()
      assert.same({ "invalid_input" }, S.EvaluateCeiling(vendorInput({ minimumProfit = -1 })).reasons)
      assert.same({ "invalid_input" }, S.EvaluateCeiling(vendorInput({ minimumProfit = 1.5 })).reasons)
    end)
  end)

  describe("EvaluateCeilingLot", function()
    local LOTS = { { auctionID = 1, buyout = 150, quantity = 1, itemLevel = 20 },
      { auctionID = 2, buyout = 60, quantity = 1, itemLevel = 18 },
      { auctionID = 3, quantity = 1 } }       -- bid-only: no buyout

    it("names the cheapest lot at or under the ceiling, and its exact profit", function()
      local d = S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor", exitUnit = 100, lots = LOTS,
        minimumProfit = 20 })
      assert.equal("WATCH", d.status); assert.is_false(d.buyable)
      assert.same({ auctionID = 2, buyout = 60, quantity = 1, itemLevel = 18 }, d.candidate)
      assert.equal(60, d.entryTotal); assert.equal(40, d.stressProfit)
      assert.equal(40, d.estProfit); assert.equal(100, d.reference)
      assert.equal(99, d.ceiling); assert.equal("vendor", d.forever)
    end)

    it("refuses when every lot is above the ceiling, or the profit is under the minimum", function()
      assert.same({ "price_rose" }, S.EvaluateCeilingLot({ ceilingUnit = 50, kind = "vendor",
        exitUnit = 51, lots = LOTS, minimumProfit = 1 }).reasons)
      local d = S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor", exitUnit = 100, lots = LOTS,
        minimumProfit = 50 })
      assert.same({ "profit_below_minimum" }, d.reasons)
      assert.same({ 1, 60, 60, 100, 100, 40, 50 },             -- and says what it would make
        { d.quantity, d.entryTotal, d.unit, d.exitUnit, d.refUnit, d.stressProfit, d.requiredProfit })
      assert.is_nil(d.candidate)
    end)

    -- ClickUp 1an60dzy9nt: an item under what it (or its version) sells for. The lot is still the
    -- purchase, one per press; the resale is held to the live lots the buy leaves behind.
    describe("kind market", function()
      local function market(over)
        local i = { ceilingUnit = 500, kind = "market", refUnit = 1000, exitUnit = 1000, depositUnit = 20,
          room = 2, minimumProfit = 20,
          lots = { { auctionID = 7, buyout = 400, quantity = 1, itemLevel = 20 },
            { auctionID = 8, buyout = 1100, quantity = 1, itemLevel = 20 } } }
        for k, v in pairs(over or {}) do i[k] = v end
        return i
      end

      it("names the cheapest lot under the ceiling and what one press makes at 90% of the median", function()
        local d = S.EvaluateCeilingLot(market())
        assert.equal("WATCH", d.status); assert.is_false(d.buyable)
        assert.equal(7, d.candidate.auctionID)
        assert.same({ 1, 400, 900, "market", 1000 }, { d.quantity, d.entryTotal, d.exitUnit, d.forever, d.reference })
        assert.equal(900 - 45 - 20 - 400, d.stressProfit)
        assert.equal(d.stressProfit, d.estProfit)
      end)

      it("counts a dear version's resale at the price it is first posted at", function()
        local d = S.EvaluateCeilingLot(market({ ceilingUnit = 80000, refUnit = 200000, exitUnit = 200000,
          version = "12761", lots = { { auctionID = 7, buyout = 70000, quantity = 1, ver = "12761" } } }))
        assert.same({ 160000, 160000 - 8000 - 20 - 70000 }, { d.exitUnit, d.stressProfit })
      end)

      it("resells at the row's own resale price when it names one", function()
        local d = S.EvaluateCeilingLot(market({ resaleUnit = 540 }))
        assert.same({ 540, 540 - 27 - 20 - 400, 1000 }, { d.exitUnit, d.stressProfit, d.refUnit })
        assert.same({ "invalid_input" }, S.EvaluateCeilingLot(market({ resaleUnit = 1.5 })).reasons)
      end)

      it("resells one copper under a lot the player has no room left to take", function()
        local lots = { { auctionID = 7, buyout = 400, quantity = 1 }, { auctionID = 9, buyout = 450, quantity = 1 } }
        local d = S.EvaluateCeilingLot(market({ lots = lots, room = 1, minimumProfit = 0 }))
        assert.equal(449 - 23 - 20 - 400, d.stressProfit)
        assert.same({ "profit_below_minimum" }, S.EvaluateCeilingLot(market({ lots = lots, room = 1, minimumProfit = 10 })).reasons)
      end)

      -- The row went on showing discovery's profit, over the player's minimum, beside the refusal for being
      -- under it (a player, 29.12).
      it("says what the buy would make when that is under the minimum", function()
        local d = S.EvaluateCeilingLot(market({ minimumProfit = 500 }))
        assert.same({ "AVOID", false, { "profit_below_minimum" } }, { d.status, d.buyable, d.reasons })
        assert.same({ 1, 400, 400, 400, 900, 1000, 900 - 45 - 20 - 400, 500 },
          { d.quantity, d.entryTotal, d.entryUnitDisplay, d.unit, d.exitUnit, d.refUnit, d.stressProfit, d.requiredProfit })
        assert.is_nil(d.candidate)
      end)

      it("refuses once the player holds half a day of its sales", function()
        assert.same({ "held_enough" }, S.EvaluateCeilingLot(market({ room = 0 })).reasons)
        assert.equal("You already have as many of these as should sell soon. Sell those first.", S.ReasonText("held_enough"))
      end)

      it("weighs only lots of the version it was priced for", function()
        local lots = { { auctionID = 7, buyout = 300, quantity = 1, ver = "12730" },
          { auctionID = 8, buyout = 400, quantity = 1, ver = "12729" } }
        local d = S.EvaluateCeilingLot(market({ lots = lots, version = "12729" }))
        assert.equal(8, d.candidate.auctionID)
        assert.same({ "no_comparable_lot" }, S.EvaluateCeilingLot(market({ lots = { lots[1] }, version = "12729" })).reasons)
        -- A lot whose link has not loaded is taken as the key's own version: the key holds one.
        assert.equal(9, S.EvaluateCeilingLot(market({ version = "12729",
          lots = { { auctionID = 9, buyout = 400, quantity = 1 } } })).candidate.auctionID)
      end)

      it("refuses when the cheapest lot is over the ceiling, and malformed input", function()
        assert.same({ "price_rose" }, S.EvaluateCeilingLot(market({ lots = { { auctionID = 8, buyout = 501, quantity = 1 } } })).reasons)
        assert.same({ "invalid_input" }, S.EvaluateCeilingLot(market({ refUnit = 0 })).reasons)
        assert.same({ "invalid_input" }, S.EvaluateCeilingLot(market({ room = 1.5 })).reasons)
      end)
    end)

    -- A lot is one item at its buyout, as on retail since addon 0.15.2: driver.itemLots hands
    -- every item search row over at quantity 1, whatever count of identical auctions it groups,
    -- and PlaceBid pays that buyout for one item. So the ceiling is compared with the buyout
    -- itself, and a lot priced over it is refused however many are listed.
    it("compares the ceiling with one item's buyout", function()
      local d = S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor", exitUnit = 100,
        lots = { { auctionID = 5, buyout = 19, quantity = 1, itemLevel = 10 },
          { auctionID = 6, buyout = 70, quantity = 1, itemLevel = 10 } }, minimumProfit = 20 })
      assert.same({ auctionID = 5, buyout = 19, quantity = 1, itemLevel = 10 }, d.candidate)
      assert.equal(1, d.quantity); assert.equal(19, d.entryTotal); assert.equal(81, d.stressProfit)
      assert.same({ "price_rose" }, S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor", exitUnit = 100,
        lots = { { auctionID = 5, buyout = 180, quantity = 1, itemLevel = 10 } }, minimumProfit = 1 }).reasons)
    end)

    it("fails closed on a negative or non-integer minimum profit", function()
      assert.same({ "invalid_input" }, S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor",
        exitUnit = 100, lots = LOTS, minimumProfit = -1 }).reasons)
      assert.same({ "invalid_input" }, S.EvaluateCeilingLot({ ceilingUnit = 99, kind = "vendor",
        exitUnit = 100, lots = LOTS, minimumProfit = 1.5 }).reasons)
    end)
  end)

  it("explains the new reason in words", function()
    assert.is_true(S.REASONS.profit_below_minimum)
    assert.equal("What this buy would make is under your minimum profit.", S.ReasonText("profit_below_minimum"))
  end)
end)
