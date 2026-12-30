local helper = require("spec.spec_helper")

-- The stats a player picks for HERO (a tank shaman levelling asked for stamina and spirit, not
-- damage, 22.12): Core/ForeverUpgrades.lua keeps them per character and weighs by them alone,
-- Core/HeroView.lua says what they gain. Through the public functions, on a world of its own: an
-- enhancement shaman with a DPS model, an axe and a shield.
describe("HERO's picked stats", function()
  local GC, U, H, V, saved, worn, given, kinds, lots, money
  local CTX = { char = "Ana Lane-6949", spec = "enhancement", settled = true }
  local NAMES = { "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_SPIRIT_SHORT", "ITEM_MOD_STRENGTH_SHORT",
    "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", "RESISTANCE0_NAME", "GetCoinTextureString", "ForeverLevelingBiS_API" }

  local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) end
  local function stats(sta, spi, str, dps, armor)
    return { ITEM_MOD_STAMINA_SHORT = sta, ITEM_MOD_SPIRIT_SHORT = spi, ITEM_MOD_STRENGTH_SHORT = str,
      ITEM_MOD_DAMAGE_PER_SECOND_SHORT = dps, RESISTANCE0_NAME = armor }
  end
  local HEAD, CHEST = { "INVTYPE_HEAD", 4, 2 }, { "INVTYPE_CHEST", 4, 2 }
  local AXE, STAFF, SHIELD = { "INVTYPE_WEAPON", 2, 0 }, { "INVTYPE_2HWEAPON", 2, 10 }, { "INVTYPE_SHIELD", 4, 6 }

  local driver = {
    instant = function(id) local k = kinds[id]; if k then return k[1], k[2], k[3] end end,
    info = function(link) return 20, "|cff1eff00|Hitem:" .. idOf(link) .. "::::|h[Item " .. idOf(link) .. "]|h|r" end,
    stats = function(link) return given[idOf(link)] end,
    equipped = function(slot) return worn[slot] end,
    level = function() return 25 end,
    classFile = function() return "SHAMAN" end,
    className = function() return "Shaman" end,
    usable = function() return true end,
    money = function() return money end,
    canDualWield = function() return false end,
    char = function()
      return { ap = 180, rap = 60, crit = 0.06, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 }, critPer = { AGI = 0.0005 } }
    end,
  }
  local function lot(id, kind, what, price)
    kinds[id], given[id] = kind, what
    if price then lots.items[id] = price .. ":0:0:0" end
  end
  local function wear(slot, id, kind, what)
    lot(id, kind, what)
    worn[slot] = "item:" .. id
  end
  local function model() return U.ModelFor(driver, "SHAMAN", true) end
  local function result(prefs)
    local m = model()
    local weights = U.WeightsFor(prefs, "SHAMAN", m, CTX)
    local e = H.New(driver)
    e:Sync(lots, weights, false, { model = m })
    while not e:Advance(nil) do end
    local r = e:Result()
    r.model, r.weights, r.source = m, weights, "goldcap"
    return e:Overview(), r
  end
  local function view(prefs, opts)
    local ov, r = result(prefs)
    opts = opts or {}
    opts.r, opts.level, opts.gear = r, 25, driver
    return V.Build(ov, opts)
  end
  local function rowAt(v, slot) return v.bySlot[slot] end
  local function pickBoth()
    local prefs = { weightsV = 4 }
    U.PickStat(prefs, CTX, "STA")
    U.PickStat(prefs, CTX, "SPI")
    return prefs
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(NAMES) do saved[k] = _G[k] end
    _G.GetCoinTextureString = function(c) return c .. "c" end
    _G.ITEM_MOD_STAMINA_SHORT, _G.ITEM_MOD_SPIRIT_SHORT, _G.ITEM_MOD_STRENGTH_SHORT = "Stamina", "Spirit", "Strength"
    _G.ITEM_MOD_DAMAGE_PER_SECOND_SHORT, _G.RESISTANCE0_NAME = "Damage Per Second", "Armor"
    GC = helper.loadModule("Core/ForeverGear.lua", {})
    for _, f in ipairs({ "ForeverUpgrades", "HeroIndex", "HeroEngine", "HeroSpec", "HeroModels", "HeroView" }) do
      helper.loadModule("Core/" .. f .. ".lua", GC)
    end
    U, H, V = GC.ForeverUpgrades, GC.HeroEngine, GC.HeroView
    worn, given, kinds, money, lots = {}, {}, {}, 2000, { v = 2, at = 100, items = {} }
    wear(1, 901, HEAD, stats(2, nil, 8))
    wear(5, 902, CHEST, stats(2, nil, 8))
    wear(16, 916, AXE, stats(nil, nil, nil, 12))
    wear(17, 917, SHIELD, stats(3, nil, nil, nil, 400))
    lot(101, HEAD, stats(10, 8), 500)
    lot(102, HEAD, stats(6, nil, 14), 200)
    lot(103, HEAD, stats(5, 5), 150)
    lot(201, CHEST, stats(12, 9), 600)
  end)
  after_each(function() for _, k in ipairs(NAMES) do _G[k] = saved[k] end end)

  -- The owner's rogue, 22.12: gloves with 14 crit rating, 1% on their tooltip, were "+14 Critical Strike",
  -- 45.6 points, and beat every other piece on the auction house.
  describe("with a chance among them", function()
    local GLOVES = { "INVTYPE_HAND", 4, 2 }
    local function gloves(str, agi, crit, parry)
      return U.InPercent({ ITEM_MOD_STRENGTH_SHORT = str, ITEM_MOD_AGILITY_SHORT = agi,
        ITEM_MOD_CRIT_RATING_SHORT = crit, ITEM_MOD_PARRY_RATING_SHORT = parry })
    end

    it("count and say 1% for the rating that gives it", function()
      wear(10, 910, GLOVES, gloves(3, 2))
      lot(301, GLOVES, gloves(nil, nil, 14, -15), 749)
      lot(302, GLOVES, gloves(nil, 4), 580)
      local prefs = { weightsV = 4 }
      U.PickStat(prefs, CTX, "AGI")
      U.PickStat(prefs, CTX, "CRIT")
      local ov, r = result(prefs)
      local gains = {}
      for _, s in ipairs(r.slots) do
        if s.group == "HANDS" then
          gains[s.best.itemID] = s.best.gain
          for _, o in ipairs(s.alts) do gains[o.itemID] = o.gain end
          assert.equal(302, s.best.itemID)
        end
      end
      assert.near(2, gains[302], 0.001)
      assert.near(U.PICK_WEIGHTS.CRIT - 2, gains[301], 0.001)
      for _, s in ipairs(ov.slots) do
        if s.slot == 10 then assert.equal(302, s.offer.itemID) end
      end
    end)

    it("read as percents, defense and the rest as they are, a table with none handed back", function()
      _G.ITEM_MOD_CRIT_RATING_SHORT = "Critical Strike"
      local parts = U.DiffParts(U.InPercent({ ITEM_MOD_CRIT_RATING_SHORT = 14, ITEM_MOD_BLOCK_RATING_SHORT = -5,
        ITEM_MOD_HIT_RATING_SHORT = 5, ITEM_MOD_DODGE_RATING_SHORT = 12, ITEM_MOD_HIT_SPELL_RATING_SHORT = 20,
        ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 3 }))
      _G.ITEM_MOD_CRIT_RATING_SHORT = nil
      local said = {}
      for i, part in ipairs(parts) do said[i] = part.text end
      assert.same({ "+3 Stamina", "+1% Critical Strike", "+0.5% HIT", "+2% SPELLHIT", "+5 DEF", "+1% DODGE", "-1% BLOCK" },
        said)
      local plain = stats(3, 4)
      assert.equal(plain, U.InPercent(plain))
    end)

    it("add up exactly over a set of gear, in any order", function()
      local function crit(n) return U.InPercent({ ITEM_MOD_CRIT_RATING_SHORT = n }).ITEM_MOD_CRIT_RATING_SHORT end
      assert.equal(crit(3) + crit(5) + crit(11), crit(11) + crit(3) + crit(5))
      assert.equal(0, crit(3) + crit(5) - crit(5) - crit(3))
    end)
  end)

  describe("kept", function()
    it("per character, a click on, a second click off, whatever the spec, the spec's own weights untouched", function()
      local prefs = { weightsV = 4 }
      U.SetWeights(prefs, "SHAMAN", CTX, { STR = 3 })
      assert.is_true(U.PickStat(prefs, CTX, "STA"))
      U.PickStat(prefs, CTX, "SPI")
      local w = U.WeightsFor(prefs, "SHAMAN", model(), CTX)
      assert.same({ STA = 1, SPI = 1 }, w)
      assert.is_true(U.Picked(w))
      local resto = { char = CTX.char, spec = "restoration", settled = true }
      assert.same({ STA = 1, SPI = 1 }, U.WeightsFor(prefs, "SHAMAN", nil, resto))
      assert.is_false(U.Picked(U.WeightsFor(prefs, "SHAMAN", nil, { char = "Bo Reed-6949", spec = "enhancement" })))
      U.PickStat(prefs, CTX, "STA")
      assert.same({ SPI = 1 }, U.WeightsFor(prefs, "SHAMAN", model(), CTX))
      -- Off: the spec's own weights as they were, the picks remembered.
      U.SetPicks(prefs, CTX, U.Picks(prefs, CTX), false)
      assert.same({ STR = 3 }, U.WeightsFor(prefs, "SHAMAN", model(), CTX))
      assert.same({ SPI = 1 }, (U.Picks(prefs, CTX)))
    end)

    it("at the share the player gives it, a click on the stat still taking it off", function()
      local prefs = pickBoth()
      assert.is_true(U.PickStat(prefs, CTX, "STA", 2))
      assert.same({ STA = 2, SPI = 1 }, (U.Picks(prefs, CTX)))
      U.PickStat(prefs, CTX, "CRIT", 0.5)
      assert.equal(U.PICK_WEIGHTS.CRIT / 2, (U.Picks(prefs, CTX)).CRIT)
      U.PickStat(prefs, CTX, "STA", 1)
      assert.equal(1, (U.Picks(prefs, CTX)).STA)
      U.PickStat(prefs, CTX, "STA")
      assert.is_nil((U.Picks(prefs, CTX)).STA)
    end)

    it("weighs for the spec until the first stat is picked", function()
      local prefs = { weightsV = 4 }
      U.SetPicks(prefs, CTX, {}, true)
      local w, derived = U.WeightsFor(prefs, "SHAMAN", model(), CTX)
      assert.is_true(derived)
      assert.is_false(U.Picked(w))
      assert.is_true(select(2, U.Picks(prefs, CTX)))
    end)

    it("takes a number typed for a picked stat, a reset clears the picks, a saved set takes over", function()
      local prefs = pickBoth()
      U.SetWeights(prefs, "SHAMAN", CTX, U.ApplyWeights(U.EditWeights(prefs, "SHAMAN", model(), CTX), "STA 2"))
      assert.same({ STA = 2, SPI = 1 }, (U.Picks(prefs, CTX)))
      assert.is_nil((prefs.heroChars[CTX.char].sets or {}).enhancement)
      U.SaveSet(prefs, "SHAMAN", CTX, "tank", { STA = 5 })
      U.UseSet(prefs, "SHAMAN", CTX, "tank")
      assert.same({ STA = 5 }, U.WeightsFor(prefs, "SHAMAN", model(), CTX))
      assert.is_false(select(2, U.Picks(prefs, CTX)))
      U.SetPicks(prefs, CTX, U.Picks(prefs, CTX), true)
      assert.same({ STA = 2, SPI = 1 }, U.WeightsFor(prefs, "SHAMAN", model(), CTX))
      U.SetWeights(prefs, "SHAMAN", CTX, nil)
      assert.is_true(select(2, U.WeightsFor(prefs, "SHAMAN", model(), CTX)))
      assert.same({}, (U.Picks(prefs, CTX)))
    end)

    it("keeps nothing while the client names no character", function()
      local prefs = { weightsV = 4 }
      assert.is_false(U.PickStat(prefs, { spec = "enhancement" }, "STA"))
      assert.is_false(U.PickStat(prefs, nil, "STA"))
      assert.same({ weightsV = 4 }, prefs)
    end)

    it("wins over Forever Leveling BiS while a stat is picked, for this character alone", function()
      _G.ForeverLevelingBiS_API = { version = 4, GetSpec = function() return "enhancement" end, ScoreItem = function() return 1 end }
      local prefs = pickBoth()
      assert.same({ "goldcap", "enhancement" }, { U.WeightSource(prefs, CTX) })
      assert.equal("flbis", (U.WeightSource(prefs, { char = "Bo Reed-6949", spec = "enhancement" })))
      U.SetPicks(prefs, CTX, {}, true)
      assert.equal("flbis", (U.WeightSource(prefs, CTX)))
    end)

    it("has a weight for every stat it knows, a point of each primary worth the same", function()
      for _, token in ipairs(U.TOKEN_ORDER) do assert.is_true((U.PICK_WEIGHTS[token] or 0) > 0, token) end
      for _, token in ipairs({ "STR", "AGI", "STA", "INT", "SPI" }) do assert.equal(1, U.PICK_WEIGHTS[token]) end
    end)
  end)

  describe("weighed", function()
    it("buys the most of the picked stats and says the gain in them, the choices ordered by it", function()
      local v = view(pickBoth(), { open = 1 })
      assert.equal("picks", v.figure.kind)
      local head = rowAt(v, 1)
      assert.equal(101, head.offer.itemID)
      assert.equal(16, head.figure)
      local options = {}
      for _, row in ipairs(v.rows) do if row.kind == "option" then options[#options + 1] = row.offer.itemID end end
      assert.same({ 101, 103 }, options)
      -- The plate: what each picked stat gains over the whole set, and the DPS it costs beside.
      assert.same({ { "Stamina", 18 }, { "Spirit", 17 } },
        { { v.plate.picks[1].name, v.plate.picks[1].change }, { v.plate.picks[2].name, v.plate.picks[2].change } })
      assert.is_true(v.plate.after < v.plate.now)
      assert.is_true(v.plate.pct < 0)
    end)

    it("orders a slot's choices by the picked stats when the set could not afford the strongest", function()
      money = 750
      local v = view(pickBoth(), { open = 1 })
      local options = {}
      for _, row in ipairs(v.rows) do
        if row.kind == "option" and not row.star then options[#options + 1] = row.figure end
      end
      for i = 2, #options do assert.is_true(options[i - 1] >= options[i]) end
    end)

    it("says points, not DPS, for a table of the player's own, with the DPS still beside", function()
      local prefs = { weightsV = 4 }
      U.SetWeights(prefs, "SHAMAN", CTX, { STA = 1, SPI = 0.5 })
      local v = view(prefs)
      assert.equal("points", v.figure.kind)
      assert.equal(12, rowAt(v, 1).figure)
      assert.is_nil(v.plate.picks)
      assert.is_true(v.plate.now ~= nil and v.plate.after < v.plate.now)
      -- GoldCap's own weights: the DPS as before.
      assert.equal("dps", view({ weightsV = 4 }).figure.kind)
    end)

    it("never trades the weapon it fights with for a weaker one, unless weapon damage is picked too", function()
      lot(301, AXE, stats(9, 9, nil, 5), 100)
      local prefs = pickBoth()
      assert.is_nil(rowAt(view(prefs), 16))
      -- As good as the one worn, or nearly: offered.
      lots = { v = 2, at = 101, items = lots.items }
      lot(302, AXE, stats(3, 3, nil, 11.6), 100)
      assert.equal(302, rowAt(view(prefs), 16).offer.itemID)
      -- A staff stands against the axe and the shield's stats together.
      lots = { v = 2, at = 102, items = {} }
      lot(303, STAFF, stats(9, 9, nil, 8), 100)
      assert.is_nil(rowAt(view(prefs), 16))
      lot(304, STAFF, stats(9, 9, nil, 16), 100)
      lots.at = 103
      assert.equal(304, rowAt(view(prefs), 16).offer.itemID)
      -- With weapon damage picked the player weighs it: 7 points of it against 18 of the rest.
      U.PickStat(prefs, CTX, "DPS")
      lots = { v = 2, at = 104, items = {} }
      lot(305, AXE, stats(20, 20, nil, 10), 100)
      assert.equal(305, rowAt(view(prefs), 16).offer.itemID)
    end)

    -- "Stamina and spirit", and mostly cloth offered to a shaman in leather (a player, 23.12). A healer's
    -- picks ask for a healer's gear, whatever the talents say.
    it("offers no cloth to a character that fights in leather, unless the picks are for spells", function()
      lots.items = {}
      lot(501, { "INVTYPE_ROBE", 4, 1 }, stats(9, 9), 100)
      lot(502, CHEST, stats(5, 5), 200)
      local function chest(prefs, role)
        local w = U.Weigh(prefs, "SHAMAN", driver, { spec = { spec = CTX.spec, char = CTX.char, role = role } })
        local e = H.New(driver)
        e:Sync(lots, w.weights, false, { role = w.role })
        while not e:Advance(nil) do end
        for _, s in ipairs(e:Result().slots) do if s.group == "CHEST" then return s.best.itemID end end
      end
      local prefs = pickBoth()
      assert.equal(502, chest(prefs, "melee"))
      assert.equal(501, chest(prefs, "healer"))
      U.PickStat(prefs, CTX, "HEAL")
      assert.equal(501, chest(prefs, "melee"))
    end)

    it("weighs again when the same numbers become picks", function()
      lot(301, AXE, stats(9, 9, nil, 5), 100)
      local prefs, m = pickBoth(), model()
      local e = H.New(driver)
      local function best(weights)
        e:Sync(lots, weights, false, { model = m })
        while not e:Advance(nil) do end
        for _, s in ipairs(e:Result().slots) do if s.group == "MAINHAND" then return s.best and s.best.itemID end end
      end
      assert.equal(301, best({ STA = 1, SPI = 1 }))
      assert.is_nil(best(U.WeightsFor(prefs, "SHAMAN", m, CTX)))
    end)
  end)

  describe("said", function()
    local function tip(id, prefs)
      local m = model()
      local lines = U.TooltipVerdict("item:" .. id, driver, U.WeightsFor(prefs, "SHAMAN", m, CTX), { model = m })
      return lines and helper.plain(lines[1].text) or nil
    end

    it("leads an item's tooltip with the picked stats, the DPS after them", function()
      assert.equal("Upgrade: +8 Stamina, +8 Spirit, -1.2 DPS (-8 Strength) over your Item 901", tip(101, pickBoth()))
    end)

    it("says when a piece has none of the picked stats", function()
      lot(105, HEAD, stats(nil, nil, 20))
      assert.equal("Not an upgrade: none of the stats you picked", tip(105, pickBoth()))
    end)

    it("lists the picked stats first in a piece's card, then everything else it changes, then the DPS", function()
      local v = view(pickBoth())
      local parts = V.CardStats(rowAt(v, 1), v.figure, driver)
      local out = {}
      for i, p in ipairs(parts) do out[i] = ("%s %s"):format(p.name, p.value) end
      assert.same({ "Stamina 8", "Spirit 8", "Strength -8" }, { out[1], out[2], out[3] })
      assert.is_truthy(out[4]:match("^Your DPS %-1%.21"))
      assert.is_nil(out[5])
    end)

    it("writes a whole gain whole, and a part of a point with its decimal", function()
      assert.equal("+16", V.FigureText(16, "picks"))
      assert.equal("+2.5", V.FigureText(2.5, "picks"))
      assert.equal("+16.0", V.FigureText(16))
      assert.equal("+16 points", V.FigureWords("picks", 16))
    end)
  end)

  describe("/gc weights only", function()
    local prints, prefs, refreshed
    local function slash(rest) prints = {}; U.SlashWeights(rest) end
    before_each(function()
      prefs, refreshed = { weightsV = 4 }, 0
      GC.Print = function(text) prints[#prints + 1] = helper.plain(text) end
      GC.ForeverScan = { Prefs = function() return prefs end }
      GC.HeroClient = { ClassFile = function() return "SHAMAN" end, Driver = function() return driver end,
        Weigh = function() return { model = model(), ctx = CTX } end }
      GC.Hero = { RefreshIfShown = function() refreshed = refreshed + 1 end }
    end)

    it("picks exactly the stats named and says so", function()
      slash("only sta SPI")
      assert.same({ STA = 1, SPI = 1 }, (U.Picks(prefs, CTX)))
      assert.is_true(select(2, U.Picks(prefs, CTX)))
      assert.same({ "HERO now looks for: Stamina, Spirit" }, prints)
      assert.equal(1, refreshed)
      slash("only AGI")
      assert.same({ AGI = 1 }, (U.Picks(prefs, CTX)))
      slash("reset")
      assert.is_false(select(2, U.Picks(prefs, CTX)))
    end)

    it("changes nothing for a word that is no stat, and asks for stats when none is named", function()
      slash("only STA luck")
      assert.same({}, (U.Picks(prefs, CTX)))
      assert.is_truthy(prints[1]:match("^Unknown stat luck%."))
      slash("only")
      assert.same({ "Name the stats you want, for example /gc weights only STA SPI" }, prints)
      assert.equal(0, refreshed)
    end)
  end)
end)
