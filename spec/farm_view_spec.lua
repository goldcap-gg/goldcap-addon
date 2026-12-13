local helper = require("spec.spec_helper")

-- Core/FarmView.lua: what WoW: Forever's FARM tab shows, from the farm record; and the farm's live
-- clock it reads (Core/ForeverFarm.lua's LiveSeconds). Pure: the record is built through
-- Core/ForeverFarm.lua's own calls, the clock, the zones and the prices come in as arguments.
describe("FarmView", function()
  local GC, F, V

  local PRICES = {
    [2589] = { 13, 60 },        -- Linen Cloth: 57c on the AH after its cut beats a vendor's 13c
    [4306] = { 150, 100 },      -- Silk Cloth: a vendor's 1s 50c beats 95c on the AH
    [7909] = { 10000, 40000 },  -- Aquamarine: 3g 80s on the AH
    [3333] = { 7, nil },        -- a poor item: a vendor only
    [5555] = { nil, nil },      -- worth nothing anywhere
  }
  local function price(id)
    local p = PRICES[id]
    if not p then return nil, nil end
    return p[1], p[2]
  end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua", "Core/FarmView.lua" }) do
      helper.loadModule(f, GC)
    end
    F, V = GC.ForeverFarm, GC.FarmView
  end)

  -- A record with a session opened at `t0` in zone 14, a loot of `items` and `coin` at each time of
  -- `loots` after it, the player busy every 15 s in between (FarmClient's poll).
  local function farmed(t0, loots, items, coin)
    local r = F.Record({}, "P")
    local s = F.Loot(r, t0, 14, price)
    F.Coin(s, coin or 0)
    for _, it in ipairs(items or {}) do F.Receive(s, it[1], it[2], it[3]) end
    local now = t0
    for _, at in ipairs(loots or {}) do
      while now + 15 < t0 + at do
        now = now + 15
        F.Activity(r, now, 14, price)
      end
      now = t0 + at
      F.Loot(r, now, 14, price)
    end
    return r, s
  end

  describe("the live clock", function()
    -- { what, seconds since the clock's last reading, played at the last loot, played since, want }
    local CASES = {
      { "runs on from the last reading", 25, 100, 20, 145 },
      { "never goes under the time at the last loot", -5, 100, 0, 100 },
      { "counts two looks of standing still", 30, 100, 0, 130 },
      { "stands there however long the player does", 179, 100, 20, 150 },
    }
    for _, c in ipairs(CASES) do
      it(c[1], function()
        local s = { lootPlayed = c[3], played = c[3] + c[4], last = 1000 }
        assert.equal(c[5], F.LiveSeconds(s, 1000 + c[2]))
      end)
    end

    it("keeps an ended session's time, and the time at the last loot without a clock", function()
      assert.equal(90, F.LiveSeconds({ lootPlayed = 90, played = 200, last = 0, ended = 50 }, 100))
      assert.equal(90, F.LiveSeconds({ lootPlayed = 90, played = 200, last = 0 }))
    end)

    it("gives Totals the time at `now`, and gold an hour from five minutes of it", function()
      local r = farmed(0, { 120 }, { { 7909, 1, 2 } })
      local s = r.cur
      assert.equal(120, F.Totals(s, price, "best").seconds)          -- as at the last loot
      for at = 135, 285, 15 do F.Activity(r, at, 14, price) end
      assert.is_nil(F.Totals(s, price, "best", 290).perHour)          -- 290 s: not yet
      local t = F.Totals(s, price, "best", 300)
      assert.equal(300, t.seconds)
      assert.equal(math.floor(38000 * 3600 / 300), t.perHour)
    end)
  end)

  describe("the model", function()
    it("is empty before anything was farmed, and says how the loot card is set", function()
      local vm = V.Build(F.Record({}, "P"), 100, price, nil, 14)
      assert.is_true(vm.empty)
      assert.is_nil(vm.now)
      assert.same({}, vm.past)
      assert.same({ on = true, min = 10000 }, vm.card)
      assert.same({ on = false, min = 5000 },
        V.Build(nil, 100, price, { lootCard = false, lootCardMin = 5000 }, nil).card)
    end)

    it("shows the open session: its time, how long until gold an hour, what it counts, its best loot", function()
      local r = farmed(1000, { 90 }, { { 2589, 10, 1 }, { 4306, 2, 1 }, { 7909, 1, 2 }, { 3333, 4, 0 }, { 5555, 1, 1 } }, 345)
      local vm = V.Build(r, 1100, price, nil, 12)
      assert.is_false(vm.empty)
      local n = vm.now
      assert.equal(100, n.t.seconds)
      assert.equal("1m", n.time)
      assert.equal("in 4 min", n.wait)                              -- 200 s left, rounded up
      assert.equal("shows after 5 min", n.after)
      assert.equal("Gold an hour counts the coin and each item at the better of a vendor and the AH.", n.basis)
      assert.equal(12, n.here)                                      -- where the player stands
      -- Worth first, at most three, each where it sells better; nothing worth nothing.
      assert.same({
        { id = 7909, n = 1, q = 2, worth = 38000, at = "ah" },
        { id = 2589, n = 10, q = 1, worth = 570, at = "ah" },
        { id = 4306, n = 2, q = 1, worth = 300, at = "vendor" },
      }, n.loot)
    end)

    -- { what, the open session's loots after its start, the zone the player stands in, want zones }
    local ZONES = {
      { "names the zone it started in before its second loot", {}, 12, { { map = 14, time = "0s", share = 1 } } },
      { "names the zones that counted time, with their share", { 60 }, 12, { { map = 14, time = "1m", share = 1 } } },
    }
    for _, c in ipairs(ZONES) do
      it(c[1], function()
        local r = farmed(0, c[2], { { 2589, 1, 1 } })
        assert.same(c[4], V.Build(r, c[2][1] or 0, price, nil, c[3]).now.zones)
      end)
    end

    it("shares the time between the zones by what each counted", function()
      local r = F.Record({}, "P")
      F.Loot(r, 0, 14, price)
      F.Activity(r, 15, 14, price)
      F.Activity(r, 30, 14, price)
      F.Activity(r, 45, 14, price)
      F.Loot(r, 60, 17, price)
      local z = V.Build(r, 60, price, nil, 17).now.zones
      assert.same({ 14, 17 }, { z[1].map, z[2].map })
      assert.same({ 0.75, 0.25 }, { z[1].share, z[2].share })
    end)

    it("gives gold an hour once five minutes are farmed, and no wait", function()
      local r = farmed(0, { 120, 240, 300 }, { { 7909, 1, 2 } })
      local n = V.Build(r, 300, price, nil, 14).now
      assert.is_nil(n.wait)
      assert.equal(math.floor(38000 * 3600 / 300), n.t.perHour)
    end)

    it("lists the sessions that ended, newest first: when, where, time, earned, and the short one's mark", function()
      local r = farmed(0, { 120, 400 }, { { 7909, 1, 2 } }, 100)
      F.Close(r, price)
      local s2 = F.Loot(r, 1000, 14, price)
      F.Receive(s2, 4306, 1, 1)
      F.Close(r, price)
      local vm = V.Build(r, 1030, price, nil, 14)
      assert.is_nil(vm.now)
      assert.is_false(vm.empty)
      local a, b = vm.past[1], vm.past[2]
      assert.same({ 1000, "Just now", 14, "0s", "under 5 min" }, { a.key, a.when, a.map, a.time, a.under })
      assert.equal(150, a.t.total)
      assert.same({ { id = 4306, n = 1, q = 1, worth = 150, at = "vendor" } }, a.loot)
      assert.same({ 0, "10m ago", 14, "6m" }, { b.key, b.when, b.map, b.time })
      assert.is_nil(b.under)
      assert.equal(math.floor((100 + 38000) * 3600 / 400), b.t.perHour)
    end)

    it("ends a session idle for ten minutes as it reads it", function()
      local r = farmed(0, { 60 }, { { 2589, 1, 1 } })
      local vm = V.Build(r, 60 + 601, price, nil, 14)
      assert.is_nil(vm.now)
      assert.equal(1, #vm.past)
      assert.is_nil(r.cur)
    end)

    it("counts gold an hour on the player's pick", function()
      local r = farmed(0, { 300 }, { { 4306, 2, 1 } })
      local n = V.Build(r, 300, price, { farmBasis = "ah" }, 14).now
      assert.equal("Gold an hour counts the coin and the items on the AH after its cut.", n.basis)
      assert.equal(190 * 12, n.t.perHour)
    end)
  end)

  describe("the mini window's model", function()
    -- An ended session of `coin` and nothing else over an hour: its gold an hour is `coin`.
    local function hour(coin, at)
      return { start = at, lastLoot = at, ended = at, loots = 2, coin = coin, lootPlayed = 3600, items = {}, zones = {} }
    end

    for _, c in ipairs({ { 0, "00:00" }, { 551, "09:11" }, { 3725, "1:02:05" }, { -3, "00:00" }, { 59.9, "00:59" } }) do
      it(("writes %s seconds as %q"):format(tostring(c[1]), c[2]), function()
        assert.equal(c[2], V.Clock(c[1]))
      end)
    end

    it("is nil without a record, and says none before the first loot", function()
      assert.is_nil(V.Mini(nil, 100, price, nil))
      assert.same({ state = "none" }, V.Mini(F.Record({}, "P"), 100, price, nil))
    end)

    it("runs: the clock, how long until gold an hour, the best loot and where", function()
      local r = farmed(1000, { 120 }, { { 7909, 1, 2 }, { 2589, 10, 1 } }, 50)
      local m = V.Mini(r, 1120, price, nil)
      assert.same({ "running", false, "02:00", "2m", "in 3 min", 14 }, { m.state, m.paused, m.clock, m.time, m.wait, m.map })
      assert.is_nil(m.t.perHour)
      assert.is_nil(m.ago)
      assert.is_nil(m.under)
      assert.same({ 7909, 2589 }, { m.loot[1].id, m.loot[2].id })
      assert.equal("ah", m.loot[1].at)
    end)

    it("pauses once the player has stood still for two looks: the clock stands there, never goes back", function()
      local r = farmed(1000, { 120 }, { { 2589, 1, 1 } })
      local m = V.Mini(r, 1120 + 30, price, nil)
      assert.same({ false, "02:30" }, { m.paused, m.clock })
      for _, at in ipairs({ 31, 179, 181, 500 }) do
        m = V.Mini(r, 1120 + at, price, nil)
        assert.same({ true, "02:30", "running" }, { m.paused, m.clock, m.state }, tostring(at))
      end
    end)

    it("goes on from where it stood when the player moves again, and the FARM tab says the same", function()
      for _, away in ipairs({ 31, 83, 179, 400 }) do
        local r = farmed(1000, { 120 }, { { 2589, 1, 1 } })
        local at = 1120 + away
        assert.equal("02:30", V.Mini(r, at, price, nil).clock, tostring(away))
        assert.equal(150, V.Build(r, at, price, nil, 14).now.t.seconds, tostring(away))
        F.Activity(r, at, 14, price)
        local m = V.Mini(r, at, price, nil)
        assert.same({ false, "02:30" }, { m.paused, m.clock }, tostring(away))
        assert.equal("02:40", V.Mini(r, at + 10, price, nil).clock, tostring(away))
      end
    end)

    it("shows the last session once it ended: when, and the short one's mark", function()
      local r = farmed(1000, { 120 }, { { 2589, 1, 1 } })
      F.Close(r, price)
      local m = V.Mini(r, 1120, price, nil)
      assert.same({ "ended", false, "Just now", "under 5 min" }, { m.state, m.paused, m.ago, m.under })
      assert.is_nil(m.wait)
      assert.equal("2h ago", V.Mini(r, 1120 + 7200, price, nil).ago)
    end)

    it("ends a session idle for ten minutes as it reads it", function()
      local r = farmed(1000, { 60 }, { { 2589, 1, 1 } })
      assert.equal("ended", V.Mini(r, 1060 + 601, price, nil).state)
      assert.is_nil(r.cur)
    end)

    it("compares gold an hour with the median of the other sessions that had one, from three of them", function()
      local r = farmed(0, { 300 }, {}, 25)                          -- 25c in five minutes: 300 an hour
      r.past = { hour(100, -9000), hour(400, -8000), hour(0, -7000), hour(200, -6000), hour(300, -5000) }
      r.past[3].lootPlayed = 200                                    -- under five minutes: no gold an hour
      local m = V.Mini(r, 300, price, nil)
      assert.equal(300, m.t.perHour)
      assert.same({ perHour = 250, pct = 20 }, m.usual)
      r.past = { hour(100, -9000), hour(400, -8000) }
      assert.is_nil(V.Mini(r, 300, price, nil).usual)
    end)

    it("leaves the session it shows out of the usual", function()
      local r = F.Record({}, "P")
      r.past = { hour(400, -1000), hour(100, -9000), hour(200, -8000), hour(300, -7000) }
      local m = V.Mini(r, 0, price, nil)
      assert.equal("ended", m.state)
      assert.same({ perHour = 200, pct = 100 }, m.usual)
      table.remove(r.past)
      assert.is_nil(V.Mini(r, 0, price, nil).usual)
    end)

    it("has no usual while the shown session has no gold an hour", function()
      local r = farmed(0, { 60 }, {}, 25)
      r.past = { hour(100, -9000), hour(200, -8000), hour(300, -7000) }
      assert.is_nil(V.Mini(r, 60, price, nil).usual)
    end)
  end)

  describe("when", function()
    for _, c in ipairs({ { 0, "Just now" }, { 59, "Just now" }, { 60, "1m ago" }, { 7200, "2h ago" }, { 3 * 86400, "3d ago" } }) do
      it(("says %q %d seconds after"):format(c[2], c[1]), function()
        assert.equal(c[2], V.Ago(c[1]))
      end)
    end
  end)
end)
