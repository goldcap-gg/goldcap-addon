local _, GC = ...

GC.SellPositions = {}

-- WoW: Forever: how much sale tape (GC.Data.ForeverSales) the post recommendation needs before it
-- prices above the cheapest ask with it (decoratePosition): hours covered, and sales seen.
GC.SellPositions.TAPE_OVERCUT_HOURS = 72
-- WoW: Forever: a lot priced under the next price by more than this share is offered for a raise.
GC.SellPositions.RAISE_GAP = 0.20
GC.SellPositions.TAPE_OVERCUT_SALES = 5
-- ...and how old its newest hour (`at`) may be before it says nothing about today's auction house:
-- no pace and no overcut from it then.
GC.SellPositions.TAPE_STALE_HOURS = 72

local MAX_EXACT = 9007199254740991
local QUOTE_MAX_AGE = 10

local function exact(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
    and value == math.floor(value) and value >= 0 and value <= MAX_EXACT
end

local function positive(value) return exact(value) and value > 0 end

local function exactSigned(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
    and value == math.floor(value) and value >= -MAX_EXACT and value <= MAX_EXACT
end

local function add(left, right)
  if not exact(left) or not exact(right) or left > MAX_EXACT - right then return nil end
  return left + right
end

-- The acquisition store's accounting has the same exact-number constraint.  Keep resale
-- projections inside that boundary too: this computes floor(left * right / denominator)
-- without ever constructing an unsafe product.
--
-- Prices and quantities keep the product far below 2^52, where it is exact on both builds (a
-- double, and Lua 5.5's integers, which do not wrap there), and so is one division of it. That
-- product goes straight; the bit-by-bit sum below is for a larger one. Every position runs it a
-- dozen times or more, and the sum cost a post about 10 ms (owner's save, 2026-12-11).
local DIRECT_LIMIT = 2 ^ 52
local function mulDivFloor(left, right, denominator)
  if not exact(left) or not exact(right) or not positive(denominator) then return nil end
  if denominator <= DIRECT_LIMIT and (right == 0 or left <= DIRECT_LIMIT / right) then
    local product = left * right
    local quotient = math.floor(product / denominator)
    -- A quotient just under a whole number can round up to it.
    if quotient * denominator > product then quotient = quotient - 1 end
    return quotient
  end
  local whole = math.floor(left / denominator)
  local remainder = left - whole * denominator
  local bits, quotient, current = {}, 0, 0
  while right > 0 do
    bits[#bits + 1] = right % 2
    right = math.floor(right / 2)
  end
  local function addModulo(value)
    local untilWrap = denominator - value
    if current >= untilWrap then current = current - untilWrap return 1 end
    current = current + value
    return 0
  end
  for i = #bits, 1, -1 do
    quotient = add(quotient, quotient)
    if not quotient then return nil end
    local carry = addModulo(current)
    if bits[i] == 1 then
      quotient = add(quotient, whole)
      if not quotient then return nil end
      carry = carry + addModulo(remainder)
    end
    quotient = add(quotient, carry)
    if not quotient then return nil end
  end
  return quotient
end

local function valueFor(quantity, unit)
  return mulDivFloor(quantity, unit, 1)
end

local function netFor(quantity, unit)
  return mulDivFloor(valueFor(quantity, unit), 95, 100)
end

local function itemKeyFor(auction)
  return auction and auction.itemKey
end

local function keyForLot(auction)
  local itemID = auction and (auction.itemID or (auction.itemKey and auction.itemKey.itemID))
  local isCommodity = auction and auction.isCommodity
  if not positive(itemID) then return nil end
  return GC.Acquisitions.PositionKey(itemID, itemKeyFor(auction), isCommodity), itemID, isCommodity
end

-- The unit price of one of the player's own live auctions.
--
-- This divided buyoutAmount by the stack size unconditionally, which is right
-- for an item auction and wrong for a commodity -- and every reagent, ore, herb
-- and flask a seller posts is a commodity. Five Arcane Crystals posted at 92g12s
-- each were reported as listed at 18g42s40c, because 921200/5 = 184240, and
-- every number downstream inherited it: the projected proceeds, and therefore a
-- profit of -52g49s72c on a position that was actually making 17g51s a unit.
--
-- Commodities are priced per unit throughout this API -- PostCommodity takes a
-- unit price, GetCommoditySearchResultInfo returns one -- and buyoutAmount
-- follows suit. An item auction carries the total for the whole stack.
--
-- Fails toward NOT dividing when the kind is unknown. GetOwnedAuctions does not
-- report isCommodity itself (see GC.SellOwned.Classify in Services/Sell/Owned.lua), so
-- unknown is a real state, and for a genuine item auction the divisor is almost
-- always 1 anyway -- in retail, anything that stacks IS a commodity. Dividing on
-- a guess understates the price, which reads as selling far below market and
-- would have the player cancel a perfectly good listing.
local function lotUnit(auction)
  if positive(auction.unitPrice) then return auction.unitPrice end
  if not positive(auction.buyoutAmount) then return nil end
  if auction.isCommodity == false and positive(auction.quantity) and auction.quantity > 1 then
    return math.floor(auction.buyoutAmount / auction.quantity)
  end
  return auction.buyoutAmount
end

-- Whether a lot is one variant of its item -- one item level, one pet species -- rather than
-- the item as the tab has always keyed it: a caged pet (the key carries its species, or the link
-- is a battle-pet link) or an item link carrying bonus IDs, whose level the link cannot state.
-- Such a lot keeps being priced by its own key once nothing is left in the bags (Build).
local function lotIsVariant(auction)
  local key = auction.itemKey
  if type(key) == "table" and positive(key.battlePetSpeciesID) then return true end
  -- Bonus IDs on an item whose key carries no item level (non-gear) make no level variant: its
  -- key is the bare one, and so is its market (review N8).
  if type(key) == "table" and not positive(key.itemLevel) then return false end
  local link = auction.itemLink
  if type(link) ~= "string" then return false end
  if link:find("battlepet:", 1, true) then return true end
  local payload = link:match("|H(item:[^|]+)|h") or link:match("^(item:.-)$")
  if not payload then return false end
  local fields = {}
  for field in (payload .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = field end
  local bonusCount = tonumber(fields[14])
  return bonusCount ~= nil and bonusCount > 0
end

-- Whether an item position key "item:id:level:suffix:pet" names more than the bare item: the
-- key the bag side prices by its own search (GC.Sell._SlotKey's plain test, the other way round).
local function keyedItem(positionKey)
  if type(positionKey) ~= "string" then return false end
  local level, suffix, pet = positionKey:match("^item:%d+:(%d+):(%d+):(%d+)$")
  if not level then return false end
  return tonumber(level) > 0 or tonumber(suffix) > 0 or tonumber(pet) > 0
end

-- Enum.AuctionStatus.Sold, both games (AuctionHouseDocumentation.lua; Core/CraftQueue.lua's
-- SOLD). A sold auction stays in the owned list until its gold is collected, and it is no
-- longer a listing: Blizzard's own list greys it and allows no cancel. Read as one, 31 linen
-- sold at 24c came back as one lot at 7s44c (the sale's total) with 112 seconds left, on MY
-- LOTS as UNDERCUT and in the cancel queue, and that price went into GoldCapDB.ownedLots for
-- the companion to upload and into the price a later invoice is matched by (owner's save,
-- WoW: Forever, 2026-11-06). So it is never a lot: it comes back in a list of its own (below).
local AUCTION_SOLD = 1
GC.SellPositions.AUCTION_SOLD = AUCTION_SOLD

--- lots, sold: the player's live lots, and the sold rows the client still holds until their gold is
-- collected. A part-sold lot is ONE auctionID in TWO rows (owner's read, WoW: Forever, 2026-11-21:
-- 5 Shellfish sold, buyoutAmount 1100 the sale's total, and 10 still up at 220 each), so the live
-- lot of a sold row's auctionID carries `soldQty` and `soldTotal` (nil while nothing sold): listed
-- plus sold is what went up. A sold row is { auctionID, itemID, positionKey, isCommodity, soldQty,
-- soldTotal (nil when the client gives none), seenAt, deliverAt, itemName (gear's own name, when
-- the caller read one: Owned.Classify) }, MY LOTS' SOLD OUT and its banner
-- (Core/SoldLots.lua); never a lot, so nothing that reads lots (the cancel queue, the upload,
-- the deck count) can take it for one.
-- `deliverAt` is when its gold reaches the mailbox, nil without a countdown: a sold row's time
-- left is the delivery's (Blizzard's AuctionHouseUtil.FormatTimeLeftTooltip writes it with
-- AUCTION_HOUSE_TIME_LEFT_FORMAT_SOLD, "Delivered in: %s", both games), and until then the mail
-- is the pending invoice ("seller_temp_invoice", AUCTION_INVOICE_PENDING_FUNDS_COLON).
function GC.SellPositions.NormalizeOwnedLots(auctionInfos, seenAt)
  local lots, sold = {}, {}
  for _, auction in ipairs(auctionInfos or {}) do
    local positionKey, itemID, isCommodity = keyForLot(auction)
    local quantity = positive(auction.quantity) and auction.quantity or 1
    if auction.status == AUCTION_SOLD then
      if positionKey and positive(auction.auctionID) and exact(seenAt or 0) then
        sold[#sold + 1] = { auctionID = auction.auctionID, itemID = itemID, positionKey = positionKey,
          isCommodity = isCommodity == true, soldQty = quantity, itemName = auction.itemName,
          soldTotal = positive(auction.buyoutAmount) and auction.buyoutAmount or nil, seenAt = seenAt or 0,
          deliverAt = positive(auction.timeLeftSeconds) and (seenAt or 0) + auction.timeLeftSeconds or nil }
      end
    else
      local unitPrice = lotUnit(auction)
      if positionKey and positive(unitPrice) and positive(auction.auctionID) and exact(seenAt or 0) then
        -- My-auctions (docs/superpowers/specs/2026-09-06-my-auctions-design.md): carried here,
        -- not computed later, because this is the one place that already has both the auction
        -- and the seenAt it was read at. Only a genuine, positive, whole-second countdown counts
        -- -- a fractional or non-positive timeLeftSeconds is not a real API answer.
        local expiresAt = positive(auction.timeLeftSeconds) and ((seenAt or 0) + auction.timeLeftSeconds) or nil
        lots[#lots + 1] = { positionKey = positionKey, itemID = itemID, quantity = quantity,
          unitPrice = unitPrice, auctionID = auction.auctionID, firstSeenAt = seenAt or 0,
          isCommodity = isCommodity == true, expiresAt = expiresAt,
          variant = (isCommodity ~= true and lotIsVariant(auction)) or nil,
          itemLink = type(auction.itemLink) == "string" and auction.itemLink or nil }
      end
    end
  end
  local liveByID = {}
  for _, lot in ipairs(lots) do liveByID[lot.auctionID] = lot end
  for _, row in ipairs(sold) do
    local lot = liveByID[row.auctionID]
    if lot then
      lot.soldQty = add(lot.soldQty or 0, row.soldQty) or lot.soldQty
      if row.soldTotal then lot.soldTotal = add(lot.soldTotal or 0, row.soldTotal) or lot.soldTotal end
    end
  end
  return lots, sold
end

local function quoteInfo(quotes, itemID, now, maxAge)
  local quote = GC.QuoteCache.Latest(quotes, itemID)
  if type(quote) == "number" and positive(quote) then
    return quote, quote, nil
  end
  if type(quote) ~= "table" or not positive(quote.unit) then return nil, nil, nil end
  local age = GC.QuoteCache.Age(quotes, itemID, now)
  local freshQuote = GC.QuoteCache.Fresh(quotes, itemID, now, maxAge)
  local fresh = freshQuote == quote and quote.stale ~= true and (quote.fresh == true
    or (age ~= nil and age <= (maxAge or QUOTE_MAX_AGE)))
  return fresh and quote.unit or nil, quote.unit, age
end

local function freshUnit(freshQuote)
  if type(freshQuote) == "number" and positive(freshQuote) then return freshQuote end
  if type(freshQuote) ~= "table" or not positive(freshQuote.unit) then return nil, "missing_quote" end
  if freshQuote.stale == true or freshQuote.fresh == false or freshQuote.at ~= nil then
    return nil, "stale_quote"
  end
  if freshQuote.fresh == true then return freshQuote.unit end
  return nil, "missing_quote"
end

local function compatibleBatch(batch, context)
  return type(batch) == "table" and batch.character == context.char and batch.region == context.region
    and positive(batch.itemID) and positive(batch.remainingQty) and exact(batch.remainingTotal)
end

local function stableLotOrder(left, right)
  local leftSeenAt, rightSeenAt = left.firstSeenAt or 0, right.firstSeenAt or 0
  if leftSeenAt ~= rightSeenAt then return leftSeenAt < rightSeenAt end
  return left.auctionID < right.auctionID
end

local function stablePositionOrder(left, right)
  local leftScope = left.scopeKey or left.unresolvedKey or ""
  local rightScope = right.scopeKey or right.unresolvedKey or ""
  if leftScope ~= rightScope then return leftScope < rightScope end
  return (left.positionKey or left.unresolvedKey or "") < (right.positionKey or right.unresolvedKey or "")
end

local function positionFor(positions, key, itemID, context)
  local position = positions[key]
  if position then return position end
  position = { itemID = itemID, positionKey = key,
    scopeKey = GC.Acquisitions.ScopeKey(key, context), character = context.char, region = context.region,
    batches = {}, sources = {}, trackedQty = 0, listedQty = 0, exposureQty = 0,
    allocations = {}, knownQty = 0, knownCost = 0, coverage = "UNKNOWN", ownedLots = {},
    bagQty = 0, bagStacks = {},
    listedValue = 0, freshMarketUnit = nil, displayMarketUnit = nil, quoteAge = nil,
    projectedNet = nil, profit = nil, profitAtHold = nil, status = "UNLISTED", ahead = nil, outlook = nil,
    pendingAcquisitions = {}, pendingQty = 0, sellerEvidence = {},
    facts = { soldPending = false, pendingPurchase = false, undercut = false } }
  positions[key] = position
  return position
end

-- Whether a batch may speak about what this item IS, as opposed to what is still held.
--
-- Deliberately weaker than compatibleBatch: it does NOT require a remaining quantity. Selling
-- your last unit tells you nothing new about whether the item trades as a commodity, and the
-- two questions -- "what do I still own" and "what is this item's auction identity" -- were
-- being answered from the same filtered list. So the moment an item's last KEYED batch reached
-- zero, every keyless batch for it was orphaned into its own REPAIR_IDENTITY row: fourteen rows
-- for one herb, with no cost, no market and no Post button, while an identical herb with a
-- single leftover unit collapsed into one correct row. Identity is not consumed by selling.
local function identityBatch(batch, context)
  return type(batch) == "table" and batch.character == context.char and batch.region == context.region
    and positive(batch.itemID) and type(batch.positionKey) == "string" and batch.positionKey ~= ""
end

local function uniqueVariants(batches, ownedLots)
  local variants = {}
  for _, batch in ipairs(batches) do
    if type(batch.positionKey) == "string" then variants[batch.positionKey] = true end
  end
  for _, ownedLot in ipairs(ownedLots) do
    if type(ownedLot.positionKey) == "string" then variants[ownedLot.positionKey] = true end
  end
  local only, count
  for key in pairs(variants) do only, count = key, (count or 0) + 1 end
  return count == 1 and only or nil
end

local function addBatch(position, batch)
  position.batches[#position.batches + 1] = batch
  local trackedQty = add(position.trackedQty, batch.remainingQty)
  local source = batch.source or "unknown"
  local sourceQty = add(position.sources[source] or 0, batch.remainingQty)
  if not trackedQty or not sourceQty then
    position.invalid = true
    position.trackedQty, position.sources[source] = nil, nil
    return
  end
  position.trackedQty, position.sources[source] = trackedQty, sourceQty
  position.itemName = position.itemName or batch.itemName
end

-- What a position's held units are costed from: its own batches, then the lots of it bought on
-- another computer (Core/SiteLots.lua), which the allocator draws last. Those lots are kept out of
-- `batches`: they hold no stock here, and nothing that books or retires reads them.
local function costBatches(position)
  if not position.siteLots then return position.batches end
  local all = {}
  for _, batch in ipairs(position.batches) do all[#all + 1] = batch end
  for _, batch in ipairs(position.siteLots) do all[#all + 1] = batch end
  return all
end

local function addPending(position, pending)
  position.pendingAcquisitions[#position.pendingAcquisitions + 1] = pending
  position.facts.pendingPurchase = true
  position.itemName = position.itemName or pending.itemName
  if pending.quantity ~= nil then
    local pendingQty = add(position.pendingQty, pending.quantity)
    local sourceQty = add(position.sources.auction_house or 0, pending.quantity)
    if not pendingQty or not sourceQty then
      position.invalid = true
      position.pendingQty, position.sources.auction_house = nil, nil
      return
    end
    position.pendingQty, position.sources.auction_house = pendingQty, sourceQty
  end
end

local function addLot(position, ownedLot)
  position.ownedLots[#position.ownedLots + 1] = ownedLot
  local listedQty = add(position.listedQty, ownedLot.quantity)
  local value = valueFor(ownedLot.quantity, ownedLot.unitPrice)
  local listedValue = value and add(position.listedValue, value)
  if not listedQty or not listedValue then
    position.invalid = true
    position.listedQty, position.listedValue = nil, nil
    return
  end
  position.listedQty, position.listedValue = listedQty, listedValue
  -- What the lot already sold of itself (NormalizeOwnedLots): nil until something has.
  if positive(ownedLot.soldQty) then position.soldQty = add(position.soldQty or 0, ownedLot.soldQty) end
  if positive(ownedLot.soldTotal) then position.soldTotal = add(position.soldTotal or 0, ownedLot.soldTotal) end
end

--- Whether a position is a commodity's: its key says so ("commodity:<id>", GC.Acquisitions.
-- PositionKey; an item's is "item:..."). The kind picks the price grid (GC.Flips.PriceStep): on
-- WoW: Forever a commodity takes copper and an item only whole silver (owner, 2026-11-06). false
-- for an item, and for a position with no key, which is posted on an item's grid.
function GC.SellPositions.IsCommodity(position)
  return type(position) == "table" and type(position.positionKey) == "string"
    and position.positionKey:find("commodity:", 1, true) == 1
end

-- Whether a sale tape is too old to price by, and whether it holds enough sales to.
local function tapeStale(tape, now)
  local at = type(tape) == "table" and tape.at or nil
  return type(at) == "number" and type(now) == "number" and now - at > GC.SellPositions.TAPE_STALE_HOURS * 3600
end

local function tapeTells(tape)
  return type(tape) == "table" and type(tape.hours) == "number" and tape.hours >= GC.SellPositions.TAPE_OVERCUT_HOURS
    and type(tape.sales) == "number" and tape.sales >= GC.SellPositions.TAPE_OVERCUT_SALES
    and positive(tape.median)
end

-- What a dear version of a piece ("of the Bear") bought on WoW: Forever's ITEMS is posted at today:
-- the share of its median the buy was planned at (GC.ForeverItemMarket.ExitShare), less for each
-- whole day since the latest such buy, so a new piece does not open at an old one's price. nil for any
-- other piece: one the player came by otherwise, one a followed group prices, or one whose version's
-- sales are not known. With none left in the bags the version is read off a lot's own link.
local function dearUnit(position, salesFor, now)
  local IM = GC.ForeverItemMarket
  if not (IM and salesFor) or position.variantKind ~= "level" or position.rule or type(now) ~= "number" then return nil end
  local boughtAt
  for _, batch in ipairs(position.batches or {}) do
    if batch.source == "goldcap" and positive(batch.remainingQty) and type(batch.acquiredAt) == "number" then
      boughtAt = math.max(boughtAt or batch.acquiredAt, batch.acquiredAt)
    end
  end
  if not boughtAt then return nil end
  local tape, lot = position.tape, position.ownedLots[1]
  if not tape and lot and type(lot.itemLink) == "string" then tape = salesFor(position.itemID, lot.itemLink) end
  if tapeStale(tape, now) or not tapeTells(tape) or not IM.IsDear(tape.median, true) then return nil end
  return math.floor(tape.median * IM.ExitShare(tape.median, true, math.floor((now - boughtAt) / 86400)) + 1e-6)
end

local function decoratePosition(position, quotes, statsByItemID, now, quoteMaxAge, chosenUnits, scanProjects, rules,
    defaultPrice, cancelForfeit, oneLevelPerItem, salesFor, relistDeposit, gearFlipFor, loweredFor)
  table.sort(position.ownedLots, stableLotOrder)
  -- The lot's kind, for every price below that lands on the auction house's grid.
  local commodity = GC.SellPositions.IsCommodity(position)
  -- An item-level variant is priced from a search for its own ItemKey, filed under its own
  -- `quoteKey` (Services/Sell/Quotes.lua); anything else under its itemID, as ever.
  local quoteID = position.quoteKey or position.itemID
  local fresh, display, age = quoteInfo(quotes, quoteID, now, quoteMaxAge)
  position.freshMarketUnit, position.displayMarketUnit, position.quoteAge = fresh, display, age
  if position.invalid then
    position.exposureQty, position.allocations, position.knownQty, position.knownCost = nil, {}, 0, 0
    position.coverage, position.projectedNet, position.profit = "UNKNOWN", nil, nil
    position.status, position.ahead, position.outlook, position.recommendation = "NO_COST", nil, nil, nil
    return
  end
  local accountedExposure = position.listedQty > 0 and position.listedQty or position.trackedQty
  position.accountedExposureQty = accountedExposure
  position.exposureQty = add(accountedExposure, position.pendingQty or 0)
  if not position.exposureQty then
    position.invalid = true
    position.exposureQty, position.allocations, position.knownQty, position.knownCost = nil, {}, 0, 0
    position.coverage, position.projectedNet, position.profit = "UNKNOWN", nil, nil
    position.status, position.ahead, position.outlook, position.recommendation = "NO_COST", nil, nil, nil
    return
  end
  -- The cost basis covers everything the player physically holds RIGHT NOW -- listed on the AH
  -- plus sitting in the bags -- not whichever slice happens to be listed. This is the incident
  -- fix: a 24-unit listing used to cap the FIFO allocation at 24, so 94 cheap units sitting in
  -- the bags were invisible to COST/UNIT and the row read as a loss that was not real.
  --
  -- `exposureQty` above is left exactly as it was (listedQty alone once anything is listed, else
  -- trackedQty, plus pending) -- it feeds SellOutlook's queue-depth math and RepostAdvice/
  -- RecommendPost's `qty` argument below, both asking "how many units are moving through the
  -- pipeline" (UI/Sell/CostDialog.lua's uncostedQty/canSetCost already documents that this field stays
  -- capped at listedQty on purpose and works around it with trackedQty; nothing here changes
  -- that fact). `heldQty` answers a different question -- "what did the units I am holding right
  -- now cost" -- and only the allocation, knownQty/knownCost and coverage below follow it.
  --
  -- physicalQty (listed + bags) wins whenever there is any physical evidence at all; trackedQty
  -- is kept ONLY as the fallback for a position with nothing listed and nothing yet scanned into
  -- the bags (e.g. a GoldCap purchase still sitting in the mail) -- there is no better estimate
  -- of what is held in that state, and dropping it would make every unpicked-up purchase read as
  -- uncosted. pendingQty is deliberately excluded: a pending acquisition has not landed yet, so
  -- there is nothing physical to cost it against.
  local physicalQty = add(position.listedQty or 0, position.bagQty or 0)
  if not physicalQty then
    position.invalid = true
    position.exposureQty, position.allocations, position.knownQty, position.knownCost = nil, {}, 0, 0
    position.coverage, position.projectedNet, position.profit = "UNKNOWN", nil, nil
    position.status, position.ahead, position.outlook, position.recommendation = "NO_COST", nil, nil, nil
    return
  end
  local heldQty = physicalQty > 0 and physicalQty or position.trackedQty
  position.heldQty = heldQty
  local allocation = heldQty > 0 and GC.Acquisitions.Allocate(costBatches(position), heldQty)
  if allocation then
    position.allocations, position.knownQty, position.knownCost = allocation.allocations,
      allocation.knownQty, allocation.knownCost
    position.coverage = allocation.knownQty == 0 and "UNKNOWN"
      or allocation.knownQty < heldQty and "PARTIAL" or "COMPLETE"
  end
  -- projectedNet/profit are computed BELOW, after the recommendations -- they must price at
  -- the same number Post actually uses (see the projected block's own comment), and the
  -- queue-at-exit recommendation does not exist yet at this point in the walk.

  local levels = type(quotes and quotes[quoteID]) == "table" and quotes[quoteID].levels or nil
  -- Kept on the position, not just used and dropped. Every price decision below already reads
  -- the live book -- the floor, the recommendation, the depth ahead of your own lot -- and the
  -- one thing the seller could never see was the book itself. The Sell tab shows a price it
  -- picked and, until now, nothing about what that price is standing on.
  position.levels = levels
  -- The imported market data is keyed by item ID, and the site merges every item level of a
  -- piece of gear into one row -- and every caged pet into Pet Cage, across all species. A
  -- variant (keyed by its own ItemKey, `quoteKey`) therefore has no market figure: no value, no
  -- sales, no reach, no floor. Its price is its own live book's; a 15g pet was floored to 225g
  -- off the Pet Cage median (review I4). Items keyed as they always were keep their data.
  local petSpecies = type(position.quoteKey) == "string" and tonumber(position.quoteKey:match(":(%d+)$")) or nil
  local keyLevel = type(position.quoteKey) == "string" and tonumber(position.quoteKey:match("^item:%d+:(%d+):")) or 0
  -- A key with no level and no species is the bare one (bonus IDs on a non-gear item): no
  -- variant, and its data is its own (review N8).
  --
  -- WoW: Forever (`oneLevelPerItem`): an item ID has one item level there, and its ItemKey states
  -- it for gear, bags, scrolls and recipes alike (the owner's save, 2026-11-06: item:828:5:0:0 for
  -- Small Blue Pouch, item:2773:8:0:0), so a level alone tells no variant apart, and the scan's and
  -- the crowd's figures are per item ID. Read as a variant, every non-commodity there had no AH
  -- value and no floor: a pouch worth 3s was posted at 1s to match one troll lot. Only a suffix
  -- ("... of the Bear") or a pet makes a variant there. The search still goes by the stack's own
  -- key (`quoteKey`), the one the client answers for.
  local keySuffix = type(position.quoteKey) == "string"
    and tonumber(position.quoteKey:match("^item:%d+:%d+:(%d+):")) or 0
  local levelVariant = keyLevel > 0 and not (oneLevelPerItem and keySuffix == 0)
  position.variantKind = position.quoteKey and ((petSpecies or 0) > 0 and "pet" or levelVariant and "level" or nil)
    or nil
  local marketStats = not position.variantKind and statsByItemID and statsByItemID[position.itemID] or nil
  -- WoW: Forever (`salesFor`, GC.Data.ForeverSales): what this item sold on the player's auction
  -- house lately, which Core/ForeverPace.lua reads the pace from and the post recommendation below
  -- its overcut. Per item ID, so a variant has none, as it has no market figures -- except a
  -- suffixed piece of gear (ClickUp 1an60dzy9nt): its own version's sales, which `salesFor` reads
  -- off its bag stack's link when the site tells the item's versions apart.
  if not position.variantKind then
    position.tape = salesFor and salesFor(position.itemID) or nil
  else
    local stack = position.variantKind == "level" and type(position.bagStacks) == "table" and position.bagStacks[1]
    local link = type(stack) == "table" and type(stack.link) == "string" and stack.link or nil
    position.tape = link and salesFor and salesFor(position.itemID, link) or nil
  end
  if tapeStale(position.tape, now) then position.tape = nil end
  -- Followed groups (spec/sell_group_rules_spec.lua): the selling rule of the group the player
  -- follows that holds this item, read at this position's own item level, so a variant under the
  -- group's level gets the rule without its prices (Core/GroupRules.lua). Handed in by the caller
  -- (`rules`, Services/Sell/Compose.lua) as functions: this file reads no SavedVariables. Gear
  -- with no variant key (no bonus IDs) still states its level in its position key,
  -- item:<id>:<level>:<suffix>:0; a commodity's key and a pet's state none.
  local ruleLevel = keyLevel > 0 and keyLevel
    or type(position.positionKey) == "string" and tonumber(position.positionKey:match("^item:%d+:(%d+):%d+:0$"))
    or 0
  local rule = rules and rules.ruleFor and rules.ruleFor(position.itemID, ruleLevel) or nil
  position.rule = type(rule) == "table" and rule or nil
  if position.rule then
    position.rulePostQty = positive(rule.perItem) and rule.perItem or nil
    position.ruleDurationIndex = rule.durationIndex
    local rounds = rules.roundsFor and rules.roundsFor(position.itemID) or 0
    position.sellRounds = exact(rounds) and rounds or 0
  end
  position.trendPct = marketStats and marketStats.trend or nil
  position.marketValue = marketStats and marketStats.mv or nil
  position.soldPerDay = marketStats and marketStats.sold or nil
  -- WoW: Forever (args.scanProjects): the player's own full scan is the market there, and the
  -- live walk often waits on the throttle. So with no fresh quote, the PROJECTION -- and only it
  -- -- prices from the scan's value. Posting and cancelling still wait for a live price.
  local projectFrom = fresh
  if not projectFrom and scanProjects and marketStats and marketStats.source == "scan"
      and positive(marketStats.mv) then
    projectFrom = marketStats.mv
  end
  -- The imported market value. Fetched all along for its sold/day and trend, and
  -- its price ignored -- which is how a single cheap lot became both the price
  -- GoldCap recommended and the price Post listed at. It is not the price; it is
  -- the sanity check on the price. See GC.Flips.PostFloor.
  position.postFloor = GC.Flips.PostFloor({ marketUnit = fresh, mv = position.marketValue,
    levels = levels, sold = position.soldPerDay,
    heldQty = (position.bagQty or 0) + (position.listedQty or 0) })
  -- A followed group's floor raises this floor and never lowers it ("the rule floor raises the
  -- floor and never lowers it"). Composed here, the one place the floor is, so the row, the
  -- queue, the recommendations below and the post plan all hold the same number.
  local ruleFloor = position.rule and position.rule.floorUnit
  if positive(ruleFloor) and not (positive(position.postFloor) and position.postFloor >= ruleFloor) then
    position.postFloor = ruleFloor
  end

  local cheapestListedUnit
  for _, ownedLot in ipairs(position.ownedLots) do
    if not cheapestListedUnit or ownedLot.unitPrice < cheapestListedUnit then cheapestListedUnit = ownedLot.unitPrice end
  end
  position.facts.undercut = position.listedQty > 0 and fresh ~= nil
    and cheapestListedUnit ~= nil and cheapestListedUnit > fresh
  -- The expensive direction, which had no name and no warning until it cost
  -- real gold twice: your own listing sits far BELOW what the item is worth.
  -- `undercut` above is the cheap direction -- somebody else is under you, and
  -- the worst case is that you wait. This one is money leaving, and it happens
  -- silently, because a listing posted against a thin cheap lot looks perfectly
  -- normal until that lot clears and the book springs back.
  --
  -- Measured against the better of two references, because they fail in
  -- opposite directions. The live competing ask is hard evidence -- if others
  -- are asking 92g and you are asking 18g, you are giving it away, full stop --
  -- but it collapses to your own price when you are the only seller, which is
  -- exactly the Sanguithorn shape. The imported market value covers that, and is
  -- in turn the one that can be stale. Taking the higher of the two means an
  -- alarm needs only one of them to be right.
  local reference = math.max(fresh or 0, position.marketValue or 0)
  local valueFloor = reference > 0
    and math.floor(reference * (GC.Flips.UNDERPRICE_FLOOR or 0.75)) or nil
  position.facts.underpriced = position.listedQty > 0 and valueFloor ~= nil
    and cheapestListedUnit ~= nil and cheapestListedUnit < valueFloor
  position.underpricedUnit = position.facts.underpriced and cheapestListedUnit or nil
  if position.coverage ~= "COMPLETE" then
    position.status = position.coverage == "PARTIAL" and "PARTIAL_COST" or "NO_COST"
  elseif position.facts.undercut then
    position.status = "UNDERCUT"
  elseif position.facts.soldPending then
    position.status = "SOLD_PENDING"
  elseif position.listedQty > 0 then
    position.status = "LISTED"
  else
    position.status = "UNLISTED"
  end
  -- The exit this position was underwritten at: sniper-bought batches store the stress exit
  -- their purchase was approved against (Acquisitions.RecordGoldCap's targetUnit). The highest
  -- one among batches still holding stock feeds RecommendPost's queue-at-exit rule; positions
  -- with no sniper history have none and keep plain match/undercut pricing.
  local targetUnit
  for _, batch in ipairs(position.batches or {}) do
    if (batch.remainingQty or 0) > 0 and type(batch.targetUnit) == "number" and batch.targetUnit > 0 then
      if not targetUnit or batch.targetUnit > targetUnit then targetUnit = batch.targetUnit end
    end
  end
  position.targetUnit = targetUnit
  local sniperSettings = GC.db and GC.db.settings and GC.db.settings.sniper or nil
  local absorbHours = sniperSettings and sniperSettings.wallAbsorbHours or nil
  local spikePct = sniperSettings and sniperSettings.spikeTrendPct or nil
  -- The two posting ceilings reach RecommendPost only through here, and only while the player
  -- has overcut on -- RecommendPost itself never reads settings. A save without the field yet
  -- (ApplyDefaults runs at login) counts as on, matching the default. reach is the real
  -- ceiling (what this item's floor actually reaches in a day, import R section); the
  -- cheap-quarter line is the fallback for items and imports that carry no reach figure, and
  -- both travel together so RecommendPost can say which one bound the price.
  local overcutOn = not sniperSettings or sniperSettings.overcut ~= false
  local quarterUnit = overcutOn and marketStats and marketStats.p25 or nil
  local reachUnit = overcutOn and marketStats and marketStats.reach or nil

  position.ahead = GC.Flips.DepthBelow(levels, position.ownedLots[1] and position.ownedLots[1].unitPrice)
  position.outlook = GC.Flips.SellOutlook({ ahead = position.ahead, qty = position.exposureQty,
    sold = marketStats and marketStats.sold, trend = marketStats and marketStats.trend })
  -- paidUnit is knownCost/knownQty, not knownCost/exposureQty: knownCost now covers heldQty
  -- (listed + bags), and knownQty equals heldQty exactly whenever coverage is COMPLETE (the
  -- guard both branches share), so this is the same per-unit figure COST/UNIT itself displays
  -- (UI/Sell/Row.lua). Dividing by exposureQty here would price the FULL blended cost per the
  -- narrower listed-only quantity -- exactly the incoherence this fix exists to remove.
  if position.coverage == "COMPLETE" and position.listedQty > 0 then
    position.recommendation = GC.Flips.RepostAdvice({ paidUnit = position.knownCost and math.floor(position.knownCost / position.knownQty),
      marketUnit = fresh, levels = levels, sold = position.soldPerDay, qty = position.exposureQty,
      floor = position.postFloor, reachUnit = reachUnit, quarterUnit = quarterUnit, isCommodity = commodity })
  elseif position.coverage == "COMPLETE" then
    position.recommendation = GC.Flips.RecommendPost(position.knownCost and math.floor(position.knownCost / position.knownQty),
      fresh, position.marketValue, { levels = levels, sold = position.soldPerDay, floor = position.postFloor,
        targetUnit = targetUnit, absorbHours = absorbHours, spikePct = spikePct,
        trendPct = marketStats and marketStats.trend, reachUnit = reachUnit, quarterUnit = quarterUnit,
        isCommodity = commodity })
  elseif positive(position.bagQty) and fresh then
    -- Stock GoldCap never bought still deserves an answer to "what should I list this at".
    -- No cost basis means no breakeven and no belowCost warning -- RecommendPost already
    -- degrades to exactly that on a nil paidUnit, rather than inventing a cost from the market.
    position.recommendation = GC.Flips.RecommendPost(nil, fresh, position.marketValue,
      { levels = levels, sold = position.soldPerDay, floor = position.postFloor,
        reachUnit = reachUnit, quarterUnit = quarterUnit, isCommodity = commodity })
  else
    position.recommendation = nil
  end

  -- What would I list the stock in my BAGS at -- a narrower, always-the-same question than
  -- `position.recommendation` above, which sometimes answers a different one: once coverage is
  -- COMPLETE and something is already listed, `recommendation` is RepostAdvice-shaped
  -- ({action, reason, rec}, no top-level `.unit`) and answers "should I cancel and relist the
  -- lot that's already up" instead. Bag stock still needs a post price of its own even when the
  -- SAME item is partly listed -- 100 bought, 50 posted, 50 still in the bags -- and conflating
  -- the two questions into one field is exactly what made GC.PostQueue skip that position: it
  -- read `recommendation.unit`, found no top-level `.unit` on the RepostAdvice shape, and
  -- reported `no_fresh_price` for a row whose own Post button, right beside it, worked fine
  -- (BuildPostPlan never reads `recommendation` at all). Computed for every position that has
  -- bag stock, independently of listedQty and of what `recommendation` above decided; `paidUnit`
  -- mirrors the COMPLETE branch above exactly when coverage is COMPLETE, and is nil otherwise --
  -- the same "no cost basis, no breakeven, no belowCost warning" degradation the untracked-stock
  -- branch above already relies on.
  -- Same re-derivation as the recommendation branches above: knownCost/knownQty, not
  -- knownCost/exposureQty (see that comment for why).
  local paidUnit = position.coverage == "COMPLETE"
    and (position.knownCost and math.floor(position.knownCost / position.knownQty)) or nil
  -- WoW: Forever (A5): RecommendPost climbs a rung above the cheapest ask only with a sales rate
  -- and a ceiling, and Forever's market data carries neither. The sale tape gives both -- units a
  -- day and the median sale price -- once it holds TAPE_OVERCUT_HOURS and TAPE_OVERCUT_SALES, and
  -- only to the post's own call: the repost advice and the row's recommendation above stay as they
  -- were. The market's own figures, where there are any, come first. Under overcut's own setting.
  local tape = position.tape
  local tapeSold, tapeReach
  if overcutOn and tapeTells(tape) then
    tapeSold, tapeReach = tape.perDay, tape.median
  end
  -- spikePct travels alongside targetUnit here for the same reason it does in the
  -- `recommendation` branch above: without it, the queue-at-exit deflation this options
  -- table enables (opts.targetUnit + opts.levels + opts.sold) falls back to the shared
  -- default instead of the player's own settings.sniper.spikeTrendPct, so PROFIT/UNIT and
  -- the Post button could price the SAME bag stock differently depending on which branch
  -- happened to compute it -- one honoring the player's setting, one silently ignoring it.
  local postOpts = { levels = levels, sold = position.soldPerDay or tapeSold, floor = position.postFloor,
    targetUnit = targetUnit, absorbHours = absorbHours, spikePct = spikePct,
    trendPct = marketStats and marketStats.trend, reachUnit = reachUnit or tapeReach, quarterUnit = quarterUnit,
    isCommodity = commodity }
  -- A suffixed piece of WoW: Forever gear (ClickUp 1an60dzy9nt) has no market value as a variant,
  -- and with no other lot of it up nothing priced its post at all. With its own version's tape it
  -- falls back to the exit its buy on the Deals board was planned at: 90% of that version's median, or
  -- of what the site says a version seldom sold is worth (GC.ForeverItemMarket.C.EXIT_SHARE). Above, the tape already caps the climb over lots that are up.
  local fallbackValue = position.marketValue
  local IM = GC.ForeverItemMarket
  if fallbackValue == nil and position.variantKind and IM then
    local worth = tape and tape.rare or tapeTells(tape) and tape.median or nil
    if worth then fallbackValue = math.floor(worth * IM.C.EXIT_SHARE) end
  end
  if positive(position.bagQty) then
    position.postRecommendation = GC.Flips.RecommendPost(paidUnit, fresh, fallbackValue, postOpts)
  else
    position.postRecommendation = nil
  end

  -- The seller's default price (Settings, POSTING; spec/sell_default_price_spec.lua): MATCH,
  -- UNDERCUT or MARKET in place of GoldCap's own price as what every item opens at, filled exactly
  -- as the item panel's chips fill (FillUnit). GoldCap's floor and a followed group's still hold
  -- (postFloor raises it), the step down below starts from it, and a price the seller typed still
  -- replaces it. Mode "default", which BuildPostPlan lists at as it stands; GoldCap's own price
  -- stays on as `goldcapUnit`, for the GOLDCAP chip. No default, or nothing to fill from (no ask
  -- but the player's own, no market value), and GoldCap's own price stands.
  local baseRec = position.postRecommendation
  local defaultUnit = type(baseRec) == "table" and fresh and GC.SellPositions.FillUnit(defaultPrice,
    GC.SellPositions.CheapestCompetingUnit(levels), position.marketValue, commodity) or nil
  if defaultUnit then
    defaultUnit = GC.Flips.SilverUp(math.max(defaultUnit, position.postFloor or 0), commodity) or defaultUnit
    baseRec.goldcapUnit, baseRec.unit, baseRec.mode, baseRec.defaultId = baseRec.unit, defaultUnit, "default",
      defaultPrice
    baseRec.belowCost = (baseRec.breakeven ~= nil and defaultUnit < baseRec.breakeven) or false
  end

  -- Step down ("step-down" in spec/sell_group_rules_spec.lua): a followed group's rule with a step
  -- posts stepPct of the usual price cheaper for each time the item came back unsold since its
  -- last sale (Core/SellRounds.lua), never under the floor composed above and never above what
  -- the market already gives. Before the first unsold round the market's price stands, above the
  -- usual one too (owner, 2026-10-23): the recommendation already guards against a lone dear
  -- listing. A lowered price is mode "rule", which BuildPostPlan lists at as it stands, even under
  -- the cheapest ask.
  local stepRec = position.postRecommendation
  local rounds = position.sellRounds or 0
  if rounds > 0 and position.rule and positive(position.rule.stepPct) and positive(position.rule.usualUnit)
      and type(stepRec) == "table" and positive(stepRec.unit) then
    local step = math.floor(position.rule.usualUnit * math.max(0, 100 - position.rule.stepPct * rounds) / 100)
    local target = GC.Flips.SilverUp(math.max(position.postFloor or 0, math.min(stepRec.unit, step)), commodity)
    if target and target < stepRec.unit then
      stepRec.unit, stepRec.mode, stepRec.ruleRounds = target, "rule", rounds
      stepRec.belowCost = (stepRec.breakeven ~= nil and target < stepRec.breakeven) or false
    end
  end

  -- A dear version bought on ITEMS (dearUnit): at its price of the day, or the one above when that is
  -- lower, never under what gives its money back after the cut. Mode "rule": the post plan lists at
  -- it as it stands. A price the seller typed still wins (below).
  local dear = dearUnit(position, salesFor, now)
  local dearRec = position.postRecommendation
  if dear and type(dearRec) == "table" and positive(dearRec.unit) then
    local unit = math.max(math.min(dearRec.unit, dear), dearRec.breakeven or 0, position.postFloor or 0)
    dearRec.unit, dearRec.mode, dearRec.defaultId = GC.Flips.SilverUp(unit, commodity) or unit, "rule", nil
    dearRec.belowCost = false
  end

  -- WoW: Forever's gear flips (`gearFlipFor`, Core/ForeverGearFlips.lua's ForPosition, which only
  -- GoldCap_Camelot.toc loads): a piece this character bought from a gear flip row, and so has a
  -- record of, is priced by the strategy, as a followed group's rule prices its items. Its price,
  -- `flip.unit`, is the one its Check named (`flip.named`) the day it was bought and, within the
  -- hold, while its lots have not been read; after that the record's post, or the cheapest other lot less one step of the
  -- grid (the UNDERCUT fill) when that is lower, but never under the flip's `bound`: within the hold
  -- what gives the piece's money back, past it 5% of the usual price, or the least that beats a
  -- vendor, at a loss if need be. So a lot of a silver or a cheap piece of another version on the key
  -- does not take it down with it, and with no other lot up it is the post. A record with no `bound`
  -- (it keeps no cost) stays at its post for the hold. The bags open at it in mode "gearflip",
  -- which BuildPostPlan lists at as it stands (no floor raise, no queue raise): the seller's default
  -- price, the step down and the 90%-of-median fallback above give way to it, a price the seller
  -- typed still wins (below), and the posting queue holds it back for no loss (GC.PostQueue). It goes
  -- up for 24 hours (`flipDurationIndex`, GC.Sell.PostDurationFor), and its lots up are weighed
  -- against the same price (below). A piece with no record has no `flip` and is priced as any other.
  local flip = gearFlipFor and gearFlipFor(position, now) or nil
  position.gearFlip = flip
  position.flipDurationIndex = flip and flip.durationIndex or nil
  if flip then
    flip.unit = flip.named or flip.post
    local competing = not flip.named and positive(flip.bound) and GC.SellPositions.CheapestCompetingUnit(levels) or nil
    if competing then
      -- No step under a lot at one step or less: the bound.
      local under = GC.SellPositions.FillUnit("under", competing, nil, commodity)
      under = under and GC.Flips.SilverUp(under, commodity) or 0
      flip.unit = math.max(flip.bound, math.min(flip.post, under))
    end
    if positive(position.bagQty) then
      local rec = type(position.postRecommendation) == "table" and position.postRecommendation or {}
      rec.unit, rec.mode, rec.belowCost, rec.defaultId = flip.unit, "gearflip", false, nil
      position.postRecommendation = rec
    end
  end

  -- WoW: Forever (`loweredFor`, Core/ForeverLowered.lua's ForPosition, which only
  -- GoldCap_Camelot.toc loads): a suffixed piece that keeps coming back, asked far over what players
  -- were really paid for it, goes up cheaper. Mode "lowered", which BuildPostPlan lists at as it
  -- stands, under the cheapest ask. A dear version, a gear flip and a followed group's item keep the
  -- price they were bought or followed for, and a price the seller typed still wins (below).
  -- `position.lowered` is what SELL marks the price by: only a piece POST would list at it has one.
  -- `standsLowered`: the player's own lots are up at what players were paid or over it, where such a
  -- price would put them again, so no lot of theirs is far too cheap (below).
  local loweredRec = position.postRecommendation
  local standsLowered = false
  if loweredFor and position.variantKind == "level" and not (dear or flip or position.rule) then
    local rec = loweredRec
    if type(rec) ~= "table" then rec = GC.Flips.RecommendPost(paidUnit, fresh, fallbackValue, postOpts) end
    local lowered = type(rec) == "table" and positive(rec.unit) and loweredFor(position, rec.unit, rec.breakeven) or nil
    if lowered then
      standsLowered = cheapestListedUnit ~= nil and cheapestListedUnit >= lowered.real
      if type(loweredRec) == "table" then
        loweredRec.unit, loweredRec.mode, loweredRec.defaultId = lowered.unit, "lowered", nil
        loweredRec.belowCost = false
        position.lowered = lowered
      end
    end
  end

  -- A price the seller typed replaces the recommendation EVERYWHERE it is read, not only at
  -- the moment of posting: the row's PROFIT column, the posting queue's own label and the plan
  -- all have to be one number. This file has carried that defect twice already (see the
  -- floor-raise comment in BuildPostPlan) -- the displayed price and the posted price being
  -- two different numbers is the bug, not the fix. Rounded onto the lot's grid here for the
  -- same reason BuildPostPlan rounds: the projection below must price at what will be listed.
  local chosen = chosenUnits and type(position.positionKey) == "string"
    and chosenUnits[position.positionKey] or nil
  if positive(chosen) and type(position.postRecommendation) == "table" then
    position.chosenUnit = GC.Flips.SilverUp(chosen, commodity) or chosen
    position.postRecommendation.unit = position.chosenUnit
    -- Not "queue" any more: the queue-at-exit raise in BuildPostPlan keys off that mode, and a
    -- raise applied on top of a chosen price would silently undo the choice.
    position.postRecommendation.mode = "chosen"
    position.lowered = nil
  end

  -- WoW: Forever (`cancelForfeit`, Services/Sell/Cancel.lua's GC.Sell.LotForfeit: what a cancel
  -- loses, nil where the client cannot quote it). A cancel throws the lot's deposit away, and on
  -- the owner's save (2026-11-06) the advice did it for seven copper: 7 Stringy Wolf Meat at 40c,
  -- one 39c lot under them, "repost" and the head of the cancel queue, while those 7 units had
  -- paid a 99c deposit. Retail stops a cancel like that with the "slow" hold and the player's own
  -- threshold; Forever has neither (no sold figure, so no ETA, and the threshold row is retail's).
  -- So every lot the advice would cancel (listed over the fresh quote) is weighed: worth it only
  -- when the undercut, (listed - the relist price) x quantity, is more than what the cancel loses.
  -- A forfeit nobody can quote is not shown to be worth it. The verdict rides on the lot for
  -- GC.CancelQueue, and with no lot worth it the advice is hold, reason "deposit". A lot far below
  -- its value is no undercut: the cancel queue pulls it whatever this says.
  -- The relist price is on the lot's own grid (2026-11-06): the advice's price already is
  -- (RecommendPost, with the kind), and the bare quote, when there is none, is rounded down onto
  -- it the way the match price is. An item relists at whole silver on Forever too (a green at
  -- 1s 10c never went up), so a floor of 2s 25c relists at 3s, and the undercut weighed against
  -- the deposit is the one a relist would really make. Weighed here, after the post's own price is
  -- settled, since a relist is a post.
  local advice = position.recommendation
  local weighedUnit = fresh
  -- Retail (2026-11-10) is weighed the same way with nothing to forfeit, which leaves the one
  -- question that has no deposit in it: would the relist put the lot any lower than it stands? POST
  -- climbs to a rung above the cheapest ask when the queue under it is short, and the advice then
  -- called that very lot undercut and CANCEL offered it, a cancel a round for a lot standing where
  -- the addon had put it. Lots with up to two hours of sales queued under them sold inside a day
  -- more often than lots at the cheapest ask (Core/Flips.lua's OVERCUT_ABSORB_HOURS).
  local forfeitOf = type(cancelForfeit) == "function" and cancelForfeit or function() return 0 end
  if flip and position.listedQty > 0 then
    -- A gear flip's lots are weighed against its own price (`flip.unit`, above), not the market's
    -- advice: a lot at it or under it stands where POST would put it again, so it holds and its
    -- cancel is not worth it; a lot over it is worth its cancel when the drop to that price, times
    -- its units, is more than the cancel loses. Within the hold a lot up to the flip's post stands too,
    -- whatever the bags would go at today: it is priced again when it comes back, so nothing SELL put
    -- up is pulled. Past it, the step under the cheapest other lot or the flip's bound, so CANCEL pulls
    -- a lot over that. Never a raise, and no alarm for a lot far under its value: the strategy prices it.
    local worthAny = false
    local stands = flip.pastHold and flip.unit or math.max(flip.unit, flip.post)
    for _, ownedLot in ipairs(position.ownedLots) do
      ownedLot.urgentWorth, ownedLot.raisePct = false, nil
      if ownedLot.unitPrice > stands then
        local gain = valueFor(ownedLot.quantity, ownedLot.unitPrice - flip.unit)
        local forfeit = forfeitOf(ownedLot)
        ownedLot.cancelForfeit = exact(forfeit) and forfeit or nil
        ownedLot.cancelWorth = gain ~= nil and ownedLot.cancelForfeit ~= nil and gain > ownedLot.cancelForfeit
        worthAny = worthAny or ownedLot.cancelWorth
      else
        ownedLot.cancelWorth = false
      end
    end
    local rec = { unit = worthAny and flip.unit or stands, mode = "gearflip" }
    position.recommendation = worthAny and { action = "repost", rec = rec } or { action = "hold", rec = rec }
    position.facts.underpriced, position.underpricedUnit = false, nil
  elseif type(advice) == "table" and advice.action == "repost" and fresh then
    local relist = type(advice.rec) == "table" and positive(advice.rec.unit) and advice.rec.unit
      or GC.Flips.SilverDown(fresh, commodity)
    -- ...or the price POST would relist those units at, when that is higher (review of 2026-11-09,
    -- I2): the post's own recommendation hears the sale tape and the advice does not, so a lot we
    -- just posted one rung above a tiny cheap lot read as an undercut worth its deposit, CANCEL
    -- offered it, and POST relisted it on the same rung, a deposit lost every round. The post's
    -- price as the row and the plan have it (a default, a step-down, a typed price included); with
    -- nothing left in the bags, the post's own call for the units a cancel would bring back.
    local post = position.postRecommendation
    if type(post) ~= "table" then post = GC.Flips.RecommendPost(paidUnit, fresh, position.marketValue, postOpts) end
    local postUnit = type(post) == "table" and positive(post.unit) and post.unit or nil
    if relist and postUnit and postUnit > relist then relist = postUnit end
    if relist and relist > fresh then weighedUnit = relist end
    local weighed, worthAny = false, false
    for _, ownedLot in ipairs(position.ownedLots) do
      if ownedLot.unitPrice > fresh then
        local gain = ownedLot.unitPrice > relist and valueFor(ownedLot.quantity, ownedLot.unitPrice - relist) or 0
        local forfeit = forfeitOf(ownedLot)
        ownedLot.cancelForfeit = exact(forfeit) and forfeit or nil
        ownedLot.cancelWorth = gain ~= nil and ownedLot.cancelForfeit ~= nil and gain > ownedLot.cancelForfeit
        weighed, worthAny = true, worthAny or ownedLot.cancelWorth
      end
    end
    if weighed and not worthAny then
      position.recommendation = { action = "hold", reason = "deposit", rec = advice.rec }
    end
  end

  -- WoW: Forever (same cancelForfeit): the two cancels that do not come from the repost advice.
  -- An urgent one (a lot far under its value) is pulled whatever the advice says, but only when
  -- the gain, what the lot would sell for at the next price less its own, beats what the cancel
  -- loses; a forfeit nobody can quote leaves it urgent. A raise is a lot a fifth or more under the
  -- next price (RAISE_GAP) yet within it: offered when the 95% net of the step up beats the
  -- forfeit plus the deposit the relist puts up, both quoted (Sell.RelistDeposit). Never both. The
  -- urgent weighing uses the price the weighing above does, `weighedUnit`; a raise follows the
  -- market alone (`fresh`, on the grid the relist sits at): a typed or default post price is the
  -- player's own ask, no reason to cancel.
  -- Neither is for a dear version bought on ITEMS: its price falls by the day, so under dearer lots it
  -- would be pulled and go up at the same price again, a deposit lost every round.
  -- Nor for a lot standing at a lowered price (`standsLowered`), for the same reason.
  if dear or standsLowered then position.facts.underpriced, position.underpricedUnit = false, nil end
  if type(cancelForfeit) == "function" and fresh and not flip and not dear and not standsLowered then
    local top = GC.Flips.SilverDown(weighedUnit, commodity)
    local raiseTop = GC.Flips.SilverDown(fresh, commodity)
    for _, ownedLot in ipairs(position.ownedLots) do
      local urgent = position.underpricedUnit ~= nil and ownedLot.unitPrice == position.underpricedUnit
      if urgent then
        local gain = top and top > ownedLot.unitPrice and valueFor(ownedLot.quantity, top - ownedLot.unitPrice) or 0
        local forfeit = cancelForfeit(ownedLot)
        if exact(forfeit) and gain <= forfeit then ownedLot.urgentWorth = false end
      elseif raiseTop and ownedLot.unitPrice < fresh
          and fresh * 100 >= ownedLot.unitPrice * (100 + math.floor(GC.SellPositions.RAISE_GAP * 100 + 0.5)) and raiseTop > ownedLot.unitPrice then
        local win = math.floor((raiseTop - ownedLot.unitPrice) * ownedLot.quantity * 0.95)
        local forfeit = cancelForfeit(ownedLot)
        local deposit = type(relistDeposit) == "function" and relistDeposit(ownedLot) or nil
        if exact(forfeit) and exact(deposit) and win > forfeit + deposit then
          ownedLot.raisePct = math.floor((raiseTop - ownedLot.unitPrice) * 100 / ownedLot.unitPrice)
          position.facts.raise = true
        end
      end
    end
  end

  -- Projected income and profit, computed HERE -- after the recommendations -- so the row's
  -- PROFIT column and the price Post actually uses are one number, not two. Both branches
  -- price the way the queue-at-exit rule does:
  --  * A LISTED lot priced at or under the position's underwritten exit projects at ITS
  --    price -- the addon queued it there on purpose, and clamping it back down to the
  --    current cheapest ask (the old rule) showed a fresh queue post as an instant loss
  --    (seen in game: listed at 11g19s per the queue rule, PROFIT read -45s off the 8g93s
  --    floor). A lot priced ABOVE the exit keeps the conservative min(list, market) clamp:
  --    nothing underwrites that price, and projecting it would flatter a mistake.
  --  * BAG stock projects at what Post would actually list it at (postRecommendation.unit,
  --    floor/queue raises included) rather than the raw cheapest ask, for the same reason.
  --    Priced through `projectFrom` (above): a fresh live quote, or -- in WoW: Forever, with
  --    none yet -- the player's own scan value. On retail that fallback does not exist, so
  --    the imported mv alone still never projects there.
  --
  -- Both branches must cover the SAME quantity knownCost was allocated over (heldQty, above),
  -- or PROFIT/UNIT subtracts a cost basis wider than the revenue it was compared against --
  -- the other half of the incident: 94 bag units were invisible to COST/UNIT AND to PROFIT/UNIT.
  -- So when something is listed, the bag units (if any) join the SAME gross the listed lots
  -- build, priced at postRecommendation exactly like the bag-only branch below -- and if bag
  -- stock exists but has no price yet, the whole projection stays unknown rather than silently
  -- comparing listed-only revenue against listed-plus-bags cost.
  local projected
  -- Set only by the bag-only branch below, and only when it actually priced the projection at
  -- postRecommendation.unit rather than the live ask -- i.e. PostFloor (or the queue-at-exit
  -- rule) held the recommendation ABOVE what MARKET/UNIT shows right now. The view reads this
  -- to know PROFIT/UNIT is answering "what would I clear at the price GoldCap recommends," not
  -- "what would I clear selling into today's book" -- two different numbers that happen to
  -- share a cell. Left nil for the ordinary case (rec at or under the live ask) so the view's
  -- rendering is untouched there.
  local holdUnit
  if position.listedQty > 0 then
    local gross = 0
    for _, ownedLot in ipairs(position.ownedLots) do
      local unit
      if targetUnit and ownedLot.unitPrice <= targetUnit then
        unit = ownedLot.unitPrice
      else
        unit = fresh and math.min(ownedLot.unitPrice, fresh) or ownedLot.unitPrice
      end
      local value = valueFor(ownedLot.quantity, unit)
      gross = value and add(gross, value) or nil
      if not gross then break end
    end
    if gross and positive(position.bagQty) then
      local rec = position.postRecommendation
      local bagUnit = (type(rec) == "table" and positive(rec.unit)) and rec.unit or projectFrom
      if bagUnit then
        -- Same hold rule as the bag-only branch below: bag units priced above the live ask
        -- mean this PROFIT rests on the recommendation holding, and the row must say so.
        if fresh and bagUnit > fresh then holdUnit = bagUnit end
        local bagValue = valueFor(position.bagQty, bagUnit)
        gross = bagValue and add(gross, bagValue) or nil
      else
        gross = nil
      end
    end
    projected = gross and mulDivFloor(gross, 95, 100) or nil
  elseif projectFrom then
    local rec = position.postRecommendation
    local unit = (type(rec) == "table" and positive(rec.unit)) and rec.unit or projectFrom
    if fresh and unit > fresh then holdUnit = unit end
    projected = netFor(heldQty, unit)
  else
    projected = nil
  end
  position.projectedNet = projected
  if position.coverage == "COMPLETE" and projected ~= nil then
    position.profit = projected - position.knownCost
    position.profitAtHold = holdUnit
  end

  local skipped, costed = 0, costBatches(position)
  for _, ownedLot in ipairs(position.ownedLots) do
    ownedLot.allocation = GC.Acquisitions.AllocateRange(costed, skipped, ownedLot.quantity)
    skipped = add(skipped, ownedLot.quantity) or skipped
  end
end

-- True for a position whose every batch is a merchant purchase and which has nothing in the bags,
-- nothing listed and no sale or purchase still open on it.
local function onlyIdleVendorLots(position)
  if (position.bagQty or 0) > 0 or (position.listedQty or 0) > 0 or #position.ownedLots > 0
      or #position.sellerEvidence > 0 or #position.pendingAcquisitions > 0 or #position.batches == 0 then
    return false
  end
  for _, batch in ipairs(position.batches) do
    if batch.source ~= "vendor" then return false end
  end
  return true
end

-- A position as Build grouped it, before decoratePosition wrote on it: its own fields, its facts
-- and each of its lots copied, as decoratePosition writes on those (a lot's cancel and raise
-- verdicts, its allocation); what it only reads -- batches, sources, evidence -- is shared.
-- decoratePosition leaves behind what a branch it did not take would have cleared (facts.raise, a
-- lot's raisePct), so a position is decorated again only from one of these (GC.SellPositions.Reprice).
local function undecorated(position)
  local copy, facts, lots = {}, {}, {}
  for key, value in pairs(position) do copy[key] = value end
  for key, value in pairs(position.facts) do facts[key] = value end
  for i, lot in ipairs(position.ownedLots) do
    local copied = {}
    for key, value in pairs(lot) do copied[key] = value end
    lots[i] = copied
  end
  copy.facts, copy.ownedLots = facts, lots
  return copy
end

local function decorateWith(position, args)
  decoratePosition(position, args.quotes or {}, args.statsByItemID or {}, args.now,
    args.quoteMaxAge, args.chosenUnits, args.scanProjects, args.rules, args.defaultPrice, args.cancelForfeit,
    args.oneLevelPerItem == true, type(args.salesFor) == "function" and args.salesFor or nil,
    type(args.relistDeposit) == "function" and args.relistDeposit or nil,
    type(args.gearFlipFor) == "function" and args.gearFlipFor or nil,
    type(args.loweredFor) == "function" and args.loweredFor or nil)
end

-- What Build answers as its second value, for GC.SellPositions.Reprice, by position key: each
-- decorated position as it was before decorating (`undecorated`), the quote it was decorated with
-- (`quoted`, the table itself: GC.QuoteCache.Set writes a new one on every answer) and the price the
-- seller had typed for it (`chosen`, which a typed price changes without a compose).
local function newBasis() return { undecorated = {}, quoted = {}, chosen = {} } end

local function chosenFor(args, key)
  return type(args.chosenUnits) == "table" and key ~= nil and args.chosenUnits[key] or nil
end

function GC.SellPositions.Build(args)
  args = args or {}
  local context = args.context
  if type(context) ~= "table" or type(context.char) ~= "string" or context.char == ""
      or type(context.region) ~= "string" or context.region == "" then return {} end
  local scoped, lotsByItem, positions, unresolvedRows = {}, {}, {}, {}
  -- `known` is the identity evidence pool: every batch of this item that ever carried a key,
  -- including ones sold down to nothing. `scoped` stays what it was -- only batches with stock
  -- left -- because that is what the accounting below is about. See identityBatch.
  local known = {}
  -- Supplied separately because the caller's own batch list is already filtered to what is
  -- still held (GC.Acquisitions.GetActive), so a spent batch's key never arrives by that route
  -- -- which is exactly how the evidence went missing. Callers that hand over raw batches are
  -- still covered by the identityBatch pass below.
  for _, record in ipairs(args.identityEvidence or {}) do
    if type(record) == "table" and positive(record.itemID)
        and type(record.positionKey) == "string" and record.positionKey ~= "" then
      known[record.itemID] = known[record.itemID] or {}
      known[record.itemID][#known[record.itemID] + 1] = record
    end
  end
  -- A lot bought on another computer (`siteLot`, Core/SiteLots.lua's Costing) only costs a position
  -- that is here for another reason: it is no stock, no identity and no row of its own.
  local siteLots = {}
  for _, batch in ipairs(args.acquisitions or {}) do
    if type(batch) == "table" and batch.siteLot == true then
      if compatibleBatch(batch, context) and type(batch.positionKey) == "string" then
        siteLots[#siteLots + 1] = batch
      end
    else
      if identityBatch(batch, context) then
        known[batch.itemID] = known[batch.itemID] or {}
        known[batch.itemID][#known[batch.itemID] + 1] = batch
      end
      if compatibleBatch(batch, context) then
        scoped[batch.itemID] = scoped[batch.itemID] or {}
        scoped[batch.itemID][#scoped[batch.itemID] + 1] = batch
      end
    end
  end
  for _, ownedLot in ipairs(args.ownedLots or {}) do
    local positionKey, itemID = ownedLot.positionKey, ownedLot.itemID
    if type(positionKey) == "string" and positive(itemID) and positive(ownedLot.quantity)
        and positive(ownedLot.unitPrice) and positive(ownedLot.auctionID)
        and exact(ownedLot.firstSeenAt or 0)
        and (not ownedLot.character or (ownedLot.character == context.char and ownedLot.region == context.region)) then
      local lot = {}
      for key, value in pairs(ownedLot) do lot[key] = value end
      lot.firstSeenAt = ownedLot.firstSeenAt or 0
      lotsByItem[itemID] = lotsByItem[itemID] or {}
      lotsByItem[itemID][#lotsByItem[itemID] + 1] = lot
      local position = positionFor(positions, positionKey, itemID, context)
      addLot(position, lot)
      -- A variant's lot keeps the position on its own market search once the bags are empty:
      -- the bare key answers with the item's cheapest variant, another item's price (review I3).
      -- WoW: Forever (`oneLevelPerItem`, 2026-11-06): its links carry no bonus IDs, so no lot
      -- there reads as a variant, and a lot with nothing left in the bags went back to the bare
      -- item ID's search while the stack it came from was priced by its own key (a scroll,
      -- item:211785:10:0:0, on the owner's save). A key with a level, suffix or species keeps
      -- that search, the same one its bag stack had.
      local keyed = args.oneLevelPerItem == true and lot.isCommodity ~= true
        and keyedItem(positionKey)
      if lot.variant or keyed then position.quoteKey = position.quoteKey or positionKey end
      -- A lot's own name, from its link: in the client's language now, and the variant's own (a
      -- suffix; a caged pet's species, the item being "Pet Cage" for every one, review N3). It goes
      -- before a purchase record's, which a sale mail may have written in another language
      -- (owner, 2026-11-23: two listed lots of an English client named in Russian).
      if type(lot.itemLink) == "string" then
        local linked = lot.itemLink:match("|h%[(.-)%]|h")
        if linked and linked ~= "" then position.itemName = position.itemName or linked end
      end
    end
  end
  -- Bag stock joins the same position table as purchases and listings, so an item that is
  -- partly bought, partly listed and partly farmed reads as ONE row rather than three. It is
  -- deliberately kept out of uniqueVariants below: that inference binds a legacy item-only
  -- batch to a variant key durably, and a bag's contents are too transient to justify a
  -- permanent accounting decision.
  for _, stock in ipairs(args.bagStock or {}) do
    if type(stock) == "table" and type(stock.positionKey) == "string" and stock.positionKey ~= ""
        and positive(stock.itemID) and positive(stock.quantity) then
      local position = positionFor(positions, stock.positionKey, stock.itemID, context)
      local bagQty = add(position.bagQty or 0, stock.quantity)
      if bagQty then
        position.bagQty = bagQty
        position.bagStacks = stock.stacks or position.bagStacks
        position.bagIsCommodity = stock.isCommodity == true
        -- An item-level variant's market search is its own (see decoratePosition).
        position.quoteKey = stock.quoteKey or position.quoteKey
        -- What ONE Post click can actually list, which is not the same number as what is in the
        -- bags: PostItem pins a single ItemLocation, so a normal item posts its largest stack
        -- and no more, while a commodity aggregates the whole pool (GC.BagStock.PostableQuantity
        -- owns that rule). The tab ranked and totalled on the bag SUM, so five stacks of twenty
        -- showed a YOU GET for a hundred units and sorted the queue on it, and the click listed
        -- twenty. Left nil when BagStock is absent (older fixtures); every reader falls back to
        -- bagQty, which is what they all used to do.
        position.postableQty = GC.BagStock and GC.BagStock.PostableQuantity
          and GC.BagStock.PostableQuantity(stock) or nil
      end
      position.itemName = position.itemName or stock.itemName
    end
  end

  -- Which items are in the bags or up on the auction house, in any form: a purchase that cannot be
  -- told which form it is (below) is still on hand when the bags hold the item in some form.
  local onHand = {}
  for _, stock in ipairs(args.bagStock or {}) do
    if type(stock) == "table" and positive(stock.itemID) and positive(stock.quantity) then onHand[stock.itemID] = true end
  end
  for itemID in pairs(lotsByItem) do onHand[itemID] = true end

  for itemID, batches in pairs(scoped) do
    local target = uniqueVariants(known[itemID] or batches, lotsByItem[itemID] or {})
    for _, batch in ipairs(batches) do
      local positionKey = batch.positionKey or target
      if positionKey then
        addBatch(positionFor(positions, positionKey, itemID, context), batch)
      else
        unresolvedRows[#unresolvedRows + 1] = {
          unresolved = true, protectedAction = false,
          unresolvedKey = "unassigned-acquisition:" .. tostring(batch.id or #unresolvedRows + 1),
          unresolvedKind = "unassigned_acquisition", itemID = batch.itemID,
          itemName = batch.itemName, character = context.char, region = context.region,
          batches = { batch }, pendingAcquisitions = {}, ownedLots = {}, allocations = {},
          sources = { [batch.source or "unknown"] = batch.remainingQty },
          trackedQty = 0, listedQty = 0, exposureQty = batch.remainingQty,
          knownQty = batch.remainingQty, knownCost = batch.remainingTotal,
          listedValue = 0, coverage = "UNKNOWN", projectedNet = nil, profit = nil,
          -- `notOnHand`: none of the item is in the bags or listed, in any form. A purchase made
          -- outside GoldCap and then disenchanted or used is exactly this, and there is nothing to
          -- post (2026-12-21: a player had 1,158 of them in NOT SELLING, no way to clear one): SELL
          -- shows it no more than the rest of what is not on hand (Services/Sell/Compose.lua's onHand).
          status = "REPAIR_IDENTITY",
          facts = { unassignedAcquisition = true, notOnHand = not onHand[batch.itemID] },
        }
      end
    end
  end


  for _, pending in ipairs(args.pendingAcquisitions or {}) do
    if type(pending) == "table" and pending.character == context.char and pending.region == context.region
        and positive(pending.itemID) then
      local target = pending.positionKey
        or uniqueVariants(known[pending.itemID] or scoped[pending.itemID] or {}, lotsByItem[pending.itemID] or {})
      if target then
        addPending(positionFor(positions, target, pending.itemID, context), pending)
      else
        unresolvedRows[#unresolvedRows + 1] = {
          unresolved = true, protectedAction = false,
          unresolvedKey = "pending-purchase:" .. tostring(pending.id or #unresolvedRows + 1),
          unresolvedKind = "pending_purchase", itemID = pending.itemID,
          itemName = pending.itemName, character = context.char, region = context.region,
          batches = {}, pendingAcquisitions = { pending }, ownedLots = {}, allocations = {},
          sources = type(pending.quantity) == "number" and { auction_house = pending.quantity } or {},
          trackedQty = 0, pendingQty = pending.quantity or 0, listedQty = 0,
          exposureQty = pending.quantity or 0, knownQty = 0, knownCost = 0,
          listedValue = 0, coverage = "UNKNOWN", projectedNet = nil, profit = nil,
          status = "REPAIR_PURCHASE", facts = { pendingPurchase = true },
        }
      end
    end
  end

  local activities = {}
  for _, activity in pairs(args.activities or {}) do
    if type(activity) == "table" and activity.character == context.char and activity.region == context.region
        and type(activity.positionKey) == "string" and activity.positionKey ~= ""
        and positive(activity.itemID) and type(activity.itemName) == "string" and activity.itemName ~= ""
        and exact(activity.firstSeenAt) then
      activities[#activities + 1] = activity
    end
  end
  for _, evidence in ipairs(args.sellerEvidence or {}) do
    if type(evidence) == "table" and evidence.kind == "sale" and evidence.source == "mail"
        and evidence.char == context.char and evidence.region == context.region
        and type(evidence.key) == "string" and evidence.key ~= ""
        and type(evidence.itemName) == "string" and evidence.itemName ~= "" and exact(evidence.at) then
      local matchedByScope = {}
      for _, activity in ipairs(activities) do
        if activity.itemName == evidence.itemName and activity.firstSeenAt <= evidence.at then
          matchedByScope[activity.scopeKey or GC.Acquisitions.ScopeKey(activity.positionKey, context)] = activity
        end
      end
      local matched, count
      for _, activity in pairs(matchedByScope) do matched, count = activity, (count or 0) + 1 end
      -- An item is EITHER a commodity or a variant item; it cannot be both. So an activity set
      -- holding `commodity:X` alongside `item:X:...` for one itemID is a contradiction -- one
      -- of them is stale bookkeeping, not a real question about what was sold. When the
      -- purchase record proves which form is right (known[itemID], see above), that settles it.
      --
      -- Deliberately narrower than "one proven key wins". `item:X:23:0:0` and `item:X:80:0:0`
      -- do not contradict each other: they are two genuine variants of one itemID, two
      -- different things to sell, and choosing between them on the strength of having bought
      -- only one would misreport what the sale earned. That case still gets a repair row.
      if count and count > 1 then
        local proven = uniqueVariants(known[matched.itemID] or {}, {})
        local provenIsCommodity = proven ~= nil and (proven:find("^commodity:") ~= nil) or nil
        -- The purchase record is not the only authority on whether an item sells as a
        -- commodity, and it is not the best one either: `commodityKinds` is what
        -- C_AuctionHouse.GetItemKeyInfo told the client, cached in SavedVariables the first
        -- time the item was seen at an auction house. It answers this exact question directly,
        -- where a purchase only answers it by implication -- and it answers for items that
        -- were never bought at all, which is where this used to give up. A live client's
        -- enchant had two contradictory keys, no purchases, and a cached `true` sitting right
        -- there; the sale went to a repair row anyway.
        if provenIsCommodity == nil then
          local kind = type(args.commodityKinds) == "table" and args.commodityKinds[matched.itemID]
          if kind == true or kind == false then provenIsCommodity = kind end
        end
        if provenIsCommodity ~= nil then
          local contradicts = false
          for _, activity in pairs(matchedByScope) do
            local key = activity.positionKey
            if type(key) == "string" and (key:find("^commodity:") ~= nil) ~= provenIsCommodity then
              contradicts = true
            end
          end
          if contradicts then
            -- Narrowed by FORM, and additionally by the exact key when a purchase proved one.
            -- Form alone is all the cache can prove, and it is enough for the only thing this
            -- branch is allowed to settle: `item:X:23:0:0` and `item:X:80:0:0` share a form,
            -- so two genuine variants still both survive the filter and stay a question.
            local narrowed, narrowedCount
            for _, activity in pairs(matchedByScope) do
              local key = activity.positionKey
              if type(key) == "string" and (key:find("^commodity:") ~= nil) == provenIsCommodity
                  and (proven == nil or key == proven) then
                narrowed, narrowedCount = activity, (narrowedCount or 0) + 1
              end
            end
            if narrowedCount == 1 then matched, count = narrowed, 1 end
          end
        end
      end
      -- The same tiebreak the ledger's own reconciliation uses (Acquisitions.ReconcileSale):
      -- where two candidates share an item NAME because they are two quality ranks of one
      -- reagent, the price the sale went through at is what separates them. Deliberately kept
      -- in step with that one -- this tab and the ledger disagreeing about which position a
      -- sale belongs to would be worse than either of them refusing.
      if count and count > 1 and positive(evidence.qty) and positive(evidence.total) then
        local unit = math.floor(evidence.total / evidence.qty)
        local narrowed, narrowedCount
        for _, activity in pairs(matchedByScope) do
          if GC.Acquisitions.WasListedAt(activity, unit, evidence.at) then
            narrowed, narrowedCount = activity, (narrowedCount or 0) + 1
          end
        end
        if narrowedCount == 1 then matched, count = narrowed, 1 end
      end
      -- A settled sale is the NORMAL end of owning something. Requiring `pending` here meant
      -- every paid sale fell through to a repair row with no itemID, no icon and no numbers --
      -- and nothing ever makes a paid sale pending again, so they accumulated forever.
      --
      -- ...but a settled sale only ATTACHES to a position that exists for another reason
      -- (stock in the bags, a live listing, an open purchase batch). It never creates one: a
      -- position with nothing bought, nothing held and nothing listed, carrying only a paid
      -- sale from weeks ago, is a row with a dash in every column -- the third in-game pass
      -- found dozens of them ("items I sold long ago") at the bottom of the list, one per
      -- ledger sale that no purchase batch ever consumed, and the ledger is never pruned by
      -- age. That sale is history, and history is the Sold tab's business. A PENDING sale
      -- (proceeds not collected yet) still gets its row -- "sale proceeds pending" is the
      -- one thing this tab can still tell the player about it.
      if count == 1 then
        local existing = positions[matched.positionKey]
        if existing or evidence.pending == true then
          local position = positionFor(positions, matched.positionKey, matched.itemID, context)
          position.itemName = position.itemName or matched.itemName
          if evidence.pending == true then position.facts.soldPending = true end
          position.sellerEvidence[#position.sellerEvidence + 1] = evidence
        end
      elseif evidence.pending == true then
        -- A SETTLED sale never creates a row, whether or not it could be attributed. That is
        -- the same rule the branch above already applies to a sale it did attribute -- attach
        -- to a position that exists for another reason, never conjure one -- and there is no
        -- reason it should hold for the sales GoldCap understood and not for the ones it did
        -- not. The row it used to make could not be acted on and could never be resolved: no
        -- itemID, no icon, a dash in every column and "Missing cost" underneath, one per
        -- unattributable invoice, accumulating for as long as the ledger is kept. A live
        -- client had seven, four of them the same reagent, and asked why sales that had
        -- plainly gone through were still sitting in the Sell tab.
        --
        -- The information is not lost with the row. A sale GoldCap could not cost still says
        -- so per sale, in Sold, where that sentence belongs -- "cost unknown" on the row for
        -- that exact invoice. What disappears is only the claim that the SELL tab, which is
        -- about what to do next, has something outstanding about it.
        --
        -- A PENDING sale is different and keeps its row: the proceeds are not collected yet,
        -- so it is not finished business, and this tab saying "sale proceeds pending" is the
        -- one useful thing left to say about it.
        unresolvedRows[#unresolvedRows + 1] = {
          unresolved = true, protectedAction = false,
          unresolvedKey = "seller-evidence:" .. evidence.key,
          unresolvedKind = count and count > 1 and "ambiguous_sale" or "pending_sale",
          itemName = evidence.itemName, character = context.char, region = context.region,
          batches = {}, pendingAcquisitions = {}, sellerEvidence = { evidence },
          ownedLots = {}, allocations = {}, sources = {}, trackedQty = 0,
          listedQty = 0, exposureQty = evidence.qty or 0, knownQty = 0, knownCost = 0,
          listedValue = 0, coverage = "UNKNOWN", projectedNet = nil, profit = nil,
          status = "REPAIR_SALE", facts = { unresolvedSale = true },
        }
      end
    end
  end
  for _, batch in ipairs(siteLots) do
    local position = positions[batch.positionKey]
    if position and position.itemID == batch.itemID then
      position.siteLots = position.siteLots or {}
      position.siteLots[#position.siteLots + 1] = batch
    end
  end
  local result, basis, quotes = {}, newBasis(), args.quotes or {}
  for key, position in pairs(positions) do
    -- A merchant purchase is cost basis for a craft, not stock to sell: with none of it in the
    -- bags or on the auction house, a position made only of vendor lots has nothing to act on
    -- here, and (an old save may hold many) would otherwise sit among the rows a player acts on.
    if not onlyIdleVendorLots(position) then
      basis.undecorated[key] = undecorated(position)
      basis.quoted[key] = quotes[position.quoteKey or position.itemID]
      basis.chosen[key] = chosenFor(args, key)
      decorateWith(position, args)
      result[#result + 1] = position
    end
  end
  for _, unresolvedPosition in ipairs(unresolvedRows) do result[#result + 1] = unresolvedPosition end
  table.sort(result, stablePositionOrder)
  return result, basis
end

--- The positions Build made, priced again for quotes that moved, without grouping anything again.
-- `positions` and `basis` are what Build answered; `args` is what it was handed, now carrying the
-- time and the quotes to price at. A position is decorated again, from its undecorated copy, when
-- its quote is not the one it was decorated with, when that quote turned fresh or stale since, when
-- the seller typed another price for it, or when its item is in `touched` (item IDs whose market
-- figures moved); every other one only takes its quote's new age, which the walk, the expiry timer
-- and the rows read. The result equals
-- Build(args) but for what moves over hours, decoratePosition's other uses of `now`: a sale tape
-- going stale and a gear flip's hold, which the next whole compose picks up (the quote expiry
-- runs one within two minutes while any price is fresh). Answers the new list, in Build's order,
-- and the positions decorated again.
--
-- What it is for: the Sell tab's pricing walk answers one item about every second, and composing
-- every position again for each answer -- the bags, the purchase records, the ledger -- froze the
-- game 45-80 ms a time on the owner's save (AH opening probe, 2026-12-09).
function GC.SellPositions.Reprice(positions, basis, args, touched)
  local quotes, now, maxAge = args.quotes or {}, args.now, args.quoteMaxAge
  local list, again = {}, {}
  for i, position in ipairs(positions) do
    local key = position.positionKey
    local raw = not position.unresolved and key ~= nil and basis.undecorated[key] or nil
    list[i] = position
    if raw then
      local quoteID = position.quoteKey or position.itemID
      local quote = quotes[quoteID]
      local redo = quote ~= basis.quoted[key] or chosenFor(args, key) ~= basis.chosen[key]
        or (touched ~= nil and touched[position.itemID] == true)
      if not redo then
        local fresh, display, age = quoteInfo(quotes, quoteID, now, maxAge)
        if fresh ~= position.freshMarketUnit or display ~= position.displayMarketUnit then
          redo = true
        else
          position.quoteAge = age
        end
      end
      if redo then
        local copy = undecorated(raw)
        decorateWith(copy, args)
        basis.quoted[key], basis.chosen[key] = quote, chosenFor(args, key)
        list[i], again[#again + 1] = copy, copy
      end
    end
  end
  return list, again
end

--- What listing at `unit` would mean for this position: under the underprice floor, under what
-- the stock cost, or neither. Shared by BuildPostPlan and by the Sell tab's own price control,
-- deliberately -- the warning a seller reads beside the box has to be computed the same way as
-- the flag the plan carries, or the screen and the post can disagree about the same number.
--
-- `paidUnit` is knownCost/knownQty and only exists on COMPLETE coverage: a partial basis is
-- not a break-even, and claiming one would invent a cost the addon does not have. "Under what it
-- cost" is under `breakeven`, what it cost plus the auction house's 5% (GC.Flips.Breakeven): a
-- price between the two loses money too, and the post queue already held such an item back while
-- the box beside it stayed quiet.
function GC.SellPositions.PriceRisk(position, unit)
  position = type(position) == "table" and position or {}
  if not positive(unit) then return { belowFloor = false, belowCost = false } end
  local paidUnit = position.coverage == "COMPLETE" and positive(position.knownQty)
    and math.floor((position.knownCost or 0) / position.knownQty) or nil
  -- Stock that cost nothing has nothing to break even against, and no COST to fill.
  local breakeven = positive(paidUnit) and GC.Flips.Breakeven(paidUnit) or nil
  return {
    paidUnit = paidUnit,
    breakeven = breakeven,
    floor = positive(position.postFloor) and position.postFloor or nil,
    belowFloor = positive(position.postFloor) and unit < position.postFloor or false,
    belowCost = breakeven ~= nil and unit < breakeven or false,
  }
end

--- What `quantity` units at `unit` copper each bring in once they sell and the auction house has
-- taken its 5%: a row's YOU GET and the dock's, the figure Proceeds adds up a line at a time. nil
-- for a figure that is not one, or a product past exact accounting.
function GC.SellPositions.Net(quantity, unit)
  return netFor(quantity, unit)
end

--- pct, loss: what selling at `unit` makes over `paidUnit` once the auction house has taken its 5%,
-- to the nearest whole percent (55 for 978g 99s asked on what cost 600g, -5 for a price that only
-- matches the cost), and whether it loses money at all. The second is said apart because a price a
-- hair under the breakeven rounds to 0 and still loses. In whole numbers: unit * 0.95 put a sale at
-- cost a float's hair off -5. nil without both.
function GC.SellPositions.Margin(unit, paidUnit)
  if not (positive(unit) and positive(paidUnit)) then return nil end
  local over = unit * 95 - paidUnit * 100
  return math.floor(over / paidUnit + 0.5), over < 0
end

-- The typed quantity that means every unit in the bags (MAX; stored only on WoW: Forever).
GC.SellPositions.ALL = "all"

local function listedIn(lots, unit)
  local units = 0
  for _, lot in ipairs(type(lots) == "table" and lots or {}) do
    if type(lot) == "table" and exact(lot.quantity)
        and (unit == nil or (exact(lot.unitPrice) and lot.unitPrice <= unit)) then
      units = units + lot.quantity
    end
  end
  return units
end

-- The units of this position already up at a unit price at or under `unit` (they sell first):
-- its owned lots, and the posts of this visit the owned list has not caught up with yet
-- (`paceRecent`, WoW: Forever). Every lot when `unit` is nil.
function GC.SellPositions.ListedAtOrBelow(position, unit)
  if type(position) ~= "table" then return 0 end
  return listedIn(position.ownedLots, unit) + listedIn(position.paceRecent, unit)
end

-- How many units one post of this position lists, and why: the one rule the post plan
-- (BuildPostPlan), the panel (GC.SellUtil.postQuantity) and the queue (Core/PostQueue.lua) read.
-- `typed` is the player's number (ALL for every unit), `most` what one click can list, `unit` the
-- price and `durationIndex` the duration (1 to 3) the post goes up at. A typed number wins, then a
-- followed group's "1 at a time", then WoW: Forever's sale pace (`paceTargets`, the units that sell
-- within each duration, set only by Core/ForeverPace.lua) less what is already up at or under the
-- price, then everything. `why`: "all" | "typed" | "rule" | "pace" | "enough" | "most"; 0 with
-- "enough" when what is up covers the pace. With "pace", a third value `covered`: whether this
-- post lists all the pace still wants. One stack of an item can be less (three single pieces,
-- four sell in 8 h), and then the next post lists the next stack.
function GC.SellPositions.PostQuantity(position, typed, most, unit, durationIndex)
  if typed == GC.SellPositions.ALL then return most, "all" end
  if exact(typed) and typed > 0 then
    if typed < most then return typed, "typed" end
    return most, "all"
  end
  -- The rule holds whatever is in the bags: with one unit left, its "1 at a time" is still one, not
  -- the pace's hold (the quantity is the same as before where the rule is at or over `most`).
  local rule = position.rulePostQty
  if exact(rule) and rule > 0 then return math.min(rule, most), "rule" end
  local target = type(position.paceTargets) == "table" and durationIndex and position.paceTargets[durationIndex]
  if exact(target) and target > 0 then
    local left = target - GC.SellPositions.ListedAtOrBelow(position, unit)
    if left <= 0 then return 0, "enough" end
    return math.min(left, most), "pace", left <= most
  end
  return most, "most"
end

-- What Post will actually list, priced at the fresh quote.
--
-- This used to refuse anything GoldCap could not fully cost: a position needed a tracked
-- purchase (`trackedQty`), and its allocation had to come back COMPLETE, or Post was withheld.
-- That made the Sell tab useless for the majority of a seller's stock -- everything farmed,
-- crafted, milled, or acquired before the addon existed -- and it was the wrong instinct
-- anyway. Not knowing what something cost is a reason to report the profit as unknown, not a
-- reason to refuse to sell it. Cost coverage is now reported (`costKnown`) instead of enforced.
--
-- The most it lists is the bag quantity, full stop. Listed units are on the auction house and not
-- in the bags, so "what is in the bags" is already exactly "what is not yet listed" -- the old
-- min(trackedQty - listedQty, bags) capped a real 200-unit stack at the 5 units GoldCap happened
-- to have a receipt for. How many of those it lists is PostQuantity's (above), decided once the
-- price is (the price never reads it): `opts.overrideQuantity` is the player's number,
-- `opts.durationIndex` the duration the post goes up at. Nothing to list because enough is
-- already up returns nil, "enough_listed" and the units up at or under the price.
function GC.SellPositions.BuildPostPlan(position, bagState, freshQuote, opts)
  local unit, quoteReason = freshUnit(freshQuote)
  if not unit then return nil, quoteReason end
  if type(position) ~= "table" or position.unresolved or position.protectedAction == false
      or position.invalid then
    return nil, "no_tracked_quantity"
  end
  -- Without a key there is nothing for the caller to check the plan against:
  -- onPostClick proves a plan belongs to the clicked row by comparing keys, and
  -- nil == nil would sail straight through that comparison.
  if type(position.positionKey) ~= "string" or position.positionKey == "" then
    return nil, "missing_position_key"
  end
  if type(bagState) ~= "table" or bagState.itemID ~= position.itemID or not positive(bagState.exactQty) then
    return nil, "missing_bag_quantity"
  end
  if type(position.positionKey) == "string" and position.positionKey:match("^item:")
      and bagState.positionKey ~= position.positionKey then
    return nil, "ambiguous_variant"
  end
  local most = bagState.exactQty
  if most <= 0 then return nil, "no_unlisted_quantity" end
  -- A price the seller typed replaces the derived one outright -- both raises below included.
  -- Those raises exist to stop the ADDON from underpricing on its own, against a thin cheap
  -- lot it cannot tell from a real market; they were never meant as a veto on a seller who
  -- has read the book and chosen. What this does instead of clamping is REPORT: `belowFloor`
  -- and `belowCost` ride on the plan so the caller can say it out loud before the second
  -- click, rather than quietly listing at a number the player did not ask for.
  local chosen = positive(opts and opts.overrideUnit) and opts.overrideUnit or nil
  local ruleRec = position.postRecommendation
  if chosen then
    unit = chosen
  elseif type(ruleRec) == "table" and (ruleRec.mode == "rule" or ruleRec.mode == "default"
      or ruleRec.mode == "gearflip" or ruleRec.mode == "lowered") and positive(ruleRec.unit) then
    -- A followed group's step down ("the post plan lists at the rule price under the cheapest
    -- ask"): the price decoratePosition stepped to, already at or over the composed floor. No
    -- raise above it: the step is the rule's own decision to go under the market. The seller's
    -- default price the same way: decoratePosition filled it and held it to the floor, and the
    -- seller chose it in Settings. A gear flip's too (WoW: Forever): the strategy's post, or past
    -- its hold the market's, under GoldCap's floor if need be. And the lowered price of gear that
    -- keeps coming back (WoW: Forever), under the cheapest ask on purpose.
    unit = ruleRec.unit
  else
    -- The displayed recommendation and the price Post actually used were two
    -- different numbers: the plan took the raw cheapest competing ask. Apply the
    -- floor here as well, so what is listed is what was shown. It can only ever
    -- RAISE the price, so the freshness contract above is untouched -- a stale
    -- floor cannot cause an underpriced sale, which is the failure that matters.
    if positive(position.postFloor) and position.postFloor > unit then
      unit = position.postFloor
    end
    -- Queue-at-exit raise (F5), same asymmetry as the floor raise above: when RecommendPost
    -- decided this position should queue at its underwritten exit rather than match the wall it
    -- was bought from, the plan must list at that same number -- the displayed recommendation
    -- and the posted price being two different numbers is exactly the defect the floor raise
    -- comment describes. A raise can only ever increase the price, so a stale queue quote can
    -- delay a sale but never cause an underpriced one, which is the failure that matters.
    -- Overcut rides the same raise: the rung above the cheapest is the number the row shows, so
    -- it is the number the post uses.
    local queueRec = position.postRecommendation
    if type(queueRec) == "table" and (queueRec.mode == "queue" or queueRec.mode == "overcut")
        and positive(queueRec.unit) and queueRec.unit > unit then
      unit = queueRec.unit
    end
  end
  -- Part 0 of the posting-queue design (2026-08-17): PostCommodity/PostItem silently reject any
  -- price with a non-zero copper remainder, and neither the raw live quote above nor postFloor
  -- (derived from mv * UNDERPRICE_FLOOR, an arithmetic ratio, not a grid position) is guaranteed
  -- to land on the grid. Normalize AFTER the floor raise, with SilverUp, so this can only ever
  -- move the price up -- never back under the floor the raise above just enforced. The grid is
  -- the lot's kind's (GC.Flips.PriceStep): on WoW: Forever an item's is whole silver even where
  -- a commodity takes copper (a green at 1s 10c never went up, owner, 2026-11-06), so an item's
  -- floor of 2s 25c lists at 3s and a commodity's at 2s 25c.
  local commodity = GC.SellPositions.IsCommodity(position)
  local graded = GC.Flips.SilverUp(unit, commodity)
  if not graded then return nil, "invalid_price" end
  -- ...but SilverUp is not the rounding the ROW published. RecommendPost normalises its match
  -- candidate with SilverDown, and an item auction's unit price is buyoutAmount/quantity, which
  -- need not sit on the grid at all -- so the price on screen (postRecommendation.unit, which
  -- every figure on the row and in the posting queue is computed from) could be a whole silver
  -- under the price this plan sent. Two different numbers for one click is the exact defect the
  -- floor-raise comment above describes; list at the number that was shown.
  --
  -- Narrowly: only when the published number is the SAME candidate this plan already holds,
  -- rounded the other way -- between SilverDown(unit) and SilverUp(unit), the two grid prices a
  -- single raw figure can land on. That is the rounding disagreement and nothing else. A
  -- recommendation that sits somewhere else entirely is a different decision, made against
  -- different inputs, and must not move the price: raising the plan is the queue/overcut
  -- branch's job above, on the modes that own it.
  if not chosen then
    local rec = position.postRecommendation
    -- Through SilverUp, exactly as GC.SellUtil.effectivePostUnit (Services/Sell/State.lua) renders it, so the two are
    -- the same number by construction rather than by coincidence.
    local published = type(rec) == "table" and positive(rec.unit) and GC.Flips.SilverUp(rec.unit, commodity) or nil
    local floorGrid = GC.Flips.SilverDown(unit, commodity)
    if published and floorGrid and published >= floorGrid and published <= graded then
      graded = published
    end
  end
  unit = graded
  -- Fewer when the seller asked for fewer (the Sell tab's "how many"), a followed group's "1 at a
  -- time" ("one at a time" in spec/sell_group_rules_spec.lua) or the sale pace says so, never more
  -- than is here.
  local quantity, quantityWhy, paceCovered = GC.SellPositions.PostQuantity(position, opts and opts.overrideQuantity,
    most, unit, opts and opts.durationIndex)
  if quantity <= 0 then return nil, "enough_listed", GC.SellPositions.ListedAtOrBelow(position, unit) end
  local allocation = GC.Acquisitions.AllocateRange(costBatches(position), position.listedQty or 0, quantity)
  local complete = allocation ~= nil and allocation.coverage == "COMPLETE"
  -- Measured AFTER SilverUp, against the final number this plan will actually list at -- the
  -- caller's warning has to describe the price that gets sent, not the one before rounding.
  local risk = GC.SellPositions.PriceRisk(position, unit)
  return { positionKey = position.positionKey, scopeKey = position.scopeKey, itemID = position.itemID,
    quantity = quantity, quantityWhy = quantityWhy, paceCovered = paceCovered == true,
    cost = complete and allocation.knownCost or nil, costKnown = complete,
    allocations = allocation and allocation.allocations or {}, unitPrice = unit,
    chosen = chosen ~= nil, belowFloor = risk.belowFloor, belowCost = risk.belowCost }
end

-- Repost is a cancel-only click: this plan's `unitPrice` is never posted at anything. Its only
-- runtime reader is onRepostClick's second-click confirm guard (UI/Sell/Dock.lua), which
-- compares it against the RAW fresh quote the row armed on -- never against a raised number --
-- so this must keep pricing at exactly the fresh quote. The actual relist happens later, once
-- the cancelled units are back in the bags, through the ordinary Post path (BuildPostPlan
-- above), which already carries the queue/overcut raise. A raise applied HERE instead would
-- make the confirm guard's comparison fail on every overcut-recommended lot and the second
-- click would read "Repost confirmation expired" forever.
function GC.SellPositions.BuildRepostPlan(position, auctionID, freshQuote)
  local unit, quoteReason = freshUnit(freshQuote)
  if not unit then return nil, quoteReason end
  if type(position) ~= "table" or position.unresolved or position.protectedAction == false
      or position.invalid then return nil, "missing_position" end
  for _, ownedLot in ipairs(position.ownedLots or {}) do
    if ownedLot.auctionID == auctionID then
      -- Cost is REPORTED, not required -- the same contract BuildPostPlan above has always
      -- had. This used to return nil, "incomplete_cost" whenever the lot's FIFO slice was
      -- anything but COMPLETE, and that refusal guarded nothing: a repost cancels a live
      -- auction, no caller reads `cost` or `allocations` off a repost plan, and what the
      -- units originally cost cannot make cancelling one unsafe. What it did do was kill the
      -- Repost button outright on every listing GoldCap has no purchase record for -- farmed,
      -- crafted, milled, or bought before it was installed -- while leaving the button on
      -- screen and enabled, so the click died into a status line nobody was looking at. The
      -- pair was inconsistent in the dangerous direction too: Post, which spends gold and
      -- lists stock, has always been willing to proceed with costKnown = false.
      local allocation = ownedLot.allocation
      local complete = allocation ~= nil and allocation.coverage == "COMPLETE"
      return { positionKey = position.positionKey, scopeKey = position.scopeKey, itemID = position.itemID,
        auctionID = ownedLot.auctionID, quantity = ownedLot.quantity,
        cost = complete and allocation.knownCost or nil, costKnown = complete,
        allocations = complete and allocation.allocations or {}, unitPrice = unit }
    end
  end
  return nil, "unknown_auction"
end

--- What `lines` bring in once they sell and the auction house has taken its 5%, and what that
-- leaves after what the stock cost: the Sell tab's two totals. A line is { qty = units, unit =
-- copper each, position = the position they come from }; the cut is taken a line at a time, as
-- the auction house takes it a sale at a time. Nil for no lines: nothing to add up is not a
-- zero. `profit` is nil unless the cost of every line is known (PriceRisk's paidUnit, COMPLETE
-- coverage only) -- a total that left some stock's cost out would show a profit the player does
-- not have. Both nil when a figure would leave exact accounting.
function GC.SellPositions.Proceeds(lines)
  if type(lines) ~= "table" or #lines == 0 then return nil, nil end
  local proceeds, cost = 0, 0
  for _, line in ipairs(lines) do
    proceeds = proceeds and add(proceeds, netFor(line.qty, line.unit))
    local paidUnit = GC.SellPositions.PriceRisk(line.position, line.unit).paidUnit
    cost = cost and paidUnit and add(cost, valueFor(line.qty, paidUnit)) or nil
  end
  if not proceeds then return nil, nil end
  local profit = cost and proceeds - cost
  return proceeds, profit and exactSigned(profit) and profit or nil
end

-- Cheapest unit price in the book at which somebody OTHER than the player is selling.
--
-- Pricing a sale off `GetCommoditySearchResultInfo(itemID, 1)` prices it off the player's own
-- listing the moment they are the cheapest seller, so each Post/Repost undercuts the previous
-- one and the price walks down against nobody.
--
-- Sharing a price level with real competitors is the common case and must still count: the
-- commodity API aggregates a whole price point into one row, but reports numOwnerItems
-- alongside the total, so the player's own units can be subtracted and the level kept whenever
-- anything is left. Only a level that is entirely the player's own is skipped.
--
-- When the API reports containsOwnerItem without a count, the level cannot be split, and it is
-- skipped. That errs high -- a genuine competitor sharing the price goes unmatched, costing a
-- sale at worst -- where erring low restarts the spiral this exists to stop.
function GC.SellPositions.CheapestCompetingUnit(levels)
  if type(levels) ~= "table" then return nil end
  local best
  for i = 1, #levels do
    local level = levels[i]
    if type(level) == "table" and type(level.unitPrice) == "number" and level.unitPrice > 0 then
      local quantity = type(level.quantity) == "number" and level.quantity or 0
      local ownerQty
      if type(level.ownerQty) == "number" then
        ownerQty = level.ownerQty
      elseif level.ownerItem == true then
        ownerQty = quantity -- unsplittable: treat the level as entirely the player's own
      else
        ownerQty = 0
      end
      if quantity - ownerQty > 0 and (best == nil or level.unitPrice < best) then
        best = level.unitPrice
      end
    end
  end
  return best
end

--- The price one of the item panel's fills names (UI/Sell/Inspector.lua), and that the seller's
-- default price (Settings, POSTING) opens every item at: "match" the cheapest ask that is not the
-- player's own (`competing`, CheapestCompetingUnit's answer), "under" one step of the auction
-- house's grid under it, "market" GoldCap's market value. nil for any other id, and with nothing
-- to fill from: a step under an ask of a step or less is no price at all. The step is the lot's
-- kind's (`isCommodity`, GC.Flips.PriceStep): on WoW: Forever an item steps a whole silver, as on
-- retail, so an item at 1s has no UNDERCUT there either (2026-11-06: an item posted with copper
-- never goes up), and a commodity steps a copper.
function GC.SellPositions.FillUnit(id, competing, marketValue, isCommodity)
  if id == "market" then return positive(marketValue) and marketValue or nil end
  if id ~= "match" and id ~= "under" then return nil end
  if not positive(competing) then return nil end
  if id == "match" then return competing end
  local step = GC.Flips.PriceStep(isCommodity)
  return competing > step and competing - step or nil
end
