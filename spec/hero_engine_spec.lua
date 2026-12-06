local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroEngine.lua: HERO's engine keeps what it weighed and weighs again only what
-- moved. Whatever moved, the answer it settles on is a fresh Build's on the same state.
describe("HeroEngine", function()
  local GC, U, H

  -- The client as the engine reads it (spec/forever_upgrades_spec.lua's driver): kinds, levels and
  -- stats per item id, the tooltip's verdict per item string (default: usable), speeds the
  -- driver keeps once read, and the reads counted.
  local function driverOf(w)
    local function idOf(s) return tonumber(tostring(s):match("item:(%d+)")) end
    return {
      level = function() return w.level end,
      classFile = function() return w.class end,
      money = function() return w.money end,
      equipped = function(slot) return w.worn[slot] end,
      instant = function(id)
        local it = w.items[id]
        if it then return it.loc, it.class, it.sub end
      end,
      info = function(str)
        local it = w.items[idOf(str)]
        if it and not it.loading then return it.minLevel or 1, "[" .. str .. "]" end
      end,
      stats = function(s) return w.stats[idOf(s)] end,
      usable = function(s)
        w.calls.usable = w.calls.usable + 1
        if w.usable[s] == nil then return true end
        return w.usable[s]
      end,
      speed = function(id, read)
        if w.kept[id] or not read then return w.kept[id] end
        w.calls.speed = w.calls.speed + 1
        w.kept[id] = w.speedOf[id]
        return w.kept[id]
      end,
      score = function(link) return w.scores[idOf(link)] end,
      requestLoad = function() end,
    }
  end

  local W = { STR = 1, STA = 0.5 }
  -- A warrior at 20 with a piece worn in most slots and a few lots for each, some a level or two
  -- ahead, two-handers and shields among the hands.
  local function warrior()
    local w = { items = {}, stats = {}, usable = {}, worn = {}, kept = {}, speedOf = {}, scores = {},
      level = 20, class = "WARRIOR", money = 900, calls = { usable = 0, speed = 0 } }
    local lots = {}
    local function add(id, loc, class, sub, str, sta, minLevel, prices)
      w.items[id] = { loc = loc, class = class, sub = sub, minLevel = minLevel }
      w.stats[id] = { ITEM_MOD_STRENGTH_SHORT = str, ITEM_MOD_STAMINA_SHORT = sta }
      w.scores[id] = str * 2 + sta
      lots[id] = prices
    end
    local kinds = { { "INVTYPE_HEAD", 4, 2, 1 }, { "INVTYPE_CHEST", 4, 2, 5 }, { "INVTYPE_FEET", 4, 2, 8 },
      { "INVTYPE_HAND", 4, 2, 10 }, { "INVTYPE_FINGER", 4, 0, 11 }, { "INVTYPE_NECK", 4, 0, 2 } }
    for k, kind in ipairs(kinds) do
      for n = 1, 5 do
        local id = k * 100 + n
        add(id, kind[1], kind[2], kind[3], n * 2, 6 - n, n == 5 and 21 or (n == 4 and 26 or nil),
          (n * 70) .. ":0:0:0 " .. (n * 90) .. ":0:0:0")
      end
      w.items[900 + k] = { loc = kind[1], class = kind[2], sub = kind[3] }
      w.stats[900 + k] = { ITEM_MOD_STRENGTH_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 1 }
      w.scores[900 + k] = 7
      w.worn[kind[4]] = "item:" .. (900 + k)
    end
    w.worn[12] = "item:905"
    for n = 1, 4 do add(700 + n, "INVTYPE_WEAPON", 2, 7, n * 3, 1, nil, (n * 80) .. ":0:0:0") end
    add(711, "INVTYPE_SHIELD", 4, 6, 4, 4, nil, "120:0:0:0")
    add(712, "INVTYPE_2HWEAPON", 2, 8, 16, 2, nil, "400:0:0:0 520:0:0:0")
    w.items[990] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
    w.stats[990], w.scores[990], w.worn[16] = { ITEM_MOD_STRENGTH_SHORT = 2 }, 4, "item:990"
    w.gear = { v = 2, at = 100, items = lots }
    return w
  end

  -- An engine's answer once it settles: in budgeted steps (the scheduler's way, no re-poll), or in
  -- one synchronous pass.
  local function settle(e, budget)
    if budget then
      local n = 0
      repeat n = n + 1 until e:Advance(budget) or n > 500
      assert.is_true(n <= 500, "the engine settles")
    else
      e:Advance(nil)
    end
    return e:Result()
  end
  local function fresh(w, weights, skip, opts) return U.Build(w.gear, driverOf(w), weights or W, skip, opts) end

  before_each(function()
    GC = helper.loadModule("Core/ForeverGear.lua")
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    helper.loadModule("Core/HeroIndex.lua", GC)
    helper.loadModule("Core/HeroEngine.lua", GC)
    U, H = GC.ForeverUpgrades, GC.HeroEngine
  end)

  it("settles on a rich answer: many slots, choices beside them and a set", function()
    local w = warrior()
    local e = H.New(driverOf(w))
    e:Sync(w.gear, W, false, {})
    local r = settle(e)
    assert.is_true(#r.slots >= 6, "slots")
    assert.is_true(#r.set.list >= 3, "set")
    local alts = 0
    for _, s in ipairs(r.slots) do alts = alts + #s.alts end
    assert.is_true(alts >= 6, "alts")
    assert.same(fresh(w, W, false, {}), r)
  end)

  -- Each case: what moves between the first answer and the second, applied to the world and to
  -- the arguments; after each step the engine's settled answer is a fresh Build's.
  local CASES = {
    { "the gold goes down, then up", { function(w) w.money = 250 end, function(w) w.money = 900 end } },
    { "the share of the gold changes", { function(_, a) a.opts.share = 20 end, function(_, a) a.opts.share = 50 end } },
    { "a piece is put on, then the old one again",
      { function(w) w.worn[1] = "item:104" end, function(w) w.worn[1] = "item:901" end } },
    { "a hand changes, and both hands follow",
      { function(w) w.worn[16] = "item:704" end, function(w) w.worn[17] = "item:711" end,
        function(w) w.worn[16], w.worn[17] = "item:712", nil end } },
    { "the weights change", { function(_, a) a.weights = { STR = 1, STA = 3 } end } },
    { "the character levels", { function(w) w.level = 21 end, function(w) w.level = 25 end } },
    { "the style changes", { function(_, a) a.opts.style = "backstab" end, function(_, a) a.opts.style = nil end } },
    { "the count-only path, then the window again", { function(_, a) a.skip = true end, function(_, a) a.skip = false end } },
    -- By Forever Leveling BiS's scores with a key: a piece put on weighs its unit alone again (the
    -- key moves where its scores depend on what is worn).
    { "by Forever Leveling BiS, a piece is put on, then the old one again",
      { function(w) w.worn[1] = "item:104" end, function(w) w.worn[1] = "item:901" end }, { flb = true, flbKey = 1 } },
    { "by Forever Leveling BiS, a hand changes, and both hands follow",
      { function(w) w.worn[16] = "item:704" end, function(w) w.worn[17] = "item:711" end,
        function(w) w.worn[16], w.worn[17] = "item:712", nil end }, { flb = true, flbKey = 1 } },
    { "by Forever Leveling BiS, a ring is put on, the gold goes down, its key moves",
      { function(w) w.worn[11] = "item:504" end, function(w) w.money = 250 end,
        function(w, a) w.scores[503], a.opts.flbKey = 40, 2 end }, { flb = true, flbKey = 1 } },
  }
  -- Budgets in work without a clock: 3 ms is 120 lots weighed a call, 1 ms 40, about four tooltip
  -- reads, so the picks, the set's choices and the other choices stop and go on between calls.
  for _, case in ipairs(CASES) do
    for _, budget in ipairs({ false, 3, 1 }) do
      it(case[1] .. (budget and (" (in budgeted steps of %d ms)"):format(budget) or ""), function()
        local w = warrior()
        local a = { weights = W, skip = false, opts = {} }
        for k, v in pairs(case[3] or {}) do a.opts[k] = v end
        local e = H.New(driverOf(w))
        e:Sync(w.gear, a.weights, a.skip, a.opts)
        settle(e)
        for i, step in ipairs(case[2]) do
          step(w, a)
          e:Sync(w.gear, a.weights, a.skip, a.opts)
          assert.same(fresh(w, a.weights, a.skip, a.opts), settle(e, budget or nil), "step " .. i)
        end
      end)
    end
  end

  -- The tooltip reads after the weighing spread over calls: a call stops after a step once its
  -- budget is spent, and a step is one unit's picks (with its choices, shown at once), one unit's
  -- set choices, one unit's other choices or the set. The hands are the largest unit: two groups.
  it("spreads the tooltip reads of the picks, the set and the choices over calls under a clock", function()
    local w = warrior()
    local now, reads = 0, 0
    local d = driverOf(w)
    local usable = d.usable
    d.usable = function(s) now, reads = now + 1, reads + 1; return usable(s) end
    local e = H.New(d, { clock = function() return now end })
    e:Sync(w.gear, W, false, {})
    local C = U.C
    local most, calls, total = 0, 0, 0
    local done
    repeat
      calls = calls + 1
      reads = 0
      done = e:Advance(2)
      most, total = math.max(most, reads), total + reads
    until done or calls > 2000
    assert.is_true(done, "settles")
    assert.is_true(total > 3 * most, "spread: " .. most .. " of " .. total)
    assert.is_true(most <= 2 * (3 * C.TOOLTIP_CHECKS + C.FRONTIER_CHECKS), "one step's reads at most: " .. most)
    assert.same(fresh(w, W, false, {}), e:Result())
  end)

  -- Gold moves while the set's choices are half walked: every unit's are walked again for the new
  -- gold, and the answer is a fresh Build's.
  it("walks the set's choices again when the gold moves half way through them", function()
    local w = warrior()
    local e = H.New(driverOf(w))
    local opts = {}
    e:Sync(w.gear, W, false, opts)
    settle(e)
    opts.share = 50
    e:Sync(w.gear, W, false, opts)
    assert.is_false(e:Advance(0.1), "half way")
    w.money = 400
    e:Sync(w.gear, W, false, opts)
    assert.same(fresh(w, W, false, opts), settle(e, 0.1))
  end)

  it("says whether a verdict the tooltip could not give waits", function()
    local w = warrior()
    local d = driverOf(w)
    local usable = d.usable
    local unsure = true
    d.usable = function(s)
      if unsure and tonumber(s:match("item:(%d+)")) == 105 then return nil end
      return usable(s)
    end
    local e = H.New(d)
    e:Sync(w.gear, W, false, {})
    settle(e)
    assert.is_true(e:Unsure())
    unsure = false
    e:Advance(nil)
    assert.is_false(e:Unsure())
  end)

  it("weighs by Forever Leveling BiS's scores again when its key moves", function()
    local w = warrior()
    local opts = { flb = true, flbKey = 1 }
    local e = H.New(driverOf(w))
    e:Sync(w.gear, W, false, opts)
    assert.same(fresh(w, W, false, opts), settle(e))
    w.scores[102], w.scores[302] = 90, 0
    opts.flbKey = 2
    e:Sync(w.gear, W, false, opts)
    local r = settle(e, 3)
    assert.same(fresh(w, W, false, opts), r)
    assert.equal(102, r.slots[1].best.itemID)
  end)

  it("weighs nothing again for a change of gold, and only the unit of a piece put on", function()
    local w = warrior()
    local d = driverOf(w)
    local score, stats, scored, read = d.score, d.stats, 0, {}
    d.score = function(link, off) scored = scored + 1; return score(link, off) end
    d.stats = function(s) read[s] = (read[s] or 0) + 1; return stats(s) end
    local e = H.New(d)
    e:Sync(w.gear, W, false, { flb = true, flbKey = 1 })
    settle(e)
    scored, w.money = 0, 300
    e:Sync(w.gear, W, false, { flb = true, flbKey = 1 })
    assert.same(fresh(w, W, false, { flb = true, flbKey = 1 }), settle(e, 3))
    assert.equal(0, scored, "no score asked again")
    e:Sync(w.gear, W, false, {})
    settle(e)
    read = {}
    w.worn[1] = "item:104"
    e:Sync(w.gear, W, false, {})
    assert.same(fresh(w, W, false, {}), settle(e, 3))
    assert.equal(1, read["item:104"], "the piece put on")
    assert.is_nil(read["item:902"], "the chest worn is not read again")
  end)

  -- By Forever Leveling BiS: with a key from the caller, a piece put on weighs its unit alone again;
  -- without one, nothing says its scores stayed, and every unit is weighed again.
  it("weighs only the unit of a piece put on by Forever Leveling BiS's scores with a key, every unit without", function()
    for _, case in ipairs({ { "with a key", { flb = true, flbKey = 1 }, true }, { "without", { flb = true }, false } }) do
      local w = warrior()
      local d = driverOf(w)
      local score, asked = d.score, nil
      d.score = function(link, off)
        asked = asked or {}
        local id = tonumber(tostring(link):match("item:(%d+)"))
        asked[id] = true
        return score(link, off)
      end
      local e = H.New(d)
      e:Sync(w.gear, W, false, case[2])
      settle(e)
      asked = nil
      w.worn[1] = "item:104"
      e:Sync(w.gear, W, false, case[2])
      assert.same(fresh(w, W, false, case[2]), settle(e, 3), case[1])
      assert.is_true(asked ~= nil and asked[101] == true, case[1] .. ": the head's lots")
      assert.equal(not case[3], asked[201] == true, case[1] .. ": the chest's lots")
    end
  end)

  it("takes an item that arrives alone, and only one it waits on", function()
    local w = warrior()
    w.items[103].loading = true
    local e = H.New(driverOf(w))
    e:Sync(w.gear, W, false, {})
    local r = settle(e)
    assert.is_true(r.loadingIds[103])
    assert.equal(1, r.loading)
    assert.is_false(e:OnItemInfo(104))
    w.items[103].loading = nil
    assert.is_true(e:OnItemInfo(103))
    r = settle(e, 3)
    assert.same(fresh(w, W, false, {}), r)
    assert.equal(0, r.loading)
  end)

  it("takes an item that arrives while its unit, the last one, is half weighed", function()
    local w = warrior()
    w.items[999], w.stats[999], w.worn[18] = { loc = "INVTYPE_THROWN", class = 2, sub = 16 },
      { ITEM_MOD_STRENGTH_SHORT = 1 }, "item:999"
    for n = 1, 40 do
      local id = 3000 + n
      w.items[id] = { loc = "INVTYPE_THROWN", class = 2, sub = 16, loading = n == 1 or nil }
      w.stats[id] = { ITEM_MOD_STRENGTH_SHORT = n % 9, ITEM_MOD_STAMINA_SHORT = n % 5 }
      w.gear.items[id] = (20 + n) .. ":0:0:0 " .. (30 + n) .. ":0:0:0"
    end
    local now = 0
    local d = driverOf(w)
    local info = d.info
    d.info = function(s) now = now + 1; return info(s) end
    local e = H.New(d, { clock = function() return now end })
    e:Sync(w.gear, W, false, {})
    local answered, n = false, 0
    repeat
      n = n + 1
      local done = e:Advance(10)
      if not done and not answered and e:Result().loadingIds[3001] then
        w.items[3001].loading, answered = nil, true
        assert.is_true(e:OnItemInfo(3001))
      end
    until done or n > 500
    assert.is_true(answered, "it arrived mid-pass")
    assert.same(fresh(w, W, false, {}), e:Result())
  end)

  it("asks again for a verdict the tooltip could not give on the next pass without a clock, and on Repoll", function()
    local w = warrior()
    local d = driverOf(w)
    local usable, asked = d.usable, 0
    d.usable = function(s)
      if tonumber(s:match("item:(%d+)")) == 105 then asked = asked + 1; return nil end
      return usable(s)
    end
    local e = H.New(d)
    e:Sync(w.gear, W, false, {})
    settle(e, 5)
    local first = asked
    assert.is_true(first > 0)
    assert.is_true(e:Repoll())
    settle(e, 5)
    assert.is_true(asked > first, "asked again")
    assert.same(fresh(w, W, false, {}), e:Result())
  end)

  it("weighs a slot again when the piece worn there arrives", function()
    local w = warrior()
    local stats = w.stats[902]
    w.stats[902] = nil
    local e = H.New(driverOf(w))
    e:Sync(w.gear, W, false, {})
    local r = settle(e)
    assert.same({ CHEST = true }, r.waiting)
    assert.is_true(r.loadingIds[902])
    w.stats[902] = stats
    assert.is_true(e:OnItemInfo(902))
    r = settle(e, 3)
    assert.is_nil(r.waiting)
    assert.same(fresh(w, W, false, {}), r)
  end)

  it("asks again, in a synchronous pass, for what it waits on without being told", function()
    local w = warrior()
    w.items[203].loading = true
    local e = H.New(driverOf(w))
    e:Sync(w.gear, W, false, {})
    settle(e)
    w.items[203].loading = nil
    e:Sync(w.gear, W, false, {})
    assert.is_true(e:Advance(3), "nothing marked: no work for a budgeted call")
    assert.same(fresh(w, W, false, {}), settle(e))
  end)

  it("shows each unit as it is weighed, and counts what it has not read", function()
    local w = warrior()
    local now = 0
    local d = driverOf(w)
    local info, instant = d.info, d.instant
    d.info = function(s) now = now + 1; return info(s) end
    d.instant = function(id) now = now + 1; return instant(id) end
    local e = H.New(d, { clock = function() return now end })
    e:Sync(w.gear, W, false, {})
    local calls, early, counted = 0, false, false
    repeat
      calls = calls + 1
      local done = e:Advance(4)
      local r = e:Result()
      if not done and #r.slots > 0 then early = true end
      if not done and r.loading > 0 then counted = true end
    until done
    assert.is_true(calls > 3, "budgeted steps")
    assert.is_true(early, "slots before the end")
    assert.is_true(counted, "items not read yet count as loading")
    assert.same(fresh(w, W, false, {}), e:Result())
  end)

  it("asks the tooltip again for a verdict it could not give once its time is out", function()
    local w = warrior()
    local now = 0
    local d = driverOf(w)
    local usable = d.usable
    d.usable = function(s) if tonumber(s:match("item:(%d+)")) == 105 then w.calls.unsure = (w.calls.unsure or 0) + 1; return nil end return usable(s) end
    local e = H.New(d, { clock = function() return now end, keepUnsureS = 10 })
    e:Sync(w.gear, W, false, {})
    settle(e, 5)
    local asked = w.calls.unsure
    assert.is_true(asked > 0)
    now = 5000
    assert.is_true(e:Advance(5))
    assert.equal(asked, w.calls.unsure, "kept 10 s")
    now = 10000
    settle(e, 5)
    assert.is_true(w.calls.unsure > asked, "asked again")
  end)

  -- A rogue whose weights count DPS reads the main hand's speeds, SPEED_READS a pass.
  local function rogue()
    local w = warrior()
    w.class, w.items, w.stats, w.worn, w.gear.items = "ROGUE", {}, {}, {}, {}
    for n = 1, 30 do
      local id = 1000 + n
      w.items[id] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 }
      w.stats[id] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 + n, ITEM_MOD_AGILITY_SHORT = n % 4 }
      w.speedOf[id] = 1.3 + (n % 7) / 10
      w.gear.items[id] = (40 + n * 5) .. ":0:0:0 " .. (60 + n * 5) .. ":0:0:0"
    end
    w.items[1999], w.stats[1999], w.speedOf[1999] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 },
      { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 4 }, 1.8
    w.worn[16] = "item:1999"
    return w
  end

  it("reads the tooltip and the speeds as a build does, and no more on a change of gold", function()
    local RW = { AGI = 1, DPS = 2 }
    local mine, theirs = rogue(), rogue()
    local e = H.New(driverOf(mine))
    for i, step in ipairs({
      function() end,
      function(w) w.weights = { AGI = 2, DPS = 2 } end,
    }) do
      step(mine); step(theirs)
      e:Sync(mine.gear, mine.weights or RW, false, {})
      settle(e)
      fresh(theirs, theirs.weights or RW, false, {})
      assert.same(theirs.calls, mine.calls, "pass " .. i)
    end
    assert.is_true(mine.calls.speed > 0 and mine.calls.usable > 0)
    local before = { usable = mine.calls.usable, speed = mine.calls.speed }
    mine.money, theirs.money = 300, 300
    e:Sync(mine.gear, mine.weights, false, {})
    assert.same(fresh(theirs, theirs.weights, false, {}), settle(e))
    assert.equal(before.speed, mine.calls.speed)
    assert.is_true(mine.calls.usable - before.usable <= theirs.calls.usable - before.usable)
  end)

  it("reads the scan again for a new table or a new at, and not otherwise", function()
    local w = warrior()
    local d = driverOf(w)
    local instant, n = d.instant, 0
    d.instant = function(id)
      if id == 101 then n = n + 1 end
      return instant(id)
    end
    local e = H.New(d)
    for _, case in ipairs({
      { "first", function() end, true },
      { "the same scan", function() end, false },
      { "restamped in place", function() w.gear.at = 101 end, true },
      { "a new table, same at", function() w.gear = { v = 2, at = 101, items = w.gear.items } end, true },
    }) do
      case[2]()
      local before = n
      e:Sync(w.gear, W, false, {})
      assert.same(fresh(w, W, false, {}), settle(e), case[1])
      assert.equal(case[3], n > before, case[1])
    end
  end)
end)
