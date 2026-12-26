local helper = require("spec.spec_helper")

describe("ForeverScan", function()
  local GC, d, timers, notes, store, rows, now

  local function driver(over)
    local drv = {
      now = function() return now end,
      after = function(s, fn) timers[#timers + 1] = { s = s, fn = fn } end,
      replicate = function() d.replicated = (d.replicated or 0) + 1; return d.replicateOk ~= false end,
      numRows = function() return #rows end,
      rowInfo = function(i)
        local r = rows[i + 1]
        if not r then return nil end
        return r[1], r[2], r[3], r[4]
      end,
      isGear = function() return false end,
      startBrowse = function(kind) d.browse = kind; return d.browseAnswer end,
      store = function() return store end,
      passport = function()
        return { interface = 16001, build = "1.60.1.70009", region = 90, realm = "Forever", faction = "Horde",
          server = "6949" }
      end,
      notify = function(kind, a, b) notes[#notes + 1] = { kind, a, b } end,
    }
    for k, v in pairs(over or {}) do drv[k] = v end
    return drv
  end

  local function runAll()
    local guard = 0
    while #timers > 0 do
      guard = guard + 1
      assert(guard < 10000, "runaway timers")
      table.remove(timers, 1).fn()
    end
  end

  -- Runs the read's own timers until the scanner leaves reading/waiting, leaving the browse
  -- watchdog unfired so a test can hand in the browse pass itself.
  local function runRead(s)
    local guard = 0
    while #timers > 0 and (s:State() == "reading" or s:State() == "waiting") do
      guard = guard + 1
      assert(guard < 10000, "runaway timers")
      table.remove(timers, 1).fn()
    end
  end

  local function noted(kind)
    for _, n in ipairs(notes) do if n[1] == kind then return n end end
    return nil
  end

  local function dump(n, itemID)
    local out = {}
    for i = 1, n do out[i] = { itemID or (1000 + (i % 50)), 1, 100 + (i % 7), true } end
    return out
  end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Game.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverGear.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    d, timers, notes, store, rows, now = {}, {}, {}, {}, {}, 100000
  end)

  -- Blackwater (ClickUp 1an60dzy5r4): the neutral house both factions share. Its lots are not this
  -- character's faction's market, and were filed under it and sent to goldcap.gg as its prices.
  describe("at Blackwater, the neutral auction house", function()
    local neutralHere
    local function atBlackwater() return GC.ForeverScan.New(driver({ neutral = function() return neutralHere end })) end
    before_each(function() neutralHere = true end)

    it("knows its zones by the client's map ids, and a town's own map by its zone", function()
      local parents = { [9001] = 1434, [1434] = 1415, [1415] = 947, [1458] = 1415, [1454] = 1414, [1414] = 947 }
      local function up(m) return parents[m] end
      assert.is_true(GC.ForeverScan.IsNeutralMap(1434, up))  -- Stranglethorn Vale: Booty Bay
      assert.is_true(GC.ForeverScan.IsNeutralMap(1446, up))  -- Tanaris: Gadgetzan
      assert.is_true(GC.ForeverScan.IsNeutralMap(1452, up))  -- Winterspring: Everlook
      assert.is_true(GC.ForeverScan.IsNeutralMap(9001, up))  -- a map inside Stranglethorn
      assert.is_false(GC.ForeverScan.IsNeutralMap(1458, up)) -- Undercity
      assert.is_false(GC.ForeverScan.IsNeutralMap(1454, up)) -- Orgrimmar
      assert.is_false(GC.ForeverScan.IsNeutralMap(nil, up))
      assert.is_false(GC.ForeverScan.IsNeutralMap(1458, nil))
    end)

    -- What the book holds after a pass that began at `since`: linen and wool read by it, silk by a
    -- pass before it, and a sword seen at two item levels.
    local function book(since)
      return {
        [2589] = { floor = 60, qty = 45, seenAt = since },
        [2592] = { floor = 150, qty = 3, seenAt = since + 9 },
        [4306] = { floor = 400, qty = 20, seenAt = since - 1 },
        [2140] = { floor = 9000, qty = 2, seenAt = since + 9, variants = true },
      }
    end
    local function whole(since) return { kind = "wide", pages = 12, items = 5600, seconds = 18, startedAt = since } end

    -- The auction house open, its read begun, and the pass over 18 seconds later.
    local function read(s)
      local since = now
      now = now + 18
      s:OnBrowsePassDone(book(since), whole(since))
      return since
    end

    before_each(function() d.browseAnswer = "started" end)

    it("reads the house on open with a pass over everything, and asks for no full list", function()
      local s = atBlackwater()
      assert.equal("blackwater", s:OnAuctionHouseShow())
      assert.equal("wide", d.browse)
      assert.equal("browsing", s:State())
      assert.is_true(s:ReadingBlackwater())
      assert.is_truthy(noted("neutral"))
      assert.is_truthy(noted("started"))
      assert.equal("busy", s:Request("button"))
      assert.is_nil(d.replicated)
      assert.is_nil(store.requestedAt)
      assert.is_false(s:Due())
      assert.is_false(s:FullListOn())
    end)

    it("reads it again on SCAN as soon as the last read is over", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      read(s)
      assert.equal("idle", s:State())
      assert.is_false(s:ReadingBlackwater())
      d.browse = nil
      assert.equal("blackwater", s:Request("button"))
      assert.equal("wide", d.browse)
      assert.is_nil(d.replicated)
    end)

    it("keeps the read in a slot of its own, with the passport, and leaves the home scan as it was", function()
      local fold = { v = 2, region = 90, realm = "Forever", faction = "Horde", at = 90000, source = "replicate",
        itemCount = 1, rev = 7, items = { [2589] = "67,4060,31,;0x936" } }
      local gear, foldAts = { at = 90000, items = {} }, { 90000 }
      store.fold, store.gear, store.foldAts, store.requestedAt = fold, gear, foldAts, 90000
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      local since = read(s)
      -- Dated from its start: what was bought in those 18 seconds may still be on it.
      assert.same({ v = GC.ForeverFold.VERSION, interface = 16001, build = "1.60.1.70009", region = 90,
        realm = "Forever", server = "6949", faction = "Horde", at = since, source = "browse", itemCount = 2,
        items = { [2589] = "60,45,,b;", [2592] = "150,3,,b;" } }, store.blackwater)
      assert.equal(fold, store.fold)
      assert.equal(7, fold.rev)
      assert.equal(gear, store.gear)
      assert.equal(foldAts, store.foldAts)
      assert.same({ 90000 }, foldAts)
      assert.equal(90000, store.requestedAt)
      assert.same({ "blackwater", { items = 2, asked = true } }, noted("blackwater"))
      assert.is_nil(noted("done"))
    end)

    it("waits for a pass that is out, and begins after it when it was not one over everything", function()
      d.browseAnswer = "running"
      local s = atBlackwater()
      assert.equal("blackwater", s:OnAuctionHouseShow())
      d.browse, d.browseAnswer = nil, "started"
      now = now + 5
      s:OnBrowsePassDone(book(now - 5), { kind = "classes", pages = 3, items = 1400, seconds = 5, startedAt = now - 5 })
      assert.equal("browsing", s:State())
      assert.is_nil(d.browse)              -- not inside the pass's own end
      for i, t in ipairs(timers) do if t.s == 0 then table.remove(timers, i).fn() break end end
      assert.equal("wide", d.browse)
      assert.is_nil(store.blackwater)
      read(s)
      assert.equal(2, store.blackwater.itemCount)
      assert.equal("idle", s:State())
    end)

    it("takes the end of a pass over everything that was out already", function()
      d.browseAnswer = "running"
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      d.browse = nil
      read(s)
      assert.is_nil(d.browse)
      assert.equal(2, store.blackwater.itemCount)
      assert.is_true(noted("blackwater")[2].asked)
    end)

    -- Blackwater fills a dozen pages: everything not on that one would read as bought out.
    it("asks once more after a pass that ended on its first page, and takes the second at its word", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      local short = { kind = "wide", pages = 1, items = 2, seconds = 1, startedAt = now }
      d.browse = nil
      s:OnBrowsePassDone(book(now), short)
      assert.is_nil(store.blackwater)
      assert.equal("browsing", s:State())
      for i, t in ipairs(timers) do if t.s == 0 then table.remove(timers, i).fn() break end end
      assert.equal("wide", d.browse)
      s:OnBrowsePassDone(book(now), short)
      assert.equal(2, store.blackwater.itemCount)
      assert.equal("idle", s:State())
    end)

    it("saves nothing of a pass given up, of one closed in the middle or of one that saw nothing", function()
      local last = { at = 1, items = {} }
      local ends = {
        function(s) s:OnBrowsePassAbandoned(book(now)) end,
        function(s) s:OnAuctionHouseClosed() end,
        function(s) s:OnBrowsePassDone({}, whole(now)) end,
        function() for _, t in ipairs(timers) do if t.s == GC.ForeverScan.C.BROWSE_WAIT_SECONDS then t.fn() end end end,
      }
      for i, over in ipairs(ends) do
        store.blackwater, timers, notes = last, {}, {}
        local s = atBlackwater()
        s:OnAuctionHouseShow()
        over(s)
        runAll()
        assert.equal("idle", s:State(), i)
        assert.equal(last, store.blackwater, i)
        assert.is_nil(store.fold, i)
        assert.is_nil(noted("blackwater"), i)
        assert.is_nil(noted("done"), i)
      end
    end)

    -- How often chat has said that it scans.
    local function said()
      local n = 0
      for _, note in ipairs(notes) do if note[1] == "started" and not note[2] then n = n + 1 end end
      return n
    end

    -- The player's own search took the list from the read the open had begun, and only SCAN asked again.
    it("is due again once it was given up, until one is whole, and says so once a visit", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      assert.is_false(s:Due())                     -- it is on
      s:OnBrowsePassAbandoned(book(now))
      assert.is_true(s:Due())
      d.browse = nil
      assert.equal("blackwater", s:Request("auto"))
      assert.equal("wide", d.browse)
      assert.equal(1, said())
      read(s)
      now = now + 3600
      assert.is_false(s:Due())
      -- A press is said, and its read is owed until it is whole as the first was.
      s:Request("button")
      assert.equal(2, said())
      s:OnBrowsePassAbandoned(book(now))
      assert.is_true(s:Due())
      s:OnAuctionHouseClosed()
      assert.is_false(s:Due())
      -- A house with nothing listed has been read too.
      s:OnAuctionHouseShow()
      assert.equal(3, said())
      s:OnBrowsePassDone({}, whole(now))
      assert.equal("idle", s:State())
      assert.is_false(s:Due())
    end)

    -- Another addon that searches every few seconds had it begun 25 times in two minutes.
    it("begins anew at once, then after twice as long each time, a minute at most, and at once for a press", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      s:OnBrowsePassAbandoned(book(now))
      assert.is_true(s:Due())
      s:Request("auto")
      for i, wait in ipairs({ 5, 10, 20, 40, 60, 60 }) do
        s:OnBrowsePassAbandoned(book(now))
        now = now + wait - 1
        assert.is_false(s:Due(), i)
        now = now + 1
        assert.is_true(s:Due(), i)
        s:Request("auto")
      end
      s:OnBrowsePassAbandoned(book(now))
      -- The next visit does not wait out this one's minute.
      s:OnAuctionHouseClosed()
      s:OnAuctionHouseShow()
      s:OnBrowsePassAbandoned(book(now))
      assert.is_true(s:Due())
      s:Request("auto")
      s:OnBrowsePassAbandoned(book(now))
      assert.is_false(s:Due())
      assert.equal("blackwater", s:Request("button"))
      read(s)
      -- A whole one ends the waiting.
      s:Request("button")
      s:OnBrowsePassAbandoned(book(now))
      assert.is_true(s:Due())
    end)

    -- Chat's last word was that it scans, and the visit was over with nothing saved.
    it("says at the close that the read was cut short, and nothing after a whole one or at home", function()
      local function cut()
        local n = 0
        for _, note in ipairs(notes) do if note[1] == "cutshort" then n = n + 1 end end
        return n
      end
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      s:OnAuctionHouseClosed()
      assert.equal(1, cut())
      s:OnAuctionHouseClosed()                     -- the client closes it by two events
      assert.equal(1, cut())
      s:OnAuctionHouseShow()
      s:OnBrowsePassAbandoned(book(now))
      s:OnAuctionHouseClosed()
      assert.equal(2, cut())
      s:OnAuctionHouseShow()
      read(s)
      s:OnAuctionHouseClosed()
      d.browseAnswer = nil                         -- no window: none was begun
      s:OnAuctionHouseShow()
      s:OnAuctionHouseClosed()
      neutralHere, d.browseAnswer = false, "started"
      store.requestedAt = now
      s:OnAuctionHouseShow()
      s:Request("button")
      s:OnAuctionHouseClosed()
      assert.equal(2, cut())
    end)

    -- Buying one lot after another takes every turn: the read stood still, and was given up three minutes on.
    it("is waited for past its three minutes behind BUY, and given up after them anywhere else", function()
      local behind = true
      local s = GC.ForeverScan.New(driver({ neutral = function() return neutralHere end,
        behindTab = function() return behind end }))
      s:OnAuctionHouseShow()
      local function threeMinutes()
        for i, t in ipairs(timers) do
          if t.s == GC.ForeverScan.C.BROWSE_WAIT_SECONDS then table.remove(timers, i).fn() return end
        end
        error("nothing waits")
      end
      threeMinutes()
      threeMinutes()
      assert.equal("browsing", s:State())
      behind = false
      threeMinutes()
      assert.equal("idle", s:State())
    end)

    it("keeps Auto's own pass over everything too, without a word, and none of its others", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      s:OnBrowsePassAbandoned({})
      local others = { { kind = "classes", pages = 9, startedAt = now }, { kind = "wide", pages = 1, startedAt = now }, {} }
      for i, info in ipairs(others) do
        s:OnBrowsePassDone(book(now), info)
        assert.is_nil(store.blackwater, i)
        assert.equal("idle", s:State(), i)
      end
      s:OnBrowsePassDone(book(now), nil)
      assert.is_nil(store.blackwater)
      read(s)
      assert.equal(2, store.blackwater.itemCount)
      assert.same({ "blackwater", { items = 2, asked = false } }, noted("blackwater"))
    end)

    it("saves a slice a frame, past the close, and at once at logout", function()
      local function big(since)
        local out = {}
        for i = 1, 3000 do out[i] = { floor = i, qty = 1, seenAt = since } end
        return out
      end
      for _, over in ipairs({ "OnAuctionHouseClosed", "OnLogout" }) do
        store.blackwater, timers = nil, {}
        local ms = 0
        local s = GC.ForeverScan.New(driver({ neutral = function() return true end,
          clock = function() ms = ms + 1 return ms end }))
        s:OnAuctionHouseShow()
        s:OnBrowsePassDone(big(now), whole(now))
        assert.equal("saving", s:State(), over)
        assert.is_false(s:ReadingBlackwater(), over)
        assert.is_nil(store.blackwater, over)
        s[over](s)
        if over == "OnLogout" then assert.equal("idle", s:State()) else runAll() end
        assert.equal(3000, store.blackwater.itemCount, over)
        assert.is_nil(store.fold, over)
      end
    end)

    it("answers that the house is neutral when there is no window to browse from", function()
      d.browseAnswer = nil
      local s = atBlackwater()
      assert.equal("neutral", s:OnAuctionHouseShow())
      assert.equal("idle", s:State())
      assert.is_nil(noted("started"))
    end)

    -- With "open with the auction house" off chat said the house is read, and it never was: there was
    -- no window to browse from, or Blizzard's own pane held the pass until the scan gave up unheard.
    it("begins the read GoldCap's window could not start at the open as soon as it is shown, once a visit", function()
      local held
      local s = GC.ForeverScan.New(driver({ neutral = function() return neutralHere end, browseHeld = function() return held end }))
      for i, c in ipairs({ { answer = nil, held = false, open = "neutral" }, { answer = "started", held = true, open = "held" } }) do
        d.browse, d.browseAnswer, held, notes = nil, c.answer, c.held, {}
        assert.equal(c.open, s:OnAuctionHouseShow(), i)
        assert.equal("idle", s:State(), i)
        assert.is_nil(noted("started"), i)
        d.browseAnswer, held = "started", false
        s:OnWindowShown()
        assert.equal("wide", d.browse, i)
        assert.is_truthy(noted("started"), i)
        s:OnWindowShown()                    -- hidden and shown again while it reads
        read(s)
        d.browse = nil
        s:OnWindowShown()                    -- and after
        assert.is_nil(d.browse, i)
        s:OnAuctionHouseClosed()
      end
    end)

    it("reads on a press of SCAN whatever holds the pass, and at home or with the house shut by no window", function()
      local s = GC.ForeverScan.New(driver({ neutral = function() return neutralHere end, browseHeld = function() return true end }))
      s:OnWindowShown()
      assert.is_nil(d.browse)
      s:OnAuctionHouseShow()
      assert.equal("blackwater", s:Request("button"))
      assert.equal("wide", d.browse)
      s:OnAuctionHouseClosed()
      neutralHere, d.browse = false, nil
      store.requestedAt = now
      assert.equal("cooldown", s:OnAuctionHouseShow())
      s:OnWindowShown()
      assert.is_nil(d.browse)
      assert.is_nil(d.replicated)
    end)

    it("folds no dump another addon asked for there, while it reads or after", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      rows = dump(50)
      s:OnReplicateUpdate()
      assert.equal("browsing", s:State())
      read(s)
      s:OnReplicateUpdate()
      runAll()
      assert.equal("idle", s:State())
      assert.is_nil(store.fold)
      assert.equal(2, store.blackwater.itemCount)
    end)

    it("scans again at the home auction house after it", function()
      local s = atBlackwater()
      s:OnAuctionHouseShow()
      s:OnAuctionHouseClosed()
      neutralHere = false
      rows = dump(50)
      assert.equal("started", s:OnAuctionHouseShow())
      assert.equal(1, d.replicated)
    end)
  end)

  it("is due again once the throttle is spent, with the auction house open and nothing running", function()
    local s = GC.ForeverScan.New(driver())
    assert.is_false(s:Due())                      -- closed
    rows = { { 2589, 20, 1340, true } }
    s:OnAuctionHouseShow()
    assert.is_false(s:Due())                      -- reading
    runAll()
    assert.equal("idle", s:State())
    assert.is_false(s:Due())                      -- inside the throttle
    now = now + GC.ForeverScan.C.COOLDOWN_SECONDS
    assert.is_true(s:Due())
    s:OnAuctionHouseClosed()
    assert.is_false(s:Due())
  end)

  -- Owner's journal, 2026-11-23 19:19: asked on opening, 1024 rows at once, the wide pass given up
  -- when the player opened ITEMS, the cut stage saved, the scanner idle and SCAN still; the rest,
  -- 298,578 rows, came 64 s after the request and was read as somebody else's list, the throttle
  -- stamped again. "I want to see from start to end that a full scan is running."
  describe("the full list, from the request to its last stage", function()
    local s, asked
    before_each(function()
      d.browseAnswer = "started"
      s = GC.ForeverScan.New(driver())
      s:OnAuctionHouseShow()
      asked = now
      rows = dump(1024)
      s:OnReplicateUpdate()
      runRead(s)
    end)

    it("stays on through a cut stage's save until the rest is read, on the request's stamp", function()
      assert.equal("browsing", s:State())
      assert.is_true(s:FullListOn())
      s:OnBrowsePassAbandoned({})
      runAll()
      assert.equal("idle", s:State())
      assert.is_true(s:FullListOn())
      assert.equal(asked, s:Since())
      now = now + 64
      rows = dump(1500)
      s:OnReplicateUpdate()
      assert.equal("browsing", s:State())        -- read in one frame, its classes pass out
      assert.is_true(s:FullListOn())
      assert.equal(asked, store.requestedAt)
      assert.equal(asked, s:Since())
      runRead(s)
      s:OnBrowsePassDone({})
      runAll()
      assert.equal("idle", s:State())
      assert.is_false(s:FullListOn())
      assert.equal(GC.ForeverScan.C.COOLDOWN_SECONDS - 64, s:DueIn())
    end)

    -- Owner's journal, 2026-12-06 21:17: a busy evening, the rest 178 s after the request.
    it("takes a rest that comes on a busy evening, three minutes after the request, as this scan's", function()
      s:OnBrowsePassAbandoned({})
      runAll()
      now = asked + 178
      assert.is_true(s:FullListOn())
      rows = dump(1500)
      s:OnReplicateUpdate()
      assert.is_true(s:FullListOn())
      assert.equal(asked, store.requestedAt)                  -- the throttle is not stamped again
      assert.equal(asked, s:Since())
    end)

    it("lets a rest that never comes go, and a browse in the throttle's place is not a full list", function()
      s:OnBrowsePassAbandoned({})
      runAll()
      now = now + GC.ForeverScan.C.REST_WAIT_SECONDS
      assert.is_false(s:FullListOn())
      assert.equal("cooldown", s:Request("button"))
      assert.equal("browsing", s:State())
      assert.is_false(s:FullListOn())
    end)

    it("ends with the auction house closed", function()
      s:OnAuctionHouseClosed()
      runAll()
      assert.is_false(s:FullListOn())
    end)
  end)

  -- The countdown on SCAN (owner, 2026-11-23: "how long is left to wait, in the tooltip and by the
  -- icon"): the same stamp Due reads, counted down to 0.
  it("counts down to the next full list from the request, and a clock that stepped back is no wait", function()
    local s = GC.ForeverScan.New(driver())
    local C = GC.ForeverScan.C
    assert.equal(0, s:DueIn())                    -- never asked
    rows = { { 2589, 20, 1340, true } }
    s:OnAuctionHouseShow()
    assert.equal(C.COOLDOWN_SECONDS, s:DueIn())
    now = now + 600
    assert.equal(C.COOLDOWN_SECONDS - 600, s:DueIn())
    now = now + C.COOLDOWN_SECONDS
    assert.equal(0, s:DueIn())
    now = now - 10 * C.COOLDOWN_SECONDS
    assert.equal(0, s:DueIn())
  end)

  it("asks once on open, reads the dump at the first rows and saves the fold with its passport", function()
    local s = GC.ForeverScan.New(driver())
    rows = { { 2589, 20, 1340, true }, { 2589, 5, 350, true }, { 2592, 1, 5000, false } }
    assert.equal("started", s:OnAuctionHouseShow())
    assert.equal(1, d.replicated)
    assert.equal(now, store.requestedAt)
    runAll()
    assert.equal("classes", d.browse)            -- a full dump: the browse pass looks for commodities
    local fold = store.fold
    assert.equal("replicate", fold.source)
    assert.equal(3, fold.rows)
    assert.equal(2, fold.itemCount)
    assert.equal(16001, fold.interface)
    assert.equal(90, fold.region)
    assert.equal("Forever", fold.realm)
    assert.equal("6949", fold.server)             -- goldcap.gg names the realm from it when none is
    assert.equal("Horde", fold.faction)
    assert.is_nil(fold.ruleset)
    assert.is_nil(fold.partial)
    assert.equal(now, fold.at)
    assert.equal(2, store.fold.v)
    local e = GC.ForeverFold.Decode(fold.items[2589])
    assert.equal(67, e.min); assert.equal(25, e.qty); assert.equal(2, e.lots)
    assert.equal("started", notes[1][1])
    local done = noted("done")
    assert.equal(3, done[2].rows); assert.is_true(done[2].replicated); assert.equal(1, done[2].pending)
    assert.is_false(s:IsBusy())
  end)

  it("reads at the event, in the same call, before any poll", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 20, 1340, true } }
    s:OnReplicateUpdate()
    assert.truthy(store.fold)                    -- no timer had to run
  end)

  it("prices from the wide browse pass, not the dump, when the dump empties under the read", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()                        -- first batch (2000 rows) now
    rows = {}                                    -- the beta: gone by +10 s
    assert.has_no.errors(function() runRead(s) end)
    assert.equal("wide", d.browse)               -- partial: the browse pass covers everything
    s:OnBrowsePassDone({ [1001] = { floor = 60, qty = 900 } })
    assert.is_true(store.fold.partial)
    assert.equal(2000, store.fold.rows)
    assert.equal(1, store.fold.itemCount)        -- the 50 items the cut dump reached are gone
    local e = GC.ForeverFold.Decode(store.fold.items[1001])
    assert.equal(60, e.min); assert.is_true(e.browse)
  end)

  it("saves nothing from a cut dump when no browse pass runs", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()
    rows = {}
    runAll()                                     -- browse refused: commit straight away
    assert.is_nil(store.fold)
    assert.truthy(noted("done"))
    assert.is_false(s:IsBusy())
  end)

  it("drops the dump's items when the auction house closes mid-read", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()                        -- reading: 2000 of 5000
    assert.equal("reading", s:State())
    s:OnAuctionHouseClosed()
    assert.is_nil(store.fold)
  end)

  -- The save of a big scan, in the game, a slice a frame: in one go it was a 76 ms frame for the
  -- owner's 5800 items. A driver with a clock gets the slices; one without saves at once, as the
  -- tests above it rely on.
  describe("saving a big scan", function()
    local ms
    local function clocked()
      return driver({ clock = function() ms = ms + 1 return ms end })
    end
    local function distinct(n)
      local out = {}
      for i = 1, n do out[i] = { 10000 + i, 1, 100 + (i % 7), true } end
      return out
    end
    local function dones()
      local n = 0
      for _, x in ipairs(notes) do if x[1] == "done" then n = n + 1 end end
      return n
    end
    -- Opens, reads 2000 items, ends the browse pass: the scan is saving.
    local function untilSaving()
      d.browseAnswer = "started"
      local s = GC.ForeverScan.New(clocked())
      s:OnAuctionHouseShow()
      rows = distinct(2000)
      s:OnReplicateUpdate()
      runRead(s)
      assert.equal("browsing", s:State())
      s:OnBrowsePassDone({})
      return s
    end

    before_each(function() ms = 0 end)

    it("freezes a slice a frame and says done once, with all of it saved", function()
      local s = untilSaving()
      assert.equal("saving", s:State())
      assert.is_true(s:IsBusy())
      assert.is_nil(store.fold)
      assert.equal(0, dones())
      runAll()
      assert.equal("idle", s:State())
      assert.equal(2000, store.fold.itemCount)
      local n = 0
      for _ in pairs(store.fold.items) do n = n + 1 end
      assert.equal(2000, n)
      assert.equal(1, dones())
    end)

    it("keeps a whole scan whole when the auction house closes while it saves", function()
      local s = untilSaving()
      s:OnAuctionHouseClosed()
      assert.equal("saving", s:State())
      runAll()
      assert.equal(2000, store.fold.itemCount)
      assert.is_nil(store.fold.partial)
      assert.equal(1, dones())
    end)

    it("reads a later stage of the dump that came while it saved, once the save is done", function()
      local s = untilSaving()
      rows = distinct(2600)
      s:OnReplicateUpdate()
      assert.equal("saving", s:State())
      runAll()
      assert.equal("idle", s:State())
      assert.equal(2600, store.fold.rows)
      assert.equal(2600, store.fold.itemCount)
    end)

    it("finishes a save under way at logout, before the game writes the save", function()
      local s = untilSaving()
      s:OnLogout()
      assert.equal("idle", s:State())
      assert.equal(2000, store.fold.itemCount)
      runAll()
      assert.equal(1, dones())
    end)
  end)

  -- A dump read to the end is the whole auction house, however the browse pass after it ended.
  it("keeps a whole dump, not partial, when the auction house closes during the browse pass", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 20, 1340, true } }
    s:OnReplicateUpdate()
    assert.equal("browsing", s:State())
    s:OnAuctionHouseClosed()
    assert.equal(67, GC.ForeverFold.Decode(store.fold.items[2589]).min)
    assert.is_nil(store.fold.partial)
    assert.equal(now, store.fold.at)
  end)

  -- Review, 2026-11-06: a whole, fresh dump whose browse pass ended early (a Deals row opened,
  -- which aborts the pass; the player's own search; the auction house closed; the watchdog) was
  -- merged UNDER the saved fold: the saved entry won for every item both held, and `at` kept the
  -- old stamp. It replaces the saved fold now, stamped now.
  for _, ending in ipairs({ "a Deals row opened", "the auction house closed", "the watchdog" }) do
    it("replaces a fresher-than-2-h saved fold with a whole dump when " .. ending .. " ends its browse pass", function()
      store.fold = { source = "replicate+browse", region = 90, realm = "Forever", faction = "Horde",
        at = now - 1800, rows = 9000, itemCount = 2, rev = 4,
        items = { [1000] = "999,40,4,;0x40", [9999] = "70,40,4,;5x10 5x30" } }
      d.browseAnswer = "started"
      local s = GC.ForeverScan.New(driver())
      s:OnAuctionHouseShow()
      rows = dump(500, 1000)                     -- the whole book: item 1000 at 100-106c
      runRead(s)
      assert.equal("browsing", s:State())
      if ending == "a Deals row opened" then s:OnBrowsePassAbandoned({})
      elseif ending == "the auction house closed" then s:OnAuctionHouseClosed()
      else runAll() end
      local fold = store.fold
      assert.equal(100, GC.ForeverFold.Decode(fold.items[1000]).min) -- the fresh price, not 999c
      assert.is_nil(fold.items[9999])            -- not on sale in the whole book
      assert.equal(now, fold.at)
      assert.is_nil(fold.partial)
      assert.equal(1, fold.itemCount)
      assert.equal(5, fold.rev)
      assert.equal(now, store.foldAts[#store.foldAts])
    end)
  end

  -- A cut read (here: the dump emptied under the read) still merges into a fuller saved fold,
  -- exactly as a browse-only top-up does, rather than replace it and lose every item the saved
  -- fold priced that this thin read never reached.
  it("merges a cut replicate read into a fuller saved fold instead of replacing it", function()
    store.fold = { source = "replicate", region = 90, realm = "Forever", faction = "Horde",
      ruleset = nil, at = now - 500, rows = 9000, items = { [9999] = "70,40,4,;5x10 5x30" } }
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()                        -- first batch (2000 rows) now
    rows = {}                                    -- gone under the read
    runRead(s)
    assert.equal("wide", d.browse)
    s:OnBrowsePassAbandoned({ [3000] = { floor = 500, qty = 2 } })
    assert.equal("70,40,4,;5x10 5x30", store.fold.items[9999]) -- the saved fold's own item, kept
    assert.equal(500, GC.ForeverFold.Decode(store.fold.items[3000]).min) -- this read's item, added
    assert.is_true(store.fold.partial)
    assert.equal(now - 500, store.fold.at)
  end)

  it("leaves the saved fold untouched when a cut dump brings nothing whole", function()
    store.fold = { source = "replicate", region = 90, realm = "Forever", faction = "Horde",
      ruleset = nil, at = now - 500, rows = 9000, items = { [1000] = "70,40,4,;5x10 5x30" } }
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()                        -- first batch (2000 rows) now
    rows = {}                                    -- the beta: gone by +10 s
    assert.has_no.errors(runAll)
    assert.equal("70,40,4,;5x10 5x30", store.fold.items[1000]) -- not the cut dump's short read
    assert.is_nil(store.fold.partial)
    assert.equal(9000, store.fold.rows)
  end)

  -- Both reads are incomplete; an item both the saved fold and this attempt priced takes this
  -- attempt's entry, since it is the newer of the two.
  it("takes the new cut replicate's entry over an already-partial saved fold's", function()
    store.fold = { source = "replicate", region = 90, realm = "Forever", faction = "Horde",
      ruleset = nil, at = now - 500, rows = 9000, partial = true,
      items = { [1000] = "999,1,1,;", [9999] = "70,40,4,;5x10 5x30" } }
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()
    rows = {}                                    -- cut: only the browse pass prices item 1000
    runRead(s)
    s:OnBrowsePassDone({ [1000] = { floor = 80, qty = 30 } })
    assert.equal(80, GC.ForeverFold.Decode(store.fold.items[1000]).min) -- replaced: this read saw it too
    assert.equal("70,40,4,;5x10 5x30", store.fold.items[9999])        -- kept: this read never saw it
  end)

  -- A partial-replicate merge must not keep an old fold's prices alive forever: if the saved
  -- fold is already older than the merge window, a partial read replaces it wholesale (same as a
  -- non-partial one always has) rather than topping it up again.
  it("replaces a same-house full fold instead of merging when it is older than the merge window", function()
    local oldAt = now - (GC.ForeverScan.C.MERGE_MAX_AGE_SECONDS + 1)
    store.fold = { source = "replicate", region = 90, realm = "Forever", faction = "Horde",
      ruleset = nil, at = oldAt, rows = 9000, items = { [9999] = "70,40,4,;5x10 5x30" } }
    d.browseAnswer = "running"                   -- the browse pass never ends: the watchdog commits
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(500)
    assert.has_no.errors(runAll)
    assert.is_nil(store.fold.items[9999]) -- the stale fold is replaced, not topped up
    assert.equal(now, store.fold.at)      -- stamped fresh, not the old fold's `at`
  end)

  -- The owner's client, 2026-11-10: a whole scan at 19:24 (249,543 rows, 4,792 items with their
  -- lots), then one at 22:47 the client cut at 2,048 rows, whose browse pass priced 470 items by
  -- their lowest price alone. Three hours was past the window, the cut read replaced the whole
  -- one, and the Deals board had nothing to weigh.
  it("keeps a whole scan from earlier in the session under a cut read three hours later", function()
    store.fold = { source = "replicate", region = 90, realm = "Forever", faction = "Horde",
      ruleset = nil, at = now - (3 * 3600 + 23 * 60), rows = 9000,
      items = { [9999] = "70,40,4,;5x10 5x30", [1000] = "70,40,4,;5x10 5x30" } }
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()
    rows = {}                                    -- cut
    runRead(s)
    s:OnBrowsePassAbandoned({ [1000] = { floor = 60, qty = 45 } })
    assert.equal("70,40,4,;5x10 5x30", store.fold.items[9999])        -- the whole scan's lots, kept
    assert.equal(60, GC.ForeverFold.Decode(store.fold.items[1000]).min) -- its floor as the pass saw it now
    assert.is_true(store.fold.partial)
  end)

  it("keeps a journal of the scan's steps in the save, the last of them only", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(500)
    assert.has_no.errors(runAll)
    local steps = {}
    for _, e in ipairs(store.journal) do steps[#steps + 1] = e[2] end
    assert.equal("opened", steps[1])
    assert.equal("asked", steps[2])
    assert.is_truthy(table.concat(steps, ","):find("rows,read", 1, true))
    assert.equal(now, store.journal[1][1])
    -- The same step again is counted on its line, not written again.
    local before = #store.journal
    for _ = 1, 200 do s:OnAuctionHouseClosed() end
    assert.equal(before + 1, #store.journal)
    assert.same({ "closed", 200 }, { store.journal[#store.journal][2], store.journal[#store.journal][5] })
    for i = 1, 200 do s:OnAuctionHouseShow(); if i % 2 == 0 then s:OnAuctionHouseClosed() end end
    assert.equal(GC.ForeverScan.C.JOURNAL_KEEP, #store.journal)
  end)

  it("stops a frame's read at its time budget, gear links included, and still finishes the dump", function()
    local ms = 0
    local s = GC.ForeverScan.New(driver({
      clock = function() return ms end,
      rowInfo = function(i)
        ms = ms + 0.004                          -- an ordinary row
        local r = rows[i + 1]
        if not r then return nil end
        return r[1], r[2], r[3], r[4]
      end,
      isGearLot = function(itemID) return itemID % 2 == 0 end,
      rowLink = function(i)
        ms = ms + 0.02                           -- a gear row's link read and parse costs more
        return ("item:%d::::::0:0"):format(rows[i + 1][1])
      end,
    }))
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()                        -- the first frame, inside the event
    local first = noted("progress")[2]
    assert.is_true(first < GC.ForeverScan.C.READ_BATCH)
    assert.is_true(first >= GC.ForeverScan.C.READ_MIN_ROWS)
    assert.is_true(ms <= GC.ForeverScan.C.READ_BUDGET_MS + 0.024 * GC.ForeverScan.C.READ_CLOCK_EVERY)
    runAll()
    assert.equal(5000, store.fold.rows)
    assert.is_nil(store.fold.partial)
  end)

  it("keeps READ_BATCH rows a frame for a driver with no clock", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()
    assert.equal(GC.ForeverScan.C.READ_BATCH, noted("progress")[2])
  end)

  it("treats a dump of exactly SUSPECT_CAP rows as a page and browses wide", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(GC.ForeverScan.C.SUSPECT_CAP)
    runRead(s)
    assert.equal("wide", d.browse)
    s:OnBrowsePassDone({ [1001] = { floor = 60, qty = 900 } })
    assert.is_true(store.fold.partial)
  end)

  -- The beta, 28.09: a read of 2048 rows of a ~66k-row house priced Linen Cloth at 2g from one lot
  -- of 201; the floor was 64c. Every page multiple is a cut dump, and the browse floor replaces
  -- what the dump saw.
  it("treats any page multiple as a cut dump: the browse floor replaces the dump's, dump-only items go", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP - 1)
    rows[#rows + 1] = { 2589, 1, 20000, true }   -- the one Linen Cloth lot the cut dump reached
    runRead(s)
    assert.equal("wide", d.browse)
    s:OnBrowsePassDone({ [2589] = { floor = 64, qty = 5814 } })
    local fold = store.fold
    assert.is_true(fold.partial)
    assert.equal(2048, fold.rows)
    assert.equal(1, fold.itemCount)
    local e = GC.ForeverFold.Decode(fold.items[2589])
    assert.equal(64, e.min); assert.equal(5814, e.qty); assert.is_true(e.browse)
  end)

  it("keeps a whole dump whose size is not a page multiple", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP + 1)
    runRead(s)
    assert.equal("classes", d.browse)
    s:OnBrowsePassDone({})
    assert.is_nil(store.fold.partial)
    assert.equal(50, store.fold.itemCount)
  end)

  it("merges the browse pass: items the dump lacked, never a variant, never over a dump row", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 20, 1340, true } }
    s:OnReplicateUpdate()
    assert.equal("browsing", s:State())
    assert.is_nil(store.fold)
    s:OnBrowsePassDone({
      [2589] = { floor = 60, qty = 10 },
      [3000] = { floor = 500, qty = 2 },
      [4000] = { floor = 9, qty = 1, variants = true },
    })
    runAll()                                     -- the browse timeout is a no-op now
    local fold = store.fold
    assert.equal("replicate+browse", fold.source)
    assert.equal(67, GC.ForeverFold.Decode(fold.items[2589]).min)
    assert.is_true(GC.ForeverFold.Decode(fold.items[3000]).browse)
    assert.is_nil(fold.items[4000])
  end)

  it("saves a whole dump whole when the browse pass never finishes", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 20, 1340, true } }
    runAll()
    assert.is_nil(store.fold.partial)            -- the dump was read to the end
    assert.equal("replicate", store.fold.source)
    assert.is_true(noted("done")[2].givenUp)
  end)

  -- Beta, 11.10: a cut dump's wide pass got no page for 15 s and the stall watchdog gave it up;
  -- the scan waited out BROWSE_WAIT_SECONDS with the SCAN button on SCANNING under "stalled".
  it("saves at once what the given-up browse pass saw, and is free again", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP)
    runRead(s)
    assert.equal("browsing", s:State())
    s:OnBrowsePassAbandoned({
      [2589] = { floor = 64, qty = 5814 },
      [4000] = { floor = 9, qty = 1, variants = true },
    })
    assert.is_false(s:IsBusy())
    local fold = store.fold
    assert.is_true(fold.partial)
    assert.equal("replicate+browse", fold.source)
    assert.equal(1, fold.itemCount)              -- the cut dump's own items go, as after a whole pass
    assert.equal(64, GC.ForeverFold.Decode(fold.items[2589]).min)
    assert.is_nil(fold.items[4000])
    assert.is_true(noted("done")[2].givenUp)
    local saved = #notes
    runAll()                                     -- the browse timeout finds nothing to do
    assert.equal(saved, #notes)
  end)

  -- A player, 2026-11-17 (0.29.0, and 0.28.1 the same): SCAN after a search of their own on the
  -- auction house's Buy list. The pass the scan armed could not start behind that search, the scan
  -- stopped waiting for it after BROWSE_WAIT_SECONDS and went idle, and the pass stayed armed: SCAN
  -- read SCANNING with no count beside it and every press answered "full scan already in
  -- progress", until the auction house closed. The wait and the pass now end together.
  describe("when the wait for its browse pass runs out", function()
    it("gives the pass up, and keeps what the pass had seen", function()
      d.browseAnswer = "started"
      local s
      local stopped = 0
      s = GC.ForeverScan.New(driver({
        -- UI/SniperFrame.lua's GC.Sniper.StopBrowsePass: the pass's own Abort answers the scan.
        stopBrowse = function()
          stopped = stopped + 1
          s:OnBrowsePassAbandoned({ [2589] = { floor = 64, qty = 5814 } })
        end,
      }))
      store.requestedAt = now - 60               -- inside the throttle: SCAN browses
      s:OnAuctionHouseShow()
      assert.equal("cooldown", s:Request("button"))
      assert.equal("browsing", s:State())
      runAll()                                   -- BROWSE_WAIT_SECONDS, and no pass ended
      assert.equal(1, stopped)
      assert.is_false(s:IsBusy())
      assert.equal(64, GC.ForeverFold.Decode(store.fold.items[2589]).min)
      local dones = 0
      for _, n in ipairs(notes) do if n[1] == "done" then dones = dones + 1 end end
      assert.equal(1, dones)                     -- saved once, by the pass's end
      assert.is_true(noted("done")[2].givenUp)
    end)

    it("saves what it has when no pass was left to give up", function()
      d.browseAnswer = "started"
      local stopped = 0
      local s = GC.ForeverScan.New(driver({ stopBrowse = function() stopped = stopped + 1 end }))
      s:OnAuctionHouseShow()
      rows = { { 2589, 20, 1340, true } }
      runAll()
      assert.equal(1, stopped)
      assert.is_false(s:IsBusy())
      assert.equal("replicate", store.fold.source)
      assert.is_true(noted("done")[2].givenUp)
    end)
  end)

  -- The same report: past the throttle the list was read in seconds, and sat unsaved for the
  -- whole BROWSE_WAIT_SECONDS behind a pass the player's own search held back, the board still on
  -- prices half an hour old. A list read to the end is every price there is (commit's `whole`):
  -- it is saved at once, without the pass.
  describe("when the player's own use of the auction house holds a browse pass back", function()
    it("saves a list read to the end at once, without the pass", function()
      d.browseAnswer = "started"
      local s = GC.ForeverScan.New(driver({ browseHeld = function() return true end }))
      s:OnAuctionHouseShow()
      rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP + 1)
      runRead(s)
      assert.is_nil(d.browse)                    -- no pass was asked for
      assert.is_false(s:IsBusy())
      assert.is_nil(store.fold.partial)
      assert.equal("replicate", store.fold.source)
      assert.equal(50, store.fold.itemCount)
      assert.is_nil(noted("done")[2].givenUp)
    end)

    it("ends a pass an earlier stage of the list armed", function()
      d.browseAnswer = "started"
      local stopped = 0
      local s = GC.ForeverScan.New(driver({
        browseHeld = function() return true end,
        stopBrowse = function() stopped = stopped + 1 end,
      }))
      s:OnAuctionHouseShow()
      rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP)   -- the first stage, cut: its wide pass is armed
      runRead(s)
      assert.equal("wide", d.browse)
      assert.equal("browsing", s:State())
      rows = dump(60000 + 1)                     -- the rest lands while that pass waits
      s:OnReplicateUpdate()
      runRead(s)
      assert.equal(1, stopped)
      assert.is_false(s:IsBusy())
      assert.is_nil(store.fold.partial)
      assert.equal(60001, store.fold.rows)
    end)

    it("still waits for the pass after a list that was cut: the pass is the scan then", function()
      d.browseAnswer = "started"
      local s = GC.ForeverScan.New(driver({ browseHeld = function() return true end }))
      s:OnAuctionHouseShow()
      rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP)
      runRead(s)
      assert.equal("wide", d.browse)
      assert.equal("browsing", s:State())
      assert.is_nil(store.fold)
    end)

    it("asks for the pass as before when nothing holds it", function()
      d.browseAnswer = "started"
      local s = GC.ForeverScan.New(driver({ browseHeld = function() return false end }))
      s:OnAuctionHouseShow()
      rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP + 1)
      runRead(s)
      assert.equal("classes", d.browse)
      assert.equal("browsing", s:State())
    end)
  end)

  -- The client hands the dump over in stages, each with its own REPLICATE_ITEM_LIST_UPDATE (owner,
  -- 2026-09-30: 2048 rows, then 54139). A later stage that landed while the scan browsed after the
  -- first one was dropped, and the scan saved the cut first stage alone.
  it("reads a later stage of the dump that lands while it browses, in place of the first", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP)
    runRead(s)
    assert.equal("browsing", s:State())
    s:OnReplicateUpdate()                        -- the same stage again: nothing new
    assert.equal("browsing", s:State())
    rows = dump(5000)
    s:OnReplicateUpdate()
    assert.equal("reading", s:State())
    runRead(s)
    assert.equal("browsing", s:State())
    s:OnBrowsePassDone({})
    local fold = store.fold
    assert.equal(5000, fold.rows)
    assert.is_nil(fold.partial)
    assert.equal(50, fold.itemCount)
  end)

  -- Owner's journal, 2026-12-22: the whole list, 371,952 rows, was read two minutes in, and was saved
  -- three minutes after that: the wide pass of the first 1024 rows was still paging, and the scan
  -- waited BROWSE_WAIT_SECONDS for its end. That pass stood in for the list, and the list is here.
  it("saves a list read to the end at once, over the pass its first stage still has out", function()
    d.browseAnswer = "started"
    local stopped = 0
    local s
    s = GC.ForeverScan.New(driver({ stopBrowse = function()
      stopped = stopped + 1
      s:OnBrowsePassAbandoned({ [2589] = { floor = 1, qty = 1 } }) -- as the pass's own Abort says so
    end }))
    s:OnAuctionHouseShow()
    rows = dump(GC.ForeverScan.C.SUSPECT_CAP)
    runRead(s)
    assert.equal("browsing", s:State())
    rows = dump(5000)
    d.browseAnswer = "running"
    s:OnReplicateUpdate()
    runRead(s)
    assert.equal(1, stopped)
    assert.is_false(s:IsBusy())
    assert.equal(5000, store.fold.rows)
    assert.equal("replicate", store.fold.source)
    assert.is_nil(store.fold.partial)
    assert.is_nil(noted("done")[2].givenUp)
  end)

  -- The first stage was read, its browse pass was given up (Auto switched on, the player's own
  -- search) and the scan saved what it had; the rest of the dump lands about ten seconds after the
  -- request, and is the scan the fifteen-minute quota was spent on.
  it("reads the rest of the dump when it lands after the first stage's pass was given up", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(2 * GC.ForeverScan.C.SUSPECT_CAP)
    runRead(s)
    s:OnBrowsePassAbandoned({})
    assert.is_false(s:IsBusy())
    now = now + 9
    rows = dump(5000)
    s:OnReplicateUpdate()
    assert.equal("reading", s:State())
    runRead(s)
    s:OnBrowsePassDone({})
    assert.equal(5000, store.fold.rows)
    assert.is_nil(store.fold.partial)
  end)

  it("says since when it has been busy, and nothing when idle", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    assert.is_nil(s:Since())
    s:OnAuctionHouseShow()
    assert.equal(now, s:Since())
    local asked = now
    now = now + 3
    rows = dump(5000)
    runRead(s)
    assert.equal(asked, s:Since())               -- one scan, one clock: the read does not restart it
    s:OnBrowsePassDone({})
    assert.is_nil(s:Since())
    -- Inside the throttle the button's browse-only scan is a scan too.
    now = now + 60
    s:Request("button")
    assert.equal(now, s:Since())
  end)

  it("reads a later stage that lands while it is still reading the first", function()
    d.browseAnswer = "running"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = dump(4096)
    s:OnReplicateUpdate()                        -- reads the first frame's share and goes on later
    assert.equal("reading", s:State())
    rows = dump(5000)
    s:OnReplicateUpdate()
    runRead(s)
    s:OnBrowsePassDone({})
    assert.equal(5000, store.fold.rows)
    assert.is_nil(store.fold.partial)
  end)

  it("ignores a given-up browse pass it was not waiting for", function()
    local s = GC.ForeverScan.New(driver())
    s:OnBrowsePassAbandoned({ [2589] = { floor = 64, qty = 5814 } })
    assert.equal("idle", s:State())
    assert.is_nil(store.fold)
    assert.equal(0, #notes)
  end)

  it("browses wide when the full scan never answers", function()
    d.browseAnswer = "started"
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    for _ = 1, GC.ForeverScan.C.WAIT_SECONDS / GC.ForeverScan.C.POLL_SECONDS do
      table.remove(timers, 1).fn()
    end
    assert.truthy(noted("noanswer"))
    assert.equal("wide", d.browse)
    s:OnBrowsePassDone({ [3000] = { floor = 500, qty = 2 } })
    assert.equal("browse", store.fold.source)
    assert.is_nil(store.fold.rows)
    assert.equal(1, noted("done")[2].items)
  end)

  it("says nothing was saved when neither the dump nor a browse pass came", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    runAll()
    assert.is_nil(store.fold)
    assert.truthy(noted("done"))
    assert.is_nil(noted("done")[2])
  end)

  it("inside the throttle: silent on open, the button browses and says how long, across a reload", function()
    local first = GC.ForeverScan.New(driver())
    first:OnAuctionHouseShow()
    runAll()
    now = now + 60
    notes = {}
    local reloaded = GC.ForeverScan.New(driver())  -- same store: a /reload
    assert.equal("cooldown", reloaded:OnAuctionHouseShow())
    assert.equal(1, d.replicated)
    assert.same({}, notes)
    assert.equal("cooldown", reloaded:Request("button"))
    assert.equal(1, d.replicated)
    assert.same({ "cooldown", 15 }, { notes[1][1], notes[1][2] })
    assert.equal("wide", d.browse)
  end)

  -- Final review I3: pressing SCAN inside the cooldown starts a browse-only accumulator (an
  -- empty GC.ForeverFold.New(), not derived from the stored fold at all), and completing it must
  -- not replace the fuller fold the earlier full scan already saved.
  it("merges a cooldown SCAN's browse-only result into the stored fold instead of replacing it", function()
    local s = GC.ForeverScan.New(driver())
    rows = { { 2589, 20, 1340, true } }
    s:OnAuctionHouseShow()
    runAll()
    local original = store.fold
    assert.equal("replicate", original.source)
    assert.equal(1, original.rows)
    local originalMin = GC.ForeverFold.Decode(original.items[2589]).min
    local originalAt = original.at
    now = now + 60
    d.browseAnswer = "started"
    assert.equal("cooldown", s:Request("button"))
    assert.equal("wide", d.browse)
    -- Priced at a much cheaper floor than the dump's own ladder: the merge keeps the dump's
    -- levels and depth, never a thin browse row in their place, and puts the new floor under them
    -- (review 2026-11-07: a known item's new cheap lot never reached the board until a whole dump).
    s:OnBrowsePassDone({ [2589] = { floor = 1, qty = 500 }, [3000] = { floor = 250, qty = 4 } })
    runAll()
    local fold = store.fold
    assert.equal("replicate", fold.source)  -- honest: still the dump's own fold, only topped up
    assert.equal(1, fold.rows)              -- unchanged: no new replicate rows were read
    assert.is_true(fold.partial)
    assert.equal(2, fold.itemCount)
    -- Final review I2b: the dump's own stamp, not the browse pass's later `now` -- the merged
    -- fold is still mostly the dump's own hour-old prices, and this is the age they get shown at.
    assert.equal(originalAt, fold.at)
    assert.not_equal(now, fold.at)
    local known = GC.ForeverFold.Decode(fold.items[2589])
    assert.same({ { 1, 1 }, { originalMin, 20 } }, known.ladder) -- the new floor, then the dump's
    assert.equal(500, known.qty)
    assert.is_false(known.browse)
    local added = GC.ForeverFold.Decode(fold.items[3000])
    assert.equal(250, added.min)
    assert.is_true(added.browse)
  end)

  -- Review, 2026-11-06: a merge keeps `at`, and may keep `itemCount` while it overwrote entries;
  -- the Deals board (Core/ForeverDeals.lua) tells one write from the next by `rev`.
  it("bumps the fold's revision on every write, a merge that adds nothing included", function()
    local s = GC.ForeverScan.New(driver())
    rows = { { 2589, 20, 1340, true } }
    s:OnAuctionHouseShow()
    runAll()
    assert.equal(1, store.fold.rev)
    local at, count = store.fold.at, store.fold.itemCount
    now = now + 60
    d.browseAnswer = "started"
    assert.equal("cooldown", s:Request("button"))
    s:OnBrowsePassDone({ [2589] = { floor = 1, qty = 500 } })   -- an item the fold already has
    assert.equal(2, store.fold.rev)
    assert.equal(at, store.fold.at)
    assert.equal(count, store.fold.itemCount)
  end)

  -- Parked N1 (plan 3b, final review): a cooldown SCAN's browse-only result must not merge into
  -- a full fold from a DIFFERENT auction house -- another realm inside the same account-wide
  -- 15-minute window, say -- or that realm's saved prices get stamped with this realm's passport.
  it("never merges a browse-only scan into another auction house's fold", function()
    local realm = "Forever"
    local s = GC.ForeverScan.New(driver({ passport = function()
      return { interface = 16001, build = "1.60.1.70009", region = 90, realm = realm, faction = "Horde" }
    end }))
    rows = { { 2589, 20, 1340, true } }
    s:OnAuctionHouseShow()
    runAll()
    assert.equal("Forever", store.fold.realm)
    realm = "Forever-PvP"
    now = now + 60
    d.browseAnswer = "started"
    assert.equal("cooldown", s:Request("button"))
    s:OnBrowsePassDone({ [3000] = { floor = 250, qty = 4 } })
    runAll()
    assert.equal("Forever-PvP", store.fold.realm)
    assert.equal("browse", store.fold.source)
    assert.is_nil(store.fold.items[2589])      -- realm A's price is not carried into realm B
    assert.equal(250, GC.ForeverFold.Decode(store.fold.items[3000]).min)
  end)

  it("never lets a stamp from the future lock the scan", function()
    store.requestedAt = now + 3600
    local s = GC.ForeverScan.New(driver())
    assert.equal("started", s:OnAuctionHouseShow())
  end)

  it("folds somebody else's dump while idle and stamps the throttle, asking nothing", function()
    store.requestedAt = now - 60
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()                       -- cooldown: idle, AH open
    rows = { { 2589, 20, 1340, true } }
    now = now + 5
    s:OnReplicateUpdate()
    runAll()
    assert.is_nil(d.replicated)
    assert.equal(now, store.requestedAt)
    assert.truthy(store.fold)
  end)

  it("reads a dump once: a repeat event for the same dump reads nothing, a new one is read", function()
    local reads = 0
    local s = GC.ForeverScan.New(driver({
      rowInfo = function(i)
        reads = reads + 1
        local r = rows[i + 1]
        if not r then return nil end
        return r[1], r[2], r[3], r[4]
      end,
    }))
    s:OnAuctionHouseShow()
    rows = dump(3000)
    s:OnReplicateUpdate()
    s:OnReplicateUpdate()                        -- while reading: nothing new starts
    runAll()
    assert.equal(3000, reads)
    assert.equal("idle", s:State())
    now = now + 60
    s:OnReplicateUpdate()                        -- the same dump, fired again: ignored
    runAll()
    assert.equal(3000, reads)
    rows = dump(3100)                            -- a dump of another size: somebody else's new one
    s:OnReplicateUpdate()
    runAll()
    assert.equal(6100, reads)
    now = now + GC.ForeverScan.C.COOLDOWN_SECONDS
    s:OnReplicateUpdate()                        -- past the throttle window: a new dump, read
    runAll()
    assert.equal(9200, reads)
  end)

  it("ignores a dump while the auction house is closed", function()
    local s = GC.ForeverScan.New(driver())
    rows = { { 2589, 20, 1340, true } }
    s:OnReplicateUpdate()
    assert.is_nil(store.fold)
    assert.equal("idle", s:State())
  end)

  it("closing the auction house: nothing saved while waiting, nor from a dump cut mid-read", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    s:OnAuctionHouseClosed()
    assert.equal("idle", s:State())
    assert.is_nil(store.fold)
    runAll()                                     -- the stale poll does nothing
    store.requestedAt = nil
    s:OnAuctionHouseShow()
    rows = dump(5000)
    s:OnReplicateUpdate()
    s:OnAuctionHouseClosed()
    assert.is_nil(store.fold)                    -- 2000 of 5000 rows: every item it reached is short
    runAll()
    assert.is_nil(store.fold)
    assert.equal("idle", s:State())
  end)

  it("answers busy while a scan runs, and closed when the auction house is shut", function()
    local s = GC.ForeverScan.New(driver())
    assert.equal("closed", s:Request("button"))
    assert.equal("closed", notes[1][1])
    s:OnAuctionHouseShow()
    assert.equal("busy", s:Request("button"))
  end)

  it("saves nothing from a dump of bid-only rows", function()
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 1, 0, true } }
    runAll()
    assert.is_nil(store.fold)
    assert.is_nil(noted("done")[2])
  end)

  it("replaces the previous fold whole", function()
    store.fold = { items = { [1] = "5,1,1,;0x1" } }
    local s = GC.ForeverScan.New(driver())
    s:OnAuctionHouseShow()
    rows = { { 2589, 20, 1340, true } }
    runAll()
    assert.is_nil(store.fold.items[1])
  end)

  it("saves the gear lots of a full dump beside the fold, stamped with the fold's own time", function()
    local links = {}
    local s = GC.ForeverScan.New(driver({
      isGear = function(id) return id == 15210 or id == 6125 end,
      rowLink = function(i) return links[i + 1] end,
    }))
    rows = { { 2589, 20, 1340, true }, { 15210, 1, 900, true }, { 15210, 1, 500, true }, { 6125, 1, 300, false } }
    links = { "item:2589", "item:15210:0:0:0:0:0:-12:1583", "item:15210:0:0:0:0:0:-9:1583", nil }
    s:OnAuctionHouseShow()
    runAll()
    assert.equal(store.fold.at, store.gear.at)
    assert.equal(2, store.gear.v)
    -- 6125's link had not loaded (nil): no version, no lot. 2589 is not gear.
    assert.same({ [15210] = "500:-9:1583:0 900:-12:1583:0" }, store.gear.items)
    -- The fold itself is folded exactly as before: its strings never carry a link.
    assert.equal(2, GC.ForeverFold.Decode(store.fold.items[15210]).lots)
    for _, encoded in pairs(store.fold.items) do assert.is_nil(encoded:find("item:", 1, true)) end
  end)

  -- HERO probe P1b (13.11): 28,736 of the 79,250 gear rows a scan read had no link yet, and a row
  -- with no link has no version, so a third of the gear on sale never reached the upgrades. Such a
  -- row is read again after the save, once a second, while its link loads. Links from the probe.
  describe("gear rows whose links load after the read", function()
    local INTELLECT = "|cnIQ2:|Hitem:15211::::::::17:1488:::1:12729::::::|h[Militant Shortsword of Intellect]|h|r"
    local MAGIC = "|cnIQ2:|Hitem:15211::::::::17:1488::1:1:12917:1:28:5240:::::|h[Militant Shortsword of Magic]|h|r"
    local POWER = "|cnIQ2:|Hitem:15210::::::::17:1488:::1:12733::::::|h[Raider Shortsword of Power]|h|r"
    local links, asked, reads

    local function lateDriver(over)
      local drv = driver({
        isGear = function(id) return id == 15210 or id == 15211 end,
        rowLink = function(i) return links[i + 1] end,
        rowInfo = function(i)
          reads = reads + 1
          local r = rows[i + 1]
          if not r then return nil end
          return r[1], r[2], r[3], r[4]
        end,
        requestLoad = function(id) asked[#asked + 1] = id end,
      })
      for k, v in pairs(over or {}) do drv[k] = v end
      return drv
    end

    -- Opens, reads the dump and saves it; the late pass's first second is the one timer left.
    local function scanned(drv)
      local s = GC.ForeverScan.New(drv or lateDriver())
      s:OnAuctionHouseShow()
      runRead(s)
      assert.equal("idle", s:State())
      return s
    end

    local function seconds()
      local n = 0
      for _, x in ipairs(timers) do if x.s == 1 then n = n + 1 end end
      return n
    end

    before_each(function()
      links, asked, reads = {}, {}, 0
      rows = { { 2589, 20, 1340, true }, { 15211, 1, 1930, true }, { 15211, 1, 1918, true },
        { 15210, 1, 819, true }, { 15211, 1, 1949, true } }
      links = { "item:2589", INTELLECT, nil, nil, nil }
    end)

    it("reads a gear row whose link was not loaded yet once it loads, and saves it with the scan", function()
      local s = scanned()
      -- Saved at once with what had a link; each waiting item's data asked for once.
      assert.same({ [15211] = "1930:0:0:12729" }, store.gear.items)
      assert.same({ 15211, 15210 }, asked)
      assert.is_false(s:IsBusy())                    -- the scanner is free: the pass is no scan
      assert.equal(1, seconds())
      links[3] = MAGIC
      table.remove(timers, 1).fn()                   -- a second later: Magic loaded
      assert.same({ [15211] = "1930:0:0:12729" }, store.gear.items) -- written once, at the end
      links[4], links[5] = POWER, INTELLECT
      table.remove(timers, 1).fn()                   -- every row read: the pass ends
      assert.equal(0, #timers)
      assert.equal(2, store.gear.v)
      assert.equal(store.fold.at, store.gear.at)
      assert.same({ [15211] = "1918:0:0:12917 1930:0:0:12729", [15210] = "819:0:0:12733" }, store.gear.items)
      assert.same({ missing = 3, found = 3 }, store.gear.late)
      assert.same({ missing = 3, found = 3 }, noted("late")[2])
      -- The fold itself is the read's: every lot of the item, links or not.
      assert.equal(3, GC.ForeverFold.Decode(store.fold.items[15211]).lots)
    end)

    it("gives up on late links after GEAR_LATE_SECONDS and when the auction house closes", function()
      scanned()
      local ticks = 0
      while #timers > 0 do
        local t = table.remove(timers, 1)
        if t.s == 1 then ticks = ticks + 1 end
        t.fn()
      end
      assert.equal(GC.ForeverScan.C.GEAR_LATE_SECONDS, ticks)
      assert.same({ missing = 3, found = 0 }, store.gear.late)
      assert.same({ [15211] = "1930:0:0:12729" }, store.gear.items)
      -- Closed: the pass ends there, with what it found, and reads nothing more.
      store, timers, notes, now = {}, {}, {}, now + GC.ForeverScan.C.COOLDOWN_SECONDS
      local s = scanned()
      links[3] = MAGIC
      table.remove(timers, 1).fn()
      s:OnAuctionHouseClosed()
      assert.same({ missing = 3, found = 1 }, store.gear.late)
      assert.equal("1918:0:0:12917 1930:0:0:12729", store.gear.items[15211])
      local before = reads
      runAll()
      assert.equal(before, reads)
      -- At logout too (a /reload right after the scan): what was found is kept.
      store, timers, notes, now = {}, {}, {}, now + GC.ForeverScan.C.COOLDOWN_SECONDS
      links[3] = nil
      s = scanned()
      links[4] = POWER
      table.remove(timers, 1).fn()
      s:OnLogout()
      assert.same({ missing = 3, found = 1 }, store.gear.late)
      assert.equal("819:0:0:12733", store.gear.items[15210])
      before = reads
      runAll()                                       -- the second it had asked for finds it over
      assert.equal(before, reads)
    end)

    -- The client has a clock (debugprofilestop): there each second's rows are read a frame at a
    -- time within the read's own budget, a link read and parse being the cost READ_BUDGET_MS is for.
    it("reads the waiting rows within the read's frame budget, READ_BATCH a second at most", function()
      local C = GC.ForeverScan.C
      local ms, loaded, calls = 0, false, 0
      local s = GC.ForeverScan.New(driver({
        clock = function() return ms end,
        rowInfo = function(i)
          ms, calls = ms + 0.004, calls + 1
          local r = rows[i + 1]
          if not r then return nil end
          return r[1], r[2], r[3], r[4]
        end,
        isGearLot = function() return true end,
        rowLink = function(i)
          ms = ms + 0.02                             -- a link read and parse costs more
          if loaded then return (INTELLECT:gsub("15211", tostring(rows[i + 1][1]))) end
        end,
      }))
      s:OnAuctionHouseShow()
      rows = dump(3000)
      s:OnReplicateUpdate()
      local guard = 0
      while s:State() ~= "idle" do
        guard = guard + 1
        assert(guard < 1000, "runaway timers")
        table.remove(timers, 1).fn()
      end
      assert.same({ 1 }, { timers[1].s })            -- the pass's first second, and nothing else
      loaded = true
      local perSecond, frames = {}, 0
      while #timers > 0 do
        local t = table.remove(timers, 1)
        if t.s == 1 then perSecond[#perSecond + 1] = 0 end
        local before, at = calls, ms
        t.fn()
        local read = calls - before
        perSecond[#perSecond] = perSecond[#perSecond] + read
        if read > 0 then
          frames = frames + 1
          assert.is_true(read < C.READ_BATCH)
          assert.is_true(ms - at <= C.READ_BUDGET_MS + 0.024 * C.READ_CLOCK_EVERY)
        end
      end
      assert.same({ C.READ_BATCH, 3000 - C.READ_BATCH }, perSecond)
      assert.is_true(frames > #perSecond)            -- the budget cut every second into frames
      assert.same({ missing = 3000, found = 3000 }, store.gear.late)
    end)

    it("never adds a late row whose index now holds another item", function()
      scanned()
      rows[3] = { 15210, 1, 500, true }              -- the dump under the index changed
      links[3] = POWER
      links[5] = INTELLECT
      table.remove(timers, 1).fn()
      runAll()
      assert.is_nil(store.gear.items[15210])
      assert.same({ missing = 3, found = 1 }, store.gear.late)
      -- Another scan that starts ends the pass: a new dump's rows are no index of this one's.
      store, timers, notes, now = {}, {}, {}, now + GC.ForeverScan.C.COOLDOWN_SECONDS
      local s = scanned()
      local saved = store.gear
      rows[#rows + 1] = { 15210, 1, 400, true }       -- a dump of another size: somebody else's new one
      links = { "item:2589", INTELLECT, MAGIC, POWER, INTELLECT, POWER }
      s:OnReplicateUpdate()
      assert.are_not.equal(saved, store.gear)       -- the new read saved its own lots
      assert.is_nil(store.gear.late)
      runAll()
      assert.is_nil(store.gear.late)                -- and the old pass wrote nothing over them
    end)
  end)

  -- Final review M6: gear lots are a narrower question than the fold's own "g" flag -- the
  -- Upgrade Finder never compares a trinket or a shirt -- so it is its own driver field, checked
  -- separately from isGear (which still covers every weapon/armor item for the fold).
  it("keeps trinkets and shirts out of the gear lots via isGearLot, even when isGear allows them", function()
    local s = GC.ForeverScan.New(driver({
      isGear = function() return true end,               -- the fold's flag: unaffected by M6
      isGearLot = function(id) return id ~= 999 end,      -- 999 is a trinket, say
      rowLink = function() return "item:15210" end,
    }))
    rows = { { 15210, 1, 900, true }, { 999, 1, 100, true } }
    s:OnAuctionHouseShow()
    runAll()
    assert.is_nil(store.gear.items[999])
    assert.truthy(store.gear.items[15210])
    assert.truthy(store.fold.items[999])   -- still folded normally, just not lotted
  end)

  it("saves no gear lots from a driver that reads no links, and the fold as before", function()
    local s = GC.ForeverScan.New(driver({ isGear = function() return true end }))
    rows = { { 15210, 1, 900, true } }
    s:OnAuctionHouseShow()
    runAll()
    assert.is_nil(store.gear)
    assert.truthy(store.fold.items[15210])
  end)

  -- Final review I2b: the merged fold's `at` stays the DUMP's own honest stamp, not the later
  -- browse pass's -- most of what it prices is still up to hours old, and restamping it to "now"
  -- on every top-up is exactly the lie the companion upload and the site's "N minutes ago" caught.
  it("keeps the gear lots through a cooldown SCAN's browse-only top-up, at the dump's own honest stamp", function()
    local s = GC.ForeverScan.New(driver({ isGear = function(id) return id == 15210 end,
      rowLink = function() return "item:15210" end }))
    rows = { { 15210, 1, 900, true } }
    s:OnAuctionHouseShow()
    runAll()
    local items = store.gear.items
    local dumpAt = store.fold.at
    now = now + 60
    d.browseAnswer = "started"
    assert.equal("cooldown", s:Request("button"))
    s:OnBrowsePassDone({ [3000] = { floor = 250, qty = 4 } })
    runAll()
    assert.equal(dumpAt, store.fold.at)          -- kept, not bumped to the merge's `now`
    assert.not_equal(now, store.fold.at)
    assert.equal(store.fold.at, store.gear.at)
    assert.equal(items, store.gear.items)
  end)

  it("drops the gear lots when a browse-only scan replaces another auction house's fold", function()
    local realm = "Forever"
    local s = GC.ForeverScan.New(driver({
      isGear = function() return true end,
      rowLink = function() return "item:15210" end,
      passport = function()
        return { interface = 16001, build = "1.60.1.70009", region = 90, realm = realm, faction = "Horde" }
      end,
    }))
    rows = { { 15210, 1, 900, true } }
    s:OnAuctionHouseShow()
    runAll()
    assert.truthy(store.gear)
    realm, now, d.browseAnswer = "Forever-PvP", now + 60, "started"
    s:Request("button")
    s:OnBrowsePassDone({ [3000] = { floor = 250, qty = 4 } })
    runAll()
    assert.is_nil(store.gear)
  end)

  describe("module", function()
    local db
    local function passport(interface, region, realm)
      return driver({ passport = function() return { interface = interface, region = region, realm = realm } end })
    end

    before_each(function()
      db = {}
    end)

    it("is off on retail: no store, no value, no key written", function()
      assert.is_false(GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon")))
      assert.is_false(GC.ForeverScan.Enabled())
      assert.is_nil(GC.ForeverScan.Store())
      assert.is_nil(GC.ForeverScan.ValueFor(2589))
      assert.is_nil(GC.ForeverScan.OnAuctionHouseShow())
      assert.is_nil(db.foreverScan)
      -- Retail never reads a fold, a saved one included, and never asks who the character is.
      db.foreverScan = { fold = { region = 3, realm = "Silvermoon", faction = "Horde", items = {} } }
      assert.is_nil(GC.ForeverScan.Fold())
      assert.is_nil(GC.ForeverScan._passport)
    end)

    it("answers from the fold of this region and realm, and only reads", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      db.foreverScan = { fold = { region = 90, realm = "Forever", at = 5000,
        items = { [2589] = "67,4060,31,;0x936 3x3000", [7] = "900,1,,gb;" } } }
      local lock = { __newindex = function() error("ValueFor wrote to the save") end }
      setmetatable(db.foreverScan, lock)
      setmetatable(db.foreverScan.fold, lock)
      setmetatable(db.foreverScan.fold.items, lock)
      local v = GC.ForeverScan.ValueFor(2589)
      assert.same({ mv = 67, min = 67, currentQty = 4060, listings = 31, ts = 5000, source = "scan",
        kind = "own_scan" }, v)
      local g = GC.ForeverScan.ValueFor(7)
      assert.is_true(g.gear); assert.is_true(g.browse); assert.is_nil(g.listings)
      assert.is_nil(GC.ForeverScan.ValueFor(1))
    end)

    -- GetItemValue asks several times a row on every page of a pass, and once more for every row
    -- at its end: decoding the entry's text each time was most of that work.
    it("reads an entry's text once while it stays the same, and again once a scan changes it", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      db.foreverScan = { fold = { region = 90, realm = "Forever", at = 5000,
        items = { [2589] = "67,4060,31,;0x936 3x3000" } } }
      local decode, decoded = GC.ForeverFold.Decode, 0
      GC.ForeverFold.Decode = function(s) decoded = decoded + 1 return decode(s) end
      local first = GC.ForeverScan.ValueFor(2589)
      local again = GC.ForeverScan.ValueFor(2589)
      assert.equal(1, decoded)
      assert.same(first, again)
      -- A table of its own each time: a caller may write to what it is handed.
      assert.are_not.equal(first, again)
      db.foreverScan.fold = { region = 90, realm = "Forever", at = 6000, items = { [2589] = "70,10,2,;0x10" } }
      local fresh = GC.ForeverScan.ValueFor(2589)
      assert.equal(2, decoded)
      assert.equal(70, fresh.min)
      assert.equal(6000, fresh.ts)
      assert.is_nil(GC.ForeverScan.ValueFor(1))
      GC.ForeverFold.Decode = decode
    end)

    it("answers nothing for another region's or another realm's fold", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      db.foreverScan = { fold = { region = 1, realm = "Forever", at = 1, items = { [2589] = "67,1,1,;0x1" } } }
      assert.is_nil(GC.ForeverScan.ValueFor(2589))
      db.foreverScan.fold.region = 90
      db.foreverScan.fold.realm = "Forever-PvP"
      assert.is_nil(GC.ForeverScan.ValueFor(2589))
    end)

    it("hands out the fold only for this region and realm, and saves fold version 2", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      assert.is_nil(GC.ForeverScan.Fold())
      db.foreverScan = { fold = { region = 90, realm = "Forever", at = 5000, items = { [7] = "900,1,,gb;" } } }
      assert.equal(5000, GC.ForeverScan.Fold().at)
      db.foreverScan.fold.realm = "Forever-PvP"
      assert.is_nil(GC.ForeverScan.Fold())
      GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon"))
      assert.is_nil(GC.ForeverScan.Fold())
    end)

    -- Final review I1 (plan 3c): GoldCapDB is account-wide, so an alt on the same realm but of
    -- the other faction must not read the first character's fold as its own market -- the same
    -- "one auction house" the writer's sameHouse keeps.
    it("hands out the fold only to a character of the faction that scanned it", function()
      local function as(faction)
        return driver({ passport = function()
          return { interface = 16001, region = 90, realm = "Forever", faction = faction }
        end })
      end
      GC.ForeverScan.Init(db, as("Horde"))
      db.foreverScan = { fold = { region = 90, realm = "Forever", faction = "Horde", at = 5000,
        items = { [2589] = "67,1,1,;0x1" } } }
      assert.equal(5000, GC.ForeverScan.Fold().at)
      GC.ForeverScan.Init(db, as("Alliance"))
      assert.is_nil(GC.ForeverScan.Fold())
      assert.is_nil(GC.ForeverScan.ValueFor(2589))
      -- The ruleset, once the client names one: the same rule.
      db.foreverScan.fold.faction, db.foreverScan.fold.ruleset = "Alliance", "hardcore"
      GC.ForeverScan._ruleset = "normal"
      assert.is_nil(GC.ForeverScan.Fold())
      GC.ForeverScan._ruleset = nil
      assert.equal(5000, GC.ForeverScan.Fold().at)
    end)

    -- Blackwater is one house for both factions: a scan of it serves an alt of the other one too.
    it("hands out the scan of Blackwater by region, realm, server and ruleset, whatever the faction", function()
      local function as(over)
        return driver({ passport = function()
          local p = { interface = 16001, region = 90, realm = "Forever", server = "6949", faction = "Alliance" }
          for k, v in pairs(over or {}) do p[k] = v end
          return p
        end })
      end
      GC.ForeverScan.Init(db, as())
      assert.is_nil(GC.ForeverScan.Blackwater())
      local scan = { region = 90, realm = "Forever", server = "6949", faction = "Horde", at = 5000,
        items = { [2589] = "60,45,,b;" } }
      db.foreverScan.blackwater = scan
      assert.equal(scan, GC.ForeverScan.Blackwater())
      assert.is_nil(GC.ForeverScan.Fold())            -- never the home fold
      for i, other in ipairs({ { region = 3 }, { realm = "Forever-PvP" }, { server = "7001" } }) do
        GC.ForeverScan.Init(db, as(other))
        assert.is_nil(GC.ForeverScan.Blackwater(), i)
      end
      GC.ForeverScan.Init(db, as())
      GC.ForeverScan._ruleset, scan.ruleset = "normal", "hardcore"
      assert.is_nil(GC.ForeverScan.Blackwater())
      scan.ruleset, scan.at = nil, nil
      assert.is_nil(GC.ForeverScan.Blackwater())      -- a damaged save
      scan.at = 5000
      GC.ForeverScan.Init(db, as({ interface = 120100 }))
      assert.is_nil(GC.ForeverScan.Blackwater())
    end)

    it("has no countdown to a full list at Blackwater, and knows it is there without asking the client", function()
      local asked, neutral = 0, true
      d.browseAnswer = "started"
      GC.ForeverScan.Init(db, driver({ neutral = function() asked = asked + 1 return neutral end }))
      assert.is_false(GC.ForeverScan.AtBlackwater())
      GC.ForeverScan.OnAuctionHouseShow()
      asked = 0
      assert.is_true(GC.ForeverScan.AtBlackwater())
      assert.is_true(GC.ForeverScan.ReadingBlackwater())
      assert.is_nil(GC.ForeverScan.DueIn())
      assert.equal(0, asked)
      GC.ForeverScan.OnAuctionHouseClosed()
      assert.is_false(GC.ForeverScan.AtBlackwater())
      assert.is_false(GC.ForeverScan.ReadingBlackwater())
      assert.equal(0, GC.ForeverScan.DueIn())
      GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon"))
      assert.is_false(GC.ForeverScan.AtBlackwater())
      assert.is_false(GC.ForeverScan.ReadingBlackwater())
    end)

    -- The faction is read when the addon loads; a client that has not settled it yet answers
    -- nil there. The first read of the fold after it has settled holds it to the right one.
    it("learns the character's faction late when the client had not named it at load", function()
      local faction
      GC.ForeverScan.Init(db, driver({ passport = function()
        return { interface = 16001, region = 90, realm = "Forever", faction = faction }
      end }))
      db.foreverScan = { fold = { region = 90, realm = "Forever", faction = "Horde", at = 5000,
        items = { [2589] = "67,1,1,;0x1" } } }
      faction = "Alliance"
      assert.is_nil(GC.ForeverScan.Fold())
    end)

    -- Forever's client answers GetRealmName() with "" for a while after login, and the fold is read
    -- on every price read: 23 minutes of that at 43 reads a second, the passport read on each.
    it("reads the passport at most once every few seconds while the realm is unnamed, and settles once it is", function()
      local realm, calls = nil, 0
      now = 0
      GC.ForeverScan.Init(db, driver({ passport = function()
        calls = calls + 1
        return { interface = 16001, region = 90, realm = realm, faction = "Horde" }
      end }))
      db.foreverScan = { fold = { region = 90, realm = "Forever", faction = "Horde", at = 5000,
        items = { [2589] = "67,1,1,;0x1" } } }
      calls = 0
      local reads = 0
      for second = 0, 23 * 60 - 1 do
        now = second
        for _ = 1, 43 do
          GC.ForeverScan.Fold()
          reads = reads + 1
        end
      end
      assert.equal(59340, reads)
      assert.equal(23 * 60 / GC.ForeverScan.SETTLE_SECONDS, calls)
      assert.is_nil(GC.ForeverScan._realm)
      -- Named now: the next read past the interval takes it, and none reads the passport again.
      realm, now = "Other", now + GC.ForeverScan.SETTLE_SECONDS
      assert.is_nil(GC.ForeverScan.Fold())
      assert.equal("Other", GC.ForeverScan._realm)
      calls = 0
      for _ = 1, 100 do GC.ForeverScan.Fold() end
      assert.equal(0, calls)
    end)

    it("creates its store only in Forever, and summarises it in English", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      assert.equal(db.foreverScan, GC.ForeverScan.Store())
      db.foreverScan.requestedAt = 900
      db.foreverScan.fold = { source = "replicate", rows = 1024, itemCount = 300, partial = true, at = 950,
        region = 90, realm = "Forever", faction = "Horde", items = {} }
      local text = table.concat(GC.ForeverScan.Summary(1000), "\n")
      assert.truthy(text:find("last full-scan request 100s ago", 1, true))
      assert.truthy(text:find("last fold replicate, 1024 rows, 300 items, partial, 50s old", 1, true))
      assert.truthy(text:find("scanner idle", 1, true))
    end)

    it("says the three first-run lines once, and only in Forever", function()
      local printed = {}
      GC.Print = function(m) printed[#printed + 1] = m end
      GC.L = setmetatable({}, { __index = function(_, k) return k end })
      GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon"))
      assert.is_false(GC.ForeverScan.MaybeIntro())
      assert.is_nil(db.foreverScan)
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      assert.is_true(GC.ForeverScan.MaybeIntro())
      assert.equal(3, #printed)
      assert.equal("In WoW: Forever, GoldCap's prices come from your own auction house scans.", printed[1])
      assert.equal("Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back.",
        printed[3])
      assert.is_false(GC.ForeverScan.MaybeIntro())
      assert.equal(3, #printed)
      assert.is_true(db.foreverScan.introShown)
    end)

    -- The late-link pass's end (Core/ForeverScan.lua's finishLate): the upgrades are built again
    -- once when it found rows, and nothing else the scan's end does happens again.
    it("builds the upgrades again once when gear rows loaded late, and not when none did", function()
      local queued, printed = 0, {}
      GC.Print = function(m) printed[#printed + 1] = m end
      local was = GC.ForeverScan._QueueUpgradesUpdate
      GC.ForeverScan._QueueUpgradesUpdate = function() queued = queued + 1 end
      finally(function() GC.ForeverScan._QueueUpgradesUpdate = was end)
      GC.ForeverScan._Notify("late", { missing = 3, found = 2 })
      GC.ForeverScan._Notify("late", { missing = 3, found = 0 })
      assert.equal(1, queued)
      assert.same({}, printed)
    end)

    it("keeps plan 3e's preferences in GoldCapDB.forever, created only in Forever", function()
      assert.is_false(GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon")))
      assert.is_nil(GC.ForeverScan.Prefs())
      assert.is_nil(GC.ForeverScan.Root())
      assert.is_nil(db.forever)
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      local p = GC.ForeverScan.Prefs()
      assert.equal(db.forever, p)
      p.mountCost = 5
      assert.equal(5, GC.ForeverScan.Prefs().mountCost)
      assert.equal(db, GC.ForeverScan.Root())
    end)

    it("hands out the gear lots only together with the very fold Fold() answers", function()
      GC.ForeverScan.Init(db, passport(16001, 90, "Forever"))
      db.foreverScan = { fold = { region = 90, realm = "Forever", at = 5000, items = {} },
        gear = { v = 1, at = 5000, items = { [6125] = "501:0:0" } } }
      local gear, fold = GC.ForeverScan.Gear()
      assert.equal(db.foreverScan.gear, gear)
      assert.equal(db.foreverScan.fold, fold)
      -- A gear table saved before bonus versions (v1) is handed out as it is, and its lots still
      -- read: each version unknown (Core/ForeverUpgrades.lua says the scan is stale).
      assert.same({ { unit = 501, suffix = "0", unique = "0" } }, GC.ForeverGear.Decode(gear.items[6125]))
      db.foreverScan.gear.at = 4999                       -- an older scan's lots
      assert.is_nil(GC.ForeverScan.Gear())
      db.foreverScan.gear.at = 5000
      db.foreverScan.fold.realm = "Forever-PvP"           -- another auction house
      assert.is_nil(GC.ForeverScan.Gear())
      db.foreverScan.fold.realm = "Forever"
      db.foreverScan.gear.late = { missing = 3, found = 2 }
      local text = table.concat(GC.ForeverScan.Summary(6000), "\n")
      assert.truthy(text:find("own scan: gear lots for 1 items, 2 of 3 rows with no link at the read found later", 1, true))
      GC.ForeverScan.Init(db, passport(120100, 3, "Silvermoon"))
      assert.is_nil(GC.ForeverScan.Gear())
    end)
  end)
end)
