local _, GC = ...

-- DEV BUILD ONLY. GoldCap_Camelot.toc loads this file inside a #@debug@ block, which the packager
-- removes from every release, and .pkgmeta leaves GoldCap/Dev out of the zip. WoW: Forever only.
--
-- The HERO profiler. It fills GC.HeroProf (the hooks Core/ForeverUpgrades.lua, UI/HeroFrame.lua and
-- the engine call) in place and turns it on, so the same build times the old engine and the new
-- one. Two probes for the stat weights work ride along: the GetItemStats keys of what the character
-- wears and carries, and its talent points per tree with Forever Leveling BiS's spec.
--
-- Nothing to press. /gc heroprof prints a summary and reads the probes again. /reload writes
--   GoldCapDB.heroProf = { v = 1, sessions = { <the last 8, newest last> }, statKeys, talents, flbis,
--     weights, statCensus }  (the stat weights work's reads, below)
--   session = { started, engine, class, level, builds, byReason, triggers, ms, maxMs, maxReason,
--     frames = { n, over16, over50, over100, maxMs }, phases = { [phase] = ms }, counts = { [name] = n },
--     first = <the first build after the load>, last = <the last build>, opens = { <last 20> },
--     flb = { changed, wipes, perMinute }, kept = { info, stats, statsEmpty, usable, speed, flb } }
--   build = { reason, ms, kb, steps, phases, counts, loading, slots, source }
-- Phases are exclusive: each millisecond counts once, in the innermost phase open (walk, client,
-- score, flbis, tooltip, select, set, paint, bags). Forever Leveling BiS's weights and scores are
-- never written here (its licence): its spec key, its line labels and counts only.

local P = GC.HeroProf
if type(P) ~= "table" then
  P = { on = false }
  GC.HeroProf = P
end

local KEEP_SESSIONS, KEEP_OPENS = 8, 20
local clock = _G.debugprofilestop or function() return 0 end
local function memory()
  local ok, kb = pcall(collectgarbage, "count")
  return ok and kb or 0
end

local session = { started = time(), builds = 0, byReason = {}, triggers = {}, ms = 0, maxMs = 0,
  frames = { n = 0, over16 = 0, over50 = 0, over100 = 0, maxMs = 0 }, phases = {}, counts = {},
  opens = {}, flb = { changed = 0, wipes = 0, perMinute = {} } }
local stack, depth, mark = {}, 0, 0
local cur, reason, open = nil, nil, nil
local startClock = clock()

local function add(t, k, v) t[k] = (t[k] or 0) + v end

local function charge(name, ms)
  add(session.phases, name, ms)
  if cur then add(cur.phases, name, ms) end
end

function P.Push(name)
  local now = clock()
  if depth > 0 then charge(stack[depth], now - mark) end
  depth = depth + 1
  stack[depth] = name
  mark = now
end

function P.Pop()
  if depth == 0 then return end
  local now = clock()
  charge(stack[depth], now - mark)
  stack[depth] = nil
  depth = depth - 1
  mark = now
end

function P.Count(name, n)
  n = n or 1
  add(session.counts, name, n)
  if cur then add(cur.counts, name, n) end
end

-- Why the next build runs ("show", "money", "iteminfo", ...): the hook site says, the build reads it.
function P.Reason(why) reason = why end

-- An event that may ask for a build, counted whether or not one follows.
function P.Trigger(why) add(session.triggers, why or "other", 1) end

local function frame(ms)
  local f = session.frames
  f.n = f.n + 1
  if ms > 16 then f.over16 = f.over16 + 1 end
  if ms > 50 then f.over50 = f.over50 + 1 end
  if ms > 100 then f.over100 = f.over100 + 1 end
  if ms > f.maxMs then f.maxMs = ms end
end

-- One frame's share of work spread over several (the new engine's steps).
function P.Step(ms)
  frame(ms)
  if cur then
    cur.steps = cur.steps + 1
    cur.stepMs = math.max(cur.stepMs, ms)
  end
end

function P.BuildStart()
  depth, stack = 0, {}
  cur = { reason = reason or "other", t0 = clock(), kb0 = memory(), steps = 0, stepMs = 0, phases = {}, counts = {} }
  reason = nil
end

function P.BuildEnd(r)
  if not cur then return end
  local ms = clock() - cur.t0
  local b = { reason = cur.reason, ms = ms, kb = math.floor(memory() - cur.kb0), steps = cur.steps,
    stepMs = cur.stepMs, phases = cur.phases, counts = cur.counts }
  if type(r) == "table" then
    b.loading, b.slots, b.source = r.loading, type(r.slots) == "table" and #r.slots or nil, r.source
  end
  cur = nil
  -- A build in one go is one frame; the new engine's frames came through Step.
  if b.steps == 0 then frame(ms) end
  session.builds = session.builds + 1
  add(session.byReason, b.reason, 1)
  session.ms = session.ms + ms
  if ms > session.maxMs then session.maxMs, session.maxReason = ms, b.reason end
  if not session.first then session.first = b end
  session.last = b
  if open then
    open.builds = open.builds + 1
    open.ms = open.ms + ms
    add(open.byReason, b.reason, 1)
    if ms > open.maxMs then open.maxMs = ms end
  end
end

function P.Open()
  if open then P.Close() end
  open = { at = time(), t0 = clock(), builds = 0, ms = 0, maxMs = 0, byReason = {} }
  local opens = session.opens
  opens[#opens + 1] = open
  if #opens > KEEP_OPENS then table.remove(opens, 1) end
end

local function census()
  local U = GC.ForeverUpgrades
  if not (U and U._Kept) then return end
  local info, stats, usable, speed, flb = U._Kept()
  local function n(t)
    local c = 0
    for _ in pairs(t or {}) do c = c + 1 end
    return c
  end
  local empty = 0
  for _, t in pairs(stats or {}) do
    if type(t) == "table" and next(t) == nil then empty = empty + 1 end
  end
  session.kept = { info = n(info), stats = n(stats), statsEmpty = empty, usable = n(usable), speed = n(speed),
    flb = n(flb) }
end

function P.Close()
  if not open then return end
  open.shownS = math.floor((clock() - open.t0) / 100) / 10
  open.t0 = nil
  open = nil
  census()
end

-- Forever Leveling BiS said its answers may have changed; `wiped`: the kept scores went with it.
function P.FlbChanged(wiped)
  local f = session.flb
  f.changed = f.changed + 1
  if wiped then f.wipes = f.wipes + 1 end
  local minute = math.floor((clock() - startClock) / 60000)
  if minute < 240 then add(f.perMinute, minute, 1) end
end

-- The kept scores went after its OnChanged, once its key was read again and had moved (or another
-- table of its came).
function P.FlbWiped()
  local f = session.flb
  f.wipes = f.wipes + 1
end

-- The probes ------------------------------------------------------------------------------------

local function call(t, name, ...)
  if type(t) ~= "table" or type(t[name]) ~= "function" then return nil end
  local out = { pcall(t[name], ...) }
  if not out[1] then return nil end
  return unpack(out, 2)
end

-- The GetItemStats keys of what the character wears and carries (gear only), each with its value
-- and the client's own words for the key: which keys Forever uses for crit, hit, spell power,
-- healing, mp5, defense, block, dodge and parry.
local function readStatKeys()
  local item, bags = _G.C_Item, _G.C_Container
  local out = { at = time(), union = {}, items = {} }
  local function take(where, link)
    if type(link) ~= "string" or #out.items >= 80 then return end
    local equipLoc = select(4, call(item, "GetItemInfoInstant", link))
    if type(equipLoc) ~= "string" or equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP_IGNORE" then return end
    local stats = call(item, "GetItemStats", link)
    if type(stats) ~= "table" then return end
    local copy = {}
    for k, v in pairs(stats) do
      copy[k] = v
      if not out.union[k] then out.union[k] = { n = 0, text = type(_G[k]) == "string" and _G[k] or nil } end
      out.union[k].n = out.union[k].n + 1
    end
    out.items[#out.items + 1] = { where = where, link = link, equipLoc = equipLoc, stats = copy }
  end
  for slot = 1, 19 do
    local ok, link = pcall(_G.GetInventoryItemLink, "player", slot)
    if ok then take("worn " .. slot, link) end
  end
  for bag = 0, 4 do
    local slots = tonumber(call(bags, "GetContainerNumSlots", bag)) or 0
    for slot = 1, slots do take(("bag %d:%d"):format(bag, slot), call(bags, "GetContainerItemLink", bag, slot)) end
  end
  GoldCapDB.heroProf.statKeys = out
end

-- Talent points per tree, the way the 14.11 probe read them: the active config's first tree, its
-- groups (one a talent tree, named by skill line), and the points spent in each.
local function readTalents()
  local traits = _G.C_Traits
  local configID = call(_G.C_ClassTalents, "GetActiveConfigID")
  local out = { at = time(), configID = configID, trees = {} }
  local ok, _, class = pcall(_G.UnitClass, "player")
  out.class = ok and class or nil
  local okL, level = pcall(_G.UnitLevel, "player")
  out.level = okL and level or nil
  if type(configID) == "number" then
    local info = call(traits, "GetConfigInfo", configID)
    local treeID = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1] or nil
    out.treeID = treeID
    local groups = type(treeID) == "number" and call(traits, "GetGroupDisplayInfoByTreeID", treeID) or nil
    local ids = {}
    for _, g in ipairs(type(groups) == "table" and groups or {}) do
      out.trees[#out.trees + 1] = { groupID = g.groupID, skillLineID = g.skillLineID, order = g.orderIndex,
        name = g.displayName }
      ids[#ids + 1] = g.groupID
    end
    local spent = #ids > 0 and call(traits, "GetGroupCurrencyInfo", configID, ids) or nil
    for _, g in ipairs(type(spent) == "table" and spent or {}) do
      local c = type(g.currencyInfos) == "table" and g.currencyInfos[1] or nil
      for _, t in ipairs(out.trees) do
        if t.groupID == g.traitNodeGroupID and c then t.spent, t.inTree = c.spent, c.spentInTree end
      end
    end
  end
  GoldCapDB.heroProf.talents = out
end

-- Which spec Forever Leveling BiS scores for, and where its weights come from: keys and labels
-- only, never a weight or a score.
local function readFlb()
  local api = _G.ForeverLevelingBiS_API
  if type(api) ~= "table" then
    GoldCapDB.heroProf.flbis = { present = false }
    return
  end
  local spec, setup, classFile = call(api, "GetSpec")
  local out = { present = true, at = time(), version = api.version, spec = spec, setup = setup, classFile = classFile }
  local _, info = call(api, "GetWeights")
  if type(info) == "table" then
    out.source, out.profile, out.fromLevel, out.toLevel = info.source, info.profile, info.fromLevel, info.toLevel
  end
  local lines = call(api, "GetSpecLines")
  if type(lines) == "table" then
    out.lines = {}
    for i, l in ipairs(lines) do
      out.lines[i] = { spec = l.spec, setup = l.setup, weights = l.weights, compare = l.compare, label = l.label }
    end
  end
  out.hitCounts = call(api, "GetHit") ~= nil
  GoldCapDB.heroProf.flbis = out
end

-- The stat weights work (HERO v2, step 2) -----------------------------------------------------------
--
-- What the role models rest on, read out of combat: each character sheet call
-- Services/HeroClient_Camelot.lua's sheet() makes, answered as "number", "secret", "nil", "error" or
-- "absent" (the client lacks it), never the value itself where it is secret; the client's rating
-- conversions (GetCombatRatingBonusForCombatRatingValue at 100 points); the shipped sheet() read's
-- fields; the spec and role HERO resolved, with the points per tree; GoldCap's own weights in force
-- and which are measured, which a default (never Forever Leveling BiS's). And a census of the
-- stat keys every piece weighed this session answered (the session's kept stats), with one item per
-- key and, for a key beyond the ten seen in an answer so far, that item's green tooltip lines: whether
-- the client lists an Equip line's hit, crit, mp5 or defense as a stat, and in percent or in rating.

local function pack(...) return { n = select("#", ...), ... } end

local function isSecret(v)
  local is = _G.issecretvalue
  if type(is) ~= "function" then return false end
  local ok, yes = pcall(is, v)
  return ok and yes == true
end

-- A call's answer as a word, and its first value when that is a plain number.
local function classify(fn, ...)
  if type(fn) ~= "function" then return "absent" end
  local res = pack(pcall(fn, ...))
  if not res[1] then return "error" end
  for i = 2, res.n do
    if isSecret(res[i]) then return "secret" end
  end
  if res[2] == nil then return "nil" end
  return type(res[2]) == "number" and "number" or type(res[2]), type(res[2]) == "number" and res[2] or nil
end

local SHEET_CALLS = {
  { "UnitStat", "player", 4 }, { "GetSpellBonusDamage", 2 }, { "GetSpellBonusDamage", 6 }, { "GetSpellBonusHealing" },
  { "GetSpellCritChance" }, { "GetSpellCritChanceFromStat", 4, 100 }, { "GetSpellHitModifier" },
  { "GetRangedHitModifier" }, { "GetHitModifier" }, { "GetCombatRatingBonus", 6 }, { "GetCombatRatingBonus", 8 },
  { "UnitPowerMax", "player", 0 }, { "GetManaRegen" }, { "GetManaRegenFromSpirit" }, { "UnitHealthMax", "player" },
  { "UnitHPPerStamina", "player" }, { "UnitArmor", "player" }, { "GetDodgeChance" }, { "GetParryChance" },
  { "GetBlockChance" }, { "GetShieldBlock" }, { "GetDodgeChanceFromAttribute" }, { "UnitDefenseSkill", "player" },
  { "GetCritChance" }, { "UnitAttackPower", "player" }, { "GetAttackPowerForStat", 1, 50 },
  { "GetCritChanceFromStat", 2, 50 },
}
-- The client's ratings by index (Camelot/PaperDollFrame.lua: CR_DEFENSE_SKILL 2 ... CR_CRIT_SPELL 11).
local RATINGS = { 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 }
-- The keys seen in a real answer before this work (Core/ForeverUpgrades.lua's STAT_KEYS notes).
local SEEN = { ITEM_MOD_STRENGTH_SHORT = true, ITEM_MOD_AGILITY_SHORT = true, ITEM_MOD_STAMINA_SHORT = true,
  ITEM_MOD_INTELLECT_SHORT = true, ITEM_MOD_SPIRIT_SHORT = true, RESISTANCE0_NAME = true,
  ITEM_MOD_DAMAGE_PER_SECOND_SHORT = true, ITEM_MOD_SPELL_POWER_SHORT = true, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = true,
  ITEM_MOD_SPELL_HEALING_DONE_SHORT = true }
local CENSUS_TIPS = 24

local function copyNumbers(t)
  local out = {}
  for k, v in pairs(type(t) == "table" and t or {}) do
    if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then out[k] = v end
  end
  return out
end

-- An item's green lines (an Equip line's colour) from its tooltip, as text.
local function greenLines(itemString)
  local tip = _G.C_TooltipInfo
  local data = type(tip) == "table" and select(2, pcall(tip.GetHyperlink, itemString)) or nil
  local out = {}
  for _, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
    local c = type(line) == "table" and line.leftColor or nil
    local text = type(line) == "table" and line.leftText or nil
    if type(c) == "table" and (c.g or 0) > 0.9 and (c.r or 1) < 0.3 and type(text) == "string" and not isSecret(text) then
      out[#out + 1] = text
    end
  end
  return out
end

local function readWeights()
  local out = { at = time() }
  local inCombat = type(_G.InCombatLockdown) == "function" and select(2, pcall(_G.InCombatLockdown)) == true
  out.combat = inCombat or nil
  local okL, level = pcall(_G.UnitLevel, "player")
  out.level = okL and level or nil
  local ok, _, class = pcall(_G.UnitClass, "player")
  out.class = ok and class or nil
  if not inCombat then
    out.reads = {}
    for _, c in ipairs(SHEET_CALLS) do
      local key = table.concat({ unpack(c) }, ",")
      out.reads[key] = (classify(_G[c[1]], unpack(c, 2)))
    end
    local pd = _G.C_PaperDollInfo
    out.reads["C_PaperDollInfo.GetArmorEffectiveness"] = (classify(type(pd) == "table" and pd.GetArmorEffectiveness,
      1000, tonumber(level) or 1))
    out.reads["C_PaperDollInfo.OffhandHasShield"] = (classify(type(pd) == "table" and pd.OffhandHasShield))
    out.ratings = {}
    for _, r in ipairs(RATINGS) do
      local word, v = classify(_G.GetCombatRatingBonusForCombatRatingValue, r, 100)
      out.ratings[r] = v or word
    end
    out.globals = { MANA_PER_INTELLECT = _G.MANA_PER_INTELLECT, INTELLECT_BREAK = _G.INTELLECT_BREAK }
    -- The shipped read: which of its fields answered, and whether whole.
    local client = GC.HeroClient
    local d = client and client.Driver and client.Driver() or nil
    if d and type(d.readSheet) == "function" then
      local okS, sheet, whole = pcall(d.readSheet)
      if okS and type(sheet) == "table" then
        out.sheet = {}
        for k, v in pairs(sheet) do out.sheet[k] = type(v) == "table" and "table" or type(v) end
        out.whole = whole == true
      end
    end
  end
  local client = GC.HeroClient
  local spec = client and client.Spec and client.Spec() or nil
  if type(spec) == "table" then
    out.spec = { spec = spec.spec, role = spec.role, source = spec.source, tied = spec.tied, answered = spec.answered,
      points = copyNumbers(spec.points), names = copyNumbers(spec.names), chosen = spec.source == "chosen" or nil,
      roleChosen = spec.roleChosen }
  end
  local okW, w = pcall(function() return client and client.Weigh and client.Weigh() or nil end)
  if okW and type(w) == "table" then
    out.weighs = { role = w.role, derived = w.derived or nil, weights = copyNumbers(w.weights), from = copyNumbers(w.from),
      model = type(w.model) == "table" and (w.model.kind or "dps") or nil }
  end
  GoldCapDB.heroProf.weights = out
end

local function readCensus()
  local U = GC.ForeverUpgrades
  local stats = nil
  if U and U._Kept then stats = select(2, U._Kept()) end
  local found, tips = {}, 0
  for itemString, t in pairs(type(stats) == "table" and stats or {}) do
    if type(t) == "table" then
      for key in pairs(t) do
        local e = found[key]
        if not e then
          e = { n = 0, sample = itemString, text = type(_G[key]) == "string" and _G[key] or nil }
          found[key] = e
        end
        e.n = e.n + 1
      end
    end
  end
  for key, e in pairs(found) do
    if not SEEN[key] and tips < CENSUS_TIPS then
      tips = tips + 1
      e.value = type(stats[e.sample]) == "table" and stats[e.sample][key] or nil
      e.lines = greenLines(e.sample)
    end
  end
  GoldCapDB.heroProf.statCensus = { at = time(), keys = found }
end

local function readProbes()
  if type(GoldCapDB) ~= "table" or type(GoldCapDB.heroProf) ~= "table" then return end
  pcall(readStatKeys)
  pcall(readTalents)
  pcall(readFlb)
  pcall(readWeights)
  pcall(readCensus)
end

-- The store and the session -----------------------------------------------------------------------

local function attach()
  if type(GoldCapDB) ~= "table" then return end
  local db = GoldCapDB.heroProf
  if type(db) ~= "table" or db.v ~= 1 then
    db = { v = 1, sessions = {} }
    GoldCapDB.heroProf = db
  end
  local ok, _, class = pcall(_G.UnitClass, "player")
  local okL, level = pcall(_G.UnitLevel, "player")
  session.class, session.level = ok and class or nil, okL and level or nil
  session.engine = GC.HeroEngine and "index" or "build"
  db.sessions[#db.sessions + 1] = session
  while #db.sessions > KEEP_SESSIONS do table.remove(db.sessions, 1) end
end

local function summary()
  local s = session
  local avg = s.builds > 0 and s.ms / s.builds or 0
  local reasons = {}
  for why, n in pairs(s.byReason) do reasons[#reasons + 1] = why .. " " .. n end
  table.sort(reasons)
  GC.Print(("HERO prof (%s): %d builds, %.1f ms on average, %.1f ms at most (%s); frames over 16 ms: %d of %d")
    :format(tostring(s.engine), s.builds, avg, s.maxMs, tostring(s.maxReason), s.frames.over16, s.frames.n))
  GC.Print("  by reason: " .. table.concat(reasons, ", "))
  if s.first then
    GC.Print(("  first build: %.1f ms, %d KB, %s"):format(s.first.ms, s.first.kb, tostring(s.first.reason)))
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
pcall(events.RegisterEvent, events, "TRAIT_CONFIG_UPDATED")
pcall(events.RegisterEvent, events, "PLAYER_TALENT_UPDATE")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    attach()
    P.on = true
    if _G.C_Timer and _G.C_Timer.After then
      _G.C_Timer.After(15, readProbes)
      _G.C_Timer.After(60, readProbes)
    end
  elseif event == "PLAYER_LOGOUT" then
    if P.on then
      P.Close()
      census()
      -- The stat keys of every piece the session weighed, the whole session's.
      pcall(readCensus)
    end
  elseif P.on then
    pcall(readTalents)
    pcall(readFlb)
    -- Its own reads may still be settling: the weights read a moment after the talent event.
    if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(1, function() pcall(readWeights) end) end
  end
end)

-- Before Core/Init.lua in the TOC, so that file's event frame stays the last one made (the wiring
-- specs find it so); it keeps this table of handlers.
GC.slashHandlers = GC.slashHandlers or {}
GC.slashHandlers.heroprof = function()
  if not P.on then return end
  readProbes()
  census()
  summary()
end
