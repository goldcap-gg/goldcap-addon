local helper = require("spec.spec_helper")
local tsm = require("spec.support.tsm")

-- Services/TsmMove.lua: reads TSM through its API and saved table (spec/support/tsm.lua, shaped on
-- TSM 4.15.10), asks TSM its prices a frame at a time, and makes the BUY lists and the snapshot.
describe("TsmMove", function()
  local GC, M, timers
  local saved = {}
  local GLOBALS = { "C_Timer", "UnitFactionGroup", "debugprofilestop", "GetBuildInfo" }

  -- Runs the frames C_Timer.After(0, ...) queued, one frame at a time; answers how many.
  local function drain()
    local frames = 0
    while #timers > 0 do
      local frame = timers
      timers = {}
      for _, fn in ipairs(frame) do fn() end
      frames = frames + 1
    end
    return frames
  end

  before_each(function()
    for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
    timers = {}
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.UnitFactionGroup = function() return "Horde", "Horde" end
    _G.debugprofilestop = nil
    _G.GetBuildInfo = nil
    GC = helper.loadModule("Core/ListStrings.lua")
    helper.loadModule("Core/AppRuns.lua", GC)
    helper.loadModule("Core/TsmMigrate.lua", GC)
    helper.loadModule("Services/TsmMove.lua", GC)
    GC.db = { runs = {} }
    M = GC.TsmMove
  end)

  after_each(function()
    tsm.uninstall()
    for _, name in ipairs(GLOBALS) do _G[name] = saved[name] end
  end)

  local function herbs(count)
    local items = {}
    for i = 1, count do items["i:" .. (1000 + i)] = "Herbs" end
    return tsm.profile({ "Herbs" }, items)
  end

  local function move(plan)
    local progress, result = {}, nil
    assert.is_true(M.Start(plan, function(done, total) progress[#progress + 1] = done .. "/" .. total end,
      function(r) result = r end))
    local frames = drain()
    return result, progress, frames
  end

  describe("reading TSM", function()
    it("is not there without TSM's API and saved table", function()
      assert.is_false(M.Available())
      assert.same({ nil, "no_tsm" }, { M.Read() })
      tsm.install({ Default = herbs(1) })
      assert.is_true(M.Available())
    end)

    it("reads the profile in use, or the one asked for", function()
      local default, alt = herbs(1), tsm.profile({ "Ore" }, { ["i:2771"] = "Ore" })
      tsm.install({ Default = default, Alt = alt }, { active = "Alt" })
      local snap, name = M.Read()
      assert.equal("Alt", name)
      assert.equal(alt.groups, snap.groups)
      assert.equal(alt.operations, snap.operations)
      snap, name = M.Read("Default")
      assert.equal("Default", name)
      assert.equal(default.items, snap.items)
      assert.same({ "Alt", "Default" }, M.Profiles())
      assert.equal("Alt", M.ActiveProfile())
    end)

    it("reads the operations every profile shares when TSM keeps them global, also under their old name", function()
      local shared = { Shopping = {} }
      tsm.install({ Default = herbs(1) }, { shared = shared })
      assert.equal(shared, (M.Read()).operations)
      tsm.install({ Default = herbs(1) }, { legacyShared = shared })
      assert.equal(shared, (M.Read()).operations)
    end)

    it("names this character as TSM's operations do", function()
      tsm.install({ Default = herbs(1) }, { lastCharacter = "Al - Ravencrest" })
      assert.same({ char = "Al - Horde - Ravencrest", factionrealm = "Horde - Ravencrest" }, (M.Read()).who)
      tsm.install({ Default = herbs(1) })
      assert.is_nil((M.Read()).who)
    end)

    it("says so when TSM has not loaded its settings, or has no such profile", function()
      tsm.install({ Default = herbs(1) }, { notReady = true })
      assert.same({ nil, "no_profile" }, { M.Read() })
      tsm.install({ Default = herbs(1) })
      assert.same({ nil, "no_profile" }, { M.Read("Nope") })
      assert.same({ nil, "no_profile" }, { M.Preview("Nope") })
    end)
  end)

  describe("the preview", function()
    it("counts what will move, and names the profile", function()
      tsm.install({ Default = herbs(3) })
      local plan = M.Preview()
      assert.equal("Default", plan.profile)
      assert.equal(1, plan.counts.groups)
      assert.equal(3, plan.counts.items)
      assert.equal(0, plan.counts.updates)
    end)
  end)

  describe("moving", function()
    it("asks TSM a frame at a time, then makes the lists and keeps the snapshot", function()
      local _, _, calls = tsm.install({ Default = herbs(30) }, { prices = { dbmarket = function(s) return s == "i:1001" and 0 or 5000 end,
        ["0.5*DBRegionMarketAvg"] = 2000 } })
      local result, progress, frames = move(M.Preview())
      assert.same({ "25/30", "30/30" }, progress)
      assert.equal(2, frames)
      assert.same({ made = 1, updated = 0, items = 30, noPrice = 1, first = "game-1" }, result)
      local run = GC.db.runs["game-1"]
      assert.equal("Herbs", run.name)
      assert.equal("game", run.origin)
      -- No market value for the first item (TSM answers nil for zero): no ceiling, BUY's own applies.
      assert.same({ i = 1001, q = 1 }, { i = run.lines[1].i, q = run.lines[1].q, cc = run.lines[1].cc })
      assert.equal(5000, run.lines[2].cc)
      assert.equal(30, #calls)
      local kept = GC.db.tsmMove
      assert.equal(1, kept.v)
      assert.equal("retail", kept.game)
      assert.equal("Default", kept.profile)
      assert.equal("number", type(kept.at))
      assert.same({ Herbs = "game-1" }, kept.lists)
      assert.equal("Herbs", kept.groups[1].path)
      assert.equal(30, kept.groups[1].n)
      assert.is_false(M.Running())
    end)

    it("runs one move at a time", function()
      tsm.install({ Default = herbs(2) }, { prices = { dbmarket = 10 } })
      local plan = M.Preview()
      assert.is_true(M.Start(plan))
      assert.is_true(M.Running())
      assert.is_false(M.Start(plan))
      drain()
      assert.is_false(M.Running())
      assert.is_true(M.Start(plan))
      drain()
    end)

    it("updates the lists an earlier move made, keeping what was bought, and makes one again that was deleted", function()
      local profile = tsm.profile({ "Herbs", "Ore" }, { ["i:2589"] = "Herbs", ["i:2771"] = "Ore" })
      tsm.install({ Default = profile }, { prices = { dbmarket = 100 } })
      move(M.Preview())
      local herbsCode, oreCode = GC.db.tsmMove.lists.Herbs, GC.db.tsmMove.lists.Ore
      GC.db.buyProgress = { me = { [herbsCode] = { [2589] = { bought = 1, spent = 90 } } } }
      GC.AppRuns.SetArchived(herbsCode, true)
      GC.AppRuns.Remove(oreCode)
      profile.operations.Shopping["#Default"].maxPrice = "80% dbmarket"
      tsm.install({ Default = profile }, { prices = { ["80% dbmarket"] = 80 } })
      local plan = M.Preview()
      assert.equal(1, plan.counts.updates)
      local result = move(plan)
      assert.equal(1, result.made)
      assert.equal(1, result.updated)
      assert.equal(herbsCode, GC.db.tsmMove.lists.Herbs)
      assert.equal(80, GC.db.runs[herbsCode].lines[1].cc)
      assert.equal(1, GC.db.buyProgress.me[herbsCode][2589].bought)
      -- Put away in Archived, it is back where BUY shows it.
      assert.is_false(GC.AppRuns.IsArchived(herbsCode))
      assert.is_not_equal(oreCode, GC.db.tsmMove.lists.Ore)
      assert.equal("Ore", GC.AppRuns.Get(GC.db.tsmMove.lists.Ore).name)
    end)

    it("leaves an item TSM cannot price without a ceiling, and goes on", function()
      tsm.install({ Default = herbs(2) }, { prices = { dbmarket = function(s)
        if s == "i:1001" then error("TSM: no price source") end
        return 700
      end } })
      local result = move(M.Preview())
      assert.equal(1, result.noPrice)
      local lines = GC.db.runs[result.first].lines
      assert.is_nil(lines[1].cc)
      assert.equal(700, lines[2].cc)
    end)

    it("works by time where the client has a clock", function()
      local now = 0
      _G.debugprofilestop = function()
        now = now + 3
        return now
      end
      tsm.install({ Default = herbs(10) }, { prices = { dbmarket = 10 } })
      local result, progress, frames = move(M.Preview())
      assert.equal(10, result.items)
      assert.is_true(frames > 1)
      assert.equal("10/10", progress[#progress])
    end)

    it("is marked done when a step raises, so the next move can start", function()
      tsm.install({ Default = herbs(2) })
      local plan = M.Preview()
      local realJob = GC.TsmMigrate.NewJob
      GC.TsmMigrate.NewJob = function()
        return { done = 0, total = 1, Step = function() error("boom") end }
      end
      assert.is_true(M.Start(plan))
      assert.has_error(function() drain() end)
      assert.is_false(M.Running())
      GC.TsmMigrate.NewJob = realJob
    end)

    it("says which game the snapshot is from", function()
      _G.GetBuildInfo = function() return "1.60.1", "71309", "Dec 1 2026", 16001 end
      tsm.install({ Default = herbs(1) }, { prices = { dbmarket = 10 } })
      move(M.Preview())
      assert.equal("forever", GC.db.tsmMove.game)
    end)

    -- A green TSM keeps by its random suffix (`i:<id>::1:<bonus id>`) comes across as that suffix
    -- where the BUY tab keeps versions (WoW: Forever's UI/BuyFrame_Camelot.lua), and as the item
    -- where it does not (retail, or no BUY tab loaded).
    it("pins the suffixes TSM keeps where the BUY tab keeps versions, and nowhere else", function()
      local profile = tsm.profile({ "Greens" }, { ["i:10164::1:12753"] = "Greens", ["i:10164::1:12722"] = "Greens",
        ["i:2589"] = "Greens" })
      for _, case in ipairs({ { buy = { _KeepsVersions = function() return true end }, ver = "12722,12753" },
          { buy = { _KeepsVersions = function() return false end } }, { buy = {} }, {} }) do
        GC.db = { runs = {} }
        GC.Buy = case.buy
        tsm.install({ Default = profile }, { prices = { dbmarket = 10 } })
        local result = move(M.Preview())
        local lines = GC.db.runs[result.first].lines
        assert.same({ 2589, 10164 }, { lines[1].i, lines[2].i })
        assert.is_nil(lines[1].ver)
        assert.equal(case.ver, lines[2].ver)
      end
      GC.Buy = nil
    end)
  end)
end)
