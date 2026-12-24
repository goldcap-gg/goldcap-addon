-- The positions the Sell tab shows, composed from the bags, the player's own lots, the quotes and
-- the purchase records (Core/SellPositions.lua does the accounting), with the posting and cancel
-- queues derived from them and the count on the tab. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Bags, Compose = GC.SellQuotes, GC.SellBags, GC.SellCompose
local context, itemName, exact = GC.SellUtil.context, GC.SellUtil.itemName, GC.SellUtil.exact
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

-- WoW: Forever's sale pace (Core/ForeverPace.lua, which only GoldCap_Camelot.toc loads): how many
-- of each item one post lists, and which posts go up for 24 h, before the queue reads them. This
-- visit's posts certain to be ours count as listed until the owned list holds them, and then drop
-- out of S.pacePosted: a lot that sells or is cancelled off that list later is no longer up, and
-- must not count again. Each item's run of lots that came back unsold since its last sale, on this
-- character, is Core/ForeverDeposits.lua's (also Camelot only); without it every item reads none.
-- nil without the module (retail). The three durations are read once a compose: each position asks
-- for all three, and each read asks the client which game it is (GC.GroupRules.HoursOf), about 3 ms
-- of every post over 334 positions (owner's save, 2026-12-11).
local function paceContext(scope, now)
  if not GC.ForeverPace then return nil end
  local hoursOf
  if GC.GroupRules and GC.GroupRules.HoursOf then
    local hours = { GC.GroupRules.HoursOf(1), GC.GroupRules.HoursOf(2), GC.GroupRules.HoursOf(3) }
    hoursOf = function(index) return hours[index] end
  end
  return { hoursOf = hoursOf, settingIndex = GC.Flips.PostDurationIndex(),
    slowOn = GC.Sell.SlowSellersOn(), recent = S.pacePosted,
    streakFor = function(itemID)
      if GC.ForeverDeposits then return GC.ForeverDeposits.Streak(itemID, scope, now) end
      return 0, 0, nil
    end }
end

-- What a position takes after GC.SellPositions decorated it: its sale pace (above), and its name --
-- "" is no name (S.knownNames says why): the name this position was last shown under, else the
-- client's for the item, else "Item N" until it loads.
local function finishPosition(position, paceCtx)
  if paceCtx then
    GC.ForeverPace.Decorate(position, paceCtx)
    local key = position.positionKey
    if type(key) == "string" and S.pacePosted[key] then S.pacePosted[key] = position.paceRecent end
  end
  if position.itemID then
    local key, name = position.positionKey or position.itemID, position.itemName
    if type(name) == "string" and name ~= "" then S.knownNames[key] = name
    else position.itemName = S.knownNames[key] or itemName(position.itemID) end
  end
end

-- The count on the tab and the two queues, from the positions as they now stand. The count is
-- stamped here rather than by a second pass from SellableCount() -- see that function for why a
-- fresh compose per label-read was wasteful (a six-bag scan plus every Acquisitions/Ledger walk, on
-- a tab that may not even be the one currently shown). The deck switch is each caller's to repaint.
local function settle()
  local sellable = 0
  for _, position in ipairs(S.positions) do
    if (position.bagQty or 0) > 0 then sellable = sellable + 1 end
  end
  sellableCount = sellable
  Compose.Queue()
  Compose.CancelQueue()
end

-- What a compose read besides the quotes, as far as a price answer can tell it moved without one:
-- the player's lots and the bag stock (each a new table when read again) and the purchase records
-- (appended to). A bag change between composes is GC.Sell.OnBagsChanged's S.bagsMoved.
local function inputsKey()
  local db = GC.db
  local bought = type(db) == "table" and type(db.acquisitions) == "table" and #db.acquisitions or 0
  local pending = type(db) == "table" and type(db.acquisitionPending) == "table" and #db.acquisitionPending or 0
  return tostring(S.ownedLots) .. "|" .. tostring(S.bagStock) .. "|" .. bought .. "|" .. pending
end

-- Whether SELL shows `position` at all: something of it is in the bags or listed, or it is a
-- purchase still being settled (waiting for its mail, a sale waiting for its money, a version
-- not known yet). A purchase whose version is not known counts only while the bags or the
-- auctions hold its item in some version (facts.notOnHand). Stock in no bag and on no auction
-- has nothing to post or to watch: it was a NOT ON HAND fold under POST, and a player who buys to
-- disenchant had 1,221 rows there and in NOT SELLING (2026-12-21). Its units leave the
-- books once no place holds them (Core/GoneStock.lua), and it is back, Set cost and all, as soon
-- as it is in the bags again.
local function onHand(position)
  if type(position) ~= "table" then return false end
  if (position.bagQty or 0) > 0 or (position.listedQty or 0) > 0 then return true end
  if not position.unresolved then return false end
  local facts = type(position.facts) == "table" and position.facts or {}
  return not (position.unresolvedKind == "unassigned_acquisition" and facts.notOnHand == true)
end

function Compose.Positions(skipPaint)
  if not S.quotesSeeded then Quotes.Seed() end
  local scope = context()
  -- The player's lots still up: one past its end is gone, and its piece may already be back in the
  -- bags the walk below counts. Every reader of the list after this sees it without the lot.
  S.ownedLots = Compose.LiveLots(S.ownedLots, time())
  -- Read now: a bag change from here on is the next compose's (Compose.Reprice).
  S.bagsMoved = false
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
    -- A piece written off as gone that is in hand after all takes its cost back, on this very pass.
    if S.ownedThisVisit and GC.Acquisitions.ReturnWrittenOff then
      GC.Acquisitions.ReturnWrittenOff(seen, scope, time())
    end
  end
  -- `looked`: the items whose market figures were read, which a price answer reads again for its
  -- own item (Compose.Reprice).
  local stats, looked = {}, {}
  for _, lot in ipairs(S.ownedLots) do
    stats[lot.itemID] = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(lot.itemID) or nil
    looked[lot.itemID] = true
  end
  for _, stock in ipairs(S.bagStock) do
    stats[stock.itemID] = stats[stock.itemID]
      or (GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(stock.itemID) or nil)
    looked[stock.itemID] = true
  end
  -- The costing view: the character's own batches, then what it bought on another computer that
  -- goldcap.gg still holds open (Core/SiteLots.lua), which Build only costs with.
  local batches = GC.SiteLots and GC.SiteLots.Costing(scope, { S.bagStock or {}, S.ownedLots or {}, S.soldLots or {} })
    or GC.Acquisitions and GC.Acquisitions.GetActive and GC.Acquisitions.GetActive(scope) or {}
  for _, batch in ipairs(batches) do
    stats[batch.itemID] = stats[batch.itemID] or (GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(batch.itemID) or nil)
    looked[batch.itemID] = true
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
  local args = { acquisitions = batches, identityEvidence = identityEvidence,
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
    -- goldcap.gg's gear flips buy opens at the price its Check named for 24 h, is priced by the lots up
    -- each later day, and goes at market once it has been held its hold. "Nobody has one up" is told as
    -- POST hears it (Services/Sell/Post.lua's postQuote).
    gearFlipFor = GC.ForeverGearFlips and function(position, now)
      return GC.ForeverGearFlips.ForPosition(position, now,
        GC.SellWalk.RestedEmptyPostable(position.quoteKey or position.itemID, now))
    end or nil,
    -- WoW: Forever only (Core/ForeverLowered.lua, which only GoldCap_Camelot.toc loads): a suffixed
    -- piece that keeps coming back goes up cheaper, unless the player turned that off.
    loweredFor = GC.ForeverLowered and GC.Sell.LowersReturned() and GC.ForeverLowered.ForPosition or nil,
    -- Followed groups: each item's selling rule and its unsold rounds (Core/GroupRules.lua,
    -- Core/SellRounds.lua), as functions so Core/SellPositions.lua stays pure. Both games load
    -- both; without SellRounds every position reads zero rounds.
    rules = GC.GroupRules and { ruleFor = GC.GroupRules.RuleFor,
      roundsFor = GC.SellRounds and GC.SellRounds.Rounds or function() return 0 end } or nil,
    quoteMaxAge = SELL_QUOTE_ACTION_AGE }
  S.positions, S.composeBasis = GC.SellPositions.Build(args)
  -- Only what is on hand or still being settled (onHand): stock in no bag and on no auction is on
  -- neither deck, in no queue, priced by no walk and in no total.
  local shown = {}
  for _, position in ipairs(S.positions) do
    if onHand(position) then shown[#shown + 1] = position end
  end
  S.positions = shown
  local paceCtx = paceContext(scope, time())
  for _, position in ipairs(S.positions) do finishPosition(position, paceCtx) end
  -- What a price answer prices again from (Compose.Reprice), and what it checks has not moved.
  S.composeArgs, S.composeLooked, S.composedPositions, S.composeInputs = args, looked, S.positions, inputsKey()
  settle()
  -- The deck switch's two counts are read straight off `positions`, so they have to be
  -- repainted whenever `positions` moves. `container.paintDeckSwitch` (now behind View.paintDeck)
  -- was exported for exactly this and then never called by anybody: the switch was painted once
  -- at construction, over an empty table, and after that only when the player clicked one of its
  -- own two buttons. So it sat at "TO POST 0 · MY LOTS 0" above a full list -- and that zero is
  -- what made a fixed bag-stock bug look like it was still broken, twice, to two different readers.
  if not skipPaint then View.paintDeck() end
end

-- Whether the positions are still what a compose would make of everything besides the quotes:
-- there is a compose to start from, nothing replaced its positions, and neither the bags
-- (S.bagsMoved) nor what inputsKey reads moved since.
function Compose.Current()
  return S.composeArgs ~= nil and S.composeBasis ~= nil and S.positions == S.composedPositions
    and not S.bagsMoved and inputsKey() == S.composeInputs
end

-- A price answer (Services/Sell/Walk.lua's quoteResolved): the positions priced again for it
-- (GC.SellPositions.Reprice), not composed again. Composing every position for each answer -- the
-- bags, the purchase records, the ledger, every position's prices -- froze the game 45-80 ms an
-- answer on the owner's save, about once a second for the whole walk (AH opening probe,
-- 2026-12-09). `quoteID` is the answer's: an item ID, or a variant's key. The whole compose still
-- runs when there is none to start from, or when what it reads besides the quotes moved since
-- (inputsKey, S.bagsMoved) -- a bag change reached the list with the next answer before, and still
-- does.
function Compose.Reprice(quoteID)
  if not Compose.Current() then return Compose.Positions() end
  local args, basis = S.composeArgs, S.composeBasis
  local now = time()
  args.now, args.quotes, args.chosenUnits = now, S.quotes, S.priceOverrides
  -- The answer's own item: Walk.lua has just recorded what it saw (GC.Data.RecordLiveObservation),
  -- which its market figures may read. A variant's answer records nothing.
  local touched
  if type(quoteID) == "number" and S.composeLooked[quoteID] then
    args.statsByItemID[quoteID] = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(quoteID) or nil
    touched = { [quoteID] = true }
  end
  local again
  S.positions, again = GC.SellPositions.Reprice(S.positions, basis, args, touched)
  S.composedPositions = S.positions
  local paceCtx = paceContext(context(), now)
  for _, position in ipairs(again) do finishPosition(position, paceCtx) end
  settle()
  View.paintDeck()
end

-- The auction house answered that nobody has `quoteID` up (Services/Sell/Walk.lua's SkipPending). For
-- WoW: Forever's gear flips that is a price too, the piece's own post (Core/ForeverGearFlips.lua's
-- ForPosition), so the piece is priced again for it. Composed whole: Compose.Reprice goes by the
-- quotes, and there may have been none before either. On WoW: Forever any other item it is joins the
-- queue now (GC.Sell._QueueOpts' nobodyElse), not at the next compose.
function Compose.NobodyUp(quoteID)
  local mine = false
  for _, position in ipairs(S.positions) do
    if (position.quoteKey or position.itemID) == quoteID then
      local flip = position.gearFlip
      if flip and flip.unit ~= flip.post then
        Compose.Positions()
        View.render()
        return
      end
      mine = true
    end
  end
  if mine and GC.Sell.OnForever() and not S.postingRow then Compose.Queue() end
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
-- A lot the walk has read keeps its verdict for LOT_VERDICT_SECONDS: Carry does it for the undercut,
-- this for the rest. A pass over 220 lots takes longer than a price stays live, so the top of MY LOTS
-- read "no live price" again before the bottom had been reached (owner, 2026-12-11). Judged this
-- session (S.lotSections, kept by the list), so a price loaded from the save is no verdict.
local LOT_VERDICT_SECONDS = 15 * 60
function Compose.KeepVerdicts(skipped)
  local read, kept = {}, {}
  for _, position in ipairs(S.positions) do
    local key = position.positionKey
    local quote = S.quotes[position.quoteKey or position.itemID]
    if type(key) == "string" and S.lotSections[key] and type(quote) == "table" and not quote.bulk
        and type(quote.at) == "number" and time() - quote.at <= LOT_VERDICT_SECONDS then read[key] = true end
  end
  for _, skip in ipairs(skipped) do
    if not (skip.reason == "no_fresh_price" and read[skip.positionKey]) then kept[#kept + 1] = skip end
  end
  return kept
end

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
    skipped = Compose.KeepVerdicts(skipped)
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
    local left = {}
    for _, entry in ipairs(entries) do
      if not GC.Sell.CancelPending(entry.auctionID) then left[#left + 1] = entry end
    end
    S.cancelEntries, S.cancelSkipped, S.cancelJudged = left, skipped, #left < #entries and entries or nil
  else
    S.cancelEntries, S.cancelSkipped, S.cancelJudged = {}, {}, nil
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
--     composes synchronously, before any network round trip, or with the tab not on screen
--     counts the bags alone: Compose.CountBags) immediately before reading this.
--   * recordPurchaseFacts(), right after a purchase -- calls this WITHOUT a fresh compose, but
--     a GoldCap purchase always lands in the mailbox, never straight into the bags, so bagQty
--     (what this counts) cannot have changed at that exact instant; the cached value is still
--     correct, and was already the only thing an immediate recompose there would have measured.
-- Only a cold call before anything has ever composed falls back to composing once itself.
function GC.Sell.SellableCount()
  if sellableCount == nil then Compose.Positions() end
  return sellableCount or 0
end

-- The count alone, for a visit while the tab is not on screen (GC.Sell.Refresh): the bags read and
-- counted, nothing composed. Composing on every auction house opening for a number on a rail
-- button cost the opening frame 33-83 ms on the owner's save (AH opening probe, 2026-12-09); the
-- rows are composed when the tab is shown, which refreshes. The count is the one settle() stamps:
-- GC.SellPositions.Build makes one position per position key of the bag stock, and none without a
-- character and a region to file it under.
function Compose.CountBags()
  Bags.Scan()
  local scope, seen, count = context(), {}, 0
  if type(scope) == "table" and type(scope.char) == "string" and scope.char ~= ""
      and type(scope.region) == "string" and scope.region ~= "" then
    for _, stock in ipairs(S.bagStock or {}) do
      local key = type(stock) == "table" and stock.positionKey or nil
      if type(key) == "string" and key ~= "" and not seen[key] and exact(stock.itemID) and stock.itemID > 0
          and exact(stock.quantity) and stock.quantity > 0 then
        seen[key] = true
        count = count + 1
      end
    end
  end
  sellableCount = count
end
