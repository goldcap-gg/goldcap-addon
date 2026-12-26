local helper = require("spec.spec_helper")

-- WoW: Forever: flips through the neutral Blackwater house (ClickUp 1an60dzy5r4), priced by what the
-- item really sells for at home (1an60e046c2). The price's numbers are the ones goldcap.gg's own
-- tests hold it to: the two work it out separately and must agree to the copper.
describe("ForeverFlips", function()
  local GC, F
  local AT = 1795371900

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ImportString.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    helper.loadModule("Core/ForeverFlips.lua", GC)
    F = GC.ForeverFlips
  end)

  -- `n` sales at `median` in `hours`, a unit each, as GC.Data.ForeverSales answers.
  local function sold(n, median, hours, units)
    hours = hours or 168
    return { sales = n, median = median, hours = hours, perDay = (units or n) * 24 / hours }
  end

  -- The facts about each item, by name; what a test leaves out is what the client does not know.
  local function facts(t)
    return {
      sold = function(id) return t[id] and t[id].sold end,
      days = function(id) return t[id] and (t[id].days or (not t[id].noDays and {}) or nil) end,
      home = function(id) return t[id] and t[id].home, t[id] and t[id].homeAt end,
      held = function(id) return t[id] and t[id].held or 0 end,
      -- `bought`: { { at, units }, ... }
      bought = function(id, since)
        local units = 0
        for _, b in ipairs(t[id] and t[id].bought or {}) do if b[1] > since then units = units + b[2] end end
        return units
      end,
      stack = function(id) return t[id] and t[id].commodity or false, t[id] and t[id].stack end,
      vendor = function(id) return t[id] and t[id].vendor end,
    }
  end

  local function board(levels, at) return { at = at or AT, items = {}, levels = levels } end
  local function scan(items, at)
    local out = {}
    for id, e in pairs(items) do out[id] = GC.ForeverFold.Encode({ min = e[1], qty = e[2], browse = true }) end
    return { at = at or AT + 600, items = out }
  end
  local function ids(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = r.itemID end
    return out
  end

  describe("what an item sells for at home", function()
    local cases = {
      { "40 sales a week: the median", sold(40, 10000), {}, nil, 10000 },
      { "20 a week: a tenth under it", sold(20, 10000), {}, nil, 9000 },
      { "35 is not few", sold(35, 10000), {}, nil, 10000 },
      { "under 14 a week has no price", sold(13, 10000), {}, nil, nil },
      { "14 a week has one", sold(14, 10000), {}, nil, 9000 },
      { "4 in 48 hours are 14 a week", sold(4, 10000, 48), {}, nil, 9000 },
      { "3 in 48 hours are 10.5 a week", sold(3, 10000, 48), {}, nil, nil },
      { "a day near it changes nothing", sold(20, 10000), { 9000, 8000 }, nil, 9000 },
      { "a day clearly under it is the price", sold(20, 10000), { 9000, 7000 }, nil, 7000 },
      { "85% is taken of the lowered price", sold(20, 10000), { 7700 }, nil, 9000 },
      { "a day with no sale does not count", sold(20, 10000), { nil, nil, 7000 }, nil, 7000 },
      { "never over the cheapest listing", sold(40, 10000), {}, 8500, 8499 },
      { "a dear listing changes nothing", sold(40, 10000), {}, 50000, 10000 },
      { "a listing at one copper leaves no price", sold(40, 10000), {}, 1, nil },
      { "whole copper, rounded down", sold(20, 1111), {}, nil, 999 },
      { "nothing sold", sold(0, nil), {}, nil, nil },
      { "no tape", nil, {}, nil, nil },
    }
    for _, c in ipairs(cases) do
      it(c[1], function() assert.equal(c[5], F.Price(F.SoldPrice(c[2], c[3]), c[4])) end)
    end

    it("goes by the site's own price where the payload has no week of the item", function()
      assert.equal(7000, F.Price(F.SoldPrice(sold(20, 10000), nil), nil, 7000))
      assert.equal(6499, F.Price(F.SoldPrice(sold(20, 10000), nil), 6500, 7000))
    end)
  end)

  describe("the rule", function()
    it("takes the 5% cut off a sale", function()
      assert.equal(1235000, F.Sell(1300000))
      assert.equal(85500, F.Sell(90000))
      assert.equal(9, F.Sell(10))
    end)

    -- The cap is what BUY may pay: the dearer of the two floors wins, 15% for a dear item, 1s for a
    -- cheap one.
    it("caps a unit where it still makes 15% and at least 1s", function()
      assert.equal(1073913, F.Cap(1300000))
      assert.equal(74347, F.Cap(90000))
      assert.equal(826, F.Cap(1000))
      assert.equal(375, F.Cap(500))
    end)

    it("takes half a day of sales, a quarter and five bag slots of a commodity, one at least", function()
      assert.same({ 4, false }, { F.Want(8.9, false) })
      assert.same({ 1, false }, { F.Want(1, false) })
      assert.same({ 2, false }, { F.Want(8.9, true, 20) })
      assert.same({ 100, true }, { F.Want(800, true, 20) })
      assert.same({ 200, false }, { F.Want(800, true, 40) })
      assert.same({ 1, false }, { F.Want(0.5, true, 20) })
      -- Not known yet to be one: as a commodity, the lower of the two. Nor how many a slot holds: one.
      assert.same({ 2, false }, { F.Want(8.9, nil) })
      assert.same({ 5, true }, { F.Want(800, true) })
    end)
  end)

  describe("the rows", function()
    it("are nil with neither the site's side nor a scan", function()
      assert.is_nil(F.Rows(nil, nil, facts({})))
    end)

    it("say how many to take, each unit at its own price, the best row first", function()
      local list = F.Rows(board({
        [1] = { { 500000, 1 } },               -- sells for 130g: one makes 73g50s
        [2] = { { 40000, 1 }, { 60000, 4 } },  -- sells for 9g, 6 a day: three bring 25g65s for 16g
        [3] = { { 80000, 1 } },                -- under 15% at 9g
      }), nil, facts({
        [1] = { sold = sold(40, 1300000, 168, 14), home = 1400000, homeAt = AT - 60 },
        [2] = { sold = sold(42, 90000), home = nil },
        [3] = { sold = sold(40, 90000) },
      }), AT + 60)
      assert.equal(AT, list.at)
      assert.is_false(list.mine)
      assert.same({ 1, 2 }, ids(list.rows))
      local two = list.rows[2]
      assert.same({ 40000, 3, 5, 90000 }, { two.bw, two.take, two.avail, two.price })
      assert.same({ 160000, 96500, 60 }, { two.spend, two.make, two.pct })
      assert.equal("sales", two.why)
      assert.equal(F.Cap(90000), two.cap)
      assert.is_nil(two.home)
      local one = list.rows[1]
      assert.same({ 1, 1, 735000, 147 }, { one.take, one.avail, one.make, one.pct })
      assert.is_nil(one.why)
      assert.same({ 1400000, AT - 60 }, { one.home, one.homeAt })
      assert.equal(AT - 60, list.homeAt)
    end)

    it("leave out what the cheapest listing at home leaves no room for", function()
      local levels = { [1] = { { 50000, 2 }, { 70000, 2 } } }
      local f = { [1] = { sold = sold(84, 90000) } }
      assert.same({ 4, 4 }, { F.Rows(board(levels), nil, facts(f)).rows[1].take, F.Rows(board(levels), nil, facts(f)).rows[1].avail })
      f[1].home = 72000 -- 71999 at home: 68399 after the cut, so 59477 a unit at most
      local row = F.Rows(board(levels), nil, facts(f)).rows[1]
      assert.same({ 2, 2, 71999 }, { row.take, row.avail, row.price })
      f[1].home = 60000
      assert.same({}, F.Rows(board(levels), nil, facts(f)).rows)
    end)

    it("count what is held, and are gone once it is enough", function()
      local levels = { [1] = { { 40000, 9 } } }
      local f = { [1] = { sold = sold(42, 90000), held = 2 } }
      local row = F.Rows(board(levels), nil, facts(f)).rows[1]
      assert.same({ 1, 2 }, { row.take, row.held })
      f[1].held = 3
      assert.same({}, F.Rows(board(levels), nil, facts(f)).rows)
    end)

    -- 46 of the 149 rows of 2026-12-26 had less there than home would take: bought out, they came back.
    it("leave out what was bought there since, the cheapest first", function()
      local levels = { [1] = { { 40000, 1 }, { 50000, 1 }, { 60000, 3 } } }
      local f = { [1] = { sold = sold(140, 90000), bought = { { AT - 1, 5 }, { AT + 1, 1 }, { AT + 90, 2 } } } }
      local row = F.Rows(board(levels), nil, facts(f)).rows[1]
      assert.same({ 60000, 2, 2, 120000 }, { row.bw, row.take, row.avail, row.spend })
      f[1].bought[4] = { AT + 95, 2 }
      assert.same({}, F.Rows(board(levels), nil, facts(f)).rows)
      assert.same({ { 40000, 1 }, { 50000, 1 }, { 60000, 3 } }, levels[1])
    end)

    it("are worth 50 silver after one deposit, which is not taken off the profit", function()
      local levels = { [1] = { { 10000, 1 } } }
      -- Sells for 1g60s: 1g52s after the cut, 52s over the price.
      local f = { [1] = { sold = sold(40, 16000, 168, 14), vendor = 1000 } } -- a deposit of 2s: 50s left
      assert.equal(5200, F.Rows(board(levels), nil, facts(f)).rows[1].make)
      f[1].vendor = 1001 -- 2s01c
      assert.same({}, F.Rows(board(levels), nil, facts(f)).rows)
    end)

    it("say when bag slots are what holds the count back", function()
      local list = F.Rows(board({ [1] = { { 100, 400 } } }), nil,
        facts({ [1] = { sold = sold(400, 1000, 168, 7000), commodity = true, stack = 10 } }))
      assert.same({ 50, 400, "bags" }, { list.rows[1].take, list.rows[1].avail, list.rows[1].why })
    end)

    it("call a side older than three hours stale", function()
      local list = F.Rows(board({}), nil, facts({}))
      assert.is_false(F.Stale(list, AT + F.STALE_SECONDS))
      assert.is_true(F.Stale(list, AT + F.STALE_SECONDS + 1))
    end)
  end)

  describe("the player's own scan of Blackwater", function()
    local levels, f
    before_each(function()
      levels = { [1] = { { 50000, 1 } }, [2] = { { 40000, 2 }, { 60000, 2 } } }
      f = { [1] = { sold = sold(40, 90000) }, [2] = { sold = sold(84, 90000) }, [3] = { sold = sold(40, 90000) },
        [4] = { sold = sold(40, 90000) } }
    end)

    it("takes the place of an older side: what is gone goes, what is new comes, one unit of it", function()
      local list = F.Rows(board(levels), scan({ [2] = { 60000, 9 }, [3] = { 45000, 7 }, [4] = { 88000, 1 } }), facts(f))
      assert.is_true(list.mine)
      assert.equal(AT + 600, list.at)
      assert.same({ 2, 3 }, ids(list.rows))
      assert.is_nil(list.rows[1].new)
      assert.same({ 2, 60000 }, { list.rows[1].avail, list.rows[1].bw }) -- the two at 4g are bought
      assert.is_true(list.rows[2].new)
      assert.same({ 1, 1, 45000 }, { list.rows[2].take, list.rows[2].avail, list.rows[2].bw })
      assert.same({ 1, 1, AT }, { list.fresh, list.gone, list.since })
    end)

    -- What the player bought before the scan it does not list, and is no news of anybody else's.
    it("leaves out what was bought since it, and counts the player's own purchases as nobody's", function()
      f[1].bought = { { AT + 300, 1 } }
      f[2].bought = { { AT + 300, 2 }, { AT + 700, 1 } }
      local list = F.Rows(board(levels), scan({ [2] = { 60000, 2 } }), facts(f))
      assert.same({ 2 }, ids(list.rows))
      assert.same({ 1, 1, 60000 }, { list.rows[1].take, list.rows[1].avail, list.rows[1].bw })
      assert.same({ 0, 0 }, { list.fresh, list.gone })
    end)

    it("is passed over when the site's side is as new or newer", function()
      for _, at in ipairs({ AT, AT - 5 }) do
        local list = F.Rows(board(levels), scan({ [3] = { 45000, 7 } }, at), facts(f))
        assert.is_false(list.mine)
        assert.same({ 2, 1 }, ids(list.rows))
        assert.same({ 0, 0 }, { list.fresh, list.gone })
      end
    end)

    it("stands alone without a side from the site, and marks nothing as new", function()
      local list = F.Rows(nil, scan({ [3] = { 45000, 7 } }), facts(f))
      assert.same({ 3 }, ids(list.rows))
      assert.is_nil(list.rows[1].new)
      assert.same({ 0, 0 }, { list.fresh, list.gone })
      assert.is_nil(list.since)
    end)

    local cases = {
      { "the same cheapest price keeps the levels", 40000, 50, { { 40000, 2 }, { 60000, 2 } } },
      { "a higher one drops those under it", 60000, 50, { { 60000, 2 } } },
      { "a price between two is one unit more", 50000, 50, { { 50000, 1 }, { 60000, 2 } } },
      { "a lower one is one unit more", 30000, 50, { { 30000, 1 }, { 40000, 2 }, { 60000, 2 } } },
      { "fewer listed than the levels hold: the dearest go", 40000, 3, { { 40000, 2 }, { 60000, 1 } } },
      { "one listed", 40000, 1, { { 40000, 1 } } },
      { "a count the client did not give is one", 40000, 0, { { 40000, 1 } } },
    }
    for _, c in ipairs(cases) do
      it("reads the site's levels again: " .. c[1], function()
        assert.same(c[4], F.Left({ { 40000, 2 }, { 60000, 2 } }, c[2], c[3]))
      end)
    end
    it("reads one unit of an item the site has no levels of", function()
      assert.same({ { 45000, 1 } }, F.Left(nil, 45000, 7))
    end)
  end)

  describe("the payload", function()
    local HEAD = "GCF1;s;91;All Normal realms;Alliance;" .. AT .. ";I:13493=1300000=1300000===10=1=0"

    local function read(sections) return GC.ImportString.ParseForever(HEAD .. sections).blackwater end

    it("carries every price worth taking there, the cheapest first", function()
      local bw = read(";B:" .. AT .. ",1=40000=3=90000=2;L:1=1x40000/4x60000,2=1x50000,oops,3=1x,4=2x10/x5,5=")
      assert.same({ [1] = { { 40000, 1 }, { 60000, 4 } }, [2] = { { 50000, 1 } } }, bw.levels)
      local list = F.Rows(bw, nil, facts({ [1] = { sold = sold(42, 90000) }, [2] = { sold = sold(40, 90000) } }))
      assert.same({ 1, 2 }, ids(list.rows))
      assert.equal(3, list.rows[1].take)
    end)

    it("is nothing without its time", function()
      assert.is_nil(read(";L:1=1x40000"))
    end)

    it("from an older site has the cheapest price alone, one unit of each", function()
      local bw = read(";B:" .. AT .. ",1=40000=3=90000=2")
      assert.is_nil(bw.levels)
      local row = F.Rows(bw, nil, facts({ [1] = { sold = sold(42, 90000) } })).rows[1]
      assert.same({ 1, 1, 40000 }, { row.take, row.avail, row.spend })
    end)

    it("says when the board was empty", function()
      local list = F.Rows(read(";B:" .. AT), nil, facts({}))
      assert.same({ AT, {} }, { list.at, list.rows })
    end)

    it("prices an item the payload's week leaves out by the site's own price", function()
      local bw = read(";B:" .. AT .. ",1=40000=3=70000=2;L:1=1x40000")
      local row = F.Rows(bw, nil, facts({ [1] = { sold = sold(40, 90000), noDays = true } })).rows[1]
      assert.equal(70000, row.price)
    end)
  end)

  describe("the checked rows", function()
    local rows
    before_each(function()
      rows = F.Rows(board({ [1] = { { 40000, 1 }, { 60000, 4 } }, [2] = { { 50000, 1 } } }), nil,
        facts({ [1] = { sold = sold(42, 90000) }, [2] = { sold = sold(40, 90000) } })).rows
    end)

    it("add up to what they cost and make, all of them or only the checked", function()
      assert.same({ 2, 210000, 132000 }, { F.Totals(rows) })
      assert.same({ 1, 160000, 96500 }, { F.Totals(rows, { [1] = true }) })
      assert.same({ 0, 0, 0 }, { F.Totals(rows, {}) })
    end)

    it("make BUY lines of their own counts, capped where the flip ends", function()
      local lines, caps = F.Lines(rows, { [1] = true, [2] = true })
      assert.same({ { i = 1, q = 3, h = 0 }, { i = 2, q = 1, h = 0 } }, lines)
      assert.same({ [1] = F.Cap(90000), [2] = F.Cap(90000) }, caps)
      assert.same({}, (F.Lines(rows, nil)))
    end)
  end)
end)
