local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- GoldCap/Dev/HeroProf.lua: the HERO profiler of a dev build. It fills the hooks table the engine
-- holds (GC.HeroProf) in place, counts each millisecond in one phase only, keeps the first build
-- after a load apart, and its probes write keys, labels and counts, never Forever Leveling BiS's
-- weights or scores. A release never loads it (spec/camelot_toc_spec.lua); there the hooks stay off.
describe("the HERO profiler (dev build)", function()
  local GC, P, now, frames, restore, saved
  local KEYS = { "debugprofilestop", "GoldCapDB", "UnitClass", "UnitLevel", "C_Timer", "C_Item", "C_Container",
    "GetInventoryItemLink", "C_ClassTalents", "C_Traits", "ForeverLevelingBiS_API", "CreateFrame", "issecretvalue",
    "GetSpellCritChance", "GetSpellBonusHealing", "UnitPowerMax", "GetDodgeChance", "InCombatLockdown",
    "GetCombatRatingBonusForCombatRatingValue", "C_TooltipInfo", "MANA_PER_INTELLECT", "INTELLECT_BREAK",
    "ITEM_MOD_HIT_RATING_SHORT" }

  local function fire(event)
    for _, f in ipairs(frames) do
      local s = W.state(f)
      if s.events and s.events[event] and s.scripts.OnEvent then s.scripts.OnEvent(f, event) end
    end
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    restore = W.install()
    frames = {}
    local make = _G.CreateFrame
    _G.CreateFrame = function(...)
      local f = make(...)
      frames[#frames + 1] = f
      return f
    end
    now = 1000
    _G.debugprofilestop = function() return now end
    _G.GoldCapDB = {}
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.UnitLevel = function() return 19 end
    _G.C_Timer = { After = function() end }
    GC = helper.loadModule("Core/ForeverGear.lua")
    GC.slashHandlers = {}
    GC.Print = function() end
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    P = GC.HeroProf
    helper.loadModule("Dev/HeroProf.lua", GC)
  end)

  after_each(function()
    restore()
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  it("fills the engine's own hooks table in place, and turns it on at login", function()
    assert.equal(P, GC.HeroProf)
    assert.is_false(P.on)
    assert.is_function(P.Push)
    fire("PLAYER_LOGIN")
    assert.is_true(P.on)
    local db = _G.GoldCapDB.heroProf
    assert.equal(1, db.v)
    assert.equal(1, #db.sessions)
    assert.equal("build", db.sessions[1].engine)
    assert.equal("ROGUE", db.sessions[1].class)
  end)

  it("counts each millisecond in the innermost phase open, and keeps the first build apart", function()
    fire("PLAYER_LOGIN")
    P.Reason("show")
    P.BuildStart()
    P.Push("walk"); now = now + 10
    P.Push("score"); now = now + 4
    P.Push("tooltip"); now = now + 3
    P.Pop(); now = now + 1
    P.Pop(); now = now + 2
    P.Pop()
    P.Count("lots", 12)
    P.BuildEnd({ loading = 3, slots = { 1, 2 }, source = "goldcap" })
    local s = _G.GoldCapDB.heroProf.sessions[1]
    assert.same({ walk = 12, score = 5, tooltip = 3 }, s.first.phases)
    assert.equal(20, s.first.ms)
    assert.equal("show", s.first.reason)
    assert.same({ lots = 12 }, s.first.counts)
    assert.equal(3, s.first.loading)
    assert.equal(2, s.first.slots)
    -- A second build, asked by the gold carried: the first stays the first.
    P.Reason("money")
    P.BuildStart(); now = now + 60
    P.BuildEnd({ slots = {} })
    assert.equal("show", s.first.reason)
    assert.equal("money", s.last.reason)
    assert.same({ show = 1, money = 1 }, s.byReason)
    assert.equal(2, s.builds)
    assert.equal(60, s.maxMs)
    -- Each was one frame: one over 16 ms, one over 50.
    assert.same({ n = 2, over16 = 2, over50 = 1, over100 = 0, maxMs = 60 }, s.frames)
  end)

  it("counts a build spread over frames by its steps, and an opening by what asked", function()
    fire("PLAYER_LOGIN")
    P.Open()
    P.Reason("iteminfo")
    P.BuildStart()
    P.Step(6); P.Step(7)
    now = now + 400
    P.BuildEnd({})
    P.Close()
    local s = _G.GoldCapDB.heroProf.sessions[1]
    assert.equal(2, s.first.steps)
    assert.equal(7, s.first.stepMs)
    assert.same({ n = 2, over16 = 0, over50 = 0, over100 = 0, maxMs = 7 }, s.frames)
    assert.equal(1, #s.opens)
    assert.same({ iteminfo = 1 }, s.opens[1].byReason)
  end)

  it("times a real build's phases and counts the lots it decodes", function()
    fire("PLAYER_LOGIN")
    local items = { [101] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } }
    local driver = {
      level = function() return 20 end, classFile = function() return "WARRIOR" end,
      equipped = function() return nil end,
      instant = function(id) local it = items[id]; if it then return it.loc, it.class, it.sub end end,
      info = function(str) return 1, "[" .. str .. "]" end,
      stats = function() return { ITEM_MOD_STRENGTH_SHORT = 3 } end,
      usable = function() return true end, requestLoad = function() end,
    }
    -- The engine Build runs, loaded after the login that tagged the session "build".
    helper.loadModule("Core/HeroIndex.lua", GC)
    helper.loadModule("Core/HeroEngine.lua", GC)
    P.BuildStart()
    GC.ForeverUpgrades.Build({ v = 2, at = 1, items = { [101] = "100:0:0:0 200:0:0:5" } }, driver, { STR = 1 })
    P.BuildEnd({})
    local s = _G.GoldCapDB.heroProf.sessions[1]
    assert.equal(2, s.first.counts.lots)
    assert.equal(1, s.first.counts.build)
    for _, phase in ipairs({ "walk", "score", "select" }) do assert.is_number(s.first.phases[phase], phase) end
  end)

  it("reads the stat keys worn and carried, the talent points per tree, and Forever Leveling BiS's spec without its weights", function()
    _G.GetInventoryItemLink = function(_, slot) return slot == 5 and "item:3001" or nil end
    _G.C_Item = {
      GetItemInfoInstant = function(link) return 3001, "Armor", "Leather", link == "item:3001" and "INVTYPE_CHEST" or "" end,
      GetItemStats = function() return { ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_CRIT_RATING_SHORT = 1 } end,
    }
    _G.C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
      GetContainerItemLink = function() return "item:4444" end }
    _G.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
    _G.C_Traits = {
      GetConfigInfo = function() return { treeIDs = { 70 } } end,
      GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, skillLineID = 253, orderIndex = 1, displayName = "Assassination" },
        { groupID = 2, skillLineID = 38, orderIndex = 2, displayName = "Combat" } } end,
      GetGroupCurrencyInfo = function() return { { traitNodeGroupID = 2, currencyInfos = { { spent = 9, spentInTree = 9 } } } } end,
    }
    _G.ForeverLevelingBiS_API = { version = 4,
      GetSpec = function() return "combat", "dualwield", "ROGUE" end,
      GetWeights = function() return { agi = 2.5, str = 1 }, { source = "model", fromLevel = 10, toLevel = 19 } end,
      GetSpecLines = function() return { { spec = "combat", setup = "dualwield", weights = "model", compare = "worn", label = "Combat" } } end,
      GetHit = function() return nil end }
    local slash
    fire("PLAYER_LOGIN")
    slash = GC.slashHandlers.heroprof
    slash()
    local db = _G.GoldCapDB.heroProf
    assert.equal(1, #db.statKeys.items)
    assert.equal("worn 5", db.statKeys.items[1].where)
    assert.equal(1, db.statKeys.union.ITEM_MOD_CRIT_RATING_SHORT.n)
    assert.same({ { groupID = 1, skillLineID = 253, order = 1, name = "Assassination" },
      { groupID = 2, skillLineID = 38, order = 2, name = "Combat", spent = 9, inTree = 9 } }, db.talents.trees)
    assert.equal("combat", db.flbis.spec)
    assert.equal("model", db.flbis.source)
    assert.equal("Combat", db.flbis.lines[1].label)
    for _, v in pairs(db.flbis) do
      if type(v) == "table" then
        for _, w in pairs(v) do assert.is_not.equal(2.5, w) end
      end
      assert.is_not.equal(2.5, v)
    end
  end)

  -- The stat weights work's probe: every character sheet read as a word, a secret never kept as a
  -- value, read out of combat only; the spec, role and GoldCap's weights the client resolved; the
  -- stat keys the session's pieces answered, with an Equip line's green words for a key not seen yet.
  it("reads the weights work's calls as words, the spec and weights, and the stat keys' census", function()
    local SECRET = {}
    _G.issecretvalue = function(v) return v == SECRET end
    _G.GetSpellCritChance = function() return 6.5 end
    _G.GetSpellBonusHealing = function() return SECRET end
    _G.UnitPowerMax = function() error("no") end
    _G.GetDodgeChance = function() return nil end
    _G.GetCombatRatingBonusForCombatRatingValue = function(r, v) return r == 6 and v / 10 or nil end
    _G.MANA_PER_INTELLECT, _G.INTELLECT_BREAK = 15, 20
    _G.ITEM_MOD_HIT_RATING_SHORT = "Hit"
    _G.C_TooltipInfo = { GetHyperlink = function()
      return { lines = { { leftText = "Belt", leftColor = { r = 1, g = 1, b = 1 } },
        { leftText = "Equip: Improves your chance to hit by 1%.", leftColor = { r = 0, g = 1, b = 0 } } } }
    end }
    local inCombat = true
    _G.InCombatLockdown = function() return inCombat end
    GC.ForeverUpgrades._Kept = function()
      return {}, { ["item:5001"] = { ITEM_MOD_HIT_RATING_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 4 },
        ["item:5002"] = { ITEM_MOD_STAMINA_SHORT = 2 } }, {}, {}, {}
    end
    GC.HeroClient = {
      Spec = function() return { spec = "fury", role = "melee", source = "talents", points = { 0, 21, 0 },
        names = { "Arms", "Fury", "Protection" }, answered = true } end,
      Weigh = function() return { role = "melee", derived = true, weights = { STR = 1.2, AGI = 0.4 }, from = { STR = "measured" } } end,
      Driver = function() return { readSheet = function() return { level = 20, int = 40, sp = {} }, true end } end,
    }
    fire("PLAYER_LOGIN")
    GC.slashHandlers.heroprof()
    local w = _G.GoldCapDB.heroProf.weights
    assert.is_true(w.combat)
    assert.is_nil(w.reads, "nothing read in combat")
    assert.same({ "fury", "melee", "talents", 21 }, { w.spec.spec, w.spec.role, w.spec.source, w.spec.points[2] })
    assert.same({ STR = 1.2, AGI = 0.4 }, w.weighs.weights)
    inCombat = false
    GC.slashHandlers.heroprof()
    w = _G.GoldCapDB.heroProf.weights
    assert.equal("number", w.reads.GetSpellCritChance)
    assert.equal("secret", w.reads.GetSpellBonusHealing)
    assert.equal("error", w.reads["UnitPowerMax,player,0"])
    assert.equal("nil", w.reads.GetDodgeChance)
    assert.equal("absent", w.reads.GetManaRegen)
    assert.equal(10, w.ratings[6])
    assert.equal("nil", w.ratings[8])
    assert.same({ MANA_PER_INTELLECT = 15, INTELLECT_BREAK = 20 }, w.globals)
    assert.same({ level = "number", int = "number", sp = "table" }, w.sheet)
    assert.is_true(w.whole)
    local census = _G.GoldCapDB.heroProf.statCensus.keys
    assert.same({ n = 1, sample = "item:5001", text = "Hit", value = 1,
      lines = { "Equip: Improves your chance to hit by 1%." } }, census.ITEM_MOD_HIT_RATING_SHORT)
    assert.equal(2, census.ITEM_MOD_STAMINA_SHORT.n)
    assert.is_nil(census.ITEM_MOD_STAMINA_SHORT.lines)
    for _, v in pairs(w.reads) do assert.is_string(v) end
  end)
end)
