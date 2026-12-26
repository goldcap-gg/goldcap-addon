local helper = require("spec.spec_helper")

-- WoW: Forever's Blackwater auction house, known by its deposit (Core/ForeverScan.lua): the Azeroth
-- Commerce Authority's auctioneers open it outside Booty Bay, Gadgetzan and Everlook (Quickcoin at
-- the Crossroads). The client quotes a deposit at the open house's rate: 200 Linen Cloth (13c at a
-- vendor) for 650 at Quickcoin, 130 at Undercity (owner, 2026-12-05).
describe("Blackwater by its deposit", function()
  local BLACKWATER = "This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."

  it("tells the two rates apart, by the table", function()
    local F
    local GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    F = GC.ForeverScan
    local cases = {
      { "Quickcoin, 25%", 650, 13, 200, true },
      { "Undercity, 5%", 130, 13, 200, false },
      { "just at the line", 390, 13, 200, true },
      { "just under it", 389, 13, 200, false },
      { "no deposit", nil, 13, 200, nil },
      { "a deposit of 0", 0, 13, 200, nil },
      { "no vendor price", 650, nil, 200, nil },
      { "a vendor price of 0", 650, 0, 200, nil },
      { "no quantity", 650, 13, nil, nil },
      { "a quantity of 0", 650, 13, 0, nil },
      { "a negative deposit", -650, 13, 200, nil },
      { "not a number", "650", 13, 200, nil },
      { "not a number at all", 0 / 0, 13, 200, nil },
      { "endless", math.huge, 13, 200, nil },
    }
    for _, c in ipairs(cases) do
      assert.equal(c[5], F.IsNeutralDeposit(c[2], c[3], c[4]), c[1])
    end
  end)

  -- The real driver, through the client's own calls, faked in their shapes.
  describe("with the real client driver", function()
    local GC, db, printed, timers, saved, map, deposits, asked, sellPrice, lots, board, stopped

    before_each(function()
      saved = { GetBuildInfo = _G.GetBuildInfo, GetCurrentRegion = _G.GetCurrentRegion,
        GetRealmName = _G.GetRealmName, UnitFactionGroup = _G.UnitFactionGroup }
      printed, timers, asked, lots, stopped = {}, {}, {}, {}, 0
      map, deposits, sellPrice = 1413, { 130 }, 13   -- the Barrens; Undercity's deposit
      _G.GetBuildInfo = function() return "1.60.1", "71309", "Dec 2026", 16001 end
      _G.GetCurrentRegion = function() return 90 end
      _G.GetRealmName = function() return "Forever" end
      _G.UnitFactionGroup = function() return "Horde" end
      _G.C_Map = {
        GetBestMapForUnit = function() return map end,
        GetMapInfo = function(id) return { mapID = id, name = "Zone", mapType = 3, parentMapID = 1414 } end,
      }
      -- The deposit the client quotes, one a call, the last one kept.
      _G.C_AuctionHouse = {
        ReplicateItems = function() end,
        GetNumReplicateItems = function() return #lots end,
        -- C_AuctionHouse.GetReplicateItemInfo's eighteen values: the count is the third, the buyout
        -- the tenth, the item the seventeenth, hasAllInfo the last.
        GetReplicateItemInfo = function(i)
          local lot = lots[i + 1]
          return "name", 134400, lot[2], 1, true, 1, "", 1, 1, lot[3], 0, nil, nil, nil, nil, 0, lot[1], true
        end,
        CalculateCommodityDeposit = function(itemID, duration, quantity)
          asked[#asked + 1] = { itemID, duration, quantity }
          local d = deposits[1]
          if #deposits > 1 then table.remove(deposits, 1) end
          return d
        end,
      }
      -- C_Item.GetItemInfo: the vendor price is the eleventh value, nil for an item not loaded yet.
      _G.C_Item = {
        GetItemInfo = function()
          if sellPrice == nil then return nil end
          return "Linen Cloth", "link", 1, 5, 0, "Tradeskill", "Cloth", 200, "", 132889, sellPrice, 7, 5, 0, 0
        end,
        GetItemInfoInstant = function(itemID) return itemID, "Tradeskill", "Cloth", "", 132889, 7, 5 end,
      }
      _G.C_Timer = { After = function(s, fn) timers[#timers + 1] = { s = s, fn = fn } end }
      GC = helper.loadModule("Core/Util.lua")
      helper.loadModule("Core/Game.lua", GC)
      helper.loadModule("Core/ForeverFold.lua", GC)
      helper.loadModule("Core/ForeverScan.lua", GC)
      GC.Print = function(msg) printed[#printed + 1] = msg end
      board = {}
      GC.ForeverDeals = { OnBrowsePass = function(book, whole) board[#board + 1] = { book, whole } end }
      GC.Sniper = {
        StartBrowsePass = function() return "started" end,
        StopBrowsePass = function() stopped = stopped + 1 end,
      }
      db = {}
      assert.is_true(GC.ForeverScan.Init(db))
    end)

    after_each(function()
      for k, v in pairs(saved) do _G[k] = v end
      _G.C_Map, _G.C_AuctionHouse, _G.C_Item, _G.C_Timer = nil, nil, nil, nil
    end)

    -- The journal's last entry for `step`: what came with it.
    local function journal(step)
      local found
      for _, e in ipairs(db.foreverScan.journal or {}) do
        if e[2] == step then found = { e[3], e[4] } end
      end
      return found
    end

    local function told()
      local n = 0
      for _, line in ipairs(printed) do if line == BLACKWATER then n = n + 1 end end
      return n
    end

    local function runAll()
      local guard = 0
      while #timers > 0 do
        guard = guard + 1
        assert(guard < 10000, "runaway timers")
        table.remove(timers, 1).fn()
      end
    end

    it("decides the house at the open, by the table", function()
      local cases = {
        { name = "Booty Bay's zone, whatever the deposit", map = 1434, deposit = 130, want = true, note = "zone" },
        { name = "Quickcoin's deposit", map = 1413, deposit = 650, want = true, note = 650 },
        { name = "a faction house's deposit", map = 1413, deposit = 130, want = false, note = 130 },
        { name = "a faction house's deposit in its capital", map = 1454, deposit = 130, want = false, note = 130 },
        -- No deposit: a faction's auction house stands in a capital and nowhere else.
        { name = "Quickcoin, no deposit", map = 1413, deposit = nil, want = true, note = "quote nil" },
        { name = "Quickcoin, a deposit of 0", map = 1413, deposit = 0, want = true, note = "quote 0" },
        { name = "Orgrimmar, no deposit", map = 1454, deposit = nil, want = false, note = "quote nil" },
        { name = "Stormwind, no deposit", map = 1453, deposit = nil, want = false, note = "quote nil" },
        { name = "a map inside Undercity, no deposit", map = 9001, deposit = nil, want = false, note = "quote nil" },
        { name = "no map and no deposit", map = nil, deposit = nil, want = false, note = "quote nil" },
      }
      _G.C_Map.GetMapInfo = function(id)
        return { mapID = id, name = "Zone", mapType = 3, parentMapID = id == 9001 and 1458 or 1414 }
      end
      for _, c in ipairs(cases) do
        db.foreverScan = { requestedAt = os.time() - 60 }  -- inside the throttle: nothing is asked for
        map, deposits = c.map, { c.deposit }
        GC.ForeverScan.OnAuctionHouseShow()
        assert.equal(c.want, GC.ForeverScan.Neutral(), c.name)
        assert.same({ c.want and "neutral" or "faction", c.note }, journal("opened"), c.name)
        GC.ForeverScan.OnAuctionHouseClosed()
      end
    end)

    it("asks for 200 Linen Cloth at the shortest duration", function()
      deposits = { 650 }
      GC.ForeverScan.OnAuctionHouseShow()
      assert.same({ 2589, 1, 200 }, asked[1])
    end)

    it("weighs the deposit against the client's vendor price, else Linen Cloth's 13c", function()
      deposits = { 650 }
      sellPrice = 26                       -- 650 of 5200 is 12.5%: a faction house's
      GC.ForeverScan.OnAuctionHouseShow()
      assert.is_false(GC.ForeverScan.Neutral())
      GC.ForeverScan.OnAuctionHouseClosed()
      sellPrice = nil                      -- not loaded: 13c
      GC.ForeverScan.OnAuctionHouseShow()
      assert.is_true(GC.ForeverScan.Neutral())
    end)

    -- Two items, read by a pass over everything that began a moment ago.
    local function wholePass()
      local since = os.time() - 18
      GC.ForeverScan.OnBrowsePassDone({ [2589] = { floor = 60, qty = 45, seenAt = since },
        [2592] = { floor = 150, qty = 3, seenAt = since + 9 } },
        { kind = "wide", pages = 12, items = 5600, seconds = 18, startedAt = since })
    end

    it("reads Quickcoin's house for the board at the open and on SCAN, and says what it is once", function()
      deposits = { 650 }
      GC.ForeverScan._said = {}
      GC.Data = { CompanionSharesBlackwater = function() return true end }
      local replicated, passes, folds = 0, {}, 0
      _G.C_AuctionHouse.ReplicateItems = function() replicated = replicated + 1 end
      GC.Sniper.StartBrowsePass = function(kind) passes[#passes + 1] = kind return "started" end
      GC.Sniper.OnForeverFold = function() folds = folds + 1 end
      GC.ForeverValue = { PrintBags = function() error("the bags are worth what home pays") end }
      assert.equal("blackwater", GC.ForeverScan.OnAuctionHouseShow())
      assert.equal("busy", GC.ForeverScan.Request("button"))
      wholePass()
      assert.same({ BLACKWATER, "Scanning the auction house…", "2 items scanned and saved",
        "Shared with goldcap.gg on your next /reload" }, printed)
      assert.equal("blackwater", GC.ForeverScan.Request("button"))
      wholePass()
      assert.same({ "Scanning the auction house…", "2 items scanned and saved" }, { printed[5], printed[6] })
      wholePass()                        -- Auto's own
      assert.equal(6, #printed)
      assert.same({ "wide", "wide" }, passes)
      assert.equal(0, replicated)
      assert.equal(0, folds)
      assert.is_nil(db.foreverScan.requestedAt)
      assert.is_nil(db.foreverScan.fold)
      assert.is_nil(db.foreverScan.foldAts)
      assert.equal(2, GC.ForeverScan.Blackwater().itemCount)
      assert.truthy(table.concat(GC.ForeverScan.Summary(os.time()), "\n"):find("last of Blackwater 2 items", 1, true))
    end)

    -- A Companion older than 1.35.0 sends the home scan alone.
    it("says that scan is shared only while the Companion sends it", function()
      deposits = { 650 }
      GC.ForeverScan._said = {}
      GC.Data = { CompanionShares = function() return true end, CompanionSharesBlackwater = function() return false end }
      GC.Sniper.StartBrowsePass = function() return "started" end
      GC.ForeverScan.OnAuctionHouseShow()
      wholePass()
      assert.same({ BLACKWATER, "Scanning the auction house…", "2 items scanned and saved" }, printed)
    end)

    it("names Blackwater at the open once a session, and never at a faction house", function()
      deposits = { 130 }
      GC.ForeverScan.OnAuctionHouseShow()
      GC.ForeverScan.OnAuctionHouseClosed()
      assert.equal(0, told())
      deposits = { 650 }
      GC.ForeverScan.OnAuctionHouseShow()
      GC.ForeverScan.OnAuctionHouseClosed()
      GC.ForeverScan.OnAuctionHouseShow()
      GC.ForeverScan.OnAuctionHouseClosed()
      assert.equal(1, told())
      map, deposits = 1434, { 130 }     -- Booty Bay, by its zone: already said this session
      GC.ForeverScan.OnAuctionHouseShow()
      assert.equal(1, told())
    end)

    -- The owner's visit to Quickcoin, 2026-12-13 (journal): the client quoted nil at the open, at the
    -- end of the pass, before the save and at the close, two and a half minutes on, and 52,308 of
    -- Blackwater's lots were saved as the Horde's.
    it("folds and boards nothing at Quickcoin when the client never quotes a deposit", function()
      deposits = { nil }
      lots = { { 2589, 20, 1340 }, { 2592, 1, 5000 } }
      local requests = 0
      _G.C_AuctionHouse.ReplicateItems = function() requests = requests + 1 end
      assert.equal("blackwater", GC.ForeverScan.OnAuctionHouseShow())
      GC.ForeverScan.OnReplicateUpdate()  -- another addon's full scan
      wholePass()
      runAll()
      GC.ForeverScan.OnAuctionHouseClosed()
      assert.equal(0, requests)
      assert.same({}, board)
      assert.is_nil(db.foreverScan.fold)
      assert.equal(2, db.foreverScan.blackwater.itemCount)
      assert.equal(1, told())
    end)

    -- In a capital a visit with no quote is scanned, and asked about again before anything of it is
    -- kept.
    describe("with no deposit at the open, in a capital", function()
      before_each(function()
        map = 1454
        deposits = { nil }
        lots = { { 2589, 20, 1340 }, { 2592, 1, 5000 } }
      end)

      it("drops the read when the deposit says Blackwater before the save, and says so once", function()
        GC.Sniper.StartBrowsePass = function() return nil end   -- no pass: the read is saved at once
        assert.equal("started", GC.ForeverScan.OnAuctionHouseShow())
        deposits = { 650 }
        runAll()
        assert.is_nil(db.foreverScan.fold)
        assert.is_false(GC.ForeverScan.IsBusy())
        assert.is_true(GC.ForeverScan.Neutral())
        assert.same({ "neutral", 650 }, journal("house again"))
        assert.same({ "neutral" }, journal("dropped"))
        assert.equal(1, told())
        GC.ForeverScan.OnAuctionHouseClosed()
        assert.is_nil(db.foreverScan.fold)
        assert.equal(1, told())
      end)

      it("feeds the board nothing and saves nothing when the pass ends at Blackwater", function()
        db.foreverScan.requestedAt = os.time() - 60
        GC.ForeverScan.OnAuctionHouseShow()
        assert.equal("cooldown", GC.ForeverScan.Request("button"))  -- a browse pass in its place
        deposits = { 650 }
        GC.ForeverScan.OnBrowsePassDone({ [2589] = { floor = 60, qty = 45 } })
        assert.same({}, board)
        assert.is_nil(db.foreverScan.fold)
        assert.equal(1, stopped)
        assert.is_false(GC.ForeverScan.IsBusy())
        assert.equal(1, told())
      end)

      it("drops a read the auction house closed on, when the deposit says Blackwater then", function()
        GC.ForeverScan.OnAuctionHouseShow()
        table.remove(timers, 1).fn()      -- the first poll: the read is under way, then the pass
        deposits = { 650 }
        GC.ForeverScan.OnAuctionHouseClosed()
        runAll()
        assert.is_nil(db.foreverScan.fold)
        assert.equal(1, told())
      end)

      it("saves and boards as before when the deposit says the faction house", function()
        db.foreverScan.requestedAt = os.time() - 60
        GC.ForeverScan.OnAuctionHouseShow()
        GC.ForeverScan.Request("button")
        deposits = { 130 }
        GC.ForeverScan.OnBrowsePassDone({ [2589] = { floor = 60, qty = 45 } })
        assert.equal(1, #board)
        assert.is_table(db.foreverScan.fold)
        assert.equal("Horde", db.foreverScan.fold.faction)
        assert.same({ "faction", 130 }, journal("house again"))
        assert.equal(0, told())
      end)
    end)
  end)
end)
