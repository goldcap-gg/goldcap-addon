local _, GC = ...

-- GoldCap/Core/HeroSpec.lua: which spec and role HERO weighs gear for, from the character's talent
-- points per tree. WoW: Forever only (GoldCap_Camelot.toc); pure, the client's reads come in from
-- Services/HeroClient_Camelot.lua.
--
-- Every Forever class has one specialization and three talent trees (the 14.11 talent probe:
-- GetSpecialization 1, GetSpecializationInfo's role DAMAGER for a rogue; C_Traits names the trees
-- as groups of one tree, each with a skill line). The trees below are keyed by those skill lines,
-- as the probe read them for every class (GoldCapDB.talentProbe.classes, owner's save 14.11): the
-- same ids in every client language. The spec is the tree with the most points; the role follows
-- from it. A player can choose another spec and role for the character (the override).
GC.HeroSpec = GC.HeroSpec or {}
local S = GC.HeroSpec

S.ROLES = { "melee", "ranged", "caster", "healer", "tank" }
local ROLE = {}
for _, r in ipairs(S.ROLES) do ROLE[r] = true end
-- @localised-keys: each role in the player's language, looked up where it is said (GC.L[word]).
S.ROLE_WORDS = {
  melee = "melee", ranged = "ranged", caster = "caster", healer = "healer", tank = "tank",
}

-- Spell schools as GetSpellBonusDamage counts them (Camelot/PaperDollFrame.lua: 2 holy, the first
-- after physical, to MAX_SPELL_SCHOOLS 7): the school a caster's spec does most of its damage in.
S.SCHOOLS = { HOLY = 2, FIRE = 3, NATURE = 4, FROST = 5, SHADOW = 6, ARCANE = 7 }

-- Per class, the trees in the client's order (orderIndex 0, 1, 2): line, the tree's skill line;
-- spec, GoldCap's own key for it; role; school, a caster's school; roles, the roles a player may
-- choose for it besides (a druid's Feral tree is cat and bear at once: melee unless chosen tank).
S.TREES = {
  WARRIOR = {
    { line = 26, spec = "arms", role = "melee" },
    { line = 256, spec = "fury", role = "melee" },
    { line = 257, spec = "protection", role = "tank" },
  },
  PALADIN = {
    { line = 594, spec = "holy", role = "healer", school = "HOLY" },
    { line = 267, spec = "protection", role = "tank" },
    { line = 184, spec = "retribution", role = "melee" },
  },
  HUNTER = {
    { line = 50, spec = "beastmastery", role = "ranged" },
    { line = 163, spec = "marksmanship", role = "ranged" },
    { line = 51, spec = "survival", role = "ranged" },
  },
  ROGUE = {
    { line = 253, spec = "assassination", role = "melee" },
    { line = 38, spec = "combat", role = "melee" },
    { line = 39, spec = "subtlety", role = "melee" },
  },
  PRIEST = {
    { line = 613, spec = "discipline", role = "healer", school = "HOLY" },
    { line = 56, spec = "holy", role = "healer", school = "HOLY" },
    { line = 78, spec = "shadow", role = "caster", school = "SHADOW" },
  },
  SHAMAN = {
    { line = 375, spec = "elemental", role = "caster", school = "NATURE" },
    { line = 373, spec = "enhancement", role = "melee" },
    { line = 374, spec = "restoration", role = "healer", school = "NATURE" },
  },
  MAGE = {
    { line = 237, spec = "arcane", role = "caster", school = "ARCANE" },
    { line = 8, spec = "fire", role = "caster", school = "FIRE" },
    { line = 6, spec = "frost", role = "caster", school = "FROST" },
  },
  WARLOCK = {
    { line = 355, spec = "affliction", role = "caster", school = "SHADOW" },
    { line = 354, spec = "demonology", role = "caster", school = "SHADOW" },
    { line = 593, spec = "destruction", role = "caster", school = "SHADOW" },
  },
  DRUID = {
    { line = 574, spec = "balance", role = "caster", school = "NATURE" },
    { line = 134, spec = "feral", role = "melee", roles = { "tank" } },
    { line = 573, spec = "restoration", role = "healer", school = "NATURE" },
  },
}

-- With no point spent (below level 10, or none spent yet) and no answer from the client: the spec
-- the class levels as. It also breaks a tie: the tied tree it names, else the first tied tree. The
-- five classes GoldCap's DPS model weighs (warrior, paladin, rogue, shaman, hunter) keep it as they
-- were weighed before specs: melee, and ranged for the hunter.
S.LEVELLING = { WARRIOR = "arms", PALADIN = "retribution", HUNTER = "beastmastery", ROGUE = "combat",
  PRIEST = "shadow", SHAMAN = "enhancement", MAGE = "frost", WARLOCK = "affliction", DRUID = "balance" }

local function treeOf(class, spec)
  for i, t in ipairs(S.TREES[class] or {}) do
    if t.spec == spec then return t, i end
  end
  return nil, nil
end
S.TreeOf = treeOf

-- The roles a player may weigh `class`'s gear for: every tree's role and each tree's `roles`.
function S.RolesOf(class)
  local out, seen = {}, {}
  for _, t in ipairs(S.TREES[class] or {}) do
    for _, r in ipairs({ t.role, unpack(t.roles or {}) }) do
      if not seen[r] then seen[r], out[#out + 1] = true, r end
    end
  end
  table.sort(out, function(a, b)
    local ia, ib
    for i, r in ipairs(S.ROLES) do
      if r == a then ia = i end
      if r == b then ib = i end
    end
    return ia < ib
  end)
  return out
end

-- The points the client says went into each tree: `read` is a list of { line, spent, name, icon }
-- (the talent frame's own reads, Services/HeroClient_Camelot.lua), or nil when the client has not
-- answered. Answers points (per tree, in the class's order), the client's names for the trees and
-- their icons (the talent frame's own, a file id).
local function pointsOf(class, read)
  local points, names, icons = {}, {}, {}
  for i, t in ipairs(S.TREES[class] or {}) do
    points[i] = 0
    for _, g in ipairs(type(read) == "table" and read or {}) do
      if type(g) == "table" and g.line == t.line then
        points[i] = math.max(0, math.floor(tonumber(g.spent) or 0))
        if type(g.name) == "string" and g.name ~= "" then names[i] = g.name end
        if type(g.icon) == "number" then icons[i] = g.icon end
      end
    end
  end
  return points, names, icons
end

-- What HERO weighs `class`'s gear as: the tree with the most points, or with none spent the class's
-- LEVELLING spec; then the player's own choice (override: { spec, role }, a spec of the class and
-- one of its RolesOf), each part on its own. nil for a class with no trees.
--   { spec, role, school, source, tied, points = { per tree }, name, names = { per tree },
--     icons = { per tree }, at = the spec's tree }
--   source  "talents" (the points chose), "levelling" (none spent, or no answer: read nil),
--           "chosen" (the player's spec); roleChosen: the player's role
--   tied    the most points went to two or three trees alike (a tie broken as LEVELLING says)
--   name    the client's own name for the spec's tree, in the player's language, or nil
--   answered  the client said the points (read given): "levelling" is then no point spent, not no answer
function S.Resolve(class, read, override)
  local trees = S.TREES[class]
  if not trees then return nil end
  local points, names, icons = pointsOf(class, read)
  local top = 0
  for _, p in ipairs(points) do top = math.max(top, p) end
  local pick, source, tied
  if top == 0 then
    pick, source = select(2, treeOf(class, S.LEVELLING[class])), "levelling"
  else
    local at = {}
    for i, p in ipairs(points) do
      if p == top then at[#at + 1] = i end
    end
    pick, source, tied = at[1], "talents", #at > 1
    if tied then
      local _, favourite = treeOf(class, S.LEVELLING[class])
      for _, i in ipairs(at) do
        if i == favourite then pick = i end
      end
    end
  end
  override = type(override) == "table" and override or {}
  local chosenTree, chosenAt = treeOf(class, override.spec)
  if chosenTree then pick, source = chosenAt, "chosen" end
  local t = trees[pick]
  local role, roleChosen = t.role, nil
  if ROLE[override.role] then
    for _, r in ipairs(S.RolesOf(class)) do
      if r == override.role then role, roleChosen = r, true end
    end
  end
  return { spec = t.spec, role = role, school = t.school, source = source, tied = tied or nil, points = points,
    name = names[pick], names = names, icons = icons, at = pick, roleChosen = roleChosen,
    answered = type(read) == "table" }
end

-- The spec a player names for `class`: its key ("fury"), or the client's own name for its tree
-- ("Fury", in the player's language, as `names` from Resolve holds them), case aside. nil if none.
function S.SpecNamed(class, text, names)
  if type(text) ~= "string" or text == "" then return nil end
  local want = text:lower()
  for i, t in ipairs(S.TREES[class] or {}) do
    if t.spec == want then return t.spec end
    local name = type(names) == "table" and names[i] or nil
    if type(name) == "string" and name:lower() == want then return t.spec end
  end
  return nil
end
