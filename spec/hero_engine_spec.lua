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

  -- The DPS model's path (GC.ForeverUpgrades.ModelFor, WeightsFor's weights from the character,
  -- newBench's swapDps): a warrior with weapons that swing, whose numbers the driver's char()
  -- answers. Each step reads the model and the weights again, as the client's plan does, and the
  -- engine settles on a fresh Build's answer.
  local CHAR = { ap = 120, rap = 20, crit = 0.06, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
    critPer = { AGI = 0.0005 } }
  local function melee()
    local w = warrior()
    w.char = {}
    for k, v in pairs(CHAR) do w.char[k] = v end
    w.stats[990].ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 8
    for n = 1, 4 do w.stats[700 + n].ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 + n * 2 end
    w.stats[712].ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 21
    w.stats[201].ITEM_MOD_AGILITY_SHORT = 4
    w.stats[302].ITEM_MOD_ATTACK_POWER_SHORT = 12
    return w
  end
  local function modelled(w)
    local d = driverOf(w)
    d.char = function() return w.char end
    return d
  end
  local function byModel(w, a)
    local m = U.ModelFor(modelled(w), w.class, not a.skip)
    a.weights, a.opts.model = U.WeightsFor({}, w.class, m), m
    return m
  end

  local MODEL_CASES = {
    { "the gold goes down, then up", { function(w) w.money = 250 end, function(w) w.money = 900 end } },
    { "a piece is put on, then the old one again",
      { function(w) w.worn[1] = "item:104" end, function(w) w.worn[1] = "item:901" end } },
    { "a hand changes, and both hands follow",
      { function(w) w.worn[16] = "item:704" end, function(w) w.worn[17] = "item:711" end,
        function(w) w.worn[16], w.worn[17] = "item:712", nil end } },
    { "the attack power and the crit move", { function(w) w.char.ap = 150 end, function(w) w.char.crit = 0.08 end } },
    { "the character levels", { function(w) w.level = 21 end } },
  }
  for _, case in ipairs(MODEL_CASES) do
    for _, budget in ipairs({ false, 3, 1 }) do
      it("by the DPS model, " .. case[1] .. (budget and (" (in budgeted steps of %d ms)"):format(budget) or ""), function()
        local w = melee()
        local a = { skip = false, opts = {} }
        assert.is_not_nil(byModel(w, a), "a model")
        assert.is_true(U.Derived(a.weights), "weights from the character")
        local e = H.New(modelled(w))
        e:Sync(w.gear, a.weights, a.skip, a.opts)
        settle(e)
        for i, step in ipairs(case[2]) do
          step(w, a)
          byModel(w, a)
          e:Sync(w.gear, a.weights, a.skip, a.opts)
          assert.same(U.Build(w.gear, modelled(w), a.weights, a.skip, a.opts), settle(e, budget or nil), "step " .. i)
        end
      end)
    end
  end

  -- The melee answer as 7e535a10 gave it: every slot's strongest piece, its gain and its DPS, the
  -- choices beside it, and the set. Whatever changes around the DPS model, a melee character whose
  -- numbers stay gets these rows. Since 06.12 no choice beside a piece adds no DPS: the chest's 201,
  -- worth its Stamina but -0.12 DPS, is no longer offered.
  local MELEE_PIN = {
    "HEAD 103@210:4.180000:0.454286 [102@140:2.560000:0.151429 105@350:7.420000:1.060000]",
    "NECK 603@210:4.180000:0.454286 [605@350:7.420000:1.060000 602@140:2.560000:0.151429]",
    "CHEST 203@210:4.180000:0.454286 [205@350:7.420000:1.060000 202@140:2.560000:0.151429]",
    "HANDS 403@210:4.180000:0.454286 [405@350:7.420000:1.060000 402@140:2.560000:0.151429]",
    "FEET 302@140:8.920000:1.060000 [303@210:4.180000:0.454286]",
    "FINGER1 503@210:4.180000:0.454286 [505@350:7.420000:1.060000 502@140:2.560000:0.151429]",
    "FINGER2 503@210:4.180000:0.454286 [505@350:7.420000:1.060000 502@140:2.560000:0.151429]",
    "MAINHAND 712@400:112.300000:15.900000 [704@320:48.200000:6.814286 703@240:30.180000:4.240000 702@160:12.160000:1.665714]",
    "OFFHAND 704@320:55.196000:7.813714 [703@240:45.444000:6.420571 702@160:35.692000:5.027429 701@80:25.940000:3.634286]",
    "set 890 127.960000 HEAD=102 NECK=603 FEET=302 MAINHAND=712",
  }
  it("gives a melee character by the DPS model the answer it gave before the weights work", function()
    local w = melee()
    local a = { skip = false, opts = {} }
    byModel(w, a)
    local r = U.Build(w.gear, modelled(w), a.weights, a.skip, a.opts)
    local rows = {}
    local function c(x)
      return ("%d@%d:%.6f:%s"):format(x.itemID, x.unit, x.gain, x.dps and ("%.6f"):format(x.dps) or "-")
    end
    for _, s in ipairs(r.slots) do
      local alts = {}
      for _, x in ipairs(s.alts) do alts[#alts + 1] = c(x) end
      rows[#rows + 1] = s.group .. " " .. c(s.best) .. " [" .. table.concat(alts, " ") .. "]"
    end
    local set = {}
    for _, x in ipairs(r.set.list) do set[#set + 1] = x.group .. "=" .. x.itemID end
    rows[#rows + 1] = ("set %d %.6f %s"):format(r.set.cost, r.set.gain, table.concat(set, " "))
    assert.same(MELEE_PIN, rows)
  end)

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

  it("weighs everything again when the role moves, though no weight did", function()
    local w = warrior()
    w.class = "SHAMAN"
    w.items[205].sub, w.items[205].minLevel = 1, nil                  -- the strongest chest piece, in cloth
    local e = H.New(driverOf(w))
    local function chest(role)
      e:Sync(w.gear, W, false, { role = role })
      for _, s in ipairs(settle(e).slots) do if s.group == "CHEST" then return s.best.itemID end end
    end
    assert.equal(205, chest("healer"))
    assert.is_true(chest("melee") ~= 205)
    assert.equal(205, chest("healer"))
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

  -- The window's overview (HeroEngine's Overview), on a world of its own: a warrior at 20 weighing
  -- strength alone (W's STA counts for nothing here), each piece a kind, its strength, its price on
  -- the auction house (none: not listed) and the level it needs.
  describe("Overview", function()
    local KIND = {
      HEAD = { "INVTYPE_HEAD", 4, 2 }, CHEST = { "INVTYPE_CHEST", 4, 2 }, FEET = { "INVTYPE_FEET", 4, 2 },
      HANDS = { "INVTYPE_HAND", 4, 2 }, WRIST = { "INVTYPE_WRIST", 4, 2 }, BACK = { "INVTYPE_CLOAK", 4, 1 },
      SHOULDER = { "INVTYPE_SHOULDER", 4, 2 }, RING = { "INVTYPE_FINGER", 4, 0 }, ONEHAND = { "INVTYPE_WEAPON", 2, 7 },
      TWOHAND = { "INVTYPE_2HWEAPON", 2, 8 }, SHIELD = { "INVTYPE_SHIELD", 4, 6 },
    }
    local function world(money, pieces, worn)
      local w = { items = {}, stats = {}, usable = {}, worn = {}, kept = {}, speedOf = {}, scores = {}, level = 20,
        class = "WARRIOR", money = money, calls = { usable = 0, speed = 0 }, gear = { v = 2, at = 100, items = {} } }
      for id, p in pairs(pieces) do
        local k = KIND[p[1]]
        w.items[id] = { loc = k[1], class = k[2], sub = k[3], minLevel = p.level, loading = p.loading }
        w.stats[id] = not p.noStats and { ITEM_MOD_STRENGTH_SHORT = p[2] } or nil
        w.scores[id] = p[2]
        if p[3] then w.gear.items[id] = p[3] .. ":0:0:0" end
      end
      for slot, id in pairs(worn or {}) do w.worn[slot] = "item:" .. id end
      return w
    end
    local function overview(w, bags, opts)
      local e = H.New(driverOf(w))
      if bags then e:SetBags(bags) end
      e:Sync(w.gear, W, false, opts or {})
      settle(e)
      return e:Overview(), e
    end
    local function slotOf(ov, key)
      for _, s in ipairs(ov.slots) do
        if s.group == key or s.slot == key then return s end
      end
    end

    it("offers each slot the set's piece or the one the budget buys alone, and adds up the set", function()
      local w = world(1000, {
        [901] = { "HEAD", 2 }, [101] = { "HEAD", 10, 600 }, [102] = { "HEAD", 6, 300 },
        [902] = { "CHEST", 2 }, [201] = { "CHEST", 10, 600 }, [202] = { "CHEST", 5, 300 },
      }, { [1] = 901, [5] = 902 })
      local ov, e = overview(w)
      assert.equal(1000, ov.budget)
      assert.equal(1000, ov.money)
      assert.equal(100, ov.share)
      -- 102 and 201 gain 12 for 900: more than 101 and 202 (11), or either strongest alone (8).
      local head, chest = slotOf(ov, "HEAD"), slotOf(ov, "CHEST")
      assert.same({ itemID = 102, itemString = head.offer.itemString, link = head.offer.link, version = "0", price = 300,
        twoHand = false, gain = 4, worth = 2, gainPct = 200, perGold = 4 * 10000 / 300,
        diffs = { ITEM_MOD_STRENGTH_SHORT = 4 }, why = "set", strongest = false }, head.offer)
      assert.equal(1, head.slot)
      assert.equal("item:901", head.worn)
      assert.equal(2, head.wornWorth)
      assert.is_nil(head.reason)
      assert.equal(201, chest.offer.itemID)
      assert.equal("set", chest.offer.why)
      assert.is_true(chest.offer.strongest)
      assert.same({ cost = 900, gain = 12, count = 2, left = 100 }, ov.set)
      local r = e:Result()
      assert.equal(r.set.cost, ov.set.cost)
      assert.equal(r.set.gain, ov.set.gain)
      assert.equal(r.set.left, ov.set.left)
      -- Every slot in GROUPS order, then the four not compared.
      local order = {}
      for _, s in ipairs(ov.slots) do order[#order + 1] = s.group or s.slot end
      assert.same({ "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
        "FINGER1", "FINGER2", "MAINHAND", "OFFHAND", "RANGED", 4, 13, 14, 19 }, order)
      for _, slot in ipairs({ 4, 13, 14, 19 }) do assert.equal("not_compared", slotOf(ov, slot).reason) end
      assert.equal("INVTYPE_TRINKET", slotOf(ov, 13).labelKey)
      assert.equal("none", slotOf(ov, "NECK").reason)                -- nothing listed beats what is worn
      assert.equal(0, ov.loading)
      assert.equal(4, ov.items)                                       -- the items the scan lists
    end)

    it("offers what the budget buys alone where the set spent it elsewhere, within the share", function()
      local w = world(1000, {
        [901] = { "HEAD", 2 }, [101] = { "HEAD", 20, 900 }, [902] = { "CHEST", 2 }, [201] = { "CHEST", 6, 300 },
      }, { [1] = 901, [5] = 902 })
      local ov = overview(w)
      assert.equal("set", slotOf(ov, "HEAD").offer.why)
      local chest = slotOf(ov, "CHEST").offer
      assert.equal(201, chest.itemID)
      assert.equal("budget", chest.why)
      assert.is_true(chest.strongest)
      assert.same({ cost = 900, gain = 18, count = 1, left = 100 }, ov.set)
      -- Half the gold: 500 to spend, the head over it.
      ov = overview(w, nil, { share = 50 })
      assert.equal(500, ov.budget)
      assert.equal(50, ov.share)
      assert.same({ reason = "over_budget", cheapest = 900 }, { reason = slotOf(ov, "HEAD").reason,
        cheapest = slotOf(ov, "HEAD").cheapest })
      assert.equal("set", slotOf(ov, "CHEST").offer.why)
      assert.same({ cost = 300, gain = 4, count = 1, left = 200 }, ov.set)
    end)

    it("says over_budget with the cheapest price, and needs_level with the lowest level", function()
      local w = world(1000, {
        [908] = { "FEET", 2 }, [801] = { "FEET", 9, 5000 }, [802] = { "FEET", 7, 3000 },
        [910] = { "HANDS", 2 }, [1001] = { "HANDS", 9, 100, level = 22 }, [1002] = { "HANDS", 6, 100, level = 21 },
      }, { [8] = 908, [10] = 910 })
      local ov = overview(w)
      local feet, hands = slotOf(ov, "FEET"), slotOf(ov, "HANDS")
      assert.is_nil(feet.offer)
      assert.equal("over_budget", feet.reason)
      assert.equal(3000, feet.cheapest)
      -- The cheapest of them, as an offer the window can list: dearer than the budget.
      assert.same({ itemID = 802, price = 3000, why = "over", gain = 5, strongest = false },
        { itemID = feet.dearer.itemID, price = feet.dearer.price, why = feet.dearer.why, gain = feet.dearer.gain,
          strongest = feet.dearer.strongest })
      assert.is_nil(hands.offer)
      assert.equal("needs_level", hands.reason)
      assert.equal(21, hands.level)
      -- No money read: no budget, no set, every price in reach.
      w.money = nil
      ov = overview(w)
      assert.is_nil(ov.budget)
      assert.is_nil(ov.set)
      assert.equal(801, slotOf(ov, "FEET").offer.itemID)
      assert.equal("budget", slotOf(ov, "FEET").offer.why)
    end)

    it("says in_bags for a piece in the bags that gains as much, and leaves the bags out of the build", function()
      local w = world(1000, {
        [909] = { "WRIST", 2 }, [1101] = { "WRIST", 5, 100 }, [1199] = { "WRIST", 8 },
        [901] = { "HEAD", 2 }, [101] = { "HEAD", 9, 100 }, [199] = { "HEAD", 4 },
        [1198] = { "WRIST", 30, nil, level = 25 },                 -- in the bags, not wearable yet
        [1197] = { "WRIST", 40, nil, loading = true },             -- in the bags, not answered yet
      }, { [9] = 909, [1] = 901 })
      local bags = { "|Hitem:1199|h[Bracers]|h", "|Hitem:199|h[Cap]|h", "|Hitem:1198|h[Later]|h", "|Hitem:1197|h[?]|h" }
      local ov, e = overview(w, bags)
      local wrist = slotOf(ov, "WRIST")
      assert.is_nil(wrist.offer)
      assert.equal("in_bags", wrist.reason)
      assert.same({ link = "|Hitem:1199|h[Bracers]|h", itemID = 1199, gain = 6, gainPct = 300,
        diffs = { ITEM_MOD_STRENGTH_SHORT = 6 } }, wrist.bag)
      -- The head's bag piece gains less than the auction house's: the offer stands.
      assert.equal(101, slotOf(ov, "HEAD").offer.itemID)
      -- The set bought both: the wrist's piece is not shown, nor counted.
      assert.equal(200, e:Result().set.cost)
      assert.same({ cost = 100, gain = 7, count = 1, left = 900 }, ov.set)
      -- The build is a fresh Build's, the bag piece still loading counts nowhere in it.
      assert.same(fresh(w, W, false, {}), e:Result())
      assert.equal(0, e:Result().loading)
      -- It answers: weighed again, and it leads.
      w.items[1197].loading = nil
      assert.is_true(e:OnItemInfo(1197))
      settle(e, 3)
      assert.equal(1197, slotOf(e:Overview(), "WRIST").bag.itemID)
      -- Other bags: weighed again; the same bags: nothing to do.
      assert.is_false(e:SetBags(bags))
      assert.is_true(e:Advance(3))
      assert.is_true(e:SetBags({}))
      settle(e, 3)
      assert.equal(1101, slotOf(e:Overview(), "WRIST").offer.itemID)
    end)

    it("weighs a two-hander in the bags against both hands, and a one-hander in either", function()
      local w = world(1000, {
        [990] = { "ONEHAND", 4 }, [991] = { "SHIELD", 3 }, [1399] = { "TWOHAND", 9 }, [1398] = { "ONEHAND", 6 },
      }, { [16] = 990, [17] = 991 })
      local ov = overview(w, { "item:1399" })
      assert.same({ link = "item:1399", itemID = 1399, gain = 2, gainPct = 100 * 2 / 7,
        diffs = { ITEM_MOD_STRENGTH_SHORT = 2 } }, slotOf(ov, "MAINHAND").bag)
      ov = overview(w, { "item:1398" })
      assert.equal(2, slotOf(ov, "MAINHAND").bag.gain)
      assert.equal(3, slotOf(ov, "OFFHAND").bag.gain)
    end)

    it("says two_hand for the off hand under a two-hander, and keeps a pair's slots apart", function()
      local w = world(1000, {
        [990] = { "ONEHAND", 2 }, [1301] = { "TWOHAND", 30, 400 }, [1302] = { "SHIELD", 5, 100 },
        [911] = { "RING", 2 }, [912] = { "RING", 2 }, [1401] = { "RING", 9, 300 },
      }, { [16] = 990, [11] = 911, [12] = 912 })
      local ov = overview(w)
      local main, off = slotOf(ov, "MAINHAND"), slotOf(ov, "OFFHAND")
      assert.equal(1301, main.offer.itemID)
      assert.is_true(main.offer.twoHand)
      assert.equal("set", main.offer.why)
      assert.equal(28, main.offer.gain)
      assert.is_nil(off.offer)
      assert.equal("two_hand", off.reason)
      assert.equal(main.offer.link, off.with)
      -- One ring on the market: the set puts it on the first finger, and the second is not offered it.
      assert.equal(1401, slotOf(ov, "FINGER1").offer.itemID)
      assert.is_nil(slotOf(ov, "FINGER2").offer)
      assert.equal("none", slotOf(ov, "FINGER2").reason)
      -- A two-hander worn and no offer for the main hand: the off hand says so too.
      w = world(1000, { [1301] = { "TWOHAND", 30 }, [1302] = { "SHIELD", 5, 100 } }, { [16] = 1301 })
      ov = overview(w)
      assert.equal("none", slotOf(ov, "MAINHAND").reason)
      assert.equal("two_hand", slotOf(ov, "OFFHAND").reason)
      assert.equal("item:1301", slotOf(ov, "OFFHAND").with)
    end)

    it("says loading for a slot not weighed yet, one whose worn piece has not answered, and items still loading", function()
      local w = world(1000, {
        [903] = { "SHOULDER", 2, noStats = true }, [301] = { "SHOULDER", 9, 100 },
        [1201] = { "BACK", 9, 100, loading = true },
        [901] = { "HEAD", 2 }, [101] = { "HEAD", 9, 100 },
      }, { [3] = 903, [1] = 901 })
      local e = H.New(driverOf(w))
      e:Sync(w.gear, W, false, {})
      for _, s in ipairs(e:Overview().slots) do
        if s.group then assert.equal("loading", s.reason, s.group) end
      end
      settle(e)
      local ov = e:Overview()
      assert.equal("loading", slotOf(ov, "SHOULDER").reason)       -- the shoulders worn have no stats yet
      assert.equal("loading", slotOf(ov, "BACK").reason)           -- the cloak listed has not answered
      assert.equal(101, slotOf(ov, "HEAD").offer.itemID)
      assert.equal(2, ov.loading)
    end)

    it("offers no piece that adds no DPS when the DPS model weighs, not even in the set, and does on points", function()
      -- A bare cap worn; the strongest cap, a cheaper one, and a cheaper Stamina cap still (owner,
      -- 06.12: a rogue was offered a Stamina and Arcane Resistance ring at 0.0 DPS).
      local function choices(model, money)
        local w = world(money or 1000, { [901] = { "HEAD", 0 }, [101] = { "HEAD", 10, 600 },
          [102] = { "HEAD", 6, 300 }, [103] = { "HEAD", 0, 100 } }, { [1] = 901 })
        w.stats[103], w.scores[103] = { ITEM_MOD_STAMINA_SHORT = 10 }, 5
        local e = H.New(driverOf(w))
        e:Sync(w.gear, model and U.WeightsFor({}, "WARRIOR", model) or W, false, { model = model })
        settle(e)
        for _, s in ipairs(e:Result().slots) do
          if s.group == "HEAD" then
            local ids = { s.best.itemID }
            for _, c in ipairs(s.alts) do ids[#ids + 1] = c.itemID end
            return ids, e
          end
        end
      end
      assert.same({ 101, 102, 103 }, (choices(nil)))
      local m = U.DpsModel("WARRIOR", { ap = 200, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 },
        rapPer = { AGI = 1 }, critPer = { AGI = 0.0004 } }, { MAINHAND = { dps = 10, speed = 3.3 } })
      local ids, e = choices(m)
      assert.same({ 101, 102 }, ids)
      -- Still an upgrade by its Stamina: weighed, only not offered.
      local found
      for _, list in pairs(e.us) do
        for _, c in pairs(list.cands and list.cands.HEAD or {}) do
          if c.itemID == 103 then found = c end
        end
      end
      assert.truthy(found)
      assert.is_true(found.gain > 0)
      assert.equal("0.0", (U.DpsFigure(found.dps)))
      -- Gold for the Stamina cap alone: the set buys it on points, by the DPS model nothing.
      local _, poor = choices(nil, 150)
      assert.equal(103, poor:Result().set.picks.HEAD.itemID)
      local _, poorDps = choices(m, 150)
      assert.is_nil(poorDps:Result().set.picks.HEAD)
      assert.equal("over_budget", slotOf(poorDps:Overview(), "HEAD").reason)   -- the DPS caps cost more
    end)

    it("measures the gain by the DPS model's worth, and by Forever Leveling BiS's score", function()
      local w = world(1000, { [901] = { "HEAD", 2 }, [101] = { "HEAD", 10, 600 } }, { [1] = 901 })
      -- The model: what the worn cap adds to the character's DPS over the slot empty, on the gain's
      -- scale, as the bench itself says it.
      local m = U.DpsModel("WARRIOR", { ap = 200, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 },
        rapPer = { AGI = 1 }, critPer = { AGI = 0.0004 } }, { MAINHAND = { dps = 10, speed = 3.3 } })
      local weights = U.WeightsFor({}, "WARRIOR", m)
      local e = H.New(driverOf(w))
      e:Sync(w.gear, weights, false, { model = m })
      settle(e)
      local cap = slotOf(e:Overview(), "HEAD")
      local bench = U.Bench(driverOf(w), weights, "WARRIOR", 20, nil, nil, {}, m, false)
      local worth = bench.worth(bench.base("HEAD", "INVTYPE_HEAD"))
      assert.is_true(worth > 0)
      assert.near(worth, cap.wornWorth, 1e-9)
      assert.near(worth, cap.offer.worth, 1e-9)
      assert.near(100 * cap.offer.gain / worth, cap.offer.gainPct, 1e-9)
      assert.is_true(cap.offer.dps > 0)
      -- Forever Leveling BiS: its score of the cap worn.
      w.scores[901], w.scores[101] = 40, 50
      local head = slotOf(overview(w, nil, { flb = true, flbKey = 1 }), "HEAD")
      assert.equal(40, head.wornWorth)
      assert.equal(10, head.offer.gain)
      assert.equal(25, head.offer.gainPct)
    end)

    it("answers nothing but its state without a scan or weights", function()
      local e = H.New(driverOf(world(1000, {})))
      assert.is_true(e:Overview().noScan)
      e:Sync(nil, W, false, {})
      assert.is_true(e:Overview().noScan)
      e:Sync(world(1000, {}).gear, {}, false, {})
      assert.is_true(e:Overview().noWeights)
    end)
  end)
end)
