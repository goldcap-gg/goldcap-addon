local helper = require("spec.spec_helper")

-- GoldCap/Services/HeroClient_Camelot.lua's live service and the tooltip's kept verdicts, on the
-- client's calls as fakes: a timer that runs when the spec moves time on (a frame is 1/60 s), a
-- debugprofilestop that moves a millisecond each time it is read, a GetTime the spec sets, and the
-- HERO tab as a double that records what it is handed.
describe("HERO's live service", function()
  local GC, HC, db, saved, timers, t, ms, renders, bags, printed, frames, linkReads, infoAsked, holdInfo
  local FRAME = 1 / 60
  local KEYS = { "C_Item", "UnitLevel", "UnitClass", "GetInventoryItemLink", "C_TooltipInfo", "GetItemStats",
    "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_STAMINA_SHORT", "GetMoney", "ForeverLevelingBiS_API", "C_Timer",
    "debugprofilestop", "GetTime", "CreateFrame", "GetCritChance", "UnitAttackPower", "UnitRangedAttackPower",
    "UnitStat", "GetAttackPowerForStat", "GetRangedAttackPowerForStat", "GetCritChanceFromStat", "issecretvalue" }
  -- Forty heads, the strongest 1040, and ten chest pieces, the strongest 2010; a ring worn for the
  -- tooltip's cases.
  local INFO = {}
  for n = 1, 40 do INFO[1000 + n] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = n } } end
  for n = 1, 10 do INFO[2000 + n] = { loc = "INVTYPE_CHEST", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = n } } end
  INFO[3001] = { loc = "INVTYPE_FINGER", class = 4, sub = 0, stats = { ITEM_MOD_STRENGTH_SHORT = 2 } }
  INFO[3002] = { loc = "INVTYPE_FINGER", class = 4, sub = 0, stats = { ITEM_MOD_STRENGTH_SHORT = 5 } }
  local function lots()
    local items = {}
    for id in pairs(INFO) do if id < 3000 then items[id] = (id % 97 + 10) .. "00:0:0:0" end end
    return items
  end

  local function idOf(s) return tonumber(tostring(s):match("item:(%d+)")) end
  -- Runs every timer due within `dt` seconds, in time order.
  local function advance(dt)
    local stop = t + dt + 1e-9
    while true do
      local k
      for i, tm in ipairs(timers) do
        if tm.at <= stop and (not k or tm.at < timers[k].at) then k = i end
      end
      if not k then break end
      local tm = table.remove(timers, k)
      t = math.max(t, tm.at)
      tm.fn()
    end
    t = stop - 1e-9
  end
  local function load()
    local gc = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/Game.lua", "Core/ForeverFold.lua", "Core/ForeverGear.lua", "Core/ForeverScan.lua",
        "Core/ForeverUpgrades.lua", "Core/HeroIndex.lua", "Core/HeroEngine.lua", "Core/HeroSchedule.lua",
        "Services/HeroClient_Camelot.lua" }) do
      helper.loadModule(f, gc)
    end
    gc.Print = function(m) printed[#printed + 1] = m end
    gc.ForeverScan.Init(db, { passport = function() return { interface = 16001, region = 90, realm = "Forever" } end })
    return gc
  end
  local function last() return renders[#renders] end
  local function bestOf(r)
    local out = {}
    for _, s in ipairs(r.slots) do out[s.group] = s.best.itemID end
    return out
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    timers, t, ms, renders, bags, printed, frames, linkReads, infoAsked, holdInfo = {}, 100, 0, {}, 0, {}, {}, 0, {}, {}
    _G.C_Item = {
      GetItemInfoInstant = function(id)
        local it = INFO[id]
        if it then return id, "Armor", "Leather", it.loc, 0, it.class, it.sub end
      end,
      GetItemInfo = function(s)
        local id = idOf(s)
        infoAsked[id] = (infoAsked[id] or 0) + 1
        if INFO[id] and not holdInfo[id] then return "Piece", "|Hitem:" .. id .. "|h[Piece " .. id .. "]|h", 2, 20, 18 end
      end,
      GetItemStats = function(s) return INFO[idOf(s)] and INFO[idOf(s)].stats or nil end,
      RequestLoadItemDataByID = function() end,
    }
    _G.UnitLevel = function() return 20 end
    _G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
    _G.GetInventoryItemLink = function() linkReads = linkReads + 1 return nil end
    _G.C_TooltipInfo = { GetHyperlink = function()
      return { lines = { { leftText = "Piece", leftColor = { r = 1, g = 1, b = 1 } } } }
    end }
    _G.GetItemStats, _G.GetMoney, _G.ForeverLevelingBiS_API = nil, nil, nil
    for _, k in ipairs({ "GetCritChance", "UnitAttackPower", "UnitRangedAttackPower", "UnitStat", "GetAttackPowerForStat",
        "GetRangedAttackPowerForStat", "GetCritChanceFromStat", "issecretvalue" }) do
      _G[k] = nil
    end
    _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_STAMINA_SHORT = "Strength", "Stamina"
    _G.C_Timer = { After = function(s, fn) timers[#timers + 1] = { at = t + (s > 0 and s or FRAME), fn = fn } end }
    _G.debugprofilestop = function() ms = ms + 1; return ms end
    _G.GetTime = function() return t end
    _G.CreateFrame = function()
      local f = { events = {} }
      function f.RegisterEvent(self, e) self.events[e] = true end
      function f.UnregisterEvent(self, e) self.events[e] = nil end
      function f.SetScript(self, name, fn) self[name] = fn end
      frames[#frames + 1] = f
      return f
    end
    db = { foreverScan = { fold = { region = 90, realm = "Forever", at = 5000, items = {} },
      gear = { v = 2, at = 5000, items = lots() } } }
    GC = load()
    HC = GC.HeroClient
    GC.Hero = {
      Render = function(r) renders[#renders + 1] = r end,
      OnBags = function() bags = bags + 1 end,
      OnFlbChanged = function() HC.OnFlbChanged() end,
    }
  end)

  after_each(function() for _, k in ipairs(KEYS) do _G[k] = saved[k] end end)

  it("opens with the first frame's work done, then paints each answer as it comes, the last a fresh build's", function()
    local r = HC.Open()
    assert.is_true(r.working)
    assert.is_true(r.partial)                             -- handed over mid-job
    assert.is_true(r.loading > 0)
    assert.same({}, renders)                              -- the tab paints what Open hands it
    -- Current, at once on the same engine, answers whole, without the marks of a job under way.
    local now = HC.Current()
    assert.is_nil(now.working)
    assert.is_nil(now.partial)
    assert.equal(0, now.loading)
    advance(10)
    assert.is_true(#renders >= 1, "answers as they come: " .. #renders)
    local done = last()
    assert.is_nil(done.working)
    assert.is_nil(done.polling)
    assert.is_nil(done.partial)
    assert.equal(0, done.loading)
    assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(done))
    assert.equal(5000, done.at)
    assert.equal("goldcap", done.source)
    -- The same answer as a build of its own, on another session's engine.
    local fresh = load().ForeverUpgrades.Current()
    done.working, done.polling = nil, nil
    assert.same(fresh, done)
    assert.same(done, HC.Result())
  end)

  it("weighs nothing while hidden: a scan, a change or an item only mark it, and says no count", function()
    HC.Open()
    advance(10)
    HC.Close()
    local painted, read = #renders, ms
    db.foreverScan.gear = { v = 2, at = 5000, items = { [1040] = "100:0:0:0" } }   -- a new scan
    HC.OnScan("scan")
    HC.Request("change")
    HC.OnItemInfo(1040)
    advance(10)
    assert.equal(painted, #renders)
    assert.equal(read, ms)                                -- not a step taken
    assert.same({}, printed)
    -- Opened: the new scan, at once.
    HC.Open()
    advance(10)
    assert.same({ HEAD = 1040 }, bestOf(last()))
  end)

  it("weighs a scan the tab is up for and says the count in chat once done, once per count", function()
    HC.Open()
    advance(10)
    HC.OnScan("scan")
    assert.same({}, printed)
    advance(10)
    assert.same({ "Upgrades for your gear on the auction house: 2. Type /gc upgrades to see them." }, printed)
    HC.OnScan("late")
    advance(10)
    assert.equal(1, #printed)                             -- the same count, not said again
  end)

  it("listens for the bags only while the tab is up, and tells the tab when they change", function()
    local f = assert(HC._events)
    assert.is_nil(f.events.BAG_UPDATE_DELAYED)
    HC.Open()
    assert.is_true(f.events.BAG_UPDATE_DELAYED)
    f.OnEvent(f, "BAG_UPDATE_DELAYED")
    assert.equal(1, bags)
    HC.Close()
    assert.is_nil(f.events.BAG_UPDATE_DELAYED)
    f.OnEvent(f, "BAG_UPDATE_DELAYED")
    assert.equal(1, bags)
  end)

  it("weighs again for an item the last answer waits on, and gives up on one that never answers", function()
    holdInfo[1040] = true
    HC.Open()
    advance(0.5)
    local r = last()
    assert.is_true(r.loadingIds[1040])
    assert.same({ HEAD = 1039, CHEST = 2010 }, bestOf(r))
    -- An item it does not wait on asks for nothing; the one it does, a job.
    local asked = infoAsked[1040]
    HC.OnItemInfo(999)
    advance(0.4)
    assert.equal(asked, infoAsked[1040])
    HC.OnItemInfo(1040)
    advance(0.4)
    assert.is_true(infoAsked[1040] > asked)
    -- It never answers: a few more asks, then the service stops, and says so.
    advance(60)
    assert.is_true(infoAsked[1040] <= asked + 1 + 15, "asked " .. infoAsked[1040])
    local quiet = infoAsked[1040]
    advance(60)
    assert.equal(quiet, infoAsked[1040])
    assert.equal(1, last().loading)
    assert.is_nil(last().working)
    assert.is_nil(last().polling)
    -- Opened again, it is asked again, and now it answers.
    holdInfo[1040] = nil
    HC.Close()
    HC.Open()
    advance(1)
    assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(last()))
    assert.equal(0, last().loading)
  end)

  it("weighs again when Forever Leveling BiS says its answers moved, through the tab", function()
    local scored, onChanged = 0, {}
    _G.ForeverLevelingBiS_API = {
      version = 4,
      GetSpec = function() return "arms", "twohand", "WARRIOR" end,
      ScoreItem = function(link) scored = scored + 1; return idOf(link) % 1000 end,
      OnChanged = function(fn) onChanged[#onChanged + 1] = fn end,
    }
    HC.Open()
    advance(10)
    assert.equal("flbis", last().source)
    assert.equal(1, #onChanged)
    local before = scored
    onChanged[1]()
    advance(10)
    assert.is_true(scored > before, "scored again")
    assert.equal("flbis", last().source)
  end)

  it("weighs by GoldCap's weights at once where Forever Leveling BiS scored nothing, until its key moves", function()
    local scored, onChanged = 0, {}
    _G.ForeverLevelingBiS_API = {
      version = 4,
      GetSpec = function() return "arms", "twohand", "WARRIOR" end,
      ScoreItem = function() scored = scored + 1; return nil end,
      OnChanged = function(fn) onChanged[#onChanged + 1] = fn end,
    }
    local r = GC.ForeverUpgrades.Current()
    assert.equal("goldcap", r.source)
    assert.equal("arms", r.flbSpec)
    assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(r))
    local first = scored
    assert.is_true(first > 0)
    -- Gold moves: weighed by GoldCap's at once, Forever Leveling BiS not asked again.
    _G.GetMoney = function() return 500 end
    r = GC.ForeverUpgrades.Current()
    assert.equal("goldcap", r.source)
    assert.equal(first, scored)
    assert.equal("goldcap", HC.Open().source)              -- the tab's job: the same
    advance(10)
    assert.equal("goldcap", HC.Result().source)
    assert.equal(first, scored)
    -- It says its answers moved: asked again.
    onChanged[1]()
    GC.ForeverUpgrades.Current()
    assert.equal(2 * first, scored)
  end)

  describe("the tooltip's verdict", function()
    local RING = "|cff1eff00|Hitem:3002|h[Band]|h|r"
    local worn
    before_each(function()
      worn = "|cffffffff|Hitem:3001|h[Old Band]|h|r"
      _G.GetInventoryItemLink = function(_, slot)
        linkReads = linkReads + 1
        if slot == 11 or slot == 12 then return worn end
      end
    end)
    -- A verdict weighed: it reads what is worn; one kept reads nothing.
    local function weighed(fn)
      local before = linkReads
      local lines = fn()
      return linkReads > before, lines
    end

    it("keeps a verdict whose every read answered for VERDICT_S, by the piece's item string", function()
      local fresh, lines = weighed(function() return GC.ForeverUpgrades.TooltipVerdict(RING) end)
      assert.is_true(fresh)
      assert.equal("Upgrade: +3 Strength over your Old Band", lines[1].text)
      local again, kept = weighed(function() return GC.ForeverUpgrades.TooltipVerdict("|Hitem:3002|h[Band]|h") end)
      assert.is_false(again)                                -- the same item string, another link
      assert.same(lines, kept)
      t = t + 1.4
      assert.is_false((weighed(function() return GC.ForeverUpgrades.TooltipVerdict(RING) end)))
      t = t + 0.2
      assert.is_true((weighed(function() return GC.ForeverUpgrades.TooltipVerdict(RING) end)))
      -- A piece with nothing to say is kept too.
      assert.is_true((weighed(function() return GC.ForeverUpgrades.TooltipVerdict("|Hitem:1001|h[Cap]|h") end)))
      assert.is_false((weighed(function() return GC.ForeverUpgrades.TooltipVerdict("|Hitem:1001|h[Cap]|h") end)))
    end)

    it("weighs again after a change HERO is told of, a level, or Forever Leveling BiS's key", function()
      local function fresh() return (weighed(function() return GC.ForeverUpgrades.TooltipVerdict(RING) end)) end
      assert.is_true(fresh())
      assert.is_false(fresh())
      HC.Request("change")                                  -- gold or gear, hidden as it is
      assert.is_true(fresh())
      assert.is_false(fresh())
      _G.UnitLevel = function() return 21 end
      assert.is_true(fresh())
      assert.is_false(fresh())
      _G.ForeverLevelingBiS_API = { version = 1 }           -- another table of its
      assert.is_true(fresh())
      assert.is_false(fresh())
    end)

    it("keeps no verdict a read had no answer for yet, nor any without GetTime", function()
      INFO[3009] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }    -- no stats for the worn ring yet
      finally(function() INFO[3009] = nil end)
      worn = "|cffffffff|Hitem:3009|h[Plain Band]|h|r"
      local function fresh() return (weighed(function() return GC.ForeverUpgrades.TooltipVerdict(RING) end)) end
      assert.is_true(fresh())
      assert.is_true(fresh())
      worn = "|cffffffff|Hitem:3001|h[Old Band]|h|r"
      _G.GetTime = nil
      assert.is_true(fresh())
      assert.is_true(fresh())
    end)

    it("never keeps a verdict asked with a driver of its own", function()
      local reads = 0
      local d = {
        level = function() return 20 end,
        classFile = function() return "WARRIOR" end,
        equipped = function(slot) reads = reads + 1; return (slot == 11 or slot == 12) and "item:3001" or nil end,
        instant = function(id) local it = INFO[id]; if it then return it.loc, it.class, it.sub end end,
        info = function() return 1, "[x]" end,
        stats = function(s) return INFO[idOf(s)].stats end,
      }
      GC.ForeverUpgrades.TooltipVerdict(RING, d, { STR = 1 })
      local first = reads
      GC.ForeverUpgrades.TooltipVerdict(RING, d, { STR = 1 })
      assert.equal(2 * first, reads)
    end)
  end)
end)
