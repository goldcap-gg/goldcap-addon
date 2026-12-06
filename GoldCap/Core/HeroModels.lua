local _, GC = ...

-- GoldCap/Core/HeroModels.lua: GoldCap's own stat weights for the roles the DPS model
-- (Core/ForeverUpgrades.lua's DpsModel) does not weigh: a caster, a healer, a tank and a druid in
-- cat form. WoW: Forever only (GoldCap_Camelot.toc); pure, the character's numbers come in from
-- the client (Services/HeroClient_Camelot.lua's sheet()), read once per level, talents and gear.
--
-- Each role has a figure, and a stat's weight is what that stat adds to it, worked out the way the
-- DPS model works out attack power and agility: from what the character sheet says the character
-- has, and the client's own rules for what a point gives. Every number not read from the client is
-- either the character sheet's own constant (Camelot's PaperDollFrameStats.lua and
-- PaperDollFrameConstants.lua) or GoldCap's assumption, each named in C below and in hero.md.
--   caster  spell damage per second of casting, (B + P)(1 + crit x m) x landed, B the level's base
--           damage in spell power and P the spell power of the spec's school; and, for the share of
--           a levelling caster's output its mana bounds, the mana a cycle of casting and resting
--           holds (the pool, the regen while casting and while not)
--   healer  the same with healing power and heals, which never miss
--   tank    effective health: health over the share of a same-level mob's swings that land, after
--           its misses, dodges, parries, blocks and the armour's cut; damage stats count for threat
--           at THREAT_SHARE of what they are worth to the class in melee
--   feral   a cat's damage per second: the claws' level base and attack power / 14, (1 + crit)
-- The yardstick is the DPS model's: points on the scale of the class's other weights, the top stat
-- about 1 at a typical character (TYPICAL below). A caster's and a healer's K makes intellect 1 at
-- the typical character of the role; a tank's stamina is 1; a cat's DPS is worth what a melee
-- class's is (its DEFAULT_WEIGHTS DPS, 7). Stats a role does not weigh keep the class's default
-- weight (CARRY), as the DPS model leaves stamina and armour as they are.
GC.HeroModels = GC.HeroModels or {}
local M = GC.HeroModels

local C = {
  -- A spell crit does 150%, a heal crit heals 150% (Classic's rule; assumed to hold in WoW: Forever).
  CRIT_BONUS = 0.5,
  -- The base damage (or healing) of a levelling character's main spell, in spell power, per
  -- character level: a spell's base divided by its spell power coefficient (cast time / 3.5) comes to
  -- about 10 x level for the casters' nukes and about 20 x level for the heals at level 30.
  -- GoldCap's assumption; it sets what crit and hit are worth against spell power.
  SPELL_BASE_PER_LEVEL = { caster = 10, healer = 20 },
  -- The % a spell misses a target of the character's level and the floor no hit gets under: the
  -- character sheet's own table (CharacterHitFrame_OnEnter's spellMissChances, 4% at level + 0) and
  -- an assumed 1%.
  SPELL_MISS = 4,
  MISS_FLOOR = 1,
  -- The % a melee or ranged attack misses a same-level target (meleeMissChances, 5%).
  MELEE_MISS = 5,
  -- How much of a levelling caster's or healer's output its mana bounds, rather than the time it has
  -- (GoldCap's assumption), and the cycle that mana is counted over: seconds casting, seconds not.
  MANA_SHARE = { caster = 0.5, healer = 0.75 },
  CYCLE_CAST = 30,
  CYCLE_IDLE = 15,
  -- A healer's spell damage, as a share of its healing (GoldCap's assumption: it smites, wands and
  -- shocks while it levels).
  HEALER_DAMAGE = 0.25,
  -- The character sheet's own constants (Camelot/PaperDollFrameStats.lua): armour per point of
  -- agility, strength per point of shield block value, the % a point of defense moves each chance,
  -- the % a same-level mob misses.
  ARMOR_PER_AGILITY = 2,
  BLOCK_VALUE_PER_STRENGTH = 20,
  DEFENSE_STEP = 0.04,
  ENEMY_MISS = 5,
  -- A same-level mob's hit, as a share of the tank's health (GoldCap's assumption), for what a point
  -- of shield block value stops.
  MOB_HIT_SHARE = 0.05,
  -- What damage stats are worth to a tank, as a share of what they are worth to the class in melee
  -- (GoldCap's assumption: threat matters, staying up matters more).
  THREAT_SHARE = 0.3,
  -- A cat's claws' damage per second per character level, before attack power (GoldCap's
  -- assumption, with the bench's weapons: about a level's worth of a weapon's DPS), and the attack
  -- power a point of agility gives in cat form (the character sheet's own: catFormAgility).
  FERAL_BASE_PER_LEVEL = 1,
  FERAL_AP_PER_AGILITY = 1,
  -- The client's intellect rules (Camelot/PaperDollFrameConstants.lua's MANA_PER_INTELLECT and
  -- INTELLECT_BREAK), when the client does not say them.
  MANA_PER_INTELLECT = 15,
  INTELLECT_BREAK = 20,
}
M.C = C

-- A typical character of each role at level 30, for every number the client does not answer (the
-- cold case: unit stats restricted and nothing read yet) and for K. GoldCap's own estimates of a
-- levelling character in greens, not read from anywhere.
M.TYPICAL = {
  caster = { level = 30, sp = 15, int = 90, spi = 70, mana = 1300, regenBase = 7, regenCast = 0,
    regenSpiritPer = 0.15, spellCrit = 0.05, spellCritPerInt = 0.00033, spellHit = 0 },
  healer = { level = 30, heal = 20, int = 90, spi = 80, mana = 1300, regenBase = 8, regenCast = 0,
    regenSpiritPer = 0.15, spellCrit = 0.05, spellCritPerInt = 0.00033 },
  tank = { level = 30, hp = 1600, hpPerSta = 10, armor = 1800, armorDR = 0.379, armorDRPer = 0.000131,
    dodge = 6, parry = 6, block = 6, blockValue = 25, shield = true, dodgePerAgi = 0.05, defense = 150 },
  feral = { level = 30, ap = 250, crit = 0.08, apPerStr = 2, critPerAgi = 0.0005, meleeHit = 0 },
}

-- The stats each role leaves at the class's default weight (DEFAULT_WEIGHTS): a caster's and a
-- healer's stamina, armour and its wand's DPS (the classes whose weapon DPS is a wand's), a cat's
-- stamina and armour, a paladin tank's intellect.
local WAND = { MAGE = true, PRIEST = true, WARLOCK = true }
local function carried(role, class)
  if role == "caster" or role == "healer" then
    return WAND[class] and { "STA", "ARMOR", "DPS" } or { "STA", "ARMOR" }
  elseif role == "feral" then
    return { "STA", "ARMOR" }
  elseif role == "tank" then
    return class == "PALADIN" and { "INT" } or {}
  end
  return {}
end

-- The numbers a model works from: the client's where it answered (a number), else the role's
-- typical one. Second value: which came from the client.
local function inputs(role, sheet)
  local t, x, got = M.TYPICAL[role] or {}, {}, {}
  sheet = type(sheet) == "table" and sheet or {}
  for k, v in pairs(t) do x[k] = v end
  for k in pairs(t) do
    local v = sheet[k]
    if type(v) == "number" or type(v) == "boolean" then x[k], got[k] = v, true end
  end
  if type(sheet.level) == "number" then x.level, got.level = sheet.level, true end
  return x, got
end

local function round(v) return math.floor(v * 1e6 + 0.5) / 1e6 end

-- What a stat's weight rests on: measured when the client answered every input, else a default.
local function from(got, ...)
  for _, k in ipairs({ ... }) do
    if not got[k] then return "default" end
  end
  return "measured"
end

-- The spell roles. P: the power their figure grows with; E = B + P. Weights before K: spell power
-- (and its school) 1, crit a point's (1% of) E x m / (1 + crit x m), hit E / landed while under the
-- floor, intellect its crit and its mana, spirit and mp5 their mana, mana counted at MANA_SHARE x
-- E / (the cycle's mana).
local function spellWeights(role, x, got)
  local healer = role == "healer"
  local P = healer and x.heal or x.sp
  local E = C.SPELL_BASE_PER_LEVEL[role] * x.level + math.max(0, P)
  local m, c = C.CRIT_BONUS, x.spellCrit
  local cycleMana = x.mana + x.regenCast * C.CYCLE_CAST + x.regenBase * C.CYCLE_IDLE
  local share = C.MANA_SHARE[role] / math.max(1, cycleMana)
  local critW = E * 0.01 * m / (1 + c * m)
  local w, f = {}, {}
  local power = healer and "heal" or "sp"
  w.POWER, f.POWER = 1, from(got, "level", power)
  w.SPELLCRIT, f.SPELLCRIT = critW, from(got, "level", power, "spellCrit")
  w.INT = x.spellCritPerInt * 100 * critW + E * share * x.manaPerInt
  f.INT = from(got, "level", power, "spellCrit", "spellCritPerInt", "mana", "regenBase", "regenCast", "manaPerInt")
  w.SPI = E * share * x.regenSpiritPer * C.CYCLE_IDLE
  f.SPI = from(got, "level", power, "mana", "regenBase", "regenCast", "regenSpiritPer")
  w.MP5 = E * share * (C.CYCLE_CAST + C.CYCLE_IDLE) / 5
  f.MP5 = from(got, "level", power, "mana", "regenBase", "regenCast")
  if not healer then
    local miss = C.SPELL_MISS - (x.spellHit or 0)
    if miss > C.MISS_FLOOR then
      w.SPELLHIT, f.SPELLHIT = E * 0.01 / (1 - miss / 100), from(got, "level", power, "spellHit")
    end
  end
  return w, f
end

-- A tank's effective health for numbers x (inputs, moved by a stat): its health over the share of a
-- same-level mob's swings that land, a blocked swing losing the block value, after the armour's cut.
-- A mob's miss is the character sheet's GetEnemyChanceToMiss at level + 0: 5% less 0.04% for every
-- point of the mob's weapon skill (level x 5) over the defense skill.
local function effectiveHealth(x, base)
  local miss = C.ENEMY_MISS - (x.level * 5 - x.defense) * C.DEFENSE_STEP
  miss = math.max(0, math.min(100, miss))
  local avoid = (miss + x.dodge + x.parry) / 100
  local hit = C.MOB_HIT_SHARE * x.hp
  local blocked = x.shield and x.block / 100 * math.min(1, x.blockValue / math.max(1, hit)) or 0
  local dr = base.armorDR + (x.armor - base.armor) * base.armorDRPer
  local taken = math.max(0.01, 1 - avoid - blocked) * (1 - math.max(0, math.min(0.95, dr)))
  return x.hp / taken
end

-- What ten more of each stat move, as the character sheet's rules say (DEFENSE_STEP and the rest).
local TANK_STEPS = {
  STA = function(x) x.hp = x.hp + 10 * x.hpPerSta end,
  ARMOR = function(x) x.armor = x.armor + 10 end,
  AGI = function(x) x.armor, x.dodge = x.armor + 10 * C.ARMOR_PER_AGILITY, x.dodge + 10 * x.dodgePerAgi end,
  STR = function(x) if x.shield then x.blockValue = x.blockValue + 10 / C.BLOCK_VALUE_PER_STRENGTH end end,
  DEF = function(x)
    x.defense = x.defense + 10
    x.dodge = x.dodge + 10 * C.DEFENSE_STEP
    if x.parry > 0 then x.parry = x.parry + 10 * C.DEFENSE_STEP end
    if x.shield then x.block = x.block + 10 * C.DEFENSE_STEP end
  end,
  DODGE = function(x) x.dodge = x.dodge + 10 end,
  PARRY = function(x) if x.parry > 0 then x.parry = x.parry + 10 end end,
  BLOCK = function(x) if x.shield then x.block = x.block + 10 end end,
  BLOCKVALUE = function(x) if x.shield then x.blockValue = x.blockValue + 10 end end,
}
local TANK_INPUTS = {
  STA = { "hp", "hpPerSta" }, ARMOR = { "armor", "armorDR", "armorDRPer" }, AGI = { "armor", "armorDR", "armorDRPer", "dodgePerAgi" },
  STR = { "shield", "blockValue", "block" }, DEF = { "defense", "dodge", "parry", "block" }, DODGE = { "dodge" },
  PARRY = { "parry" }, BLOCK = { "shield", "block", "blockValue" }, BLOCKVALUE = { "shield", "block", "blockValue" },
}
local TANK_ORDER = { "STA", "ARMOR", "AGI", "STR", "DEF", "DODGE", "PARRY", "BLOCK", "BLOCKVALUE" }

local function tankWeights(x, got)
  local function copy(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
  local eh0 = effectiveHealth(x, x)
  local function moved(token)
    local y = copy(x)
    TANK_STEPS[token](y)
    return (effectiveHealth(y, x) - eh0) / 10
  end
  local per = moved("STA")
  local w, f = {}, {}
  for _, token in ipairs(TANK_ORDER) do
    local v = per > 0 and moved(token) / per or 0
    if v > 0 then
      local keys = { "level", "hp", "hpPerSta", "armor", "armorDR", "armorDRPer", "dodge", "parry", "defense" }
      for _, k in ipairs(TANK_INPUTS[token]) do keys[#keys + 1] = k end
      w[token], f[token] = v, from(got, unpack(keys))
    end
  end
  return w, f
end

-- A cat's DPS: (claws + attack power / 14) (1 + crit); a point of attack power or of attack power in
-- forms adds (1 + crit) / 14, strength its attack power, agility its attack power in cat form and
-- its crit, a % of crit the base, a % of hit the DPS over the swings that land.
local function feralWeights(x, got)
  local M14 = 14
  local base = C.FERAL_BASE_PER_LEVEL * x.level + x.ap / M14
  local perAP = (1 + x.crit) / M14
  local w, f = {}, {}
  local all = { "level", "ap", "crit" }
  w.AP, f.AP = perAP, from(got, unpack(all))
  w.FERALAP, f.FERALAP = perAP, f.AP
  w.STR, f.STR = x.apPerStr * perAP, from(got, "level", "ap", "crit", "apPerStr")
  w.AGI, f.AGI = C.FERAL_AP_PER_AGILITY * perAP + x.critPerAgi * base, from(got, "level", "ap", "crit", "critPerAgi")
  w.CRIT, f.CRIT = base * 0.01, f.AP
  local miss = C.MELEE_MISS - (x.meleeHit or 0)
  if miss > C.MISS_FLOOR then
    w.HIT, f.HIT = base * (1 + x.crit) * 0.01 / (1 - miss / 100), from(got, "level", "ap", "crit", "meleeHit")
  end
  return w, f
end

-- K for the spell roles: what makes intellect 1 at the role's typical character (TYPICAL).
local function spellK(role)
  local x = {}
  for k, v in pairs(M.TYPICAL[role]) do x[k] = v end
  x.manaPerInt = C.MANA_PER_INTELLECT
  local w = spellWeights(role, x, {})
  return 1 / w.INT
end
M.K = { caster = spellK("caster"), healer = spellK("healer"), tank = 1 }

-- The weights for `role` ("caster", "healer", "tank" or "feral": a druid's melee) of a `class` in a
-- spec `spec` (Core/HeroSpec.lua's Resolve answer, for a caster's school), from the client's numbers
-- `sheet` (nil: none, every number a default). `melee`: the weights the class's melee figure gives
-- (the DPS model's, or a cat's), for a tank's threat; nil: the class's defaults.
--   { kind = "role", role, K, weights = { token = points }, from = { token = "measured"|"default" } }
-- nil for a role it does not weigh (melee, ranged: the DPS model's).
function M.Weigh(role, class, spec, sheet, melee)
  if role ~= "caster" and role ~= "healer" and role ~= "tank" and role ~= "feral" then return nil end
  local x, got = inputs(role, sheet)
  local defaults = GC.ForeverUpgrades and GC.ForeverUpgrades.DEFAULT_WEIGHTS[class] or {}
  local w, f = {}, {}
  local K
  if role == "caster" or role == "healer" then
    -- The client's own intellect rules, when it has them (Camelot/PaperDollFrameConstants.lua).
    local per = tonumber(type(sheet) == "table" and sheet.manaPerInt or nil)
    x.manaPerInt = per or C.MANA_PER_INTELLECT
    got.manaPerInt = per ~= nil
    -- The spell power of the spec's school (GetSpellBonusDamage per school), else the least of them,
    -- as the character sheet shows spell power.
    local school = spec and spec.school and GC.HeroSpec and GC.HeroSpec.SCHOOLS[spec.school] or nil
    local bySchool = type(sheet) == "table" and type(sheet.sp) == "table" and sheet.sp or nil
    if bySchool then
      local v = school and bySchool[school]
      if type(v) ~= "number" then
        for _, n in pairs(bySchool) do
          if type(n) == "number" and (v == nil or n < v) then v = n end
        end
      end
      if type(v) == "number" then x.sp, got.sp = v, true end
    end
    local raw, rf = spellWeights(role, x, got)
    K = M.K[role]
    for token, v in pairs(raw) do
      if token ~= "POWER" then w[token], f[token] = v * K, rf[token] end
    end
    if role == "caster" then
      w.SP, f.SP = K, rf.POWER
      if spec and spec.school then w[spec.school], f[spec.school] = K, rf.POWER end
    else
      w.HEAL, f.HEAL = K, rf.POWER
      w.SP, f.SP = K * C.HEALER_DAMAGE, rf.POWER
    end
  elseif role == "tank" then
    K = M.K.tank
    -- A druid in bear form neither parries nor carries a shield, whatever the typical tank does.
    if class == "DRUID" then
      if not got.parry then x.parry = 0 end
      if not got.shield then x.shield = false end
    end
    local raw, rf = tankWeights(x, got)
    for token, v in pairs(raw) do w[token], f[token] = v * K, rf[token] end
    -- Threat: the class's melee weights at THREAT_SHARE, beside what the stat does for staying up.
    local threat = type(melee) == "table" and melee or defaults
    for _, token in ipairs({ "STR", "AGI", "AP", "FERALAP", "DPS", "CRIT", "HIT" }) do
      local v = tonumber(threat[token])
      if v and v > 0 then
        w[token] = (w[token] or 0) + C.THREAT_SHARE * v
        f[token] = f[token] or (melee and "measured" or "default")
      end
    end
  else
    -- A cat's DPS is worth what a melee class's is: its DEFAULT_WEIGHTS DPS (7) points.
    local warrior = GC.ForeverUpgrades and GC.ForeverUpgrades.DEFAULT_WEIGHTS.WARRIOR or {}
    K = tonumber(warrior.DPS) or 7
    local raw, rf = feralWeights(x, got)
    for token, v in pairs(raw) do w[token], f[token] = v * K, rf[token] end
  end
  local own = {}
  for token, v in pairs(w) do
    if v <= 0 then w[token], f[token] = nil, nil else w[token], own[token] = round(v), true end
  end
  for _, token in ipairs(carried(role, class)) do
    if defaults[token] then w[token], f[token], own[token] = defaults[token], "default", nil end
  end
  return { kind = "role", role = role, K = K, weights = w, from = f, computed = own }
end

-- A hunter's stats beside its DPS model (Core/ForeverUpgrades.lua's DpsModel `dps`): ranged attack
-- power from Equip lines reaches the ranged hand alone, (hR / 14) (1 + crit) a point; a % of crit
-- adds the model's base (a crit doubles a hit); a % of hit the DPS over the swings that land, while
-- the ranged miss (MELEE_MISS less sheet.rangedHit) is over the floor. All at the model's K.
--   { weights = { RAP, CRIT, HIT? }, from = { token = "measured" | "default" } }
function M.RangedExtra(dps, class, sheet)
  local hands = GC.ForeverUpgrades and GC.ForeverUpgrades.HANDS[class] or {}
  local hR = tonumber(hands.RANGED) or 0
  local K, base, c = dps.K, dps.base, dps.crit
  local w, f = {}, {}
  if hR > 0 then w.RAP, f.RAP = round(K * hR / 14 * (1 + c)), "measured" end
  w.CRIT, f.CRIT = round(K * base * 0.01), "measured"
  local hit = type(sheet) == "table" and tonumber(sheet.rangedHit) or nil
  local miss = C.MELEE_MISS - (hit or 0)
  if miss > C.MISS_FLOOR then
    w.HIT, f.HIT = round(K * base * (1 + c) * 0.01 / (1 - miss / 100)), hit and "measured" or "default"
  end
  return { weights = w, from = f }
end
