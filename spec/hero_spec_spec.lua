local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroSpec.lua: the spec and role HERO weighs gear for, from the points per talent tree
-- the client reports (skill lines as the 14.11 talent probe read them), and the player's own choice.
describe("HeroSpec", function()
  local S

  before_each(function()
    S = helper.loadModule("Core/HeroSpec.lua", {}).HeroSpec
  end)

  -- A read as the client gives it: { line, spent, name } per tree, in any order, the trees with no
  -- points left out as the talent frame's currency read leaves them.
  local function read(class, spent)
    local out = {}
    for i, t in ipairs(S.TREES[class]) do
      if spent[i] and spent[i] > 0 then out[#out + 1] = { line = t.line, spent = spent[i], name = "Tree" .. i } end
    end
    return out
  end

  -- { class, points per tree (nil: the client has not answered), override, spec, role, source, tied }
  local ROWS = {
    { "ROGUE", nil, nil, "combat", "melee", "levelling" },
    { "ROGUE", { 0, 0, 0 }, nil, "combat", "melee", "levelling" },
    { "ROGUE", { 8, 0, 0 }, nil, "assassination", "melee", "talents" },
    { "WARRIOR", { 0, 0, 0 }, nil, "arms", "melee", "levelling" },
    { "WARRIOR", { 5, 21, 0 }, nil, "fury", "melee", "talents" },
    { "WARRIOR", { 5, 0, 26 }, nil, "protection", "tank", "talents" },
    { "WARRIOR", { 10, 0, 10 }, nil, "arms", "melee", "talents", true },     -- tied: the levelling spec
    { "WARRIOR", { 0, 7, 7 }, nil, "fury", "melee", "talents", true },       -- tied without it: the first
    { "PALADIN", nil, nil, "retribution", "melee", "levelling" },
    { "PALADIN", { 21, 0, 5 }, nil, "holy", "healer", "talents" },
    { "PALADIN", { 0, 20, 11 }, nil, "protection", "tank", "talents" },
    { "PALADIN", { 0, 5, 26 }, nil, "retribution", "melee", "talents" },
    { "PALADIN", { 5, 5, 5 }, nil, "retribution", "melee", "talents", true },
    { "SHAMAN", { 0, 0, 0 }, nil, "enhancement", "melee", "levelling" },
    { "SHAMAN", { 30, 0, 1 }, nil, "elemental", "caster", "talents" },
    { "SHAMAN", { 0, 0, 31 }, nil, "restoration", "healer", "talents" },
    { "SHAMAN", { 15, 15, 0 }, nil, "enhancement", "melee", "talents", true },
    { "PRIEST", { 0, 0, 0 }, nil, "shadow", "caster", "levelling" },
    { "PRIEST", { 21, 30, 0 }, nil, "holy", "healer", "talents" },
    { "PRIEST", { 31, 0, 0 }, nil, "discipline", "healer", "talents" },
    { "PRIEST", { 5, 0, 31 }, nil, "shadow", "caster", "talents" },
    { "DRUID", { 0, 0, 0 }, nil, "balance", "caster", "levelling" },
    { "DRUID", { 0, 31, 0 }, nil, "feral", "melee", "talents" },
    { "DRUID", { 0, 31, 0 }, { role = "tank" }, "feral", "tank", "talents" },
    { "DRUID", { 0, 0, 20 }, nil, "restoration", "healer", "talents" },
    { "DRUID", { 0, 0, 20 }, { spec = "feral", role = "tank" }, "feral", "tank", "chosen" },
    { "HUNTER", { 0, 0, 0 }, nil, "beastmastery", "ranged", "levelling" },
    { "HUNTER", { 0, 31, 20 }, nil, "marksmanship", "ranged", "talents" },
    { "MAGE", { 0, 0, 0 }, nil, "frost", "caster", "levelling" },
    { "MAGE", { 0, 31, 0 }, nil, "fire", "caster", "talents" },
    { "WARLOCK", { 0, 0, 10 }, nil, "destruction", "caster", "talents" },
    -- A choice the class cannot make changes nothing: a mage is no tank, a rogue has no fury.
    { "MAGE", { 0, 31, 0 }, { role = "tank" }, "fire", "caster", "talents" },
    { "ROGUE", { 8, 0, 0 }, { spec = "fury", role = "healer" }, "assassination", "melee", "talents" },
    { "WARRIOR", { 0, 31, 0 }, { spec = "protection" }, "protection", "tank", "chosen" },
    { "WARRIOR", { 0, 0, 31 }, { role = "melee" }, "protection", "melee", "talents" },
  }

  for _, row in ipairs(ROWS) do
    local class, spent, over, spec, role, source, tied = unpack(row, 1, 7)
    local label = ("%s %s%s: %s %s"):format(class, spent and table.concat(spent, "/") or "no answer",
      over and (" chosen " .. tostring(over.spec) .. "/" .. tostring(over.role)) or "", spec, role)
    it(label, function()
      local r = S.Resolve(class, spent and read(class, spent) or nil, over)
      assert.equal(spec, r.spec)
      assert.equal(role, r.role)
      assert.equal(source, r.source)
      assert.equal(tied or nil, r.tied)
    end)
  end

  it("says the points per tree, the client's name for the spec's tree and a caster's school", function()
    local r = S.Resolve("MAGE", read("MAGE", { 3, 0, 20 }))
    assert.same({ 3, 0, 20 }, r.points)
    assert.equal("Tree3", r.name)
    assert.equal("FROST", r.school)
    assert.is_nil(S.Resolve("MAGE", nil).name)
    assert.is_nil(S.Resolve("TINKER", {}))
  end)

  it("hands on each tree's icon as the client gives it, and which tree is the spec's", function()
    local r = S.Resolve("ROGUE", { { line = 38, spent = 12, name = "Combat", icon = 132090 },
      { line = 253, spent = 0, name = "Assassination", icon = 132292 }, { line = 39, spent = 0, icon = "x" } })
    assert.same({ [1] = 132292, [2] = 132090 }, r.icons)
    assert.equal(2, r.at)
    assert.same({}, S.Resolve("ROGUE", nil).icons)
  end)

  it("reads a read's points as whole numbers, never under nothing, and leaves out what it cannot read", function()
    local r = S.Resolve("WARRIOR", { { line = 256, spent = 7.9 }, { line = 26, spent = -3 }, "junk", { line = 999, spent = 50 } })
    assert.same({ 0, 7, 0 }, r.points)
    assert.equal("fury", r.spec)
  end)

  it("names the roles a class may weigh for", function()
    assert.same({ "melee", "tank" }, S.RolesOf("WARRIOR"))
    assert.same({ "melee", "caster", "healer", "tank" }, S.RolesOf("DRUID"))
    assert.same({ "caster" }, S.RolesOf("MAGE"))
    assert.same({ "ranged" }, S.RolesOf("HUNTER"))
  end)

  it("finds the spec a player names by its key or the client's name for its tree", function()
    local names = { "Arms", "Fury", "Schutz" }
    assert.equal("fury", S.SpecNamed("WARRIOR", "FURY", names))
    assert.equal("protection", S.SpecNamed("WARRIOR", "schutz", names))
    assert.equal("arms", S.SpecNamed("WARRIOR", "arms"))
    assert.is_nil(S.SpecNamed("WARRIOR", "shadow", names))
    assert.is_nil(S.SpecNamed("WARRIOR", ""))
  end)
end)
