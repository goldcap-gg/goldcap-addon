local helper = require("spec.spec_helper")

-- ClickUp 1an60dzy9nt: WoW: Forever items (not commodities) judged against what the same item, or
-- the same version of a piece of gear, sold for on the house. The rules come from the backtest of
-- 2026-11-23 (wow-auction's scripts/analytics/forever-items-under-market/).
describe("ForeverItemMarket", function()
  local M

  before_each(function()
    local GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    M = GC.ForeverItemMarket
  end)

  local function sold(sales, median, hours, units)
    return { units = units or sales, sales = sales, median = median, p25 = median, hours = hours or 168,
      perDay = (units or sales) * 24 / (hours or 168) }
  end

  describe("Reference", function()
    it("takes an item sold 35 times a week or more, its ceiling half its median", function()
      local r = M.Reference(sold(35, 1001), false)
      assert.same({ 1001, 500, 35, 5 }, { r.ref, r.ceiling, r.perWeek, r.perDay })
      assert.is_nil(M.Reference(sold(34, 1001), false))
    end)

    it("counts the week over the hours of tape there are", function()
      assert.is_not_nil(M.Reference(sold(10, 1000, 48), false)) -- 35 a week
      assert.is_nil(M.Reference(sold(9, 1000, 48), false))
    end)

    it("takes a version of a piece of gear sold 7 times a week, at 40% and only under 10g", function()
      local r = M.Reference(sold(7, 50000), true)
      assert.same({ 50000, 20000 }, { r.ref, r.ceiling })
      assert.is_nil(M.Reference(sold(6, 50000), true))
      assert.is_nil(M.Reference(sold(70, 100000), true)) -- the backtest's 10g+ gear lost 1.2g a lot
      assert.is_not_nil(M.Reference(sold(70, 99999), true))
    end)

    it("takes a version sold 15 times a week up to half its median, and only a version", function()
      assert.equal(25000, M.Reference(sold(15, 50000), true, "v").ceiling)
      assert.equal(20000, M.Reference(sold(14, 50000), true, "v").ceiling)
      assert.equal(20000, M.Reference(sold(15, 50000), true).ceiling) -- a piece with no version
      assert.equal(25000, M.Reference(sold(35, 50000), false, "v").ceiling) -- not gear: its own rule
      assert.is_nil(M.Reference(sold(70, 100000), true, "v")) -- 10g and over is the dear rule's, below
    end)

    it("takes a dearer version of a green piece at 40% however fast it sells", function()
      local r = M.Reference(sold(7, 100000), true, "12761", true)
      assert.same({ 100000, 40000, "12761" }, { r.ref, r.ceiling, r.version })
      assert.equal(80000, M.Reference(sold(70, 200000), true, "12761", true).ceiling)
      assert.is_not_nil(M.Reference(sold(7, 299999), true, "12761", true))
      assert.is_nil(M.Reference(sold(70, 300000), true, "12761", true)) -- dearer still: too few to measure
      assert.is_nil(M.Reference(sold(6, 200000), true, "12761", true))
    end)

    it("takes no other gear at that price: not green, the plain version, or no version at all", function()
      assert.is_nil(M.Reference(sold(70, 200000), true, "12761", false))
      assert.is_nil(M.Reference(sold(70, 200000), true, "12761"))
      assert.is_nil(M.Reference(sold(70, 200000), true, "0", true))
      assert.is_nil(M.Reference(sold(70, 200000), true, nil, true))
      assert.equal(100000, M.Reference(sold(35, 200000), false).ceiling) -- not gear: its own rule
    end)

    it("resells what is no gear at 90% of what a quarter of its sales went under, gear by its median", function()
      local s = sold(35, 1000); s.p25 = 600
      assert.equal(540, M.Reference(s, false).resale)
      assert.equal(500, M.Reference(s, false).ceiling) -- what may be paid stays half the median
      assert.is_nil(M.Reference(s, true, "v").resale)
      s.p25 = nil
      assert.is_nil(M.Reference(s, false).resale)      -- a payload without it: 90% of the median
    end)

    it("takes a version sold 3 to 6 times a week at 30% of what the site says it is worth, and only then", function()
      local s = sold(3, 9000); s.rare = 5000
      local r = M.Reference(s, true, "12729")
      assert.same({ 5000, 1500, "12729" }, { r.ref, r.ceiling, r.version })
      assert.equal(4500, M.Plan(r, { 1000 }, 0, 1).exit)
      assert.is_nil(M.Reference(sold(3, 9000), true, "12729"))      -- the site says nothing of it
      assert.is_nil(M.Reference(s, true))                           -- no version
      assert.is_nil(M.Reference(s, false, "12729"))                 -- not gear
      s = sold(2, 9000); s.rare = 5000
      assert.is_nil(M.Reference(s, true, "12729"))
      s = sold(7, 9000); s.rare = 5000
      assert.equal(9000, M.Reference(s, true, "12729").ref)         -- sold often enough to say it alone
      s = sold(3, 200000); s.rare = 100000
      assert.is_nil(M.Reference(s, true, "12729", true))            -- too dear to have been measured
    end)

    it("is nothing without a median, a tape, or a sale", function()
      assert.is_nil(M.Reference(nil, false))
      assert.is_nil(M.Reference({ units = 0, sales = 0, perDay = 0, hours = 168 }, false))
      assert.is_nil(M.Reference({ sales = 50, median = 100 }, false))
    end)
  end)

  describe("MostUnit", function()
    it("is the most any version of a piece may cost, with its dearest one's median known", function()
      assert.equal(3000, M.MostUnit(6000))
      assert.equal(49999, M.MostUnit(99999))
      assert.equal(49999, M.MostUnit(100000)) -- a cheaper version of the same piece may still be half of 9g99s99c
      assert.equal(80000, M.MostUnit(200000))
      assert.equal(119999, M.MostUnit(900000))
    end)
  end)

  describe("ExitShare", function()
    it("is 90% of the median, whatever the day", function()
      assert.equal(0.90, M.ExitShare(99999, "12761", 0))
      assert.equal(0.90, M.ExitShare(99999, "12761", 4))
      assert.equal(0.90, M.ExitShare(200000, nil, 0)) -- not gear
      assert.equal(0.90, M.ExitShare(300000, "12761", 0))
    end)

    it("of a dear version starts lower and falls each day, and stops falling", function()
      local got = {}
      for day = 0, 6 do got[#got + 1] = M.ExitShare(200000, "12761", day) end
      assert.same({ 0.80, 0.70, 0.60, 0.50, 0.40, 0.40, 0.40 }, got)
      assert.equal(0.80, M.ExitShare(200000, "12761"))
      assert.equal(0.80, M.ExitShare(200000, "12761", -3)) -- a clock set back
    end)
  end)

  describe("Plan", function()
    local ref = { ref = 1000, ceiling = 500, perDay = 5 }

    it("resells at 90% of the median after the cut and one deposit", function()
      local p = M.Plan(ref, { 400 }, M.Deposit(100), 2)
      -- exit 900, cut 45, deposit 20% of the 100c vendor price
      assert.same({ 1, 400, 900, 20, 435, 435 }, { p.take, p.cost, p.exit, p.deposit, p.profit, p.firstProfit })
      assert.equal(0.6, p.discount)
    end)

    it("resells a dear version at the price it is first posted at", function()
      local p = M.Plan({ ref = 200000, ceiling = 80000, version = "12761" }, { 70000 }, 1000, 1)
      assert.same({ 160000, 160000 - 8000 - 1000 - 70000 }, { p.exit, p.firstProfit })
    end)

    it("resells at the reference's own resale when it names one, and still under a cheaper lot left", function()
      local r = { ref = 1000, ceiling = 500, perDay = 5, resale = 540 }
      assert.same({ 540, 540 - 27 - 400 }, { M.Plan(r, { 400 }, 0, 2).exit, M.Plan(r, { 400 }, 0, 2).profit })
      assert.equal(519, M.Plan(r, { 400, 520 }, 0, 2).exit)
      assert.equal(540, M.Plan(r, { 400, 700 }, 0, 2).exit)
    end)

    it("sells one copper under the next lot it leaves on the book", function()
      local p = M.Plan(ref, { 400, 700 }, 0, 2)
      assert.equal(699, p.exit) -- 699 - 35 cut - 400
      assert.equal(264, p.profit)
    end)

    it("takes every lot under the ceiling the player has room for, and no more", function()
      local p = M.Plan(ref, { 300, 400, 450, 950 }, 0, 2)
      assert.same({ 2, 700 }, { p.take, p.cost })
      -- The 450c lot it had no room for stays under the median: the resale has to beat it.
      assert.equal(449, p.exit)
      assert.equal(449 - 23 - 300, p.firstProfit)
      assert.equal(2 * (449 - 23) - 700, p.profit)
    end)

    it("is nothing when no lot is under the ceiling or there is no room", function()
      assert.is_nil(M.Plan(ref, { 501 }, 0, 2))
      assert.is_nil(M.Plan(ref, { 400 }, 0, 0))
      assert.is_nil(M.Plan(ref, {}, 0, 2))
    end)
  end)

  describe("Deposit", function()
    it("is a fifth of the vendor price, rounded up, and nothing without one", function()
      assert.same({ 20, 1, 0, 0 }, { M.Deposit(100), M.Deposit(3), M.Deposit(0), M.Deposit(nil) })
    end)
  end)

  describe("HeldCap", function()
    it("is half a day of sales, never under one", function()
      assert.equal(1, M.HeldCap(0.4))
      assert.equal(1, M.HeldCap(3))
      assert.equal(4, M.HeldCap(8.9))
      assert.equal(1, M.HeldCap(nil))
    end)
  end)

  describe("Units", function()
    it("spreads a fold ladder's levels into lot prices, cheapest first, up to a limit", function()
      assert.same({ 10, 10, 12 }, M.Units({ { 10, 2 }, { 12, 1 } }, 5))
      assert.same({ 10, 10, 10 }, M.Units({ { 10, 7 }, { 12, 1 } }, 3))
    end)
  end)
end)
