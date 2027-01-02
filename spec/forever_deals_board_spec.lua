local helper = require("spec.spec_helper")

-- Task 4 (3c): the Deals board in WoW: Forever reads GC.ForeverDeals.Rows() instead of the
-- retail stores, and the empty state, the chip and the row tooltip speak of the scan rather
-- than goldcap.gg prices. Per the addon's engineering notes, each spec keeps its own doubles.
describe("WoW: Forever", function()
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

  local function deal(itemID, profit)
    return { itemID = itemID, unitPrice = 100, qty = 1, avail = 10,
      profit = profit or 1000, estProfit = profit or 1000, discount = 0.5, tier = "GOOD",
      stale = true, action = "Check", status = "WATCH", reason = "live_verification_required" }
  end

  local function widget()
    local w = {}
    function w:SetText() end
    function w:SetTextColor() end
    function w:SetTexture() end
    function w:SetLabel(label) self.label = label end
    function w:SetVariant(name) self.variant = name end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:SetColorTexture(r, g, b) self.rgb = { r, g, b } end
    function w:Enable() self.enabled = true end
    function w:Disable() self.enabled = false end
    return w
  end

  local function fakeRow()
    local row = {
      buy = widget(), tierChip = widget(), icon = widget(), nameText = widget(),
      discountText = widget(), unitText = widget(), priceText = widget(),
      profitText = widget(), trendText = widget(), highlight = widget(), rail = widget(),
      pinBg = widget(), shown = false,
    }
    function row:Show() self.shown = true end
    function row:Hide() self.shown = false end
    function row:IsShown() return self.shown end
    function row:SetAlpha(a) self.alpha = a end
    return row
  end

  local function loadSniper()
    _G.GetTime = function() return 100 end
    _G.time = function() return 1000 end
    _G.GetMoney = function() return 10 * 1000 * 10000 end
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    _G.PlaySound = function() end
    _G.SOUNDKIT = { READY_CHECK = 8960, MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return true end,
      SendBrowseQuery = function() end,
      RequestMoreBrowseResults = function() end,
      HasFullBrowseResults = function() return false end,
      GetBrowseResults = function() return {} end,
    }

    local GC = {
      Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 },
        tier = { HOT = { 1, 1, 1 }, GOOD = { 1, 1, 1 }, WATCH = { 1, 1, 1 } },
        color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 },
          fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 },
          gold = { 0.83, 0.64, 0.22 }, watch = { 0.35, 0.72, 0.90 } } },
      AutoScan = { New = function()
        return { Input = function() end, State = function() return "OFF" end,
          PauseReasons = function() return {} end, Tick = function() end }
      end },
      Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end,
        OriginState = function() return "manual" end,
        FactItemIds = function() return { 10 } end },
      Scanner = { New = function() return { Start = function() end, Stop = function() end } end },
      Sell = { Refresh = function() end, Reset = function() end, Hide = function() end, Show = function() end },
      SniperDecision = { Evaluate = function() return {} end, MarketFromValue = function() return {} end,
        ReasonText = function(token) return tostring(token) end },
      FullScan = {
        RowsFromBrowse = function() return {} end,
        EvaluateDelta = function() return {}, 0, 0 end,
        CollectNewHot = function() return {} end,
        MergeDeals = function(existing) return existing end,
        CapDeals = function(deals) return deals end,
      },
      WatchSet = { Observe = function() end, Select = function() return {} end },
      Trigger = { AnyArmed = function() return true end,
        RealmReference = function(value) return value and value.ref end },
      Print = function() end,
      db = {
        settings = { sniper = { sound = false, showRefused = false, watchPins = {} } } },
    }
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/BoardRows.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)

    local show = GC.Sniper.OnAuctionHouseShow
    local api = { GC = GC, refreshRows = upvalue(show, "refreshRows") }
    api.renderList = upvalue(api.refreshRows, "renderList")
    set(GC.Sniper.OnItemKeyInfo, "driver", { getKeyInfo = function() return nil end })
    set(show, "mode", "fullscan")
    set(api.refreshRows, "content", { SetHeight = function() end })
    set(api.refreshRows, "createRow", fakeRow)
    api.scrolledTo = nil
    api.spinner = { shown = false, shows = 0 }
    function api.spinner:IsShown() return self.shown end
    function api.spinner:SetShown(on)
      if on and not self.shown then self.shows = self.shows + 1 end
      self.shown = on and true or false
    end
    set(show, "frame", {
      scroll = { SetVerticalScroll = function(_, value) api.scrolledTo = value end },
      emptySpinner = api.spinner,
      emptyText = { SetText = function(_, text) api.emptyText = text end,
        Show = function() end, Hide = function() api.emptyText = nil end },
      status = { SetText = function(_, text) api.status = text end, GetText = function() return api.status end },
    })
    api.setScanDeals = function(list) set(show, "scanDeals", list) end
    return api
  end

  local function ids(list)
    local out = {}
    for i = 1, #list do out[#out + 1] = list[i].itemID end
    table.sort(out)
    return out
  end

  after_each(function()
    _G.GetTime, _G.time, _G.GetMoney, _G.GetCoinTextureString = nil, os.time, nil, nil
    _G.ITEM_QUALITY_COLORS, _G.Item, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.C_AuctionHouse = nil
  end)

  local function foreverRow(itemID, board, kind)
    return { itemID = itemID, forever = kind or "vendor", ceiling = 12, refUnit = 13, unitPrice = 8,
      qty = 55, avail = 355, capTotal = 610, mv = 13, discount = 1 - 8 / 13, profit = 105,
      estProfit = 105, isCommodity = board == "commodities", board = board, tier = "WATCH",
      status = "WATCH", reason = "live_verification_required", action = "Check", buyable = false,
      stale = true }
  end

  local function forever(api, rows, fold)
    api.GC.ForeverScan = { Enabled = function() return true end, Fold = function() return fold end }
    api.GC.ForeverDeals = { Rows = function() return rows end, Due = function() return false end }
  end

  it("reads the scan's rows, each on its own board, and nothing from the retail stores", function()
    local api = loadSniper()
    api.setScanDeals({ deal(10, 5000) })
    forever(api, { foreverRow(2589, "commodities"), foreverRow(19019, "items") }, { at = 1 })
    assert.same({ 2589 }, ids(api.renderList()))
    api.GC.Sniper._SetBoard("items")
    assert.same({ 19019 }, ids(api.renderList()))
  end)

  it("keeps retail on its own stores", function()
    local api = loadSniper()
    api.setScanDeals({ deal(10, 5000) })
    api.GC.ForeverScan = { Enabled = function() return false end }
    api.GC.ForeverDeals = { Rows = function() error("read on retail") end }
    assert.same({ 10 }, ids(api.renderList()))
  end)

  it("says there is no scan yet, or that the last one found nothing", function()
    local api = loadSniper()
    forever(api, {}, nil)
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_truthy(api.emptyText:find("No scan of this auction house yet.", 1, true))
    forever(api, {}, { at = 1 })
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_truthy(api.emptyText:find("No deals in your last scan.", 1, true))
    assert.is_nil(api.emptyText:find("goldcap.gg prices", 1, true))
  end)

  -- Owner, beta 2026-09-30: "No deals in your last scan" blinked through a running scan -- the
  -- guard was the browse pass paging, false while the dump is awaited and read.
  it("says a scan is running, steadily, for as long as one runs -- then the verdict", function()
    local api = loadSniper()
    local busy = true
    forever(api, {}, { at = 1 })
    api.GC.ForeverScan.IsBusy = function() return busy end
    api.GC.Game = { IsForever = function() return true end, Passport = function() return {} end }
    for _, board in ipairs({ "commodities", "items" }) do
      api.GC.Sniper._SetBoard(board)
      for _ = 1, 3 do -- every tick of the scan says the same thing
        api.GC.Sniper._UpdateEmptyState(0)
        assert.is_truthy(api.emptyText:find("Full scan of the auction house…", 1, true))
        -- The loading ring turns under it (owner, 2026-12-06), shown once, not started over each tick.
        assert.is_true(api.spinner.shown)
        assert.equal(1, api.spinner.shows)
        assert.is_truthy(api.emptyText:find("Deals appear as soon as the scan finds them.", 1, true))
        assert.is_nil(api.emptyText:find("No deals in your last scan.", 1, true))
      end
    end
    busy = false
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_truthy(api.emptyText:find("No deals in your last scan.", 1, true))
    assert.is_false(api.spinner.shown)
    busy = true
    api.GC.Sniper._UpdateEmptyState(2) -- rows win over any message, and the ring with it
    assert.is_nil(api.emptyText)
    assert.is_false(api.spinner.shown)
  end)

  -- Owner, WoW: Forever 2026-11-23: Auto on, the scan's two commodity rows refused by their Checks
  -- and hidden (HIDDEN 2), and the board said only "Scanning the auction house…" under "deals 3".
  it("names the rows the live Check refused, during a scan and after it, and does not count them", function()
    local api = loadSniper()
    local busy = true
    forever(api, { foreverRow(2589, "commodities"), foreverRow(2592, "commodities"), foreverRow(19019, "items") },
      { at = 1, itemCount = 6900, items = {} })
    api.GC.ForeverScan.IsBusy = function() return busy end
    api.GC.Game = { IsForever = function() return true end, Passport = function() return {} end }
    local verdicts = upvalue(upvalue(upvalue(api.refreshRows, "setRowDeal"), "verdictFor"), "verdicts")
    verdicts[2589] = { unitPrice = 8, at = 100, buyable = false, status = "AVOID", reason = "price_rose" }
    verdicts[2592] = { unitPrice = 8, at = 100, buyable = false, status = "AVOID", reason = "gone" }
    assert.same({}, ids(api.renderList()))
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_truthy(api.emptyText:find("2 refused by live checks.", 1, true))
    assert.is_truthy(api.emptyText:find("Full scan of the auction house…", 1, true))
    busy = false
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_truthy(api.emptyText:find("No deals passed the safety checks right now.", 1, true))
    assert.is_truthy(api.emptyText:find("2 refused by live checks.", 1, true))
    assert.is_nil(api.emptyText:find("No deals in your last scan.", 1, true))
    assert.is_truthy(api.GC.Sniper._ForeverReadout():find("deals |cfff7cf5a1|r · items 6900", 1, true))
  end)

  -- majos3, 27.12.2026: an empty ITEMS over "89 found under your 20c minimum profit", and nothing that
  -- said the prices on this computer were his other character's.
  it("says the prices are another auction house's, during a scan and after it", function()
    local api = loadSniper()
    local busy, elsewhere = true, { realm = "R", faction = "Horde" }
    forever(api, {}, { at = 1, itemCount = 6900, items = {} })
    api.GC.ForeverScan.IsBusy = function() return busy end
    api.GC.Game = { IsForever = function() return true end, Passport = function() return {} end }
    api.GC.Data.ForeverPayloadElsewhere = function() return elsewhere end
    for _ = 1, 2 do
      api.GC.Sniper._UpdateEmptyState(0)
      assert.is_truthy(api.emptyText:find("The GoldCap Companion brought another auction house's prices.", 1, true))
      assert.is_truthy(api.emptyText:find("type /reload again", 1, true))
      busy = false
    end
    elsewhere = nil
    api.GC.Sniper._UpdateEmptyState(0)
    assert.is_nil(api.emptyText:find("another auction house's prices", 1, true))
  end)

  -- ClickUp 1an60e0029v (2026-12-01): 40s for gear left COMMODITIES empty with not a word why. The
  -- board says how many items its own minimum keeps off, and what that minimum is.
  describe("the items under the board's minimum profit", function()
    local function underMinimum(api, rows, counts)
      forever(api, rows, { at = 1, items = {} })
      api.GC.ForeverScan.Running = function() return false end
      api.GC.ForeverDeals.UnderMinimum = function(board) return counts[board][1], counts[board][2] end
      api.GC.Game = { IsForever = function() return true end, Passport = function() return {} end }
    end

    it("an empty tab says how many and under which minimum, in place of 'no deals'", function()
      local api = loadSniper()
      underMinimum(api, {}, { commodities = { 14, 4000 }, items = { 0, 20 } })
      api.GC.Sniper._UpdateEmptyState(0)
      -- In the game's coins (GC.Util.FormatMoney): "40" and the silver coin, a stub's "4000c" here.
      assert.is_truthy(api.emptyText:find("14 found under your 4000c minimum profit.", 1, true))
      assert.is_truthy(api.emptyText:find("Lower it in Settings to see them.", 1, true))
      assert.is_nil(api.emptyText:find("No deals in your last scan.", 1, true))
      -- ITEMS' minimum keeps nothing off: the usual words.
      api.GC.Sniper._SetBoard("items")
      api.GC.Sniper._UpdateEmptyState(0)
      assert.is_truthy(api.emptyText:find("No deals in your last scan.", 1, true))
      assert.is_nil(api.emptyText:find("minimum profit", 1, true))
    end)

    -- 2026-12-16: a player on 40s, Auto on, read "Full scan…" over an empty ITEMS and took the addon
    -- for broken: the scan's words came first and the minimum was never named.
    it("is said over Auto's scan words too, while a lower minimum would show something", function()
      local api = loadSniper()
      underMinimum(api, {}, { commodities = { 0, 20 }, items = { 12, 4000 } })
      api.GC.ForeverScan.IsBusy = function() return true end
      local lower = 1000
      api.GC.ForeverDeals.LowerMinimum = function(board) return board == "items" and lower or nil end
      api.GC.Sniper._SetBoard("items")
      api.GC.Sniper._UpdateEmptyState(0)
      assert.is_truthy(api.emptyText:find("Full scan of the auction house…", 1, true))
      assert.is_truthy(api.emptyText:find("12 found under your 4000c minimum profit.", 1, true))
      lower = nil
      api.GC.Sniper._UpdateEmptyState(0)
      assert.is_nil(api.emptyText:find("minimum profit", 1, true))
    end)

    it("does not send to Settings while the button under the words does it", function()
      local api = loadSniper()
      underMinimum(api, {}, { commodities = { 14, 4000 }, items = { 0, 20 } })
      api.GC.ForeverDeals.LowerMinimum = function() return 20 end
      api.GC.Sniper._UpdateEmptyState(0)
      assert.equal("14 found under your 4000c minimum profit.", api.emptyText)
    end)

    it("a tab with rows says it on the status line when there is news, never over another message from the clock",
      function()
        local api = loadSniper()
        local counts = { commodities = { 3, 4000 }, items = { 2, 20 } }
        underMinimum(api, { foreverRow(2589, "commodities") }, counts)
        api.GC.Sniper.OnForeverFold()
        assert.equal("3 hidden: under your 4000c minimum profit", api.status)
        -- A count that only moves is no news (past the note's own hold).
        _G.GetTime = function() return 200 end
        counts.commodities = { 4, 4000 }
        api.GC.Sniper.OnForeverFold()
        assert.is_nil(api.status:find("minimum profit", 1, true))
        -- Another minimum is, but the clock never writes over the Check's line...
        api.status = "checking live price..."
        counts.commodities = { 4, 2000 }
        api.GC.Sniper.OnForeverFold(true)
        assert.equal("checking live price...", api.status)
        -- ...and says it once the line is the readout's again.
        api.GC.Sniper.OnForeverFold()
        assert.equal("4 hidden: under your 2000c minimum profit", api.status)
        api.GC.Sniper._SetBoard("items")
        assert.equal("2 hidden: under your 20c minimum profit", api.status)
      end)

    it("says a changed minimum from SETTINGS, whose repaint rebuilt the board", function()
      local api = loadSniper()
      local counts = { commodities = { 3, 4000 }, items = { 0, 20 } }
      underMinimum(api, { foreverRow(2589, "commodities") }, counts)
      api.GC.Sniper.OnForeverFold()
      _G.GetTime = function() return 200 end
      api.GC.Sniper._ShowReadout("readout")
      upvalue(api.GC.Sniper.OnAuctionHouseShow, "frame").IsShown = function() return false end
      counts.commodities = { 1, 6000 }
      api.GC.Sniper.OnSettingsChanged()
      assert.equal("1 hidden: under your 6000c minimum profit", api.status)
    end)

    it("says nothing over a running full scan, nor when the minimum keeps nothing off", function()
      local api = loadSniper()
      local counts = { commodities = { 0, 20 }, items = { 0, 20 } }
      underMinimum(api, { foreverRow(2589, "commodities") }, counts)
      api.GC.Sniper.OnForeverFold()
      assert.is_nil(api.status:find("minimum profit", 1, true))
      local running = true
      api.GC.ForeverScan.Running = function() return running end
      counts.commodities = { 5, 4000 }
      api.GC.Sniper.OnForeverFold()
      assert.is_nil(api.status:find("minimum profit", 1, true))
      running = false
      api.GC.Sniper.OnForeverFold()
      assert.equal("5 hidden: under your 4000c minimum profit", api.status)
    end)

    it("says nothing on retail", function()
      local api = loadSniper()
      api.GC.ForeverScan = { Enabled = function() return false end }
      api.GC.ForeverDeals = { UnderMinimum = function() error("read on retail") end }
      api.GC.Sniper._NoteUnderMinimum()
      assert.is_nil(api.GC.Sniper._UnderMinimum("%d %s"))
    end)
  end)

  -- Owner, WoW: Forever 2026-11-06: the readout said "deals 0 · items 615 · filtered 615" over a
  -- board full of rows. It counts the board's own rows there, and the items the scan saw.
  it("reads the board's own rows and the scan's items on Forever, and nothing on retail", function()
    local api = loadSniper()
    local rows = { deal(1), deal(2) }
    api.GC.ForeverDeals = { Rows = function() return rows end }
    api.GC.ForeverScan = { Enabled = function() return true end,
      Fold = function() return { itemCount = 2249, items = {} } end }
    local readout = api.GC.Sniper._ForeverReadout()
    assert.is_truthy(readout:find("deals |cfff7cf5a2|r · items 2249", 1, true))
    assert.is_nil(readout:find("filtered", 1, true))
    rows = {}
    assert.equal("deals 0 · items 2249", api.GC.Sniper._ForeverReadout())
    -- The server cut the full dump short and the board priced most items by their floor alone
    -- (owner's evening, 2026-11-06): the line says so instead of a bare "deals 0".
    api.GC.ForeverDeals.MostlyFloors = function() return true end
    assert.equal("deals 0 · items 2249 · the server cut the full scan short: deals from lowest prices only",
      api.GC.Sniper._ForeverReadout())
    -- How old the scan is, in the tooltip's own words: a board that says nothing of it reads as
    -- live a quarter of an hour on (owner, 2026-11-10: "I run it and cannot see where it is").
    api.GC.ForeverDeals.MostlyFloors = function() return false end
    api.GC.ForeverScan.Fold = function() return { itemCount = 2249, items = {}, at = time() - 14 * 60 } end
    assert.equal("deals 0 · items 2249 · " .. api.GC.L["your scan, %s ago"]:format(api.GC.Util.FormatElapsedWords(14 * 60)),
      api.GC.Sniper._ForeverReadout())
    api.GC.ForeverScan.Enabled = function() return false end
    assert.is_nil(api.GC.Sniper._ForeverReadout())
  end)

  -- Owner, WoW: Forever 2026-11-06: the scan on opening ran under the last scan's figures with
  -- nothing on the line saying a scan was on.
  it("says a Forever scan is on in front of the last figures, from its start to its end", function()
    local api = loadSniper()
    local busy = false
    api.GC.ForeverDeals = { Rows = function() return { deal(1) } end }
    api.GC.ForeverScan = { Enabled = function() return true end, IsBusy = function() return busy end,
      Fold = function() return { itemCount = 2346, items = {} } end }
    api.GC.Sniper.OnForeverFold()
    assert.equal("deals |cfff7cf5a1|r · items 2346", api.status)
    busy = true
    api.GC.Sniper.RepaintScanState()
    assert.equal("scanning auction house... · deals |cfff7cf5a1|r · items 2346", api.status)
    api.status = "reading the auction house: 1,024 of 59,000 lots"
    api.GC.Sniper.RepaintScanState() -- still busy: the progress line stays
    assert.equal("reading the auction house: 1,024 of 59,000 lots", api.status)
    busy = false
    api.GC.Sniper.RepaintScanState()
    assert.equal("deals |cfff7cf5a1|r · items 2346", api.status)
  end)

  -- Review 2026-11-06: the board clock rebuilds every 5 s after a fold (GC.ForeverDeals.Refresh)
  -- and called OnForeverFold, which wrote the readout over whatever the line said: the Check's
  -- "checking live price...", a quote, a buy's note. The clock moves the figures only while the
  -- line still shows the readout; the scan's own landing writes it as before.
  it("lets the board clock move the readout's figures but never write over another message", function()
    local api = loadSniper()
    local rows = { deal(1) }
    api.GC.ForeverDeals = { Rows = function() return rows end }
    api.GC.ForeverScan = { Enabled = function() return true end, IsBusy = function() return false end,
      Fold = function() return { itemCount = 2346, items = {} } end }
    api.GC.Sniper.OnForeverFold()
    assert.equal("deals |cfff7cf5a1|r · items 2346", api.status)
    rows = { deal(1), deal(2) }
    api.GC.Sniper.OnForeverFold(true)
    assert.equal("deals |cfff7cf5a2|r · items 2346", api.status)
    api.status = "checking live price..."
    rows = { deal(1), deal(2), deal(3) }
    api.GC.Sniper.OnForeverFold(true)
    assert.equal("checking live price...", api.status)
    api.GC.Sniper.OnForeverFold()
    assert.equal("deals |cfff7cf5a3|r · items 2346", api.status)
  end)

  it("leaves retail's readout as it is", function()
    local api = loadSniper()
    api.GC.Sniper._readout = "deals 0 · items 5 · filtered 5"
    assert.equal("deals 0 · items 5 · filtered 5", api.GC.Sniper._ReadoutLine())
  end)

  -- Owner, WoW: Forever 2026-11-06: "buy at 16s09c or less, AH value 22s99c" after every name
  -- made each row four lines tall. The row names its kind on the chip and nothing after the
  -- name; the price to buy at and the reference stay in the row's tooltip (GC.Sniper._ForeverNote).
  it("names the kind on the chip and adds nothing after the name", function()
    local api = loadSniper()
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local row = fakeRow()
    setRowDeal(row, foreverRow(2589, "commodities"))
    assert.equal("Below vendor", row.tierChip.label)
    assert.equal("", row._nameParts[2])
    local market = foreverRow(2592, "commodities", "market")
    market.refUnit = 100
    setRowDeal(row, market)
    assert.equal("Under market", row.tierChip.label)
    assert.equal("", row._nameParts[2])
  end)

  -- Followed groups on WoW: Forever (Core/ForeverDeals.lua marks the row): the chip says GROUP, the
  -- group's name follows the item's, and the tooltip's sentence is the group's when the group's
  -- price made the row. A row of no group is as it was, and so is retail's.
  it("marks a row of a followed group's item with GROUP and the group's name", function()
    local api = loadSniper()
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local row = fakeRow()
    local plain = foreverRow(2589, "commodities")
    local marked = foreverRow(2592, "commodities", "market")
    marked.capGroup, marked.capFollowed, marked.refSource = "Herbs", true, "group"
    setRowDeal(row, marked)
    assert.equal("GROUP", row.tierChip.label)
    assert.is_truthy(row._nameParts[2]:find("Herbs", 1, true))
    setRowDeal(row, plain)
    assert.equal("Below vendor", row.tierChip.label)
    assert.equal("", row._nameParts[2])
    assert.equal("Listed at or under the deal price of a group you follow (Herbs)", api.GC.Sniper._GroupNote(marked))
    assert.is_nil(api.GC.Sniper._GroupNote(plain))
    marked.refSource = nil -- marked by its scan kind, not priced by the group
    assert.is_nil(api.GC.Sniper._GroupNote(marked))
  end)

  it("keeps the kind on the chip once a live Check says SAFE; a refusal still speaks", function()
    local api = loadSniper()
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    local row = fakeRow()
    verdicts[2589] = { unitPrice = 8, at = 100, buyable = true, status = "SAFE", stressProfit = 31 }
    setRowDeal(row, foreverRow(2589, "commodities"))
    assert.equal("Below vendor", row.tierChip.label)
    verdicts[2592] = { unitPrice = 8, at = 100, buyable = true, status = "SAFE", stressProfit = 100 }
    setRowDeal(row, foreverRow(2592, "commodities", "market"))
    assert.equal("Under market", row.tierChip.label)
    verdicts[2589] = { unitPrice = 8, at = 100, buyable = false, status = "AVOID", reason = "requote_broke_safety" }
    setRowDeal(row, foreverRow(2589, "commodities"))
    assert.equal("AVOID", row.tierChip.label)
    -- An Items-board lot whose Check armed Buy says its kind too, not WATCH.
    verdicts[19019] = { unitPrice = 8, at = 100, buyable = false, unverified = true, status = "WATCH" }
    setRowDeal(row, foreverRow(19019, "items", "market"))
    assert.equal("Under market", row.tierChip.label)
  end)

  -- Discord, 29.12: "anyone else seeing items ... being stuck as things to avoid for some reason?" The row
  -- said AVOID under its name and on its button, and why nowhere.
  it("says why a deal was refused where the board draws no VERDICT column, the word alone where it does", function()
    local api = loadSniper()
    helper.loadModule("Core/SniperDecision.lua", api.GC)
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    verdicts[19019] = { unitPrice = 8, at = 100, buyable = false, status = "AVOID", code = "price_rose", reason = "why" }
    local function drawn(noColumns)
      api.GC.Sniper._noColumns = noColumns
      local row = fakeRow()
      setRowDeal(row, foreverRow(19019, "items", "market"))
      return row
    end
    local retail = drawn({ sells = true })
    assert.equal("AVOID", retail.tierChip.label)
    assert.equal("", retail._nameParts[6])
    local row = drawn({ trend = true, tier = true })
    for i = 4, 6 do
      assert.is_truthy(row._nameParts[i]:find("price went up", 1, true), "part " .. i)
      assert.is_nil(row._nameParts[i]:find("AVOID", 1, true), "part " .. i)
    end
    assert.equal("AVOID", row.buy.label)
    -- A refusal with no short form keeps the word; a deal nothing refused keeps its kind.
    verdicts[19019].code = "invalid_input"
    assert.is_truthy(drawn({ tier = true })._nameParts[6]:find("AVOID", 1, true))
    verdicts[19019] = nil
    assert.is_truthy(drawn({ tier = true }), "a row nothing checked")
  end)

  it("never calls a deal that waits for its market one to avoid", function()
    local api = loadSniper()
    helper.loadModule("Core/SniperDecision.lua", api.GC)
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    verdicts[19019] = { unitPrice = 8, at = 100, buyable = false, status = "AVOID", code = "market_unread", waiting = true }
    api.GC.Sniper._noColumns = { tier = true }
    local row = fakeRow()
    setRowDeal(row, foreverRow(19019, "items", "gearflip"))
    assert.equal("Check", row.buy.label)
    assert.is_truthy(row._nameParts[6]:find("reading its market", 1, true))
  end)

  -- PROFIT stood at what the deal was found at, over the player's minimum, beside "under your minimum
  -- profit". A reagent's cell says what it makes sold at the AH value, and that a refusal measured less.
  it("says what a deal refused for the player's minimum would make, not what it was found at", function()
    local api = loadSniper()
    local GC = api.GC
    for _, m in ipairs({ "DealMath", "Book", "Caps", "SniperDecision", "DealCard" }) do helper.loadModule("Core/" .. m .. ".lua", GC) end
    GC.SniperDecision.SAFE_PURCHASES_ENABLED = true
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local stamp = upvalue(upvalue(upvalue(GC.Sniper.OnItemSearchResults, "finishRequery"), "applyRequeryResult"), "stampVerdict")
    local function profit(d)
      local row, said = fakeRow(), nil
      function row.profitText:SetText(t) said = t end
      setRowDeal(row, d)
      return said
    end
    local herb = { itemID = 2589, forever = "market", ceiling = 80, refUnit = 100, unitPrice = 50, qty = 10, avail = 400,
      capTotal = 500, mv = 100, discount = 0.5, profit = 355, estProfit = 355, depositUnit = 0, exitUnit = 90,
      targetProfit = 450, tier = "WATCH", status = "WATCH", action = "Check", stale = true, board = "commodities" }
    assert.equal("+450c", profit(herb))
    local levels = { { unitPrice = 50, quantity = 10 }, { unitPrice = 56, quantity = 300 }, { unitPrice = 90, quantity = 90 } }
    local function check(minimum)
      local d = GC.SniperDecision.EvaluateCeiling({ ceilingUnit = 55, kind = "market", exitUnit = 100, levels = levels,
        limits = { maxQuantity = 200, budget = 100000 }, depositForQuantity = function() return 0 end, minimumProfit = minimum })
      stamp(herb, { isCommodity = true, decision = d, levels = levels })
      return d
    end
    assert.equal("profit_below_minimum", check(100).reasons[1])
    assert.equal("+22c", profit(herb))                       -- ten at 55c each, not at the AH value of 100c
    assert.is_true(check(20).buyable)
    assert.equal("+450c", profit(herb))                      -- a buy says the AH value, as before its Check

    local green = { itemID = 19019, forever = "vendor", ceiling = 9999, refUnit = 10000, unitPrice = 4000, qty = 1, avail = 2,
      capTotal = 4000, mv = 10000, discount = 0.6, profit = 6000, estProfit = 6000, tier = "WATCH", status = "WATCH",
      action = "Check", stale = true, board = "items" }
    assert.equal("+6000c", profit(green))
    stamp(green, { isCommodity = false, decision = GC.SniperDecision.EvaluateCeilingLot({ ceilingUnit = 9999, kind = "vendor",
      exitUnit = 10000, lots = { { auctionID = 7, buyout = 9700, quantity = 1 } }, minimumProfit = 1000 }) })
    assert.equal("+300c", profit(green))
  end)

  -- Owner, 2026-12-17: "Aboriginal Sash of the Eagle" read 4s a unit and 3s 95c to pay, the browse's
  -- price and the one its Check had found since. Several units keep the cheapest one's price.
  it("says one price for one lot, the one its Check found", function()
    local api = loadSniper()
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    local said = {}
    local row = fakeRow()
    function row.unitText:SetText(t) said.unit = t end
    function row.priceText:SetText(t) said.price = t end
    local money = api.GC.Util.FormatMoney
    local function read(quantity, total)
      verdicts[19019] = { unitPrice = 8, at = 100, unverified = true, status = "WATCH", stressProfit = 5,
        quantity = quantity, entryTotal = total }
      setRowDeal(row, foreverRow(19019, "items", "market"))
      return said.unit, said.price
    end
    assert.same({ money(7), money(7) }, { read(1, 7) })
    assert.same({ money(8), money(17) }, { read(2, 17) })
  end)

  -- A piece goldcap.gg's gear flips buy (Core/ForeverGearFlips.lua): under market, never a vendor's
  -- sure profit, and measured against its usual price, which SELL posts it under.
  it("names a gear flip under market everywhere, and never in a vendor's words", function()
    local api = loadSniper()
    local S = api.GC.Sniper
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    local row = fakeRow()
    verdicts[30001] = { unitPrice = 8, at = 100, buyable = false, unverified = true, status = "WATCH" }
    setRowDeal(row, foreverRow(30001, "items", "gearflip"))
    assert.equal("Under market", row.tierChip.label)
    assert.equal("Under market", S._ForeverLabel("gearflip"))
    local left, right = S._ForeverTipLine({ forever = "gearflip", ceiling = 70, refUnit = 100, estProfit = 15 })
    assert.equal("buy at 70c or less, usual price 100c", left)
    assert.equal("~+15c", right)
    local note = S._ForeverNote("gearflip", 70, 100, 15)
    assert.equal("Buy at or under 70c: goldcap.gg's strategy Blue and purple gear buys this piece under its usual "
      .. "price of 100c, one at a time, and SELL posts it for 24 hours. This buy makes about 15c after the 5% cut "
      .. "and the deposit.", note)
    assert.equal("under its usual price, SELL posts it at 95c. Click Buy to purchase",
      S._ForeverArmText({ forever = "gearflip", exitUnit = 95 }))
    for _, text in ipairs({ left, note, S._ForeverArmText({ forever = "gearflip", exitUnit = 95 }) }) do
      assert.is_nil(text:find("vendor", 1, true), text)
    end
  end)

  it("still says SAFE on a retail row", function()
    local api = loadSniper()
    local setRowDeal = upvalue(api.refreshRows, "setRowDeal")
    local verdicts = upvalue(upvalue(setRowDeal, "verdictFor"), "verdicts")
    local row = fakeRow()
    local retail = foreverRow(2589, "commodities")
    retail.forever, retail.ceiling, retail.refUnit = nil, nil, nil
    verdicts[2589] = { unitPrice = 8, at = 100, buyable = true, status = "SAFE", stressProfit = 20000 }
    setRowDeal(row, retail)
    assert.equal("SAFE +2g", row.tierChip.label)
  end)

  it("writes the whole sentence for each kind", function()
    local api = loadSniper()
    assert.equal("Buy at or under 12c: a vendor pays 13c each. This buy makes 105c.",
      api.GC.Sniper._ForeverNote("vendor", 12, 13, 105))
    assert.is_truthy(api.GC.Sniper._ForeverNote("market", 70, 100, 580):find("Resale speed is unknown", 1, true))
  end)

  it("puts one short line in the row tooltip: the price to buy at left, the profit right", function()
    local api = loadSniper()
    local left, right = api.GC.Sniper._ForeverTipLine({ forever = "vendor", ceiling = 12, refUnit = 13, estProfit = 105 })
    assert.equal("buy at 12c or less, vendor pays 13c", left)
    assert.equal("+105c", right)
    left, right = api.GC.Sniper._ForeverTipLine({ forever = "market", ceiling = 70, refUnit = 100, estProfit = 580 })
    assert.equal("buy at 70c or less, AH value 100c", left)
    assert.equal("~+580c", right)
    assert.is_nil(select(2, api.GC.Sniper._ForeverTipLine({ forever = "market", ceiling = 70, refUnit = 100 })))
    assert.is_nil(api.GC.Sniper._ForeverTipLine({ forever = "vendor" }))
  end)
end)
