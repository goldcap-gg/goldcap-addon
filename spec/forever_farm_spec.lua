local helper = require("spec.spec_helper")

-- Core/ForeverFarm.lua: WoW: Forever's farm session, pure. The clock, the zone, the coin, the items
-- and the prices come in as arguments; nothing here fakes the client.
describe("ForeverFarm", function()
  local GC, F

  -- Prices a unit: { [itemID] = { vendor, mv } }.
  local PRICES = {
    [2589] = { 13, 60 },        -- Linen Cloth: AH 60c (57c after the cut) beats a vendor's 13c
    [4306] = { 150, 100 },      -- Silk Cloth: a vendor's 1s 50c beats AH 95c after the cut
    [7909] = { 10000, 40000 },  -- Aquamarine: AH 4g, 3g 80s after the cut
    [9999] = { 500, nil },      -- a green the auction house has no price for
    [1111] = { 2000, 90000 },   -- a bound piece: a vendor only, whatever it lists at
    [3333] = { 7, nil },        -- a poor item: a vendor only, never counted as unpriced
  }
  local function price(id)
    local p = PRICES[id]
    if not p then return nil, nil end
    return p[1], p[2]
  end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua" }) do
      helper.loadModule(f, GC)
    end
    F = GC.ForeverFarm
  end)

  describe("the character's record", function()
    it("is made on first use, per character, and kept", function()
      local prefs = {}
      local r = F.Record(prefs, "Player-1-AAAA")
      assert.same({ v = 1, past = {} }, r)
      assert.equal(r, prefs.farm["Player-1-AAAA"])
      assert.equal(r, F.Record(prefs, "Player-1-AAAA"))
      assert.are_not.equal(r, F.Record(prefs, "Player-1-BBBB"))
    end)

    it("is nil without a character, and never touches a record of a version it does not know", function()
      assert.is_nil(F.Record({}, nil))
      assert.is_nil(F.Record({}, ""))
      assert.is_nil(F.Record(nil, "Player-1-AAAA"))
      local newer = { v = 2, cur = "kept as it is" }
      local prefs = { farm = { ["Player-1-AAAA"] = newer } }
      assert.is_nil(F.Record(prefs, "Player-1-AAAA"))
      assert.same({ v = 2, cur = "kept as it is" }, prefs.farm["Player-1-AAAA"])
    end)
  end)

  -- The player at it from one second to another, the adapter's look every 15 s.
  local function busy(r, from, to, map)
    for at = from + 15, to, 15 do F.Activity(r, at, map, price) end
  end

  describe("the clock", function()
    -- Each case: events { kind, at, map }; what the open session (or, once ended, the last one)
    -- counts. "L" a loot, "A" the player moving, fighting or casting.
    local CASES = {
      { name = "counts from the first loot to the last while the player keeps at it",
        events = { { "L", 0, 1 }, { "A", 30, 1 }, { "A", 60, 1 }, { "L", 80, 1 } },
        played = 80, loots = 2, zones = { [1] = 80 } },
      { name = "counts half a minute of standing still, the rest is time away, and keeps the session",
        events = { { "L", 0, 1 }, { "A", 83, 1 }, { "A", 98, 1 }, { "L", 400, 1 } },
        played = 75, loots = 2, zones = { [1] = 75 } },
      { name = "gives each zone the time spent in it",
        events = { { "L", 0, 1 }, { "A", 20, 1 }, { "A", 45, 2 }, { "L", 60, 2 } },
        played = 60, loots = 2, zones = { [1] = 20, [2] = 40 } },
      { name = "keeps the time after the last loot out until another loot follows",
        events = { { "L", 0, 1 }, { "L", 25, 1 }, { "A", 50, 1 }, { "A", 75, 1 } },
        played = 25, loots = 2, zones = { [1] = 25 } },
      { name = "counts no zone it cannot name, but still the time",
        events = { { "L", 0, 0 }, { "A", 20, nil }, { "L", 40, 0 } },
        played = 40, loots = 2, zones = {} },
    }
    for _, case in ipairs(CASES) do
      it(case.name, function()
        local r = F.Record({}, "P")
        for _, e in ipairs(case.events) do
          if e[1] == "L" then F.Loot(r, e[2], e[3], price) else F.Activity(r, e[2], e[3], price) end
        end
        local t = F.Totals(r.cur, price, "best")
        assert.equal(case.played, t.seconds)
        assert.equal(case.loots, t.loots)
        local zones = {}
        for _, z in ipairs(t.zones) do zones[z.map] = z.seconds end
        assert.same(case.zones, zones)
      end)
    end

    it("starts no session on activity alone", function()
      local r = F.Record({}, "P")
      assert.is_nil(F.Activity(r, 10, 1, price))
      assert.is_nil(r.cur)
    end)

    it("ends a session ten minutes after its last loot, without the time after it, and the next loot starts another", function()
      local r = F.Record({}, "P")
      F.Loot(r, 0, 1, price)
      busy(r, 0, 120, 1)
      F.Loot(r, 120, 1, price)
      F.Activity(r, 200, 1, price)               -- after the last loot: not the farm's
      assert.is_not_nil(F.Current(r, 720, price)) -- exactly ten minutes: still open
      assert.is_nil(F.Current(r, 721, price))
      assert.equal(1, #r.past)
      assert.equal(120, r.past[1].lootPlayed)
      assert.equal(120, r.past[1].ended)
      assert.is_nil(r.past[1].played)
      local s = F.Loot(r, 900, 1, price)
      assert.equal(900, s.start)
      assert.equal(0, s.lootPlayed)
      assert.equal(1, s.loots)
    end)

    it("keeps the last ten ended sessions, newest first", function()
      local r = F.Record({}, "P")
      for i = 1, 12 do
        F.Loot(r, i * 1000, 1, price)
        F.Close(r, price)
      end
      assert.equal(10, #r.past)
      assert.equal(12000, r.past[1].start)
      assert.equal(3000, r.past[10].start)
      assert.is_nil(r.cur)
    end)

    it("ends nothing when nothing is open, and drops a session that never looted", function()
      local r = F.Record({}, "P")
      assert.is_nil(F.Close(r, price))
      r.cur = { loots = 0, items = {} }
      assert.is_nil(F.Close(r, price))
      assert.is_nil(r.cur)
      assert.equal(0, #r.past)
    end)

    it("names the open session first, else the last that ended", function()
      local r = F.Record({}, "P")
      assert.is_nil(F.Latest(r, 0, price))
      F.Loot(r, 0, 1, price)
      assert.equal(r.cur, F.Latest(r, 10, price))
      local open = r.cur
      F.Close(r, price)
      assert.equal(open, F.Latest(r, 20, price))
    end)
  end)

  describe("its worth", function()
    local function session(items, coin)
      local r = F.Record({}, "P")
      local s = F.Loot(r, 0, 1, price)
      F.Coin(s, coin or 0)
      for _, it in ipairs(items) do F.Receive(s, it[1], it[2], it[3], it[4]) end
      return r, s
    end

    it("adds up coin, and each item at a vendor, on the AH after its cut and at the better of the two", function()
      local _, s = session({ { 2589, 10, 1 }, { 4306, 2, 1 }, { 7909, 1, 2 } }, 345)
      local t = F.Totals(s, price, "best")
      assert.equal(345, t.coin)
      assert.equal(130 + 300 + 10000, t.vendor)             -- 10 x 13c, 2 x 1s 50c, 1g
      assert.equal(570 + 190 + 38000, t.ah)                 -- 10 x 57c, 2 x 95c, 3g 80s
      assert.equal(570 + 300 + 38000, t.best)               -- the better per item
      assert.equal(0, t.unpriced)
      assert.same({ 7909, 2589, 4306 }, { t.items[1].id, t.items[2].id, t.items[3].id })
    end)

    -- basis -> the figure gold an hour counts on top of the coin.
    local BASES = { { "best", 570 + 300 }, { "vendor", 130 + 300 }, { "ah", 570 + 190 }, { "nonsense", 570 + 300 } }
    for _, case in ipairs(BASES) do
      it(("counts the items at %s for gold an hour"):format(case[1]), function()
        local _, s = session({ { 2589, 10, 1 }, { 4306, 2, 1 } }, 100)
        s.lootPlayed = 1800
        local t = F.Totals(s, price, case[1])
        assert.equal(case[2], t.value)
        assert.equal(100 + case[2], t.total)
        assert.equal((100 + case[2]) * 2, t.perHour)       -- half an hour
      end)
    end

    it("says no gold an hour before five minutes farmed", function()
      local _, s = session({ { 2589, 1, 1 } })
      s.lootPlayed = 299
      assert.is_nil(F.Totals(s, price, "best").perHour)
      s.lootPlayed = 300
      assert.equal(57 * 12, F.Totals(s, price, "best").perHour)
    end)

    it("prices a bound item at a vendor only, and counts what the AH has no price for, poor items aside", function()
      local _, s = session({ { 1111, 1, 3, true }, { 9999, 1, 2 }, { 3333, 4, 0 } })
      local t = F.Totals(s, price, "best")
      assert.equal(2000 + 500 + 28, t.vendor)
      assert.equal(0, t.ah)
      assert.equal(2000 + 500 + 28, t.best)
      assert.equal(1, t.unpriced)                           -- the green; the bound piece and the poor item are not
    end)

    it("prices an open session as the prices stand now, and keeps an ended one's as they were", function()
      local r, s = session({ { 2589, 10, 1 } })
      PRICES[2589] = { 13, 100 }
      assert.equal(950, F.Totals(s, price, "best").ah)      -- a scan after the loot prices it
      F.Close(r, price)
      PRICES[2589] = { 13, 60 }
      local t = F.Totals(r.past[1], price, "best")
      assert.equal(950, t.ah)
      assert.is_false(t.open)
      assert.equal(0, t.ended)
    end)

    it("adds a second stack of an item to the first", function()
      local _, s = session({ { 2589, 3, 1 }, { 2589, 4, 1 } })
      assert.same({ n = 7, q = 1 }, s.items[2589])
    end)

    it("takes no coin or item that is not one", function()
      local _, s = session({})
      F.Coin(s, 0)
      F.Coin(s, -5)
      F.Receive(s, nil, 1)
      F.Receive(s, 2589, 0)
      assert.equal(0, s.coin)
      assert.same({}, s.items)
    end)
  end)

  describe("the card", function()
    -- { units, vendor, mv, bound, quality, threshold, card? }
    local CASES = {
      { 1, 10000, nil, false, 2, 10000, true },     -- a vendor's 1g a unit
      { 1, 0, 10526, false, 2, 10000, false },      -- 1g 5s 26c on the AH is 9,999c after the cut
      { 1, 0, 10600, false, 2, 10000, true },       -- 10,070c after the cut
      { 20, 600, nil, false, 1, 10000, false },     -- a stack worth 1g 20s, but 6s a unit
      { 1, 50, nil, false, 3, 10000, true },        -- rare, whatever it fetches
      { 1, 50, nil, true, 4, 10000, true },         -- epic and bound
      { 1, 2000, 90000, true, 2, 10000, false },    -- bound: its AH price does not count
      { 1, 0, nil, false, 2, 0, false },            -- nothing to fetch, even at a threshold of 0
      { 1, 1, nil, false, 1, 0, true },             -- a threshold of 0: anything worth a copper
    }
    for i, c in ipairs(CASES) do
      it(("decides case %d"):format(i), function()
        local worth = F.Worth(c[1], c[2], c[3], c[4])
        assert.equal(c[7], F.Notable(worth, c[5], c[6]))
      end)
    end

    it("says what the stack received is worth", function()
      assert.same({ units = 3, vendor = 300, ah = 1140, best = 1140, unit = 380 }, F.Worth(3, 100, 400, false))
      assert.same({ units = 2, vendor = 200, best = 200, unit = 100 }, F.Worth(2, 100, 400, true))
    end)

    it("shows one card at a time, joins a second of the same item, and lets the least worth go past three waiting", function()
      local q = {}
      assert.equal("waiting", F.Enqueue(q, { id = 1, units = 1, vendor = 100, best = 100 }))
      assert.equal(1, F.NextCard(q).id)
      assert.equal("showing", F.Enqueue(q, { id = 1, units = 2, vendor = 200, ah = 500, best = 500 }))
      assert.same({ id = 1, units = 3, vendor = 300, ah = 500, best = 500 }, q.showing)
      F.Enqueue(q, { id = 2, units = 1, vendor = 50, best = 50 })
      F.Enqueue(q, { id = 3, units = 1, vendor = 900, best = 900 })
      assert.equal("waiting", F.Enqueue(q, { id = 2, units = 1, vendor = 50, best = 50 }))
      assert.equal(2, q.waiting[1].units)
      F.Enqueue(q, { id = 4, units = 1, vendor = 70, best = 70 })
      F.Enqueue(q, { id = 5, units = 1, vendor = 80, best = 80 })    -- four waiting: id 4 (70c) goes
      local ids = {}
      for i, w in ipairs(q.waiting) do ids[i] = w.id end
      assert.same({ 2, 3, 5 }, ids)
      assert.equal(2, F.NextCard(q).id)
      assert.equal(3, F.NextCard(q).id)
      assert.equal(5, F.NextCard(q).id)
      assert.is_nil(F.NextCard(q))
      assert.is_nil(q.showing)
    end)
  end)

  describe("the player's settings", function()
    it("shows the card unless turned off, from 1g unless set, and counts the better of the two unless picked", function()
      assert.is_true(F.CardOn(nil))
      assert.is_true(F.CardOn({}))
      assert.is_false(F.CardOn({ lootCard = false }))
      assert.equal(10000, F.CardMin({}))
      assert.equal(0, F.CardMin({ lootCardMin = 0 }))
      assert.equal(2500, F.CardMin({ lootCardMin = 2500 }))
      assert.equal(10000, F.CardMin({ lootCardMin = -1 }))
      assert.equal("best", F.Basis({}))
      assert.equal("vendor", F.Basis({ farmBasis = "vendor" }))
      assert.equal("ah", F.Basis({ farmBasis = "ah" }))
      assert.equal("best", F.Basis({ farmBasis = "AH" }))
    end)
  end)

  describe("its lines", function()
    local function coin(c) return tostring(c) .. "c" end
    local names = {
      item = function(id)
        if id == 4306 then return nil end
        return "[" .. id .. "]"
      end,
      zone = function(map) return map == 1 and "Silverpine Forest" or nil end,
    }

    local DURATIONS = { { 0, "0s" }, { 59, "59s" }, { 60, "1m" }, { 3599, "59m" }, { 3600, "1h" }, { 3900, "1h 5m" } }
    for _, d in ipairs(DURATIONS) do
      it(("writes %d seconds as %s"):format(d[1], d[2]), function() assert.equal(d[2], F.Duration(d[1])) end)
    end

    it("say what the open session brought, how fast, where, and how to start another", function()
      local r = F.Record({}, "P")
      F.Loot(r, 0, 1, price)
      local s = r.cur
      F.Coin(s, 300)
      F.Receive(s, 7909, 1, 2)
      F.Receive(s, 4306, 2, 1)
      F.Receive(s, 9999, 1, 2)
      busy(r, 0, 150, 1)
      busy(r, 150, 400, 2)
      F.Loot(r, 400, 2, price)
      local t = F.Totals(s, price, "best")
      assert.same({
        "Farming now: 6m, " .. coin(math.floor((300 + 38000 + 300 + 500) * 3600 / 400)) .. " an hour.",
        "Coin 300c. Items: 10800c at a vendor, 38190c on the AH after its cut.",
        "Gold an hour counts the coin and each item at the better of a vendor and the AH.",
        "1 items have no AH price yet: scan the auction house.",
        "Best loot: [7909] x1 (38000c), [9999] x1 (500c).",
        "Where: Silverpine Forest 2m.",
        "Type /gc farm reset to start a new session.",
      }, F.Lines(t, names, coin))
    end)

    it("say an ended session was too short for gold an hour, and leave out what has no worth or name", function()
      local r = F.Record({}, "P")
      local s = F.Loot(r, 0, 1, price)
      F.Receive(s, 5555, 2, 1)                     -- no price at all
      F.Close(r, price)
      local t = F.Totals(r.past[1], price, "vendor")
      assert.same({
        "Last farm: 0s, too short for gold an hour.",
        "Coin 0c. Items: 0c at a vendor, 0c on the AH after its cut.",
        "Gold an hour counts the coin and the items at a vendor.",
        "1 items have no AH price yet: scan the auction house.",
      }, F.Lines(t, names, coin))
    end)
  end)
end)
