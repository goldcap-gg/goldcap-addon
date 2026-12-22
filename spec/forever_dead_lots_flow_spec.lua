local helper = require("spec.spec_helper")

-- WoW: Forever: a gear lot the auction house answered "The item was not found." to a buyout
-- (Discord #help and the owner's client, 2026-12-07: DEALS checked Tattered Leather Hood "SAFE",
-- BUY answered ItemNotFound, and Blizzard's own Browse still listed it and refused it too). Driven
-- through the real Check, the real buy window's click and the real lot readers: the lot is passed
-- over from then on, the window says what happened and offers Check, and the next Check arms the
-- next lot while it is still a deal. Core/DeadLots.lua's own rules are spec/dead_lots_spec.lua's.
describe("Forever lots the auction house refused as gone", function()
  local clock, bids, searched, results, clicking, dropped, liveRows, saved, GC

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

  local KEY = { itemID = 42, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
  -- Lots of one piece a vendor pays 100c for, as an item search answers them (ItemSearchResultInfo):
  -- the cheapest two under the row's 99c ceiling, the third over it.
  local A = { auctionID = 501, buyoutAmount = 60, quantity = 1, itemKey = KEY }
  local B = { auctionID = 502, buyoutAmount = 70, quantity = 1, itemKey = KEY }
  local C = { auctionID = 503, buyoutAmount = 200, quantity = 1, itemKey = KEY }
  local ITEM_NOT_FOUND = 4
  local LINE = "Already gone: someone bought it first, or the auction house no longer has it. Check again"

  local function loadSniper(forever)
    clock, bids, searched, results, clicking, dropped, liveRows = 100, {}, {}, {}, false, {}, {}
    _G.GetTime = function() return clock end
    _G.time = function() return 1000000 + math.floor(clock) end
    _G.GetMoney = function() return 100 * 10000 end
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    _G.PlaySound = function() end
    _G.SOUNDKIT = { READY_CHECK = 8960, MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.Enum = { ItemClass = { Tradegoods = 7, Consumable = 0, Gem = 3, ItemEnhancement = 8 },
      AuctionHouseSortOrder = { Buyout = 4, Price = 0, Name = 1 },
      AuctionHouseError = { NotEnoughMoney = 0, HigherBid = 1, BidIncrement = 2, BidOwn = 3, ItemNotFound = 4 } }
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
      MakeItemKey = function(itemID, itemLevel, itemSuffix)
        return { itemID = itemID, itemLevel = itemLevel or 0, itemSuffix = itemSuffix or 0, battlePetSpeciesID = 0 }
      end,
      GetItemKeyInfo = function() return { isCommodity = false } end,
      SendSearchQuery = function(k) searched[#searched + 1] = k end,
      GetNumItemSearchResults = function() return #results end,
      GetItemSearchResultInfo = function(_, i) return results[i] end,
      GetNumCommoditySearchResults = function() return 0 end,
      GetCommoditySearchResultInfo = function() return nil end,
      StartCommoditiesPurchase = function() end,
      ConfirmCommoditiesPurchase = function() end,
      CancelCommoditiesPurchase = function() end,
      -- A restricted call: made only inside a click (the player's own, or Blizzard's Buyout button).
      PlaceBid = function(auctionID, amount)
        assert(clicking, "PlaceBid outside a click")
        bids[#bids + 1] = { auctionID, amount }
      end,
    }

    GC = { db = { commodityByItem = {}, settings = { sniper = { sound = false, showRefused = false, watchPins = {},
      board = "items", maxCapitalShare = 0.05, maxQuantity = 200, minimumProfitCopper = 50000, minimumRoi = 0.10 } } } }
    for _, m in ipairs({ "Core/Book.lua", "Core/SniperDecision.lua", "Core/CheckVerdict.lua", "Core/DealMath.lua",
      "Core/Trigger.lua", "Core/FullScan.lua", "Core/AutoScan.lua", "Core/BookPass.lua", "Core/DrillQueue.lua",
      "Core/KeyPoll.lua", "Core/WatchSet.lua", "Core/BoardRows.lua", "Core/Caps.lua", "Core/Ledger.lua",
      "Core/Acquisitions.lua", "Core/PurchaseCapture.lua" }) do
      helper.loadModule(m, GC)
    end
    saved = {}
    GC.Ledger.Init(saved)
    GC.Acquisitions.Init(saved)
    GC.Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 },
      tier = { HOT = { 1, 1, 1 }, GOOD = { 1, 1, 1 }, WATCH = { 1, 1, 1 } },
      color = { fg = { 0.92, 0.91, 0.89 }, fgMuted = { 0.72, 0.71, 0.69 }, fgDim = { 0.55, 0.54, 0.52 },
        red = { 0.9, 0.28, 0.3 }, green = { 0.25, 0.85, 0.25 }, gold = { 0.83, 0.64, 0.22 } } }
    GC.Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end,
      TargetIds = function() return {} end, RecordFlip = function() end }
    GC.Print = function() end
    GC.AuctionHouseTab = { PlayerIsBusy = function() return false end }
    -- A "Below vendor" row's ceiling, as GC.ForeverDeals.CeilingFor hands one out, and the board's
    -- side of it.
    GC.ForeverDeals = {
      CeilingFor = function(id)
        if id ~= 42 then return nil end
        return { ceilingUnit = 99, kind = "vendor", exitUnit = 100, minimumProfit = 20 }
      end,
      BuyLimits = function() return { budget = 50 * 10000, maxQuantity = 5, share = 0.5 } end,
      Drop = function(id) dropped[#dropped + 1] = id end,
      LiveRow = function(id) return liveRows[id] end,
      Bought = function() end,
      Checked = function() return false end,
    }
    if forever then
      helper.loadModule("Core/DeadLots.lua", GC)
      helper.loadModule("Core/ForeverGearLoop.lua", GC)
    end
    helper.loadModule("UI/SniperFrame.lua", GC)
    if forever then helper.loadModule("UI/SniperFrame_Camelot.lua", GC) end
    -- What Core/Init.lua does at ADDON_LOADED: the capture's post-hooks go on.
    GC.PurchaseCapture.Init({ hooksecurefunc = _G.hooksecurefunc, time = _G.time, after = function() end })
    return GC
  end

  after_each(function()
    _G.GetTime, _G.time, _G.GetMoney, _G.GetCoinTextureString = nil, os.time, nil, nil
    _G.ITEM_QUALITY_COLORS, _G.Item, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.C_AuctionHouse, _G.Enum, _G.issecure, _G.hooksecurefunc = nil, nil, nil, nil
  end)

  -- The buy window, as much of it as the purchase flow writes.
  local function fakeDialog(row, deal)
    local d = { row = row, deal = deal, written = {}, enabled = false, shown = true }
    local function recorder()
      local w = { text = "" }
      function w:SetText(t) self.text = t end
      function w:SetTextColor() end
      function w:Show() end
      function w:Hide() end
      function w:ClearAllPoints() end
      function w:SetPoint() end
      function w:SetHeight() end
      function w:GetStringHeight() return 24 end
      return w
    end
    d.primaryBtn = {
      Disable = function() d.enabled = false end,
      Enable = function() d.enabled = true end,
      IsEnabled = function() return d.enabled end,
      SetLabel = function(_, text) d.label = text end,
      RepaintLabel = function() end,
      text = { SetTextColor = function() end },
    }
    d.cancelBtn = { Enable = function() end, Disable = function() end, SetLabel = function() end,
      IsEnabled = function() return true end }
    d.status = {
      SetText = function(_, text) d.written[#d.written + 1] = text end,
      SetTextColor = function() end, ClearAllPoints = function() end, SetPoint = function() end,
    }
    d.banner = { shown = false, Hide = function(self) self.shown = false end, Show = function(self) self.shown = true end,
      IsShown = function(self) return self.shown end,
      head = { SetText = function() end }, detail = { SetText = function() end } }
    d.SetHeight = function() end
    d.Hide = function() d.shown = false end
    d.IsShown = function() return d.shown end
    d.IsVisible = function() return d.shown end
    d.close = function() d.shown = false end
    d.fixedHeight, d.diagnosticGaps, d.diagnosticMinimumHeight = 400, 4, 108
    d.detailsOpen, d.evidenceTopOpen, d.evidenceTopClosed = false, -200, -100
    for _, field in ipairs({ "decisionStatusText", "unitPriceText", "totalCostText", "exitUnitText",
      "profitText", "mvText", "soldText", "sellThroughText", "sourceAgeText", "reasonText",
      "verdictHead", "verdictSub", "diagnosticText", "mvNote", "nameText", "qtyLotText", "qtyOfLabel" }) do
      d[field] = recorder()
    end
    d.tierChip = { SetLabel = function() end, Show = function() end, Hide = function() end }
    d.icon = { SetTexture = function() end }
    local editBox = { text = "" }
    function editBox:SetText(t) self.text = t end
    function editBox:GetText() return self.text end
    function editBox:HasFocus() return false end
    function editBox:ClearFocus() end
    function editBox:EnableMouse() end
    function editBox:SetTextColor() end
    d.qtyBox = { editBox = editBox, Show = function() end, Hide = function() end }
    d.quickFillBtns = {}
    return d
  end

  -- The buy window's main button: its own OnClick, as the player's click runs it.
  local function press()
    local clearDeals = upvalue(GC.Sniper.OnAuctionHouseClosed, "clearDeals")
    local createRow = upvalue(upvalue(clearDeals, "refreshRows"), "createRow")
    local openDialog = upvalue(upvalue(upvalue(createRow, "buildRowCell"), "onBuyClick"), "openDialog")
    local click = upvalue(upvalue(openDialog, "createDialog"), "onDialogPrimaryClick")
    clicking = true
    click()
    clicking = false
  end

  -- The client answering the search the Check sent, routed in Core/Init.lua's order.
  local function answer(rows)
    results = rows
    GC.Sniper.OnItemSearchResults(42, KEY)
    GC.Sniper._LotsAnswered(KEY)
  end

  -- AUCTION_HOUSE_SHOW_ERROR, routed in Core/Init.lua's order.
  local function refuse(code)
    GC.Sniper._LotRefused(code)
    GC.Sniper.OnAuctionHouseError(code)
  end

  -- A row of the Items board, its buy window up on its Check, and the Check answered: Buy armed on
  -- the cheapest lot under the ceiling.
  local function armed(rows)
    local deal = { itemID = 42, isCommodity = false, forever = "vendor", ceiling = 99, refUnit = 100,
      unitPrice = 60, qty = 1, stale = true }
    local row = { deal = deal, purchaseStage = "check" }
    local d = fakeDialog(row, deal)
    setUpvalue(GC.Sniper.OnCommodityPriceUpdated, "dialog", d)
    press() -- Check
    assert.equal("requerying", row.purchaseStage)
    answer(rows)
    return row, d
  end

  local function candidate(row)
    local decision = row.decisionSnapshot
    return decision and decision.candidate and decision.candidate.auctionID
  end

  it("says the new line after its bid's ItemNotFound, offers Check, and that Check arms the next lot", function()
    loadSniper(true)
    local row, d = armed({ A, B, C })
    assert.same({ "ready", 501 }, { row.purchaseStage, candidate(row) })
    press() -- Buy
    assert.same({ { 501, 60 } }, bids)
    assert.equal("buying", row.purchaseStage)
    clock = clock + 0.4
    refuse(ITEM_NOT_FOUND)
    -- Its own words, not the client's, and Check offered: no bid of its own.
    assert.equal(LINE, d.written[#d.written])
    assert.same({ "check", "Check", true }, { row.purchaseStage, d.label, d.enabled })
    assert.is_nil(row.purchaseDeal)
    assert.is_nil(next(upvalue(GC.Sniper.OwnsAuctionPurchase, "pendingAuction")))
    assert.is_false(GC.Sniper._DialogBusy())
    assert.equal(1, #bids)
    -- The next press is a Check, not a bid; the server still lists the lot it refused.
    clock = clock + 1
    press()
    assert.equal(1, #bids)
    assert.equal(2, #searched)
    assert.equal("requerying", row.purchaseStage)
    answer({ A, B, C })
    assert.same({ "ready", 502 }, { row.purchaseStage, candidate(row) })
    press()
    assert.same({ { 501, 60 }, { 502, 70 } }, bids)
  end)

  it("ends in the row's own no-longer-a-deal outcome when no other lot is a deal, and gone when none is left", function()
    loadSniper(true)
    local row, d = armed({ A, C })
    press()
    clock = clock + 0.3
    refuse(ITEM_NOT_FOUND)
    press()
    answer({ A, C }) -- only a lot over the ceiling is left
    assert.equal("check", row.purchaseStage)
    assert.is_nil(candidate(row))
    assert.same({ "price_rose" }, row.decisionSnapshot.reasons)
    assert.equal(GC.SniperDecision.ReasonText("price_rose"), d.written[#d.written])
    assert.same({}, dropped)
    press()
    answer({ A }) -- nothing but the refused lot: the listing is gone
    assert.is_nil(row.purchaseStage)
    assert.same({ 42 }, dropped)
    assert.equal(1, #bids)
  end)

  -- The keys leave the window as Cancel does (UI/SniperFrame.lua's GC.Sniper.MovePick), and Cancel
  -- itself closes it.
  it("leaves Cancel and the keys working after the refusal", function()
    loadSniper(true)
    local _, d = armed({ A, B })
    press()
    refuse(ITEM_NOT_FOUND)
    local frame = { IsVisible = function() return true end, status = { SetText = function() end } }
    setUpvalue(GC.Sniper.StepKey, "frame", frame)
    setUpvalue(GC.Sniper._StepTarget, "view", "deals")
    setUpvalue(GC.Sniper._StepTarget, "rows", {})
    GC.Sniper.MovePick(1)
    assert.is_false(d.shown)
    d.shown = true
    GC.Sniper._CancelDialog()
    assert.is_false(d.shown)
    assert.equal(1, #bids)
  end)

  -- Blizzard's own Buyout on the lot, while GoldCap's window is armed on it: its refusal counts as
  -- much as one of the window's, and the window's Buy then Checks again instead of bidding.
  it("Checks instead of bidding on a lot Blizzard's own Buyout was refused on", function()
    loadSniper(true)
    local row = armed({ A, B })
    assert.equal(501, candidate(row))
    clicking = true
    _G.C_AuctionHouse.PlaceBid(501, 60) -- Blizzard's Buyout button
    clicking = false
    refuse(ITEM_NOT_FOUND)
    assert.equal("ready", row.purchaseStage) -- the error was not this window's bid
    local before = #searched
    press()
    assert.equal(1, #bids) -- Blizzard's alone
    assert.equal(before + 1, #searched)
    assert.equal("requerying", row.purchaseStage)
    answer({ A, B })
    assert.equal(502, candidate(row))
  end)

  -- A hover's answer from before the refusal still names the lot: the window opened on it Checks
  -- again (openDialog), and BUY in the list does not bid on it (GC.Sniper._OneClick).
  it("lets no answer from before the refusal stand for a click", function()
    loadSniper(true)
    local row = armed({ A, B })
    local decision = row.decisionSnapshot
    assert.is_true(GC.Sniper._PrewarmStands(42, { decision = decision }))
    press()
    refuse(ITEM_NOT_FOUND)
    assert.is_false(GC.Sniper._PrewarmStands(42, { decision = decision }))
    assert.is_true(GC.Sniper._PrewarmStands(42, { decision = { candidate = { auctionID = 502 } } }))
    setUpvalue(GC.Sniper.OnCommodityPriceUpdated, "dialog", nil)
    local listRow = { deal = { itemID = 42, unitPrice = 60, stale = true, forever = "vendor",
      prewarm = { data = { decision = decision, isCommodity = false }, at = clock, seq = GC.Sniper._searchSeq } } }
    assert.same({ nil, "stale" }, { GC.Sniper._OneClick(listRow) })
  end)

  it("marks nothing for an error that is not ItemNotFound, or one long after the bid, and keeps the old stop", function()
    loadSniper(true)
    local row, d = armed({ A, B })
    press()
    refuse(0) -- NotEnoughMoney
    assert.is_false(GC.Sniper._LotDead(501))
    assert.equal("buying", row.purchaseStage)
    assert.is_true(GC.Sniper._DialogStuck())
    clock = clock + 30
    refuse(ITEM_NOT_FOUND)
    assert.is_false(GC.Sniper._LotDead(501))
    assert.are_not.equal(LINE, d.written[#d.written])
    assert.is_nil(GC.db.foreverDeadLots)
  end)

  -- The open question (Discord #help, 2026-12-07): does the server go on listing a lot it refused?
  it("keeps the refused lot in the save, and counts each later search of its key that still lists it", function()
    loadSniper(true)
    local row = armed({ A, B, C })
    press()
    clock = clock + 0.4
    refuse(ITEM_NOT_FOUND)
    local lots = GC.db.foreverDeadLots.lots
    assert.same({ { id = 501, at = time(), key = "42/0/0", buyout = 60, looks = 0, listed = 0 } }, lots)
    clock = clock + 5
    press()
    answer({ A, B, C })
    local listedAt = time()
    clock = clock + 60
    answer({ B, C })
    assert.same({ 2, 1, listedAt }, { lots[1].looks, lots[1].listed, lots[1].lastListed })
    assert.equal(502, candidate(row))
  end)

  it("counts a gear flip found by the gear loop and lost at the buy", function()
    loadSniper(true)
    local Loop = GC.ForeverGearLoop
    Loop.GearFind(GC.db, time(), 42, 60)
    Loop.NoteHit(GC.db, time(), "42/0/0", 60, 100, 2.5, "gearflip")
    liveRows[42] = { forever = "gearflip", unitPrice = 60 }
    armed({ A, B })
    press()
    refuse(ITEM_NOT_FOUND)
    local journal = GC.db.foreverGearLoop
    assert.equal(1, journal.gear.goneAtBuy)
    assert.is_truthy(journal.hits[#journal.hits]:find(" =goneAtBuy", 1, true))
  end)

  -- Retail loads none of it: the window stops on the client's own words as before, and the next
  -- Check reads every lot.
  it("leaves retail as it was", function()
    loadSniper(false)
    assert.is_nil(GC.DeadLots)
    local row, d = armed({ A, B })
    press()
    assert.is_nil(GC.Sniper._LotRefused(ITEM_NOT_FOUND))
    GC.Sniper.OnAuctionHouseError(ITEM_NOT_FOUND)
    assert.equal("buying", row.purchaseStage)
    assert.is_true(GC.Sniper._DialogStuck())
    assert.are_not.equal(LINE, d.written[#d.written])
    local lots = upvalue(GC.Sniper.OnCommodityPriceUpdated, "driver").itemLots(42)
    assert.equal(501, lots[1].auctionID)
    assert.is_nil(GC.db.foreverDeadLots)
  end)

  -- Where the bid and the error reach it: the capture's one PlaceBid hook, before it asks whose bid
  -- it was, and Core/Init.lua's error routing, before either window hears the error.
  it("is told every bid and every error first", function()
    local function read(path)
      local f = assert(io.open(path, "r"))
      local text = f:read("*a")
      f:close()
      return text
    end
    local capture = read("GoldCap/Core/PurchaseCapture.lua")
    local bid = assert(capture:match("local function onPlaceBid%(auctionID, total%)(.-)\nend\n"))
    assert.is_true(bid:find("GC.Sniper._LotBid(auctionID)", 1, true) < bid:find("ownsAuction(auctionID)", 1, true))
    local init = read("GoldCap/Core/Init.lua")
    local showError = assert(init:match('event == "AUCTION_HOUSE_SHOW_ERROR" then(.-)\n  elseif'))
    local mark = assert(showError:find("GC.Sniper._LotRefused(errorCode)", 1, true))
    assert.is_true(mark < showError:find("GC.Buy.OnAuctionHouseError(errorCode)", 1, true))
    assert.is_true(mark < showError:find("GC.Sniper.OnAuctionHouseError(errorCode)", 1, true))
    local answered = assert(init:match('event == "ITEM_SEARCH_RESULTS_UPDATED" then(.-)\n  elseif'))
    assert.is_truthy(answered:find("GC.Sniper._LotsAnswered(itemKey)", 1, true))
  end)
end)
