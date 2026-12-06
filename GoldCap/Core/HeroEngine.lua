-- GoldCap/Core/HeroEngine.lua: the engine that builds HERO's upgrades. WoW: Forever only
-- (GoldCap_Camelot.toc).
--
-- One engine holds what it weighed: the scan's index (Core/HeroIndex.lua), per unit (a slot group,
-- or both hands, or both fingers) the scored candidates and each group's picks, and the set. The
-- rules, the bench and the math stay in Core/ForeverUpgrades.lua; GC.ForeverUpgrades.Build is a new
-- engine run to the end.
--
--   local e = GC.HeroEngine.New(driver, { clock = fn|nil, keepUnsureS = 10 })
--   e:Sync(gear, weights, skipUsable, opts)   -- what to weigh, as Build's arguments
--   e:Advance(budgetMs)                       -- nil: to the end; true once no work is left
--   e:Result()                                -- Build's answer
--
-- A unit's lots share item strings, and no other unit's do, so a unit weighed alone reads what a
-- whole build reads for it: the tooltip checks per slot and the frontier's, in the same order.
local _, GC = ...

GC.HeroEngine = GC.HeroEngine or {}
local H = GC.HeroEngine

GC.HeroProf = GC.HeroProf or { on = false }
local Prof = GC.HeroProf

local Engine = {}
Engine.__index = Engine

-- The units in GROUPS order, each { key, groups }: made on first use, as ForeverUpgrades.lua must
-- have loaded first.
local UNITS
local function units()
  if not UNITS then
    UNITS = {}
    local byKey = {}
    for _, g in ipairs(GC.ForeverUpgrades.GROUPS) do
      local key = GC.HeroIndex.UnitOf(g.key)
      if not byKey[key] then
        byKey[key] = { key = key, groups = {} }
        UNITS[#UNITS + 1] = byKey[key]
      end
      table.insert(byKey[key].groups, g)
    end
  end
  return UNITS
end

local function copy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = v end
  return out
end

-- Every order here ends on the item string, so two builds over the same answers show the same
-- (the 0.28.1 rows came and went while the client's cache answered part of the lots).
local function byGain(a, b)
  if a.gain ~= b.gain then return a.gain > b.gain end
  if a.unit ~= b.unit then return a.unit < b.unit end
  return a.itemString < b.itemString
end

function H.New(driver, opts)
  opts = type(opts) == "table" and opts or {}
  local e = setmetatable({ driver = driver, clock = opts.clock, keepUnsureS = opts.keepUnsureS or 10, us = {} }, Engine)
  -- The loading sink the bench writes to: the unit being weighed takes what it says.
  e.sink = setmetatable({}, { __newindex = function(_, id) if e.sinkTo then e.sinkTo[id] = true end end })
  e.spd = { speeds = {}, asked = {}, reads = 0, wanted = {} }
  return e
end

-- What to weigh: Build's arguments. Reads the character (level, class, gold) from the driver.
function Engine:Sync(gear, weights, skipUsable, opts)
  local d = self.driver
  local o = type(opts) == "table" and opts or {}
  local ctx = { gear = gear, weights = weights, skipUsable = skipUsable and true or false }
  if type(weights) ~= "table" or next(weights) == nil then
    ctx.noWeights = true
  elseif type(gear) ~= "table" or type(gear.items) ~= "table" then
    ctx.noScan = true
  else
    local C = GC.ForeverUpgrades.C
    ctx.style, ctx.share = o.style, o.share
    -- opts.flb: weighed by Forever Leveling BiS's scores (newBench), never with the DPS model.
    ctx.flb = o.flb == true and type(d.score) == "function"
    ctx.model = not ctx.flb and o.model or nil
    ctx.level = tonumber(d.level()) or 1
    ctx.class = d.classFile()
    -- The gold the character carries: a piece dearer than that is still shown, marked overGold.
    -- nil (a driver with no money read) marks none.
    ctx.money = type(d.money) == "function" and tonumber(d.money()) or nil
    -- A weapon's speed, only where it changes the score: the main hand of a class with an
    -- ABILITY_EVERY, under weights that count DPS. Never on the count-only path.
    ctx.readSpeed = not ctx.skipUsable and not ctx.flb and C.ABILITY_EVERY[ctx.class] ~= nil
      and type(d.speed) == "function" and type(weights.DPS) == "number" and weights.DPS ~= 0
  end
  self.ctx = ctx
  self:dirtyAll()
end

function Engine:dirtyAll()
  self.bench = nil
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key] or {}
    self.us[unit.key] = us
    us.dirty, us.pick = true, true
  end
  self.setDirty = true
  self.out = nil
end

-- A weapon's speed (Build's speedOfItem). Per item, never per version: a random suffix changes a
-- weapon's stats and damage, not its speed. driver.speed(itemID, false) is what the driver already
-- knows, never a tooltip read; (itemID, true) reads one when it knows none. read: this caller needs
-- the speed, and may spend one of the main hand's SPEED_READS on it, once per item; an item past
-- them scores at the worn main hand's speed this pass and counts in speedPending.
function Engine:speedOf(itemID, read)
  if not (self.ctx.readSpeed and itemID) then return nil end
  local sp, d = self.spd, self.driver
  if sp.speeds[itemID] == nil then
    local v = d.speed(itemID, false)
    sp.speeds[itemID] = type(v) == "number" and v > 0 and v or false
  end
  if read then
    sp.wanted[itemID] = true
    if sp.speeds[itemID] == false and not sp.asked[itemID] and sp.reads < GC.ForeverUpgrades.C.SPEED_READS then
      sp.asked[itemID], sp.reads = true, sp.reads + 1
      local v = d.speed(itemID, true)
      if type(v) == "number" and v > 0 then sp.speeds[itemID] = v end
    end
  end
  return sp.speeds[itemID] or nil
end

-- What the character wears and what each candidate replaces (newBench), once per pass. The worn
-- main hand's speed comes first among the main hand's reads: every main-hand candidate is weighed
-- against it.
function Engine:benchOf()
  if not self.bench then
    local ctx = self.ctx
    self.bench = GC.ForeverUpgrades.Bench(self.driver, ctx.weights, ctx.class, ctx.level, ctx.style,
      function(id) return self:speedOf(id, true) end, self.sink, ctx.model, ctx.flb)
  end
  return self.bench
end

-- A candidate for `e` in `group` at `speed` (Build's consider): one that beats what it replaces
-- goes in the unit's group, one whose worn piece has not answered waits.
function Engine:consider(us, rec, e, group, speed)
  local bench, ctx = self.bench, self.ctx
  us.touched[group] = true
  local b = bench.base(group, e.equipLoc)
  if not b then
    rec.wait = rec.wait or {}
    rec.wait[group] = true
    us.waitN[group] = (us.waitN[group] or 0) + 1
    return
  end
  local score, parts, raw = bench.over(e.stats, group, e.equipLoc, speed, b, e.str, e.id)
  if score == nil then return end
  local gain = bench.beats(score, b, raw)
  if gain then
    local c = { group = group, itemID = e.id, itemString = e.str, link = e.link or e.str, unit = e.lot.unit,
      gain = gain, diffs = GC.ForeverUpgrades.Diff(parts, b.parts),
      later = e.minLevel > ctx.level and e.minLevel or nil, version = e.lot.bonus,
      twoHand = e.equipLoc == "INVTYPE_2HWEAPON", dps = bench.dps(e.stats, group, e.equipLoc, speed, b),
      known = rec.known }
    rec.cand = rec.cand or {}
    rec.cand[group] = c
    us.cands[group][e] = c
  end
end

-- One lot of the unit (Build's walk): whether the character wants its kind in each of its groups,
-- its level and stats as the client answers them (kept on the entry once answered), then a
-- candidate in each group. Main-hand lots wait in mainLots while speeds count.
function Engine:weigh(us, e, mainLots)
  local bench, ctx, d = self.bench, self.ctx, self.driver
  local first = e.first and bench.wanted(e.first, e.equipLoc, e.classID, e.subclassID) and e.first or nil
  local second = e.second and bench.wanted(e.second, e.equipLoc, e.classID, e.subclassID) and e.second or nil
  if not (first or second) then return end
  local rec = {}
  us.recs[e] = rec
  if e.minLevel == nil then
    local minLevel, link = d.info(e.str)
    if minLevel ~= nil then e.minLevel, e.link = minLevel, link end
  end
  if e.minLevel == nil then
    rec.load = true
  elseif e.minLevel <= ctx.level + GC.ForeverUpgrades.C.LEVEL_AHEAD then
    local allowed = GC.ForeverUpgrades.ClassAllows(ctx.class, e.classID, e.subclassID, math.max(ctx.level, e.minLevel))
    if allowed ~= false then
      if e.stats == nil then e.stats = d.stats(e.str) end
      if e.stats == nil then
        rec.load = true
      else
        rec.known = allowed == true
        if first == "MAINHAND" and mainLots then
          mainLots[#mainLots + 1] = e
        elseif first then
          self:consider(us, rec, e, first)
        end
        if second then self:consider(us, rec, e, second) end
      end
    end
  end
  if rec.load then us.loadN[e.id] = (us.loadN[e.id] or 0) + 1 end
end

-- Weighs every lot of a unit again, from the index.
function Engine:score(unit)
  local us, bench, idx = self.us[unit.key], self:benchOf(), self.idx
  us.recs, us.cands, us.loadN, us.waitN, us.sinkLoad, us.touched = {}, {}, {}, {}, {}, {}
  us.worn = us.worn or {}
  for _, g in ipairs(unit.groups) do us.cands[g.key] = {} end
  self.sinkTo = us.sinkLoad
  local s0, w0, u0 = bench.scored, bench.waited, bench.unscored
  local mainLots = unit.key == "MAINHAND" and self.ctx.readSpeed and {} or nil
  if mainLots then self.spd = { speeds = {}, asked = {}, reads = 0, wanted = {} } end
  for _, e in ipairs(idx.units[unit.key] or {}) do self:weigh(us, e, mainLots) end

  -- The main hand's speeds, strongest item first: each item's strongest version, weighed at the
  -- worn main hand's speed against what it replaces, ties on the itemID, so the picks that matter
  -- settle in the first passes. A piece with no DPS has no use for its speed. Then every main-hand
  -- lot, with the speed now known or none.
  if mainLots and #mainLots > 0 then
    local gainOf, order = {}, {}
    for _, e in ipairs(mainLots) do
      if GC.ForeverUpgrades.HasDps(e.stats) and not self:speedOf(e.id) then
        local b = bench.base("MAINHAND", e.equipLoc)
        local g = b and select(3, bench.over(e.stats, "MAINHAND", e.equipLoc, nil, b)) or -math.huge
        if gainOf[e.id] == nil then order[#order + 1] = e.id end
        if gainOf[e.id] == nil or g > gainOf[e.id] then gainOf[e.id] = g end
      end
    end
    table.sort(order, function(a, b)
      if gainOf[a] ~= gainOf[b] then return gainOf[a] > gainOf[b] end
      return a < b
    end)
    for _, id in ipairs(order) do self:speedOf(id, true) end
    for _, e in ipairs(mainLots) do self:consider(us, us.recs[e], e, "MAINHAND", self:speedOf(e.id)) end
  end
  if mainLots then
    -- The main-hand items still without a speed, weighed at the worn one's: a later pass reads the
    -- next SPEED_READS of them.
    us.speedPending = 0
    for id in pairs(self.spd.wanted) do
      if not self.spd.speeds[id] then us.speedPending = us.speedPending + 1 end
    end
  else
    us.speedPending = nil
  end
  -- Forever Leveling BiS's answers in this unit (its worn pieces included: no other unit reads them).
  us.flb = { bench.scored - s0, bench.waited - w0, bench.unscored - u0 }
  self.sinkTo = nil
  -- The piece each weighed group is weighed against: read already, never again.
  local slotOf = GC.ForeverUpgrades.SLOT_OF
  for g in pairs(us.touched) do
    local w = bench.wornAt(slotOf[g])
    us.worn[g] = w and w.link or nil
  end
  us.dirty, us.pick = false, true
end

-- Usable, per item string and unit: one sword is the same piece in either hand. known: the class
-- armour/weapon table said yes. usable: true only on that "yes" (skipUsable) or a tooltip check
-- that agrees (or cannot tell, deferring to known).
function Engine:usable(us, c)
  if self.ctx.skipUsable then return c.known == true end
  local s = c.itemString
  if us.usable[s] == nil then
    local u = self.driver.usable(s)
    if u == nil then us.unsure = true end
    us.usable[s] = u == true or (u == nil and c.known == true)
  end
  return us.usable[s]
end

-- The strongest usable piece of a list sorted byGain: up to TOOLTIP_CHECKS looked at, strongest
-- first. skipUsable: no tooltip call to cap, so every candidate may be looked at.
function Engine:strongest(us, list)
  local checks, skip = 0, self.ctx.skipUsable
  for _, c in ipairs(list) do
    if not skip and checks >= GC.ForeverUpgrades.C.TOOLTIP_CHECKS then break end
    checks = checks + 1
    if self:usable(us, c) then return c end
  end
  return nil
end

-- Each group's strongest piece: usable now, over the gold carried or not. M4 (final review): a
-- level-ahead piece gets the same tooltip check a usable-now one does, not the class table alone.
function Engine:pick(unit)
  local us = self.us[unit.key]
  us.usable, us.unsure, us.picked = {}, false, {}
  for _, g in ipairs(unit.groups) do
    local now, later = {}, {}
    for _, c in pairs(us.cands[g.key]) do
      if c.later then later[#later + 1] = c else now[#now + 1] = c end
    end
    table.sort(now, byGain)
    table.sort(later, byGain)
    local best = self:strongest(us, now) or self:strongest(us, later)
    if best then us.picked[g.key] = { now = now, later = later, best = best } end
  end
  us.after1, us.after2 = copy(us.usable), nil
  us.pick, us.opts, us.alts = false, true, true
end

-- The set's choices per group, walked strongest first like the other choices: the affordable
-- usable-now pieces on its price frontier, each at or under the budget and cheaper than every
-- stronger one kept. A pair's groups (PAIR_OF) keep one more: a piece only one stronger, cheaper
-- piece beats, since that one may be in the other slot. A two-hander walks a frontier of its own:
-- it never pairs with an off hand. FRONTIER_CHECKS reads per group, a budget of its own.
function Engine:options(unit, budget)
  local us, C, pairOf = self.us[unit.key], GC.ForeverUpgrades.C, GC.ForeverUpgrades.PAIR_OF
  us.usable, us.options = copy(us.after1), {}
  for _, g in ipairs(unit.groups) do
    local p = us.picked[g.key]
    if p then
      local hands = pairOf[g.key] ~= nil
      local list, reads, low = {}, 0, { one = { math.huge, math.huge }, two = { math.huge, math.huge } }
      for _, c in ipairs(p.now) do
        local t = low[c.twoHand and "two" or "one"]
        local room = (hands and not c.twoHand) and t[2] or t[1]
        if c.unit <= budget and c.unit < room then
          if us.usable[c.itemString] == nil then
            if reads >= C.FRONTIER_CHECKS then break end
            reads = reads + 1
          end
          if self:usable(us, c) then
            list[#list + 1] = c
            if c.unit < t[1] then t[1], t[2] = c.unit, t[1] else t[2] = c.unit end
          end
        end
      end
      us.options[g.key] = list
    end
  end
  us.after2 = copy(us.usable)
  us.opts, us.alts = false, true
end

-- The other choices beside each strongest piece, in this order, at most ALTS, never the strongest
-- itself and never one item string twice:
--   1. the set's piece for the group, when it is not the strongest;
--   2. the strongest usable piece a level or two ahead that beats it, when it is usable now;
--   3. cheaper usable-now pieces, strongest first, each at most ALT_PRICE_STEP of the price of the
--      one shown before it (the first, of the strongest's). Walking strongest first, a piece the
--      step lets through is cheaper than every stronger one shown, so each is on the price
--      frontier: nothing cheaper and as strong is usable. One the tooltip refuses moves nothing,
--      and those behind it stay in reach; the set's piece, met again here, moves the step as if
--      shown. Only a read costs one of FRONTIER_CHECKS, and a piece over the step is never read.
--   4. when that frontier finds nothing (the strongest is also the cheapest), the next strongest
--      usable-now items whatever they cost, one version of each and none already shown, so a
--      slot with thirty pieces never shows one. Their reads share the frontier's FRONTIER_CHECKS.
function Engine:alts(unit)
  local us, C, skip = self.us[unit.key], GC.ForeverUpgrades.C, self.ctx.skipUsable
  local setPick = self.set and self.set.picks or {}
  us.usable, us.slots = copy(us.after2 or us.after1), {}
  for _, g in ipairs(unit.groups) do
    local p = us.picked[g.key]
    if p then
      local best, alts, listed = p.best, {}, { [p.best.itemString] = true }
      local function add(c)
        if c and #alts < C.ALTS and not listed[c.itemString] then
          listed[c.itemString] = true
          alts[#alts + 1] = c
        end
      end
      add(setPick[g.key])
      if not best.later then
        local stronger = {}
        for _, c in ipairs(p.later) do
          if c.gain > best.gain then stronger[#stronger + 1] = c end
        end
        add(self:strongest(us, stronger))
      end
      local limit, reads, found = C.ALT_PRICE_STEP * best.unit, 0, false
      for _, c in ipairs(p.now) do
        if #alts >= C.ALTS then break end
        if c.unit <= limit then
          if not skip and us.usable[c.itemString] == nil then
            if reads >= C.FRONTIER_CHECKS then break end
            reads = reads + 1
          end
          if self:usable(us, c) then
            add(c)
            limit, found = C.ALT_PRICE_STEP * c.unit, true
          end
        end
      end
      if not found then
        local items = {}
        for _, c in ipairs(alts) do items[c.itemID] = true end
        items[best.itemID] = true
        for _, c in ipairs(p.now) do
          if #alts >= C.ALTS then break end
          if not items[c.itemID] then
            if not skip and us.usable[c.itemString] == nil then
              if reads >= C.FRONTIER_CHECKS then break end
              reads = reads + 1
            end
            if self:usable(us, c) then
              items[c.itemID] = true
              add(c)
            end
          end
        end
      end
      us.slots[g.key] = { group = g.key, labelKey = g.labelKey, best = best, alts = alts, worn = us.worn[g.key],
        invSlot = GC.ForeverUpgrades.SLOT_OF[g.key] }
    end
  end
  us.alts = false
end

-- Runs the work there is: nil budgetMs runs it to the end. True once no work is left.
function Engine:Advance(budgetMs) -- luacheck: ignore 212
  local ctx = self.ctx
  if not ctx or ctx.noWeights or ctx.noScan then return true end
  if not (self.idx and self.idx:For(ctx.gear)) then
    self.idx = GC.HeroIndex.New(ctx.gear, self.driver)
    self:dirtyAll()
  end
  if Prof.on then
    Prof.Count("build")
    Prof.Push("walk")
  end
  self.idx:Step(nil)
  if Prof.on then
    Prof.Pop()
    Prof.Push("score")
  end
  for _, unit in ipairs(units()) do
    if self.us[unit.key].dirty then self:score(unit) end
  end
  if Prof.on then
    Prof.Pop()
    Prof.Push("select")
  end
  for _, unit in ipairs(units()) do
    if self.us[unit.key].pick then self:pick(unit) end
  end
  -- The set spends at most the share of the gold the player chose (opts.share, Budget); its walk
  -- keeps to it too, so its FRONTIER_CHECKS reads go to pieces the set can take. Not on the
  -- count-only path.
  local budget = GC.ForeverUpgrades.Budget(ctx.money, ctx.share)
  if budget ~= nil and not ctx.skipUsable then
    local options = {}
    for _, unit in ipairs(units()) do
      local us = self.us[unit.key]
      if us.opts or self.setDirty then self:options(unit, budget) end
      for k, list in pairs(us.options) do options[k] = list end
    end
    if Prof.on then Prof.Push("set") end
    self.set = GC.ForeverUpgrades.BestSet(options, budget)
    if Prof.on then Prof.Pop() end
  else
    self.set = nil
  end
  self.setDirty = false
  for _, unit in ipairs(units()) do self:alts(unit) end
  if Prof.on then Prof.Pop() end
  self:publish()
  self.bench = nil
  return true
end

-- Build's answer from what each unit holds: overGold and inSet read the gold and the set now.
function Engine:publish()
  local ctx = self.ctx
  local out = { slots = {}, loading = 0 }
  self.out = out
  if ctx.noWeights then out.noWeights = true; return end
  if ctx.noScan then out.noScan = true; return end
  if type(ctx.gear.v) == "number" and ctx.gear.v < 2 then out.stale = true end
  local money, setPick = ctx.money, self.set and self.set.picks or {}
  local shown = {}
  local function pub(c)
    if not shown[c] then
      shown[c] = { group = c.group, itemID = c.itemID, itemString = c.itemString, link = c.link, unit = c.unit,
        gain = c.gain, diffs = c.diffs, later = c.later, overGold = money ~= nil and money < c.unit,
        inSet = setPick[c.group] == c, version = c.version, twoHand = c.twoHand, dps = c.dps }
    end
    return shown[c]
  end
  local loading, waiting, flb = {}, {}, { 0, 0, 0 }
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key]
    for _, g in ipairs(unit.groups) do
      local s = us.slots and us.slots[g.key]
      if s then
        local alts = {}
        for i, c in ipairs(s.alts) do alts[i] = pub(c) end
        out.slots[#out.slots + 1] = { group = s.group, labelKey = s.labelKey, best = pub(s.best), alts = alts,
          worn = s.worn, invSlot = s.invSlot }
      end
      if us.waitN and (us.waitN[g.key] or 0) > 0 then waiting[g.key] = true end
    end
    for id, n in pairs(us.loadN or {}) do
      if n > 0 then loading[id] = true end
    end
    for id in pairs(us.sinkLoad or {}) do loading[id] = true end
    if us.flb then
      for i = 1, 3 do flb[i] = flb[i] + us.flb[i] end
    end
    if us.speedPending and us.speedPending > 0 then out.speedPending = us.speedPending end
  end
  if self.set then
    local set = copy(self.set)
    set.picks, set.list = {}, {}
    for k, c in pairs(self.set.picks) do set.picks[k] = pub(c) end
    for i, c in ipairs(self.set.list) do set.list[i] = pub(c) end
    out.set = set
  end
  local asked, C = 0, GC.ForeverUpgrades.C
  for id in pairs(loading) do
    out.loading = out.loading + 1
    if asked < C.REQUEST_PER_BUILD then
      asked = asked + 1
      self.driver.requestLoad(id)
    end
  end
  if Prof.on then Prof.Count("request", asked) end
  if not self.idx:Done() then out.loading = out.loading + self.idx:Left() end
  -- M1 (final review): the exact ids still loading, so a caller can tell an item it was not waiting
  -- for from one that might resolve something.
  out.loadingIds = loading
  if next(waiting) ~= nil then out.waiting = waiting end
  -- Forever Leveling BiS cannot score at all: not one answer a score, none still loading.
  if ctx.flb and flb[3] > 0 and flb[1] == 0 and flb[2] == 0 then out.flbFailed = true end
end

-- Build's answer as of the last work done.
function Engine:Result()
  if not self.out then
    if not self.ctx then return { slots = {}, loading = 0 } end
    if self.ctx.noWeights or self.ctx.noScan then self:publish() else self:Advance(nil) end
  end
  return self.out
end
