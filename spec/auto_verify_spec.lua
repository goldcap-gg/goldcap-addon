local helper = require("spec.spec_helper")

-- Background verification of the deals list: the addon runs the SAME live query a Check runs,
-- on the handful of rows the player is looking at, so a row can carry a real verdict before it
-- is clicked. It must never buy anything -- see the last test in this file, and
-- spec/sniper_purchase_wiring_spec.lua, which asserts the protected calls stay inside the
-- hardware click handler for the whole file.
describe("Deals background verification", function()
  local function upvalue(fn, wanted)
    for i = 1, math.huge do
      local name, value = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then return value end
    end
    error("missing upvalue " .. wanted)
  end

  local function set(fn, wanted, value)
    for i = 1, math.huge do
      local name = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then debug.setupvalue(fn, i, value); return end
    end
    error("missing upvalue " .. wanted)
  end

  local clock, sounds, sent

  local function widget()
    local w = {}
    function w:SetText() end
    function w:SetTextColor() end
    function w:SetTexture() end
    function w:SetLabel(label) self.label = label end
    function w:SetVariant(name) self.variant = name end
    -- The row's left rail is a real texture the pin marker drives: it is shown in blue while
    -- the watch loop is polling that row, and hidden otherwise.
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:SetColorTexture(r, g, b) self.rgb = { r, g, b } end
    function w:Enable() self.enabled = true end
    function w:Disable() self.enabled = false end
    return w
  end

  -- Enough of a pooled row for the real setRowDeal/refreshRows to run against. The flash
  -- animation is deliberately absent: flashRow returns early without one, which keeps the
  -- ping tests about the SOUND (the observable part) rather than about an animation stub.
  local function fakeRow()
    local row = {
      buy = widget(), tierChip = widget(), icon = widget(), nameText = widget(),
      discountText = widget(), unitText = widget(), priceText = widget(),
      profitText = widget(), trendText = widget(), highlight = widget(), rail = widget(), pinBg = widget(),
      shown = false,
    }
    function row:Show() self.shown = true end
    function row:Hide() self.shown = false end
    function row:IsShown() return self.shown end
    function row:IsVisible() return self.shown end
    function row:SetAlpha(a) self.alpha = a end
    return row
  end

  local function deal(itemID, unitPrice, profit)
    return { itemID = itemID, unitPrice = unitPrice, qty = 1, avail = 10,
      profit = profit or 1000, discount = 0.5, tier = "GOOD", stale = true,
      action = "Check", status = "WATCH", reason = "live_verification_required" }
  end

  -- Loads the real UI/SniperFrame.lua and hands back the internals these tests drive. The
  -- getupvalue chains are the seam this file has (see the addon's engineering notes): the module's state is
  -- all chunk-level locals, and every closure in the chunk shares the same upvalue cell, so
  -- setting one through any function sets it for all of them.
  local function loadSniper(decision)
    clock, sounds, sent = 100, {}, {}
    _G.GetTime = function() return clock end
    _G.time = function() return 1000 end
    _G.GetMoney = function() return 10 * 1000 * 10000 end
    _G.GetCoinTextureString = function(copper) return tostring(copper) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    _G.PlaySound = function(id) sounds[#sounds + 1] = id end
    _G.SOUNDKIT = { READY_CHECK = 8960, MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    -- RequestMoreBrowseResults is reassigned per-test (a fresh closure over that test's own
    -- `paged` local) by the three arbiter tests below that actually drive the book pass;
    -- every other test in this file never starts a pass, so this default is never reached.
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return true end,
      SendBrowseQuery = function() end,
      RequestMoreBrowseResults = function() end,
      HasFullBrowseResults = function() return false end,
      GetBrowseResults = function() return {} end,
    }

    local GC = {
      Theme = {
        ROW_H = 20,
        RAIL_W = 76,
        pad = { m = 8, s = 4, xs = 2 },
        tier = { HOT = { 1, 1, 1 }, GOOD = { 1, 1, 1 }, WATCH = { 1, 1, 1 } },
        color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 }, fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 },
          gold = { 0.83, 0.64, 0.22 }, watch = { 0.35, 0.72, 0.90 } },
      },
      AutoScan = { New = function()
        return { Input = function() end, State = function() return "OFF" end,
          PauseReasons = function() return {} end, Tick = function() end }
      end },
      Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end },
      Scanner = { New = function() return { Start = function() end, Stop = function() end } end },
      Sell = { Refresh = function() end, Reset = function() end,
        Hide = function() end, Show = function() end },
      SniperDecision = {
        Evaluate = function() return decision() end,
        MarketFromValue = function() return {} end,
        ReasonText = function(token) return "reason:" .. tostring(token) end,
      },
      -- Real no-op shapes, not an empty table: the book pass's onRows driver callback runs
      -- this pipeline on every results event, even an empty tail (see the three arbiter
      -- tests below that actually start a pass).
      FullScan = {
        RowsFromBrowse = function() return {} end,
        EvaluateDelta = function() return {}, 0, 0 end,
        CollectNewHot = function() return {} end,
        MergeDeals = function(existing) return existing end,
      },
      WatchSet = { Observe = function() end, Select = function() return {} end },
      Print = function() end,
      db = { settings = { sniper = { sound = true, showRefused = false } } },
    }
    if not _G.time then _G.time = os.time end
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/HotSet.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/BoardRows.lua", GC)
    helper.loadModule("Core/BoardHold.lua", GC)
    helper.loadModule("UI/DealSound.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)

    local show = GC.Sniper.OnAuctionHouseShow
    local api = {
      GC = GC,
      tick = upvalue(show, "tickAutoVerify"),
      refreshRows = upvalue(show, "refreshRows"),
    }
    -- One hop further than it used to be: the walk was split so the slot arbiter can TAKE a
    -- turn with it (GC.Sniper.OnThrottleReady), leaving tickAutoVerify as the ticker path that
    -- calls into it. Both still exist and the upvalue names are unchanged.
    api.step = upvalue(api.tick, "stepVerifyWalk")
    -- The gates the walk stands down for moved into their own predicate when the walk was
    -- split, because the ticker has to ask them BEFORE spending its once-a-second turn and the
    -- arbiter has to ask them before offering a slot. `view` is a module-level local, so
    -- setting it through this closure sets it for every reader.
    api.standsDown = upvalue(api.step, "verifyWalkStandsDown")
    api.renderList = upvalue(api.step, "renderList")
    api.verdicts = upvalue(api.step, "verdicts")
    api.rows = upvalue(api.refreshRows, "rows")

    set(api.refreshRows, "content", { SetHeight = function() end })
    set(api.refreshRows, "createRow", function() return fakeRow() end)
    set(GC.Sniper.OnItemKeyInfo, "driver", {
      isReady = function() return true end,
      getKeyInfo = function() return { isCommodity = true } end,
      sendSearch = function(itemID) sent[#sent + 1] = itemID end,
      commodityBook = function() return { { unitPrice = 100, quantity = 50 } } end,
      commodityResult = function() return { unitPrice = 100, qty = 50, avail = 50 } end,
      itemResult = function() return nil end,
    })
    set(show, "ahOpen", true)
    set(show, "mode", "fullscan")
    set(show, "frame", { IsShown = function() return true end, Hide = function() end,
      IsVisible = function() return api.looking == true end,
      status = { SetText = function(_, text) api.said = text end } })
    return api
  end

  -- Advances past the once-a-second walk gate so consecutive ticks each get to walk.
  local function tickAt(api, seconds)
    clock = seconds
    api.tick()
  end

  -- Renders, because a board that changed without rendering is not a state the game can be in:
  -- every path that touches scanDeals calls refreshRows right after (a scan page, a live
  -- observation, a stamped verdict), and the render is what publishes the walk's own slice of
  -- the list -- see renderList and stepVerifyWalk.
  local function board(api, deals)
    set(api.GC.Sniper.OnAuctionHouseShow, "scanDeals", deals)
    api.refreshRows()
  end

  -- The rows the check has refused leave the board, all of them (GC.Sniper._TickLeaving): at once here,
  -- where nobody is looking at it. While somebody is: "holds the refused rows in their places", below.
  local function leave(api) api.GC.Sniper._TickLeaving() end

  local safe = function() return { status = "SAFE", buyable = true, quantity = 5, reasons = {} } end
  local avoid = function() return { status = "AVOID", buyable = false, reasons = { "demand_limit" } } end

  after_each(function()
    _G.GetTime, _G.time, _G.GetMoney, _G.GetCoinTextureString = nil, os.time, nil, nil
    _G.ITEM_QUALITY_COLORS, _G.Item, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.C_AuctionHouse = nil
  end)

  -- 0.9.2: the two boards. The walk verifies what the player is looking at, so the slice is
  -- the VISIBLE board's -- on Items it spends its query on the realm rows and leaves the
  -- commodity board's own rows alone, and on Commodities the reverse. (This is also the
  -- separation's safety net: nothing in the walk needs to know which store a row came from,
  -- because only one store is ever on screen.)
  it("walks the board that is on screen, not the one that is not", function()
    local api = loadSniper(safe)
    board(api, { deal(10, 100) })
    api.GC.Sniper._realmDeals[900] = deal(900, 100)

    tickAt(api, 101)
    assert.same({ 10 }, sent)
    api.GC.Sniper.OnCommoditySearchResults(10) -- the answer lands, freeing the one query slot

    api.GC.Sniper._SetBoard("items")
    tickAt(api, 103)
    assert.same({ 10, 900 }, sent)
    api.GC.Sniper.OnCommoditySearchResults(900)

    -- And back: the walk's reach is the commodity row again, with no trace of 900 in it.
    api.GC.Sniper._SetBoard("commodities")
    local slice = api.GC.Sniper._verifySlice
    assert.equal(1, #slice)
    assert.equal(10, slice[1].itemID)
  end)

  -- Reported from the game after 0.9.0 put gear, pets and recipes on the board: "it finds
  -- no commodities any more, only items". Their five-figure leads filled the walk's top 24
  -- outright, so no commodity ever got its first look and nothing could ever say BUY.
  it("verifies commodities before realm rows, whatever the board order says", function()
    local api = loadSniper(safe)
    -- The client is the authority on which is which, and it has to be asked: every row a scan
    -- puts on the board carries isCommodity = false whatever it really is (Core/FullScan.lua
    -- fills the field in as a constant), so a slice that believed the field put the whole board
    -- in the realm half and split nothing at all. Both halves look like real scan rows here.
    upvalue(api.GC.Sniper.OnItemKeyInfo, "driver").getKeyInfo = function(itemID)
      return { isCommodity = itemID == 99 }
    end
    local list = {}
    for i = 1, 30 do
      local d = deal(i, 100, 100000 - i) -- thirty gear rows on top, biggest lead first
      d.isCommodity = false
      list[#list + 1] = d
    end
    local commodity = deal(99, 100, 10) -- one commodity, at the very bottom
    commodity.isCommodity = false       -- exactly as the scan builds it
    list[#list + 1] = commodity
    board(api, list)

    tickAt(api, 101)
    assert.same({ 99 }, sent)
    -- The commodity is the one the board marks as being looked at; realm rows past the
    -- walk's own 24 are not promised a check either.
    local pending = api.GC.Sniper._pendingRows
    assert.is_true(pending[99])
    assert.is_true(pending[1])
    assert.is_nil(pending[30])
  end)

  -- A dropped message is the client saying it threw our request away, so the reply it was
  -- going to answer with is never coming. It was counted and nothing else, and the one
  -- pre-warm slot then stayed shut for its full eight-second timeout -- the board stopped
  -- checking anything at all, waiting for an answer that had already been thrown away.
  it("stops waiting for a reply the client has thrown away", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })

    tickAt(api, 101)
    assert.same({ 1 }, sent)

    -- Same second, no result: the slot is held and the walk sends nothing.
    tickAt(api, 102)
    assert.same({ 1 }, sent)

    -- The slot is released, so the very next walk asks again rather than sitting out the
    -- eight-second timeout. (It asks about the same row: nothing answered, so nothing is known
    -- about it yet.)
    api.GC.Sniper.OnThrottledMessageDropped()
    tickAt(api, 103)
    assert.equal(2, #sent)
  end)

  -- The walk runs off the slice the last render published rather than rebuilding it: filtering,
  -- sorting and partitioning the whole board, plus an item-key lookup per row, every time the
  -- throttle offers a slot -- for a list the render had just finished computing.
  it("works from the slice the render published, instead of rebuilding the board", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })
    assert.is_table(api.GC.Sniper._verifySlice)

    local rebuilds = 0
    set(api.step, "renderList", function() rebuilds = rebuilds + 1; return {} end)
    tickAt(api, 101)
    assert.same({ 1 }, sent)
    assert.equal(0, rebuilds)
  end)

  -- A search result carries no identity, so a cancelled or timed-out query leaves a fence: no
  -- new check for that item until the old reply is consumed. A reply the auction house never
  -- sends can never consume it, and the fence used to stand for the rest of the session --
  -- one unanswered search and the board quietly stopped checking that item for good.
  it("lifts a search fence the auction house never answered", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    local draining = upvalue(api.GC.Sniper.OnCommoditySearchResults, "requeryDraining")
    draining[1] = { itemID = 1, token = 1, sent = true, drainAt = 100 }

    tickAt(api, 101)
    assert.same({}, sent) -- fenced: the old reply may still be on its way

    tickAt(api, 120) -- past LIM.DRAIN_FENCE_SECONDS: it is not coming
    assert.same({ 1 }, sent)
  end)

  it("checks the top unverified row, one query per walk", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200), deal(3, 300) })

    tickAt(api, 101)
    assert.same({ 1 }, sent)
    -- Same walk, second tick: the first query is still in flight, so nothing else goes out.
    tickAt(api, 102)
    assert.same({ 1 }, sent)
  end)

  it("walks at most once a second, not on every one of the four ticks in it", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.same({ 1 }, sent)

    -- Same second, nothing in flight, an unverified row waiting: still no second walk.
    tickAt(api, 101.5)
    assert.same({ 1 }, sent)

    tickAt(api, 102.1)
    assert.same({ 1, 2 }, sent)
  end)

  it("moves down the list rather than re-asking about a fresh verdict", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.same({ 1 }, sent)

    tickAt(api, 102)
    assert.same({ 1, 2 }, sent)
  end)

  it("re-checks a row only once the interval has passed", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.same({ 1 }, sent)

    tickAt(api, 125) -- 24s later: still inside LIM.VERIFY_INTERVAL_SECONDS
    assert.same({ 1 }, sent)

    tickAt(api, 132) -- 31s after the verdict landed
    assert.same({ 1, 1 }, sent)
  end)

  -- WoW: Forever's gear loop answers a longer one for the rows it reads itself.
  it("asks GC.Sniper._RecheckSeconds how long a row's verdict stands", function()
    local api = loadSniper(safe)
    local asked
    api.GC.Sniper._RecheckSeconds = function(d, v) asked = { d.itemID, v.status }; return 90 end
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    tickAt(api, 101 + 89)
    assert.same({ 1 }, sent)
    assert.equal(1, asked[1])
    tickAt(api, 101 + 91)
    assert.same({ 1, 1 }, sent)
  end)

  it("never looks past the widened top-24 rows", function()
    local api = loadSniper(safe)
    local deals = {}
    -- Distinct, descending profit per item: with no verdict yet every row ties on bucket
    -- (UNVERIFIED), so GC.BoardRows.Compare's estProfit tiebreak is what has to give this a
    -- deterministic order -- a flat tie here would leave table.sort free to reshuffle rows
    -- 25/26 items wide, which is not what this test is about.
    for i = 1, 26 do deals[i] = deal(i, i * 100, (27 - i) * 10) end
    board(api, deals)

    for i = 1, 26 do
      tickAt(api, 100 + i)
      api.GC.Sniper.OnCommoditySearchResults(sent[#sent])
    end
    assert.equal(24, #sent)
    for i = 1, 24 do assert.equal(i, sent[i]) end
  end)

  -- Never-verified rows get first claim on the walk's one query per tick, ahead of an
  -- already-verified row that merely became due for a recheck -- even though that already-
  -- verified row sits FIRST in renderList()'s own order. Under the old single-pass, top-down
  -- walk this row would have won the slot instead: it is "due" the moment 30s pass, exactly
  -- like a never-verified row reads as "due" from tick one.
  it("prioritizes a never-verified row over re-confirming one that is merely due", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    assert.same({ 1 }, sent)
    api.GC.Sniper.OnCommoditySearchResults(1) -- item1's verdict lands at t=101

    -- item2 joins the board, never checked. item1's verdict is now well past
    -- LIM.VERIFY_INTERVAL_SECONDS (30s) -- under the OLD top-down walk it would be the only
    -- candidate this tick, since it sits ahead of item2 in the list and reads as "due".
    board(api, { deal(1, 100), deal(2, 200) })
    tickAt(api, 140) -- 39s after item1's verdict
    assert.same({ 1, 2 }, sent) -- item2 (never verified) wins the slot, not a re-confirmation of item1
  end)

  -- An AVOID verdict gets a much longer leash than any other status: the gates that produce it
  -- (demand/velocity/liquidity limits) do not move on a 30-second clock, so re-confirming one
  -- costs a query the walk could spend on a row nothing has looked at yet.
  it("rechecks an AVOID row only after the wider 120s backoff, not the normal 30s", function()
    local api = loadSniper(avoid)
    -- Keep the AVOID row visible to the walk itself (renderList hides an unmanaged refusal by
    -- default) -- same toggle the toolbar's "Hidden: N" button flips, see the tests below.
    api.GC.db.settings.sniper.showRefused = true
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1) -- AVOID verdict lands at t=101
    assert.equal("AVOID", api.verdicts[1].status)
    assert.same({ 1 }, sent)

    tickAt(api, 101 + 31) -- past the normal 30s interval, short of the 120s AVOID backoff
    assert.same({ 1 }, sent)

    tickAt(api, 101 + 121) -- past the 120s AVOID backoff
    assert.same({ 1, 1 }, sent)
  end)

  -- THE bug this walk existed to have and did not: it used to run only on the 0.25s ticker,
  -- and only if it happened to catch the throttled system idle. GC.Sniper.OnThrottleReady
  -- hands that slot to the browse scan synchronously the instant it opens, so under Auto --
  -- where the scan pages continuously -- the ticker essentially never found an idle moment.
  -- The board therefore filled with UNVERIFIED rows that were checked, and refused, only once
  -- the player pressed Stop. From the player's chair that read as "stopping the scan deleted
  -- my deals". The walk is a slot consumer now, so it is never left idle: it takes a slot on
  -- any cycle the book pass itself has nothing pending, rather than only once the scan stops.
  --
  -- Owner-reported on the fast-loop build: with Auto on, rows sat on "..." for five minutes
  -- and no verdict ever landed; switching Auto OFF gave all 22 rows a verdict within seconds.
  -- The pass won the slot outright whenever it had a page pending, and with Auto's
  -- two-second breather it always did. Discovery keeps first refusal, but it alternates now.
  it("gets every other slot while the book pass is paging, and every one when it is not", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    local ready = api.GC.Sniper.OnThrottleReady
    local paged = 0
    _G.C_AuctionHouse.RequestMoreBrowseResults = function() paged = paged + 1 end
    -- No watch loop, so the only other consumer for the round robin to reach is the walk.
    api.GC.Sniper.scanner = nil
    api.GC.Sniper._bookPass:Start("classes")
    api.GC.Sniper._bookPass:OnThrottleReady() -- the opening query, spent as startFullScan does

    -- A page pending AND a row to check: the pass goes first, the walk goes next.
    api.GC.Sniper._bookPass:OnResultsUpdated() -- arms a pending page (HasFullBrowseResults stubs false)
    ready()
    assert.equal(1, paged)
    assert.same({}, sent)

    api.GC.Sniper._bookPass:OnResultsUpdated()
    ready()
    assert.equal(1, paged) -- the pass yielded this one
    assert.same({ 1 }, sent)
  end)

  it("alternates with the book pass instead of waiting for the scan to stop", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200), deal(3, 300) })
    local ready = api.GC.Sniper.OnThrottleReady
    local order = {}
    _G.C_AuctionHouse.RequestMoreBrowseResults = function() order[#order + 1] = "page" end
    -- Stands in for a landed pre-warm: the real one parks on prewarmAttempt and stamps a
    -- verdict when the result arrives, which is what moves the walk on to the next row.
    set(api.step, "maybeStartPrewarm", function(target)
      order[#order + 1] = "verify:" .. target.itemID
      api.verdicts[target.itemID] = { unitPrice = target.unitPrice, at = clock, buyable = false,
        status = "WATCH", reason = "live_verification_required" }
      return true
    end)
    api.GC.Sniper.scanner = nil
    api.GC.Sniper._bookPass:Start("classes")
    api.GC.Sniper._bookPass:OnThrottleReady()

    for _ = 1, 6 do
      api.GC.Sniper._bookPass:OnResultsUpdated()
      ready()
    end

    -- Every other grant to each, and the walk works down the board: a row with no verdict at
    -- all comes before any re-check of a row that already has one.
    assert.same({ "page", "verify:1", "page", "verify:2", "page", "verify:3" }, order)
  end)

  -- The other half of the same contract: a walk with nothing to check must not cost the scan a
  -- slot. A split that manufactures idle slots is worse than no split at all.
  it("hands the slot straight back when the walk has nothing to check", function()
    local api = loadSniper(safe)
    board(api, {})
    local ready = api.GC.Sniper.OnThrottleReady
    local paged = 0
    _G.C_AuctionHouse.RequestMoreBrowseResults = function() paged = paged + 1 end
    api.GC.Sniper.scanner = nil
    api.GC.Sniper._bookPass:Start("classes")
    api.GC.Sniper._bookPass:OnThrottleReady()

    for _ = 1, 4 do
      api.GC.Sniper._bookPass:OnResultsUpdated()
      ready()
    end

    assert.equal(4, paged)
    assert.same({}, sent)
  end)

  it("stands down for the auction house, the tab, the window and the search slot", function()
    local api = loadSniper(safe)
    local show = api.GC.Sniper.OnAuctionHouseShow
    board(api, { deal(1, 100) })

    set(show, "ahOpen", false)
    tickAt(api, 101)
    assert.same({}, sent)
    set(show, "ahOpen", true)

    set(api.standsDown, "view", "sell")
    tickAt(api, 102)
    assert.same({}, sent)
    set(api.standsDown, "view", "deals")

    set(show, "frame", { IsShown = function() return false end })
    tickAt(api, 103)
    assert.same({}, sent)
    set(show, "frame", { IsShown = function() return true end, status = { SetText = function() end } })

    -- A purchase (or a Check) owns the throttled search slot: the quiet zone.
    -- IsSearchCritical is the same gate the Sell tab's own quote walker stands down for.
    local buying = { purchaseStage = "buying" }
    local pool = upvalue(api.GC.Sniper._QuietZoneOpen, "rows")
    pool[#pool + 1] = buying
    assert.is_true(api.GC.Sniper.IsSearchCritical())
    tickAt(api, 104)
    assert.same({}, sent)
    pool[#pool] = nil

    tickAt(api, 105)
    assert.same({ 1 }, sent)
  end)

  -- Confirmed live 2026-08-18: with the window closed, this walk kept burning the shared
  -- request throttle while the player tried to click Create Auction in Blizzard's own default
  -- sell panel, and every click failed with "You're doing that too fast". PlayerIsBusy is the
  -- single predicate this gate reads now -- posting, buying a browse result, or reading their
  -- own search all mean the same thing to this walk: yield.
  it("stands down while the player is busy on Blizzard's own AH panes", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    api.GC.AuctionHouseTab = { PlayerIsBusy = function() return true end }

    tickAt(api, 101)
    assert.same({}, sent)

    api.GC.AuctionHouseTab.PlayerIsBusy = function() return false end
    tickAt(api, 102)
    assert.same({ 1 }, sent)
  end)

  -- The walk used to `return` the moment it picked a candidate, whether or not a query
  -- actually went out. Two of maybeStartPrewarm's own gates never clear on their own -- an
  -- item whose key the client has not cached yet, and one parked behind the untagged-result
  -- drain fence -- so a single unsendable row at the top starved every row beneath it for the
  -- rest of the session. That is what "it only works sometimes" was.
  it("gets past a row it cannot send and checks the ones under it", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200), deal(3, 300) })
    set(api.GC.Sniper.OnItemKeyInfo, "driver", {
      isReady = function() return true end,
      -- The client has no item-key info for 1 yet. A pre-warm cannot chase it (only the
      -- dialog's own patient startRequery does), so this row is unsendable right now.
      getKeyInfo = function(itemID) return itemID ~= 1 and { isCommodity = true } or nil end,
      sendSearch = function(itemID) sent[#sent + 1] = itemID end,
      commodityBook = function() return { { unitPrice = 100, quantity = 50 } } end,
      commodityResult = function() return { unitPrice = 100, qty = 50, avail = 50 } end,
      itemResult = function() return nil end,
    })

    tickAt(api, 101)
    assert.same({ 2 }, sent)
    api.GC.Sniper.OnCommoditySearchResults(2)
    tickAt(api, 102)
    assert.same({ 2, 3 }, sent)
  end)

  it("does not spend its once-a-second turn on a throttle that was not ready", function()
    local ready = false
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    set(api.GC.Sniper.OnItemKeyInfo, "driver", {
      isReady = function() return ready end,
      getKeyInfo = function() return { isCommodity = true } end,
      sendSearch = function(itemID) sent[#sent + 1] = itemID end,
      commodityBook = function() return { { unitPrice = 100, quantity = 50 } } end,
      commodityResult = function() return { unitPrice = 100, qty = 50, avail = 50 } end,
      itemResult = function() return nil end,
    })

    tickAt(api, 101) -- throttle busy: the scan is paging, which under Auto is most of the time
    assert.same({}, sent)

    ready = true
    tickAt(api, 101.25) -- the very next tick, not a second later
    assert.same({ 1 }, sent)
  end)

  it("rings even though a scan page replaced the deal table under the query", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    assert.same({ 1 }, sent)

    -- Streaming re-evaluates on every browse page, and MergeDeals splices in FRESH tables.
    -- Same item, same asking price, different table -- which is all it took to lose the ping.
    board(api, { deal(1, 100) })
    api.refreshRows()

    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal("Buy", api.rows[1].buy.label)
    assert.equal(1, #sounds)
  end)

  it("marks a SAFE commodity result buyable and puts Buy on the row", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)

    local verdict = api.verdicts[1]
    assert.is_true(verdict.buyable)
    assert.equal(100, verdict.unitPrice)
    assert.equal("SAFE", verdict.status)
    assert.equal(1, #api.rows)
    assert.equal("Buy", api.rows[1].buy.label)
    assert.equal("primary", api.rows[1].buy.variant)
  end)

  it("hides a refused row, counts it, and shows it again on request", function()
    local api = loadSniper(avoid)
    board(api, { deal(1, 100), deal(2, 200) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    leave(api)

    local list = api.renderList()
    assert.equal(1, #list)
    assert.equal(2, list[1].itemID)
    assert.equal(1, upvalue(api.renderList, "refusedCount"))

    api.GC.db.settings.sniper.showRefused = true
    list = api.renderList()
    assert.equal(2, #list)
    assert.equal(1, upvalue(api.renderList, "refusedCount"))

    api.refreshRows()
    assert.equal("AVOID", api.rows[1].buy.label)
    assert.equal("ghost", api.rows[1].buy.variant)
  end)

  -- HIDE ITEM, from the item's check panel: the row leaves the board like a refused one, the same
  -- toggle shows it again, it is counted on its own, and the panel's button brings it back.
  it("hides an item the player hid, counts it apart from refusals, and shows it again", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })

    assert.is_true(api.GC.Sniper._ToggleHidden(1))
    assert.is_true(api.GC.Sniper._ItemHidden(1))
    local list = api.renderList()
    assert.equal(1, #list)
    assert.equal(2, list[1].itemID)
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    assert.equal(1, api.GC.Sniper._hiddenItemCount)

    api.GC.db.settings.sniper.showRefused = true
    assert.equal(2, #api.renderList())
    api.GC.db.settings.sniper.showRefused = false

    assert.is_false(api.GC.Sniper._ToggleHidden(1))
    assert.equal(2, #api.renderList())
    assert.equal(0, api.GC.Sniper._hiddenItemCount)
  end)

  -- The check panel's ladder reads the book the check read; the verdict keeps its cheapest levels
  -- for a panel opened after that book has gone.
  it("keeps the cheapest levels the check read on its verdict", function()
    local api = loadSniper(avoid)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.same({ { unitPrice = 100, quantity = 50 } }, api.verdicts[1].levels)

    local kept = api.GC.Sniper._KeepLevels({
      { unitPrice = 9, quantity = 1 }, { unitPrice = 3, quantity = 2 }, { unitPrice = 5, quantity = 1 },
      { unitPrice = 1, quantity = 4 }, { unitPrice = 7, quantity = 1 }, { unitPrice = 8, quantity = 1 },
    })
    assert.equal(5, #kept)
    assert.same({ 1, 3, 5, 7, 8 }, { kept[1].unitPrice, kept[2].unitPrice, kept[3].unitPrice,
      kept[4].unitPrice, kept[5].unitPrice })
    assert.is_nil(api.GC.Sniper._KeepLevels(nil))
  end)

  it("voids a verdict when the asking price moves", function()
    local api = loadSniper(avoid)
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    leave(api)
    assert.equal(0, #api.renderList()) -- refused, hidden

    -- A fresh scan pass quoting a different price is a different offer, and was never checked.
    board(api, { deal(1, 90) })
    assert.equal(1, #api.renderList())
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
  end)

  it("rings on the transition into buyable, not on every re-check", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(1, #sounds)

    tickAt(api, 140)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(1, #sounds)
  end)

  it("will not ring twice for the same item inside the floor", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100), deal(2, 200) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(1, #sounds)

    -- The cheap lot is bought, the price recovers, a new one appears -- a genuine second
    -- transition, five seconds later. Worth showing, not worth a second bell.
    board(api, { deal(1, 95), deal(2, 200) })
    tickAt(api, 106)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(1, #sounds)
    assert.equal("Buy", api.rows[1].buy.label)   -- still shown, just not announced

    -- A DIFFERENT item is never muted by its neighbour.
    tickAt(api, 107)
    api.GC.Sniper.OnCommoditySearchResults(2)
    assert.equal(2, #sounds)

    -- And past the floor the same item may ring again.
    board(api, { deal(1, 90), deal(2, 200) })
    tickAt(api, 140)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(3, #sounds)
  end)

  -- After a deal, look again: the item the bell rang for is hot for the next ten minutes, sound or
  -- no sound, and an item that was only checked is not.
  it("marks the item hot when its deal rings, even with the sound off", function()
    local api = loadSniper(safe)
    api.GC.db.settings.sniper.sound = false
    board(api, { deal(1, 100), deal(2, 200) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.is_true(api.GC.Sniper._hot:Has(1))
    assert.is_false(api.GC.Sniper._hot:Has(2))
  end)

  it("keeps quiet when the sound setting is off", function()
    local api = loadSniper(safe)
    api.GC.db.settings.sniper.sound = false
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(0, #sounds)
  end)

  it("stops advertising a SAFE verdict nothing has refreshed, but keeps a refusal", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)

    clock = 101 + 121 -- past LIM.VERIFY_TRUST_SECONDS with no refresh
    api.refreshRows()
    assert.equal("Check", api.rows[1].buy.label)

    -- A refusal does not decay on that clock: it came from demand and velocity limits that do
    -- not move in two minutes, and expiring it there would flicker hidden rows back every so
    -- often. It has a clock of its own, half an hour (the test below).
    local refused = loadSniper(avoid)
    board(refused, { deal(1, 100) })
    tickAt(refused, 101)
    refused.GC.Sniper.OnCommoditySearchResults(1)
    leave(refused)
    clock = 101 + 500
    assert.equal(0, #refused.renderList())
  end)

  -- A refusal that never lapsed kept its row hidden for the whole visit at that price, however
  -- much the market moved underneath it. Half an hour on, the row comes back as a question
  -- nobody has answered yet, and the walk gets to ask it again.
  it("forgets a refusal after thirty minutes, and the walk looks at the row again", function()
    local api = loadSniper(avoid)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.same({ 1 }, sent)
    leave(api)

    clock = 101 + 1799
    assert.equal(0, #api.renderList())

    clock = 101 + 1801
    assert.equal(1, #api.renderList())
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    assert.is_nil(api.verdicts[1])

    api.refreshRows()
    tickAt(api, 101 + 1802)
    assert.same({ 1, 1 }, sent)
  end)

  -- The half hour is also how long a refusal is remembered at all: the entry for an item that
  -- has left the board is let go on the next verdict, not kept until the auction house closes.
  it("lets go of a lapsed refusal for an item no longer on the board", function()
    local api = loadSniper(avoid)
    board(api, { deal(1, 100, 2000), deal(2, 200, 1000) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.is_table(api.verdicts[1])

    board(api, { deal(2, 200, 1000) })
    tickAt(api, 101 + 1801)
    api.GC.Sniper.OnCommoditySearchResults(2)
    assert.is_nil(api.verdicts[1])
    assert.is_table(api.verdicts[2])
  end)

  -- The player's own Check is not forgotten under them: the half hour runs only once they have
  -- left its pane (review M-1). A needs-gold verdict lapses like any refusal, so a stale "needs"
  -- falls back to an unchecked row rather than standing for the whole visit (review M-2).
  it("keeps a refusal whose pane is still open past the half hour, and lapses a needs-gold one", function()
    local api = loadSniper(avoid)
    local d, g = deal(1, 100, 2000), deal(2, 200, 1000)
    board(api, { d, g })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    _G.GetMoney = function() return 0 end
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)
    stamp(g, { isCommodity = true, levels = {}, decision = { status = "AVOID", buyable = false,
      reasons = { "capital_limit" }, needsGold = 20000000 } })

    clock = clock + 1801
    api.renderList()
    assert.is_table(api.verdicts[1])
    assert.is_nil(api.verdicts[2])

    api.GC.Sniper._LeavePane(d)
    api.renderList()
    assert.is_nil(api.verdicts[1])
  end)

  -- What a row says of a refusal is read off its code (GC.BoardRows.Short), not the sentence.
  it("keeps the refusal's code beside its sentence", function()
    local api = loadSniper(avoid)
    local d, g = deal(1, 100, 2000), deal(2, 200, 1000)
    board(api, { d, g })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = false, decision = { status = "AVOID", buyable = false, reasons = { "price_rose" } } })
    stamp(g, nil)
    assert.equal("price_rose", api.verdicts[1].code)
    assert.equal("gone", api.verdicts[2].code)
  end)

  -- Its tooltip read "Rows it refuses are hidden" while it was showing them, and a player asked how to be
  -- rid of the rows it kept on the board (29.12).
  it("says what the refused-rows switch does now, and on a refused row how to put it away", function()
    local api = loadSniper(avoid)
    helper.loadModule("Core/DealCard.lua", api.GC)
    local d = deal(1, 100)
    board(api, { d })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    leave(api)
    local function notes()
      local out = {}
      for _, n in ipairs(api.GC.Sniper._CardModel(d, api.verdicts[1], false).notes) do out[#out + 1] = n.text end
      return table.concat(out, "\n")
    end
    local PUT_AWAY = "Refused deals stay on the list while"
    assert.equal("Click to see the deals the check refused, each with the reason.", api.GC.Sniper._RefusedHint())
    assert.is_nil(notes():find(PUT_AWAY, 1, true))
    api.GC.db.settings.sniper.showRefused = true
    assert.equal("The deals the check refused are on the list too, each with the reason. Click to hide them again.",
      api.GC.Sniper._RefusedHint())
    assert.is_truthy(notes():find(PUT_AWAY, 1, true))
    api.verdicts[1] = nil                                   -- a deal nothing refused says nothing of it
    assert.is_nil(notes():find(PUT_AWAY, 1, true))
  end)

  -- A SAFE verdict keeps its own two-minute rule, and a realm lot the check found is not a
  -- refusal at all: neither is touched by the half hour.
  it("lapses only refusals, not a realm lot the check found", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = false, decision = {
      status = "WATCH", buyable = false, reasons = { "realm_item_unverified" },
      candidate = { auctionID = 7, buyout = 90, itemLevel = 623, quantity = 1 },
    } })

    clock = clock + 1801
    assert.equal(1, #api.renderList())
    assert.is_true(api.verdicts[1].unverified)
  end)

  it("lets a real Check overrule the background verdict it disagrees with", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal("Buy", api.rows[1].buy.label)

    -- The player clicks that Buy, and the authoritative live Check disagrees. What it found
    -- has to replace what the background walk recorded, or cancelling out of the dialog drops
    -- them back onto a row still wearing a gold Buy button.
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local apply = upvalue(finish, "applyRequeryResult")
    set(apply, "dialog", { status = widget() })
    apply({ deal = d }, 1, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } })

    assert.is_false(api.verdicts[1].buyable)
    assert.equal("AVOID", api.verdicts[1].status)
    -- The gold Buy is gone, which was the point. The ROW is not: they asked about this one.
    api.refreshRows()
    assert.equal(1, #api.renderList())
    assert.equal("AVOID", api.rows[1].buy.label)
    assert.equal("ghost", api.rows[1].buy.variant)
  end)

  it("stays silent when the player ran the Check themselves", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")

    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "SAFE", buyable = true, quantity = 5, reasons = {} } }, true)

    -- The verdict is recorded -- that is the point of routing the Check through here -- but
    -- the ping means "something became buyable while you were not looking". The player is
    -- looking: they clicked Check and the dialog is open in front of them.
    assert.is_true(api.verdicts[1].buyable)
    assert.equal("Buy", api.rows[1].buy.label)
    assert.equal(0, #sounds)

    -- ...and the Check path is the one that asks for the silence. (armReady's dialog surface
    -- is far too wide to drive headlessly; this is the one line that wires the two together.)
    local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = file:read("*a")
    file:close()
    assert.is_truthy(text:find("stampVerdict(deal, live, true)", 1, true))
  end)

  -- Answering "what about this one?" by making it vanish is not an answer. The background
  -- walk prunes rows nobody asked about; a row the player opened stays put and says what the
  -- Check said, whatever the toggle is set to -- for as long as its pane is open (below).
  it("keeps a row the player checked themselves, even when it is refused", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d, deal(2, 200) })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")

    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)

    local list = api.renderList()
    assert.equal(2, #list)
    assert.equal(1, list[1].itemID)
    -- It is not hidden, so it is not part of the number that explains a shorter list.
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    api.refreshRows()
    assert.equal("AVOID", api.rows[1].buy.label)
  end)

  -- ...but only while the player is reading it. Kept for good, every refused Check left an AVOID
  -- row behind, and in game 2026-09-23 half the board was them. Once the player leaves the pane --
  -- closes it or opens another row -- the row goes where a background refusal goes: hidden,
  -- counted, one toggle away.
  it("hides a refused row the player checked once they leave its pane, and counts it", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d, deal(2, 200) })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)
    assert.equal(2, #api.renderList())

    api.GC.Sniper._LeavePane(d)

    local list = api.renderList()
    assert.equal(1, #list)
    assert.equal(2, list[1].itemID)
    assert.equal(1, upvalue(api.renderList, "refusedCount"))
    -- And a background re-check at the same price does not bring the keep back.
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } })
    assert.equal(1, #api.renderList())
  end)

  it("keeps showing the verdict on a row the player watches, after its pane closes", function()
    local api = loadSniper(safe)
    api.GC.db.settings.sniper.watchPins = { 1 }
    local d = deal(1, 100)
    board(api, { d, deal(2, 200) })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)

    api.GC.Sniper._LeavePane(d)

    assert.equal(2, #api.renderList())
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    api.refreshRows()
    assert.equal("AVOID", api.rows[1].buy.label)
  end)

  it("leaves a Check that said Buy on the board when its pane closes", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "SAFE", buyable = true, quantity = 5, reasons = {} } }, true)

    api.GC.Sniper._LeavePane(d)

    assert.equal(1, #api.renderList())
    api.refreshRows()
    assert.equal("Buy", api.rows[1].buy.label)
  end)

  -- Where the player leaves the pane. The window's own OnHide covers every way it closes --
  -- Cancel, Escape, a purchase that resolved, and a Buy click on another row, whose
  -- abortRowPurchase hides it first -- and openDialog covers the one way to another row that
  -- leaves it up: a window still showing "Gone". The window is too wide to build headlessly;
  -- these are the lines that wire the two together.
  it("lets go of the Check's keep wherever the player leaves its pane", function()
    local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local src = file:read("*a")
    file:close()

    local start = assert(src:find('d:SetScript("OnHide", function()', 1, true))
    local body = src:sub(start, src:find("\n  end)\n", start, true))
    local leaves = body:find("GC.Sniper._LeavePane(dialog.deal)", 1, true)
    local early = body:find("if not row then", 1, true)
    assert.is_truthy(leaves)
    assert.is_truthy(early)
    assert.is_true(leaves < early)

    local open = assert(src:find("local function openDialog(row, deal, bidOn)", 1, true))
    local openBody = src:sub(open, src:find("\nend\n", open, true))
    local openLeave = openBody:find("GC.Sniper._LeavePane(dialog.deal)", 1, true)
    local replace = openBody:find("dialog.deal = deal", 1, true)
    assert.is_truthy(openLeave)
    assert.is_truthy(replace)
    assert.is_true(openLeave < replace)
  end)

  -- Sniper phase 2. A realm lot is never buyable and never will be, but a check that found one
  -- under its region reference did not REFUSE it -- it is the offer. Pruned as a refusal, every
  -- realm row left the board at the exact moment its own check finally had something to say.
  it("keeps an unverified realm row the check found a lot for, and does not count it as refused", function()
    local api = loadSniper(safe)
    local d = deal(1, 100)
    board(api, { d, deal(2, 200) })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")

    stamp(d, { isCommodity = false, decision = {
      status = "WATCH", buyable = false, reasons = { "realm_item_unverified" },
      candidate = { auctionID = 7, buyout = 90, itemLevel = 623, quantity = 1 },
    } })

    local list = api.renderList()
    assert.equal(2, #list)
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    assert.is_true(api.verdicts[1].unverified)
    assert.is_false(api.verdicts[1].buyable)

    -- A realm check that found nothing to buy IS a refusal, and prunes like any other.
    stamp(d, { isCommodity = false, decision = {
      status = "AVOID", buyable = false, reasons = { "no_comparable_lot" },
    } })
    assert.equal(1, #api.renderList())
    assert.equal(1, upvalue(api.renderList, "refusedCount"))
  end)

  it("does not let a background re-check quietly hide what the player kept", function()
    local api = loadSniper(avoid)
    local d = deal(1, 100)
    board(api, { d })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)
    assert.equal(1, #api.renderList())

    -- 30s later the walk re-checks it (it is still on screen) and gets the same refusal.
    tickAt(api, 140)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(1, #api.renderList())
  end)

  it("stops keeping it once the asking price moves -- that is a different offer", function()
    local api = loadSniper(avoid)
    local d = deal(1, 100)
    board(api, { d })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
    stamp(d, { isCommodity = true, levels = {},
      decision = { status = "AVOID", buyable = false, reasons = { "demand_limit" } } }, true)

    board(api, { deal(1, 90) }) -- somebody undercut: a new price is a new question
    assert.equal(1, #api.renderList())
    tickAt(api, 102)
    api.GC.Sniper.OnCommoditySearchResults(1)
    leave(api)
    assert.equal(0, #api.renderList()) -- checked in the background, refused, pruned
  end)

  it("throws every verdict away when the auction house closes", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.is_table(api.verdicts[1])

    api.GC.Sniper.OnAuctionHouseClosed()
    assert.is_nil(api.verdicts[1])
  end)

  it("records a vanished listing as refused rather than as still buyable", function()
    local api = loadSniper(safe)
    board(api, { deal(1, 100) })
    tickAt(api, 101)
    -- No commodity book comes back: the listing is gone or was repriced out of the results.
    set(api.GC.Sniper.OnItemKeyInfo, "driver", {
      isReady = function() return true end,
      getKeyInfo = function() return { isCommodity = true } end,
      sendSearch = function(itemID) sent[#sent + 1] = itemID end,
      commodityBook = function() return nil end,
      commodityResult = function() return nil end,
      itemResult = function() return nil end,
    })
    api.GC.Sniper.OnCommoditySearchResults(1)
    leave(api)

    assert.is_false(api.verdicts[1].buyable)
    assert.equal("Gone", api.verdicts[1].status)
    assert.equal(0, #api.renderList())
  end)

  -- The board empties in bursts, because the walk competes for one throttled slot and a run of
  -- refusals therefore lands together. Before this, nothing on screen accounted for it -- the
  -- explanation was a number on a toolbar button nobody was watching -- so a shrinking list
  -- read as the addon losing deals rather than as it refusing them.
  it("says so on the status line when a live check takes a row off the board", function()
    local api = loadSniper(avoid)
    api.looking = true
    board(api, { deal(1, 100) })

    tickAt(api, 101)
    api.GC.Sniper.OnCommoditySearchResults(1)
    assert.equal(0, upvalue(api.renderList, "refusedCount"))
    clock = 107
    leave(api)

    assert.equal(1, upvalue(api.renderList, "refusedCount"))
    assert.equal("1 hidden: the live check refused them", api.said)
  end)

  -- Every refusal used to take its row off at once and pull the rest of the list up by one: AUTO asks
  -- about a deal a second, and in a recording of the board 50 of 73 moves were one refused row going
  -- (owner, 2026-12-28: "it all jumps while it scans").
  describe("holds the refused rows in their places", function()
    local api
    local verdict
    before_each(function()
      verdict = avoid
      api = loadSniper(function() return verdict() end)
      api.looking = true
      api.GC.Sniper._RowOnScreen = function(row) return row:IsVisible() end
      board(api, { deal(1, 100, 4000), deal(2, 200, 3000), deal(3, 300, 2000) })
    end)
    local function items()
      local out = {}
      for i, row in ipairs(api.rows) do if row.shown then out[i] = row.deal.itemID end end
      return out
    end
    local function check(at, itemID)
      tickAt(api, at)
      assert.equal(itemID, sent[#sent])
      api.GC.Sniper.OnCommoditySearchResults(itemID)
    end

    it("pale, in their order and not counted yet, while the walk goes on down the list", function()
      check(101, 1)
      assert.same({ 1, 2, 3 }, items())
      assert.is_true(api.rows[1].alpha < 0.5)
      assert.equal(1, api.rows[2].alpha)
      assert.equal(0, upvalue(api.renderList, "refusedCount"))
      check(103, 2)
      assert.same({ 1, 2, 3 }, items())
      clock = 107
      leave(api) -- the third has no answer yet
      assert.same({ 1, 2, 3 }, items())
      check(108, 3)
      leave(api) -- the whole screen has: they go together
      assert.same({}, items())
      assert.equal(3, upvalue(api.renderList, "refusedCount"))
    end)

    it("until everything on the screen has its answer, and half a minute at the most", function()
      check(101, 1)
      clock = 130
      leave(api)
      assert.same({ 1, 2, 3 }, items())
      clock = 131
      leave(api)
      assert.same({ 2, 3 }, items())
      assert.equal(1, api.rows[1].alpha)
    end)

    it("and a deal goes to the top at once", function()
      check(101, 1)
      verdict = safe
      check(103, 2)
      assert.same({ 2, 1, 3 }, items())
      assert.equal("Buy", api.rows[1].buy.label)
    end)

    it("where they stood by the answer they had: a buy that is one no more does not drop", function()
      verdict = safe
      check(101, 1)
      check(103, 2)
      assert.same({ 1, 2, 3 }, items())
      verdict = avoid
      clock = 135
      board(api, { deal(1, 100, 4000), deal(2, 200, 3000), deal(3, 300, 2000) })
      check(136, 3)
      check(138, 1)
      assert.same({ 1, 2, 3 }, items())
      assert.is_true(api.rows[1].alpha < 0.5)
    end)

    it("not at another price: that is a deal nobody has asked about", function()
      check(101, 1)
      board(api, { deal(1, 90, 4000), deal(2, 200, 3000), deal(3, 300, 2000) })
      assert.equal(1, api.rows[1].alpha)
      assert.equal(1, api.GC.Sniper._verifySlice[1].itemID)
    end)

    it("not for the wheel, which goes to the next deal, but for the one under the cursor", function()
      check(101, 1)
      for _, row in ipairs(api.rows) do
        row.buy.IsShown = function() return true end
        row.buy.IsEnabled = function() return true end
      end
      assert.is_not_nil(api.GC.Sniper._StepTarget())
      assert.equal(2, api.GC.Sniper._StepTarget().deal.itemID)
      set(api.GC.Sniper._PointerRow, "hoveredRow", api.rows[1])
      assert.equal(1, api.GC.Sniper._StepTarget().deal.itemID)
      set(api.GC.Sniper._PointerRow, "hoveredRow", nil)
      api.GC.Sniper._LetRefusedGo(api.rows[1].deal) -- the wheel turned on it
      assert.same({ 2, 3 }, items())
    end)

    it("not while HIDDEN shows the refused: there they stand as any refused row does", function()
      api.GC.db.settings.sniper.showRefused = true
      check(101, 1)
      assert.equal(1, upvalue(api.renderList, "refusedCount"))
      for _, row in ipairs(api.rows) do assert.equal(1, row.alpha) end
    end)

    it("and says nothing about the gold for them", function()
      local line = { Hide = function(self) self.shown = false end, Show = function(self) self.shown = true end,
        SetText = function() end }
      set(api.GC.Sniper._PaintGoldLine, "frame", { goldLine = line, IsShown = function() return true end,
        IsVisible = function() return true end, status = { SetText = function() end } })
      api.GC.SniperDecision.BuyLimits = function() return { budget = 1 } end
      for i = 1, 3 do check(99 + 2 * i, i) end
      api.GC.Sniper._PaintGoldLine(api.renderList())
      assert.is_false(line.shown)
    end)
  end)

  -- A Check the player ran themselves never removes its own row, so announcing a removal for
  -- one would be describing something that did not happen.
  it("stays quiet about a refusal the player asked for themselves", function()
    local api = loadSniper(avoid)
    local said = {}
    set(api.GC.Sniper.OnAuctionHouseShow, "frame", {
      IsShown = function() return true end, Hide = function() end,
      status = { SetText = function(_, text) said[#said + 1] = text end },
    })
    board(api, { deal(1, 100) })
    local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
    local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")

    stamp(deal(1, 100), { isCommodity = true, decision = avoid() }, true)

    for _, text in ipairs(said) do
      assert.is_nil(text:find("hidden", 1, true))
    end
  end)

  -- An unverified row shows a tier, a discount and a profit, every one of them read off the
  -- imported market snapshot rather than confirmed against the live auction house. The only
  -- thing that separated it from a row a live check HAD approved was the word on the button,
  -- which is too thin a line for that difference to rest on. The row's tooltip card says it in
  -- its verdict pill (Core/DealCard.lua).
  it("tells the tooltip when nothing has checked the row yet", function()
    local GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/DealCard.lua", GC)
    assert.equal("SAFE · LIVE 4s AGO", GC.DealCard.Pill({}, { buyable = true }, 4).text)
    -- The third state, the one that used to render as silence.
    assert.equal("NOT CHECKED YET", GC.DealCard.Pill({}, nil).text)
    -- A pin that is not currently a deal has nothing to check, so it must not be told it is
    -- unchecked -- the card says what it actually is.
    assert.equal("WATCHING", GC.DealCard.Pill({ pinPlaceholder = true }, nil).text)
  end)

  -- Owner report 2026-09-24: a character with no gold watched the board for an hour. Every
  -- background Check came back capital_limit ("Costs more than your per-buy wallet limit
  -- allows"), every row went to Hidden, and the market read as having no deals. The real engine
  -- here, not the stub: a market that passes every gate, a book it would buy 200 of, no gold.
  describe("with no gold on the character", function()
    local PASSING = { kind = "region_commodity", source = "import", sourceAt = 1000,
      mv = 3000000, stressUnit = 3000000, sold = 100000, sellThroughBps = 7000,
      liquidityConfidence = 70, currentQty = 0, listings = 3, observations = 12, madBps = 0,
      trend = -9 }
    local BOOK = { { unitPrice = 1000000, quantity = 200 }, { unitPrice = 3000001, quantity = 1 } }

    local function realEngine(value, wallet)
      local api = loadSniper(safe)
      local GC = api.GC
      helper.loadModule("Core/Book.lua", GC)
      helper.loadModule("Core/SniperDecision.lua", GC)
      _G.GetMoney = function() return wallet() end
      _G.C_AuctionHouse.CalculateCommodityDeposit = function() return 0 end
      GC.Data.GetItemValue = function() return value end
      local sniper = GC.db.settings.sniper
      sniper.maxCapitalShare, sniper.maxDailyDemandShare, sniper.maxQuantity = 0.05, 0.02, 200
      sniper.minimumProfitCopper, sniper.minimumRoi = 1000000, 0.10
      local driver = upvalue(GC.Sniper.OnItemKeyInfo, "driver")
      driver.commodityBook = function() return BOOK end
      driver.commodityResult = function() return { unitPrice = 1000000, qty = 200, avail = 201 } end
      return api
    end

    local function checkInBackground(api)
      board(api, { deal(1, 1000000) })
      tickAt(api, 101)
      api.GC.Sniper.OnCommoditySearchResults(1)
    end

    it("keeps a deal that passes everything else on the board, saying what it needs", function()
      local api = realEngine(PASSING, function() return 0 end)
      checkInBackground(api)

      -- The least gold for any buy: one unit, 100g, at the default 5% per-buy share -- 2,000g,
      -- not the 400,000g the 200 an unlimited wallet would take needs (review 2026-09-27).
      assert.equal(20000000, api.verdicts[1].needsGold)
      assert.equal(1, #api.renderList())
      assert.equal(0, upvalue(api.renderList, "refusedCount"))
      api.refreshRows()
      assert.equal("needs 2000g", api.rows[1].tierChip.label)
      -- A deal it cannot buy is not news: no bell.
      assert.equal(0, #sounds)
    end)

    it("still hides a deal that another gate refuses as well", function()
      local falling = {}
      for k, v in pairs(PASSING) do falling[k] = v end
      falling.trend = -30 -- market_falling, beside capital_limit
      local api = realEngine(falling, function() return 0 end)
      checkInBackground(api)
      leave(api)

      assert.is_nil(api.verdicts[1].needsGold)
      assert.equal(0, #api.renderList())
      assert.equal(1, upvalue(api.renderList, "refusedCount"))
    end)

    -- Review 2026-09-27: with no gold at all the line went up over an empty board -- blaming the
    -- gold for finds GoldCap had not made, which a character with any gold never saw. It speaks
    -- about what is on the board, whatever the wallet holds.
    it("says nothing about gold over an empty board, even with none on the character", function()
      local api = loadSniper(safe)
      helper.loadModule("Core/Book.lua", api.GC)
      helper.loadModule("Core/SniperDecision.lua", api.GC)
      _G.GetMoney = function() return 0 end
      local line = { shown = false }
      function line:SetText(t) self.text = t end
      function line:Show() self.shown = true end
      function line:Hide() self.shown = false end
      set(api.GC.Sniper._PaintGoldLine, "frame", { goldLine = line, IsShown = function() return true end })

      api.GC.Sniper._PaintGoldLine({})
      assert.is_false(line.shown)

      api.GC.Sniper._PaintGoldLine({ deal(1, 100) })
      assert.is_true(line.shown)
    end)

    it("keeps it on the board after the player's own Check too, once they leave the pane", function()
      local api = loadSniper(safe)
      local d = deal(1, 100)
      board(api, { d })
      local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
      local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
      stamp(d, { isCommodity = true, levels = {}, decision = { status = "AVOID", buyable = false,
        reasons = { "capital_limit" }, needsGold = 5000000 } }, true)

      api.GC.Sniper._LeavePane(d)
      assert.equal(1, #api.renderList())
      assert.equal(0, upvalue(api.renderList, "refusedCount"))
    end)

    -- 2026-12-16: the minimum brought down left every row its Checks had refused for it hidden for
    -- up to half an hour.
    it("forgets a refusal for the player's own minimum profit when a setting changes, and no other", function()
      local api = loadSniper(safe)
      board(api, { deal(1, 100), deal(2, 100) })
      local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
      local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
      for id, reason in pairs({ "profit_below_minimum", "price_rose" }) do
        stamp(deal(id, 100), { isCommodity = true, levels = {},
          decision = { status = "AVOID", buyable = false, reasons = { reason } } })
      end
      assert.equal(0, #api.renderList())
      api.GC.Sniper.OnSettingsChanged()
      local rows = api.renderList()
      assert.equal(1, #rows)
      assert.equal(1, rows[1].itemID)
      assert.equal(1, upvalue(api.renderList, "refusedCount"))
    end)

    -- The pane's Buy is held with the reason beside it, rather than turning into a Check that
    -- would only come back with the same answer.
    it("holds the pane's Buy and says what the buy needs", function()
      local api = loadSniper(safe)
      _G.GetMoney = function() return 0 end
      local d = deal(1, 100)
      board(api, { d })
      local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
      local apply = upvalue(finish, "applyRequeryResult")
      local armCheck = upvalue(apply, "armCheck")
      set(armCheck, "setDialogHeader", function() end)
      set(armCheck, "stampDialogFromDecision", function() end)
      local row = { deal = d }
      local primary = { enabled = true, text = { SetTextColor = function() end } }
      function primary:Enable() self.enabled = true end
      function primary:Disable() self.enabled = false end
      function primary:IsEnabled() return self.enabled end
      function primary:SetLabel(t) self.label = t end
      function primary:RepaintLabel() end
      local status = { SetText = function(self, t) self.text = t end, SetTextColor = function() end }
      set(apply, "dialog", { row = row, primaryBtn = primary, status = status,
        banner = { Hide = function() end }, SetHeight = function() end })

      apply(row, 1, { isCommodity = true, levels = {}, decision = { status = "AVOID", buyable = false,
        reasons = { "capital_limit" }, needsGold = 53224680, walletShare = 0.05, quantity = 5,
        entryTotal = 2661234 } })

      assert.equal("Buy", primary.label)
      assert.is_false(primary.enabled)
      -- 5,322g 46s 80c: rounded up, the same figure the board's cell and the tooltip show.
      assert.equal("not enough gold on this character: you need 5323g", status.text)
      local file = assert(io.open("GoldCap/Core/DealCard.lua", "r"))
      local src = file:read("*a")
      file:close()
      assert.is_truthy(src:find("GC.Util.FormatGoldCeil(verdict.needsGold)", 1, true)) -- the tooltip card
    end)

    -- A row the wallet limit alone held back ranks high on the board, and the walk reaches only
    -- the top rows. A low-gold character's board filled those seats with rows it could not buy,
    -- re-checked them every two minutes, and never gave the affordable deal beneath them its first
    -- look (review I-2). While the gold does not cover it, such a row keeps its place on the board
    -- but not a seat in the walk; gold arriving gives it one back (the tests below).
    it("keeps rows it cannot pay for out of the walk, so the deal beneath them gets checked", function()
      local api = loadSniper(safe)
      _G.GetMoney = function() return 0 end
      local deals = {}
      for i = 1, 25 do deals[i] = deal(i, i * 100, (26 - i) * 10) end
      board(api, deals)
      local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
      local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
      for i = 1, 24 do
        stamp(deals[i], { isCommodity = true, levels = {}, decision = { status = "AVOID",
          buyable = false, reasons = { "capital_limit" }, needsGold = 20000000 + i } })
      end
      assert.equal(25, #api.renderList()) -- all still on the board

      tickAt(api, 101)
      assert.same({ 25 }, sent)
    end)

    -- Gold arriving is the one thing that turns such a row into a buy, and it used to wait for
    -- the walk's two-minute re-check of a refusal. PLAYER_MONEY now puts every row whose gold is
    -- covered at the front of the check queue, and the walk runs on the next tick.
    describe("when the gold arrives", function()
      local wallet

      local function heldRow(api)
        board(api, { deal(1, 100, 3000), deal(2, 200, 2000), deal(3, 300, 1000) })
        local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
        local stamp = upvalue(upvalue(finish, "applyRequeryResult"), "stampVerdict")
        stamp(deal(1, 100, 3000), { isCommodity = true, levels = {}, decision = {
          status = "AVOID", buyable = false, reasons = { "capital_limit" }, needsGold = 20000000 } })
      end

      local function load()
        local api = loadSniper(safe)
        wallet = 0
        _G.GetMoney = function() return wallet end
        heldRow(api)
        -- The walk has just spent its turn on a row nobody had checked.
        tickAt(api, 101)
        assert.same({ 2 }, sent)
        api.GC.Sniper.OnCommoditySearchResults(2)
        return api
      end

      it("checks a row it covers first, and without waiting out the walk's second", function()
        local api = load()
        clock = 101.25
        wallet = 20000000
        api.GC.Sniper.OnPlayerMoney()
        tickAt(api, 101.5)
        -- Row 3 has never been checked and would otherwise have had the turn.
        assert.same({ 2, 1 }, sent)
      end)

      -- Review 2026-09-27: the gold a held row names was worked out at the wallet share the
      -- player had then. Raising the share changes nothing about the gold on the character, so
      -- PLAYER_MONEY never came and the row sat held until its verdict aged out. A saved setting
      -- throws those verdicts away and the walk checks the rows again, now.
      it("checks a held row again as soon as a setting changes, whatever the gold", function()
        local api = load()
        clock = 101.25
        api.GC.Sniper.OnSettingsChanged()
        assert.is_nil(api.verdicts[1])
        tickAt(api, 101.5)
        assert.same({ 2, 1 }, sent)
      end)

      it("leaves a row it does not cover yet where it was", function()
        local api = load()
        clock = 101.25
        wallet = 19999999
        api.GC.Sniper.OnPlayerMoney()
        tickAt(api, 101.5)
        assert.same({ 2 }, sent) -- nothing to hurry for: the walk keeps its second
        tickAt(api, 102.1)
        assert.same({ 2, 3 }, sent)
      end)

      -- The pane showing that row: its held Buy is asked again the way its own Check button asks
      -- -- a live Check, never a purchase; Buy comes back only if that Check approves it.
      local function openPane(api)
        local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
        local apply = upvalue(finish, "applyRequeryResult")
        local armCheck = upvalue(apply, "armCheck")
        set(armCheck, "setDialogHeader", function() end)
        set(armCheck, "stampDialogFromDecision", function() end)
        local primary = { enabled = true, text = { SetTextColor = function() end } }
        function primary:Enable() self.enabled = true end
        function primary:Disable() self.enabled = false end
        function primary:IsEnabled() return self.enabled end
        function primary:SetLabel(t) self.label = t end
        function primary:RepaintLabel() end
        local status = { SetText = function(self, t) self.text = t end, SetTextColor = function() end }
        local d = deal(1, 100)
        local row = { deal = d }
        set(apply, "dialog", { row = row, primaryBtn = primary, status = status,
          banner = { Hide = function() end }, SetHeight = function() end })
        apply(row, 1, { isCommodity = true, levels = {}, decision = { status = "AVOID", buyable = false,
          reasons = { "capital_limit" }, needsGold = 13300000, walletShare = 0.20, quantity = 5,
          entryTotal = 2660000 } })
        assert.equal("check", row.purchaseStage)
        assert.is_false(primary.enabled)
        return row, primary, status
      end

      it("asks the open pane's held Buy again through its own Check", function()
        local api = loadSniper(safe)
        wallet = 0
        _G.GetMoney = function() return wallet end
        local row, primary, status = openPane(api)

        wallet = 13300000
        api.GC.Sniper.OnPlayerMoney()

        assert.equal("requerying", row.purchaseStage)
        assert.is_false(primary.enabled)
        assert.equal("checking live safety...", status.text)
      end)

      it("asks the open pane's held Buy again when a setting changes, with the same gold", function()
        local api = loadSniper(safe)
        wallet = 0
        _G.GetMoney = function() return wallet end
        local row, primary, status = openPane(api)

        api.GC.Sniper.OnSettingsChanged()

        assert.equal("requerying", row.purchaseStage)
        assert.is_false(primary.enabled)
        assert.equal("checking live safety...", status.text)
      end)

      -- A pane can open on a pre-warm a few seconds old, from before the gold arrived and after
      -- its PLAYER_MONEY had already fired. It offers the Check rather than a held Buy with
      -- nothing to ask it again (review M-3).
      it("offers the Check, not a held Buy, when the gold already covers what the answer said", function()
        local api = loadSniper(safe)
        wallet = 13300000
        _G.GetMoney = function() return wallet end
        local finish = upvalue(api.GC.Sniper.OnItemSearchResults, "finishRequery")
        local apply = upvalue(finish, "applyRequeryResult")
        local armCheck = upvalue(apply, "armCheck")
        set(armCheck, "setDialogHeader", function() end)
        set(armCheck, "stampDialogFromDecision", function() end)
        local primary = { enabled = false, text = { SetTextColor = function() end } }
        function primary:Enable() self.enabled = true end
        function primary:Disable() self.enabled = false end
        function primary:IsEnabled() return self.enabled end
        function primary:SetLabel(t) self.label = t end
        function primary:RepaintLabel() end
        local status = { SetText = function(self, t) self.text = t end, SetTextColor = function() end }
        local row = { deal = deal(1, 100) }
        set(apply, "dialog", { row = row, primaryBtn = primary, status = status,
          banner = { Hide = function() end }, SetHeight = function() end })

        apply(row, 1, { isCommodity = true, levels = {}, decision = { status = "AVOID", buyable = false,
          reasons = { "capital_limit" }, needsGold = 13300000, walletShare = 0.20, quantity = 5,
          entryTotal = 2660000 } })

        assert.equal("Check", primary.label)
        assert.is_true(primary.enabled)
        -- Not the wallet-limit refusal the answer carried: the gold is there now.
        assert.equal("you have enough gold for this now. Check again", status.text)
      end)

      -- Looting in a raid fires PLAYER_MONEY over and over; a window nobody is looking at does not
      -- re-sort its board for it (review M-4). The next render, when it is shown, reads the gold.
      it("does nothing visible while the window is hidden", function()
        local api = loadSniper(safe)
        wallet = 0
        _G.GetMoney = function() return wallet end
        local frame = upvalue(api.GC.Sniper.OnAuctionHouseShow, "frame")
        local renders = 0
        local real = api.refreshRows
        set(api.GC.Sniper.OnPlayerMoney, "refreshRows", function() renders = renders + 1 end)
        frame.IsShown = function() return false end
        wallet = 20000000
        api.GC.Sniper.OnPlayerMoney()
        assert.equal(0, renders)
        frame.IsShown = function() return true end
        api.GC.Sniper.OnPlayerMoney()
        assert.equal(1, renders)
        set(api.GC.Sniper.OnPlayerMoney, "refreshRows", real)
      end)

      it("leaves the pane's Buy held while the gold is still short", function()
        local api = loadSniper(safe)
        wallet = 0
        _G.GetMoney = function() return wallet end
        local row, primary = openPane(api)

        wallet = 13299999
        api.GC.Sniper.OnPlayerMoney()

        assert.equal("check", row.purchaseStage)
        assert.is_false(primary.enabled)
      end)
    end)

    -- One line at the top of the board, for as long as the wallet cannot pay for one unit of the
    -- cheapest row on it at the player's own wallet limit -- driven by PLAYER_MONEY as well as by
    -- the board, so gold arriving takes it down without waiting for a scan.
    it("says so at the top of the board while the gold cannot pay for anything on it", function()
      local wallet = 0
      local api = realEngine(PASSING, function() return wallet end)
      local line = { shown = false }
      function line:SetText(t) self.text = t end
      function line:Show() self.shown = true end
      function line:Hide() self.shown = false end
      upvalue(api.GC.Sniper.OnAuctionHouseShow, "frame").goldLine = line
      board(api, { deal(1, 1000000) })
      assert.is_true(line.shown)
      assert.is_truthy(line.text:find("gold", 1, true))

      wallet = 20000000 -- five percent of 2,000g pays for one unit at 100g
      api.GC.Sniper.OnPlayerMoney()
      assert.is_false(line.shown)

      wallet = 19999999
      api.GC.Sniper.OnPlayerMoney()
      assert.is_true(line.shown)
    end)
  end)

  -- Each board's own rule for what the gold can buy, the one its buy is held to (review I-3). A
  -- commodity is held to the per-buy share of the wallet (SniperDecision's capital gate); a realm
  -- lot only to the wallet itself (the realm arm and PlaceBid), unless it is a YOUR PRICE lot,
  -- which keeps to the share as well. The line said "not enough gold" over an 80g lot a 1,000g
  -- character could buy.
  describe("the not-enough-gold line, board by board", function()
    local function load(wallet)
      local api = loadSniper(safe)
      local GC = api.GC
      helper.loadModule("Core/Book.lua", GC)
      helper.loadModule("Core/SniperDecision.lua", GC)
      _G.GetMoney = function() return wallet end
      local sniper = GC.db.settings.sniper
      sniper.maxCapitalShare, sniper.maxDailyDemandShare, sniper.maxQuantity = 0.05, 0.02, 200
      sniper.minimumProfitCopper, sniper.minimumRoi = 50000, 0.10
      local line = { shown = false }
      function line:SetText(t) self.text = t end
      function line:Show() self.shown = true end
      function line:Hide() self.shown = false end
      upvalue(GC.Sniper.OnAuctionHouseShow, "frame").goldLine = line
      return api, line
    end

    local function items(api, lot)
      api.GC.db.settings.sniper.board = "items"
      api.GC.Sniper._realmDeals = { [7] = lot }
      api.refreshRows()
    end

    it("stays off the Items board while the wallet covers a lot, whatever the per-buy share", function()
      local api, line = load(10000000) -- 1,000g: its 5% share is 50g
      items(api, deal(7, 800000)) -- an 80g lot
      assert.is_false(line.shown)
    end)

    it("shows on the Items board when no lot fits in the wallet", function()
      local api, line = load(10000000)
      items(api, deal(7, 12000000)) -- 1,200g
      assert.is_true(line.shown)
    end)

    it("holds a YOUR PRICE lot to the per-buy share as well, as its buy is", function()
      local api, line = load(10000000)
      local lot = deal(7, 800000)
      lot.cap = 900000
      items(api, lot)
      assert.is_true(line.shown)
    end)

    it("holds the Commodities board to the per-buy share", function()
      local api, line = load(10000000)
      board(api, { deal(1, 800000) }) -- one unit at 80g, over the 50g share
      assert.is_true(line.shown)
      board(api, { deal(1, 400000) }) -- 40g fits
      assert.is_false(line.shown)
    end)

    -- WoW: Forever rows (plan 3c, Decision 5): each is held to the limit its own buy is --
    -- GC.ForeverDeals.BuyLimits -- which gives a "Below vendor" row half the wallet while the
    -- per-buy share is at its default. 13s in the bags: 65c at 5%, 650c at half.
    local function foreverRow(itemID, unitPrice, kind, isCommodity)
      local row = deal(itemID, unitPrice)
      row.forever, row.isCommodity, row.ceiling, row.refUnit = kind, isCommodity, unitPrice, unitPrice + 1
      return row
    end

    local function foreverLoad(wallet, boardName)
      local api, line = load(wallet)
      helper.loadModule("Core/ForeverDeals.lua", api.GC)
      api.GC.db.settings.sniper.board = boardName
      return api, line
    end

    it("stays off the Commodities board for a Below vendor row half the wallet can buy", function()
      local api, line = foreverLoad(1300, "commodities")
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 100, "vendor", true) }) -- 1s: over 65c, under 650c
      assert.is_false(line.shown)
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 700, "vendor", true) }) -- 7s: over half of 13s
      assert.is_true(line.shown)
    end)

    -- A quarter of the wallet while the share is at its default (owner, 2026-11-06): 325c of 13s.
    it("holds an Under market row to a quarter of the wallet, as its buy is", function()
      local api, line = foreverLoad(1300, "commodities")
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 400, "market", true) })
      assert.is_true(line.shown)
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 300, "market", true) })
      assert.is_false(line.shown)
    end)

    it("holds a Below vendor lot on the Items board to the Forever share, as its buy is", function()
      local api, line = foreverLoad(1300, "items")
      api.GC.Sniper._PaintGoldLine({ foreverRow(7, 600, "vendor", false) }) -- 6s: fits in 6s50c
      assert.is_false(line.shown)
      api.GC.Sniper._PaintGoldLine({ foreverRow(7, 700, "vendor", false) }) -- 7s: in the bags, over the share
      assert.is_true(line.shown)
    end)

    -- Owner, 2026-11-07: 9s14c, every find out of reach. On WoW: Forever the line also says what
    -- the bags fetch on the auction house, and where to post them.
    it("says on WoW: Forever what the bags fetch and where to post them", function()
      local api, line = foreverLoad(1300, "commodities")
      local walks = 0
      api.GC.Game = { IsForever = function() return true end, Passport = function() return {} end }
      api.GC.ForeverValue = { RealBagTotals = function() walks = walks + 1; return { ah = 12345 } end }
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 700, "vendor", true) })
      assert.is_true(line.shown)
      assert.equal(("Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL.")
        :format(api.GC.Util.FormatMoney(12345)), line.text)
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 700, "vendor", true) })
      assert.equal(1, walks) -- once in 10 s: the line paints on every render
      -- Nothing in the bags the auction house pays for: the plain line.
      api.GC.Sniper._bagLineMemo = nil
      api.GC.ForeverValue.RealBagTotals = function() return { ah = 0 } end
      api.GC.Sniper._PaintGoldLine({ foreverRow(1, 700, "vendor", true) })
      assert.equal("Not enough gold on this character to buy what GoldCap finds", line.text)
    end)

    it("keeps the plain line on retail", function()
      local api, line = load(10000000)
      api.GC.Game = { IsForever = function() return false end, Passport = function() return {} end }
      api.GC.ForeverValue = { RealBagTotals = function() error("not on retail") end }
      board(api, { deal(1, 800000) })
      assert.is_true(line.shown)
      assert.equal("Not enough gold on this character to buy what GoldCap finds", line.text)
    end)

    -- Review 2026-11-06: an Items row's capTotal is every lot it found, but its buy is one lot.
    it("holds a Forever Items row to its cheapest lot, not to every lot it found", function()
      local api, line = foreverLoad(1300, "items")
      local row = foreverRow(7, 600, "vendor", false)
      row.qty, row.capTotal = 53, 600 * 53
      api.GC.Sniper._PaintGoldLine({ row })
      assert.is_false(line.shown)
    end)
  end)

  it("buys nothing: the verify path holds no purchase call and no click handler", function()
    local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = file:read("*a")
    file:close()
    -- Anchored at the stand-down predicate, not at tickAutoVerify: the walk was split so the
    -- slot arbiter could take a turn with it, and tickAutoVerify is now the SHORTER half,
    -- below stepVerifyWalk in the file. Slicing from it would have left this test passing
    -- while covering none of the code it exists to police.
    local from = assert(text:find("local function verifyWalkStandsDown()", 1, true))
    local to = assert(text:find("-- Router functions the Init.lua event frame dispatches into.", from, true))
    local walk = text:sub(from, to)
    assert.is_truthy(walk:find("local function stepVerifyWalk()", 1, true))
    assert.is_truthy(walk:find("local function tickAutoVerify()", 1, true))

    assert.is_nil(walk:find("C_AuctionHouse.StartCommoditiesPurchase", 1, true))
    assert.is_nil(walk:find("C_AuctionHouse.ConfirmCommoditiesPurchase", 1, true))
    assert.is_nil(walk:find("C_AuctionHouse.PlaceBid", 1, true))
    assert.is_nil(walk:find("openDialog", 1, true))
    assert.is_nil(walk:find("onBuyClick", 1, true))
  end)

  -- The toolbar toggle is built inside createFrame, which needs the whole themed widget tree;
  -- spec/loadorder_spec.lua already constructs it for real through the stubbed CreateFrame.
  -- What is worth pinning here is that it is wired to the same two things these tests drive:
  -- the persisted setting renderList reads, and the count renderList writes.
  it("wires the toolbar toggle to the setting and the count", function()
    local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = file:read("*a")
    file:close()
    local from = assert(text:find("local verifyBtn = Theme.Button", 1, true))
    local to = assert(text:find("-- The \"Live\" button is gone.", from, true))
    local toolbar = text:sub(from, to)

    assert.is_truthy(toolbar:find("cfg.showRefused = not showRefused()", 1, true))
    assert.is_truthy(toolbar:find("refreshRows()", 1, true))
    assert.is_truthy(toolbar:find("refusedCount", 1, true))
    assert.is_truthy(toolbar:find("SetVariant", 1, true))
  end)
end)
