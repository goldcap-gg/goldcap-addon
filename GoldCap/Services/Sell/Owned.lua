-- The player's own auctions, for the Sell tab: the query for them, filing each under the key it
-- posts under, and the events that say one went up, changed or was cancelled. Moved from
-- UI/SellFrame.lua as it was.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Bags, Compose, Owned, Walk, Post = GC.SellQuotes, GC.SellBags, GC.SellCompose, GC.SellOwned,
  GC.SellWalk, GC.SellPost
local exact, context, activeScope, itemName = GC.SellUtil.exact, GC.SellUtil.context, GC.SellUtil.activeScope,
  GC.SellUtil.itemName

-- How long after the read that made the lots the same list is the same answer again, in seconds
-- (GC.Sell.OnOwnedAuctions). The client's second answer came 0.09-0.12 s after the first.
local TWIN_READ = 1

-- The client's owned rows are plain data: numbers, strings and booleans, the item key a table one
-- level down. A copy to hold until the next read, and whether two reads say the same, row for row.
local function copyRows(value)
  if type(value) ~= "table" then return value end
  local copy = {}
  for key, inner in pairs(value) do copy[key] = copyRows(inner) end
  return copy
end

local function sameRows(left, right)
  if left == right then return true end
  if type(left) ~= "table" or type(right) ~= "table" then return false end
  for key, value in pairs(left) do
    if not sameRows(value, right[key]) then return false end
  end
  for key in pairs(right) do
    if left[key] == nil then return false end
  end
  return true
end

function Owned.Request()
  if C_AuctionHouse and C_AuctionHouse.QueryOwnedAuctions and GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen() then
    -- Nor while a post or a cancel of ours waits for its answer: from behind the throttle the query
    -- throws it away (Walk.Advance). The once-a-second Tick sent one 0.2 s after a press (owner's
    -- journal, 2026-12-05).
    if Walk.PostOrCancelOut() or not Quotes.driver.isReady() then return false, true end
    if GC.Util and GC.Util.Trace then GC.Util.Trace("sell: QueryOwnedAuctions") end
    GC.SellJournal.Note("owned-asked", "flag=" .. (GC.Util and GC.Util.ThrottleState and GC.Util.ThrottleState() or "?"))
    C_AuctionHouse.QueryOwnedAuctions({})
    if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("owned") end
    S.refresh.sent = (S.refresh.sent or 0) + 1
    return true, false
  end
  return false, false
end


function Owned.OnReady()
  -- The tab not on screen composes nothing for its lots, as the visit that asked for them composed
  -- nothing (GC.Sell.Refresh): a whole compose is 33-83 ms on the owner's save. The lots themselves
  -- are read already (GC.Sell.OnOwnedAuctions above), for DEALS' held count; the rows are composed
  -- when the tab is shown. A read that changed nothing composes nothing either: the client answers
  -- one query twice with the same list (GC.Sell.OnOwnedAuctions below keeps its lots).
  if not Walk.Parked() and not Compose.Current() then
    Compose.Positions()
    View.render()
  end
  if S.refresh.phase == "owned" then
    -- Progress is stamped ONLY by the phase that was actually waiting for this. OWNED_AUCTIONS_
    -- UPDATED and AUCTION_CANCELED fire on their own schedule -- a lot expiring, a cancel from
    -- the Blizzard panel -- and stamping on every one of them fed the watchdog while a pricing
    -- phase sat wedged on a request that never came back, which is the one thing the watchdog
    -- exists to catch.
    Walk.MarkProgress()
    Walk.Begin()
  end
end


-- GetOwnedAuctions does not report whether an auction is a commodity, so keyForLot saw
-- isCommodity = nil and filed every owned lot under an item-style key built from itemKey's
-- item level. A commodity bought as `commodity:12363` therefore listed itself as
-- `item:12363:10:0:0`: two positions for one item, the purchase holding no listings and the
-- listing holding no cost. On screen that read as "x5 in your bags, not listed" while the
-- Blizzard auctions panel showed those same five on sale.
--
-- GetItemKeyInfo is the authority on that flag -- the quote driver (Services/Sell/Quotes.lua) already relies on it --
-- so classify here, where the API is reachable, and leave NormalizeOwnedLots pure.
--
-- Asking GetItemKeyInfo alone was not enough: it answers nil until the client has cached that
-- key, and a lot left unclassified files itself under an `item:...` key while the SAME item's
-- bag stock -- classified from the remembered answer in GC.db.commodityByItem (classifyBagItem in
-- Services/Sell/Bags.lua) -- files under `commodity:...`. Two rows for one item, the listing holding no stock
-- and the stock reading "not on hand"; and when the lot was later re-classified, the repost
-- pin stopped matching and the tab announced "Lot cancelled; wait for it to return to bags"
-- about a lot that was still live. So: read the remembered answer first, and write every fresh
-- answer back into it, exactly as the bag classifier does.
--
-- A sold row of gear is named here too (`itemName`), for SOLD OUT and the banner: by its link, else
-- by its item key, which Blizzard's own list names it by (AuctionHouseUtil's
-- GetDisplayTextFromOwnedAuctionData). On WoW: Forever that name has the suffix, the item's has not.
local function nameSold(auction)
  local link = auction.itemLink
  local name = type(link) == "string" and link:match("|h%[(.-)%]|h") or nil
  if (name == nil or name == "") and auction.itemKey and C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
    local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, auction.itemKey)
    name = ok and type(info) == "table" and info.itemName or nil
  end
  return type(name) == "string" and name ~= "" and name or nil
end

function Owned.Classify(auctions)
  local cache = Bags.CommodityKinds()
  for _, auction in ipairs(auctions or {}) do
    local itemID = auction.itemID or (auction.itemKey and auction.itemKey.itemID)
    if auction.isCommodity == nil and type(itemID) == "number" then
      local remembered = cache and cache[itemID]
      if remembered ~= nil then
        auction.isCommodity = remembered
      elseif auction.itemKey and C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo then
        local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, auction.itemKey)
        if ok and type(info) == "table" and info.isCommodity ~= nil then
          auction.isCommodity = info.isCommodity == true
          if cache then cache[itemID] = auction.isCommodity end
        end
      end
    end
    if auction.status == GC.SellPositions.AUCTION_SOLD and auction.isCommodity == false then
      auction.itemName = nameSold(auction)
    end
    -- What the next ITEM_KEY_ITEM_INFO_RECEIVED has to re-run for: a lot nobody can key yet.
    if type(itemID) == "number" then
      if auction.isCommodity == nil then
        S.ownedAwaitingKind[itemID] = true
      else
        S.ownedAwaitingKind[itemID] = nil
      end
    end
  end
  return auctions
end


-- Lots this tab has cancelled, by auction ID: `{ at = when the cancel was sent, confirmed =
-- whether the server said so }`. A lot in here is left out of every list this tab reads.
--
-- It exists because the tab used to wait, holding every render, until it SAW the lot leave
-- C_AuctionHouse.GetOwnedAuctions() -- and that is a cache only a new QueryOwnedAuctions
-- refreshes, so straight after a cancel it still holds the lot the server has just removed.
-- Seen in game (twice) as a tab that went dead after the confirming click: the lot still
-- listed, its button greyed at "Cancel lot?", no row opening, the panel refusing to shut, until
-- the cancel's own 30-second timeout -- or a trip to another tab, which re-queries. Nothing is
-- waited for any more: the moment CancelAuction is sent the arm is let go (Post.CancelSent) and
-- the lot stops being shown. AUCTION_CANCELED confirms it when the client sends one; an auction
-- ID is never reused, so a confirmed entry stands for the session. One that nothing confirmed
-- is given SENT_WAIT seconds, after which a list that still holds the lot is believed instead:
-- the cancel did not go through, the lot comes back and the tab says so.
GC.Sell.cancelledLots = {}
-- How long a cancel nothing confirmed is believed over a list that still holds the lot.
GC.Sell.CANCEL_SENT_WAIT = 15

-- Whether a cancel from a row's own button is on its way: `onRow` lots stay listed, their button
-- turning, until the answer (UI/Sell/Sold.lua).
function GC.Sell.CancelPending(auctionID)
  local lot = auctionID ~= nil and GC.Sell.cancelledLots[auctionID] or nil
  return lot ~= nil and lot.onRow == true and not lot.confirmed
end

-- Lots an AUCTION_CANCELED named that this tab did not cancel, by auction ID: the time it came.
-- WoW: Forever sends that event for a lot that stays listed (owner's save, 2026-11-22: Shellfish
-- 214319252 posted at 11:57, "cancelled" at 12:00 with nobody cancelling it, and still listed with
-- 45 left hours later; Lodestone 220205570 the same). Believed on the spot, it hid the lot from
-- MY LOTS until /reload, put its sales under SOLD OUT and booked its deposit as lost. So such a
-- claim waits for the next read that answers a query (asked for here): a lot that read still lists
-- was not cancelled, one it no longer lists was, and only then is the cancel booked (SettleCancel).
-- It sends the event for a lot somebody bought too (owner's save, 2026-12-15: Disciple's Pants
-- 656104071): one the read shows sold was not cancelled either (soldWhole).
GC.Sell.claimedCancels = {}

-- Whether `soldQty` units, what the list shows sold of `auctionID` with nothing of it still up, are
-- all that went up. Fewer, and the rest was cancelled: the sold part stays in the list. Posted is
-- the post's record, else what the last read held live and sold; with neither, it sold.
local function soldWhole(auctionID, soldQty)
  if not soldQty then return false end
  local posted = GC.ForeverDeposits and GC.ForeverDeposits.PostedQuantity(auctionID)
  if not posted then
    for _, lot in ipairs(S.ownedLots or {}) do
      if lot.auctionID == auctionID then posted = lot.quantity + (lot.soldQty or 0) end
    end
  end
  return posted == nil or soldQty >= posted
end

-- What a cancel the server answered costs, once it is certain: the deposit's ledger row on WoW:
-- Forever (Core/ForeverDeposits.lua) and the stamp on the saved owned list. Before a read drops the
-- lot from that list, which GC.Sell.OwnedLot reads it from.
function GC.Sell.SettleCancel(auctionID)
  local scope = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context()
  if GC.ForeverDeposits and scope then
    local lot = GC.Sell.OwnedLot(auctionID)
    GC.ForeverDeposits.Cancelled(auctionID, lot, lot and GC.Sell.LotForfeit(lot), scope, time())
  end
  if GC.Data and GC.Data.MarkOwnedLotCancelled and scope then
    GC.Data.MarkOwnedLotCancelled(GC.db, auctionID, scope, time())
  end
end

-- Returns the auction ID of a cancel this tab sent that the event settles (the event's own, or the
-- one cancel waiting), or nil: no lot, or a lot this tab did not cancel (held in claimedCancels).
function GC.Sell.OnAuctionCanceled(auctionID)
  GC.SellJournal.Note("auction-cancelled", tostring(auctionID))
  local lots = GC.Sell.cancelledLots
  if not exact(auctionID) or auctionID <= 0 then
    -- An event that names no lot answers the one cancel still waiting, when there is exactly
    -- one; with none, or several, it concludes nothing.
    local waiting
    for id, lot in pairs(lots) do
      if not lot.confirmed then
        if waiting then return end
        waiting = id
      end
    end
    auctionID = waiting
  end
  if not auctionID then return end
  if lots[auctionID] == nil then
    GC.Sell.claimedCancels[auctionID] = time()
    S.ownedAnswerEmpty = nil -- an empty answer from before the event says nothing about it
    Owned.Request()
    return nil
  end
  lots[auctionID] = { at = time(), confirmed = true }
  if S.cancelOut and S.cancelOut.auctionID == auctionID then Post.CancelAnswered("cancelled") end
  View.status(GC.L["Lot cancelled; wait for it to return to bags"])
  return auctionID
end

-- The lot `auctionID` was, as the saved owned list last read it (GoldCapDB.ownedLots,
-- GC.Data.RecordOwnedLots): this character's and region's newest row of it, cancelled or not, as
-- { auctionID, itemID, quantity, itemName, positionKey }, positionKey only for a commodity (an
-- item's depends on a variant the row does not keep). nil when the list never held it. Read for a
-- cancel the server answered (Core/Init.lua's AUCTION_CANCELED), whoever sent it.
function GC.Sell.OwnedLot(auctionID)
  local rows = type(GC.db) == "table" and GC.db.ownedLots
  local scope = context()
  if type(rows) ~= "table" or not exact(auctionID) or auctionID <= 0 or type(scope) ~= "table" then return nil end
  local newest
  for _, row in ipairs(rows) do
    if type(row) == "table" and row.auctionID == auctionID and row.char == scope.char and row.region == scope.region
        and exact(row.itemID) and row.itemID > 0 and exact(row.quantity) and row.quantity > 0
        and (not newest or (row.seenAt or 0) > (newest.seenAt or 0)) then
      newest = row
    end
  end
  if not newest then return nil end
  local name
  if C_Item and C_Item.GetItemNameByID then
    local ok, read = pcall(C_Item.GetItemNameByID, newest.itemID)
    if ok and type(read) == "string" and read ~= "" then name = read end
  end
  return { auctionID = auctionID, itemID = newest.itemID, quantity = newest.quantity, itemName = name,
    positionKey = newest.isCommodity == true and ("commodity:" .. newest.itemID) or nil }
end

-- An answer of the auction house onto the player's own listed lots it is THE BOOK of: `kind`
-- ("item" or "commodity") and `quoteID` say which search it answers (an item ID, or a variant's own
-- key, Services/Sell/Quotes.lua), and each lot of a position priced by that search
-- (`quoteKey or itemID`, the rule decoratePosition reads quotes by) takes what stands under and at
-- its price (GC.SellViewModel.RivalFacts) on its saved row (GC.Data.RecordRivalFacts), for
-- goldcap.gg. A lot of one variant sits on a position searched by its own key (SellPositions'
-- `quoteKey`: a random suffix, a level, a species), so an answer for "of the Bear" never stamps a
-- lot "of the Owl", and the bare item's answer never stamps a variant's lot.
function Owned.StampRivals(kind, quoteID, levels)
  if quoteID == nil or type(levels) ~= "table" then return end
  if not (GC.Data and GC.Data.RecordRivalFacts and GC.SellViewModel and GC.SellViewModel.RivalFacts) then return end
  local scope = context()
  if not scope then return end
  local prefix = kind == "commodity" and "commodity:" or "item:"
  local facts, any = {}, false
  for _, position in ipairs(S.positions or {}) do
    if (position.quoteKey or position.itemID) == quoteID and type(position.positionKey) == "string"
        and position.positionKey:sub(1, #prefix) == prefix then
      for _, lot in ipairs(position.ownedLots or {}) do
        if exact(lot.auctionID) then
          local fact = GC.SellViewModel.RivalFacts(levels, lot.unitPrice)
          if fact then facts[lot.auctionID], any = fact, true end
        end
      end
    end
  end
  if any then GC.Data.RecordRivalFacts(GC.db, facts, scope, time()) end
end

-- `answered`: the read answers a query (OWNED_AUCTIONS_UPDATED, Core/Init.lua). The other callers
-- re-read the client's cache, which a query alone refreshes, so a lot posted since may be missing.
function GC.Sell.OnOwnedAuctions(answered)
  local auctions = C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions and C_AuctionHouse.GetOwnedAuctions() or {}
  GC.SellJournal.Note("owned", answered and "answered" or "read", "lots=" .. #auctions)
  -- The rows as the client gave them, for the holdings record below: `auctions` loses the lots
  -- whose cancel is on its way, which are still the player's until they come back.
  local roster = auctions
  -- A cancel nobody here sent is settled by the first answered read after it (claimedCancels). Not
  -- by an empty one alone: as the auction house opens, the first of a query's two answers holds no
  -- lot and the second, 0.1 s on, all of them (owner's journal, 2026-12-15: 0, then 44). A list that
  -- is empty indeed answers empty twice.
  if answered then
    local believed = #auctions > 0 or S.ownedAnswerEmpty
    S.ownedAnswerEmpty = #auctions == 0
    if believed and next(GC.Sell.claimedCancels) then
      local listed, sold = {}, {}
      for _, auction in ipairs(auctions) do
        local id = auction.auctionID
        if auction.status ~= GC.SellPositions.AUCTION_SOLD then listed[id] = true
        else sold[id] = (sold[id] or 0) + (exact(auction.quantity) and auction.quantity or 1) end
      end
      for auctionID in pairs(GC.Sell.claimedCancels) do
        GC.Sell.claimedCancels[auctionID] = nil
        if not listed[auctionID] and not soldWhole(auctionID, sold[auctionID]) then GC.Sell.SettleCancel(auctionID) end
      end
    end
  end
  -- WoW: Forever (Core/ForeverDeposits.lua, which only GoldCap_Camelot.toc loads): a recorded lot a
  -- read of the whole list shows sold, or no longer holds before its end, joins no lot that comes
  -- back. The whole roster, before the cancels on their way are left out below, and with them named.
  -- The client may hand the list over in parts (HasFullOwnedAuctionResults false; Blizzard's own
  -- list shows the results as still coming), and a part says nothing of the lots it leaves out. In
  -- the owner's save (2026-11-29) 241 of 271 recorded posts were marked gone, 207 of them seen
  -- listed afterwards, and one was marked by a read in the same second as a whole read that listed
  -- it. Only an explicit false holds a read back, as for a client without the call.
  -- The list is the open house's: Blackwater's lots at the neutral auction house, never the
  -- faction house's (Core/ForeverScan.lua's Neutral).
  local neutral = answered and GC.ForeverScan and GC.ForeverScan.Neutral and GC.ForeverScan.Neutral()
  if answered and GC.ForeverDeposits then
    local full = C_AuctionHouse.HasFullOwnedAuctionResults
    if not (type(full) == "function" and full() == false) then
      local scope = context()
      if scope then scope.neutral = neutral end
      GC.ForeverDeposits.OnOwnedRoster(auctions, scope, time(), GC.Sell.cancelledLots)
    end
  end
  do
    local live, returned = {}, false
    for _, auction in ipairs(auctions) do
      -- A sold row is no listing, so a cancel says nothing about it: a part-sold lot keeps its sold
      -- part under the same auctionID after its remainder is cancelled (one auctionID, two rows:
      -- NormalizeOwnedLots). Held to the cancel, that row read as the lot still listed, and fifteen
      -- seconds on the tab said "the cancel did not go through" about a cancel that had.
      local sold = auction.status == GC.SellPositions.AUCTION_SOLD
      local lot = not sold and GC.Sell.cancelledLots[auction.auctionID] or nil
      if lot and not lot.confirmed and time() - lot.at > GC.Sell.CANCEL_SENT_WAIT then
        GC.Sell.cancelledLots[auction.auctionID], lot, returned = nil, nil, true
      end
      if not lot or lot.onRow and not lot.confirmed then live[#live + 1] = auction end
    end
    auctions = live
    if returned then
      Compose.CancelQueue() -- a lot that stayed on screen changes no row below, so nothing composes
      View.status(GC.L["The cancel did not go through: the lot is still listed"])
    end
  end
  -- The client answers one QueryOwnedAuctions twice, 0.1 s apart and with the same list (probe,
  -- 2026-12-11: one query and two answers, every time, on both games), and each answer composed
  -- the tab whole, a 45 ms frame on WoW: Forever and 25-36 ms on retail. A read within TWIN_READ
  -- seconds of the one that made the lots, the same row for row, keeps those lots, so
  -- Owned.OnReady can tell that nothing the compose reads moved (Compose.Current). No longer than that: a compose reads more than the lots and the bags,
  -- the market figures among them (WoW: Forever's payload settles on the house only once the
  -- auction house is open), and an answer that came later composed what those had become. Only
  -- while they are still the lots, too: a compose drops a lot past its end (Compose.LiveLots), and
  -- a cancel's click and a key answer read the lots anew (Cancel.lua, GC.Sell.OnItemKeyInfo).
  local rows, clock = Owned.Classify(auctions), _G.GetTime and _G.GetTime() or 0
  if not (S.ownedRows and S.ownedLots == S.ownedRowsLots and clock - S.ownedRowsAt <= TWIN_READ
      and sameRows(rows, S.ownedRows)) then
    S.ownedLots, S.soldLots = GC.SellPositions.NormalizeOwnedLots(rows, time())
    S.ownedRows, S.ownedRowsLots, S.ownedRowsAt = copyRows(rows), S.ownedLots, clock
  end
  if GC.SoldLots then GC.SoldLots.Stamp(S.soldSeen, S.soldLots, time(), S.soldReadAt) end
  S.soldReadAt = time()
  S.ownedRead = true
  if answered then S.ownedAnswered, S.ownedThisVisit = true, true end
  local scope = context()
  -- My-auctions (docs/superpowers/specs/2026-09-06-my-auctions-design.md): the roster this
  -- read just produced is the roster the companion uploads, unchanged. No second query.
  if GC.Data and GC.Data.RecordOwnedLots and scope then
    GC.Data.RecordOwnedLots(GC.db, S.ownedLots, scope, time())
  end
  -- What this character has up, for goldcap.gg's holdings (Core/HoldingsRecord.lua): from an
  -- answered, whole read only, so a cached read never replaces a good reading with an empty one. Nor
  -- does Blackwater's list, which says nothing of what is up at home.
  if answered and not neutral and GC.HoldingsRecord and GC.CraftQueue and scope then
    pcall(function()
      local whole = C_AuctionHouse.HasFullOwnedAuctionResults
      if type(whole) == "function" and whole() == false then return end
      GC.HoldingsRecord.Record(scope.char, scope.region, "auctions", GC.CraftQueue.SumListed(roster), true, time())
    end)
  end
  if GC.Acquisitions and GC.Acquisitions.ObserveOwnedPosition and scope then
    for _, lot in ipairs(S.ownedLots) do
      -- `lot.unitPrice` is what this position stands at on the auction house right now, and it
      -- is the only thing that can later tell one quality rank of a reagent from another when a
      -- mail invoice names both -- see GC.Acquisitions.WasListedAt.
      GC.Acquisitions.ObserveOwnedPosition(lot.positionKey, lot.itemID, itemName(lot.itemID),
        scope.char, scope.region, time(), lot.unitPrice)
    end
    -- Pure composition is allowed to display a currently unique variant, but
    -- it must never make that inference durable.  The controller has the
    -- current owned-lot evidence and has just persisted matching activity, so
    -- it may ask the explicit fail-closed binding API to bind an item-only
    -- legacy batch only when every candidate and activity agrees on one key.
    if GC.Acquisitions.BindItemOnly and GC.Acquisitions.GetActive then
      for _, batch in ipairs(GC.Acquisitions.GetActive(scope)) do
        if not batch.positionKey then
          local candidates = {}
          for _, lot in ipairs(S.ownedLots) do
            if lot.itemID == batch.itemID then
              candidates[#candidates + 1] = { positionKey = lot.positionKey, itemID = lot.itemID,
                character = scope.char, region = scope.region }
            end
          end
          if #candidates > 0 then GC.Acquisitions.BindItemOnly(batch.id, candidates, scope) end
        end
      end
    end
  end
  if S.repostingRow and S.repostPin then
    local pinnedScope, scopeKey = activeScope(S.repostPin.position)
    local stillOwned = pinnedScope and scopeKey == S.repostPin.scopeKey
    if stillOwned then
      stillOwned = false
      for _, lot in ipairs(S.ownedLots) do
        if lot.positionKey == S.repostPin.positionKey and lot.itemID == S.repostPin.itemID
            and lot.auctionID == S.repostPin.auctionID and lot.quantity == S.repostPin.quantity
            and lot.unitPrice == S.repostPin.listedUnit then
          stillOwned = true
          break
        end
      end
    end
    if not stillOwned then
      Post.DisarmRepost()
      View.status(GC.L["Lot cancelled; wait for it to return to bags"])
    end
  end
  Owned.OnReady()
end

function GC.Sell.OnItemKeyInfo(itemID)
  -- A lot this character owns was filed under a guessed key because the client could not say
  -- whether the item sells as a commodity. It can now: re-key the roster from the auctions the
  -- client is already holding (a local read, not a second query) so the listing and the bag
  -- stock land on the same row again.
  if S.ownedAwaitingKind[itemID] then
    S.ownedAwaitingKind[itemID] = nil
    if C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions and GC.SellPositions.NormalizeOwnedLots then
      S.ownedLots, S.soldLots = GC.SellPositions.NormalizeOwnedLots(
        Owned.Classify(C_AuctionHouse.GetOwnedAuctions() or {}), time())
      -- No read in between: a sold row keeps the date it had, a new one gets none.
      if GC.SoldLots then GC.SoldLots.Stamp(S.soldSeen, S.soldLots, time(), nil) end
      Compose.Positions()
      View.render()
    end
  end
  -- Stock the tab could not key without this answer is scanned again: it can be filed now.
  for _, waiting in ipairs(GC.Sell._waitingStock or {}) do
    if waiting.itemID == itemID then
      Compose.Positions()
      View.render()
      break
    end
  end
  local awaiting = S.refresh.awaiting
  if type(awaiting) == "string" then awaiting = GC.Sell._QuoteItemKey(awaiting) end
  if S.refresh.phase == "waiting_key" and awaiting == itemID then Walk.Advance() end
end
