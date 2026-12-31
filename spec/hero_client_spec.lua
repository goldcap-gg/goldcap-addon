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
    "UnitStat", "GetAttackPowerForStat", "GetRangedAttackPowerForStat", "GetCritChanceFromStat", "issecretvalue",
    "C_Container" }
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

  it("takes an empty answer for an item without stats only once the client has loaded the item", function()
    local d = HC.Driver()
    INFO[3901] = { loc = "INVTYPE_TRINKET", class = 4, sub = 0, stats = {} }
    holdInfo[3901] = true
    assert.is_nil(d.stats("item:3901"))
    INFO[3901].stats = { ITEM_MOD_STRENGTH_SHORT = 2 }              -- it has, and it says something
    holdInfo[3901] = nil
    assert.same({ ITEM_MOD_STRENGTH_SHORT = 2 }, d.stats("item:3901"))
    INFO[3902] = { loc = "INVTYPE_TRINKET", class = 4, sub = 0, stats = {} }
    assert.same({}, d.stats("item:3902"))                           -- loaded, and it gives none
    INFO[3901], INFO[3902] = nil, nil
  end)

  -- The client answers a chance in combat rating while its tooltip says percents (GC.ForeverUpgrades.InPercent):
  -- Fletcher's Gloves, 14 and -15, "by 1.0%" each (22.12).
  it("reads an item's chances as the percents its tooltip says, the client's own answer left alone", function()
    local said = { ITEM_MOD_CRIT_RATING_SHORT = 14, ITEM_MOD_PARRY_RATING_SHORT = -15, RESISTANCE0_NAME = 53 }
    INFO[3903] = { loc = "INVTYPE_HAND", class = 4, sub = 2, stats = said }
    assert.same({ ITEM_MOD_CRIT_RATING_SHORT = 1, ITEM_MOD_PARRY_RATING_SHORT = -1, RESISTANCE0_NAME = 53 },
      HC.Driver().stats("item:3903"))
    assert.equal(14, said.ITEM_MOD_CRIT_RATING_SHORT)
    assert.equal(1, HC.Driver().stats("item:3903").ITEM_MOD_CRIT_RATING_SHORT)      -- kept, never turned twice
    INFO[3903] = nil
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

  -- The window's overview: what the bags hold is read as the tab opens and when they change
  -- (BAG_UPDATE_DELAYED), never on a paint, and weighed beside the auction house's pieces.
  it("reads the bags on an open and when they change, and names a better piece there", function()
    INFO[1099] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = 60 } }
    finally(function() INFO[1099] = nil end)
    local walks, held = 0, {}
    _G.C_Container = {
      GetContainerNumSlots = function(bag)
        if bag == 0 then walks = walks + 1 end
        return bag == 0 and 2 or 0
      end,
      GetContainerItemLink = function(_, slot) return held[slot] end,
    }
    assert.is_nil(HC.Overview())                          -- no job yet
    HC.Open()
    advance(10)
    assert.equal(1, walks)
    local function head() return HC.Overview().slots[1] end
    assert.equal(1040, head().offer.itemID)
    assert.equal("goldcap", HC.Overview().source)
    HC.Result()
    assert.equal(1, walks)                                -- an answer read is no walk
    held[1] = "|Hitem:1099|h[Helm]|h"
    local f = HC._events
    f.OnEvent(f, "BAG_UPDATE_DELAYED")
    assert.equal(2, walks)
    advance(10)
    assert.equal("in_bags", head().reason)
    assert.equal(1099, head().bag.itemID)
    assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(last()))   -- the tab's answer is the auction house's
    -- The same bags: no job.
    local painted = #renders
    f.OnEvent(f, "BAG_UPDATE_DELAYED")
    advance(10)
    assert.equal(painted, #renders)
    -- Hidden: not read.
    HC.Close()
    f.OnEvent(f, "BAG_UPDATE_DELAYED")
    assert.equal(3, walks)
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

  -- Forever Leveling BiS's public table as its README (version 4) describes it, each answer set by
  -- the case in `flb`: GetSpec's spec, setup and class; GetWeights' weights (a new table on each
  -- call, as there) and info; GetHit's hit (nil below 60); its first spec line's label; and per
  -- item a score (its id less a thousand) or "still loading". calls: each function's calls.
  describe("Forever Leveling BiS's scores, kept for the session", function()
    local api, flb, onChanged, calls, worn
    local function install(o)
      flb = { spec = "arms", setup = "twohand", class = "WARRIOR", weights = { str = 2, sta = 1 }, source = "model",
        loading = {} }
      for k, v in pairs(o or {}) do flb[k] = v end
      calls, onChanged = { ScoreItem = 0, GetWeights = 0, GetHit = 0 }, {}
      api = {
        version = 4,
        GetSpec = function() return flb.spec, flb.setup, flb.class end,
        GetWeights = function()
          calls.GetWeights = calls.GetWeights + 1
          local w = {}
          for k, v in pairs(flb.weights) do w[k] = v end
          return w, { source = flb.source, hitCaps = flb.hitCaps }
        end,
        GetHit = function() calls.GetHit = calls.GetHit + 1; return flb.hit end,
        ScoreItem = function(link)
          calls.ScoreItem = calls.ScoreItem + 1
          local id = idOf(link)
          if flb.loading[id] then return nil, true end
          return id % 1000
        end,
        OnChanged = function(fn) onChanged[#onChanged + 1] = fn end,
      }
      if flb.label then api.GetSpecLines = function() return { { spec = flb.spec, label = flb.label } } end end
      if flb.noWeights then api.GetWeights = nil end
      if flb.noHit then api.GetHit = nil end
      _G.ForeverLevelingBiS_API = api
    end
    local function changed() for _, fn in ipairs(onChanged) do fn() end end
    -- The ScoreItem calls of a build after `step` and its OnChanged.
    local function asked(step)
      step()
      changed()
      local before = calls.ScoreItem
      GC.ForeverUpgrades.Current()
      return calls.ScoreItem - before
    end
    before_each(function()
      worn = "item:1001"
      _G.GetInventoryItemLink = function(_, slot) if slot == 1 then return worn end end
    end)

    -- Each case: what moves, the table's answers before it, and whether every score is asked again
    -- (the key moved) or none but the piece put on (it stayed). Fifty pieces in all.
    local HIT = function() return { { kind = "melee", hit = 2, cap = 8 } } end
    for _, case in ipairs({
      { "nothing it scores by: its weights in a new table, the same numbers", {}, function() end, false },
      { "the spec", {}, function() flb.spec = "fury" end, true },
      { "the weapon setup", {}, function() flb.setup = "dualwield" end, true },
      { "the class", {}, function() flb.class = "PALADIN" end, true },
      { "the level", {}, function() _G.UnitLevel = function() return 21 end end, true },
      { "a weight", {}, function() flb.weights.str = 2.5 end, true },
      { "a weight added", {}, function() flb.weights.agi = 1 end, true },
      { "its hit caps", {}, function() flb.hitCaps = { { kind = "melee", cap = 8 } } end, true },
      { "the gear worn, where hit does not count", {}, function() worn = "item:1002" end, false },
      { "hit starting to count (level 60)", {}, function() flb.hit = HIT() end, true },
      { "the gear worn, where hit counts", { hit = HIT() }, function() worn = "item:1002" end, true },
      { "a trinket worn, where hit counts", { hit = HIT() }, function()
        _G.GetInventoryItemLink = function(_, slot)
          if slot == 1 then return worn end
          if slot == 13 then return "item:5001" end
        end
      end, true },
      { "the hit the character has (a talent)", { hit = HIT() }, function() flb.hit[1].hit = 3 end, true },
      { "the gear worn, with a table without GetHit", { noHit = true }, function() worn = "item:1002" end, false },
      { "nothing, with a table without GetWeights", { noWeights = true }, function() end, true },
      { "nothing, while it cannot read its weights", {}, function() api.GetWeights = function() error("not now") end end, true },
      { "another table of its, answering the same", {}, function()
        local copy = {}
        for k, v in pairs(api) do copy[k] = v end
        _G.ForeverLevelingBiS_API = copy
      end, true },
    }) do
      it(("asks for every score again only when its key moves: %s"):format(case[1]), function()
        install(case[2])
        local first = asked(function() end)
        assert.is_true(first >= 50, "first build: " .. first)
        local n = asked(case[3])
        if case[4] then
          assert.is_true(n >= 50, "asked again: " .. n)
        else
          assert.is_true(n <= 1, "kept: " .. n)
        end
        -- And the engine weighs by what it answers now: a fresh session says the same.
        local mine = GC.ForeverUpgrades.Current()
        local theirs = load().ForeverUpgrades.Current()
        assert.same(bestOf(theirs), bestOf(mine))
      end)
    end

    it("asks again only for the pieces it still loaded, when its OnChanged moves nothing it scores by", function()
      install({ loading = { [1040] = true, [2010] = true } })
      HC.Open()
      advance(0.5)
      assert.is_true(last().loadingIds[1040])
      assert.same({ HEAD = 1039, CHEST = 2009 }, bestOf(last()))
      local before, weighed = calls.ScoreItem, calls.GetWeights
      flb.loading = {}
      changed()
      advance(0.5)
      assert.equal(2, calls.ScoreItem - before)              -- the two it loaded, nothing else
      assert.equal(weighed + 1, calls.GetWeights)            -- its key read once, and the same
      assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(last()))
      assert.equal(0, last().loading)
    end)

    -- One item never answers, the service stops chasing it, and then the player picks another spec
    -- in Forever Leveling BiS: weighed again all the same.
    it("weighs everything again for a key that moved after the service stopped chasing", function()
      install()
      holdInfo[1040] = true
      HC.Open()
      advance(60)
      assert.equal(1, last().loading)
      assert.is_nil(last().polling)                           -- given up
      local before = calls.ScoreItem
      changed()                                               -- nothing moved: still nothing
      advance(1)
      assert.equal(before, calls.ScoreItem)
      flb.spec = "fury"
      changed()
      advance(1)
      assert.is_true(calls.ScoreItem - before >= 49, "asked again: " .. (calls.ScoreItem - before))
    end)

    -- It gives no score, without saying it still loads, for a piece the game holds whose stats have
    -- not come yet (its Equipped.lua): asked again on its next OnChanged, a few times at most.
    it("asks again for a piece it gave no score, on its OnChanged, under the give-up rule", function()
      install()
      local none, asks = { [1040] = true, [1038] = true }, {}
      local score = api.ScoreItem
      api.ScoreItem = function(link, off)
        local id = idOf(link)
        asks[id] = (asks[id] or 0) + 1
        if none[id] then return nil end
        return score(link, off)
      end
      HC.Open()
      advance(0.5)
      assert.same({ HEAD = 1039, CHEST = 2010 }, bestOf(last()))
      none[1040] = nil
      changed()
      advance(0.5)
      assert.same({ HEAD = 1040, CHEST = 2010 }, bestOf(last()))
      assert.equal(2, asks[1040])
      -- 1038 never scores: asked again only while the give-up rule lets a chase run.
      for _ = 1, 10 do
        changed()
        advance(0.5)
      end
      assert.is_true(asks[1038] <= 2 + GC.HeroSchedule.C.POLL_FLAT, "asked " .. asks[1038])
      assert.equal(1, asks[1001])                             -- the others kept
    end)

    it("does nothing while HERO is hidden: its OnChanged only marks the key to read again", function()
      install()
      HC.Open()
      advance(10)
      HC.Close()
      local before = { calls.ScoreItem, calls.GetWeights, calls.GetHit }
      local painted, read = #renders, ms
      for _ = 1, 5 do changed() end
      flb.weights.str = 3                                     -- and its weights moved
      advance(10)
      assert.same(before, { calls.ScoreItem, calls.GetWeights, calls.GetHit })
      assert.equal(painted, #renders)
      assert.equal(read, ms)
      -- Opened: the key read once, and every piece asked again for the new weights.
      HC.Open()
      advance(10)
      assert.equal(before[2] + 1, calls.GetWeights)
      assert.is_true(calls.ScoreItem - before[1] >= 50)
    end)

    it("keeps its scores in the session only: nothing of them goes to GoldCapDB", function()
      install()
      GC.ForeverScan.Prefs()
      local function copy(v)
        if type(v) ~= "table" then return v end
        local out = {}
        for k, x in pairs(v) do out[k] = copy(x) end
        return out
      end
      local before = copy(db)
      HC.Open()
      advance(10)
      changed()
      advance(10)
      GC.ForeverUpgrades.Current()
      GC.ForeverUpgrades.TooltipVerdict("|Hitem:1040|h[Piece]|h")
      assert.is_true(calls.ScoreItem > 0)
      assert.same(before, db)
    end)

    it("keeps no table of its weights, only a number made of them", function()
      install()
      local handed = setmetatable({}, { __mode = "k" })
      local get = api.GetWeights
      api.GetWeights = function()
        local w, info = get()
        handed[w], handed[info] = true, true
        return w, info
      end
      GC.ForeverUpgrades.Current()
      changed()
      GC.ForeverUpgrades.Current()
      assert.is_true(calls.GetWeights >= 2)
      collectgarbage()
      collectgarbage()
      assert.is_nil(next(handed))
    end)

    it("says which spec it scores for and where its weights come from", function()
      install({ label = "|cffc79c6eArms|r (Two-Hand)" })
      local r = GC.ForeverUpgrades.Current()
      local arms = { key = "arms", setup = "twohand", name = "|cffc79c6eArms|r (Two-Hand)", source = "model" }
      assert.same(arms, HC.FlbSpec())
      assert.same(arms, r.flbInfo)
      -- Its spec moves, to one without a label, under a profile of the player's.
      flb.spec, flb.setup, flb.source, api.GetSpecLines = "beastmastery", "dualwield", "My hunter", nil
      changed()
      local bm = { key = "beastmastery", setup = "dualwield", name = "Beast Mastery", source = "My hunter" }
      assert.same(bm, HC.FlbSpec())
      -- Weighed by GoldCap's weights by choice: still said, to switch back to.
      GC.ForeverUpgrades.SetWeightSource(GC.ForeverScan.Prefs(), "goldcap")
      assert.same(bm, GC.ForeverUpgrades.Current().flbInfo)
      _G.ForeverLevelingBiS_API = nil
      assert.is_nil(HC.FlbSpec())
      assert.is_nil(GC.ForeverUpgrades.Current().flbInfo)
    end)
  end)

  -- The stats the player picks (hero_picks_spec.lua) through the client: they win over Forever Leveling
  -- BiS for the character that picked, in HERO and in an item's tooltip, and give way when put aside.
  it("weighs by the player's picks over Forever Leveling BiS, in the answer and the tooltip", function()
    _G.ForeverLevelingBiS_API = { version = 4, GetSpec = function() return "arms", "twohand", "WARRIOR" end,
      ScoreItem = function() return 5 end }
    for _, f in ipairs({ "HeroSpec", "HeroModels", "HeroView" }) do helper.loadModule("Core/" .. f .. ".lua", GC) end
    GC.Game.CharacterKey = function() return "Ana Lane-6949" end
    local U, prefs = GC.ForeverUpgrades, GC.ForeverScan.Prefs()
    assert.equal("flbis", U.Current().source)
    local ctx = U.WeightsCtx(HC.Spec())
    assert.is_true(U.PickStat(prefs, ctx, "STR"))
    local r = U.Current()
    assert.equal("goldcap", r.source)
    assert.is_true(U.Picked(r.weights))
    assert.equal("arms", r.flbSpec)                          -- still said, to switch back to
    assert.equal("picks", GC.HeroView.FigureKind(r))
    U.SetPicks(prefs, ctx, U.Picks(prefs, ctx), false)
    assert.equal("flbis", U.Current().source)
  end)

  -- The role the pieces are for: the character's own spec, or the one Forever Leveling BiS scores for.
  it("offers an enhancement shaman no cloth, and a restoration one its robes", function()
    for _, f in ipairs({ "HeroSpec", "HeroModels" }) do helper.loadModule("Core/" .. f .. ".lua", GC) end
    GC.Game.CharacterKey = function() return "Ana Lane-6949" end
    _G.UnitClass = function() return "Shaman", "SHAMAN", 7 end
    INFO[2500] = { loc = "INVTYPE_ROBE", class = 4, sub = 1,
      stats = { ITEM_MOD_STRENGTH_SHORT = 500, ITEM_MOD_INTELLECT_SHORT = 500 } }
    db.foreverScan.gear.items = { [2005] = "100:0:0:0", [2500] = "100:0:0:0" }
    local prefs = GC.ForeverScan.Prefs()
    local function chest() return bestOf(GC.ForeverUpgrades.Current()).CHEST end
    assert.equal(2005, chest())                              -- no point spent: a shaman levels as enhancement
    assert.is_nil(HC.TooltipVerdict("item:2500"))
    GC.ForeverUpgrades.HeroChar(prefs, "Ana Lane-6949", true).spec = "restoration"
    HC.Request("weights")
    assert.equal(2500, chest())
    assert.is_table(HC.TooltipVerdict("item:2500"))
    -- Forever Leveling BiS weighs: its spec says it, and one GoldCap does not know leaves the character's.
    local spec = "enhancement"
    _G.ForeverLevelingBiS_API = { version = 4, GetSpec = function() return spec, "any", "SHAMAN" end,
      ScoreItem = function(link) return idOf(link) end }
    HC.OnFlbChanged()
    assert.equal("flbis", GC.ForeverUpgrades.Current().source)
    assert.equal(2005, chest())
    spec = "elemental"
    HC.OnFlbChanged()
    assert.equal(2500, chest())
    spec = "spellhance"
    HC.OnFlbChanged()
    assert.equal(2500, chest())
    INFO[2500] = nil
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
