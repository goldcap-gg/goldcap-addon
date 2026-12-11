-- A lot's cancel, the Sell tab's half of the Cancel lot click: what the click checks and pins
-- before the protected call its handler makes (UI/Sell/Dock.lua's onRepostClick -- nothing here
-- makes one), the arm and its deposit guard, the timeouts that give a row back, and what a sent
-- cancel owes the tab. The only widget it touches is the clicked row's own button, through the
-- button's methods, and never on the way to a protected call. Moved from Services/Sell/Post.lua
-- as it was; the functions stay on GC.SellPost, so every caller reaches them as before.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Compose, Owned, Walk, Post = GC.SellQuotes, GC.SellCompose, GC.SellOwned, GC.SellWalk, GC.SellPost
local exact, activeScope, exactRenderEntry = GC.SellUtil.exact, GC.SellUtil.activeScope,
  GC.SellUtil.exactRenderEntry

-- REPOST_ARM_SECONDS is the deposit guard: how long after the first click a confirming second
-- click does not count. It was 3, and three seconds of a greyed-out button that still reads
-- "Cancel lot?" is indistinguishable from a broken control -- reported from a live client as
-- "it glows like that for ages and then may not press at all". One second still defeats what
-- the guard is actually for, an accidental double-click, which lands inside half of it.
--
-- REPOST_TIMEOUT_SECONDS is the other half of that report. At 10 it gave a player seven usable
-- seconds to read "lose its deposit" and decide, after which the arm silently reverted to
-- "Repost" and the next click armed it all over again. Twenty leaves nineteen, and the window
-- still closes rather than staying armed across a render or a walk.
local REPOST_ARM_SECONDS, REPOST_TIMEOUT_SECONDS = 1, 20
-- The in-flight cancel is a SERVER round trip and gets its own, longer watchdog. It used to
-- share REPOST_TIMEOUT_SECONDS, so a cancel the auction house took more than ten seconds to
-- confirm was announced as "Cancel timed out" -- over a lot that had in fact been cancelled.
-- That is the worst thing this control can say: it tells the player the opposite of what
-- happened to their gold. Waiting longer before giving up is the honest side to err on.
local REPOST_CANCEL_TIMEOUT_SECONDS = 30
local repostArmToken = 0
-- How long a sent cancel keeps the next press of the run waiting. Its answer comes well inside it;
-- one that never comes must not stop the run.
local CANCEL_ANSWER_SECONDS = 5
-- The run is being pressed through while its last press is this young: the slot between two presses
-- is kept for the next one.
local RUN_PRESS_SECONDS = 3
-- A press on a row's own Cancel lot this soon after a cancel is the second half of a double click.
local DOUBLE_CLICK_SECONDS = 0.4
-- The run's next lots whose price is asked for ahead of their press, and how much of
-- SELL_QUOTE_ACTION_AGE a price must have left not to be.
local RUN_AHEAD, RUN_PRICE_LEFT = 3, 30

local function clock() return (_G.GetTime or time)() end

-- WoW: Forever only, nil elsewhere: what cancelling `lot` (one of GC.SellPositions' owned lots)
-- loses. First its deposit, which the auction house keeps ("You will lose your initial deposit by
-- canceling this auction.", CANCEL_AUCTION_CONFIRMATION). C_AuctionHouse.GetCancelCost is not
-- that deposit but what comes on top of it ("Canceling this auction will cost you your deposit
-- and:", CANCEL_AUCTION_CONFIRMATION_MONEY, shown once it is over 0; Auctionator reads it as a bid
-- standing on the lot), so the two are added. The client keeps no record of a live lot's deposit
-- (OwnedAuctionInfo carries none), so GoldCap's own record of the post comes first
-- (Core/ForeverDeposits.lua: what the post put up, its share for the units still listed: a lot can
-- sell in part). Without one it is quoted again at the duration
-- GoldCap posts the item at: its followed group's, else the setting (not one picked for the next
-- post, which is not this lot's); a lot posted at another is off by the difference. nil
-- when the deposit cannot be quoted: an item lot with no record and no stack of it in the bags. A
-- cancel fee the client will not read counts as none, which is every buyout-only lot, and GoldCap
-- posts no other.
function GC.Sell.LotForfeit(lot)
  if type(lot) ~= "table" or not GC.Sell.OnForever() then return nil end
  local deposit = GC.ForeverDeposits and GC.ForeverDeposits.DepositOf(lot.auctionID, lot.quantity) or nil
  if not deposit then
    local rule = GC.GroupRules and GC.GroupRules.durationByItem and GC.GroupRules.durationByItem[lot.itemID] or nil
    local duration = GC.Sell.PostDurationFor({ ruleDurationIndex = rule })
    deposit = GC.SellBags.Deposit({ positionKey = lot.positionKey, itemID = lot.itemID }, lot.quantity, duration)
  end
  if not deposit then return nil end
  local fee = 0
  if exact(lot.auctionID) and C_AuctionHouse and C_AuctionHouse.GetCancelCost then
    local ok, cost = pcall(C_AuctionHouse.GetCancelCost, lot.auctionID)
    if ok and exact(cost) then fee = cost end
  end
  return deposit + fee
end

-- What cancelling one lot of the queue (Core/CancelQueue.lua's entry) loses, for the run's confirm:
-- the deposit on WoW: Forever, GetCancelCost on retail. nil when it cannot be told.
function GC.Sell.CancelCost(entry)
  if GC.Sell.OnForever() then return GC.Sell.LotForfeit(entry) end
  if not (C_AuctionHouse and C_AuctionHouse.GetCancelCost) then return nil end
  return C_AuctionHouse.GetCancelCost(entry.auctionID)
end

-- WoW: Forever only: the deposit raising `lot` would put up again, the client's quote for its units
-- at the posting duration; nil where it cannot quote (an item with none of it in the bags).
function GC.Sell.RelistDeposit(lot)
  if type(lot) ~= "table" then return nil end
  return GC.SellBags.Deposit({ positionKey = lot.positionKey, itemID = lot.itemID }, lot.quantity)
end

local function restoreRepostRow(row)
  if not row then return end
  row.repostStage, row.repostReady = nil, nil
  if row.action then row.action:Enable(); row.action.helpKey = "Cancel lot"; row.action:SetLabel(GC.L["Cancel lot"]) end
end

function Post.DisarmRepost()
  local row = S.repostingRow
  S.repostingRow, S.repostPin = nil, nil
  repostArmToken = (repostArmToken or 0) + 1
  restoreRepostRow(row)
  Post.FlushDeferredRender()
  View.paintCancel()
end

-- Lets go of a lot's arm in the panel for a press that cancels another lot, without drawing anything:
-- no render runs ahead of the protected call, and what the arm held back is drawn after it.
function Post.DropArm()
  local row = S.repostingRow
  if not (row and row.repostStage == "armed") then return end
  S.repostingRow, S.repostPin = nil, nil
  repostArmToken = repostArmToken + 1
  restoreRepostRow(row)
end

-- The price a cancel is checked with. A live one; for a row's own button (`now` is "row"), whatever
-- price the row was last judged by, or the lot's own where that is gone: the player has the row in
-- front of them and has decided, and a price two minutes old is no reason to refuse the press. The
-- confirm's checks, in the same press, get the same one from the pin.
local function cancelQuote(row, auctionID, now)
  local position, held = row.position, S.repostingRow == row and S.repostPin or nil
  if held and held.direct then return held.quote end
  local quote = Quotes.Fresh(position)
  if quote or now ~= "row" then return quote end
  quote = GC.QuoteCache.Latest(S.quotes, position.quoteKey or position.itemID)
  if type(quote) == "table" and exact(quote.unit) and quote.unit > 0 then return quote end
  for _, lot in ipairs(position.ownedLots or {}) do
    if lot.auctionID == auctionID then return { unit = lot.unitPrice, at = time() } end
  end
end

-- Everything a Cancel lot click does before the protected call. A first click arms (the deposit
-- warning, REPOST_ARM_SECONDS before a confirm counts, the timeout) and returns nil; the
-- confirming click checks the pin against a fresh read of the player's own auctions, marks the
-- row "cancelling" and returns the pin and its scope for onRepostClick to cancel. Plain reads
-- and writes only on the way there. With `now` (the cancel run, ROW.runLot, or "row", a row's own
-- button, ROW.cancelNow) one press does both.
function Post.PrepareCancel(row, auctionID, now)
  local position = row.position
  if S.repostingRow and S.repostingRow ~= row then
    Post.DisarmRepost()
    View.status(GC.L["Previous repost selection cleared"])
    return
  end
  -- A cancel already on the wire is not a click target. Only nil (nothing armed) and "armed"
  -- are: a second click while the stage was "cancelling" fell straight past the armed branch
  -- below into the arm branch at the bottom and re-armed the very lot whose cancel the server
  -- was still working on.
  if row.repostStage ~= nil and row.repostStage ~= "armed" then
    View.status(GC.L["Cancelling lot…"])
    return
  end
  local quote = cancelQuote(row, auctionID, now)
  if not quote then
    if S.repostingRow == row then Post.DisarmRepost() end
    -- Previously this refreshed the quote and returned in silence, so a first click looked like
    -- a dead button. Say what is happening; the click that follows is the one that arms.
    View.status(GC.L["Fetching a fresh price for this lot. Press Cancel lot again in a moment"])
    Walk.RefreshFor(position, "click"); return
  end
  if row.repostStage == "armed" and not now then
    if not row.repostReady then return end
    local pin = S.repostPin
    if not exactRenderEntry(row, pin) then
      Post.DisarmRepost()
      View.status(GC.L["Repost confirmation expired"])
      return
    end
    local scope, scopeKey = pin and activeScope(pin.position) or nil, nil
    if scope then
      if GC.Acquisitions and GC.Acquisitions.ScopeKey then
        scopeKey = GC.Acquisitions.ScopeKey(pin.positionKey, scope)
      else
        scopeKey = table.concat({ scope.region, scope.char, pin.positionKey }, "\1")
      end
    end
    if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions and GC.SellPositions.NormalizeOwnedLots) then
      Post.DisarmRepost()
      View.status(GC.L["Repost confirmation expired"])
      return
    end
    -- A fresh, plain read of the server's own owned-auctions list -- auctionID, quantity, unit
    -- price -- and nothing else. Bag stock plays no part in whether a lot can be cancelled
    -- (final review C2), so this click no longer calls Compose.Positions()/Bags.Scan() at all:
    -- that used to run classifyBagItem -> C_AuctionHouse.IsSellItemValid on a bag location built
    -- fresh, right here, from the Blizzard mixin method cacheBagLocation's own comment (in Bags.lua,
    -- above Bags.LiveState) names -- for every unbound non-commodity bag stack, ahead of the protected
    -- CancelAuction in onRepostClick (UI/Sell/Dock.lua). Owned.Classify's own
    -- GetItemKeyInfo call is a plain C API, not a mixin method.
    local freshLots = GC.SellPositions.NormalizeOwnedLots(
      Owned.Classify(C_AuctionHouse.GetOwnedAuctions() or {}), time())
    S.ownedLots = freshLots
    local current
    for _, candidate in ipairs(freshLots) do
      if candidate.auctionID == pin.auctionID and candidate.positionKey == pin.positionKey
          and candidate.itemID == pin.itemID and candidate.quantity == pin.quantity
          and candidate.unitPrice == pin.listedUnit then
        current = candidate
        break
      end
    end
    if not exactRenderEntry(row, pin) or not scope or scopeKey ~= pin.scopeKey
        or pin.position ~= position or pin.positionKey ~= position.positionKey
        or pin.scopeKey ~= position.scopeKey or pin.itemID ~= position.itemID
        or not current
        or quote ~= pin.quote or quote.at ~= pin.quoteAt or quote.unit ~= pin.quoteUnit
        or not (C_AuctionHouse and C_AuctionHouse.CancelAuction) then
      Post.DisarmRepost()
      View.status(GC.L["Repost confirmation expired"])
      return
    end
    -- Plain field write only, before the call: row.repostStage = "cancelling" is what the
    -- re-entrancy guard at the top of this function reads. row.action:Disable() -- GoldCap Lua,
    -- runs its own OnDisable script -- moves after the call, with the recompose in
    -- Post.Cancelling (final review C3's "related" note on this same shape).
    row.repostStage = "cancelling"
    return pin, scope
  end
  local plan = GC.SellPositions.BuildRepostPlan(position, auctionID, { unit = quote.unit, fresh = true })
  local scope, scopeKey = activeScope(position)
  if not plan or not scope or type(row.renderEntryID) ~= "string" or row.renderEntryID == ""
      or plan.positionKey ~= position.positionKey or plan.scopeKey ~= position.scopeKey
      or plan.scopeKey ~= scopeKey or plan.itemID ~= position.itemID
      or not exact(plan.auctionID) or plan.auctionID <= 0 or plan.auctionID ~= auctionID
      or not exact(plan.quantity) or plan.quantity <= 0
      or not exact(plan.unitPrice) or plan.unitPrice <= 0 then
    View.status(GC.L["Cannot repost this lot"])
    return
  end
  local lot
  for _, candidate in ipairs(position.ownedLots or {}) do if candidate.auctionID == plan.auctionID then lot = candidate break end end
  if not lot or lot.quantity ~= plan.quantity or not exact(lot.unitPrice) or lot.unitPrice <= 0 then
    View.status(GC.L["Cannot repost this lot"])
    return
  end
  S.repostingRow, S.repostPin = row, { scopeKey = plan.scopeKey, positionKey = plan.positionKey, auctionID = plan.auctionID,
    itemID = plan.itemID, quantity = plan.quantity, listedUnit = lot.unitPrice,
    quoteAt = quote.at, quoteUnit = quote.unit, quote = quote, row = row, action = row.action,
    position = position, renderEntryID = row.renderEntryID, character = scope.char, region = scope.region,
    direct = now == "row" or nil }
  -- The run's own confirm was this lot's arm delay: on to the confirm's checks, nothing painted.
  if now then row.repostStage, row.repostReady = "armed", true; return Post.PrepareCancel(row, auctionID) end
  row.repostStage, row.repostReady = "armed", false
  row.action.helpKey = "Cancel lot?"; row.action:Disable(); row.action:SetLabel(GC.L["Cancel lot?"])
  -- With the amount where the client can quote it (WoW: Forever, GC.Sell.LotForfeit): "lose its
  -- deposit" said nothing about 99c on seven units listed at 40c (2026-11-06). Arming only: this
  -- click makes no protected call.
  local forfeit = GC.Sell.LotForfeit(lot)
  if forfeit then
    View.status((GC.L["Cancel this lot and lose its %s deposit. Click again to confirm"]):format(GC.Util.Money(forfeit)))
  else
    View.status(GC.L["Cancel this lot and lose its deposit. Click again to confirm"])
  end
  repostArmToken = repostArmToken + 1
  local token = repostArmToken
  if C_Timer and C_Timer.After then
    C_Timer.After(REPOST_ARM_SECONDS, function()
      if token == repostArmToken and S.repostingRow == row and row.repostStage == "armed" then
        row.repostReady = true; row.action:Enable()
        -- The cancel control mirrors this arm (see paintCancelButton); without this repaint it
        -- would stay disabled after the delay even though the row's own button just enabled.
        View.paintCancel()
      end
    end)
    C_Timer.After(REPOST_TIMEOUT_SECONDS, function()
      if token == repostArmToken and S.repostingRow == row and row.repostStage == "armed" then
        Post.DisarmRepost()
        View.status(GC.L["Repost confirmation expired"])
      end
    end)
  end
end

-- What a sent cancel owes the tab, run by onRepostClick straight after the call, once the
-- button is disabled.
function Post.Cancelling(row, pin, scope)
  -- ...nor over this cancel, held back behind the throttle like a post (GC.Util.RestartThrottleClock).
  if GC.Util and GC.Util.RestartThrottleClock then GC.Util.RestartThrottleClock("cancel sent") end
  -- Full recompose and its paints, now that the protected call is behind us: rebuilds
  -- `positions` from the fresh ownedLots already set above (and a fresh bag scan, safe here --
  -- no protected call follows in this click), and repaints the deck switch, queue and cancel
  -- buttons this click used to paint through Compose.Positions(true) before the call.
  Compose.Positions()
  -- WoW: Forever (Core/ForeverDeposits.lua, which only GoldCap_Camelot.toc loads): the lot and what
  -- it loses, for the server's AUCTION_CANCELED to write as a row. Here only, after the call.
  if GC.ForeverDeposits then
    local lot = { auctionID = pin.auctionID, itemID = pin.itemID, quantity = pin.quantity, positionKey = pin.positionKey }
    GC.ForeverDeposits.NoteCancel(lot, GC.Sell.LotForfeit(lot), time())
  end
  if GC.Data and GC.Data.MarkOwnedLotCancelled and scope then
    GC.Data.MarkOwnedLotCancelled(GC.db, pin.auctionID, scope, time())
  end
  View.status(GC.L["Cancelling lot…"])
  if C_Timer and C_Timer.After then
    local token = repostArmToken
    C_Timer.After(REPOST_CANCEL_TIMEOUT_SECONDS, function()
      if token == repostArmToken and S.repostingRow == row and row.repostStage == "cancelling" then
        Post.DisarmRepost()
        View.status(GC.L["Cancel timed out"])
      end
    end)
  end
end

-- Straight after a click that reached onRepostClick -- the lot's own button, the row's, the
-- dock's. If that click SENT the cancel, the pin has done its job: record the lot, let the arm
-- go (which releases every held render) and show the tab without it. See GC.Sell.cancelledLots
-- for why nothing here waits for the server. onRepostClick itself is untouched.
-- True when the click did send one. `onRow`, from a row's own button: the lot stays on screen until
-- the answer (GC.Sell.CancelPending).
function Post.CancelSent(onRow)
  if not (S.repostingRow and S.repostingRow.repostStage == "cancelling" and S.repostPin) then return false end
  local out = { auctionID = S.repostPin.auctionID, at = clock(), inQueue = S.repostPin.inQueue }
  S.cancelOut, S.cancelAt = out, out.at
  GC.SellJournal.Note("cancel-sent", out.auctionID, out.inQueue and "queued" or "direct")
  if C_Timer and C_Timer.After then
    -- Never answered: CANCEL NEXT lights again (Post.CancelOut stops counting it by the clock).
    C_Timer.After(CANCEL_ANSWER_SECONDS + 0.1, function()
      if S.cancelOut == out then View.paintCancel() end
    end)
  end
  GC.Sell.cancelledLots[out.auctionID] = { at = time(), onRow = onRow }
  S.refresh.ownedWanted = true -- ask for the listings again as soon as the throttle allows
  Post.DisarmRepost()
  GC.Sell.OnOwnedAuctions()
  if onRow then Compose.CancelQueue() end
  View.status(GC.L["Cancelling lot…"])
  return true
end

-- Whether a cancel of ours is sent and not yet answered. The client holds one message back behind
-- the throttle and throws it away when the next one is sent, so until then neither the run's next
-- press (UI/Sell/Dock.lua) nor anything else of this tab (Walk.PostOrCancelOut) sends. The arm's
-- own second used to be all that kept two cancels apart.
function Post.CancelOut()
  if S.repostingRow and S.repostingRow.repostStage == "cancelling" then return true end
  return S.cancelOut ~= nil and clock() - S.cancelOut.at < CANCEL_ANSWER_SECONDS
end

-- Whether the client still holds the last cancel back: another message would throw it out. One on the
-- wire holds nothing up, so a row's press right after it goes, and is the one held then.
function Post.CancelHeld()
  return Post.CancelOut() and (S.cancelOut == nil or S.cancelOut.inQueue == true)
end

function Post.CancelTooSoon()
  return Post.CancelHeld() or (S.cancelAt ~= nil and clock() - S.cancelAt < DOUBLE_CLICK_SECONDS)
end

-- The last cancel is answered or refused (`why`, for the journal): CANCEL NEXT lights.
function Post.CancelAnswered(why)
  local out = S.cancelOut
  if not out then return end
  S.cancelOut = nil
  GC.SellJournal.Note("cancel-answered", out.auctionID, why)
  View.paintCancel()
end

-- The throttle is ready again (GC.Sell.OnThrottleReady): the server has taken the cancel, unless the
-- client still holds it back.
function Post.CancelReady()
  if S.cancelOut and not S.cancelOut.inQueue then Post.CancelAnswered("ready") end
end

-- The client's one-message queue, as for a post (GC.Sell.OnThrottleQueued and the two after it in
-- Services/Sell/Post.lua); Core/Init.lua asks these first, and each answers whether the message was a
-- cancel's. Queued: fired inside the CancelAuction call, so before CancelSent.
function Post.CancelQueued()
  if not (S.repostingRow and S.repostingRow.repostStage == "cancelling" and S.repostPin) then return false end
  S.repostPin.inQueue = true
  return true
end

function Post.CancelLeftQueue()
  local out = S.cancelOut
  if not (out and out.inQueue) then return false end
  out.inQueue, out.at = nil, clock()
  GC.SellJournal.Note("cancel-left-queue", out.auctionID)
  View.paintCancel()
  return true
end

-- Thrown out by another message: it never reached the server, so the lot is still listed and goes
-- back to the queue, and to the run that confirmed it.
function Post.CancelDropped()
  local out = S.cancelOut
  if not (out and out.inQueue) then return false end
  GC.Sell.cancelledLots[out.auctionID] = nil
  Post.CancelAnswered("dropped")
  GC.Sell.OnOwnedAuctions()
  Compose.CancelQueue()
  View.status(GC.L["The cancel did not go through: the lot is still listed"])
  return true
end

-- AUCTION_HOUSE_SHOW_ERROR with a cancel on the wire: refused, or somebody else's error. Either way
-- the run goes on; the lot comes back by itself if the next read still lists it.
function Post.CancelRefused(errorCode)
  if S.cancelOut and not S.cancelOut.inQueue then Post.CancelAnswered("ah-error " .. tostring(errorCode)) end
end

-- Whether the player is cancelling lot after lot right now: through a confirmed run, or on the rows.
function Post.CancelRunning()
  local run, now = S.cancelRun, clock()
  return S.cancelAt ~= nil and now - S.cancelAt < RUN_PRESS_SECONDS
    or run ~= nil and run.stage == "running" and now - run.lastPressAt < RUN_PRESS_SECONDS
end

-- The pointer on a row's Cancel lot: the walk lets the slot go for the press that may follow. Behind
-- a price check the cancel waited 1.4 s in the client's queue (owner's journal, WoW: Forever,
-- 2026-12-11), and the next row's press had to wait with it. The scan's turn is not touched: with
-- no press, nothing would wake it again.
function Post.CancelHover()
  S.cancelHoverAt = clock()
end

function Post.KeepsSlot()
  return Post.CancelRunning() or (S.cancelHoverAt ~= nil and clock() - S.cancelHoverAt < RUN_PRESS_SECONDS)
end

-- Asks for the prices of the run's next lots before they are pressed. A cancel needs a price under
-- SELL_QUOTE_ACTION_AGE old, and on a tab of a hundred lots the walk does not come round that often:
-- the press said "Fetching a fresh price" and cancelled nothing (Discord, 2026-12-11).
function Post.PriceNextCancels()
  local run, at, seen, left = S.cancelRun, {}, {}, RUN_AHEAD
  if not run then return end
  for _, position in ipairs(S.positions) do
    if position.positionKey then at[position.positionKey] = position end
  end
  for _, entry in ipairs(S.cancelEntries) do
    local position = at[entry.positionKey]
    if left > 0 and position and not seen[entry.positionKey] and GC.CancelRun.Covers(run, entry) then
      seen[entry.positionKey], left = true, left - 1
      local quote = Quotes.Fresh(position)
      if not quote or time() - quote.at > GC.Sell.SELL_QUOTE_ACTION_AGE - RUN_PRICE_LEFT then
        Walk.Prefetch(position, "run", true)
      end
    end
  end
end
