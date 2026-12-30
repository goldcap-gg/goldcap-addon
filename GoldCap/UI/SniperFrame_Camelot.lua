local _, GC = ...

-- WoW: Forever's Deals Check. Loaded by GoldCap_Camelot.toc alone, right after UI/SniperFrame.lua,
-- whose functions it replaces where Forever differs. Retail never loads it.
--
-- An item that is not a commodity has its variant keys learnt by its name before it is searched
-- (GC.Sniper._SendNaming). Forever files an item with random suffixes under one key per suffix and
-- answers its bare key with no lots: every Carving Knife and Birchwood Maul deal came back "listing
-- gone" while hundreds were up (probe 08.11). A browse by the name names each suffix's key; the
-- search then asks the cheapest one's. An item the polls or a recent browse already know is not
-- asked again, and a commodity has one key and needs none of this.
function GC.Sniper._VariantsOwed(itemID)
  if GC.Sniper._IsCommodityId(itemID) then return false end
  if GC.Sniper._PolledEntry(itemID) or GC.Sniper._NamedFresh(itemID) then return false end
  return GC.Sniper._NameOf(itemID) ~= nil
end

-- The second board keeps its name here, ITEMS: on Forever it holds what sells under the item's own
-- market, which retail's FLIPS does not (GC.Sniper._ItemsBoardWords in UI/SniperFrame.lua).
function GC.Sniper._ItemsBoardWords()
  return GC.L["ITEMS"], GC.L["gear, pets, recipes"],
    GC.L["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."]
end

-- Forever bids only on a lot its current item results hold (GC.Sniper._bidNeedsItsSearch): the
-- window armed on a lot keeps the search, and a lot pushed out all the same is searched again.
GC.Sniper._bidNeedsItsSearch = true

-- BUY in the DEALS list bids at once on a lot a hover has just checked (GC.Sniper._OneClick), and
-- only while that lot's search is still the client's last: every search that replaces the client's
-- results is counted here -- an item's, a browse's (a new class or name empties them, /gcprobe pages
-- 01.12.2026), a keys batch's. A page of the browse already open leaves them, and is not counted.
-- The player's switch, "Buy from the list in one click", is on until turned off.
GC.Sniper._oneClickRows = true
GC.Sniper._searchSeq = 0
function GC.Sniper._OneClickOn()
  local s = GC.db and GC.db.settings and GC.db.settings.sniper
  return not (s and s.oneClickBuy == false)
end
function GC.Sniper._PrewarmLatest(prewarm)
  return type(prewarm) == "table" and prewarm.seq ~= nil and prewarm.seq == GC.Sniper._searchSeq
end
if type(hooksecurefunc) == "function" and C_AuctionHouse then
  for _, name in ipairs({ "SendSearchQuery", "SendSellSearchQuery", "SendBrowseQuery", "SearchForItemKeys",
      "SearchForFavorites" }) do
    if type(C_AuctionHouse[name]) == "function" then
      pcall(hooksecurefunc, C_AuctionHouse, name, function() GC.Sniper._searchSeq = GC.Sniper._searchSeq + 1 end)
    end
  end
end

-- The row whose search waits for a turn at the auction house (GC.Sniper._HoverPrewarm): while the
-- pointer, or the key, stays on it, the next turn is its own. AUTO does not only send on the readiness
-- event, where a hover goes first: the board's walk looks at the clock four times a second and sent as
-- soon as the auction house was free, ahead of the event, and a player buying one deal after another
-- waited a turn (0.6 s) or two for the lightning mark (owner's recording, 2026-12-22). Held in the one
-- place all of them ask, GC.Sniper.IsPurchaseQuiet. It holds only turns nobody could take: the moment
-- one is free the row's search goes, or, having nothing to send, lets the others by.
local awaiting
function GC.Sniper._AwaitTurn(row) awaiting = row end
function GC.Sniper._AimOwed()
  return awaiting ~= nil and GC.Sniper._hoverOwed == awaiting and GC.Sniper._AimRow() == awaiting
end

-- After every buy the client asks the auction house something of its own: it holds the message back
-- for half a second as the bid is answered, and its answer takes 0.15 to 1.1 s more, with the next
-- deal's search waiting behind it all (recorded on the owner's client, 2026-12-22: 10 buys of 10, the
-- mark 0.9 to 2.2 s after a buy). The client holds one message back and lets it go for a newer one
-- (GC.Sell.OnThrottleDropped), so the search of the deal under the pointer goes in its place
-- (`_refreshHeld`, read by UI/SniperFrame.lua's maybeStartPrewarm) and is sent as soon as the auction
-- house takes anything. Only the message held in the very frame a bid is answered in: a bid held back
-- itself is never pushed out, for nothing is asked while a purchase is on its way.
GC.Sniper._refreshHeld = false
local bid = false -- made, and its answer not yet seen (GC.Sniper._LotBid, below)
if type(CreateFrame) == "function" then
  local answeredAt
  local events = CreateFrame("Frame")
  for _, name in ipairs({ "RESPONSE_RECEIVED", "QUEUED", "SENT", "DROPPED" }) do
    pcall(events.RegisterEvent, events, "AUCTION_HOUSE_THROTTLED_MESSAGE_" .. name)
  end
  pcall(events.RegisterEvent, events, "AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
  pcall(events.RegisterEvent, events, "AUCTION_HOUSE_CLOSED")
  events:SetScript("OnEvent", function(_, event)
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_RESPONSE_RECEIVED" then
      answeredAt = GetTime()
    elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" then
      if bid and answeredAt == GetTime() then
        bid, GC.Sniper._refreshHeld = false, true
        if GC.Sniper._AimOwed() then GC.Sniper._HoverPrewarm() end
      end
    else
      GC.Sniper._refreshHeld = false
      if event == "AUCTION_HOUSE_CLOSED" then bid = false end
      if event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then GC.Sniper._AheadLost() end
    end
  end)
end

-- BUY in the list says when one click buys (owner, 2026-12-02: a click after resting on a row bought
-- at once, a quick one opened the window, and nothing on screen told the two apart). The lot is
-- asked for when the pointer comes onto the row and the answer takes a moment; until it lands, and
-- again once it is old or another search has gone, a press waits for it (GC.Sniper._RowBuyWaits). A
-- lightning mark at the button's corner says GC.Sniper._OneClick allows, asked again on a clock of its
-- own (SniperFrame.lua starts it with the auction house): the answer's age, a search, a window opening
-- and a purchase on its way each end it without repainting the row. Only the row the next press is for
-- (GC.Sniper._AimRow) is bought at once, so one button carries it, and at the corner it stays clear of
-- the label in every language.
-- A buy takes its row off the board and the next moves up under a pointer that has not moved, or
-- the same item's next lot takes the bought one's place: no OnEnter fires, nothing asks for the lot
-- now under the pointer, and BUY opened the window however long the player waited (owner,
-- 2026-12-02). Asked here once, as a hover asks (GC.Sniper._HoverPrewarm): for an item the hover has
-- not asked about, or after a buy from the list (GC.Sniper._RowBuyBid), and only when a fresh answer
-- is all the click lacks -- never while a purchase or a window is on its way. Then the mark.
-- Asked again, ASK_AGAIN times a row at most, when another search has made the answer old while a press still
-- looks to be coming (GC.Sniper._LotWanted): the mark went, or never came up, and nothing asked for the row
-- again under a pointer at rest. Not once a pointer elsewhere on the row has been there longer than that,
-- nor in AUTO's turn (GC.Sniper._RowsMayHold): that lot is asked for as the pointer comes onto its BUY, an answer
-- grown old meanwhile too. One that grows old under a pointer on BUY is left: it has been there for ten seconds.
-- First, a hover still owed (GC.Sniper._HoverPrewarm): what held it back can end with no ready event
-- to follow. One that comes while a purchase is still on its way is let go by (the quiet zone), so a
-- player buying one lot after another waited for somebody else's turn on the next one (Discord
-- #bug-reports, 2026-12-22). Then a press that waits.
local ASK_AGAIN = 3
function GC.Sniper._TickOneClick()
  if GC.Sniper._hoverOwed then GC.Sniper._HoverPrewarm() end
  GC.Sniper._ServeRowWait()
  local row = GC.Sniper._AimRow()
  local deal = row and row.deal
  local key = deal and GC.Sniper._RowKey(deal) or nil
  local onBuy = key and GC.Sniper._OnBuy(row) and key or nil
  if onBuy ~= GC.Sniper._onBuy then
    GC.Sniper._onBuy, GC.Sniper._cameToBuy, GC.Sniper._askedAgain = onBuy, onBuy ~= nil, 0
  elseif key ~= GC.Sniper._askedFor then
    GC.Sniper._askedAgain = 0
  end
  GC.Sniper._askedFor = key
  if deal and row.buy and row.buy:IsShown() then
    local data, why = GC.Sniper._OneClick(row)
    if data then
      -- An answer in hand, AUTO's own Check of a new deal as good as a hover's: nothing to ask for, now or
      -- when it has gone by. Asked for again, every new deal kept AUTO waiting twice.
      GC.Sniper._warmItem, GC.Sniper._cameToBuy = key, false
    elseif key ~= GC.Sniper._warmItem then
      if why == "unchecked" or why == "searched since" then
        GC.Sniper._askedAgain = 0
        GC.Sniper._HoverPrewarm(row)
      end
    elseif (why == "searched since" and GC.Sniper._LotWanted(row) or why == "unchecked" and GC.Sniper._cameToBuy)
        and not GC.Sniper._Warming(deal) and GC.Sniper._hoverOwed ~= row
        and (GC.Sniper._askedAgain or 0) < ASK_AGAIN then
      GC.Sniper._askedAgain, GC.Sniper._cameToBuy = (GC.Sniper._askedAgain or 0) + 1, false
      GC.Sniper._HoverPrewarm(row)
    end
  end
  GC.Sniper._PaintOneClickMark()
  GC.Sniper._PaintWheel()
end

-- A press on BUY in the list, or of the DEALS key, that comes before the lot's answer, or while the
-- last buy is still on its way: the button says "..." and the lightning mark comes up on it, for the
-- press after this one to buy (Discord #bug-reports, 2026-12-22: "if you do it too fast it brings up the
-- Price Confirmed tab"). Only where the button reads Buy: a row not checked yet, or refused, has its
-- say in the buy window, as before. One press waits at a time, and never makes a bid itself.
local WAITS = { unchecked = true, ["searched since"] = true, buying = true }
-- The buy window's own patience with an unanswered search (UI/SniperFrame.lua's
-- LIM.REQUERY_TIMEOUT_SECONDS): after it the window opens and Checks.
local WAIT_SECONDS = 8

-- Whether the answer the row's press lacks is on its way: its search is out, or owed, or goes now. An
-- item whose variants are still to be named has a browse to wait for first, and the window does that.
-- The mouse wheel's press waits for that browse in the row (`wait`, its own), asked for once a second.
local function answerDue(row, wait)
  local deal = row.deal
  if GC.Sniper._Warming(deal) or GC.Sniper._hoverOwed == row then return true end
  if not GC.Sniper._VersionKeyed(deal) and GC.Sniper._VariantsOwed(deal.itemID) then
    if not wait then return false end
    if GetTime() - (wait.named or 0) >= 1 then
      wait.named = GetTime()
      GC.Sniper._HoverPrewarm(row)
    end
    return true
  end
  return GC.Sniper._HoverPrewarm(row) or GC.Sniper._hoverOwed == row
end

local function endWait()
  local row = GC.Sniper._rowWait.row
  GC.Sniper._rowWait = nil
  GC.Sniper._RepaintRow(row)
end

-- `wheel`: the press is a turn of the mouse wheel (GC.Sniper._BoardWheel), which buys one deal after another
-- and opens no window to ask in: it waits on a button that reads Check too, and has the lot searched
-- again where the buy window's own click would.
function GC.Sniper._RowBuyWaits(row, wheel)
  local wait, key = GC.Sniper._rowWait, row.deal and GC.Sniper._RowKey(row.deal)
  local data, why = GC.Sniper._OneClick(row)
  -- The lot can be bought, but its mark is not up yet, or came up under this very press: it comes up
  -- now, for the next one (GC.Sniper._PlanRowBuy).
  if data then
    GC.Sniper._warmRow = row
    GC.Sniper._PaintOneClickMark()
    return GC.Sniper._MarkStands(row, 0)
  end
  if wheel and row.deal and row.deal.stale and (why == "stale" or why == "left search") then
    if why == "left search" then row.lotSearchedAgain = row.deal.prewarm.data.decision.candidate.auctionID end
    row.deal.prewarm, why = nil, "unchecked"
  end
  if not WAITS[why] or not (GC.Sniper._ReadsBuy(row.deal) or wheel and row.deal.stale) then return false end
  if wait and wait.row == row and wait.key == key then
    wait.wheel = wheel
    return true
  end
  local new = { row = row, key = key, at = GetTime(), wheel = wheel }
  if why ~= "buying" and not answerDue(row, wheel and new) then return false end
  if wait then endWait() end
  -- The list scrolled under a pointer resting on the BUY column brings a button with no row entered.
  GC.Sniper._warmRow = row
  GC.Sniper._rowWait = new
  GC.Sniper._RepaintRow(row)
  return true
end

-- The waiting press, looked at on the mark's clock and as an answer lands: over once the player has
-- gone to another row, or the lot can be bought (the mark says so); one that no answer is coming for,
-- or whose answer is no plain Buy -- the lot gone, the price up, too little gold -- has the buy window
-- opened on it, which says why. The wheel's opens none for those (GC.Sniper._WheelAnswered). Whether
-- the answer has been dealt with: the window opened, or the row taken off the board.
function GC.Sniper._ServeRowWait()
  local wait = GC.Sniper._rowWait
  if not wait then return false end
  local row = wait.row
  if GC.Sniper._AimRow() ~= row or not row.deal or GC.Sniper._RowKey(row.deal) ~= wait.key then
    endWait()
    return false
  end
  local data, why = GC.Sniper._OneClick(row)
  if WAITS[why] and GetTime() - wait.at < WAIT_SECONDS
      and (why == "buying" or answerDue(row, wait.wheel and wait)) then return false end
  endWait()
  if data or why == "off" or why == "kind" or why == "stage" or why == "window" or why == "buying" then return false end
  if wait.wheel then
    local did = GC.Sniper._WheelAnswered(row, why, true)
    return did == "gone" or did == "open"
  end
  GC.Sniper._OpenRow(row)
  return true
end

-- A search's answer has landed on `deal` (UI/SniperFrame.lua's resolvePrewarm). The board may have been
-- built again since the search went, and the row under the pointer then carries another table for the
-- same deal: the answer is that one's too. Then the waiting press. Whether it opened the buy window.
function GC.Sniper._AimAnswered(deal)
  local row = GC.Sniper._AimRow()
  local on = row and row.deal
  if on and on ~= deal and GC.Sniper._RowKey(on) == GC.Sniper._RowKey(deal) and on.unitPrice == deal.unitPrice then
    on.prewarm = deal.prewarm
  end
  return GC.Sniper._ServeRowWait()
end

-- A render of the board (UI/SniperFrame.lua's refreshRows), before `list` is drawn; `held(row)`: whether
-- the render leaves the row as it is. The deal the next press buys may come back as a new table: at the
-- same price it keeps its answer, at another it is asked for again (GC.Sniper._TickOneClick). And
-- with the pointer on its BUY, which takes the mouse from the row (GC.Sniper._PointerRow), it keeps its
-- row for as long as it is on the board, as a row under the cursor does: AUTO finding a dearer deal
-- must not slide another under a click that buys at once. Bought or gone, it leaves, and the next deal
-- moves up under the pointer. Answers the row to keep and its deal's place in `list`, or nil.
function GC.Sniper._KeepAim(list, held)
  local row = GC.Sniper._AimRow()
  local was = row and row.deal
  if not was or was.kind or held(row) then return nil end
  for at = 1, #list do
    local deal = list[at]
    if GC.Sniper._RowKey(deal) == GC.Sniper._RowKey(was) then
      if deal ~= was then
        if deal.unitPrice == was.unitPrice then
          deal.prewarm = deal.prewarm or was.prewarm
        else
          GC.Sniper._warmItem = nil
        end
      end
      if GC.Sniper._PointerRow() == row then return row, at end
      return nil
    end
  end
  return nil
end

-- The mark, and since when it has stood on the row for the answer it stands for (`_lit`): a press buys
-- only what the mark has been up for (GC.Sniper._MarkStands).
function GC.Sniper._PaintOneClickMark()
  local row = GC.Sniper._AimRow()
  local btn = row and row.buy
  if btn and not (btn:IsShown() and GC.Sniper._OneClick(row)) then btn = nil end
  local warm = btn and row.deal.prewarm
  if not warm then
    GC.Sniper._lit = nil
  elseif not (GC.Sniper._lit and GC.Sniper._lit.warm == warm and GC.Sniper._lit.row == row) then
    GC.Sniper._lit = { row = row, warm = warm, at = GetTime() }
  end
  local was = GC.Sniper._markedBuy
  if was == btn then return end
  if was then
    was.oneClickMark:Hide()
    was.oneClickMark.glyph:Hide()
  end
  GC.Sniper._markedBuy = btn
  if not btn then return end
  local mark = btn.oneClickMark
  if not mark then
    mark = btn:CreateTexture(nil, "OVERLAY", nil, 6)
    mark:SetSize(18, 18)
    mark:SetPoint("CENTER", btn, "TOPRIGHT", -3, -1)
    mark.glyph = btn:CreateTexture(nil, "OVERLAY", nil, 7)
    mark.glyph:SetSize(13, 13)
    mark.glyph:SetPoint("CENTER", mark, "CENTER", 0, 0)
    btn.oneClickMark = mark
  end
  -- The skin's chip and colours, read at each showing: a skin applied since keeps the mark in its own.
  local K = GC.Kit.Tokens.color
  mark:SetTexture((GC.Theme.Shape("chip")))
  mark:SetVertexColor(K.raised[1], K.raised[2], K.raised[3], 1)
  GC.Theme.SetIcon(mark.glyph, "lightning", K.profit)
  mark:Show()
  mark.glyph:Show()
end
-- Nothing on Forever measures an item's price trend (GCF1 carries no trend; GC.Data.GetItemValue
-- reads one only from retail's region data), so the board leaves the TREND column out. SELLS takes
-- its place: units a day and how many lots sell (GC.Sniper._SellsCell).
-- Nor a VERDICT column: a row's kind ("Under market", "Below vendor") leads the line under its name
-- (GC.Sniper._KindInLine), where it took 112px from the name and left names three and four lines tall
-- in the docked window (owner, 2026-12-28). The discount keeps the kind's colour.
GC.Sniper._noColumns = { trend = true, tier = true }
-- And PRICE only once the name has 280px: an ITEMS lot is one piece, its price the UNIT beside it, and
-- the room the VERDICT column left is the name's (UI/SniperFrame.lua's computeHidden).
GC.Sniper._dropAt = { total = 280 }
-- The buy window's line under the name in the plain face (UI/SniperInspector.lua's Build): the gear
-- line "Plate Feet · item level 52 · requires 47" holds one line there, where the caps face ran it
-- onto a second (owner, 2026-12-01).
if GC.SniperInspector then GC.SniperInspector._plainKind = true end

-- A lot the auction house answered "The item was not found." to (Core/DeadLots.lua says what was
-- seen): the bid it answers is the one made just before, whoever made it (Core/PurchaseCapture.lua's
-- hook tells GC.Sniper._LotBid each one), and Core/Init.lua hands GC.Sniper._LotRefused the error
-- before either window hears it. The lot is gone for the rest of the session: every reader of an
-- item search's lots passes it over (UI/SniperFrame.lua's driver.itemLots and driver.itemResult),
-- and the buy window that bid on it offers Check (GC.Sniper.OnAuctionHouseError). The save keeps a
-- record of it, with every later answer to a search of its key (GoldCapDB.foreverDeadLots).
local Dead, Loop = GC.DeadLots, GC.ForeverGearLoop
if Dead and Loop then
  local lots = Dead.New()
  -- The item keys the client answered last, newest first, as { key, text }: a bid's lot is looked
  -- up in their results. WoW: Forever bids only on a lot its last item search holds.
  local answered, KEEP_KEYS = {}, 4

  -- What the client's results show of `auctionID`, under the keys answered last.
  local function lotOf(auctionID)
    local api = C_AuctionHouse
    if not (api and api.GetNumItemSearchResults and api.GetItemSearchResultInfo) then return nil end
    for _, a in ipairs(answered) do
      local okN, n = pcall(api.GetNumItemSearchResults, a.key)
      for i = 1, (okN and type(n) == "number") and n or 0 do
        local ok, info = pcall(api.GetItemSearchResultInfo, a.key, i)
        if ok and type(info) == "table" and info.auctionID == auctionID then
          return { key = a.text, itemID = a.key.itemID, buyout = info.buyoutAmount }
        end
      end
    end
    return nil
  end

  -- After the call, in the click that made it.
  function GC.Sniper._LotBid(auctionID)
    bid, GC.Sniper._refreshHeld = true, false
    lots:Bid(auctionID, GetTime(), lotOf(auctionID))
  end

  -- A lot bought is as gone as one refused. A search that goes out as the purchase completes can have
  -- the client's old list land ahead of its answer, the lot still in it.
  function GC.Sniper._LotBought(auctionID)
    lots:Mark(auctionID)
  end

  function GC.Sniper._LotDead(auctionID)
    return lots:IsDead(auctionID)
  end

  function GC.Sniper._LotsAnswered(itemKey)
    if type(itemKey) ~= "table" or type(itemKey.itemID) ~= "number" then return end
    local text = Loop.KeyText(itemKey)
    for i = #answered, 1, -1 do
      if answered[i].text == text then table.remove(answered, i) end
    end
    table.insert(answered, 1, { key = itemKey, text = text })
    while #answered > KEEP_KEYS do table.remove(answered) end
    -- Read through only for a key the record follows.
    if not Dead.Watching(GC.db, text) then return end
    local listed = {}
    local okN, n = pcall(C_AuctionHouse.GetNumItemSearchResults, itemKey)
    for i = 1, (okN and type(n) == "number") and n or 0 do
      local ok, info = pcall(C_AuctionHouse.GetItemSearchResultInfo, itemKey, i)
      if ok and type(info) == "table" and info.auctionID then listed[info.auctionID] = true end
    end
    Dead.Searched(GC.db, time(), text, listed)
  end

  -- Answers the auctionID it marks, or nil.
  function GC.Sniper._LotRefused(code)
    local enum = Enum and Enum.AuctionHouseError
    if not (enum and enum.ItemNotFound ~= nil and code == enum.ItemNotFound) then return nil end
    local auctionID, lot = lots:Refused(GetTime())
    if not auctionID then return nil end
    lot = lot or {}
    Dead.Note(GC.db, time(), auctionID, lot.key, lot.buyout)
    -- A find of the gear loop lost at the buy: its line in the loop's journal, and for a gear flip
    -- the gear flips' count, as the buy itself is ("bought", UI/SniperGearLoop_Camelot.lua).
    local row = lot.itemID and GC.ForeverDeals and GC.ForeverDeals.LiveRow and GC.ForeverDeals.LiveRow(lot.itemID)
    if row then
      Loop.NoteOutcome(GC.db, lot.itemID, "goneAtBuy")
      if row.forever == "gearflip" then Loop.GearStep(GC.db, time(), lot.itemID, row.unitPrice, "goneAtBuy") end
    end
    if GC.Util and GC.Util.Trace then
      GC.Util.Trace(("dead lot: %d %s at %s"):format(auctionID, tostring(lot.key), tostring(lot.buyout)))
    end
    return auctionID
  end
end

-- The ITEMS board's rows say one thing under the name, all alike: the item's kind, its item level
-- and how many of its version are up (Core/DealWeek.lua's UnderName), then its collection mark. How
-- many are up leaves the name ("x1 of 6"), and how often a lot sells is the SELLS column's. Every
-- other row keeps its line.
function GC.Sniper._UpInNotes(deal)
  return GC.Sniper._Board() == "items" and type(deal) == "table" and not deal.pinPlaceholder
end

-- `bare`: the short form GC.Sniper._FitRowName falls back to when the name and the whole line take
-- more than two lines (the buy window open narrows the list): the item level and how many are up,
-- without the kind (owner's screenshot, 2026-12-01: no line at all under any row).
local baseNotes = GC.Sniper._RowNotes
function GC.Sniper._RowNotes(deal, bare)
  if not (deal and deal.itemID and GC.Sniper._UpInNotes(deal)) then return baseNotes(deal, bare) end
  local info = C_Item and C_Item.GetItemInfo and GC.DealWeek.Info(C_Item.GetItemInfo(deal.itemID)) or nil
  if bare and info then info = { level = info.level } end
  return GC.Sniper._UnderName(GC.DealWeek.UnderName(info, deal.avail or deal.qty), deal.itemID)
end

-- A gear row priced for one version of the piece (GC.ForeverDeals._LiveRow's "Under market" row:
-- `version` is the bonus key of the lots it was measured against) is named, shown and linked as
-- that version. Named for the bare item, an Aboriginal Sash row at 3s50 against a 49s median did
-- not say which of the nine versions on the browse, 3s50 to 99s99, it meant (owner, 2026-11-25).
-- The item string is the HERO tab's (GC.ForeverGear.ItemString), whose name and stats are the full
-- link's (HERO probe P2, 13.11). "0", a version with no bonus, is the bare item.
function GC.Sniper._DealItemString(deal)
  local version = type(deal) == "table" and deal.version or nil
  if type(version) ~= "string" or version == "0" or not version:find("^%d[%d%.]*$")
      or type(deal.itemID) ~= "number" or not (GC.ForeverGear and GC.ForeverGear.ItemString) then
    return nil
  end
  return GC.ForeverGear.ItemString(deal.itemID, { bonus = version })
end

-- DEALS' ITEMS board narrowed to kinds of item (Core/ForeverKinds.lua): a menu at the right end of
-- the board tabs, in the slot of retail's "Only what I lack", which Forever never shows. A player
-- asked for weapons, armor, recipes and so on, several at once (Discord, 09.12.2026). The menu only
-- writes the save: the board is built again (GC.ForeverDeals' foldChanged) and the gear loop starts
-- a round of the new choice (UI/SniperGearLoop_Camelot.lua) on their own clocks.
local Kinds = GC.ForeverKinds

local function kindLabel(kind)
  if kind == "weapons" then return GC.L["Weapons"] end
  if kind == "cloth" then return GC.L["Cloth"] end
  if kind == "leather" then return GC.L["Leather"] end
  if kind == "mail" then return GC.L["Mail"] end
  if kind == "rest" then return GC.L["Plate and other armor"] end
  if kind == "recipes" then return GC.L["Recipes"] end
  if kind == "pets" then return GC.L["Pets"] end
  return GC.L["Other items"]
end

-- What the button says (Kinds.Face): everything, the one kind ticked, or how many are.
local function faceText(face)
  if face == "all" then return GC.L["All items"] end
  if type(face) == "number" then return GC.L["%d kinds"]:format(face) end
  return kindLabel(face)
end

local function kindsSave()
  local scan = GC.ForeverScan
  return scan and scan.Prefs and scan.Prefs() or nil
end

local function sniperSettings()
  return GC.db and GC.db.settings and GC.db.settings.sniper
end

-- A minimum profit picked on the board itself: the save SETTINGS writes, and what SETTINGS does after.
local function setMinimum(board, copper)
  if not GC.ForeverDeals.SetMinimum(board, copper) then return end
  if GC.Sniper.OnSettingsChanged then GC.Sniper.OnSettingsChanged() end
  GC.Sniper._PaintBoardChips()
end

local function openKinds(button)
  local menu = _G.MenuUtil
  if not (menu and menu.CreateContextMenu) then return end
  local text = GC.Util.ClientText
  menu.CreateContextMenu(button, function(_, root)
    root:CreateTitle(text(GC.L["Show on ITEMS"]))
    for _, kind in ipairs(Kinds.LIST) do
      -- A checkbox keeps the menu open (MenuResponse.Refresh): several kinds in one visit.
      root:CreateCheckbox(text(kindLabel(kind)),
        function() return Kinds.Ticked(kindsSave())[kind] == true end,
        function()
          if Kinds.Toggle(kindsSave(), kind) then GC.Sniper._PaintBoardChips() end
        end)
    end
    root:CreateButton(text(GC.L["Show everything"]), function()
      Kinds.TickAll(kindsSave())
      GC.Sniper._PaintBoardChips()
    end)
    -- ITEMS' minimum profit, which stood in SETTINGS alone: a player raised it once, forgot it, and
    -- read an empty board as a broken one (2026-12-16).
    root:CreateTitle(text(GC.L["Min profit per item"]))
    for _, copper in ipairs(GC.ForeverDeals.MinimumChoices("items")) do
      root:CreateRadio(text(GC.Util.PlainMoney(copper)),
        function() return GC.ForeverDeals.MinimumProfit(sniperSettings(), "items") == copper end,
        function() setMinimum("items", copper) end)
    end
  end)
end

-- The button as wide as its widest face in the player's language, with `suffix` after each: the row
-- is laid out once for it, and again when the suffix changes.
local function fitKinds(button, suffix)
  local faces = { faceText("all") }
  for _, kind in ipairs(Kinds.LIST) do faces[#faces + 1] = kindLabel(kind) end
  for n = 2, #Kinds.LIST - 1 do faces[#faces + 1] = faceText(n) end
  if suffix ~= "" then
    for i, face in ipairs(faces) do faces[i] = GC.Util.Upper(face) .. suffix end
  end
  button:FitLabels(faces, 96)
end

local function makeKindsButton(owner, retail)
  local button = GC.Theme.Button(owner.boardChips.items, "ghost", "plaque")
  button:SetSize(150, retail:GetHeight())
  button:SetUppercase(true)
  button:SetScript("OnClick", function(self) openKinds(self) end)
  -- HookScript: the kit's button keeps its own hover on OnEnter and OnLeave.
  button:HookScript("OnEnter", function(self)
    local tip = _G.GameTooltip
    if not tip then return end
    tip:SetOwner(self, GC.Theme.TooltipAnchor and GC.Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
    tip:SetText(GC.Util.ClientText(GC.L["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."]),
      1, 1, 1, 1, true)
    local white = GC.Kit.Tokens.blizzard.tipWhite
    tip:AddLine(GC.Util.ClientText(GC.L["The least profit a piece has to make is picked here too. Now: %s."]:format(
      GC.Util.PlainMoney(GC.ForeverDeals.MinimumProfit(sniperSettings(), "items")))), white[1], white[2], white[3], true)
    tip:Show()
  end)
  button:HookScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  return button
end

-- The button under the empty board's words (GC.Sniper._UpdateEmptyState) while the board's minimum
-- profit is what keeps deals off it: "Show deals from 10s". Painted with the tabs, on the auction
-- house ticker, never in a render (refreshRows says why); the words are written again when what it
-- offers changes, since a sighting the minimum turned away renders nothing.
local function paintEmptyAction(owner)
  local words = owner.emptyText
  if not (words and owner.scroll and GC.Sniper._LowerMinimum) then return end
  local board = GC.Sniper._Board()
  local target = words:IsShown() and GC.Sniper._LowerMinimum() or nil
  local button = owner.emptyAction
  if target and not button then
    button = GC.Theme.Button(owner.scroll, "primary", "plaque")
    button:SetSize(150, 26)
    button:SetPoint("TOP", words, "BOTTOM", 0, -12)
    button:SetScript("OnClick", function(self)
      if self.target then setMinimum(self.board, self.target) end
    end)
    button:HookScript("OnEnter", function(self)
      local tip = _G.GameTooltip
      if not (tip and self.target) then return end
      tip:SetOwner(self, GC.Theme.TooltipAnchor and GC.Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
      tip:SetText(GC.Util.ClientText(GC.L["Sets this board's minimum profit to %s. You can change it in Settings at any time."]:format(
        GC.Util.PlainMoney(self.target))), 1, 1, 1, 1, true)
      tip:Show()
    end)
    button:HookScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    owner.emptyAction = button
  end
  if not button then return end
  if button.target ~= target or button.board ~= board then
    button.target, button.board = target, board
    if target then
      local label = GC.L["Show deals from %s"]:format(GC.Util.PlainMoney(target))
      button:SetLabel(label)
      button:FitLabels({ label }, 150)
    end
    button:SetShown(target ~= nil)
    -- The scan's ring hangs under the words: under the button while it is up.
    if owner.emptySpinner then
      owner.emptySpinner:ClearAllPoints()
      owner.emptySpinner:SetPoint("TOP", target and button or words, "BOTTOM", 0, -16)
    end
  end
  local found = target and GC.ForeverDeals.UnderMinimum(board) or nil
  if owner._emptyFound ~= found then
    owner._emptyFound = found
    if words:IsShown() then GC.Sniper._UpdateEmptyState(0) end
  end
end

-- The slot's paint (GC.Sniper._PaintBoardChips): the kinds button in it whenever it is not already,
-- up on ITEMS alone, saying what the board shows and lit while something is unticked.
function GC.Sniper._PaintBoardToggle(owner)
  if not (Kinds and owner.lackToggle) then return end
  local button = owner.kindsButton
  if owner.lackToggle ~= button then
    button = button or makeKindsButton(owner, owner.lackToggle)
    owner.kindsButton = button
    owner.lackToggle:Hide()
    owner.lackToggle = button
    owner._boardRowLayout = nil
  end
  local ticked = Kinds.Ticked(kindsSave())
  if GC.Sniper._Board() == "items" then button:Show() else button:Hide() end
  -- A minimum raised over the built-in one is on the button's face, "ALL ITEMS · 40s+". The face is in
  -- capitals by itself then: the button's own would write the amount "40S+".
  local minimum = GC.ForeverDeals.MinimumProfit(sniperSettings(), "items")
  local raised = minimum > GC.ForeverDeals.C.MIN_PROFIT_COPPER
  local suffix = raised and " · " .. GC.Util.PlainMoney(minimum) .. "+" or ""
  if button.kindsSuffix ~= suffix then
    button.kindsSuffix, button.kindsFace = suffix, nil
    button:SetUppercase(not raised)
    fitKinds(button, suffix)
    owner._boardRowLayout = nil -- another width
  end
  local face = faceText(Kinds.Face(ticked))
  if raised then face = GC.Util.Upper(face) .. suffix end
  if button.kindsFace ~= face then
    button.kindsFace = face
    button:SetLabel(face)
  end
  button:SetVariant((raised or Kinds.Narrowed(ticked)) and "active" or "ghost")
  paintEmptyAction(owner)
end
