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
--   e:OnItemInfo(itemID), e:Repoll()          -- an item arrived; ask again for what it waits on
--   e:Recheck(ids)                            -- weigh these items' units again ({ [itemID] = true })
--   e:Unsure()                                -- a verdict the tooltip could not give waits
--   e:SetBags(links)                          -- what the bags hold, weighed beside the auction house
--   e:Overview()                              -- every slot's offer, or why it has none (below)
--
-- A unit's lots share item strings, and no other unit's do, so a unit weighed alone reads what a
-- whole build reads for it: the tooltip checks per slot and the frontier's, in the same order.
--
-- e:Overview(), for HERO's window: pure, over what the engine holds (settle it first; a unit not
-- weighed yet reads "loading"), no client call. The budget is the engine's own: the share of the
-- gold carried (opts.share) the set may spend (GC.ForeverUpgrades.Budget).
--   { budget, money, share, loading, set, slots, noScan?, noWeights? }
--   budget     copper the set may spend; nil without a money read (then every price is in reach
--              and there is no set)
--   money      the gold carried, copper, or nil; share: the percent of it (100 when not chosen)
--   loading    Result's loading: items not read or weighed yet; items: how many the scan holds
--   set        { cost, gain, left, count }: the set's offers shown (why "set") together, and what
--              is left of the budget (not of the gold carried); a set piece a bag piece matches is
--              not shown, and the set is not weighed again for the gold that frees. nil without a
--              budget
--   slots[i]   in GROUPS order (head, neck, shoulder, back, chest, wrist, hands, waist, legs, feet,
--              both fingers, main hand, off hand, ranged), then the slots not compared (4 shirt,
--              13 and 14 trinkets, 19 tabard):
--     slot       the inventory slot; group: the GROUPS key (nil for one not compared); labelKey
--     worn       the link of the piece worn there (its item string where the slot had nothing to
--                weigh), or nil; wornWorth: what it is worth on the scale of a gain (bench.worth):
--                its score by the weights, with weights set from the DPS model K times the DPS it
--                adds now (with it worn against the slot empty) plus the other stats at their
--                weights, by Forever Leveling BiS its ScoreItem; 0 for nothing worn; nil where the
--                slot had nothing to weigh
--     offer      the best offer within the budget, or nil:
--       itemID, itemString, link, version (the lot's bonus), price (copper, one lot), twoHand
--       gain       over what it replaces (a two-hander: both hands), on the same scale as wornWorth
--       worth      what it replaces is worth (both hands for a two-hander over a pair); gainPct:
--                  gain as a percent of that, nil when that is 0
--       perGold    gain per gold (10000 copper) of its price, nil at no price
--       diffs      { [stat key] = change } over what it replaces; dps: the DPS it adds by the model,
--                  or nil
--       why        "set": in the strongest mix the budget buys; "budget": the strongest piece the
--                  budget buys alone (the set spent it elsewhere, or there is no set). Never the
--                  item the set put in the other slot of a pair (both hands, both fingers)
--       strongest  also the slot's strongest usable piece at any price
--     reason     why there is no offer, else nil, the first that holds:
--       "not_compared"  a shirt, a trinket or a tabard: GoldCap does not weigh their effects
--       "loading"       the slot is not weighed yet, or what is worn there has not answered
--       "two_hand"      off hand only: the main hand's offer is a two-hander, or one is worn and
--                       the main hand has no offer; with: that two-hander's link
--       "in_bags"       a piece in the bags gains at least as much as the offer would (or there is
--                       none): bag = { link, itemID, gain, gainPct, diffs, dps }, diffs and dps as
--                       an offer's
--       "over_budget"   usable pieces beat what is worn, all dearer than the budget: cheapest, and
--                       dearer, the cheapest of them as an offer (why "over")
--       "needs_level"   only pieces a level or two ahead beat it: level, the lowest they need
--       "loading"       nothing beats it yet, and items of the slot are still loading
--       "none"          nothing on the auction house beats what is worn
-- Bag pieces (SetBags) are weighed on the same bench as the auction house's, in a budgeted step of
-- their own, and only Overview reads them: never Result, its loading or loadingIds. One the client
-- has not answered for yet is left out until it does (OnItemInfo).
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

-- A table's numbers and words as one string, keys sorted: what the signature compares, never the
-- table itself (Forever Leveling BiS's weights are not to be kept, and the client hands new tables).
local function fp(v, depth)
  if type(v) ~= "table" then return tostring(v) end
  depth = (depth or 0) + 1
  if depth > 4 then return "?" end
  local parts = {}
  for k, x in pairs(v) do
    if type(x) ~= "function" then parts[#parts + 1] = tostring(k) .. "=" .. fp(x, depth) end
  end
  table.sort(parts)
  return "{" .. table.concat(parts, ",") .. "}"
end

-- Work units per millisecond of budget when the engine has no clock: about a lot weighed each. A
-- tooltip read (a verdict, a weapon's speed) counts as TOOLTIP_WORK of them.
local WORK_PER_MS, TOOLTIP_WORK = 40, 10

-- driver: Build's driver. opts.clock: a clock in milliseconds (debugprofilestop) for Advance's
-- budget and for how long a verdict the tooltip could not give is kept (opts.keepUnsureS, 10 s);
-- without one, a budget counts work instead and such a verdict is asked again on the next pass.
function H.New(driver, opts)
  opts = type(opts) == "table" and opts or {}
  local e = setmetatable({ driver = driver, clock = opts.clock, keepUnsureS = opts.keepUnsureS or 10, us = {},
    arrived = {}, reads = 0 }, Engine)
  -- The loading sink the bench writes to: the unit being weighed takes what it says.
  e.sink = setmetatable({}, { __newindex = function(_, id) if e.sinkTo then e.sinkTo[id] = true end end })
  e.spd = { speeds = {}, asked = {}, reads = 0, wanted = {} }
  for _, unit in ipairs(units()) do e.us[unit.key] = {} end
  return e
end

-- What to weigh: Build's arguments, opts.flbKey besides (a number the caller makes of Forever
-- Leveling BiS's state: it moves when its scores may, the gear worn included where they depend on
-- it, its hit caps). Reads the character (level, class, gold, what it wears) from the driver, and
-- marks only what moved:
--   gold or the share            the set, the choices beside each pick, overGold;
--   a piece worn                 its unit (either hand: both), every unit with the DPS model, whose
--                                numbers move with what is worn, and by Forever Leveling BiS without
--                                an opts.flbKey to say whether its scores did;
--   anything else weighed by     every unit, weighed again from the index;
--   the scan (another table, or another `at`): read again (Advance).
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
    ctx.style, ctx.role, ctx.share = o.style, o.role, o.share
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
    local dual = "-"
    if type(d.canDualWield) == "function" then
      local ok, v = pcall(d.canDualWield)
      dual = ok and tostring(v) or "-"
    end
    ctx.flbKey = ctx.flb and o.flbKey or nil
    ctx.key = table.concat({ fp(weights), tostring(GC.ForeverUpgrades.Derived(weights)),
      tostring(GC.ForeverUpgrades.Picked(weights)), tostring(ctx.skipUsable),
      tostring(ctx.style), tostring(ctx.role), tostring(ctx.flb), tostring(ctx.flbKey), fp(ctx.model), ctx.level, tostring(ctx.class),
      dual }, "|")
    ctx.worn = {}
    for slot in pairs(GC.ForeverUpgrades.GROUP_AT) do
      local link = d.equipped(slot)
      ctx.worn[slot] = type(link) == "string" and (link:match("item:[%-%d:]+") or link) or false
    end
  end
  local old = self.ctx
  self.ctx = ctx
  if ctx.noWeights or ctx.noScan or not old or old.noWeights or old.noScan then
    self.out = nil
    self:dirtyAll()
    return
  end
  if old.key ~= ctx.key then
    self:dirtyAll()
  else
    for slot, sig in pairs(ctx.worn) do
      if old.worn[slot] ~= sig then
        self.bench, self.bagsDirty = nil, true
        if ctx.model or (ctx.flb and ctx.flbKey == nil) then
          self:dirtyAll()
          break
        end
        self.us[GC.HeroIndex.UnitOf(GC.ForeverUpgrades.GROUP_AT[slot])].dirty = true
      end
    end
  end
  if old.money ~= ctx.money or old.share ~= ctx.share then self.setDirty = true end
end

-- Every unit weighed again from the index; what is shown stays until each is.
function Engine:dirtyAll()
  self.bench = nil
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key]
    us.dirty, us.job = true, nil
  end
  self.setDirty, self.bagsDirty = true, true
end

-- An item's information arrived (GET_ITEM_INFO_RECEIVED): marks it, and only when the last answer
-- waits on it. True when it did.
function Engine:OnItemInfo(itemID)
  local bag = self.bagWait ~= nil and self.bagWait[itemID] == true
  if bag then self.bagsDirty = true end
  if self.loadingIds and self.loadingIds[itemID] then
    self.arrived[itemID] = true
    return true
  end
  return bag
end

-- Asks again for everything the last answer waits on: the items still loading, the main hand's
-- speeds not read yet, and without a clock the tooltip's "cannot tell". True when there is any.
function Engine:Repoll()
  local any = false
  for id in pairs(self.loadingIds or {}) do
    self.arrived[id], any = true, true
  end
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key]
    if (us.speedPending or 0) > 0 then us.dirty, any = true, true end
    if us.unsure and not self.clock then us.pick, any = true, true end
  end
  if self.bagWait and next(self.bagWait) ~= nil then self.bagsDirty, any = true, true end
  return any
end

-- Weighs again the units of these items ({ [itemID] = true }) at the next Advance, as if each had
-- arrived: the caller's own reads for them may answer otherwise now (Forever Leveling BiS's "no
-- score" for a piece whose stats had not come). True when any is in the scan.
function Engine:Recheck(ids)
  local any = false
  for id in pairs(ids or {}) do
    if self.idx and self.idx.items[id] then self.arrived[id], any = true, true end
  end
  return any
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
      self.reads = self.reads + 1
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
      function(id) return self:speedOf(id, true) end, self.sink, ctx.model, ctx.flb, ctx.role)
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
      known = rec.known, worth = bench.worth(b) }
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

-- Takes back what an entry's last weighing put in its unit.
function Engine:unweigh(us, e)
  local rec = us.recs[e]
  if not rec then return end
  if rec.load then us.loadN[e.id] = us.loadN[e.id] - 1 end
  for g in pairs(rec.wait or {}) do us.waitN[g] = us.waitN[g] - 1 end
  for g in pairs(rec.cand or {}) do us.cands[g][e] = nil end
  us.recs[e] = nil
end

-- The worn piece of each group weighed since `touched` was cleared: read already, never again.
function Engine:wornOf(us)
  local slotOf = GC.ForeverUpgrades.SLOT_OF
  us.wornWorth = us.wornWorth or {}
  for g in pairs(us.touched) do
    local w = self.bench.wornAt(slotOf[g])
    us.worn[g] = w and w.link or nil
    us.wornWorth[g] = w and self.bench.worth(w) or nil
  end
  us.touched = {}
end

-- Whether a unit takes an arrived item's lots alone: not by Forever Leveling BiS's scores (their
-- tallies are the unit's), not the main hand while speeds are read in order of strength, and not
-- while a piece it wears has not answered (its lots wait on that).
function Engine:patchable(unit, us)
  return not self.ctx.flb and not (unit.key == "MAINHAND" and self.ctx.readSpeed) and us.sinkLoad ~= nil
    and next(us.sinkLoad) == nil
end

-- The items that arrived: their waiting lots weighed again where the unit takes them alone, the
-- unit weighed again otherwise; a worn piece that arrived weighs its unit again on a new bench.
-- An item whose unit is being weighed stays marked until that is done.
function Engine:arrivals()
  for id in pairs(self.arrived) do
    local keep = false
    for _, unit in ipairs(units()) do
      local us = self.us[unit.key]
      if us.sinkLoad and us.sinkLoad[id] then
        us.dirty, us.job, self.bench = true, nil, nil
      end
    end
    local item = self.idx.items[id]
    if item then
      local unit = nil
      for _, u in ipairs(units()) do if u.key == item.unit then unit = u end end
      local us = self.us[item.unit]
      if us.dirty then
        keep = us.job ~= nil
      elseif not self:patchable(unit, us) then
        us.dirty = true
      else
        local bench, sink = self:benchOf(), {}
        self.sinkTo, us.touched = sink, {}
        for _, e in ipairs(item.entries) do
          local rec = us.recs[e]
          if rec and rec.load then
            self:unweigh(us, e)
            self:weigh(us, e, nil)
          end
        end
        self.sinkTo = nil
        if next(sink) ~= nil then us.dirty = true end
        if bench == self.bench then self:wornOf(us) end
        us.pick = true
      end
    end
    if not keep then self.arrived[id] = nil end
  end
end

-- Weighs every lot of a unit again, from the index, in steps: false when stop() ended it early
-- (Advance goes on from there while the bench is the same, and starts the unit again otherwise).
function Engine:score(unit, stop)
  local us, bench, idx = self.us[unit.key], self:benchOf(), self.idx
  local job = us.job
  if not (job and job.bench == bench) then
    us.recs, us.cands, us.loadN, us.waitN, us.sinkLoad, us.touched = {}, {}, {}, {}, {}, {}
    us.worn = us.worn or {}
    for _, g in ipairs(unit.groups) do us.cands[g.key] = {} end
    job = { bench = bench, i = 1, s0 = bench.scored, w0 = bench.waited, u0 = bench.unscored,
      mainLots = unit.key == "MAINHAND" and self.ctx.readSpeed and {} or nil }
    us.job = job
    if job.mainLots then self.spd = { speeds = {}, asked = {}, reads = 0, wanted = {} } end
  end
  local mainLots, list = job.mainLots, idx.units[unit.key] or {}
  self.sinkTo = us.sinkLoad
  while job.i <= #list do
    self:weigh(us, list[job.i], mainLots)
    job.i = job.i + 1
    if stop and job.i % 25 == 0 and stop(25) then
      self.sinkTo = nil
      return false
    end
  end
  local s0, w0, u0 = job.s0, job.w0, job.u0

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
  self:wornOf(us)
  if unit.key == "MAINHAND" then us.twoHandWorn = bench.twoHandWorn end
  us.dirty, us.pick, us.job = false, true, nil
  -- The bag pieces are weighed again on this bench.
  self.bagsDirty = true
  return true
end

-- Usable, per item string and unit: one sword is the same piece in either hand. known: the class
-- armour/weapon table said yes. usable: true only on that "yes" (skipUsable) or a tooltip check
-- that agrees (or cannot tell, deferring to known).
function Engine:usable(us, c)
  if self.ctx.skipUsable then return c.known == true end
  local s = c.itemString
  if us.usable[s] == nil then
    self.reads = self.reads + 1
    local u = self.driver.usable(s)
    if u == nil then
      us.unsure = true
      us.unsureAt = us.unsureAt or (self.clock and self.clock())
    end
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
-- With weights GoldCap sets from the DPS model the window writes a piece's figure as the DPS it adds,
-- and a piece that adds none it would write is never offered: not the slot's, not the set's, not a
-- choice beside them (a rogue was offered a Stamina and Arcane Resistance ring at 0.0 DPS, and
-- asked that the set skip such pieces too: owner, 06.12). Its gain counts the other stats; it stays
-- weighed, only not picked. A table of the player's own still ranks by what it says (a tank's
-- shield).
function Engine:pick(unit)
  local us = self.us[unit.key]
  us.usable, us.unsure, us.unsureAt, us.picked = {}, false, nil, {}
  local U = GC.ForeverUpgrades
  local dpsRun = U.IsDpsModel(self.ctx.model) and U.Derived(self.ctx.weights)
  for _, g in ipairs(unit.groups) do
    local now, later = {}, {}
    for _, c in pairs(us.cands[g.key]) do
      local offered = not dpsRun or select(2, U.DpsFigure(c.dps)) == 1
      if offered and c.later then
        later[#later + 1] = c
      elseif offered then
        now[#now + 1] = c
      end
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
-- noSet: without the set, for a unit shown before the set is made again.
function Engine:alts(unit, noSet)
  local us, C, skip = self.us[unit.key], GC.ForeverUpgrades.C, self.ctx.skipUsable
  local setPick = not noSet and self.set and self.set.picks or {}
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

-- Whether anything is left to do.
function Engine:hasWork()
  if not self.out or not self.idx:Done() or next(self.arrived) ~= nil or self.setDirty or self.setPending
      or (self.bags and self.bagsDirty) then
    return true
  end
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key]
    if us.dirty or us.pick or us.opts or us.alts then return true end
  end
  return false
end

-- Whether a verdict the tooltip could not give waits in the last answer: with a clock it is asked
-- again keepUnsureS after it was, by the first Advance after that.
function Engine:Unsure()
  for _, unit in ipairs(units()) do
    if self.us[unit.key].unsure then return true end
  end
  return false
end

-- Runs the work there is, in this order: read the scan's items, take the items that arrived,
-- weigh the units marked, pick in each, the set's choices in each and the set, then the choices
-- beside each pick. nil budgetMs: a whole pass, asking again first for everything the last answer
-- waits on (Repoll), as a build does. A budget in milliseconds (counted in work without a clock,
-- a tooltip read as TOOLTIP_WORK) stops after a step once it is spent and goes on at the next
-- call: a step is a few lots weighed, or one unit's picks, its set choices, its other choices, or
-- the set itself, so the tooltip reads spread over calls. Each unit weighed is shown at once, its
-- choices without the set until the set is made. True once no work is left.
function Engine:Advance(budgetMs)
  local ctx = self.ctx
  if not ctx or ctx.noWeights or ctx.noScan then return true end
  if not (self.idx and self.idx:For(ctx.gear)) then
    self.idx = GC.HeroIndex.New(ctx.gear, self.driver)
    self.arrived = {}
    self:dirtyAll()
  end
  if budgetMs == nil then self:Repoll() end
  local now = self.clock and self.clock()
  local keep = self.keepUnsureS * 1000
  for _, unit in ipairs(units()) do
    local us = self.us[unit.key]
    -- A clock that went back (another addon's debugprofilestart) counts as the time being out.
    if us.unsure and now and us.unsureAt and (now - us.unsureAt >= keep or now < us.unsureAt) then us.pick = true end
  end
  if not self:hasWork() then return true end
  if not self.passOpen then
    -- One build for the profiler per pass, however many calls it takes; without a clock, a verdict
    -- the tooltip could not give is asked again once a pass, never on each call of one.
    if Prof.on then Prof.Count("build") end
    self.passOpen = true
    if not self.clock then
      for _, unit in ipairs(units()) do
        if self.us[unit.key].unsure then self.us[unit.key].pick = true end
      end
    end
  end
  local stop
  if budgetMs then
    if self.clock then
      local t0 = now
      stop = function()
        local d = self.clock() - t0
        return d >= budgetMs or d < 0
      end
    else
      local left = budgetMs * WORK_PER_MS
      stop = function(n)
        left = left - (n or 1)
        return left <= 0
      end
    end
  end
  -- After a step that may read the tooltip: whether the budget is spent, its reads counted.
  local mark = self.reads
  local function spent()
    local n = (self.reads - mark) * TOOLTIP_WORK
    mark = self.reads
    return stop(n)
  end
  local function cut()
    if Prof.on then Prof.Pop() end
    self:publish()
    return false
  end

  if not self.idx:Done() then
    if Prof.on then Prof.Push("walk") end
    local done = self.idx:Step(stop)
    if Prof.on then Prof.Pop() end
    if not done then
      self:publish()
      return false
    end
  end

  -- An item that arrived while its unit was being weighed is taken after it: in a second round
  -- here, or with a budget at the next call.
  for _ = 1, 2 do
    if Prof.on then Prof.Push("score") end
    self:arrivals()
    local budget = GC.ForeverUpgrades.Budget(ctx.money, ctx.share)
    local withSet = budget ~= nil and not ctx.skipUsable
    for _, unit in ipairs(units()) do
      local us = self.us[unit.key]
      if us.dirty then
        if not self:score(unit, stop) then return cut() end
        if stop then
          -- Shown at once: its picks, and its other choices without the set.
          self:pick(unit)
          self:alts(unit, true)
          us.alts = withSet
          if spent() then return cut() end
        end
      end
    end
    if Prof.on then
      Prof.Pop()
      Prof.Push("select")
    end
    for _, unit in ipairs(units()) do
      local us = self.us[unit.key]
      if us.pick then
        self:pick(unit)
        if stop and spent() then return cut() end
      end
    end
    -- The set spends at most the share of the gold the player chose (opts.share, Budget); its walk
    -- keeps to it too, so its FRONTIER_CHECKS reads go to pieces the set can take. Not on the
    -- count-only path. Gold or the share moved: every unit's set choices again. A unit picked
    -- again: its own. The set is made once each unit's are, and then every unit's other choices.
    if self.setDirty then
      self.setDirty, self.setPending = false, true
      for _, unit in ipairs(units()) do self.us[unit.key].opts = true end
    end
    for _, unit in ipairs(units()) do
      if self.us[unit.key].opts then self.setPending = true end
    end
    if self.setPending then
      if withSet then
        for _, unit in ipairs(units()) do
          local us = self.us[unit.key]
          if us.opts or not us.options then
            self:options(unit, budget)
            if stop and spent() then return cut() end
          end
        end
        local options = {}
        for _, unit in ipairs(units()) do
          for k, list in pairs(self.us[unit.key].options) do options[k] = list end
        end
        if Prof.on then Prof.Push("set") end
        self.set = GC.ForeverUpgrades.BestSet(options, budget)
        if Prof.on then Prof.Pop() end
      else
        self.set = nil
        for _, unit in ipairs(units()) do self.us[unit.key].opts, self.us[unit.key].options = false, nil end
      end
      self.setPending = false
      for _, unit in ipairs(units()) do self.us[unit.key].alts = true end
      if stop and stop(0) then return cut() end
    end
    for _, unit in ipairs(units()) do
      local us = self.us[unit.key]
      if us.alts then
        self:alts(unit)
        if stop and spent() then return cut() end
      end
    end
    -- The bag pieces, on the same bench: Overview's alone.
    if self.bags and self.bagsDirty then
      self:weighBags()
      if stop and spent() then return cut() end
    end
    if Prof.on then Prof.Pop() end
    if next(self.arrived) == nil then break end
    if stop then
      self:publish()
      return false
    end
  end
  self:publish()
  self:request()
  self.bench, self.passOpen = nil, false
  return true
end

-- Asks the client for the items still loading, at most REQUEST_PER_BUILD a pass.
function Engine:request()
  local asked, C = 0, GC.ForeverUpgrades.C
  for id in pairs(self.loadingIds or {}) do
    if asked >= C.REQUEST_PER_BUILD then break end
    asked = asked + 1
    self.driver.requestLoad(id)
  end
  if Prof.on then Prof.Count("request", asked) end
end

-- Build's answer from what each unit holds: overGold and inSet read the gold and the set now.
function Engine:publish()
  local ctx = self.ctx
  local out = { slots = {}, loading = 0 }
  self.out = out
  if ctx.noWeights then out.noWeights = true; return out end
  if ctx.noScan then out.noScan = true; return out end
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
  for _ in pairs(loading) do out.loading = out.loading + 1 end
  self.loadingIds = loading
  -- Mid-pass (a budget): the items not read yet, and those of each unit still to weigh, so a slot
  -- not weighed yet never reads as one nothing beats.
  if self.idx then
    if not self.idx:Done() then out.loading = out.loading + self.idx:Left() end
    for _, unit in ipairs(units()) do
      if self.us[unit.key].dirty then out.loading = out.loading + self.idx:ItemsOf(unit.key) end
    end
  end
  -- M1 (final review): the exact ids still loading, so a caller can tell an item it was not waiting
  -- for from one that might resolve something.
  out.loadingIds = loading
  if next(waiting) ~= nil then out.waiting = waiting end
  -- Forever Leveling BiS cannot score at all: not one answer a score, none still loading.
  if ctx.flb and flb[3] > 0 and flb[1] == 0 and flb[2] == 0 then out.flbFailed = true end
  return out
end

-- Build's answer as of the last work done: the units weighed so far, the others as they were.
function Engine:Result()
  if not self.ctx then return { slots = {}, loading = 0 } end
  return self.out or self:publish()
end

-- The bags ----------------------------------------------------------------------------------------

-- What the bags hold (links, bags 0 to 4), filed by item string: weighed again (Advance's bag step)
-- only when they change. True when they did.
function Engine:SetBags(links)
  local list, strs = {}, {}
  for _, link in ipairs(type(links) == "table" and links or {}) do
    local str = type(link) == "string" and link:match("item:[%-%d:]+") or nil
    local id = str and tonumber(str:match("^item:(%d+)")) or nil
    if id then
      list[#list + 1] = { link = link, str = str, id = id }
      strs[#strs + 1] = str
    end
  end
  table.sort(strs)
  local key = table.concat(strs, ",")
  if self.bags and key == self.bagsKey then return false end
  self.bags, self.bagsKey, self.bagsDirty = list, key, true
  return true
end

-- Each group's strongest bag piece that beats what is worn there, by the auction house's own rules
-- on the same bench (wanted, base, over, beats: a two-hander against both hands, a one-hander and a
-- ring in either slot), one the character can wear now. The tooltip is read only for a piece that
-- would lead its group. self.bagBest[group] = { link, itemID, itemString, gain, worth, diffs, dps };
-- self.bagWait: the items the client (or Forever Leveling BiS) has not answered for yet, the worn
-- ones they wait on included.
function Engine:weighBags()
  local bench, ctx, d, U = self:benchOf(), self.ctx, self.driver, GC.ForeverUpgrades
  local best, wait = {}, {}
  self.sinkTo = wait
  for _, b in ipairs(self.bags) do
    local equipLoc, classID, subclassID = d.instant(b.id)
    for _, g in ipairs({ U.GROUP_OF[equipLoc] or false, U.SECOND_OF[equipLoc] or false }) do
      if g and bench.wanted(g, equipLoc, classID, subclassID) then
        local minLevel = d.info(b.str)
        local allowed = U.ClassAllows(ctx.class, classID, subclassID, ctx.level)
        if minLevel == nil then
          wait[b.id] = true
        elseif minLevel <= ctx.level and allowed ~= false then
          local stats = d.stats(b.str)
          local base = stats and bench.base(g, equipLoc)
          if stats == nil then wait[b.id] = true end
          if base then
            local speed = g == "MAINHAND" and self:speedOf(b.id) or nil
            local score, parts, raw = bench.over(stats, g, equipLoc, speed, base, b.link, b.id)
            local gain = score ~= nil and bench.beats(score, base, raw) or nil
            local top = best[g]
            if gain and (not top or gain > top.gain or (gain == top.gain and b.str < top.itemString)) then
              local usable = allowed == true
              if not ctx.skipUsable then
                self.reads = self.reads + 1
                local u = d.usable(b.str)
                usable = u == true or (u == nil and allowed == true)
              end
              if usable then
                best[g] = { link = b.link, itemID = b.id, itemString = b.str, gain = gain, worth = bench.worth(base),
                  diffs = U.Diff(parts, base.parts), dps = bench.dps(stats, g, equipLoc, speed, base) }
              end
            end
          end
        end
      end
    end
  end
  self.sinkTo = nil
  self.bagBest, self.bagWait, self.bagsDirty = best, wait, false
end

-- The window's overview --------------------------------------------------------------------------

-- The slots not compared, after GROUPS: their worth is mostly effects GetItemStats does not list.
local NOT_COMPARED = { { 4, "INVTYPE_BODY" }, { 13, "INVTYPE_TRINKET" }, { 14, "INVTYPE_TRINKET" },
  { 19, "INVTYPE_TABARD" } }

-- An offer from a candidate (Overview's fields).
local function offerOf(c, why, best)
  local worth = c.worth
  return { itemID = c.itemID, itemString = c.itemString, link = c.link, version = c.version, price = c.unit,
    twoHand = c.twoHand, gain = c.gain, worth = worth,
    gainPct = type(worth) == "number" and worth > 0 and 100 * c.gain / worth or nil,
    perGold = c.unit > 0 and c.gain * 10000 / c.unit or nil, diffs = c.diffs, dps = c.dps, why = why,
    strongest = best ~= nil and c == best }
end

-- The tooltip's verdict on a candidate as the unit holds it: true, false, or nil (not asked).
function Engine:verdict(us, c)
  if self.ctx.skipUsable then return c.known == true end
  return us.usable and us.usable[c.itemString]
end

-- One group's line of the overview (see the header). offers: the groups' offers so far, in GROUPS
-- order (the off hand reads the main hand's).
function Engine:slotView(g, budget, setPicks, offers)
  local U = GC.ForeverUpgrades
  local us = self.us[GC.HeroIndex.UnitOf(g.key)]
  local slot = U.SLOT_OF[g.key]
  local s = { slot = slot, group = g.key, labelKey = g.labelKey,
    worn = us.worn and us.worn[g.key] or self.ctx.worn[slot] or nil,
    wornWorth = us.wornWorth and us.wornWorth[g.key] or nil }
  local p = us.picked and us.picked[g.key] or nil
  if us.dirty or us.pick or not self.idx:Done() or (not p and us.waitN and (us.waitN[g.key] or 0) > 0) then
    s.reason = "loading"
    return s
  end
  local setPick, other = setPicks[g.key], setPicks[U.PAIR_OF[g.key] or false]
  if g.key == "OFFHAND" and not setPick then
    local main, mainUs = offers.MAINHAND, self.us.MAINHAND
    if main and main.twoHand then
      s.reason, s.with = "two_hand", main.link
      return s
    end
    if not main and mainUs.twoHandWorn then
      s.reason, s.with = "two_hand", mainUs.worn and mainUs.worn.MAINHAND or self.ctx.worn[16] or nil
      return s
    end
  end
  -- Never the set's piece of the other slot, nor a two-hander beside the set's off hand.
  local function apart(c)
    return not (other and (other.itemID == c.itemID or (c.twoHand and g.key == "MAINHAND")))
  end
  local offer
  if setPick then
    offer = offerOf(setPick, "set", p and p.best)
  elseif p then
    for _, c in ipairs(p.now) do
      if (budget == nil or c.unit <= budget) and self:verdict(us, c) == true and apart(c) then
        offer = offerOf(c, "budget", p.best)
        break
      end
    end
  end
  local bag = self.bagBest and self.bagBest[g.key]
  if bag and (not offer or bag.gain >= offer.gain) then
    s.reason = "in_bags"
    s.bag = { link = bag.link, itemID = bag.itemID, gain = bag.gain,
      gainPct = type(bag.worth) == "number" and bag.worth > 0 and 100 * bag.gain / bag.worth or nil,
      diffs = bag.diffs, dps = bag.dps }
    return s
  end
  if offer then
    s.offer = offer
    return s
  end
  if p then
    local cheapest, level, dearer
    for _, c in ipairs(p.now) do
      if self:verdict(us, c) ~= false and apart(c) and (not cheapest or c.unit < cheapest) then
        cheapest, dearer = c.unit, c
      end
    end
    if cheapest and budget and cheapest > budget then
      s.reason, s.cheapest, s.dearer = "over_budget", cheapest, offerOf(dearer, "over", p.best)
      return s
    end
    if not cheapest then
      for _, c in ipairs(p.later) do
        if self:verdict(us, c) ~= false and (not level or c.later < level) then level = c.later end
      end
      if level then
        s.reason, s.level = "needs_level", level
        return s
      end
    end
  end
  local loading = us.sinkLoad ~= nil and next(us.sinkLoad) ~= nil
  for _, n in pairs(us.loadN or {}) do
    if n > 0 then loading = true end
  end
  s.reason = loading and "loading" or "none"
  return s
end

-- Every slot's offer within the budget, or why it has none, and the set's totals: see the header.
function Engine:Overview()
  local U, ctx = GC.ForeverUpgrades, self.ctx
  local out = { slots = {}, loading = 0 }
  if not ctx or ctx.noScan then
    out.noScan = true
    return out
  end
  if ctx.noWeights then
    out.noWeights = true
    return out
  end
  out.loading = self:Result().loading
  out.items = self.idx and self.idx:Count() or nil
  out.money, out.share = ctx.money, tonumber(ctx.share) or 100
  local budget = U.Budget(ctx.money, ctx.share)
  out.budget = budget
  local setPicks = self.set and self.set.picks or {}
  local set = budget and self.set and { cost = 0, gain = 0, count = 0 } or nil
  local offers = {}
  for _, g in ipairs(U.GROUPS) do
    local s = self.idx and self:slotView(g, budget, setPicks, offers) or { slot = U.SLOT_OF[g.key], group = g.key,
      labelKey = g.labelKey, reason = "loading" }
    out.slots[#out.slots + 1] = s
    offers[g.key] = s.offer
    if set and s.offer and s.offer.why == "set" then
      set.cost, set.gain, set.count = set.cost + s.offer.price, set.gain + s.offer.gain, set.count + 1
    end
  end
  for _, n in ipairs(NOT_COMPARED) do
    out.slots[#out.slots + 1] = { slot = n[1], labelKey = n[2], reason = "not_compared" }
  end
  if set then set.left = budget - set.cost end
  out.set = set
  return out
end
