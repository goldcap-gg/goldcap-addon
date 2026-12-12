local helper = require("spec.spec_helper")

-- Core/ForeverLootNames.lua (what looted sources are called), the farm session's level, class, group
-- and instance, and whether ended sessions are shared (forever.farmShare). The client is faked; what
-- its tooltip and group calls answered in the game is in Core/ForeverLootNames.lua's header.
describe("names, the group and sharing (WoW: Forever)", function()
  local KEYS = { "GetNumLootItems", "GetLootSlotType", "GetLootSlotLink", "GetLootSlotInfo", "GetLootSourceInfo",
    "IsFishingLoot", "C_Map", "C_Item", "C_Timer", "C_TooltipInfo", "UnitGUID", "UnitName", "UnitExists", "UnitLevel",
    "UnitClassBase", "GetNumGroupMembers", "IsInInstance", "GetInstanceInfo", "GetLocale", "GetTime", "issecretvalue" }
  local BOAR = "Creature-0-1-1-2-3100-0000AA"
  local LICH = "Creature-0-1-289-2-10508-0000AB"
  local HERB = "GameObject-0-1-1-2-1618-0000AC"
  local saved, GC, db, sources, tips, tipsAsked, units, inst, members, now, locale, printed, secret

  local function load()
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/ForeverScan.lua", "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverLoot.lua",
        "Core/ForeverLootNames.lua", "Core/ForeverFarm.lua", "Core/FarmView.lua", "Services/FarmClient_Camelot.lua" }) do
      helper.loadModule(f, GC)
    end
    GC.Print = function(line) printed[#printed + 1] = line end
    GC.db = db
    GC.ForeverScan.Init(db, { passport = function() return { interface = 16001, region = 90, realm = "Forever" } end })
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    secret = setmetatable({}, { __index = function() error("a secret value was touched") end })
    sources, tips, tipsAsked, printed, now, locale = { BOAR }, { [BOAR] = "Elder Mottled Boar" }, 0, {}, 100, "enUS"
    units, inst, members = { player = "Thandor Ironvein" }, nil, 0
    db = { settings = { sniper = {} }, foreverNames = { v = 1, locale = "enUS", names = { [4604] = "Forest Mushroom Cap" } } }
    _G.issecretvalue = function(v) return rawequal(v, secret) end
    _G.GetNumLootItems = function() return #sources end
    _G.GetLootSlotType = function() return 2 end
    _G.GetLootSourceInfo = function(i) return sources[i], 5 end
    _G.IsFishingLoot = function() return false end
    _G.C_TooltipInfo = { GetHyperlink = function(link)
      tipsAsked = tipsAsked + 1
      local name = tips[link:match("^unit:(.+)$")]
      return name and { lines = { { leftText = name } } } or nil
    end }
    _G.C_Map = { GetBestMapForUnit = function() return 1411 end, GetMapInfo = function() return { mapType = 3 } end }
    _G.C_Timer = nil
    _G.UnitGUID = function() return "Player-1-00C1ADCA" end
    _G.UnitExists = function(u) return units[u] ~= nil end
    _G.UnitName = function(u) return units[u] end
    _G.UnitLevel = function() return 17 end
    _G.UnitClassBase = function() return "ROGUE", 4 end
    _G.GetNumGroupMembers = function() return members end
    _G.IsInInstance = function() return inst ~= nil, inst and "party" or "none" end
    _G.GetInstanceInfo = function()
      if inst then return "Scholomance", "party", 1, "Normal", 5, 0, false, inst, 3 end
      return "Kalimdor", "none", 0, "", 0, 0, false, 1, 0
    end
    _G.GetLocale = function() return locale end
    _G.GetTime = function() return now end
    load()
  end)

  after_each(function() for _, k in ipairs(KEYS) do _G[k] = saved[k] end end)

  local function loot(...)
    sources = { ... }
    GC.ForeverLoot.OnLootReady()
    GC.ForeverLoot.OnLootClosed()
  end
  local function cast(target, id)
    GC.ForeverLootNames.OnCastSent(target, id)
    GC.ForeverLootNames.OnCastSucceeded(id)
  end
  local function kept() return db.foreverSourceNames end
  local function names() return kept().names end

  describe("what a source is called", function()
    it("keeps a creature's name, asked once an id, and no place outside an instance", function()
      loot(BOAR)
      loot("Creature-0-1-1-2-3100-0000BB")
      assert.same({ v = 1, locale = "enUS", names = { ["c:3100"] = "Elder Mottled Boar" }, at = {}, instances = {} }, kept())
      assert.equal(1, tipsAsked)
    end)

    it("asks an unanswered creature once a session, and writes nothing for it or for a secret", function()
      tips = { [LICH] = secret }
      loot(BOAR); loot(BOAR); loot(LICH)
      assert.same({}, names())
      assert.equal(2, tipsAsked)
    end)

    it("keeps the instance a source was looted in, with its name and the most players it takes", function()
      inst, tips[LICH] = 289, "Rattlegore"
      loot(LICH)
      assert.same({ ["c:10508"] = 289 }, kept().at)
      assert.same({ [289] = { n = "Scholomance", size = 5 } }, kept().instances)
    end)

    it("names an object by the cast that opened it, and by no other", function()
      cast("Peacebloom", "Cast-1")
      now = 100.3
      loot(HERB)
      assert.same({ ["o:1618"] = "Peacebloom" }, names())
      local others = {
        function() cast("Late", "Cast-2"); now = now + 0.6 end,
        function() GC.ForeverLootNames.OnCastSent("Broken off", "Cast-3") end,
        function() GC.ForeverLootNames.OnCastSent("Other", "Cast-4"); GC.ForeverLootNames.OnCastSucceeded("Cast-5") end,
        function() cast("", "Cast-6") end,
        function() cast(secret, "Cast-7") end,
      }
      for _, before in ipairs(others) do
        GC.ForeverLoot.Slash("clear")
        before()
        loot(HERB)
        assert.same({}, names())
      end
      cast("Two of them", "Cast-8")
      loot(HERB, "GameObject-0-1-1-2-1731-0000AD")
      assert.same({}, names())
    end)

    it("never keeps a player's or a pet's name", function()
      units.target, units.party1, units.partypet1 = "Mirelle Dawnsong", "Bram Holt", "Fluffkin"
      for i, who in ipairs({ "Mirelle", "Mirelle-Forever", "Thandor Ironvein", "Bram Holt", "Fluffkin" }) do
        cast(who, "Cast-" .. i)
        loot(HERB)
      end
      units = { player = "Thandor Ironvein", target = secret }
      cast("Anyone", "Cast-9")
      loot(HERB)
      tips["Player-1-00C1FFFF"], tips["Pet-0-1-1-2-1860-0000AE"] = "Mirelle Dawnsong", "Fluffkin"
      loot("Player-1-00C1FFFF", "Pet-0-1-1-2-1860-0000AE")
      assert.same({}, names())
      assert.equal(0, tipsAsked)
    end)

    it("starts again in another language, stops at 3,000 names, and follows /gc loot", function()
      loot(BOAR)
      locale, tips[BOAR] = "deDE", "Alter Scheckeneber"
      loot(BOAR)
      assert.equal("deDE", kept().locale)
      assert.same({ ["c:3100"] = "Alter Scheckeneber" }, names())
      for i = 1, 2999 do names()["o:" .. i] = "x" end
      tips[LICH] = "Rattlegore"
      loot(LICH)
      assert.is_nil(names()["c:10508"])
      GC.ForeverLoot.Slash("clear")
      assert.is_nil(kept())
      GC.ForeverLoot.Slash("off")
      loot(BOAR)
      assert.is_nil(kept())
    end)

    it("leaves the item names and the loot rows as they were", function()
      local items = db.foreverNames
      loot(BOAR)
      assert.same({ ["c:3100:1411"] = "1,5,17,17,0;" }, db.foreverLoot.rows)
      locale = "deDE"
      loot(BOAR)
      GC.ForeverLoot.Slash("clear")
      assert.equal(items, db.foreverNames)
      assert.same({ v = 1, locale = "enUS", names = { [4604] = "Forest Mushroom Cap" } }, db.foreverNames)
    end)
  end)

  describe("a farm session", function()
    local FC
    local function farm(at)
      FC = GC.FarmClient
      FC.OnLootOpen(at)
      FC.OnLootClosed()
      return FC.Record().cur
    end

    it("keeps the level, the class and the largest group; alone is 1", function()
      local s = farm(1000)
      assert.same({ 17, "ROGUE", 1 }, { s.lvl, s.class, s.party })
      assert.is_nil(s.inst)
      members = 4; farm(1010)
      members = 2; farm(1020)
      assert.equal(4, s.party)
    end)

    it("keeps the instance only when every loot was in it", function()
      inst = 289
      local s = farm(1000)
      farm(1010)
      assert.equal(289, s.inst)
      inst = nil; farm(1020)
      assert.is_nil(s.inst)
      inst = 289; farm(1030)
      assert.is_nil(s.inst)
    end)

    it("writes nothing the client did not answer, and claims no group for a session begun before", function()
      _G.UnitLevel, _G.UnitClassBase = nil, function() return secret end
      _G.GetNumGroupMembers = function() return secret end
      local s = farm(1000)
      assert.same({}, { s.lvl, s.class, s.party, s.inst })
      members, inst = 3, 289
      _G.GetNumGroupMembers = function() return members end
      farm(1010)
      assert.is_nil(s.party)
      assert.is_nil(s.inst)
      assert.is_truthy(GC.ForeverFarm.Totals(s, FC.Price, "best"))
    end)
  end)

  describe("sharing", function()
    local function login(lootIntro)
      load()
      return GC.FarmClient.MaybeShareIntro(lootIntro)
    end

    it("is off until the line was printed, then on, and says it once", function()
      assert.is_nil(GC.ForeverScan.Prefs().farmShare)
      local at
      GC.Print = function(line) printed[#printed + 1] = line; at = db.forever.farmShare end
      assert.is_true(GC.FarmClient.MaybeShareIntro())
      assert.is_nil(at)
      assert.is_true(db.forever.farmShare)
      assert.is_truthy(printed[1]:find("never with your character's name", 1, true))
      assert.is_truthy(printed[1]:find("Turn it off in Settings > LOOT.", 1, true))
      assert.is_false(login())
      assert.equal(1, #printed)
    end)

    it("stays off when the line could not be printed", function()
      GC.Print = function() error("no chat yet") end
      pcall(GC.FarmClient.MaybeShareIntro)
      assert.is_nil(db.forever.farmShare)
    end)

    it("waits for another login when the loot counter's first line was printed at this one", function()
      assert.is_false(GC.FarmClient.MaybeShareIntro(true))
      assert.is_false(GC.FarmClient.MaybeShareIntro(false)) -- a loading screen later
      assert.is_nil(db.forever.farmShare)
      assert.is_true(login(false))
    end)

    it("is never turned back on by the addon", function()
      GC.FarmClient.SetShare(false)
      for _ = 1, 3 do assert.is_false(login()) end
      GC.ForeverLoot.Slash("on")
      assert.is_false(db.forever.farmShare)
      assert.same({ "Loot counting is on." }, printed)
    end)

    it("goes off with /gc loot off, which says so, and is not offered while the counter is off", function()
      GC.FarmClient.SetShare(true)
      GC.ForeverLoot.Slash("off")
      assert.is_false(db.forever.farmShare)
      assert.same({ "Loot counting is off. Type /gc loot clear to remove what was recorded. Farm sessions are no longer shared." }, printed)
      db.forever.farmShare = nil -- turned off before this version
      assert.is_false(login())
      assert.is_nil(db.forever.farmShare)
    end)
  end)
end)
