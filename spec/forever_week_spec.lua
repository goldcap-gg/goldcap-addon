local helper = require("spec.spec_helper")

-- WoW: Forever: an item's last 7 days of sales as a line (ClickUp 1an60e03huv). Core/ForeverWeek.lua
-- reads a token of GCF1's T section and works the line out; Core/ImportString.lua and Core/Data.lua
-- hand it the token.
describe("WoW: Forever's week of prices", function()
  local GC, FW
  -- 2026-12-19, in days since 1970-01-01.
  local LAST = 20806

  before_each(function()
    GC = helper.loadModule("Core/ForeverWeek.lua")
    FW = GC.ForeverWeek
  end)

  local function week(...)
    local prices = {}
    for i = 1, 7 do prices[i] = (select(i, ...)) or nil end
    return { lastDay = LAST, prices = prices, off = {} }
  end

  describe("Decode", function()
    it("reads a price a day, oldest first, and none for a day with no sale", function()
      assert.same({ lastDay = LAST, prices = { [1] = 50, [5] = 90, [6] = 110, [7] = 100 }, off = {} },
        FW.Decode("50=110=0---fzp", LAST))
    end)

    -- Schematic: Flame Deflector, EU Normal Horde, 13-19 December 2026 (the site's own spec).
    it("marks a day off the scale and gives it no price", function()
      assert.same({ lastDay = LAST, prices = { [1] = 99356, [2] = 60300, [7] = 134750 }, off = { [3] = true } },
        FW.Decode("60300=134750=W0+---z", LAST))
    end)

    it("keeps the cheapest and the dearest day to the copper, over the whole alphabet", function()
      local w = FW.Decode("100=6200=09AZaz-", LAST)
      assert.same({ 100, 1000, 1100, 3600, 3700, 6200 }, w.prices)
    end)

    it("reads a week at one price", function()
      assert.same({ 7, 7, 7, 7, 7, 7, 7 }, FW.Decode("7=7=0000000", LAST).prices)
    end)

    for _, raw in ipairs({ "", "50=110", "50=110=0---fz", "50=110=0---fzpp", "110=50=0000000", "0=50=0000000",
      "50=x=0000000", "50=110=0--!fzp", "50=110=0--+fz" }) do
      it(("refuses %q"):format(raw), function() assert.is_nil(FW.Decode(raw, LAST)) end)
    end

    it("refuses a token with no day, and no token", function()
      assert.is_nil(FW.Decode("50=110=0---fzp", nil))
      assert.is_nil(FW.Decode(nil, LAST))
    end)
  end)

  it("names each column by its day of the month, across a month, a year and a leap day", function()
    local function days(last)
      local out = {}
      for i = 1, 7 do out[i] = FW.DayOfMonth(last, i) end
      return out
    end
    assert.same({ 13, 14, 15, 16, 17, 18, 19 }, days(LAST))
    assert.same({ 28, 29, 30, 31, 1, 2, 3 }, days(20821)) -- to 2027-01-03
    assert.same({ 26, 27, 28, 29, 1, 2, 3 }, days(21246)) -- to 2028-03-03, a leap year
  end)

  it("asks of a sale what a unit cost and the auction house's 5%", function()
    assert.equal(100, FW.BreakEven(95))
    assert.is_nil(FW.BreakEven(0))
    assert.is_nil(FW.BreakEven(nil))
  end)

  describe("Line", function()
    it("stands on zero, a point a day at its share of the plot, the price line among them", function()
      local m = FW.Line(week(100, 50, nil, 80), 60, 60)
      assert.near(112, m.top, 1e-9) -- the dearest day and a little room over it
      assert.near(100 / 112, m.points[1].at, 1e-9)
      assert.near(50 / 112, m.points[2].at, 1e-9)
      assert.is_nil(m.points[3])
      assert.near(60 / 112, m.priceAt, 1e-9)
      assert.is_false(m.pinned)
      assert.equal(1, m.high)
      assert.equal(4, m.last)
      assert.same({ true, false, nil, true }, { m.points[1].good, m.points[2].good, nil, m.points[4].good })
    end)

    it("reaches over a price dearer than every day, and draws one past PIN times the dearest at the top", function()
      local over = FW.Line(week(100, 100, 100), 200)
      assert.near(224, over.top, 1e-9)
      assert.near(200 / 224, over.priceAt, 1e-9)
      local far = FW.Line(week(100, 100, 100), 100 * FW.PIN + 1)
      assert.is_true(far.pinned)
      assert.equal(1, far.priceAt)
      assert.near(112, far.top, 1e-9) -- the days are drawn to their own scale
    end)

    it("is green from goodFrom up, and never without one", function()
      local even = FW.BreakEven(9500)
      local m = FW.Line(week(10000, 9999, 9000), 9500, even)
      assert.is_true(m.points[1].good)
      assert.is_false(m.points[2].good) -- over the lot and still short of the 5%
      assert.is_false(m.points[3].good)
      assert.is_false(FW.Line(week(10000), 9500).points[1].good)
    end)

    it("puts the grid on round amounts under the top", function()
      local m = FW.Line(week(35000, 42099, 35250, 39999, 33900, 50000, 39204), 72700)
      assert.same({ { copper = 50000, at = 50000 / m.top } }, m.ticks) -- 7g27s: one line, at 5g
      local small = FW.Line(week(28, 28, 28), 28)
      assert.same({ 20 }, { small.ticks[1].copper })
      for _, w in ipairs({ week(1, 1000000), week(5), week(99, 100, 101), week(nil, nil, 300) }) do
        local line = FW.Line(w, 100)
        assert.is_true(#line.ticks >= 1 and #line.ticks <= 3)
        for _, tick in ipairs(line.ticks) do assert.is_true(tick.at > 0 and tick.at <= 1) end
        for _, point in pairs(line.points) do assert.is_true(point.at > 0 and point.at <= 1) end
      end
    end)

    it("carries the days off the scale with no point", function()
      local w = FW.Decode("60300=134750=W0+---z", LAST)
      local m = FW.Line(w, 109900)
      assert.same({ [3] = true }, m.off)
      assert.is_nil(m.points[3])
      assert.equal(7, m.high)
    end)

    it("is nothing with no price to stand against or no day with one", function()
      assert.is_nil(FW.Line(nil, 100))
      assert.is_nil(FW.Line(week(100), nil))
      assert.is_nil(FW.Line(week(100), 0))
      assert.is_nil(FW.Line(week(), 100))
      assert.is_nil(FW.Line({ lastDay = LAST, prices = {}, off = { [2] = true } }, 100))
    end)
  end)

  describe("where a price stands", function()
    for _, case in ipairs({
      { 72700, { 35000, 42099, 35250 }, "your price: above every day", "warn" },
      { 531, { 1663, 1400, 595 }, "your price: below every day", "good" },
      { 28, { 28, 28, 28 }, "your price: at or below every day", "good" },
      { 30, { 28, 30, 40 }, "your price: above 1 of 3 days", "plain" },
      { 109900, { 99356, 60300, nil, nil, nil, nil, 134750 }, "your price: above 2 of 3 days", "plain" },
    }) do
      it(("says %q"):format(case[3]), function()
        local text, tone = FW.Verdict(week(unpack(case[2], 1, 7)), case[1])
        assert.equal(case[3], text)
        assert.equal(case[4], tone)
      end)
    end

    it("says nothing with no day or no price", function()
      assert.is_nil(FW.Verdict(week(), 100))
      assert.is_nil(FW.Verdict(week(100), nil))
      assert.is_nil(FW.Verdict(nil, 100))
    end)
  end)

  describe("the week's change", function()
    it("goes from the first day with a sale to the last", function()
      assert.equal(-47, FW.Change(week(nil, 100, 300, 53)))
      assert.equal(25, FW.Change(week(80, 10, nil, 100)))
      assert.equal(0, FW.Change(week(nil, nil, 100)))
      assert.is_nil(FW.Change(week()))
      assert.is_nil(FW.Change(nil))
    end)

    for _, case in ipairs({ { 0, "steady", false }, { 2, "steady", false }, { -2, "steady", false }, { 3, "up 3%", false },
      { 250, "up 250%", false }, { -3, "down 3%", false }, { -14, "down 14%", false }, { -15, "down 15%", true },
      { -47, "down 47%", true } }) do
      it(("says %d%% as %q"):format(case[1], case[2]), function()
        local text, warn = FW.ChangeText(case[1])
        assert.equal(case[2], text)
        assert.equal(case[3], warn)
      end)
    end

    it("says nothing with nothing to compare", function()
      local text, warn = FW.ChangeText(nil)
      assert.is_nil(text)
      assert.is_false(warn)
    end)
  end)

  -- Cut down as GC.Util.Money cuts the receipt's figures: a 1g00s60c lot's line says 1g, as YOU PAY.
  for _, case in ipairs({ { 9, "9c" }, { 99, "99c" }, { 100, "1s" }, { 531, "5s31c" }, { 595, "5s95c" }, { 1000, "10s" },
    { 4849, "48s" }, { 9960, "99s" }, { 10000, "1g" }, { 10060, "1g" }, { 10100, "1g01s" }, { 35600, "3g56s" },
    { 30400, "3g04s" }, { 99999, "9g99s" }, { 123456, "12g" }, { 12345678, "1234g" }, { -250, "2s50c" } }) do
    it(("writes %d copper as %s"):format(case[1], case[2]), function() assert.equal(case[2], FW.Short(case[1])) end)
  end

  describe("from the payload", function()
    local HEAD = "GCF1;s;90;R;Horde;2000;I:2589=68=70=69=79=7000=2=0,15210=255=269===2029=1=20"
    local T = ";T:20806,2589=50=110=0---fzp,15210=700=900=0-z0000"

    before_each(function() helper.loadModule("Core/ImportString.lua", GC) end)
    after_each(function() _G.GetCVar = nil end)

    local function adopt(tail)
      _G.GetCVar = function(k) if k == "portal" then return "EU" end end
      helper.loadModule("Core/Data.lua", GC)
      GC.db = { settings = {} }
      GC.Data.Init(GC.db)
      assert.is_truthy(GC.Data.AdoptForeverPayload(HEAD .. tail, { region = 90, realm = "R", faction = "Horde" }))
    end

    it("keeps T's tokens as they came, a malformed one dropped alone", function()
      local p = GC.ImportString.ParseForever(HEAD .. ";T:20806,2589=50=110=0---fzp,oops,7=1=2,8==2=0000000,4411=60300=134750=W0+---z")
      assert.same({ day = 20806, items = { [2589] = "50=110=0---fzp", [4411] = "60300=134750=W0+---z" } }, p.week)
      assert.equal(2, p.count)
      assert.is_nil(GC.ImportString.ParseForever(HEAD).week)
      assert.is_nil(GC.ImportString.ParseForever(HEAD .. ";T:2589=50=110=0---fzp").week) -- no day
    end)

    it("answers an item's week", function()
      adopt(T)
      assert.is_true(GC.Data.ForeverWeekKnown())
      assert.same({ [1] = 50, [5] = 90, [6] = 110, [7] = 100 }, GC.Data.ForeverWeek(2589).prices)
      assert.equal(20806, GC.Data.ForeverWeek(2589).lastDay)
      assert.is_nil(GC.Data.ForeverWeek(1))
    end)

    it("has none for an item whose versions sell apart", function()
      adopt(";H:48;V:15210=12729=4=4=6000=5500" .. T)
      assert.is_nil(GC.Data.ForeverWeek(15210))
      assert.is_not_nil(GC.Data.ForeverWeek(2589))
    end)

    it("has none from a site that sends no T", function()
      adopt("")
      assert.is_false(GC.Data.ForeverWeekKnown())
      assert.is_nil(GC.Data.ForeverWeek(2589))
    end)

    it("has none with no payload at all", function()
      helper.loadModule("Core/Data.lua", GC)
      GC.db = { settings = {} }
      GC.Data.Init(GC.db)
      assert.is_false(GC.Data.ForeverWeekKnown())
      assert.is_nil(GC.Data.ForeverWeek(2589))
    end)
  end)
end)
