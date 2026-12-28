local helper = require("spec.spec_helper")

-- Core/ForeverLootNames.lua (what looted sources are called), the farm session's level, class, group
-- and instance, what it looted by kind and where, and whether sessions are shared
-- (forever.farmShare). The client is faked; what its tooltip and group calls answered in the game is
-- in Core/ForeverLootNames.lua's header. The place on the map is not measured in the game yet.
describe("names, the group and sharing (WoW: Forever)", function()
  local KEYS = { "GetNumLootItems", "GetLootSlotType", "GetLootSlotLink", "GetLootSlotInfo", "GetLootSourceInfo",
    "IsFishingLoot", "C_Map", "C_Item", "C_Timer", "C_TooltipInfo", "UnitGUID", "UnitName", "UnitExists", "UnitLevel",
    "UnitClassBase", "GetProfessions", "GetProfessionInfo", "GetNumGroupMembers", "IsInInstance", "GetInstanceInfo", "GetLocale", "GetTime", "issecretvalue" }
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

    it("keeps the skill the player gathers with, what a tool or a race adds to it included", function()
      -- name, texture, rank, maxRank, numSpells, spellOffset, skillLine, rankModifier
      local book = { [6] = { "Mining", 1, 150, 225, 2, 0, 186, 5 }, [7] = { "Herbalism", 1, 80, 150, 1, 0, 182, 0 },
        [8] = { "Skinning", 1, 200, 225, 1, 0, 393, 0 } }
      local first, second = 6, 7
      _G.GetProfessions = function() return first, second end
      _G.GetProfessionInfo = function(index) return unpack(book[index]) end
      local s = farm(1000)
      assert.same({ mining = 155, herbalism = 80 }, s.sk)
      book[6][3] = 151; farm(1010)
      assert.same({ mining = 156, herbalism = 80 }, s.sk)
      -- The second slot alone, under the skill line of the profession's first tier.
      first, second, book[7][7] = nil, 7, 2944
      farm(1020)
      assert.same({ herbalism = 80 }, s.sk)
    end)

    it("says nothing of a skill the player has not learned or the client does not tell", function()
      _G.GetProfessions, _G.GetProfessionInfo = nil, nil
      assert.is_nil(farm(1000).sk)
      _G.GetProfessions = function() return 8 end
      _G.GetProfessionInfo = function() return "Skinning", 1, 200, 225, 1, 0, 393, 0 end
      assert.is_nil(farm(1010).sk)
      _G.GetProfessionInfo = function() return "Mining", 1, secret, 225, 1, 0, 186, secret end
      assert.is_nil(farm(1020).sk)
      _G.GetProfessionInfo = function() return "Mining", 1, 40, 75, 1, 0, 186, secret end
      assert.same({ mining = 40 }, farm(1030).sk)
      _G.GetProfessionInfo = function() error("not now") end
      assert.same({ mining = 40 }, farm(1040).sk)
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

  describe("what a session looted, and where", function()
    local BOAR2 = "Creature-0-1-1-2-3100-0000BB"
    local SKINNING, PICK_POCKET = 8613, 921
    local best, maps, spot, askedMap, recorderFirst

    -- C_Map as Blizzard's documentation has it: a Vector2DMixin, or nil.
    local function vector(x, y) return { x = x, y = y, GetXY = function(self) return self.x, self.y end } end

    before_each(function()
      best, maps, askedMap, recorderFirst = 1411, { [1411] = { mapType = 3, parentMapID = 12 } }, nil, true
      spot = function() return vector(0.4351, 0.2) end
      _G.C_Map = {
        GetBestMapForUnit = function() return best end,
        GetMapInfo = function(id) return maps[id] end,
        GetPlayerMapPosition = function(id, unit)
          assert.equal("player", unit)
          askedMap = id
          return spot()
        end,
      }
    end)

    -- One loot window as the client sends it to the recorder's frame and the session's, in either order.
    local function open(...)
      sources = { ... }
      for _ = 1, 2 do -- LOOT_READY, LOOT_OPENED
        if recorderFirst then GC.ForeverLoot.OnLootReady() end
        GC.FarmClient.OnLootOpen(1000)
        if not recorderFirst then GC.ForeverLoot.OnLootReady() end
      end
      GC.ForeverLoot.OnLootClosed()
      GC.FarmClient.OnLootClosed()
      now = now + 5
      return GC.FarmClient.Record().cur
    end
    local function by(spell, ...)
      GC.ForeverLoot.OnSpellSucceeded(spell)
      return open(...)
    end

    it("counts a corpse once, opened again or not", function()
      open(BOAR)
      local s = open(BOAR)
      assert.same({ m = 1, s = 0, n = 0 }, s.k)
      assert.same({ ["1411:87:40:m:3100"] = 1 }, s.pts)
      assert.equal(2, s.loots)
    end)

    it("counts every corpse of one window, and one whose slots come at LOOT_OPENED", function()
      assert.same({ m = 2, s = 0, n = 0 }, open(BOAR, BOAR2, BOAR).k)
      sources = {}
      GC.FarmClient.OnLootOpen(1000)
      sources = { LICH }
      GC.FarmClient.OnLootOpen(1000)
      assert.equal(3, GC.FarmClient.Record().cur.k.m)
    end)

    it("counts a corpse then skinned as both, and a picked pocket as a creature looted", function()
      open(BOAR)
      local s = by(SKINNING, BOAR)
      assert.same({ m = 1, s = 1, n = 0 }, s.k)
      assert.same({ ["1411:87:40:m:3100"] = 1, ["1411:87:40:s:3100"] = 1 }, s.pts)
      assert.same({ m = 2, s = 1, n = 0 }, by(PICK_POCKET, LICH).k)
    end)

    it("counts a herb as an object, and fishing as nothing", function()
      local s = open(HERB)
      assert.same({ m = 0, s = 0, n = 1 }, s.k)
      assert.same({ ["1411:87:40:n:1618"] = 1 }, s.pts)
      _G.IsFishingLoot = function() return true end
      open("GameObject-0-1-1-2-35591-0000AF")
      assert.same({ m = 0, s = 0, n = 1 }, s.k)
      assert.same({ ["1411:87:40:n:1618"] = 1 }, s.pts)
    end)

    it("counts the same with the recorder first, last or off", function()
      for _, setup in ipairs({ function() end, function() recorderFirst = false end,
          function() GC.ForeverLoot.Slash("off") end }) do
        db.forever, db.foreverLoot = nil, nil
        load()
        recorderFirst = true
        setup()
        open(BOAR, BOAR2)
        local s = by(SKINNING, BOAR)
        assert.same({ m = 2, s = 1, n = 0 }, s.k)
        assert.same({ ["1411:87:40:m:3100"] = 2, ["1411:87:40:s:3100"] = 1 }, s.pts)
        if db.forever.lootOff then
          assert.is_nil(db.foreverLoot)
        else
          assert.same({ ["c:3100:1411"] = "2,10,17,17,0;", ["s:3100:1411:8613"] = "1,5,17,17,0;" }, db.foreverLoot.rows)
        end
      end
    end)

    it("settles the window's spell once, however late LOOT_OPENED comes", function()
      GC.ForeverLoot.OnSpellSucceeded(SKINNING)
      sources = { BOAR }
      GC.FarmClient.OnLootOpen(1000)
      now = now + 1
      GC.FarmClient.OnLootOpen(1000)
      assert.same({ m = 0, s = 1, n = 0 }, GC.FarmClient.Record().cur.k)
    end)

    it("adds up one spot and keeps another apart, to half a percent", function()
      open(BOAR)
      spot = function() return vector(0.4349, 0.2) end
      open(BOAR2)
      spot = function() return vector(1, 0) end
      assert.same({ ["1411:87:40:m:3100"] = 2, ["1411:200:0:m:10508"] = 1 }, open(LICH).pts)
    end)

    it("asks a micro map's zone for the place", function()
      best, maps[2000] = 2000, { mapType = 5, parentMapID = 1411 }
      assert.same({ ["1411:87:40:m:3100"] = 1 }, open(BOAR).pts)
      assert.equal(1411, askedMap)
    end)

    it("keeps the count and no spot where the client gives no place", function()
      local none = {
        function() spot = function() return nil end; inst = 289 end,
        function() best = nil end,
        function() spot = function() return secret end end,
        function() spot = function() return vector(secret, secret) end end,
        function() spot = function() return vector(0, 0) end end,
        function() spot = function() return vector(1.2, 0.5) end end,
        function() spot = function() error("not in this client") end end,
        function() _G.C_Map.GetPlayerMapPosition = nil end,
      }
      for i, setup in ipairs(none) do
        best, inst = 1411, nil
        spot = function() return vector(0.4351, 0.2) end
        GC.FarmClient.Reset()
        setup()
        local s = open(("Creature-0-1-1-2-3100-00%04d"):format(i))
        assert.same({ 1, { m = 1, s = 0, n = 0 } }, { s.loots, s.k }, "case " .. i)
        assert.is_nil(s.pts, "case " .. i)
      end
    end)

    it("leaves a source the client will not name uncounted, and the rest of the window counted", function()
      _G.issecretvalue = function(v) return rawequal(v, secret) or v == LICH end -- a secret string reads as a string
      assert.same({ m = 1, s = 0, n = 0 }, open(LICH, BOAR).k)
    end)

    it("keeps 400 spots a session, and past that only those there count on", function()
      local Farm = GC.ForeverFarm
      local s = open(BOAR)
      for i = 1, 450 do Farm.Sources(s, { { kind = "m", id = 5000 + i } }, 1411, 0.5, 0.5) end
      local n = 0
      for _ in pairs(s.pts) do n = n + 1 end
      assert.equal(400, n)
      assert.is_nil(s.pts["1411:100:100:m:5400"])
      Farm.Sources(s, { { kind = "m", id = 5001 }, { kind = "m", id = 5450 } }, 1411, 0.5, 0.5)
      assert.equal(2, s.pts["1411:100:100:m:5001"])
      assert.is_nil(s.pts["1411:100:100:m:5450"])
      assert.equal(453, s.k.m)
    end)

    it("keeps both when the session ends, in a record of the same version", function()
      open(BOAR)
      GC.FarmClient.Reset()
      local r = GC.FarmClient.Record()
      assert.equal(1, r.v)
      assert.same({ m = 1, s = 0, n = 0 }, r.past[1].k)
      assert.same({ ["1411:87:40:m:3100"] = 1 }, r.past[1].pts)
    end)

    it("leaves a session begun before kinds were kept without them", function()
      local s = open(BOAR)
      s.k, s.pts = nil, nil
      open(BOAR2)
      GC.ForeverFarm.Sources(s, { { kind = "m", id = 3100 } }, 1411, 0.5, 0.5)
      assert.same({}, { s.k, s.pts })
      assert.equal(2, s.loots)
      GC.FarmClient.Reset()
      assert.is_truthy(GC.ForeverFarm.Totals(GC.FarmClient.Record().past[1], GC.FarmClient.Price, "best"))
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
      assert.is_truthy(printed[1]:find("Where to farm > My farms", 1, true))
      assert.is_truthy(printed[1]:find("Turn it off in Settings > Loot and farm.", 1, true))
      assert.is_truthy(GC.ForeverFarm.ShareText():find("the spots on the map where you looted", 1, true))
      assert.is_truthy(GC.ForeverFarm.ShareText():find("mining and herbalism skill", 1, true))
      assert.is_false(login())
      assert.equal(1, #printed)
    end)

    it("says nothing again to a player an older line has told", function()
      db.forever = { farmShare = true }
      assert.is_false(login())
      assert.same({}, printed)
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
