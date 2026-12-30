local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroModels.lua: GoldCap's own weights for a caster, a healer, a tank and a cat, from
-- the character sheet's numbers, each worked by hand below; and GC.ForeverUpgrades.Weigh, which picks
-- the model for the character's role.
describe("HeroModels", function()
  local GC, U, M

  before_each(function()
    GC = helper.loadModule("Core/ForeverGear.lua")
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    helper.loadModule("Core/HeroSpec.lua", GC)
    helper.loadModule("Core/HeroModels.lua", GC)
    U, M = GC.ForeverUpgrades, GC.HeroModels
  end)

  local FROST = { spec = "frost", role = "caster", school = "FROST" }
  local function caster40()
    return { level = 40, sp = { [2] = 40, [3] = 40, [4] = 40, [5] = 50, [6] = 40, [7] = 40 }, int = 120, spi = 80,
      mana = 2000, regenBase = 10, regenCast = 1, regenSpiritPer = 0.1, spellCrit = 0.06, spellCritPerInt = 0.0003,
      spellHit = 1, manaPerInt = 15 }
  end

  it("sets K so the typical caster's and healer's intellect is 1 point, and a tank's stamina", function()
    local mage = M.Weigh("caster", "MAGE", FROST, nil)
    assert.near(1, mage.weights.INT, 1e-6)
    assert.near(1, M.Weigh("healer", "PRIEST", { school = "HOLY" }, nil).weights.INT, 1e-6)
    assert.near(1, M.Weigh("tank", "WARRIOR", nil, nil).weights.STA, 1e-6)
    assert.near(0.5772999, M.K.caster, 1e-6)
    assert.near(0.1995300, M.K.healer, 1e-6)
  end)

  -- Nothing read (unit stats restricted, nothing kept): every weight a default, from the typical
  -- character of the role, the stats it does not weigh at the class's defaults.
  it("weighs a caster by its typical numbers when the client answers nothing, and says so", function()
    local m = M.Weigh("caster", "MAGE", FROST, nil)
    assert.equal("role", m.kind)
    for token, from in pairs(m.from) do assert.equal("default", from, token) end
    assert.same({ 0.5, 0.005, 2 }, { m.weights.STA, m.weights.ARMOR, m.weights.DPS })
    assert.equal(m.weights.SP, m.weights.FROST)
    assert.is_nil(m.weights.FIRE)
    assert.is_nil(m.weights.HEAL)
    assert.is_nil(m.computed.STA)
    assert.is_true(m.computed.INT)
  end)

  -- E = 10 x 40 + 50 (frost) = 450; a crit 50% more, at 6%: a % of crit 450 x 0.005 / 1.03; the
  -- cycle's mana 2000 + 1 x 30 + 10 x 15 = 2180, counted at half.
  it("works out a caster's weights from the character sheet, by hand", function()
    local m = M.Weigh("caster", "MAGE", FROST, caster40())
    local K = M.K.caster
    local crit = 450 * 0.005 / 1.03
    local share = 0.5 / 2180
    assert.near(K, m.weights.SP, 1e-6)
    assert.near(K, m.weights.FROST, 1e-6)
    assert.near(K * crit, m.weights.SPELLCRIT, 1e-5)
    assert.near(K * (0.03 * crit + 450 * share * 15), m.weights.INT, 1e-5)
    assert.near(K * 450 * share * 0.1 * 15, m.weights.SPI, 1e-5)
    assert.near(K * 450 * share * 9, m.weights.MP5, 1e-5)
    assert.near(K * 450 * 0.01 / 0.97, m.weights.SPELLHIT, 1e-5)
    for _, token in ipairs({ "SP", "SPELLCRIT", "INT", "SPI", "MP5", "SPELLHIT" }) do
      assert.equal("measured", m.from[token], token)
    end
    -- Spell hit at the floor (4% less 3% is the floor's 1%) is worth nothing more.
    local capped = caster40()
    capped.spellHit = 3
    assert.is_nil(M.Weigh("caster", "MAGE", FROST, capped).weights.SPELLHIT)
    -- No intellect rule from the client: its mana per point is GoldCap's (15), and says so.
    local bare = caster40()
    bare.manaPerInt = nil
    assert.equal("default", M.Weigh("caster", "MAGE", FROST, bare).from.INT)
  end)

  it("weighs a healer by its healing, spell power for both, a quarter for damage alone, and no hit", function()
    local sheet = caster40()
    sheet.heal = 60
    local m = M.Weigh("healer", "PRIEST", { spec = "holy", role = "healer", school = "HOLY" }, sheet)
    local K = M.K.healer
    assert.near(K, m.weights.HEAL, 1e-6)
    assert.near(K * 0.25, m.weights.SP, 1e-6)
    assert.is_nil(m.weights.SPELLHIT)
    assert.is_nil(m.weights.HOLY)
    local E, share = 20 * 40 + 60, 0.75 / 2180
    assert.near(K * (0.03 * E * 0.005 / 1.03 + E * share * 15), m.weights.INT, 1e-5)
    -- "of Magic" (spell power) counts for healing and damage; "of Healing" for its own numbers.
    local magic = U.Score({ ITEM_MOD_SPELL_POWER_SHORT = 5 }, m.weights)
    assert.near(5 * K * 1.25, magic, 1e-5)
  end)

  -- A tank's effective health: health over what lands of a same-level mob's swings after its misses
  -- (5%, the sheet's), dodges, parries and blocks (a block stops the block value of a hit 5% of the
  -- health), after the armour's cut. Stamina 1; the rest what ten more move it, over stamina's.
  it("weighs a tank by its effective health, a stat at what ten more move it, threat beside", function()
    local sheet = { level = 40, hp = 2500, hpPerSta = 10, armor = 3000, armorDR = 0.4, armorDRPer = 0.0001,
      dodge = 5, parry = 5, block = 5, blockValue = 40, shield = true, dodgePerAgi = 0.05, defense = 200 }
    local melee = { STR = 1, AGI = 0.4, AP = 0.5, DPS = 7 }
    local m = M.Weigh("tank", "WARRIOR", { spec = "protection", role = "tank" }, sheet, melee)
    local function eh(x)
      local avoid = (x.miss + x.dodge + x.parry) / 100
      local blocked = x.block / 100 * math.min(1, x.blockValue / (0.05 * x.hp))
      local dr = 0.4 + (x.armor - 3000) * 0.0001
      return x.hp / ((1 - avoid - blocked) * (1 - dr))
    end
    local function step(over)
      local x = { hp = 2500, armor = 3000, dodge = 5, parry = 5, block = 5, blockValue = 40, miss = 5 }
      for k, v in pairs(over) do x[k] = x[k] + v end
      return (eh(x) - eh({ hp = 2500, armor = 3000, dodge = 5, parry = 5, block = 5, blockValue = 40, miss = 5 })) / 10
    end
    local sta = step({ hp = 100 })
    assert.near(1, m.weights.STA, 1e-6)
    assert.near(step({ armor = 10 }) / sta, m.weights.ARMOR, 1e-5)
    assert.near(step({ dodge = 10 }) / sta, m.weights.DODGE, 1e-5)
    assert.near(step({ block = 10 }) / sta, m.weights.BLOCK, 1e-5)
    assert.near(step({ blockValue = 10 }) / sta, m.weights.BLOCKVALUE, 1e-5)
    -- Ten defense: 0.4% more to dodge, parry, block, and for the mob to miss (its skill 200 against 210).
    assert.near(step({ dodge = 0.4, parry = 0.4, block = 0.4, miss = 0.4 }) / sta, m.weights.DEF, 1e-5)
    assert.near(step({ armor = 20, dodge = 0.5 }) / sta + 0.3 * 0.4, m.weights.AGI, 1e-5)
    assert.near(step({ blockValue = 0.5 }) / sta + 0.3, m.weights.STR, 1e-5)
    assert.near(0.3 * 0.5, m.weights.AP, 1e-6)
    assert.near(0.3 * 7, m.weights.DPS, 1e-6)
    assert.equal("measured", m.from.DODGE)
    -- Without a shield or a parry (a bear): no block, no parry.
    local bear = M.Weigh("tank", "DRUID", { spec = "feral", role = "tank" }, nil, { FERALAP = 0.5, AGI = 1 })
    assert.near(0.3 * 0.5, bear.weights.FERALAP, 1e-6)
    assert.is_nil(bear.weights.PARRY)
    assert.is_nil(bear.weights.BLOCK)
    assert.is_nil(bear.weights.BLOCKVALUE)
    assert.is_true(bear.weights.DODGE > 0)
  end)

  -- A cat: (level x 1 + 280 / 14) DPS before crits, K 7 (a melee class's DPS weight).
  it("weighs a cat by its attack power, crit and hit, at a melee class's worth of a DPS", function()
    local m = M.Weigh("feral", "DRUID", { spec = "feral", role = "melee" },
      { level = 40, ap = 280, crit = 0.1, apPerStr = 2, critPerAgi = 0.0004, meleeHit = 2 })
    local base, perAP = 40 + 20, 1.1 / 14
    assert.near(7 * perAP, m.weights.AP, 1e-5)
    assert.near(7 * perAP, m.weights.FERALAP, 1e-5)
    assert.near(7 * 2 * perAP, m.weights.STR, 1e-5)
    assert.near(7 * (perAP + 0.0004 * base), m.weights.AGI, 1e-5)
    assert.near(7 * base * 0.01, m.weights.CRIT, 1e-5)
    assert.near(7 * base * 1.1 * 0.01 / 0.97, m.weights.HIT, 1e-5)
    assert.is_nil(m.weights.DPS)
    assert.same({ 0.5, 0.01 }, { m.weights.STA, m.weights.ARMOR })
  end)

  it("adds a hunter's ranged attack power, crit and hit to its DPS model", function()
    local dps = { K = 5.6, base = 30, crit = 0.08 }
    local x = M.RangedExtra(dps, "HUNTER", { rangedHit = 1 })
    assert.near(5.6 / 14 * 1.08, x.weights.RAP, 1e-6)
    assert.near(5.6 * 0.3, x.weights.CRIT, 1e-6)
    assert.near(5.6 * 30 * 1.08 * 0.01 / 0.96, x.weights.HIT, 1e-6)
    assert.same({ RAP = "measured", CRIT = "measured", HIT = "measured" }, x.from)
    assert.equal("default", M.RangedExtra(dps, "HUNTER", nil).from.HIT)
    assert.is_nil(M.RangedExtra(dps, "HUNTER", { rangedHit = 4 }).weights.HIT)
  end)

  describe("GC.ForeverUpgrades.Weigh", function()
    local CHAR = { ap = 120, rap = 20, crit = 0.06, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
      critPer = { AGI = 0.0005 } }
    local function driver(class)
      return {
        level = function() return 40 end, classFile = function() return class end,
        equipped = function() return nil end, instant = function() return nil end,
        stats = function() return nil end, char = function() return CHAR end,
      }
    end
    local S
    before_each(function() S = GC.HeroSpec end)

    it("keeps a melee class's DPS model with no talents, its weights as before the roles", function()
      for _, class in ipairs({ "WARRIOR", "ROGUE", "PALADIN", "SHAMAN" }) do
        local d = driver(class)
        local w = U.Weigh(nil, class, d, { read = true })
        assert.equal("melee", w.role, class)
        assert.same(U.ModelFor(d, class, true), w.dps, class)
        assert.same(U.WeightsFor(nil, class, U.ModelFor(d, class, true)), w.weights, class)
        assert.equal(w.dps, w.model)
        assert.equal("measured", w.from.AGI)
      end
    end)

    it("picks the role's model from the spec: a tank, a caster, a healer, a cat, a hunter", function()
      local prot = U.Weigh(nil, "WARRIOR", driver("WARRIOR"), { spec = S.Resolve("WARRIOR", nil, { spec = "protection" }) })
      assert.equal("tank", prot.role)
      assert.is_nil(prot.dps)
      assert.equal("role", prot.model.kind)
      assert.is_true(U.Derived(prot.weights))
      -- Threat from the warrior's own melee weights.
      local melee = U.WeightsFor(nil, "WARRIOR", U.ModelFor(driver("WARRIOR"), "WARRIOR"))
      assert.near(0.3 * melee.DPS, prot.weights.DPS, 1e-5)
      local mage = U.Weigh(nil, "MAGE", driver("MAGE"), {})
      assert.same({ "caster", "role" }, { mage.role, mage.model.kind })
      assert.is_not_nil(mage.weights.FROST)
      local holy = U.Weigh(nil, "PALADIN", driver("PALADIN"), { spec = S.Resolve("PALADIN", { { line = 594, spent = 20 } }) })
      assert.same({ "healer", "role" }, { holy.role, holy.model.kind })
      local cat = U.Weigh(nil, "DRUID", driver("DRUID"), { spec = S.Resolve("DRUID", { { line = 134, spent = 20 } }) })
      assert.same({ "melee", "role" }, { cat.role, cat.model.role == "feral" and "role" or "?" })
      assert.equal("measured", cat.from.STR)
      local bear = U.Weigh(nil, "DRUID", driver("DRUID"), { spec = S.Resolve("DRUID", { { line = 134, spent = 20 } }, { role = "tank" }) })
      assert.equal("tank", bear.model.role)
      local hunter = U.Weigh(nil, "HUNTER", driver("HUNTER"), {})
      assert.equal("ranged", hunter.role)
      assert.is_not_nil(hunter.dps)
      assert.is_not_nil(hunter.weights.RAP)
      assert.equal(hunter.dps.extra.RAP, hunter.weights.RAP)
    end)

    it("hands back the player's own weights whatever the role, with nothing said to come from the character", function()
      local prefs = { weightsV = 4, weights = { MAGE = { INT = 2, SP = 1 } } }
      local w = U.Weigh(prefs, "MAGE", driver("MAGE"), {})
      assert.same({ INT = 2, SP = 1 }, w.weights)
      assert.is_falsy(w.derived)
      assert.same({}, w.from)
    end)

    -- The role says which armour the character is offered (Wants). A paladin that fights by its talents and
    -- heals in dungeons types a healer's numbers, and its cloth comes back with them. One number changed among
    -- a fighter's does not make it a healer: an enhancement shaman's hold spell power as GoldCap has them.
    it("has no fighter's role for the player's own weights that are a healer's or a caster's", function()
      local TREE = { enhancement = 373, retribution = 184, protection = 267, feral = 134 }
      local function role(class, tree, typed, table_)
        local spec = S.Resolve(class, { { line = TREE[tree], spent = 20 } }, nil)
        assert.equal(tree, spec.spec)
        spec.char = "Ana Lane-6949"
        local prefs, ctx = { weightsV = 4 }, U.WeightsCtx(spec)
        local own = table_ or U.Weigh(prefs, class, driver(class), { spec = spec }).weights
        U.SetWeights(prefs, class, ctx, assert(U.ApplyWeights(own, typed)))
        return U.Weigh(prefs, class, driver(class), { spec = spec }).role
      end
      for _, case in ipairs({ { "SHAMAN", "enhancement", "melee" }, { "PALADIN", "retribution", "melee" },
          { "PALADIN", "protection", "tank" }, { "DRUID", "feral", "melee" } }) do
        local class, tree, fights = case[1], case[2], case[3]
        for _, typed in ipairs({ "STA 1", "STR 3", "INT 2 SPI 2", "SP 0.3", "SP 0.7" }) do
          assert.equal(fights, role(class, tree, typed), class .. " " .. typed)
        end
        assert.equal(fights, role(class, tree, "STA 1", U.DEFAULT_WEIGHTS[class]), class .. "'s numbers from before the roles")
        assert.is_nil(role(class, tree, "HEAL 2"), class)
        assert.is_nil(role(class, tree, "HEAL 2 STA 1 SPI 1", {}), class)
        local healer = U.Weigh(nil, class, driver(class), { spec = { spec = "restoration", role = "healer" } }).weights
        assert.is_nil(role(class, tree, "STA 0.6", healer), class .. " by a healer's numbers")
      end
    end)

    it("goes by what the picked stats are for: a spell stat over any a fighter wants, or none of those", function()
      local spec = S.Resolve("SHAMAN", { { line = 373, spent = 20 } }, nil)
      spec.char = "Ana Lane-6949"
      local prefs, ctx = { weightsV = 4 }, U.WeightsCtx(spec)
      local function role() return U.Weigh(prefs, "SHAMAN", driver("SHAMAN"), { spec = spec }).role end
      U.PickStat(prefs, ctx, "STA")
      U.PickStat(prefs, ctx, "SPI")
      assert.equal("melee", role())
      U.PickStat(prefs, ctx, "SP", 0.5)                      -- under what GoldCap's own numbers hold of it
      assert.is_nil(role())
      U.PickStat(prefs, ctx, "STR")
      assert.equal("melee", role())
      U.PickStat(prefs, ctx, "SP", 2)
      assert.is_nil(role())
    end)

    it("rounds what a model sets to the two decimals the window shows, and leaves the defaults", function()
      local m = U.Weigh(nil, "MAGE", driver("MAGE"), {}).model
      local edit = U.EditWeights(nil, "MAGE", m)
      assert.equal(math.floor(m.weights.MP5 * 100 + 0.5) / 100, edit.MP5)
      assert.equal(0.005, edit.ARMOR)
    end)
  end)
end)
