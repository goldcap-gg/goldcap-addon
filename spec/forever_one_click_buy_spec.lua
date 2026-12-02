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
      "Core/AutoScan.lua", "Core/Caps.lua", "Core/PurchaseCall.lua" }) do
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
    helper.loadModule("UI/SniperFrame.lua", GC)
    if forever then helper.loadModule("UI/SniperFrame_Camelot.lua", GC) end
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
    return { deal = deal }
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

  it("holds every other search while the pointer rests on such a row", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    assert.is_false(GC.Sniper._HoldsLotSearch())
    setUpvalue(GC.Sniper._PointerRow, "hoveredRow", row)
    assert.is_true(GC.Sniper._HoldsLotSearch())
    assert.is_true(GC.Sniper.IsPurchaseQuiet())
    clock = clock + 11 -- the answer grows old: the hold goes
    assert.is_false(GC.Sniper._HoldsLotSearch())
  end)

  it("keeps the hold while the pointer moves on to the row's BUY button, which takes the mouse from the row", function()
    local GC = loadSniper(true)
    local row = checkedRow(GC)
    local over = true
    function row:IsShown() return true end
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
    function row:IsShown() return true end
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
    function row:IsShown() return true end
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
