-- The positions the Sell tab shows, composed from the bags, the player's own lots, the quotes and
-- the purchase records (Core/SellPositions.lua does the accounting), with the posting and cancel
-- queues derived from them and the count on the tab. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Bags, Compose = GC.SellQuotes, GC.SellBags, GC.SellCompose
local context, itemName = GC.SellUtil.context, GC.SellUtil.itemName
local SELL_QUOTE_ACTION_AGE = GC.Sell.SELL_QUOTE_ACTION_AGE

-- Stamped by Compose.Positions() as it walks every position, so SellableCount() can read it
-- without recomposing. nil only until the first compose has ever run.
local sellableCount

-- WoW: Forever: what an item sold on this auction house lately (GC.Data.ForeverSales). With a bag
-- stack's `link`, a suffixed piece of gear: what its own version sold (GCF1's V, read off the link's
-- bonus IDs, ClickUp 1an60dzy9nt), or nothing when the site does not tell its versions apart or the
-- version did not sell.
local function foreverSalesFor(itemID, link)
  if link == nil then return GC.Data.ForeverSales(itemID) end
  if not (GC.Data.ForeverHasVersions and GC.Data.ForeverHasVersions(itemID) and GC.ForeverGear) then return nil end
  local sold = GC.Data.ForeverVersionSales(itemID, GC.ForeverGear.BonusKey(link))
  return sold and (sold.sales or 0) > 0 and sold or nil
end

-- `skipPaint`: WoW: Forever's taint engine blocks a protected AH call once the same hardware
-- click has read certain GoldCap runtime state -- and `View.paintDeck()` below,
-- which reads `position.listedQty`/`bagQty` off `positions`, is one of the reads it flags
-- (see onRepostClick's own comment on this). onRepostClick's pre-cancel validation needs this
-- function's DATA (fresh `ownedLots`/`positions`) but must not trigger that paint before its own
-- protected call further down; it passes true here and repaints the deck switch itself, once,
-- right after that call. Every other caller leaves this at its default (false) and keeps the
-- paint exactly where it always was.

-- `lots`, the player's lots as Owned.lua reads them (GC.SellPositions.NormalizeOwnedLots), still up
-- at `now`. One past its end (expiresAt) sold or lapsed, and a lapsed one comes back by mail into
-- the bags. The list is read again only from the client's own-auctions list, which SELL is drawn
-- before and away from the auction house: a lot kept past its end counted its piece twice once it
-- was back, listed and in the bags, against the one cost it has ("no cost for 1", owner's save,
-- WoW: Forever, 2026-12-06). A lot whose end is not known stays. The same table when none ended.
function Compose.LiveLots(lots, now)
  if type(lots) ~= "table" or type(now) ~= "number" then return lots end
  local kept, ended = {}, false
  for _, lot in ipairs(lots) do
    if type(lot.expiresAt) == "number" and lot.expiresAt <= now then ended = true else kept[#kept + 1] = lot end
  end
  return ended and kept or lots
end

function Compose.Positions(skipPaint)
  if not S.quotesSeeded then Quotes.Seed() end
  local scope = context()
  -- The player's lots still up: one past its end is gone, and its piece may already be back in the
  -- bags the walk below counts. Every reader of the list after this sees it without the lot.
  S.ownedLots = Compose.LiveLots(S.ownedLots, time())
  Bags.Scan()

  -- A craft happens away from the auction house, where the client will not say whether the
  -- item sells as a commodity, so Core/CraftCapture.lua records those batches keyless rather
  -- than filing them under a guessed key. The bag walk immediately above has just put that
  -- question to GetItemKeyInfo -- the authority itself -- so this is where a crafted batch
  -- stops being keyless, and it runs before the batches are read below so the cost shows on
  -- this very pass. BindItemOnly cannot serve here: it is for legacy item-only evidence and
  -- requires the item to have been LISTED, which stock the player has only just made has not.
  if GC.Acquisitions and GC.Acquisitions.BindClassifiedIdentity and scope then
    local classified, ambiguous = {}, {}
    for _, stock in ipairs(S.bagStock) do
      if type(stock.positionKey) == "string" and stock.positionKey ~= "" then
        if classified[stock.itemID] and classified[stock.itemID] ~= stock.positionKey then
          ambiguous[stock.itemID] = true
        end
        classified[stock.itemID] = stock.positionKey
      end
    end
    for _, batch in ipairs(GC.Acquisitions.GetActive(scope)) do
      -- Two stacks of one item under different keys means the bags cannot say which one this
      -- batch is; leaving it keyless is the honest answer.
      if not batch.positionKey and classified[batch.itemID] and not ambiguous[batch.itemID] then
        GC.Acquisitions.BindClassifiedIdentity(batch.id, classified[batch.itemID], scope)
      end
    end
  end
  -- A DEALS buy of gear with a random suffix, filed before 0.34.0 under its level alone, finds its
  -- own key from what is held and listed (GC.Acquisitions.RepairSuffixKeys). Only once a query of
  -- the owned lots has been answered this session, a listed piece being half of what it is weighed
  -- against, and never inside a click (`skipPaint`). A link's own name carries the suffix.
  if not skipPaint and S.ownedAnswered and scope and GC.Acquisitions and GC.Acquisitions.RepairSuffixKeys then
    local seen = {}
    for _, stock in ipairs(S.bagStock) do
      for _, stack in ipairs(stock.stacks or {}) do
        seen[#seen + 1] = { itemID = stock.itemID, positionKey = stock.positionKey,
          itemName = type(stack.link) == "string" and stack.link:match("|h%[(.-)%]|h") or nil }
      end
    end
    for _, lot in ipairs(S.ownedLots) do
      seen[#seen + 1] = { itemID = lot.itemID, positionKey = lot.positionKey,
        itemName = type(lot.itemLink) == "string" and lot.itemLink:match("|h%[(.-)%]|h") or nil }
    end
    for _, waiting in ipairs(GC.Sell._waitingStock or {}) do seen[#seen + 1] = { itemID = waiting.itemID } end
    GC.Acquisitions.RepairSuffixKeys(seen, scope)
  end
  local stats = {}
  for _, lot in ipairs(S.ownedLots) do
    stats[lot.itemID] = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(lot.itemID) or nil
  end
  for _, stock in ipairs(S.bagStock) do
    stats[stock.itemID] = stats[stock.itemID]
      or (GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(stock.itemID) or nil)
  end
  -- The costing view: the character's own batches, then what it bought on another computer that
  -- goldcap.gg still holds open (Core/SiteLots.lua), which Build only costs with.
  local batches = GC.SiteLots and GC.SiteLots.Costing(scope, { S.bagStock or {}, S.ownedLots or {}, S.soldLots or {} })
    or GC.Acquisitions and GC.Acquisitions.GetActive and GC.Acquisitions.GetActive(scope) or {}
  for _, batch in ipairs(batches) do
    stats[batch.itemID] = stats[batch.itemID] or (GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(batch.itemID) or nil)
  end
  local pending = GC.Acquisitions and GC.Acquisitions.GetPending and GC.Acquisitions.GetPending(scope) or {}
  local activities = GC.Acquisitions and GC.Acquisitions.GetActivities and GC.Acquisitions.GetActivities(scope) or {}
  local consumed = {}
  for _, realized in ipairs(GC.Acquisitions and GC.Acquisitions.GetRealized and GC.Acquisitions.GetRealized(scope) or {}) do
    if realized.evidenceKey then consumed[realized.evidenceKey] = true end
  end
  local sellerEvidence = {}
  for _, entry in ipairs(GC.Ledger and GC.Ledger.GetEntries and GC.Ledger.GetEntries() or {}) do
    if entry.kind == "sale" and entry.source == "mail" and entry.char == scope.char
        and entry.region == scope.region and not consumed[entry.key] then
      sellerEvidence[#sellerEvidence + 1] = entry
    end
  end
  -- Identity evidence travels separately from `batches`: GetActive drops a batch the moment it
  -- is sold out, and taking the item's auction identity from that same list is what orphaned
  -- every keyless batch of a fully-sold item into its own repair row.
  local identityEvidence = GC.Acquisitions and GC.Acquisitions.GetIdentityEvidence
    and GC.Acquisitions.GetIdentityEvidence(scope) or {}
  -- Followed groups: the lots that came back unsold since the last compose count as rounds before
  -- the positions are priced (Core/SellRounds.lua). The returns log is the mail module's; a
  -- build without it has no returns. Both games.
  if GC.SellRounds then
    GC.SellRounds.Ingest(GC.MailReturns and GC.MailReturns.Entries() or (GC.db and GC.db.mailReturns), time())
  end
  S.positions = GC.SellPositions.Build({ acquisitions = batches, identityEvidence = identityEvidence,
    pendingAcquisitions = pending,
    activities = activities, sellerEvidence = sellerEvidence, ownedLots = S.ownedLots,
    bagStock = S.bagStock, quotes = S.quotes, statsByItemID = stats, context = scope, now = time(),
    -- "Does this item sell as a commodity", straight from C_AuctionHouse.GetItemKeyInfo and
    -- remembered. Build cannot reach SavedVariables and must not; it is handed the answer so
    -- it can settle an activity set holding `commodity:X` and `item:X:...` for one itemID --
    -- provable corruption that a purchase record can only settle when there IS a purchase.
    commodityKinds = Bags.CommodityKinds(),
    -- A price the seller typed has to reach the decoration, not just the post: the PROFIT
    -- column, the posting queue's own label and the plan all read the recommendation, and
    -- this tab has twice shipped a bug where the price shown and the price sent were two
    -- different numbers.
    chosenUnits = S.priceOverrides,
    -- The seller's default price (Settings, POSTING): what every item opens at in place of
    -- GoldCap's own, for the same reason a typed price travels here.
    defaultPrice = GC.Sell.DefaultPrice(),
    -- WoW: Forever only (Core/SellPositions.lua's decoratePosition): the player's own scan is
    -- the market there, so the projection prices bag stock from it while the live walk is still
    -- waiting on the throttle. Posting and cancelling are untouched -- they still wait for fresh.
    scanProjects = GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() or nil,
    -- WoW: Forever only: what a cancel loses (GC.Sell.LotForfeit), which the repost advice weighs
    -- each lot against there (Core/SellPositions.lua's decoratePosition). Retail's advice is as it
    -- was.
    cancelForfeit = GC.Sell.OnForever and GC.Sell.OnForever() and GC.Sell.LotForfeit or nil,
    -- ...and what a raise would put up again (GC.Sell.RelistDeposit), which a raise is weighed with.
    relistDeposit = GC.Sell.OnForever and GC.Sell.OnForever() and GC.Sell.RelistDeposit or nil,
    -- WoW: Forever only: an item ID has one item level there, so an ItemKey's level is no variant
    -- and the item's own market figures apply (Core/SellPositions.lua's decoratePosition).
    oneLevelPerItem = GC.Sell.OnForever and GC.Sell.OnForever() or nil,
    -- WoW: Forever only: what each item sold on this auction house lately (GC.Data.ForeverSales),
    -- kept on the position for the sale pace below and for the post recommendation's overcut; for a
    -- suffixed piece, what its own version sold (foreverSalesFor).
    salesFor = GC.Sell.OnForever() and GC.Data and GC.Data.ForeverSales and foreverSalesFor or nil,
    -- WoW: Forever only (Core/ForeverGearFlips.lua, which only GoldCap_Camelot.toc loads): a piece
    -- goldcap.gg's gear flips buy opens at the strategy's post price for 24 h, and goes at market
    -- once it has been held its hold.
    gearFlipFor = GC.ForeverGearFlips and GC.ForeverGearFlips.ForPosition or nil,
    -- Followed groups: each item's selling rule and its unsold rounds (Core/GroupRules.lua,
    -- Core/SellRounds.lua), as functions so Core/SellPositions.lua stays pure. Both games load
    -- both; without SellRounds every position reads zero rounds.
    rules = GC.GroupRules and { ruleFor = GC.GroupRules.RuleFor,
      roundsFor = GC.SellRounds and GC.SellRounds.Rounds or function() return 0 end } or nil,
    quoteMaxAge = SELL_QUOTE_ACTION_AGE })
  -- WoW: Forever's sale pace (Core/ForeverPace.lua, which only GoldCap_Camelot.toc loads): how many
  -- of each item one post lists, and which posts go up for 24 h, before the queue below reads them.
  -- This visit's posts certain to be ours count as listed until the owned list holds them, and
  -- then drop out of S.pacePosted: a lot that sells or is cancelled off that list later is no
  -- longer up, and must not count again. Each item's run of lots that came back unsold since its
  -- last sale, on this character, is Core/ForeverDeposits.lua's (also Camelot only); without it
  -- every item reads none.
  if GC.ForeverPace then
    local now = time()
    local ctx = { hoursOf = GC.GroupRules and GC.GroupRules.HoursOf, settingIndex = GC.Flips.PostDurationIndex(),
      slowOn = GC.Sell.SlowSellersOn(), recent = S.pacePosted,
      streakFor = function(itemID)
        if GC.ForeverDeposits then return GC.ForeverDeposits.Streak(itemID, scope, now) end
        return 0, 0, nil
      end }
    for _, position in ipairs(S.positions) do
      GC.ForeverPace.Decorate(position, ctx)
      local key = position.positionKey
      if type(key) == "string" and S.pacePosted[key] then S.pacePosted[key] = position.paceRecent end
    end
  end
  -- Stamped in the same walk this function already does over every position, rather than a
  -- second pass triggered from SellableCount() -- see that function for why a fresh compose
  -- per label-read was wasteful (a six-bag scan plus every Acquisitions/Ledger walk, on a tab
  -- that may not even be the one currently shown).
  local sellable = 0
  for _, position in ipairs(S.positions) do
    -- "" is no name (S.knownNames says why): the name this position was last shown under, else
    -- the client's for the item, else "Item N" until it loads.
    if position.itemID then
      local key, name = position.positionKey or position.itemID, position.itemName
      if type(name) == "string" and name ~= "" then S.knownNames[key] = name
      else position.itemName = S.knownNames[key] or itemName(position.itemID) end
    end
    if (position.bagQty or 0) > 0 then sellable = sellable + 1 end
  end
  sellableCount = sellable
  Compose.Queue()
  Compose.CancelQueue()
  -- The deck switch's two counts are read straight off `positions`, so they have to be
  -- repainted whenever `positions` moves. `container.paintDeckSwitch` (now behind View.paintDeck)
  -- was exported for exactly this and then never called by anybody: the switch was painted once
  -- at construction, over an empty table, and after that only when the player clicked one of its
  -- own two buttons. So it sat at "TO POST 0 · MY LOTS 0" above a full list -- and that zero is
  -- what made a fixed bag-stock bug look like it was still broken, twice, to two different readers.
  if not skipPaint then View.paintDeck() end
end

-- The posting queue, rebuilt from THESE positions every time -- never kept as a separate stateful
-- list (see State.lua's queueEntries/queueSkipped declaration for why) -- and from the player's
-- selling list. Its own function so a click on a row's selling mark can rebuild it without a
-- whole compose (a six-bag scan and every purchase record): a mark changes which positions are
-- queued, not the positions. Guarded for GC.PostQueue being absent: every real load carries
-- Core/PostQueue.lua (GoldCap.toc), but a handful of older fixtures in this spec suite load the
-- Sell view (helper.loadSell) without it, and a missing queue module must degrade to "nothing
-- queued," never a crash.
-- The cancel twin of Compose.Queue, same degradation contract for fixtures loaded without the
-- module, and narrowed the same way to the group the GROUPS row picked (owner, 2026-11-02: CANCEL
-- one group's lots).
function Compose.CancelQueue()
  if GC.CancelQueue and GC.CancelQueue.Build then
    -- The player's cancel threshold (Settings, POSTING): a whole percent, 0 to 20. Unset is 0,
    -- which is the queue as it always was. Not in DEFAULTS, so WoW: Forever's save never holds it.
    local sniper = GC.db and GC.db.settings and GC.db.settings.sniper
    local pct = sniper and sniper.cancelUndercutPct
    pct = (type(pct) == "number" and pct == pct) and math.max(0, math.min(20, math.floor(pct))) or 0
    local entries, skipped = GC.CancelQueue.Build(S.positions, { undercutPct = pct })
    if GC.CancelQueue.Carry then
      entries, skipped = GC.CancelQueue.Carry(S.cancelEntries, entries, skipped, S.ownedLots)
    end
    if S.group then
      local function picked(list)
        local out = {}
        for _, entry in ipairs(list) do
          if GC.Sell.InPickedGroup(entry.positionKey) then out[#out + 1] = entry end
        end
        return out
      end
      entries, skipped = picked(entries), picked(skipped)
    end
    S.cancelEntries, S.cancelSkipped = entries, skipped
  else
    S.cancelEntries, S.cancelSkipped = {}, {}
  end
  View.paintCancel()
end

function Compose.Queue()
  if GC.PostQueue and GC.PostQueue.Build then
    S.queueEntries, S.queueSkipped, S.notSelling = GC.PostQueue.Build(S.positions, GC.Sell._QueueOpts())
  else
    S.queueEntries, S.queueSkipped, S.notSelling = {}, {}, {}
  end
  GC.Sell._HoldLateInQueue()
  GC.Sell._HoldDoneInQueue()
  View.pin() -- the list draws the rows the dock reads (UI/Sell/Window.lua)
  View.paintQueue()
end

-- The dock walks the selling list once a visit (owner, 2026-10-10): an item posted this visit,
-- or passed over with SKIP, leaves the queue for the rest of it. Left in, a part-posted item went
-- straight back to the head with what was left (one water of six posted, then POST offered the
-- other five, and the linen marked beside it waited behind them). A click on its row still puts
-- it in the dock, and the next visit starts the list again (GC.Sell.Reset). Into S.queueDone,
-- not queueSkipped: nothing holds these back now, and the footer's held-back count says so. An
-- item the queue held back leaves it the same way: the walk stops at those too (UI.Dock.Current).
-- Not one waiting for its last post's answer, which stays held until the answer comes.
function GC.Sell._HoldDoneInQueue()
  S.queueDone = {}
  if next(S.postedThisVisit) == nil and next(S.passedThisVisit) == nil then return end
  local function sift(list, keep)
    local kept = {}
    for _, entry in ipairs(list) do
      local key = entry.positionKey
      if keep(entry) or not (S.postedThisVisit[key] or S.passedThisVisit[key]) then
        kept[#kept + 1] = entry
      else
        S.queueDone[#S.queueDone + 1] = { positionKey = key, itemID = entry.itemID, itemName = entry.itemName,
          reason = S.postedThisVisit[key] and "posted_this_visit" or "skipped_this_visit" }
      end
    end
    return kept
  end
  S.queueEntries = sift(S.queueEntries, function() return false end)
  S.queueSkipped = sift(S.queueSkipped, function(skip) return skip.reason == "awaiting_answer" end)
end

-- SKIP: the dock's item is passed over for this visit, and the dock moves on.
function GC.Sell.PassDockItem(positionKey)
  if type(positionKey) ~= "string" then return end
  S.passedThisVisit[positionKey] = true
  View.moveOn(positionKey)
  if S.dockKey == positionKey then S.dockKey = nil end
  Compose.Queue()
end

-- Off POST's walk for this visit, posted or passed over: the row's mark goes out (Row.paintMark).
function GC.Sell.DoneThisVisit(positionKey)
  return S.postedThisVisit[positionKey] == true or S.passedThisVisit[positionKey] == true
end

-- The player's click on that mark: back on the walk for the rest of the visit.
function GC.Sell.BackOnWalk(positionKey)
  if type(positionKey) ~= "string" then return end
  S.postedThisVisit[positionKey], S.passedThisVisit[positionKey] = nil, nil
  Compose.Queue()
  View.render()
end

--- The player's click on a row's selling mark (UI/Sell/Row.lua): kept for the position in the saved
-- data, for every character, then the queue rebuilt and the list drawn again. Its own click,
-- never on the way to a post.
function GC.Sell.SetSelling(positionKey, selling)
  if type(positionKey) ~= "string" or positionKey == "" or type(GC.db) ~= "table" then return end
  GC.db.sellMarks = GC.db.sellMarks or {}
  GC.db.sellMarks[positionKey] = selling == true
  -- Marked, it is on POST's walk now, whatever this visit already did with it (GC.Sell.BackOnWalk).
  if selling == true then S.postedThisVisit[positionKey], S.passedThisVisit[positionKey] = nil, nil end
  Compose.Queue()
  View.render()
end

--- Is this position on the player's selling list (Core/PostQueue.lua's Selling, over the saved
-- marks)? For the row's mark and the list's two sections. Asked once a row on every render, so
-- it reads the marks straight from the saved data rather than building _QueueOpts each time.
function GC.Sell.IsSelling(position)
  return GC.PostQueue ~= nil and GC.PostQueue.Selling(position, type(GC.db) == "table" and GC.db.sellMarks or nil,
    S.group ~= nil)
end

-- The number on the Sell tab. It counted positions whose tracked purchases
-- outran their known listings -- an accounting difference, not a count of
-- anything a player can act on. It now counts items sitting in the bags that
-- the auction house would accept, which is what "Sell (9)" reads as.
--
-- Reads the count Compose.Positions() already stamped rather than recomposing to answer this --
-- a compose is a full six-bag scan plus every Acquisitions/Ledger walk, and every caller of
-- this function calls it right where Compose.Positions() was either just run or is about to be:
--   * updateSellTabLabel(), from renderRows()'s own tail -- always after this same render's
--     Compose.Positions() has already run.
--   * GC.Sniper.Toggle() and the AH-open handler -- both call GC.Sell.Refresh() (which
--     composes synchronously, before any network round trip) immediately before reading this.
--   * recordPurchaseFacts(), right after a purchase -- calls this WITHOUT a fresh compose, but
--     a GoldCap purchase always lands in the mailbox, never straight into the bags, so bagQty
--     (what this counts) cannot have changed at that exact instant; the cached value is still
--     correct, and was already the only thing an immediate recompose there would have measured.
-- Only a cold call before anything has ever composed falls back to composing once itself.
function GC.Sell.SellableCount()
  if sellableCount == nil then Compose.Positions() end
  return sellableCount or 0
end
