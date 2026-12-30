local helper = require("spec.spec_helper")

-- WoW: Forever's BUY in the DEALS list bids at once on a lot a hover has just checked
-- (UI/SniperFrame.lua's GC.Sniper._OneClick, _PlanRowBuy, _RowBuyBid), and only while the lot's
-- search is still the client's last: Forever bids only on a lot its last item search holds, and a
-- bid after other searches went nowhere (25.11.2026). Retail's BUY opens the buy window, as before.
describe("Forever one-click buy from the DEALS list", function()
  local clock, bids, searched, results, limits

  local function upvalue(fn, wanted)
    for i = 1, 200 do
      local name, value = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then return value end
    end
    error("missing upvalue " .. wanted)
  end

  local function setUpvalue(fn, wanted, value)
    for i = 1, 200 do
      local name = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then debug.setupvalue(fn, i, value); return end
    end
    error("missing upvalue " .. wanted)
  end

  local function key(itemID, itemLevel, itemSuffix)
    return { itemID = itemID, itemLevel = itemLevel or 0, itemSuffix = itemSuffix or 0, battlePetSpeciesID = 0 }
  end

  local function loadSniper(forever)
    clock, bids, searched, results = 100, {}, {}, {}
    limits = { budget = 50 * 10000, maxQuantity = 5 }
    _G.GetTime = function() return clock end
    _G.time = function() return 1000 end
    _G.GetMoney = function() return 100 * 10000 end
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    _G.PlaySound = function() end
    _G.SOUNDKIT = { READY_CHECK = 8960, MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.Enum = { ItemClass = { Tradegoods = 7, Consumable = 0, Gem = 3, ItemEnhancement = 8 },
      AuctionHouseSortOrder = { Buyout = 4, Price = 0, Name = 1 } }
    _G.securecallfunction = function(fn, ...) return fn(...) end
    _G.issecure = function() return false end
    -- The client's post-hook, as the engine runs it: after the call, with its arguments.
    _G.hooksecurefunc = function(tbl, name, post)
      local orig = tbl[name]
      tbl[name] = function(...)
        local a, b, c = orig(...)
        post(...)
        return a, b, c
      end
    end
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return true end,
      SendBrowseQuery = function() end,
      RequestMoreBrowseResults = function() end,
      HasFullBrowseResults = function() return true end,
      GetBrowseResults = function() return {} end,
      SearchForItemKeys = function() end,
      MakeItemKey = function(itemID, itemLevel, itemSuffix) return key(itemID, itemLevel, itemSuffix) end,
      GetItemKeyInfo = function() return { isCommodity = false, itemName = "Embossed Plate Armor" } end,
      SendSearchQuery = function(k) searched[#searched + 1] = k end,
      GetNumItemSearchResults = function() return #results end,
      GetItemSearchResultInfo = function(_, i) return results[i] end,
      GetNumCommoditySearchResults = function() return 0 end,
      GetCommoditySearchResultInfo = function() return nil end,
      PlaceBid = function(auctionID, amount) bids[#bids + 1] = { auctionID, amount } end,
    }

    local GC = { db = { commodityByItem = {}, settings = { sniper = { sound = true, showRefused = false,
      board = "items", minimumProfitCopper = 50000, minimumRoi = 0.10, watchDiscount = 0.10,
      suspectDiscount = 0.90, hotDiscount = 0.40, hotProfit = 500000, goodDiscount = 0.25,
      goodProfit = 100000, hotMinSold = 3, goodMinSold = 1, dumpTrendPct = 10, watchPins = {} } } } }
    for _, m in ipairs({ "Core/Book.lua", "Core/SniperDecision.lua", "Core/DealMath.lua", "Core/Trigger.lua",
      "Core/FullScan.lua", "Core/BookPass.lua", "Core/DrillQueue.lua", "Core/KeyPoll.lua", "Core/WatchSet.lua",
      "Core/AutoScan.lua", "Core/BoardRows.lua", "Core/BoardHold.lua", "Core/Caps.lua",
      "Core/PurchaseCall.lua" }) do
      helper.loadModule(m, GC)
    end
    GC.Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 },
      tier = { HOT = { 1, 1, 1 }, GOOD = { 1, 1, 1 }, WATCH = { 1, 1, 1 } },
      color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 },
        fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 },
        gold = { 0.83, 0.64, 0.22 }, watch = { 0.35, 0.72, 0.90 } } }
    GC.Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end,
      TargetIds = function() return {} end }
    GC.Sell = { Refresh = function() end, Reset = function() end, Hide = function() end, Show = function() end }
    GC.Print = function() end
    GC.AuctionHouseTab = { PlayerIsBusy = function() return false end }
    GC.ForeverDeals = { BuyLimits = function() return limits end }
    GC.Acquisitions = { LotItemKey = function(itemID, lot)
      return key(itemID, lot.itemLevel, lot.itemSuffix)
    end }
    if forever then
      helper.loadModule("Core/DeadLots.lua", GC)
      helper.loadModule("Core/ForeverGearLoop.lua", GC)
    end
    helper.loadModule("UI/SniperFrame.lua", GC)
    if forever then
      -- The frame the module listens on: GC.fire(event) is the client's word to it.
      local created, listening = _G.CreateFrame, {}
      _G.CreateFrame = function()
        local f = { RegisterEvent = function(_, event) listening[event] = true end }
        function f:SetScript(_, handler) f.handler = handler end
        GC.fire = function(event) if listening[event] then f.handler(f, event) end end
        return f
      end
      helper.loadModule("UI/SniperFrame_Camelot.lua", GC)
      _G.CreateFrame = created
      -- Core/PurchaseCapture.lua's word on every bid.
      _G.hooksecurefunc(_G.C_AuctionHouse, "PlaceBid", function(auctionID) GC.Sniper._LotBid(auctionID) end)
    end
    return GC
  end

  after_each(function()
    _G.GetTime, _G.time, _G.GetMoney, _G.GetCoinTextureString = nil, os.time, nil, nil
    _G.ITEM_QUALITY_COLORS, _G.Item, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.C_AuctionHouse, _G.Enum, _G.securecallfunction, _G.issecure, _G.hooksecurefunc = nil, nil, nil, nil, nil
  end)

  -- A row of the ITEMS board whose lot a hover has just checked: a lot under the row's ceiling, its
  -- search the client's last, the lot still in its results.
  local LOT = { auctionID = 387541824, buyout = 25900, quantity = 1, itemLevel = 61, itemSuffix = 14333 }
  local function checkedRow(GC, over)
    _G.C_AuctionHouse.SendSearchQuery(key(10383, 61, 14333))
    results = { { auctionID = LOT.auctionID, buyoutAmount = LOT.buyout, quantity = 1 } }
    local candidate = {}
    for k, v in pairs(LOT) do candidate[k] = v end
    local decision = { status = "WATCH", forever = "vendor", ceiling = 30000, candidate = candidate }
    for k, v in pairs(over or {}) do decision[k] = v end
    local deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor" }
    deal.prewarm = { data = { decision = decision, isCommodity = false }, at = clock, seq = GC.Sniper._searchSeq }
    local row = { deal = deal }
    GC.Sniper._lit = { row = row, warm = deal.prewarm, at = clock }
    return row
  end

  it("bids on a lot a hover has just checked, inside the click, and opens the window after the bid", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    assert.is_truthy(GC.Sniper._OneClick(row))
    local shown
    GC.Sniper._ShowRowBid = function(r, _, _, purchaseDeal) shown = { r, purchaseDeal, #bids } end
    assert.is_true(GC.Sniper._RowBuyBid(row))
    assert.same({ { LOT.auctionID, LOT.buyout } }, bids)
    -- The window opened after the bid, on the purchase the bid took.
    assert.equal(row, shown[1])
    assert.equal(1, shown[3])
    assert.equal(LOT.auctionID, shown[2].auctionID)
    assert.equal("buying", row.purchaseStage)
    assert.equal(LOT.auctionID, row.purchaseDeal.auctionID)
    assert.same(key(10383, 61, 14333), row.purchaseDeal.itemKey)
    -- Spent: a second click bids on nothing.
    assert.is_nil(row.deal.prewarm)
    local again, why = GC.Sniper._OneClick(row)
    assert.is_nil(again)
    assert.equal("stage", why)
    assert.is_false(GC.Sniper._RowBuyBid(row))
    assert.equal(1, #bids)
  end)

  it("opens the window instead once another search has gone since, but not for a page", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    _G.C_AuctionHouse.RequestMoreBrowseResults()
    assert.is_truthy(GC.Sniper._OneClick(row))
    _G.C_AuctionHouse.SendSearchQuery(key(9966, 45, 14320))
    local data, why = GC.Sniper._OneClick(row)
    assert.is_nil(data)
    assert.equal("searched since", why)
    assert.is_false(GC.Sniper._RowBuyBid(row))
    assert.equal(0, #bids)
    -- A new browse empties the client's results as well.
    row = checkedRow(GC)
    _G.C_AuctionHouse.SendBrowseQuery({ searchString = "" })
    assert.is_nil(GC.Sniper._OneClick(row))
  end)

  it("opens the window for a check older than a hover's, a lot gone from the results, or the switch off", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    clock = clock + 11
    assert.equal("unchecked", select(2, GC.Sniper._OneClick(row)))

    row = checkedRow(GC)
    results = { { auctionID = 1, buyoutAmount = 1, quantity = 1 } }
    assert.equal("left search", select(2, GC.Sniper._OneClick(row)))

    row = checkedRow(GC)
    GC.db.settings.sniper.oneClickBuy = false
    assert.equal("off", select(2, GC.Sniper._OneClick(row)))
    GC.db.settings.sniper.oneClickBuy = nil
    assert.is_truthy(GC.Sniper._OneClick(row))
  end)

  it("bids only where the window would light a plain Buy", function()
    local GC = loadSniper(true)
    -- Only under a region reference: the window says BUY (unverified).
    local bare = checkedRow(GC)
    bare.deal.prewarm.data.decision.ceiling = nil
    assert.equal("unverified", select(2, GC.Sniper._OneClick(bare)))
    -- Past the per-buy wallet share, past Max units per buy, past the gold in the bags.
    limits.budget = 20000
    assert.equal("wallet", select(2, GC.Sniper._OneClick(checkedRow(GC))))
    limits.budget, limits.maxQuantity = 50 * 10000, 0
    assert.equal("units", select(2, GC.Sniper._OneClick(checkedRow(GC))))
    limits.maxQuantity = 5
    _G.GetMoney = function() return 100 end
    assert.equal("gold", select(2, GC.Sniper._OneClick(checkedRow(GC))))
    _G.GetMoney = function() return 100 * 10000 end
    -- Not a buy at all.
    assert.equal("no lot", select(2, GC.Sniper._OneClick(checkedRow(GC, { status = "AVOID" }))))
    assert.equal(0, #bids)
  end)

  -- It was ten seconds a row wherever on it the pointer was: with the mouse moving down the list AUTO never
  -- had a turn, and no new deal came up (owner, 2026-12-28). Then it was one second from the answer, over
  -- before the pointer reached a row AUTO had checked, and every press waited for a new search (0.69.0).
  -- `age`: the answer's as the pointer comes; `press`: seconds since the DEALS key.
  for _, case in ipairs({
    { what = "while the player reads the row under the pointer and moves to its BUY", held = 4.5 },
    { what = "from when the pointer came onto it, on a row AUTO checked some seconds ago", age = 5, held = 4.5 },
    { what = "for as long as the answer stands while the pointer is on its BUY", onBuy = true, held = 10 },
    { what = "for the time it takes to press again after a press of the DEALS key", press = 0, held = 3 },
  }) do
    it("holds every other search " .. case.what, function()
      local GC = loadSniper(true)
      local row = checkedRow(GC)
      row.buy = { IsShown = function() return true end, IsMouseOver = function() return case.onBuy == true end }
      clock = clock + (case.age or 0)
      assert.is_false(GC.Sniper._HoldsLotSearch())
      setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
      if case.press then
        GC.Sniper._keyAim = { key = 10383, at = clock }
        GC.Sniper._StepTarget = function() return row end
      end
      assert.is_true(GC.Sniper._HoldsLotSearch())
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      clock = clock + case.held
      assert.is_true(GC.Sniper._HoldsLotSearch())
      clock = clock + 0.1
      assert.is_false(GC.Sniper._HoldsLotSearch())
    end)
  end

  it("says how long the pointer on BUY keeps the searches waiting, and nothing elsewhere on the row", function()
    local GC = loadSniper(true)
    local row, onBuy = checkedRow(GC), false
    row.buy = { IsShown = function() return true end, IsMouseOver = function() return onBuy end }
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    assert.is_nil(GC.Sniper._LotHeldFor())
    onBuy = true
    clock = clock + 4
    assert.equal(6, GC.Sniper._LotHeldFor())
    clock = clock + 7
    assert.is_nil(GC.Sniper._LotHeldFor())
  end)

  it("keeps the hold while the pointer moves on to the row's BUY button, which takes the mouse from the row", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    local over = true
    function row:IsVisible() return true end
    function row:IsMouseOver() return over end
    GC.Sniper._warmRow = row                  -- the hover's (GC.Sniper._HoverPrewarm)
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", nil)
    assert.equal(row, GC.Sniper._PointerRow())
    assert.is_true(GC.Sniper._HoldsLotSearch())
    over = false                              -- the pointer has left the row and its button
    assert.is_nil(GC.Sniper._PointerRow())
    assert.is_false(GC.Sniper._HoldsLotSearch())
  end)

  it("warms a hovered lot again when other searches have followed its answer; AUTO's own Checks do not", function()
    local GC = loadSniper(true)
    local maybeStartPrewarm = upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm")
    setUpvalue(maybeStartPrewarm, "ahOpen", true)
    GC.Sniper._named[10383] = { at = clock, entry = { itemID = 10383,
      variants = { { itemLevel = 61, itemSuffix = 14333, battlePetSpeciesID = 0, floor = 25900 } } } }
    local row = checkedRow(GC)
    local before = #searched
    assert.is_falsy((maybeStartPrewarm(row.deal))) -- still the last search: nothing to ask
    _G.C_AuctionHouse.SendSearchQuery(key(9966, 45, 14320))
    assert.is_falsy((maybeStartPrewarm(row.deal, true))) -- AUTO's: a fresh answer stands
    assert.is_true(maybeStartPrewarm(row.deal))       -- the hover's: asked again
    assert.equal(before + 2, #searched)
    assert.same(key(10383, 61, 14333), searched[#searched])
  end)

  -- The kit's button as far as the mark touches it: its two textures, shown or not.
  local function fakeButton()
    local btn = { shown = true }
    function btn:IsShown() return self.shown end
    function btn:IsMouseOver() return self.over == true end
    function btn:CreateTexture()
      local tex = { visible = true }
      for _, m in ipairs({ "SetSize", "SetPoint", "SetTexture", "SetTexCoord" }) do
        tex[m] = function() end
      end
      function tex:SetVertexColor(r, g, b) self.vertex = { r, g, b } end
      function tex:Show() self.visible = true end
      function tex:Hide() self.visible = false end
      return tex
    end
    return btn
  end
  local function marked(btn)
    local mark = btn.oneClickMark
    return mark ~= nil and mark.visible and mark.glyph.visible or false
  end
  -- The kit's real colours: a fake of them once named a field the kit does not have, and the mark
  -- went up white and empty in game (02.12.2026).
  local function withKit(GC)
    helper.loadModule("UI/Kit/Tokens.lua", GC)
    GC.Theme.SetIcon = function(tex, name, color)
      tex.icon = name
      tex:SetVertexColor(color[1], color[2], color[3])
    end
    GC.Theme.Shape = function() return "chip.png" end
  end

  it("marks BUY while one click buys the lot under the pointer, and only then", function()
    local GC = loadSniper(true)
    withKit(GC)
    local row = checkedRow(GC)
    row.buy = fakeButton()
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))                 -- not under the pointer
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    GC.Sniper._PaintOneClickMark()
    assert.is_true(marked(row.buy))
    -- A dark chip with the profit colour's lightning on it, in the kit's own colours.
    local K = GC.Kit.Tokens.color
    assert.same({ K.raised[1], K.raised[2], K.raised[3] }, row.buy.oneClickMark.vertex)
    assert.equal("lightning", row.buy.oneClickMark.glyph.icon)
    assert.same({ K.profit[1], K.profit[2], K.profit[3] }, row.buy.oneClickMark.glyph.vertex)
    _G.C_AuctionHouse.SendSearchQuery(key(9966, 45, 14320)) -- another search: the click opens the window
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))

    row = checkedRow(GC)
    row.buy = fakeButton()
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    GC.Sniper._PaintOneClickMark()
    assert.is_true(marked(row.buy))
    clock = clock + 11                               -- the answer grows old
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
    clock = clock - 11
    GC.Sniper._PaintOneClickMark()
    assert.is_true(marked(row.buy))
    row.purchaseStage = "buying"                     -- a purchase on its way
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
    row.purchaseStage = nil
    GC.db.settings.sniper.oneClickBuy = false        -- the player's switch
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
    GC.db.settings.sniper.oneClickBuy = nil
    row.buy.shown = false                            -- a row with no BUY to press
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
  end)

  it("keeps the mark while the pointer is on BUY itself, and takes it off when the pointer leaves or the row is reused", function()
    local GC = loadSniper(true)
    withKit(GC)
    local row = checkedRow(GC)
    row.buy = fakeButton()
    local over = true
    function row:IsVisible() return true end
    function row:IsMouseOver() return over end
    GC.Sniper._warmRow = row
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", nil) -- BUY took the mouse from the row
    GC.Sniper._PaintOneClickMark()
    assert.is_true(marked(row.buy))
    row.deal = { itemID = 9966, unitPrice = 100 }        -- the pooled row stamped with another deal
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
    row.deal = checkedRow(GC).deal
    GC.Sniper._PaintOneClickMark()
    assert.is_true(marked(row.buy))
    over = false
    GC.Sniper._PaintOneClickMark()
    assert.is_false(marked(row.buy))
  end)

  it("asks for the lot a buy moves under a pointer that has not moved, once, as a hover would", function()
    local GC = loadSniper(true)
    withKit(GC)
    local maybeStartPrewarm = upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm")
    setUpvalue(maybeStartPrewarm, "ahOpen", true)
    for _, id in ipairs({ 10383, 9966 }) do
      GC.Sniper._named[id] = { at = clock, entry = { itemID = id,
        variants = { { itemLevel = 61, itemSuffix = 14333, battlePetSpeciesID = 0, floor = 25900 } } } }
    end
    GC.Sniper._ShowRowBid = function() end
    local row = checkedRow(GC)
    row.buy = fakeButton()
    function row:IsVisible() return true end
    function row:IsMouseOver() return true end
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    GC.Sniper._HoverPrewarm(row)                       -- the pointer came onto the row
    local before = #searched
    GC.Sniper._TickOneClick()
    GC.Sniper._TickOneClick()
    assert.equal(before, #searched)                    -- its answer stands: nothing to ask
    assert.is_true(marked(row.buy))

    -- The buy: the window is on its way, and nothing is asked meanwhile.
    assert.is_true(GC.Sniper._RowBuyBid(row))
    GC.Sniper._TickOneClick()
    assert.equal(before, #searched)
    assert.is_false(marked(row.buy))
    -- The purchase lands (its bookkeeping cleared, as the purchase's own event clears it); the board
    -- moves another item up under the same pointer.
    local pendingAuction = upvalue(GC.Sniper._OneClick, "pendingAuction")
    local activeItemID = upvalue(maybeStartPrewarm, "activeItemID")
    local function landed()
      row.purchaseStage = nil
      for k in pairs(pendingAuction) do pendingAuction[k] = nil end
      for k in pairs(activeItemID) do activeItemID[k] = nil end
      setUpvalue(maybeStartPrewarm, "prewarmAttempt", nil) -- the last ask has had its answer
    end
    landed()
    row.deal = { itemID = 9966, unitPrice = 25900, stale = true, forever = "vendor" }
    GC.Sniper._TickOneClick()
    assert.equal(before + 1, #searched)
    assert.equal(9966, searched[#searched].itemID)
    GC.Sniper._TickOneClick()
    assert.equal(before + 1, #searched)                -- once: the answer is on its way

    -- The same item's next lot after a buy is asked for too.
    landed()
    row.deal = checkedRow(GC).deal
    GC.Sniper._HoverPrewarm(row)                       -- the pointer came onto this item's row
    assert.equal(10383, GC.Sniper._warmItem)
    local asked = #searched
    GC.Sniper._PaintOneClickMark()
    clock = clock + 0.3                                -- the mark has stood there to be seen
    assert.is_true(GC.Sniper._RowBuyBid(row))
    landed()
    row.deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor" }
    GC.Sniper._TickOneClick()
    assert.equal(asked + 1, #searched)
    assert.equal(10383, searched[#searched].itemID)

    -- Switched off: nothing is asked.
    GC.db.settings.sniper.oneClickBuy = false
    GC.Sniper._warmItem = nil
    row.deal = { itemID = 9966, unitPrice = 25900, stale = true, forever = "vendor" }
    asked = #searched
    GC.Sniper._TickOneClick()
    assert.equal(asked, #searched)
  end)

  -- The buy window opened by a click that came before the hover's answer (Discord #bug-reports,
  -- 2026-12-22: "if you do it too fast"). The real onBuyClick and Check, with the window's drawing
  -- left out.
  local function earlyClick(GC, row)
    local clearDeals = upvalue(GC.Sniper.OnAuctionHouseClosed, "clearDeals")
    local createRow = upvalue(upvalue(clearDeals, "refreshRows"), "createRow")
    local onBuyClick = upvalue(upvalue(createRow, "buildRowCell"), "onBuyClick")
    local openDialog = upvalue(onBuyClick, "openDialog")
    local said, label = {}, nil
    local function nothing() end
    for _, name in ipairs({ "hideRequoteBanner", "setDialogHeader", "stampDialogFromDecision" }) do
      setUpvalue(openDialog, name, nothing)
    end
    setUpvalue(openDialog, "setPrimaryLabel", function(text) label = text end)
    setUpvalue(openDialog, "setDialogStatus", function(text) said[#said + 1] = text end)
    GC.Sniper._ApplySavedDetails, GC.Sniper._PaintKeyHint = nothing, nothing
    local d = { shown = false, enabled = false }
    d.Show, d.Hide = function() d.shown = true end, function() d.shown = false end
    d.IsShown, d.IsVisible = function() return d.shown end, function() return d.shown end
    d.primaryBtn = { Disable = function() d.enabled = false end, Enable = function() d.enabled = true end }
    d.cancelBtn = { Enable = nothing, Disable = nothing, SetLabel = nothing }
    setUpvalue(openDialog, "dialog", d)
    onBuyClick(row)
    return d, said, function() return label end
  end

  -- A row the pointer has just come onto: its search is out, its answer is not in.
  local function warmingRow(GC)
    setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
    GC.Sniper._named[10383] = { at = clock, entry = { itemID = 10383,
      variants = { { itemLevel = 61, itemSuffix = 14333, battlePetSpeciesID = 0, floor = 25900 } } } }
    GC.ForeverDeals.CeilingFor = function()
      return { ceilingUnit = 30000, kind = "vendor", exitUnit = 40000, minimumProfit = 20 }
    end
    local row = { deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor" } }
    assert.is_true(GC.Sniper._HoverPrewarm(row))
    assert.equal(1, #searched)
    return row
  end
  local function hoverAnswers(GC)
    results = { { auctionID = LOT.auctionID, buyoutAmount = LOT.buyout, quantity = 1,
      itemKey = key(10383, 61, 14333) } }
    GC.Sniper.OnItemSearchResults(10383, key(10383, 61, 14333))
  end

  it("a click before the hover's answer waits for that answer: no second search, no second Check", function()
    local GC = loadSniper(true)
    local row = warmingRow(GC)
    local d, said, label = earlyClick(GC, row)
    assert.is_true(d.shown)
    assert.equal("requerying", row.purchaseStage)       -- the window waits; it does not ask for a Check
    for _, text in ipairs(said) do
      assert.are_not.equal("waiting for previous search result to settle", text)
    end
    hoverAnswers(GC)
    assert.equal(1, #searched)                          -- the hover's own search answered the window
    assert.equal("ready", row.purchaseStage)
    assert.equal(LOT.auctionID, row.decisionSnapshot.candidate.auctionID)
    assert.equal("Buy", label())
    assert.is_true(d.enabled)
    assert.equal(0, #bids)                              -- the purchase is still the player's own click
  end)

  it("a click over an answer still fresh arms on it, and the search out behind it arms nothing", function()
    local GC = loadSniper(true)
    local row = warmingRow(GC)
    row.deal.prewarm = checkedRow(GC).deal.prewarm
    local sent = #searched
    earlyClick(GC, row)
    assert.equal("ready", row.purchaseStage)
    local armed = row.decisionSnapshot
    hoverAnswers(GC)
    assert.equal(armed, row.decisionSnapshot)
    assert.equal("ready", row.purchaseStage)
    assert.equal(sent, #searched)
  end)

  it("a search out for another version of the item is waited out, never taken for this row's", function()
    local GC = loadSniper(true)
    local row = warmingRow(GC)
    local other = { deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor",
      slot = "10383:14299", keyLevel = 61, keySuffix = 14299 } }
    earlyClick(GC, other)
    assert.equal("check", other.purchaseStage)
    results = { { auctionID = LOT.auctionID, buyoutAmount = LOT.buyout, quantity = 1 } }
    GC.Sniper.OnItemSearchResults(10383, key(10383, 61, 14333))
    assert.is_nil(other.decisionSnapshot)               -- nothing armed on the first version's lots
    assert.equal("requerying", other.purchaseStage)     -- its own search goes once that one is in
    assert.equal(2, #searched)
    assert.equal(14299, searched[2].itemSuffix)
    assert.is_nil(row.purchaseStage)
  end)

  it("retail: a click before the hover's answer waits for that answer too, a commodity's as well", function()
    local GC = loadSniper(false)
    _G.C_AuctionHouse.GetItemKeyInfo = function() return { isCommodity = true, itemName = "Linen Cloth" } end
    setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
    local row = { deal = { itemID = 2589, unitPrice = 100, stale = true, isCommodity = true } }
    assert.is_true(GC.Sniper._HoverPrewarm(row))
    earlyClick(GC, row)
    assert.equal("requerying", row.purchaseStage)
    local answered
    setUpvalue(GC.Sniper.OnCommoditySearchResults, "finishRequery", function(attempt) answered = attempt end)
    GC.Sniper.OnCommoditySearchResults(2589)
    assert.equal(row, answered.row)
    assert.equal(1, #searched)
  end)

  it("a hover's search taken over says nothing about a purchase cancelled since it went out", function()
    for _, forever in ipairs({ true, false }) do
      local GC = loadSniper(forever)
      local row
      if forever then
        row = warmingRow(GC)
      else
        setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
        row = { deal = { itemID = 10383, unitPrice = 25900, stale = true } }
        assert.is_true(GC.Sniper._HoverPrewarm(row))
      end
      local tombstone = { itemID = 2589, cancelRequested = true }
      setUpvalue(GC.Sniper._RetireFencedTombstone, "commodityDraining", tombstone)
      earlyClick(GC, row)
      assert.equal("requerying", row.purchaseStage)
      GC.Sniper.OnItemSearchResults(10383, searched[1])
      assert.equal(tombstone, upvalue(GC.Sniper._RetireFencedTombstone, "commodityDraining"))
    end
  end)

  it("a hover a purchase or the throttle held back is asked for within the mark's own tick", function()
    local GC = loadSniper(true)
    withKit(GC)
    setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
    GC.Sniper._named[10383] = { at = clock, entry = { itemID = 10383,
      variants = { { itemLevel = 61, itemSuffix = 14333, battlePetSpeciesID = 0, floor = 25900 } } } }
    local row = { deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor" },
      buy = fakeButton(), IsVisible = function() return true end }
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    local quiet, ready = true, true
    local isQuiet = GC.Sniper.IsPurchaseQuiet
    GC.Sniper.IsPurchaseQuiet = function() return quiet or isQuiet() end
    _G.C_AuctionHouse.IsThrottledMessageSystemReady = function() return ready end
    assert.is_false(GC.Sniper._HoverPrewarm(row))       -- the last buy is still on its way
    GC.Sniper._TickOneClick()
    assert.equal(0, #searched)
    quiet, ready = false, false                         -- it landed; the throttle is not ready yet
    GC.Sniper._TickOneClick()
    assert.equal(0, #searched)
    ready = true                                        -- and no ready event is due to say so
    GC.Sniper._TickOneClick()
    assert.equal(1, #searched)
    assert.equal(10383, searched[1].itemID)
    GC.Sniper._TickOneClick()
    assert.equal(1, #searched)                          -- once
  end)

  it("a hover held back is forgotten once the pointer has left the row", function()
    local GC = loadSniper(true)
    withKit(GC)
    setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
    GC.Sniper._named[10383] = { at = clock, entry = { itemID = 10383,
      variants = { { itemLevel = 61, itemSuffix = 14333, battlePetSpeciesID = 0, floor = 25900 } } } }
    local row = { deal = { itemID = 10383, unitPrice = 25900, stale = true, forever = "vendor" },
      buy = fakeButton(), IsVisible = function() return true end }
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    local ready = false
    _G.C_AuctionHouse.IsThrottledMessageSystemReady = function() return ready end
    assert.is_false(GC.Sniper._HoverPrewarm(row))
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", nil)
    ready = true
    GC.Sniper._TickOneClick()
    assert.equal(0, #searched)
  end)

  -- Buying from the list with no window (owner, 2026-12-22): the board drawn by the real refreshRows
  -- and setRowDeal on bare rows, the buy window alone replaced.
  describe("with the list left in place", function()
    local GC, store, rows, opened, dlg, status, timers, refresh

    local function widget()
      local w = { shown = true, enabled = true }
      function w:Show() self.shown = true end
      function w:Hide() self.shown = false end
      function w:IsShown() return self.shown end
      function w:IsVisible() return self.shown end
      function w:Enable() self.enabled = true end
      function w:Disable() self.enabled = false end
      function w:IsEnabled() return self.enabled end
      function w:SetLabel(text) self.label = text end
      function w:SetText(text) self.text = text end
      for _, m in ipairs({ "SetTextColor", "SetVariant", "SetColorTexture", "SetVertexColor", "SetAlpha",
          "SetSize", "SetPoint", "SetTexCoord", "Stop" }) do w[m] = function() end end
      function w:SetTexture(t) self.texture = t end
      function w:CreateTexture() return widget() end
      return w
    end

    -- A pooled row at place `i`; `over`: the pointer is somewhere within it.
    local function pooledRow(i)
      local row = widget()
      for _, name in ipairs({ "buy", "tierChip", "icon", "nameText", "discountText", "unitText", "priceText",
          "profitText", "trendText", "sellsText", "highlight", "ring", "rail", "pinBg" }) do row[name] = widget() end
      row.shown, row.entered = false, 0
      function row:IsMouseOver() return self.over == true end
      function row.buy:IsMouseOver() return self.over == true end
      function row:GetTop() return 500 - 32 * (i - 1) end
      function row:GetBottom() return 500 - 32 * i end
      -- What createRow's OnEnter does that matters here: the row is held, and its lot asked for.
      function row:GetScript(name)
        assert(name == "OnEnter")
        return function(on)
          on.entered = on.entered + 1
          setUpvalue(GC.Sniper._PointerRow, "hoveredRow", on)
          GC.Sniper._HoverPrewarm(on)
        end
      end
      return row
    end

    -- A row of the ITEMS board. Every item has its lots under one key, already named.
    local function lead(itemID, unitPrice)
      GC.Sniper._named[itemID] = { at = 100, entry = { itemID = itemID,
        variants = { { itemLevel = 61, itemSuffix = 0, battlePetSpeciesID = 0, floor = unitPrice } } } }
      return { itemID = itemID, board = "items", forever = "vendor", unitPrice = unitPrice, qty = 1, profit = 5000,
        estProfit = 5000, discount = 0.3, stale = true, action = "Check" }
    end

    -- The row's last background Check found a buy: its button reads Buy.
    local function readsBuy(deal)
      local verdictFor = upvalue(GC.Sniper._ReadsBuy, "verdictFor")
      upvalue(verdictFor, "verdicts")[deal.itemID] = { unitPrice = deal.unitPrice, at = clock, status = "WATCH",
        unverified = true, forever = "vendor", stressProfit = 5000 }
      return deal
    end

    -- The client's answer to a search for `itemID`: these lots.
    local function answers(itemID, lots)
      results = {}
      for i, lot in ipairs(lots) do
        results[i] = { auctionID = lot[1], buyoutAmount = lot[2], quantity = 1, itemKey = key(itemID, 61, 0) }
      end
      GC.Sniper.OnItemSearchResults(itemID, key(itemID, 61, 0))
    end

    -- The pointer over a row: on the row itself, or on its BUY button, which takes the mouse from it.
    local function pointAt(row, onBuy)
      for _, r in ipairs(rows) do r.over, r.buy.over = r == row, r == row and onBuy or false end
      if not row then
        setUpvalue(GC.Sniper._PointerRow, "hoveredRow", nil)
        return
      end
      row:GetScript("OnEnter")(row)
      if onBuy then
        setUpvalue(GC.Sniper._PointerRow, "hoveredRow", nil)
        refresh()
      end
    end
    -- The list's BUY button, its OnClick in createRow's own order.
    local function click(row)
      if not row.buy.enabled then return end
      GC.Sniper._keyAim = nil
      if not GC.Sniper._RowBuyBid(row) and not GC.Sniper._RowBuyWaits(row) then GC.Sniper._OpenRow(row) end
    end
    local function lit(row)
      local mark = row.buy.oneClickMark
      return mark ~= nil and mark.shown
    end
    local function tick(seconds)
      clock = clock + (seconds or 0.1)
      GC.Sniper._TickOneClick()
    end
    local function item(row) return row.deal and row.deal.itemID end

    local savedTooltip = _G.GameTooltip
    after_each(function() _G.GameTooltip = savedTooltip end)
    before_each(function()
      GC = loadSniper(true)
      withKit(GC)
      helper.loadModule("Core/Util.lua", GC)
      _G.GameTooltip = { Hide = function() end }
      timers = {}
      _G.C_Timer.After = function(seconds, fn) timers[#timers + 1] = { at = clock + seconds, fn = fn } end
      store, opened, status = {}, {}, nil
      GC.ForeverScan = { Enabled = function() return true end }
      GC.ForeverDeals.Rows = function() return store end
      GC.ForeverDeals.CeilingFor = function()
        return { ceilingUnit = 30000, kind = "vendor", exitUnit = 40000, minimumProfit = 20 }
      end
      GC.ForeverDeals.Drop = function(itemID)
        for i = #store, 1, -1 do if store[i].itemID == itemID then table.remove(store, i) end end
      end
      GC.ForeverDeals.Bought = GC.ForeverDeals.Drop
      GC.Sniper._FitRowHeights, GC.Sniper._UpdateEmptyState = function() end, function() end
      GC.Sniper._SellsCell, GC.Sniper._RowNotes = function() return nil end, function() return "" end
      setUpvalue(upvalue(GC.Sniper._HoverPrewarm, "maybeStartPrewarm"), "ahOpen", true)
      local clearDeals = upvalue(GC.Sniper.OnAuctionHouseClosed, "clearDeals")
      refresh = upvalue(clearDeals, "refreshRows")
      rows = { pooledRow(1), pooledRow(2), pooledRow(3) }
      setUpvalue(refresh, "rows", rows)
      setUpvalue(refresh, "frame", { status = { SetText = function(_, text) status = text end },
        IsVisible = function() return true end, IsShown = function() return true end,
        scroll = { GetTop = function() return 500 end, GetBottom = function() return 100 end } })
      -- What the bought lot is booked as is other specs' (the ledger is not loaded here).
      setUpvalue(GC.Sniper.OnPurchaseCompleted, "purchaseFacts", function() return nil end)
      -- The buy window: which row it opened on, and whether on a bid already made.
      dlg = nil
      setUpvalue(GC.Sniper._RevealBid, "openDialog", function(row, _, bidOn)
        dlg = dlg or { primaryBtn = widget(), cancelBtn = widget(), status = widget(), IsShown = function() return true end,
          IsVisible = function() return true end, Hide = function() end, close = function() end }
        dlg.row = row
        setUpvalue(GC.Sniper._RevealBid, "dialog", dlg)
        opened[#opened + 1] = { item(row), bidOn ~= nil }
        if not bidOn then row.purchaseStage, row.deal.prewarm = "requerying", nil end
      end)
      setUpvalue(GC.Sniper._RevealBid, "setDialogStatus", function(text) if dlg then dlg.said = text end end)
      setUpvalue(GC.Sniper._RevealBid, "refreshQtyRow", nil)
    end)

    -- Two deals, the pointer on the first one's BUY, its lot checked and the mark up.
    local function twoDeals()
      store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
      refresh()
      assert.same({ 10383, 9966 }, { item(rows[1]), item(rows[2]) })
      pointAt(rows[1], true)
      answers(10383, { { 501, 25900 } })
      tick()
      assert.is_true(lit(rows[1]))
    end

    it("buys with no window: the row says so, and the next deal moves up under the pointer and lights", function()
      twoDeals()
      click(rows[1])
      assert.same({ { 501, 25900 } }, bids)
      assert.same({}, opened)
      assert.same({ "...", false, "Buying" }, { rows[1].buy.label, rows[1].buy.enabled, rows[1].tierChip.label })
      assert.equal("placing bid...", status)
      refresh()                                          -- the board goes on rendering under the bid
      assert.same({ 10383, "..." }, { item(rows[1]), rows[1].buy.label })
      tick()
      assert.is_false(lit(rows[1]))
      GC.Sniper.OnPurchaseCompleted(501)
      assert.same({ 9966, "Buy", true }, { item(rows[1]), rows[1].buy.label, rows[1].buy.enabled })
      assert.are_not.equal("Buying", rows[1].tierChip.label)
      tick()
      assert.equal(9966, searched[#searched].itemID)     -- asked for with the pointer at rest
      answers(9966, { { 601, 20000 } })
      tick()
      assert.is_true(lit(rows[1]))
      tick(0.25)
      click(rows[1])
      assert.same({ { 501, 25900 }, { 601, 20000 } }, bids)
      assert.same({}, opened)
    end)

    it("opens the window on the bid when the auction house answers with an error, or not at all", function()
      twoDeals()
      click(rows[1])
      GC.Sniper.OnAuctionHouseError(0)
      assert.same({ { 10383, true } }, opened)
      assert.equal("buying", rows[1].purchaseStage)
      assert.is_nil(GC.Sniper._ListBid())
      assert.equal("Buy", rows[1].buy.label)
      -- The window has the purchase now: nothing opens a second one when the time runs out.
      clock = clock + 9
      for _, t in ipairs(timers) do if t.at <= clock then t.fn() end end
      assert.equal(1, #opened)
    end)

    it("opens the window on a bid nothing has answered in eight seconds, and says so", function()
      twoDeals()
      click(rows[1])
      clock = clock + 9
      for _, t in ipairs(timers) do if t.at <= clock then t.fn() end end
      assert.same({ { 10383, true } }, opened)
      assert.equal("no purchase confirmation received. Cancel and retry", dlg.said)
    end)

    it("an early press waits in the row, and the next one buys", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      pointAt(rows[1], true)
      click(rows[1])
      assert.same({ {}, {} }, { opened, bids })
      assert.same({ "...", true }, { rows[1].buy.label, rows[1].buy.enabled })
      click(rows[1])                                     -- pressing on changes nothing
      assert.same({ {}, {}, 1 }, { opened, bids, #searched })
      answers(10383, { { 501, 25900 } })
      tick()
      assert.equal("Buy", rows[1].buy.label)
      assert.is_true(lit(rows[1]))
      assert.equal(0, #bids)                             -- the wait itself never buys
      click(rows[1])
      assert.same({ { 501, 25900 } }, bids)
      assert.same({}, opened)
    end)

    it("an early press opens the window once the answer is no plain Buy, before the row can leave", function()
      for _, case in ipairs({ { {} }, { { { 501, 31000 } } } }) do -- gone; up past the row's ceiling
        opened = {}
        store = { readsBuy(lead(10383, 25900)) }
        rows[1].purchaseStage = nil
        dlg = nil
        setUpvalue(GC.Sniper._RevealBid, "dialog", nil)
        GC.Sniper._warmItem = nil
        refresh()
        pointAt(rows[1], true)
        click(rows[1])
        assert.same({}, opened)
        answers(10383, case[1])
        assert.same({ { 10383, false } }, opened)
        assert.is_nil(GC.Sniper._rowWait)
      end
      assert.equal(0, #bids)
    end)

    it("an early press no answer comes to opens the window after eight seconds", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      pointAt(rows[1], true)
      click(rows[1])
      tick(7)
      assert.same({}, opened)
      tick(1.1)
      assert.same({ { 10383, false } }, opened)
    end)

    it("a row whose button does not read Buy opens the window, and so does the switch off", function()
      store = { lead(10383, 25900) }
      refresh()
      assert.equal("Check", rows[1].buy.label)
      pointAt(rows[1], true)
      click(rows[1])
      assert.same({ { 10383, false } }, opened)
      rows[1].purchaseStage = nil
      setUpvalue(GC.Sniper._RevealBid, "dialog", nil)
      readsBuy(store[1])
      GC.db.settings.sniper.oneClickBuy = false
      click(rows[1])
      assert.equal(2, #opened)
    end)

    it("a waiting press is let go once the pointer leaves, and the button says Buy again", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      pointAt(rows[1], true)
      click(rows[1])
      assert.equal("...", rows[1].buy.label)
      pointAt(nil)
      tick()
      assert.equal("Buy", rows[1].buy.label)
      answers(10383, {})
      assert.same({}, opened)
    end)

    it("waits on a BUY the list was scrolled to under a resting pointer, right after the key too", function()
      store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
      refresh()
      GC.Sniper.StepKey()                                -- the key is on the top deal
      rows[2].over = true                                -- no OnEnter: the button came to the pointer
      GC.Sniper._warmRow = nil
      click(rows[2])
      assert.same({ "Buy", "..." }, { rows[1].buy.label, rows[2].buy.label })
      tick()
      assert.equal("...", rows[2].buy.label)
      answers(10383, { { 501, 25900 } })                 -- the key's own search comes back first
      tick()
      answers(9966, { { 601, 20000 } })
      tick()
      assert.is_true(lit(rows[2]))
      assert.same({}, opened)
      assert.equal(0, #bids)
    end)

    it("the next deal can be pressed while a buy is still on its way", function()
      twoDeals()
      click(rows[1])
      pointAt(rows[2], true)
      click(rows[2])
      assert.equal("...", rows[2].buy.label)
      assert.same({}, opened)
      GC.Sniper.OnPurchaseCompleted(501)
      -- Its row stays where the pointer is, though nothing is left to draw above it.
      assert.is_nil(item(rows[1]))
      assert.same({ 9966, "..." }, { item(rows[2]), rows[2].buy.label })
      tick()
      answers(9966, { { 601, 20000 } })
      tick()
      assert.is_true(lit(rows[2]))
      click(rows[2])
      assert.same({ 601, 20000 }, bids[2])
      assert.same({}, opened)
    end)

    it("keeps the row under a pointer on its BUY in place while its deal is on the board", function()
      twoDeals()
      store = { readsBuy(lead(7777, 1000)), store[1], store[2] }
      store[1].profit, store[1].estProfit = 900000, 900000
      refresh()
      assert.equal(10383, item(rows[1]))
      assert.is_true(lit(rows[1]))
      pointAt(nil)
      refresh()
      assert.equal(7777, item(rows[1]))
    end)

    it("keeps the answer through a rebuild of the board, and asks again at another price", function()
      twoDeals()
      local sent = #searched
      store = { readsBuy(lead(10383, 25900)), store[2] }
      refresh()
      tick()
      assert.equal(store[1], rows[1].deal)
      assert.is_true(lit(rows[1]))
      assert.equal(sent, #searched)
      store = { readsBuy(lead(10383, 24000)), store[2] }
      refresh()
      tick()
      assert.is_false(lit(rows[1]))
      assert.equal(sent + 1, #searched)
    end)

    it("an answer that lands after a rebuild is the new row's too", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      pointAt(rows[1], true)
      click(rows[1])
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      assert.equal("...", rows[1].buy.label)
      answers(10383, { { 501, 25900 } })
      tick()
      assert.is_true(lit(rows[1]))
      assert.equal(1, #searched)
    end)

    it("takes the item's next lot from the list the client reads again after a buy, and never the lot just bought", function()
      twoDeals()
      GC.ForeverDeals.Bought = function() end            -- the row found more than one
      click(rows[1])
      GC.Sniper.OnPurchaseCompleted(501)
      local sent = #searched
      answers(10383, { { 501, 25900 }, { 502, 26000 } }) -- the bought lot still listed
      assert.is_true(lit(rows[1]))
      assert.equal("2g60s", rows[1].priceText.text)     -- what the press will pay
      tick(0.25)
      click(rows[1])
      assert.same({ 502, 26000 }, bids[2])
      assert.is_true(#searched <= sent + 1)
    end)

    it("a second click right behind a buy never takes the next lot, however soon its price comes up", function()
      twoDeals()
      GC.ForeverDeals.Bought = function() end            -- the row found more than one
      click(rows[1])
      GC.Sniper.OnPurchaseCompleted(501)
      answers(10383, { { 502, 29900 } })
      click(rows[1])                                     -- before the mark is drawn: it comes up now
      assert.equal(1, #bids)
      assert.is_true(lit(rows[1]))
      tick(0.1)
      click(rows[1])                                     -- as the mark comes up
      assert.equal(1, #bids)
      tick(0.15)
      click(rows[1])
      assert.same({ 502, 29900 }, bids[2])
      assert.same({}, opened)
    end)

    it("asks for the next deal as the buy lands, ahead of anybody else's turn", function()
      twoDeals()
      click(rows[1])
      local sent = #searched
      GC.Sniper.OnPurchaseCompleted(501)
      assert.equal(sent + 1, #searched)                  -- no tick in between
      assert.equal(9966, searched[#searched].itemID)
      answers(9966, { { 601, 20000 } })
      assert.is_true(lit(rows[1]))                       -- and the mark comes up with the answer
    end)

    -- The auction house busy or free: a turn, as the client gives them.
    local function busy(on) _G.C_AuctionHouse.IsThrottledMessageSystemReady = function() return not on end end

    it("keeps the next turn for the deal under the pointer: nobody sends ahead of it as the auction house comes free", function()
      twoDeals()
      local other = readsBuy(lead(7777, 9000))
      click(rows[1])
      busy(true)
      GC.Sniper.OnPurchaseCompleted(501)
      local sent = #searched
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      busy(false)                                        -- free, and AUTO looks before the ready event
      assert.is_false(GC.Sniper._CheckNow(other))
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      assert.equal(sent, #searched)
      GC.Sniper._GearWindowPage = function() error("a page went ahead of the player's deal") end
      GC.Sniper.OnThrottleReady()
      assert.equal(sent + 1, #searched)
      assert.equal(9966, searched[#searched].itemID)
      GC.Sniper._GearWindowPage = function() return false end
      answers(9966, { { 601, 20000 } })
      assert.is_true(lit(rows[1]))
      pointAt(nil)                                       -- the pointer gone, AUTO has its turns again
      assert.is_false(GC.Sniper.IsPurchaseQuiet())
      assert.is_true(GC.Sniper._CheckNow(other))
    end)

    -- The client's words around a bid, as recorded 2026-12-22: the bid is answered, and in the same
    -- frame the client holds back a message of its own.
    local MESSAGE = "AUCTION_HOUSE_THROTTLED_MESSAGE_"
    local function bidAnswered()
      GC.fire(MESSAGE .. "RESPONSE_RECEIVED")
      GC.fire(MESSAGE .. "QUEUED")
    end
    -- What Core/Init.lua does with a drop, and the module's own frame.
    local function dropped()
      GC.Sniper.OnThrottledMessageDropped()
      GC.fire(MESSAGE .. "DROPPED")
    end

    for _, buyFirst in ipairs({ true, false }) do
      it("asks for the next deal in place of the message the client holds back after a buy, the buy done "
          .. (buyFirst and "before" or "after") .. " the bid is answered", function()
        twoDeals()
        click(rows[1])
        busy(true)
        local sent = #searched
        if buyFirst then GC.Sniper.OnPurchaseCompleted(501) else bidAnswered() end
        assert.equal(sent, #searched)                    -- nothing held yet; or the buy still on its way
        if buyFirst then bidAnswered() else GC.Sniper.OnPurchaseCompleted(501) end
        assert.equal(sent + 1, #searched)
        assert.equal(9966, searched[#searched].itemID)
        dropped()                                        -- the client's own, pushed out
        GC.fire(MESSAGE .. "QUEUED")
        tick()
        assert.equal(sent + 1, #searched)
        GC.fire(MESSAGE .. "SENT")
        answers(9966, { { 601, 20000 } })
        assert.is_true(lit(rows[1]))
        GC.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
        assert.equal(sent + 1, #searched)
      end)
    end

    it("asks again in its turn when it was the search that was thrown away", function()
      twoDeals()
      click(rows[1])
      busy(true)
      GC.Sniper.OnPurchaseCompleted(501)
      bidAnswered()
      dropped()
      GC.fire(MESSAGE .. "SENT")                         -- the client's message went after all
      local sent = #searched
      busy(false)
      GC.Sniper.OnThrottleReady()
      GC.fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
      assert.equal(sent + 1, #searched)
      assert.equal(9966, searched[#searched].itemID)
      answers(9966, { { 601, 20000 } })
      assert.is_true(lit(rows[1]))
    end)

    it("sends nothing ahead of a message that is not the client's own after a bid", function()
      twoDeals()
      tick(11)
      busy(true)
      local sent = #searched
      pointAt(rows[2], true)
      bidAnswered()                                      -- no bid was made
      tick()
      assert.equal(sent, #searched)
      pointAt(rows[1], true)
      busy(false)
      GC.Sniper.OnThrottleReady()
      answers(10383, { { 501, 25900 } })
      tick()
      click(rows[1])
      assert.equal(1, #bids)
      busy(true)
      sent = #searched
      GC.fire(MESSAGE .. "RESPONSE_RECEIVED")            -- an older message's answer
      clock = clock + 0.3
      GC.fire(MESSAGE .. "QUEUED")                       -- held in another frame: whose, nothing says
      GC.Sniper.OnPurchaseCompleted(501)
      tick()
      assert.equal(sent, #searched)
      -- And AUTO never goes ahead of the client's message.
      GC.Sniper._refreshHeld = true
      pointAt(nil)
      assert.is_false(GC.Sniper._CheckNow(readsBuy(lead(7777, 9000))))
      assert.equal(sent, #searched)
    end)

    it("lets the others by when the auction house is free and the row has nothing it can send", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      busy(true)
      pointAt(rows[1], true)
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      busy(false)
      local info = _G.C_AuctionHouse.GetItemKeyInfo
      _G.C_AuctionHouse.GetItemKeyInfo = function() return nil end -- the client does not know the item yet
      tick()
      assert.is_false(GC.Sniper.IsPurchaseQuiet())
      _G.C_AuctionHouse.GetItemKeyInfo = info
      assert.is_true(GC.Sniper._CheckNow(readsBuy(lead(7777, 9000))))
    end)

    it("puts the next deal in line as an answer takes a row off the board", function()
      twoDeals()
      tick(11)                                           -- the answer is old
      pointAt(rows[1], true)
      busy(true)
      local sent = #searched
      answers(10383, {})                                 -- gone, and with it the row
      if item(rows[1]) == 9966 then
        assert.is_true(GC.Sniper.IsPurchaseQuiet())
        busy(false)
        GC.Sniper.OnThrottleReady()
        assert.equal(sent + 1, #searched)
        assert.equal(9966, searched[#searched].itemID)
      else
        error("the row did not leave the board: " .. tostring(item(rows[1])))
      end
    end)

    it("never lights for the lot just bought, whichever list still holds it", function()
      twoDeals()
      GC.ForeverDeals.Bought = function() end            -- the row found more than one
      click(rows[1])
      GC.Sniper.OnPurchaseCompleted(501)
      answers(10383, { { 501, 25900 } })                 -- the old list, ahead of the search's answer
      tick(0.25)
      if item(rows[1]) == 10383 then assert.is_false(lit(rows[1])) end
      click(rows[1])
      assert.equal(1, #bids)
    end)

    it("holds every other search while the row's own is out, and no longer", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      assert.is_false(GC.Sniper.IsPurchaseQuiet())
      pointAt(rows[1], true)
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      answers(10383, {})                                 -- gone: nothing to hold the search for
      assert.is_false(GC.Sniper.IsPurchaseQuiet())
      GC.db.settings.sniper.oneClickBuy = false
      store = { readsBuy(lead(9966, 20000)) }
      pointAt(nil)
      refresh()
      pointAt(rows[1], true)
      assert.is_false(GC.Sniper.IsPurchaseQuiet())
    end)

    it("lets AUTO search under a pointer resting on a row, and asks for the lot again as it comes onto BUY", function()
      twoDeals()
      pointAt(rows[1])
      assert.is_true(GC.Sniper._HoldsLotSearch())
      tick(4.6)
      assert.is_false(GC.Sniper._HoldsLotSearch())
      _G.C_AuctionHouse.SendSearchQuery(key(7777, 45, 0)) -- AUTO's own
      local sent = #searched
      tick() tick()
      assert.equal(sent, #searched)                       -- a row being read is not asked about over and over
      assert.is_false(lit(rows[1]))
      pointAt(rows[1], true)
      tick()
      assert.equal(sent + 1, #searched)
      assert.is_true(GC.Sniper._HoldsLotSearch())         -- its search out, and then its answer
      answers(10383, { { 501, 25900 } })
      tick()
      assert.is_true(lit(rows[1]))
      assert.is_true(GC.Sniper._HoldsLotSearch())
    end)

    -- The pointer goes from row to row and nothing is bought. Each row had a wait of its own, and its own search
    -- besides, sent as AUTO's turn came: a pointer quicker than the answers left AUTO next to nothing.
    describe("with the pointer going from row to row", function()
      local LOTS = { [10383] = { 501, 25900 }, [9966] = { 601, 20000 } }
      local auto, out, seen
      before_each(function()
        auto = "WAITING"
        upvalue(GC.Sniper._RowsMayHold, "autoScan").State = function() return auto end
        twoDeals()
        tick(11)                                          -- neither is checked any more
        out, seen = {}, #searched
      end)
      -- A tenth of a second, and the answers to the searches of half a second before.
      local function pass()
        for i = seen + 1, #searched do out[#out + 1] = { itemID = searched[i].itemID, at = clock } end
        seen = #searched
        tick()
        while out[1] and clock - out[1].at >= 0.49 do
          local itemID = table.remove(out, 1).itemID
          if LOTS[itemID] then answers(itemID, { LOTS[itemID] }) end
        end
      end
      -- To the other row every `each` seconds, until the rows let go of the slot: after how long, and on which.
      local function readOn(each)
        local began, at = clock, 1
        while clock - began < 10 do
          at = 3 - at
          pointAt(rows[at])
          local came = clock
          while clock - came < each - 0.01 do
            if not GC.Sniper._HoldsLotSearch() then return clock - began, rows[at] end
            pass()
          end
        end
      end

      for what, each in pairs({ ["reading each"] = 2, ["quicker than the answers"] = 0.4 }) do
        it("gives AUTO a turn after four and a half seconds of it, " .. what, function()
          local kept = readOn(each)
          -- An answer already on its way is waited for.
          assert.is_true(kept >= 4.4 and kept <= 5.1, tostring(kept))
          -- Three seconds of its own, whatever row the pointer comes to: no search of the row's takes them.
          _G.C_AuctionHouse.SendSearchQuery(key(7777, 45, 0)) -- AUTO's own
          local sent = #searched
          for i = 1, 7 do
            pointAt(rows[i % 2 + 1])
            for _ = 1, 4 do
              assert.is_false(GC.Sniper._HoldsLotSearch() and #out == 0)
              pass()
            end
          end
          assert.equal(sent, #searched)
          -- Then the lot of the row under the pointer is asked for, and the rows' time begins again.
          for _ = 1, 3 do pass() end
          assert.same({ sent + 1, item(rows[2]) }, { #searched, searched[#searched].itemID })
          assert.is_true(GC.Sniper._HoldsLotSearch())
        end)
      end

      it("gives no turn with AUTO off, there being nobody to take it", function()
        auto = "OFF"
        assert.is_nil(readOn(2))
      end)

      it("asks at once, AUTO's turn or not, as the pointer comes onto a BUY", function()
        local _, row = readOn(2)
        local sent = #searched
        tick()
        assert.equal(sent, #searched)
        _G.C_AuctionHouse.SendSearchQuery(key(7777, 45, 0)) -- AUTO's own
        pointAt(row, true)
        tick()
        assert.same({ sent + 2, item(row) }, { #searched, searched[#searched].itemID })
        assert.is_true(GC.Sniper._HoldsLotSearch())
      end)

      it("asks for the next deal's lot at once after a buy, AUTO's turn or not", function()
        local _, row = readOn(2)                          -- AUTO's turn, and the answer in hand still good
        local bought = item(row)
        pointAt(row, true)
        tick()
        assert.is_true(lit(row))
        click(row)
        assert.same({ LOTS[bought] }, bids)
        GC.Sniper.OnPurchaseCompleted(LOTS[bought][1])
        local nextRow = item(rows[1]) == bought and rows[2] or rows[1]
        pointAt(nextRow)
        tick()
        assert.equal(item(nextRow), searched[#searched].itemID)
        assert.is_true(GC.Sniper._HoldsLotSearch())
      end)
    end)

    it("waits at once on the row the pointer comes to from a BUY, with the next deal to buy", function()
      twoDeals()
      tick(2)
      assert.is_true(GC.Sniper._HoldsLotSearch())
      pointAt(rows[2])
      answers(9966, { { 601, 20000 } })
      assert.is_true(GC.Sniper._HoldsLotSearch())
    end)

    it("waits anew for a pointer that has left the list and come back to the same row", function()
      twoDeals()
      pointAt(rows[1])
      assert.is_true(GC.Sniper._HoldsLotSearch())
      tick(4.6)
      assert.is_false(GC.Sniper._HoldsLotSearch())
      pointAt(nil)
      tick(3)
      assert.is_false(GC.Sniper._HoldsLotSearch())
      pointAt(rows[1])
      assert.is_true(GC.Sniper._HoldsLotSearch())
    end)

    -- 0.69.0 kept every refused row in its place, pale, for 5 to 30 s, the one under the pointer too: the click
    -- already on its way opened the buy window on a lot that was gone.
    it("has the next deal under the click when the one being read is found gone", function()
      twoDeals()
      tick(11)                                            -- the answer is old: the pointer asks again
      pointAt(rows[1])
      answers(10383, {})
      assert.equal(10383, item(rows[1]))                  -- the row under the pointer never changes by itself
      pointAt(rows[1], true)
      assert.equal(9966, item(rows[1]))
      click(rows[1])
      assert.same({ {}, {} }, { bids, opened })           -- and that click buys nothing the player has not seen
    end)

    it("keeps a deal AUTO finds gone elsewhere on the list in its place", function()
      twoDeals()
      tick(11)
      pointAt(rows[2])
      answers(9966, { { 601, 20000 } })
      assert.is_false(GC.Sniper._CheckNow(rows[1].deal))  -- AUTO's own Check waits, and then goes
      tick(4.6)
      assert.is_true(GC.Sniper._CheckNow(rows[1].deal))
      answers(10383, {})
      assert.same({ 10383, 9966 }, { item(rows[1]), item(rows[2]) })
      assert.is_truthy(GC.Sniper._Leaving(rows[1].deal))
    end)

    it("asks for a lot whose answer grew old while its row was read, as the pointer comes onto BUY", function()
      twoDeals()
      pointAt(rows[1])
      tick(11)
      local sent = #searched
      tick()
      assert.equal(sent, #searched)
      pointAt(rows[1], true)
      tick()
      assert.equal(sent + 1, #searched)
    end)

    it("asks again under a resting pointer when another search has made the answer old, three times at most", function()
      twoDeals()
      local other = function() _G.C_AuctionHouse.SendSearchQuery(key(7777, 45, 0)) end
      for i = 1, 5 do
        other()
        local sent = #searched
        tick()
        if i <= 3 then
          assert.equal(sent + 1, #searched)
          assert.equal(10383, searched[#searched].itemID)
          answers(10383, { { 501, 25900 } })
          assert.is_true(lit(rows[1]))
        else
          assert.equal(sent, #searched)
          assert.is_false(lit(rows[1]))
        end
      end
      -- An answer that has simply grown old is left alone.
      pointAt(rows[2], true)
      answers(9966, { { 601, 20000 } })
      local sent = #searched
      tick(11)
      tick()
      assert.equal(sent, #searched)
    end)

    it("counts those three for each row on its own", function()
      twoDeals()
      for _, case in ipairs({ { rows[1], 10383, { 501, 25900 } }, { rows[2], 9966, { 601, 20000 } } }) do
        pointAt(case[1])
        answers(case[2], { case[3] })
        for _ = 1, 3 do
          _G.C_AuctionHouse.SendSearchQuery(key(7777, 45, 0)) -- AUTO's own
          local sent = #searched
          tick()
          assert.same({ sent + 1, case[2] }, { #searched, searched[#searched].itemID })
          answers(case[2], { case[3] })
        end
      end
    end)

    it("a click on an answer AUTO has brought shows the mark first, and the next one buys", function()
      store = { readsBuy(lead(10383, 25900)) }
      refresh()
      answers(10383, {})
      results = { { auctionID = 501, buyoutAmount = 25900, quantity = 1, itemKey = key(10383, 61, 0) } }
      store[1].prewarm = { at = clock, seq = GC.Sniper._searchSeq, data = { isCommodity = false, decision = {
        status = "WATCH", forever = "vendor", ceiling = 30000,
        candidate = { auctionID = 501, buyout = 25900, quantity = 1, itemLevel = 61, itemSuffix = 0 } } } }
      rows[1].over = true                                -- straight onto its BUY, no row entered
      click(rows[1])
      assert.same({ {}, {}, true }, { bids, opened, lit(rows[1]) })
      click(rows[1])
      assert.same({ { 501, 25900 } }, bids)
    end)

    it("a bid with no answer while the player is on another tab is let go of, with no window over that tab", function()
      twoDeals()
      click(rows[1])
      setUpvalue(GC.Sniper._RevealBid, "view", "sell")
      GC.Sniper.OnAuctionHouseError(0)
      setUpvalue(GC.Sniper._RevealBid, "view", "deals")
      assert.same({}, opened)
      assert.is_nil(rows[1].purchaseStage)
      assert.is_false(GC.Sniper.BidOut())
      assert.same({ 10383, "Buy", true }, { item(rows[1]), rows[1].buy.label, rows[1].buy.enabled })
    end)

    it("buying back to back for longer than a quiet zone lasts never lets go of the bid just made", function()
      twoDeals()
      GC.Sniper.IsPurchaseQuiet()
      GC.Sniper._quietSince = clock - 31                 -- the first buy's clock, never stopped between them
      click(rows[1])
      assert.is_true(GC.Sniper.IsPurchaseQuiet())
      assert.equal("buying", rows[1].purchaseStage)
      assert.is_truthy(GC.Sniper._ListBid())
    end)

    describe("by the DEALS key", function()
      it("starts the mark's half second again on a deal it has to scroll to", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        GC.Sniper.StepKey()
        answers(10383, { { 501, 25900 } })
        tick()
        tick(1)
        assert.is_true(lit(rows[1]))
        local seen = false
        GC.Sniper._RowOnScreen = function() return seen end
        GC.Sniper._pick = { key = 10383, slot = 1 }
        GC.Sniper._ScrollToRow = function() seen = true end
        assert.equal("wait", GC.Sniper.StepKey())
        clock = clock + 0.02
        assert.equal("wait", GC.Sniper.StepKey())
        assert.equal(0, #bids)
        clock = clock + 0.5
        assert.equal("bid", GC.Sniper.StepKey())
      end)

      it("asks for the top deal, buys it once the mark has stood half a second, and goes on down", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        assert.equal("wait", GC.Sniper.StepKey())
        assert.equal("...", rows[1].buy.label)
        answers(10383, { { 501, 25900 } })
        tick()
        assert.is_true(lit(rows[1]))
        assert.equal("wait", GC.Sniper.StepKey())        -- lit this moment: nobody has read it yet
        assert.equal(0, #bids)
        tick(0.5)
        assert.equal("bid", GC.Sniper.StepKey())
        assert.same({ { 501, 25900 } }, bids)
        assert.is_nil(GC.Sniper.StepKey())               -- a bid out: the press does nothing
        assert.equal(1, #bids)
        GC.Sniper.OnPurchaseCompleted(501)
        assert.equal(9966, item(rows[1]))
        tick()
        answers(9966, { { 601, 20000 } })                -- the next one was asked for by itself
        tick()
        assert.is_true(lit(rows[1]))
        tick(0.5)
        assert.equal("bid", GC.Sniper.StepKey())
        assert.same({ 601, 20000 }, bids[2])
        assert.same({}, opened)
      end)

      it("lets AUTO search three seconds after the last press, and the list go after ten", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        GC.Sniper.StepKey()
        answers(10383, { { 501, 25900 } })
        tick()
        assert.is_true(GC.Sniper._HoldsLotSearch())
        tick(3)
        assert.is_false(GC.Sniper._HoldsLotSearch())
        assert.equal(rows[1], GC.Sniper._AimRow())
        tick(7)
        assert.is_false(lit(rows[1]))
        assert.is_nil(GC.Sniper._AimRow())
      end)

      it("buys the row under a resting cursor, which then comes onto the next deal", function()
        store = { readsBuy(lead(9966, 20000)), readsBuy(lead(10383, 25900)), readsBuy(lead(8888, 21000)) }
        refresh()
        local under, itemID = rows[2], item(rows[2])
        pointAt(under)
        answers(itemID, { { 501, 20000 } })
        tick()
        tick(0.5)
        assert.equal("bid", GC.Sniper.StepKey())
        assert.equal("Buying", under.tierChip.label)
        GC.Sniper.OnPurchaseCompleted(501)
        assert.are_not.equal(itemID, item(under))
        assert.are_not.equal("Buying", under.tierChip.label)
        assert.equal(2, under.entered)                   -- the cursor came onto the deal drawn there now
        assert.equal(under, GC.Sniper._AimRow())
      end)

      it("buys nothing past the player's limits: the window opens to say so", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        limits.budget = 100
        assert.equal("wait", GC.Sniper.StepKey())
        answers(10383, { { 501, 25900 } })
        assert.same({ { 10383, false } }, opened)
        assert.equal(0, #bids)
      end)

      it("opens the window as before with the switch off, or on a row not checked yet", function()
        store = { lead(10383, 25900) }
        refresh()
        assert.equal("open", GC.Sniper.StepKey())
        rows[1].purchaseStage, dlg = nil, nil
        setUpvalue(GC.Sniper._RevealBid, "dialog", nil)
        readsBuy(store[1])
        GC.db.settings.sniper.oneClickBuy = false
        assert.equal("open", GC.Sniper.StepKey())
        assert.equal(2, #opened)
        assert.equal(0, #bids)
      end)
    end)

    -- Owner, 2026-12-27: with BUY in the list buying at once the buy window no longer came up, and the
    -- wheel bought over that window alone. Then: not over one small button either, but anywhere on the tab,
    -- with a button that says whether the wheel buys or scrolls.
    describe("by the mouse wheel", function()
      local scrolled, frame
      local function turn() return GC.Sniper._BoardWheel(-1) end
      before_each(function()
        GC.db.settings.sniper.wheelBuy = true
        scrolled = 0
        GC.Sniper._ScrollBoard = function(delta) scrolled = scrolled + delta end
        setUpvalue(GC.Sniper._WheelOffered, "ahOpen", true)
        frame = upvalue(GC.Sniper._PaintWheel, "frame")
        frame.wheelBtn, frame.wheelAim, frame.toolbarDivider = widget(), widget(), widget()
        frame.wheelBtn.shown, frame.wheelAim.shown = false, false
        for _, w in ipairs({ frame.wheelBtn, frame.wheelAim, frame.toolbarDivider }) do
          w.ClearAllPoints = function() end
          w.SetPoint = function(self, _, to) self.at = to end
          w.SetVariant = function(self, v) self.variant = v end
        end
        frame.EnableMouseWheel = function(self, on) self.takesWheel = on end
      end)

      -- Its button pressed, as the player presses it.
      local function light()
        GC.Sniper._PaintWheel()
        GC.Sniper._ToggleWheel()
        assert.is_true(GC.Sniper._WheelBuys())
      end

      it("scrolls the list until its button is pressed, and again once it is pressed off", function()
        twoDeals()
        tick(1)
        assert.is_true(frame.wheelBtn.shown)
        assert.equal("scroll", turn())
        assert.same({ -1, {} }, { scrolled, bids })
        light()
        assert.same({ "active", true }, { frame.wheelBtn.variant, frame.takesWheel })
        GC.Sniper._ToggleWheel()
        assert.same({ "ghost", false }, { frame.wheelBtn.variant, frame.takesWheel })
        tick(1)
        assert.equal("scroll", turn())
        assert.same({ -2, {}, {} }, { scrolled, bids, opened })
      end)

      it("has no button, and buys nothing, with its setting or the list's one click turned off", function()
        twoDeals()
        light()
        tick(1)
        GC.db.settings.sniper.wheelBuy = false
        assert.equal("scroll", turn())
        GC.Sniper._PaintWheel()
        assert.same({ false, false, frame.fullScanBtn }, { frame.wheelBtn.shown, frame.takesWheel, frame.toolbarDivider.at })
        GC.db.settings.sniper.wheelBuy, GC.db.settings.sniper.oneClickBuy = true, false
        assert.equal("scroll", turn())
        GC.db.settings.sniper.oneClickBuy = nil
        GC.Blackwater = { Active = function() return true end }
        assert.equal("scroll", turn())
        assert.same({ {}, {} }, { bids, opened })
      end)

      -- The button is there for everyone since 0.69.0 (owner, 2026-12-28), so while it is dark a turn over
      -- the buy window must press nothing: only its light, or the switch from before the button, does.
      it("presses the buy window's button only while it is lit", function()
        twoDeals()
        tick(1)
        assert.is_false(GC.Sniper.WheelStepOn())
        light()
        assert.is_true(GC.Sniper.WheelStepOn())
        GC.Sniper._ToggleWheel()
        assert.is_false(GC.Sniper.WheelStepOn())
        GC.db.settings.sniper.wheelStep = true
        assert.is_true(GC.Sniper.WheelStepOn())
        GC.db.settings.sniper.wheelBuy = false
        assert.is_false(GC.Sniper.WheelStepOn())
      end)

      it("is dark again at the next visit", function()
        local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
        local body = helper.functionBody(file:read("*a"), "function GC.Sniper.OnAuctionHouseClosed()")
        file:close()
        assert.is_truthy(body:find("GC.Sniper._wheelLit, GC.Sniper._wheelPassed = nil, nil", 1, true))
      end)

      it("buys once the mark has stood half a second, and one flick never takes the next deal", function()
        twoDeals()
        light()
        assert.equal(rows[1], frame.wheelAim.row)        -- framed: the one the next turn is for
        assert.equal("wait", turn())                     -- lit this moment: nobody has read it yet
        assert.same({}, bids)
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ { 501, 25900 } }, bids)
        assert.is_nil(turn())                            -- the bid is out
        GC.Sniper.OnPurchaseCompleted(501)
        assert.equal(9966, item(rows[1]))
        assert.equal("wait", turn())
        tick()
        answers(9966, { { 601, 20000 } })
        tick()
        assert.is_true(lit(rows[1]))
        for _ = 1, 20 do                                 -- the rest of the flick, a notch every 20 ms
          clock = clock + 0.02
          assert.equal("wait", turn())
        end
        assert.equal(1, #bids)
        tick(0.2)
        assert.equal("bid", turn())
        assert.same({ 601, 20000 }, bids[2])
        assert.same({ {}, 0 }, { opened, scrolled })
      end)

      it("buys from the top with the pointer off the list, and the deal under it when it is on one", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        pointAt(nil)
        light()
        assert.equal(10383, searched[#searched].itemID)  -- asked for as the button lights, before any turn
        answers(10383, { { 501, 25900 } })
        tick()
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ { 501, 25900 } }, bids)
        GC.Sniper.OnPurchaseCompleted(501)
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        pointAt(rows[2])
        answers(9966, { { 601, 20000 } })
        tick()
        assert.equal(rows[2], frame.wheelAim.row)
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ 601, 20000 }, bids[2])
      end)

      it("has a lot not checked yet looked up in the row, with no window, and buys it", function()
        store = { lead(10383, 25900) }                   -- its button reads Check
        refresh()
        light()
        assert.equal("wait", turn())
        assert.equal("...", rows[1].buy.label)
        answers(10383, { { 501, 25900 } })
        tick()
        assert.is_true(lit(rows[1]))
        assert.equal("wait", turn())                     -- lit this moment: nobody has read it yet
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ { { 501, 25900 } }, {} }, { bids, opened })
      end)

      -- Owner, 2026-12-27: a turn over a deal somebody had just bought opened the buy window on "Gone",
      -- with HIDE ITEM and Close to reach for.
      it("opens no window on a lot already gone: it leaves, and the next deal is bought in its place", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        light()
        assert.equal("wait", turn())
        assert.equal("...", rows[1].buy.label)
        answers(10383, {})
        assert.same({ {}, 9966 }, { opened, item(rows[1]) })
        tick()
        answers(9966, { { 601, 20000 } })
        tick()
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ { { 601, 20000 } }, {}, 0 }, { bids, opened, scrolled })
      end)

      it("takes a refused deal off the board that a Check of the player's own had kept there", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        upvalue(upvalue(GC.Sniper._ReadsBuy, "verdictFor"), "verdicts")[10383].manual = true
        refresh()
        pointAt(rows[1], true)
        light()
        answers(10383, {})
        assert.equal(10383, item(rows[1]))
        assert.equal("gone", turn())
        assert.same({ {}, 9966 }, { opened, item(rows[1]) })
      end)

      it("lets go of a gone deal the cursor rests on, and comes onto the one that takes its row", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        pointAt(rows[1])
        light()
        answers(10383, {})
        assert.equal(10383, item(rows[1]))               -- held under the cursor, as every render leaves it
        assert.equal("gone", turn())
        assert.same({ 9966, 2 }, { item(rows[1]), rows[1].entered })
        tick()
        answers(9966, { { 601, 20000 } })
        tick()
        tick(0.5)
        assert.equal("bid", turn())
      end)

      it("lets go of a bid refused as already gone, and looks for the item's next lot", function()
        twoDeals()
        light()
        tick(0.5)
        assert.equal("bid", turn())
        GC.Sniper._LotDead = function(lot) return lot == 501 end
        local sent = #searched
        GC.Sniper.OnAuctionHouseError(0)
        assert.same({}, opened)
        assert.is_nil(GC.Sniper._ListBid())
        assert.is_false(GC.Sniper.BidOut())
        assert.same({ 10383, "Buy", true }, { item(rows[1]), rows[1].buy.label, rows[1].buy.enabled })
        assert.is_truthy(status:find("Already gone", 1, true))
        tick()
        assert.equal(10383, searched[#searched].itemID)
        assert.is_true(#searched > sent)
        answers(10383, {})                               -- no other lot of it
        assert.equal(9966, item(rows[1]))
        assert.same({ 1, {} }, { #bids, opened })
      end)

      it("still opens the window on a bid with no answer, and the next turn closes it", function()
        twoDeals()
        light()
        tick(0.5)
        turn()
        clock = clock + 9
        for _, t in ipairs(timers) do if t.at <= clock then t.fn() end end
        assert.same({ { 10383, true } }, opened)
        local closed = 0
        GC.Sniper._DeadEnd = function() return closed == 0 end
        GC.Sniper._CancelDialog = function()
          closed = closed + 1
          setUpvalue(GC.Sniper._RevealBid, "dialog", nil)
        end
        dlg.primarySince = clock
        assert.is_nil(turn())                            -- nobody has read it yet
        clock = clock + 0.5
        assert.equal("close", turn())
        assert.same({ 1, 1, 0 }, { closed, #bids, scrolled })
      end)

      it("closes a window with nothing left to press when turned over the window itself", function()
        twoDeals()
        light()
        GC.Sniper._OpenRow(rows[1])
        local closed = 0
        GC.Sniper._DeadEnd = function() return closed == 0 end
        GC.Sniper._CancelDialog = function() closed = closed + 1 end
        dlg.primarySince = clock
        assert.is_nil(GC.Sniper.WheelStep())
        clock = clock + 0.5
        assert.equal("close", GC.Sniper.WheelStep())
        assert.equal(1, closed)
      end)

      it("says why it passes over a deal past the player's limits, and buys the next one", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        limits.budget = 21000
        light()
        answers(10383, { { 501, 25900 } })
        assert.equal("refused", turn())
        assert.equal(GC.SniperDecision.ReasonText("capital_limit"), status)
        tick()
        assert.equal(rows[2], frame.wheelAim.row)
        answers(9966, { { 601, 20000 } })
        tick()
        tick(0.5)
        assert.equal("bid", turn())
        assert.same({ { { 601, 20000 } }, {} }, { bids, opened })
        GC.Sniper.OnPurchaseCompleted(601)
        assert.is_nil(turn())                            -- nothing in sight it may take: on down the list
        assert.equal(-1, scrolled)
        clock = clock + 60                               -- asked about again a minute later
        assert.equal(rows[1], GC.Sniper._StepTarget())
      end)

      it("gives up on a search nobody answers in eight seconds, with no window", function()
        store = { readsBuy(lead(10383, 25900)), readsBuy(lead(9966, 20000)) }
        refresh()
        light()
        turn()
        assert.equal("...", rows[1].buy.label)
        tick(7)
        turn()
        tick(2)
        assert.same({ "Buy", {} }, { rows[1].buy.label, opened })
        assert.equal("no answer from the auction house", status)
        assert.equal(rows[2], GC.Sniper._StepTarget())
      end)

      it("a click after a turn has its window, as ever", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        pointAt(rows[1], true)
        light()
        turn()
        click(rows[1])
        answers(10383, {})
        assert.same({ { 10383, false } }, opened)
      end)

      it("opens the window for a commodity, goes on in it, and does not open it again once it closed it", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        store[1].isCommodity = true
        light()
        assert.equal("open", turn())
        assert.equal(1, #opened)
        local pressed = 0
        GC.Sniper.WheelStep = function() pressed = pressed + 1 return "primary" end
        assert.equal("primary", turn())                  -- the window has the purchase now
        assert.equal(1, pressed)
        GC.Sniper._WheelPass(store[1])
        setUpvalue(GC.Sniper._RevealBid, "dialog", nil)
        rows[1].purchaseStage = nil
        assert.is_nil(turn())
        assert.equal(1, #opened)
      end)

      it("opens the window for a commodity only its answer showed to be one", function()
        store = { readsBuy(lead(10383, 25900)) }
        refresh()
        light()
        store[1].prewarm = { at = clock, seq = GC.Sniper._searchSeq, data = { isCommodity = true,
          decision = { status = "SAFE", buyable = true, reasons = {} } } }
        assert.equal("open", turn())
      end)

      it("presses nothing while Settings lies over the list", function()
        twoDeals()
        light()
        tick(1)
        GC.SettingsUI = { IsShown = function() return true end }
        assert.is_nil(turn())
        assert.same({ {}, {} }, { bids, opened })
      end)
    end)

    it("lets it all go when the auction house closes", function()
      twoDeals()
      click(rows[1])
      upvalue(GC.Sniper.OnAuctionHouseClosed, "resetAllPurchases")()
      assert.is_nil(GC.Sniper._ListBid())
      refresh()
      assert.same({ "Buy", true }, { rows[1].buy.label, rows[1].buy.enabled })
    end)
  end)

  it("leaves retail's BUY as it was: it opens the buy window", function()
    local GC = loadSniper(false)
    local row = checkedRow(GC)
    local data, why = GC.Sniper._OneClick(row)
    assert.is_nil(data)
    assert.equal("off", why)
    assert.is_nil(GC.Sniper._PlanRowBuy(row))
    assert.is_false(GC.Sniper._RowBuyBid(row))
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    assert.is_false(GC.Sniper._HoldsLotSearch())
    assert.equal(0, #bids)
    -- No mark and no clock for it.
    assert.is_nil(GC.Sniper._PaintOneClickMark)
    assert.is_nil(GC.Sniper._TickOneClick)
  end)
end)
