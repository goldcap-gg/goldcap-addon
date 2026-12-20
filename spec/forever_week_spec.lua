local helper = require("spec.spec_helper")

-- WoW: Forever: an item's last 7 days of sales as columns (ClickUp 1an60e03huv). Core/ForeverWeek.lua
-- reads a token of GCF1's T section and works the columns out; Core/ImportString.lua and Core/Data.lua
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
    return { lastDay = LAST, prices = prices }
  end

  describe("Decode", function()
    it("reads a price a day, oldest first, and none for a day with no sale", function()
      assert.same({ lastDay = LAST, prices = { [1] = 50, [5] = 90, [6] = 110, [7] = 100 } },
        FW.Decode("50=110=0---fzp", LAST))
    end)

    it("keeps the cheapest and the dearest day to the copper, over the whole alphabet", function()
      local w = FW.Decode("100=6200=09AZaz-", LAST)
      assert.same({ 100, 1000, 1100, 3600, 3700, 6200 }, w.prices)
    end)

    it("reads a week at one price", function()
      assert.same({ 7, 7, 7, 7, 7, 7, 7 }, FW.Decode("7=7=0000000", LAST).prices)
    end)

    for _, raw in ipairs({ "", "50=110", "50=110=0---fz", "50=110=0---fzpp", "110=50=0000000", "0=50=0000000",
      "50=x=0000000", "50=110=0--!fzp" }) do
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

  describe("Bars", function()
    it("goes up from the price for a dearer day and down for a cheaper one", function()
      local m = FW.Bars(week(150, 50, nil, 100), 100, nil)
      assert.equal(0.5, m.baseAt) -- as far up as down
      assert.same({ price = 150, gap = 50, share = 0.5, up = true, tone = "plain" }, m.bars[1])
      assert.same({ price = 50, gap = -50, share = 0.5, up = false, tone = "plain" }, m.bars[2])
      assert.is_nil(m.bars[3])
      assert.same({ price = 100, gap = 0, share = 0, up = true, tone = "plain" }, m.bars[4])
      assert.equal(1, m.top)
      assert.equal(4, m.last)
    end)

    it("is green only for a day that returns what the lot cost, 5% included", function()
      local even = FW.BreakEven(9500)
      local m = FW.Bars(week(10000, 9999, 9500, 9000), 9500, even)
      assert.equal("profit", m.bars[1].tone)
      assert.equal("loss", m.bars[2].tone) -- over the price and still short of the 5%
      assert.is_true(m.bars[2].up)
      assert.equal("loss", m.bars[3].tone)
      assert.equal("loss", m.bars[4].tone)
    end)

    it("draws a week that hardly moved low, not as a mountain range", function()
      local m = FW.Bars(week(101, 102, 101, 102, 101, 102, 101), 100, nil)
      assert.equal(1, m.baseAt)
      assert.is_true(m.bars[2].share <= 0.2)
    end)

    it("keeps every column inside the plot", function()
      for _, w in ipairs({ week(1, 1000000), week(5), week(99, 100, 101), week(nil, nil, 300) }) do
        local m = FW.Bars(w, 100, nil)
        for _, bar in pairs(m.bars) do
          assert.is_true(bar.share <= (bar.up and m.baseAt or 1 - m.baseAt) + 1e-9)
        end
      end
    end)

    it("is nothing with no price to start from or no day with a sale", function()
      assert.is_nil(FW.Bars(nil, 100))
      assert.is_nil(FW.Bars(week(100), nil))
      assert.is_nil(FW.Bars(week(100), 0))
      assert.is_nil(FW.Bars(week(), 100))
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

  for _, case in ipairs({ { 9, "9c" }, { 99, "99c" }, { 100, "1s" }, { 4849, "48s" }, { 9960, "1g" }, { 10000, "1g" },
    { 35600, "3g56s" }, { 30400, "3g04s" }, { 99999, "10g" }, { 123456, "12g" }, { 12345678, "1235g" }, { -250, "3s" } }) do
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
      local p = GC.ImportString.ParseForever(HEAD .. ";T:20806,2589=50=110=0---fzp,oops,7=1=2,8==2=0000000")
      assert.same({ day = 20806, items = { [2589] = "50=110=0---fzp" } }, p.week)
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
