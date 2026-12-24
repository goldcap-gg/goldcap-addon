local _, GC = ...

GC.Acquisitions = {}

local db
local MAX_EXACT = 9007199254740991
-- How many writes the purchase stores have had this session: the batches, the pending purchases,
-- the repair groups and the activity records. A pass reconciling many mails keeps what it read off
-- them (the `opts.cache` of ReconcileSale and ReconcileBuy) only while this stands where it was, so
-- every write to any of them moves it (`wrote`).
local writes = 0
local function wrote() writes = writes + 1 end
-- The count, for a reader that keeps its own result while the stores stand still (the mailbox
-- pass, Core/Ledger.lua's ScanInbox).
function GC.Acquisitions.Writes() return writes end
-- Where a cost batch came from. `goldcap_buy` is the BUY tab's own purchases (UI/BuyFrame.lua):
-- a separate source from `auction_house` so a shopping run can be told apart from an ordinary
-- counter buy. A BUY purchase also writes its own `goldcap_buy` ledger row (see
-- `UI/BuyFrame.lua`'s `settlePurchase`), which the site has accepted since 1.32. For everything
-- this file does afterwards -- FIFO order, sale reconciliation, the Sell tab's
-- cost basis -- it behaves exactly like an `auction_house` batch: the branches below that name a
-- source at all are the `manual` repair path and the one-shot legacy migrations, and a BUY batch
-- is correctly none of those.
-- `craft` is a crafting session (Core/CraftCapture.lua): the reagents the player already paid
-- for, turned into the item he made out of them. Like `goldcap_buy` it behaves exactly as an
-- `auction_house` batch everywhere below -- FIFO order, sale reconciliation, the Sell tab's
-- cost basis -- and is correctly neither the `manual` repair path nor a legacy migration.
-- `vendor` is a merchant purchase (Core/VendorBuys.lua), at the merchant's own price. It never
-- reaches the site's ledger, which is auction house money, and otherwise behaves like the rest.
local SOURCES = { goldcap = true, auction_house = true, manual = true, goldcap_buy = true,
  craft = true, vendor = true }
local migrateLegacyRepairGroups
local validRepairGroup
local repairGroupEvidenceState
local repairGroupOwnsEvidence
local repairGroupClaimsPending
local sameMailEvidence

local function isExactInteger(value)
  return type(value) == "number" and value == value and value ~= math.huge
    and value ~= -math.huge and value == math.floor(value)
    and value >= 0 and value <= MAX_EXACT
end

local function isPositiveInteger(value)
  return isExactInteger(value) and value > 0
end

local function isStringOrNil(value)
  return value == nil or type(value) == "string"
end

local function isNonEmptyString(value)
  return type(value) == "string" and value ~= ""
end

local function isSignedExactInteger(value)
  return type(value) == "number" and value == value and value ~= math.huge
    and value ~= -math.huge and value == math.floor(value)
    and value >= -MAX_EXACT and value <= MAX_EXACT
end

local function safeAdd(left, right)
  if not isExactInteger(left) or not isExactInteger(right) or left > MAX_EXACT - right then
    return nil
  end
  return left + right
end

-- Computes floor(left * right / denominator) without ever constructing the
-- product. SavedVariables numbers are exact only through MAX_EXACT, so a
-- direct multiply can wrap on Lua integer builds or round on double builds.
--
-- A product under 2^52 is exact on both, and so is one division of it: that one goes straight,
-- as Core/SellPositions.lua's twin of this does, and the bit-by-bit sum below takes the rest.
local DIRECT_LIMIT = 2 ^ 52
local function mulDivFloor(left, right, denominator)
  if not isExactInteger(left) or not isExactInteger(right)
      or not isPositiveInteger(denominator) then return nil end
  if denominator <= DIRECT_LIMIT and (right == 0 or left <= DIRECT_LIMIT / right) then
    local product = left * right
    local quotient = math.floor(product / denominator)
    -- A quotient just under a whole number can round up to it.
    if quotient * denominator > product then quotient = quotient - 1 end
    return quotient
  end

  local whole = math.floor(left / denominator)
  local remainder = left - whole * denominator
  local bits = {}
  while right > 0 do
    bits[#bits + 1] = right % 2
    right = math.floor(right / 2)
  end

  local quotient, current = 0, 0
  local function addModulo(value)
    local untilWrap = denominator - value
    if current >= untilWrap then
      current = current - untilWrap
      return 1
    end
    current = current + value
    return 0
  end

  for i = #bits, 1, -1 do
    quotient = safeAdd(quotient, quotient)
    if not quotient then return nil end
    local carry = addModulo(current)
    if bits[i] == 1 then
      quotient = safeAdd(quotient, whole)
      if not quotient then return nil end
      carry = carry + addModulo(remainder)
    end
    quotient = safeAdd(quotient, carry)
    if not quotient then return nil end
  end
  return quotient
end

local function sequenceFor(id)
  local value = type(id) == "string" and (id:match("^acq:(%d+)$") or id:match("^site:(%d+)$")) or nil
  return value and tonumber(value) or 0
end

local function lessByFIFO(left, right)
  -- A lot bought on another computer (Core/SiteLots.lua) costs only what this computer's own
  -- batches leave uncovered, so it comes after every one of them, whatever its date.
  if (left.siteLot == true) ~= (right.siteLot == true) then return right.siteLot == true end
  local leftAt = left.acquiredAt or left.completedAt or 0
  local rightAt = right.acquiredAt or right.completedAt or 0
  if leftAt ~= rightAt then return leftAt < rightAt end
  return sequenceFor(left.id) < sequenceFor(right.id)
end

local function sortedBatches(batches)
  local copy = {}
  for _, batch in ipairs(batches or {}) do copy[#copy + 1] = batch end
  table.sort(copy, lessByFIFO)
  return copy
end

local function hasEvidence(key)
  if not key or not db then return false end
  if db.acquisitionConsumptionEvidence and db.acquisitionConsumptionEvidence[key] then return true end
  for _, batch in ipairs(db.acquisitions) do
    if batch.evidenceKeys and batch.evidenceKeys[key] then return true end
    if batch.mailEvidenceKey == key then return true end
  end
  for _, pending in ipairs(db.acquisitionPending) do
    if pending.evidenceKeys and pending.evidenceKeys[key] then return true end
    if pending.mailEvidenceKey == key then return true end
  end
  if repairGroupOwnsEvidence and repairGroupOwnsEvidence(key) then return true end
  return false
end

-- What hasEvidence answers, for a pass asking about many keys while no purchase store is written
-- (ReconcileSale's `opts.cache`): the string keys every batch and every pending purchase carries,
-- read once. A sale's key is a non-empty string, so no other key can match it.
local function hasEvidenceIn(cache, key)
  if not cache then return hasEvidence(key) end
  if not key or not db then return false end
  local kept = cache.evidence
  if not (type(kept) == "table" and kept.writes == writes and kept.db == db) then
    local keys = {}
    for _, rows in ipairs({ db.acquisitions, db.acquisitionPending }) do
      for _, row in ipairs(rows) do
        if type(row.evidenceKeys) == "table" then
          for evidenceKey, present in pairs(row.evidenceKeys) do
            if present and type(evidenceKey) == "string" then keys[evidenceKey] = true end
          end
        end
        if type(row.mailEvidenceKey) == "string" then keys[row.mailEvidenceKey] = true end
      end
    end
    kept = { writes = writes, db = db, keys = keys }
    cache.evidence = kept
  end
  if db.acquisitionConsumptionEvidence and db.acquisitionConsumptionEvidence[key] then return true end
  if kept.keys[key] then return true end
  if repairGroupOwnsEvidence and repairGroupOwnsEvidence(key) then return true end
  return false
end

local function activeWithEvidence(key)
  if not key or not db then return nil end
  for _, batch in ipairs(db.acquisitions) do
    if (batch.evidenceKeys and batch.evidenceKeys[key]) or batch.mailEvidenceKey == key then
      return batch
    end
  end
  return nil
end

-- What activeWithEvidence answers, for a pass over many ledger rows while no purchase store is
-- written (`cache` as in hasEvidenceIn): every key to the first batch that carries it, in the
-- store's order, read once. MigrateLegacy runs at every login over up to 5,000 ledger rows, and
-- the scan per row made a login cost rows x batches: a save with 12,000 purchases took 4 s in the
-- harness, and a player who buys thousands of items reported a 25 s /reload (2026-12-21).
local function activeWithEvidenceIn(cache, key)
  if not cache then return activeWithEvidence(key) end
  if not key or not db then return nil end
  local kept = cache.active
  if not (type(kept) == "table" and kept.writes == writes and kept.db == db) then
    local first = {}
    for _, batch in ipairs(db.acquisitions) do
      if type(batch.evidenceKeys) == "table" then
        for evidenceKey, present in pairs(batch.evidenceKeys) do
          if present and first[evidenceKey] == nil then first[evidenceKey] = batch end
        end
      end
      if batch.mailEvidenceKey ~= nil and first[batch.mailEvidenceKey] == nil then
        first[batch.mailEvidenceKey] = batch
      end
    end
    kept = { writes = writes, db = db, first = first }
    cache.active = kept
  end
  return kept.first[key]
end

local function pendingWithEvidence(key)
  if not key or not db then return nil end
  for index, pending in ipairs(db.acquisitionPending) do
    if (pending.evidenceKeys and pending.evidenceKeys[key]) or pending.mailEvidenceKey == key then
      return pending, index
    end
  end
  return nil
end

local function pendingMatchesExactRecord(pending, args)
  return pending.itemID == args.itemID and (pending.quantity == nil or pending.quantity == args.quantity)
    and (not pending.positionKey or not args.positionKey or pending.positionKey == args.positionKey)
    and (not pending.character or not args.character or pending.character == args.character)
    and (not pending.region or not args.region or pending.region == args.region)
end

local function compatible(batch, entry)
  return batch.itemID == entry.itemID
    and batch.originalQty == entry.qty
    and batch.originalTotal == entry.total
    and (not entry.char or not batch.character or entry.char == batch.character)
    and (not entry.region or not batch.region or entry.region == batch.region)
end

local function compatiblePending(pending, entry)
  return pending.itemID == entry.itemID and (pending.quantity == nil or pending.quantity == entry.qty)
    and (not entry.char or not pending.character or entry.char == pending.character)
    and (not entry.region or not pending.region or entry.region == pending.region)
end

local function oldestCompatible(candidates, predicate)
  local oldest
  for _, candidate in ipairs(candidates or {}) do
    if predicate(candidate) and (not oldest or lessByFIFO(candidate, oldest)) then oldest = candidate end
  end
  return oldest
end

local function validBuyEntry(entry)
  return type(entry) == "table" and entry.kind == "buy" and type(entry.key) == "string"
    and entry.key ~= "" and isPositiveInteger(entry.qty) and isPositiveInteger(entry.total)
    and isExactInteger(entry.at) and isStringOrNil(entry.char) and isStringOrNil(entry.region)
    and isStringOrNil(entry.itemName)
end

local function attachMailEvidence(batch, entry)
  wrote()
  batch.evidenceKeys = type(batch.evidenceKeys) == "table" and batch.evidenceKeys or {}
  batch.evidenceKeys[entry.key] = true
  batch.mailEvidenceKey = entry.key
  batch.character = batch.character or entry.char
  batch.region = batch.region or entry.region
  batch.itemName = batch.itemName or entry.itemName
  return batch
end

local function takeCost(batch, qty)
  local beforeQty = batch.remainingQty
  local cost = (qty == beforeQty)
    and batch.remainingTotal
    or mulDivFloor(batch.remainingTotal, qty, beforeQty)
  if not isExactInteger(cost) then return nil end
  batch.remainingQty = beforeQty - qty
  batch.remainingTotal = batch.remainingTotal - cost
  return cost
end

local function copyBatchState(batch)
  return { remainingQty = batch.remainingQty, remainingTotal = batch.remainingTotal }
end

-- `inOrder`: the batches are drawn on as given, not the oldest first.
local function allocationFor(batches, quantity, inOrder)
  local result = {
    allocations = {}, knownQty = 0, knownCost = 0, requestedQty = quantity,
    coverage = "MISSING",
  }
  if not isPositiveInteger(quantity) then return nil end

  for _, batch in ipairs(inOrder and batches or sortedBatches(batches)) do
    if result.knownQty >= quantity then break end
    if isPositiveInteger(batch.remainingQty) and isExactInteger(batch.remainingTotal) then
      local qty = math.min(quantity - result.knownQty, batch.remainingQty)
      local state = copyBatchState(batch)
      local cost = takeCost(state, qty)
      if cost == nil then return nil end
      local knownQty = safeAdd(result.knownQty, qty)
      local knownCost = safeAdd(result.knownCost, cost)
      if not knownQty or not knownCost then return nil end
      result.allocations[#result.allocations + 1] = {
        batchID = batch.id,
        quantity = qty,
        cost = cost,
        source = batch.source,
      }
      result.knownQty = knownQty
      result.knownCost = knownCost
    end
  end

  if result.knownQty == quantity then
    result.coverage = "COMPLETE"
  elseif result.knownQty > 0 then
    result.coverage = "PARTIAL"
  end
  return result
end

local function validContext(context)
  return type(context) == "table" and type(context.char) == "string" and context.char ~= ""
    and type(context.region) == "string" and context.region ~= ""
end

function GC.Acquisitions.PositionKey(itemID, itemKey, isCommodity)
  if isCommodity then return ("commodity:%d"):format(itemID) end
  if not itemKey then return nil end
  return table.concat({ "item", itemID, itemKey.itemLevel or 0,
    itemKey.itemSuffix or 0, itemKey.battlePetSpeciesID or 0 }, ":")
end

-- The ItemKey a realm lot is filed under, from the lot's own search result (or a lot or candidate
-- that carries its fields): item level, random suffix and pet species, exactly what SELL reads off
-- the same item in the bags (GC.Sell._SlotKey) and on the player's own lot (its auction's itemKey).
function GC.Acquisitions.LotItemKey(itemID, lot)
  lot = type(lot) == "table" and lot or {}
  return { itemID = itemID, itemLevel = lot.itemLevel or 0, itemSuffix = lot.itemSuffix or 0,
    battlePetSpeciesID = lot.battlePetSpeciesID or 0 }
end

function GC.Acquisitions.ScopeKey(positionKey, context)
  if not positionKey or not context or not context.char or not context.region then return nil end
  return table.concat({ context.region, context.char, positionKey }, "\1")
end

local function validAcquisitionStoreShape(acquisitions)
  if type(acquisitions) ~= "table" then return false end
  local acquisitionCount = 0
  for index, batch in pairs(acquisitions) do
    acquisitionCount = acquisitionCount + 1
    if not isPositiveInteger(index) or type(batch) ~= "table" then return false end
  end
  for index = 1, acquisitionCount do
    if rawget(acquisitions, index) == nil then return false end
  end
  return true
end

function GC.Acquisitions.Init(database)
  wrote()
  db = database
  if type(db) ~= "table" then return false end
  if db.acquisitions ~= nil and not validAcquisitionStoreShape(db.acquisitions) then return false end
  db.acquisitions = type(db.acquisitions) == "table" and db.acquisitions or {}
  db.acquisitionPending = type(db.acquisitionPending) == "table" and db.acquisitionPending or {}
  db.acquisitionRealized = type(db.acquisitionRealized) == "table" and db.acquisitionRealized or {}
  db.acquisitionActivity = type(db.acquisitionActivity) == "table" and db.acquisitionActivity or {}
  db.acquisitionConsumptionEvidence = type(db.acquisitionConsumptionEvidence) == "table"
    and db.acquisitionConsumptionEvidence or {}
  -- Repair groups are introduced after pending repairs already existed.  Leave
  -- a non-table value intact so reconciliation can fail closed instead of
  -- silently discarding corrupted SavedVariables evidence.
  local needsRepairGroupMigration = db.acquisitionRepairGroups == nil
  if needsRepairGroupMigration then db.acquisitionRepairGroups = {} end
  db.acquisitionSeq = isExactInteger(db.acquisitionSeq) and db.acquisitionSeq or 0
  db.acquisitionPendingSeq = isExactInteger(db.acquisitionPendingSeq)
    and db.acquisitionPendingSeq or 0
  db.acquisitionVersion = isExactInteger(db.acquisitionVersion) and db.acquisitionVersion or 0
  for _, batch in ipairs(db.acquisitions) do
    db.acquisitionSeq = math.max(db.acquisitionSeq, sequenceFor(batch.id))
    batch.evidenceKeys = type(batch.evidenceKeys) == "table" and batch.evidenceKeys or {}
    batch.consumedEvidenceKeys = type(batch.consumedEvidenceKeys) == "table"
      and batch.consumedEvidenceKeys or {}
  end
  if needsRepairGroupMigration and migrateLegacyRepairGroups then migrateLegacyRepairGroups() end
  return true
end

function GC.Acquisitions.Record(args)
  if not db or type(args) ~= "table" or not SOURCES[args.source]
      or not isPositiveInteger(args.itemID) or not isPositiveInteger(args.quantity)
      or not isPositiveInteger(args.total) or not isExactInteger(args.acquiredAt)
      or not isStringOrNil(args.positionKey) or not isStringOrNil(args.itemName)
      or not isStringOrNil(args.evidenceKey) or not isStringOrNil(args.character)
      or not isStringOrNil(args.region) or not isStringOrNil(args.runCode)
      or not isStringOrNil(args.transferKey)
      or (args.targetUnit ~= nil and not isExactInteger(args.targetUnit)) then
    return nil, false
  end
  if args.evidenceKey == "" or args.transferKey == "" then return nil, false end

  local pending, pendingIndex
  if args.evidenceKey then
    if repairGroupOwnsEvidence and repairGroupOwnsEvidence(args.evidenceKey) then return nil, false end
    local existing = activeWithEvidence(args.evidenceKey)
    if existing then return existing, false end
    pending, pendingIndex = pendingWithEvidence(args.evidenceKey)
    if pending and not pendingMatchesExactRecord(pending, args) then return nil, false end
  end

  local sequence = safeAdd(db.acquisitionSeq, 1)
  if not sequence then return nil, false end
  db.acquisitionSeq = sequence
  local batch = {
    id = "acq:" .. sequence,
    source = args.source,
    itemID = args.itemID,
    positionKey = args.positionKey,
    itemName = args.itemName,
    originalQty = args.quantity,
    originalTotal = args.total,
    remainingQty = args.quantity,
    remainingTotal = args.total,
    acquiredAt = args.acquiredAt,
    targetUnit = args.targetUnit,
    -- The shopping run a `goldcap_buy` batch was bought for, nil for every other source. Carried
    -- so a later phase can report a run's real spend; nothing reads it yet, and nothing here
    -- branches on it.
    runCode = args.runCode,
    decisionEvidence = args.decisionEvidence,
    character = args.character,
    region = args.region,
    -- The parked lot a batch was claimed from (Claim): units another character of the player mailed
    -- here, at that character's cost. Nil for every other batch.
    transferKey = args.transferKey,
    evidenceKeys = {},
    mailEvidenceKey = nil,
    consumedEvidenceKeys = {},
  }
  if pending then
    batch.positionKey = batch.positionKey or pending.positionKey
    batch.itemName = batch.itemName or pending.itemName
    batch.character = batch.character or pending.character
    batch.region = batch.region or pending.region
    batch.promotedPendingID = pending.id
    for key, present in pairs(type(pending.evidenceKeys) == "table" and pending.evidenceKeys or {}) do
      if present then batch.evidenceKeys[key] = true end
    end
    if pending.mailEvidenceKey then
      batch.evidenceKeys[pending.mailEvidenceKey] = true
      batch.mailEvidenceKey = pending.mailEvidenceKey
    end
    table.remove(db.acquisitionPending, pendingIndex)
  end
  if args.evidenceKey then batch.evidenceKeys[args.evidenceKey] = true end
  wrote()
  db.acquisitions[#db.acquisitions + 1] = batch
  return batch, true
end

function GC.Acquisitions.RecordPending(args)
  if not db or type(args) ~= "table" or not isPositiveInteger(args.itemID)
      or (args.quantity ~= nil and not isPositiveInteger(args.quantity)) or not isExactInteger(args.completedAt)
      or not isStringOrNil(args.positionKey) or not isStringOrNil(args.itemName)
      or not isStringOrNil(args.character) or not isStringOrNil(args.region)
      or type(args.reason) ~= "string" or args.reason == ""
      or not isStringOrNil(args.evidenceKey) or args.evidenceKey == "" then
    return nil, false
  end
  if args.evidenceKey then
    if repairGroupOwnsEvidence and repairGroupOwnsEvidence(args.evidenceKey) then return nil, false end
    if activeWithEvidence(args.evidenceKey) then return nil, false end
    local pending = pendingWithEvidence(args.evidenceKey)
    if pending then return pending, false end
  end
  local sequence = safeAdd(db.acquisitionPendingSeq, 1)
  if not sequence then return nil, false end
  db.acquisitionPendingSeq = sequence
  local pending = {
    id = "pending:" .. sequence,
    itemID = args.itemID,
    positionKey = args.positionKey,
    itemName = args.itemName,
    quantity = args.quantity,
    completedAt = args.completedAt,
    character = args.character,
    region = args.region,
    reason = args.reason,
    evidenceKeys = {},
  }
  if args.evidenceKey then pending.evidenceKeys[args.evidenceKey] = true end
  wrote()
  db.acquisitionPending[#db.acquisitionPending + 1] = pending
  return pending, true
end

function GC.Acquisitions.ResolvePending(id, evidenceKey)
  if not db or type(id) ~= "string" or type(evidenceKey) ~= "string" or evidenceKey == ""
      or hasEvidence(evidenceKey) then return nil, false end
  if repairGroupClaimsPending and repairGroupClaimsPending(id) then return nil, false end
  for _, pending in ipairs(db.acquisitionPending) do
    if pending.id == id then
      if pending.mailEvidenceKey then return nil, false end
      wrote()
      pending.mailEvidenceKey = evidenceKey
      return pending, true
    end
  end
  return nil, false
end

function GC.Acquisitions.RecordGoldCap(deal, purchase, context, now, evidenceKey)
  if type(deal) ~= "table" or type(purchase) ~= "table" then return nil, false end
  local itemID = purchase.itemID or deal.itemID
  if not isPositiveInteger(itemID) then return nil, false end
  local batch, isNew = GC.Acquisitions.Record({
    source = "goldcap", itemID = itemID,
    positionKey = GC.Acquisitions.PositionKey(itemID, deal.itemKey, deal.isCommodity),
    itemName = deal.itemName, quantity = purchase.quantity, total = purchase.total,
    acquiredAt = now or time(), evidenceKey = evidenceKey, targetUnit = purchase.stressUnit,
    decisionEvidence = {
      version = purchase.decisionVersion, status = purchase.decisionStatus,
      reasons = purchase.decisionReasons,
    },
    character = context and context.char or nil, region = context and context.region or nil,
  })
  if batch and evidenceKey then
    wrote()
    batch.sniperEvidenceKey = evidenceKey
  end
  return batch, isNew
end

function GC.Acquisitions.RecordManual(args)
  if type(args) ~= "table" then return nil, false end
  local fields = {}
  for key, value in pairs(args) do fields[key] = value end
  fields.source = "manual"
  return GC.Acquisitions.Record(fields)
end

-- Removes one hand-entered batch by id. Refuses anything that is not a manual
-- entry: goldcap and auction_house batches are evidence-backed, and this is
-- the only deletion path the UI can reach, so it must never discard evidence.
function GC.Acquisitions.RemoveManual(id)
  if not db or not isNonEmptyString(id) then return false end
  for index, batch in ipairs(db.acquisitions) do
    if type(batch) == "table" and batch.id == id then
      if batch.source ~= "manual" then return false end
      wrote()
      table.remove(db.acquisitions, index)
      return true
    end
  end
  return false
end

-- A write-off's key: WriteOff's, or that of SELL's Sold/used button, in a build before 0.62.1.
local function isWriteOffKey(key)
  return type(key) == "string" and (key:find("^gone\1") or key:find("^retired\1")) ~= nil
end

--- Stops counting `quantity` units of `itemID` as `context`'s stock, the oldest first, whatever
--- version each batch is filed under (Core/GoneStock.lua: no place holds them any more). It counts by
--- item, and one suffix can be gone while another is held: the pieces of `inHand` ({ [position key] =
--- units in the bags }, optional) go last, and before them the batches ReturnWrittenOff gave back, the
--- one longest back first. All or nothing; returns the units written off. Each batch keeps its purchase, its evidence and what was
--- paid; only what it still holds is spent, under a `gone` key, with no realized row (nothing says
--- what the units fetched). The key makes the same write-off at the same second book nothing twice.
--- `active`, optional: GetActive(context) as the caller already has it. A thousand write-offs in one
--- judgement each sorting every batch again took fifteen seconds; each write-off touches only its own
--- item's batches, so one list serves them all.
function GC.Acquisitions.WriteOff(itemID, quantity, at, context, active, inHand)
  if not db or not isPositiveInteger(itemID) or not isPositiveInteger(quantity) or not isExactInteger(at)
      or not validContext(context) then
    return 0
  end
  local lots, ids = {}, {}
  for _, batch in ipairs(type(active) == "table" and active or GC.Acquisitions.GetActive(context)) do
    if batch.itemID == itemID and batch.character == context.char and batch.region == context.region
        and isPositiveInteger(batch.remainingQty) and isExactInteger(batch.remainingTotal) then
      lots[#lots + 1] = batch
      ids[batch.id] = true
    end
  end
  table.sort(lots, function(left, right)
    local leftBack, rightBack = left.returnedAt or 0, right.returnedAt or 0
    if leftBack ~= rightBack then return leftBack < rightBack end
    return lessByFIFO(left, right)
  end)
  if type(inHand) == "table" then
    local first, last, taken = {}, {}, {}
    for index = #lots, 1, -1 do
      local key = lots[index].positionKey
      if key and (inHand[key] or 0) > (taken[key] or 0) then
        taken[key] = (taken[key] or 0) + lots[index].remainingQty
        table.insert(last, 1, lots[index])
      else
        table.insert(first, 1, lots[index])
      end
    end
    for _, batch in ipairs(last) do first[#first + 1] = batch end
    lots = first
  end
  local plan = allocationFor(lots, quantity, true)
  if not plan or plan.coverage ~= "COMPLETE" then return 0 end
  local key = table.concat({ "gone", context.region, context.char, ("%d"):format(itemID), ("%d"):format(at) }, "\1")
  return GC.Acquisitions.Consume(nil, quantity, key, at, context, plan, { ids = ids, pool = lots })
    and quantity or 0
end

local function pendingByID(id)
  for index, pending in ipairs(db and db.acquisitionPending or {}) do
    if type(pending) == "table" and pending.id == id then return pending, index end
  end
  return nil
end

local function batchByID(id)
  for _, batch in ipairs(db and db.acquisitions or {}) do
    if type(batch) == "table" and batch.id == id then return batch end
  end
  return nil
end

local function positionKeyMatchesItem(positionKey, itemID)
  if positionKey == ("commodity:%d"):format(itemID) then return true end
  if type(positionKey) ~= "string" then return false end
  local matchedID, itemLevel, itemSuffix, petSpecies = positionKey:match("^item:(%d+):(-?%d+):(-?%d+):(-?%d+)$")
  return matchedID == tostring(itemID) and isExactInteger(tonumber(itemLevel))
    and isSignedExactInteger(tonumber(itemSuffix)) and isExactInteger(tonumber(petSpecies))
end

-- The unit prices this scoped position has been seen listed at, and when. Bounded, because it
-- is written on every owned-auction refresh and would otherwise live in SavedVariables forever.
local LISTED_UNIT_LIMIT = 8

local function validListedUnits(units)
  if units == nil then return true end
  if type(units) ~= "table" then return false end
  local count = 0
  for unit, at in pairs(units) do
    if not isPositiveInteger(unit) or not isExactInteger(at) then return false end
    count = count + 1
    -- Generous against the live limit: a save written by a build with a larger cap must still
    -- be READ, not rejected -- rejecting an activity record is how a sale loses its candidate.
    if count > 64 then return false end
  end
  return true
end

local function rememberListedUnit(activity, unit, at)
  if not isPositiveInteger(unit) or not isExactInteger(at) then return end
  activity.listedUnits = type(activity.listedUnits) == "table" and activity.listedUnits or {}
  local units = activity.listedUnits
  -- Re-seeing a price refreshes it instead of adding a second entry, so one long-standing
  -- listing cannot evict every other price on its own.
  if units[unit] == nil or units[unit] < at then units[unit] = at end
  local count = 0
  for _ in pairs(units) do count = count + 1 end
  while count > LISTED_UNIT_LIMIT do
    local oldestUnit, oldestAt
    for candidate, seenAt in pairs(units) do
      if oldestAt == nil or seenAt < oldestAt then oldestUnit, oldestAt = candidate, seenAt end
    end
    if oldestUnit == nil then break end
    units[oldestUnit] = nil
    count = count - 1
  end
end

--- Was this scoped position ever seen listed at `unit`, at or before `at`?
--
-- The one signal that separates two quality ranks of a reagent. Their item NAMES are identical
-- -- "Brilliant Silver Ore" is two itemIDs -- and a seller's mail invoice carries a name and no
-- id at all, so a sale of one is indistinguishable from a sale of the other by every field the
-- invoice has. But an auction sells at exactly the price it was listed at, and the invoice's
-- total over its quantity IS that price. A live client's two ranks stood at 6g55s and 34g59s;
-- nothing else in the record told them apart.
--
-- Only ever used to break a tie that would otherwise be REFUSED, never to overrule a match, so
-- the worst it can do is fail to help. Two candidates listed at the same price leave the sale
-- exactly as ambiguous as it is today.
function GC.Acquisitions.WasListedAt(activity, unit, at)
  if type(activity) ~= "table" or type(activity.listedUnits) ~= "table" then return false end
  if not isPositiveInteger(unit) or not isExactInteger(at) then return false end
  local seenAt = activity.listedUnits[unit]
  return isExactInteger(seenAt) and seenAt <= at
end

-- The string checks of a stored activity, by its map key: its position key against its item, and
-- its scope key against its owner and the key it is stored under. They read only fields a record
-- never changes once made, and a character's key moving rewrites them (GC.Game's key move), which
-- reads as another record here. GetActivities runs them over every record on each compose of the
-- Sell tab: about 4 ms of every post (1181 records, owner's save, 2026-12-11).
local keyChecks = {}

local function activityKeysValid(mapKey, activity)
  local seen = keyChecks[mapKey]
  if seen and seen.positionKey == activity.positionKey and seen.itemID == activity.itemID
      and seen.character == activity.character and seen.region == activity.region
      and seen.scopeKey == activity.scopeKey then
    return seen.ok
  end
  local ok = positionKeyMatchesItem(activity.positionKey, activity.itemID)
  if ok then
    local scopeKey = GC.Acquisitions.ScopeKey(activity.positionKey,
      { char = activity.character, region = activity.region })
    ok = scopeKey ~= nil and activity.scopeKey == scopeKey and mapKey == scopeKey
  end
  keyChecks[mapKey] = { positionKey = activity.positionKey, itemID = activity.itemID,
    character = activity.character, region = activity.region, scopeKey = activity.scopeKey, ok = ok }
  return ok
end

local function validStoredActivity(mapKey, activity)
  if not isNonEmptyString(mapKey) or type(activity) ~= "table"
      or not isPositiveInteger(activity.itemID)
      or not isNonEmptyString(activity.itemName) or not isNonEmptyString(activity.character)
      or not isNonEmptyString(activity.region) or not isExactInteger(activity.firstSeenAt)
      or (activity.lastSeenAt ~= nil and not isExactInteger(activity.lastSeenAt))
      or (activity.lastPostedAt ~= nil and not isExactInteger(activity.lastPostedAt))
      or (activity.lastPostedQty ~= nil and not isPositiveInteger(activity.lastPostedQty))
      or not validListedUnits(activity.listedUnits)
      or not activityKeysValid(mapKey, activity) then
    return nil
  end
  return mapKey
end

local function validEvidenceKeys(keys)
  if type(keys) ~= "table" then return false end
  for key, present in pairs(keys) do
    if not isNonEmptyString(key) or present ~= true then return false end
  end
  return true
end

local function copyEvidenceKeys(keys)
  local copy = {}
  for key, present in pairs(keys or {}) do
    if present then copy[key] = true end
  end
  return copy
end

local function sameEvidenceKeys(left, right)
  if not validEvidenceKeys(left) or not validEvidenceKeys(right) then return false end
  for key in pairs(left) do
    if right[key] ~= true then return false end
  end
  for key in pairs(right) do
    if left[key] ~= true then return false end
  end
  return true
end

local function matchingPendingForGroup(group)
  local pending, pendingIndex, matches
  for index, candidate in ipairs(db and db.acquisitionPending or {}) do
    if type(candidate) == "table" and candidate.id == group.pendingID then
      pending, pendingIndex, matches = candidate, index, (matches or 0) + 1
    end
  end
  if matches ~= 1 then return nil end
  return pending, pendingIndex
end

validRepairGroup = function(groupKey, group)
  if not isNonEmptyString(groupKey) or type(group) ~= "table" or group.pendingID ~= groupKey
      or not isPositiveInteger(group.itemID) or not positionKeyMatchesItem(group.positionKey, group.itemID)
      or not isStringOrNil(group.itemName) or not isPositiveInteger(group.originalQty)
      or not isExactInteger(group.completedAt) or not isNonEmptyString(group.character)
      or not isNonEmptyString(group.region) or not validEvidenceKeys(group.completionEvidenceKeys)
      or type(group.repairs) ~= "table" or type(group.mailEvidenceKeys) ~= "table"
      or type(group.mailEvidence) ~= "table" then
    return nil
  end

  local repairedQty, repairedTotal, repairIDs, repairBatchIDs, repairCount = 0, 0, {}, {}, 0
  for _, repair in ipairs(group.repairs) do
    repairCount = repairCount + 1
    if type(repair) ~= "table" or not isNonEmptyString(repair.repairID)
        or not isNonEmptyString(repair.batchID) or not isPositiveInteger(repair.quantity)
        or not isPositiveInteger(repair.total) or repairIDs[repair.repairID]
        or repairBatchIDs[repair.batchID] then
      return nil
    end
    repairIDs[repair.repairID], repairBatchIDs[repair.batchID] = true, true
    repairedQty, repairedTotal = safeAdd(repairedQty, repair.quantity), safeAdd(repairedTotal, repair.total)
    local batch = batchByID(repair.batchID)
    if not repairedQty or not repairedTotal or not batch or batch.source ~= "manual"
        or batch.repairedPendingID ~= group.pendingID or batch.repairEvidenceKey ~= repair.repairID
        or batch.itemID ~= group.itemID or batch.positionKey ~= group.positionKey
        or batch.originalQty ~= repair.quantity or batch.originalTotal ~= repair.total
        or batch.character ~= group.character or batch.region ~= group.region
        or type(batch.evidenceKeys) ~= "table" or batch.evidenceKeys[repair.repairID] ~= true
        or (group.itemName and batch.itemName and group.itemName ~= batch.itemName) then
      return nil
    end
  end
  for index in pairs(group.repairs) do
    if not isPositiveInteger(index) or index > repairCount then return nil end
  end
  if repairCount == 0 or group.repairedQty ~= repairedQty or group.repairedTotal ~= repairedTotal
      or repairedQty > group.originalQty then
    return nil
  end
  local markedCount = 0
  for _, batch in ipairs(db and db.acquisitions or {}) do
    if type(batch) == "table" and batch.repairedPendingID == group.pendingID then
      if batch.source ~= "manual" or not isNonEmptyString(batch.repairEvidenceKey)
          or not repairBatchIDs[batch.id] then
        return nil
      end
      markedCount = markedCount + 1
    end
  end
  if markedCount ~= repairCount then return nil end

  local mailCount, mailRecord
  for key, present in pairs(group.mailEvidenceKeys) do
    if not isNonEmptyString(key) or present ~= true or type(group.mailEvidence[key]) ~= "table" then
      return nil
    end
    local evidence = group.mailEvidence[key]
    if evidence.key ~= key or evidence.source ~= "mail" or evidence.kind ~= "buy"
        or evidence.itemID ~= group.itemID or evidence.qty ~= group.originalQty
        or not isPositiveInteger(evidence.total) or not isExactInteger(evidence.at)
        or evidence.char ~= group.character or evidence.region ~= group.region
        or not isStringOrNil(evidence.itemName) then
      return nil
    end
    if group.itemName and evidence.itemName and group.itemName ~= evidence.itemName then return nil end
    mailCount, mailRecord = (mailCount or 0) + 1, evidence
  end
  for key in pairs(group.mailEvidence) do
    if group.mailEvidenceKeys[key] ~= true then return nil end
  end
  if (mailCount or 0) > 1 then return nil end

  local remainingQty = group.originalQty - repairedQty
  local pending, pendingIndex = matchingPendingForGroup(group)
  if mailCount then
    local mailBatch = isNonEmptyString(group.mailBatchID) and batchByID(group.mailBatchID) or nil
    if pending or not mailBatch then return nil end
    if remainingQty == 0 then
      if mailRecord.total ~= repairedTotal or not repairBatchIDs[group.mailBatchID]
          or type(mailBatch.evidenceKeys) ~= "table"
          or mailBatch.evidenceKeys[mailRecord.key] ~= true then
        return nil
      end
    else
      local residualTotal = mailRecord.total - repairedTotal
      if not isPositiveInteger(residualTotal) or mailBatch.source ~= "auction_house"
          or mailBatch.promotedPendingID ~= group.pendingID or mailBatch.itemID ~= group.itemID
          or mailBatch.positionKey ~= group.positionKey or mailBatch.originalQty ~= remainingQty
          or mailBatch.originalTotal ~= residualTotal or mailBatch.character ~= group.character
          or mailBatch.region ~= group.region or type(mailBatch.evidenceKeys) ~= "table"
          or mailBatch.evidenceKeys[mailRecord.key] ~= true then
        return nil
      end
    end
  elseif remainingQty == 0 then
    if pending then return nil end
  else
    if not pending or not isPositiveInteger(pending.quantity) or pending.quantity ~= remainingQty
        or pending.itemID ~= group.itemID or pending.positionKey ~= group.positionKey
        or pending.character ~= group.character or pending.region ~= group.region
        or pending.completedAt ~= group.completedAt
        or pending.mailEvidenceKey ~= nil
        or not sameEvidenceKeys(pending.evidenceKeys, group.completionEvidenceKeys)
        or (pending.itemName and group.itemName and pending.itemName ~= group.itemName) then
      return nil
    end
  end
  return {
    group = group, remainingQty = remainingQty, pending = pending,
    pendingIndex = pendingIndex, mailEvidence = mailRecord,
  }
end

local function invalidRepairGroupClaimsEvidence(group, key)
  if type(group) ~= "table" then return false end
  if type(group.completionEvidenceKeys) == "table" and group.completionEvidenceKeys[key] ~= nil then
    return true
  end
  if type(group.mailEvidenceKeys) == "table" and group.mailEvidenceKeys[key] ~= nil then return true end
  if type(group.mailEvidence) == "table" and group.mailEvidence[key] ~= nil then return true end
  if type(group.repairs) == "table" then
    for _, repair in pairs(group.repairs) do
      if type(repair) == "table" and repair.repairID == key then return true end
    end
  end
  return false
end

-- Group evidence is authoritative even when its group can no longer be
-- validated.  A corrupt claimant must block a replay rather than allowing a
-- generic pending/acquisition record to duplicate the original event.
repairGroupEvidenceState = function(key)
  if not isNonEmptyString(key) then return "NONE" end
  local groups = db and db.acquisitionRepairGroups
  if groups == nil then return "NONE" end
  if type(groups) ~= "table" then return "BLOCKED" end
  local owned = false
  for groupKey, group in pairs(db.acquisitionRepairGroups) do
    local state = validRepairGroup(groupKey, group)
    if state then
      if state.group.completionEvidenceKeys[key] or state.group.mailEvidenceKeys[key] then owned = true end
      for _, repair in ipairs(state.group.repairs) do
        if repair.repairID == key then owned = true end
      end
    elseif invalidRepairGroupClaimsEvidence(group, key) then
      return "BLOCKED"
    end
  end
  return owned and "OWNED" or "NONE"
end

repairGroupOwnsEvidence = function(key)
  return repairGroupEvidenceState(key) ~= "NONE"
end

repairGroupClaimsPending = function(id)
  local groups = db and db.acquisitionRepairGroups
  if groups == nil then return false end
  if type(groups) ~= "table" then return true end
  if groups[id] ~= nil then return true end
  for _, group in pairs(groups) do
    if type(group) == "table" and group.pendingID == id then return true end
  end
  return false
end

-- Every repair marker on an acquisition is a reverse reference into the group
-- store.  Group validation proves the forward fields; this pass prevents an
-- orphaned or multiply claimed allocation from falling through to generic
-- buyer-mail creation after the group entry is deleted or corrupted.
local function validRepairGroupAllocations()
  if type(db and db.acquisitionRepairGroups) ~= "table"
      or not validAcquisitionStoreShape(db.acquisitions) then return false end
  local claimed = {}
  for groupKey, group in pairs(db.acquisitionRepairGroups) do
    local state = validRepairGroup(groupKey, group)
    if not state then return false end
    for _, repair in ipairs(state.group.repairs) do
      local batch = batchByID(repair.batchID)
      if not batch or claimed[batch] then return false end
      claimed[batch] = true
    end
  end
  for _, batch in pairs(db.acquisitions) do
    if (batch.repairedPendingID ~= nil or batch.repairEvidenceKey ~= nil)
        and not claimed[batch] then
      return false
    end
  end
  return true
end

-- validRepairGroupAllocations read once for a pass of many buyer mails (ReconcileBuy's
-- `opts.cache`) while no purchase store is written: it walks every batch, twice for each mail.
local function repairAllocationsValid(cache)
  if not cache then return validRepairGroupAllocations() end
  local kept = cache.repairAllocations
  if not (type(kept) == "table" and kept.writes == writes and kept.db == db) then
    kept = { writes = writes, db = db, valid = validRepairGroupAllocations() }
    cache.repairAllocations = kept
  end
  return kept.valid
end

local function repairGroupForMail(entry, cache)
  if type(db.acquisitionRepairGroups) ~= "table" or not repairAllocationsValid(cache) then
    return nil, "BLOCKED"
  end
  local found
  for groupKey, group in pairs(db.acquisitionRepairGroups) do
    local state = validRepairGroup(groupKey, group)
    if not state then return nil, "BLOCKED" end
    local candidate = state.group
    -- An already-absorbed group is auditable for its own exact mail key but
    -- cannot reserve a later, distinct buyer invoice with the same shape.
    if not state.mailEvidence and candidate.itemID == entry.itemID
        and candidate.character == entry.char and candidate.region == entry.region then
      if candidate.originalQty ~= entry.qty
          or (candidate.itemName and entry.itemName and candidate.itemName ~= entry.itemName) then
        return nil, "BLOCKED"
      end
      if found then return nil, "BLOCKED" end
      found = state
    end
  end
  return found, found and "EXACT" or "NONE"
end

-- Group-owned mail must validate the group and the complete original ledger
-- entry before the ordinary active-batch shortcut can return it.
local function repairGroupMailForEntry(entry)
  if type(db.acquisitionRepairGroups) ~= "table" then return nil, "BLOCKED" end
  local found
  for groupKey, group in pairs(db.acquisitionRepairGroups) do
    local state = validRepairGroup(groupKey, group)
    if not state then return nil, "BLOCKED" end
    if state.mailEvidence and state.mailEvidence.key == entry.key then
      if found or not sameMailEvidence(state.mailEvidence, entry) then return nil, "BLOCKED" end
      found = state
    end
  end
  return found, found and "EXACT" or "NONE"
end

-- Pre-group repairs already persist a batch marker and, for partial repairs,
-- the residual pending row. Rebuild only metadata from that exact evidence;
-- anything that cannot be proven leaves an invalid sentinel so mail cannot
-- fall through into a duplicate full batch after an upgrade.
migrateLegacyRepairGroups = function()
  local store = db and db.acquisitionRepairGroups
  if type(store) ~= "table" then return end
  local groups, invalid = {}, false
  for _, batch in ipairs(db.acquisitions or {}) do
    if type(batch) == "table" and batch.source == "manual" and batch.repairedPendingID ~= nil then
      local pendingID = batch.repairedPendingID
      if not isNonEmptyString(pendingID) or not isNonEmptyString(batch.repairEvidenceKey)
          or not isPositiveInteger(batch.itemID) or not positionKeyMatchesItem(batch.positionKey, batch.itemID)
          or not isStringOrNil(batch.itemName) or not isPositiveInteger(batch.originalQty)
          or not isPositiveInteger(batch.originalTotal) or not isExactInteger(batch.acquiredAt)
          or not isNonEmptyString(batch.character) or not isNonEmptyString(batch.region) then
        invalid = true
      else
        local group = groups[pendingID]
        if not group then
          group = { pendingID = pendingID, itemID = batch.itemID, positionKey = batch.positionKey,
            itemName = batch.itemName, character = batch.character, region = batch.region,
            completedAt = batch.acquiredAt, completionEvidenceKeys = {}, repairs = {},
            repairedQty = 0, repairedTotal = 0, mailEvidenceKeys = {}, mailEvidence = {} }
          groups[pendingID] = group
        end
        if group.itemID ~= batch.itemID or group.positionKey ~= batch.positionKey
            or group.character ~= batch.character or group.region ~= batch.region
            or (group.itemName and batch.itemName and group.itemName ~= batch.itemName) then
          invalid = true
        else
          group.itemName = group.itemName or batch.itemName
          group.completedAt = math.min(group.completedAt, batch.acquiredAt)
          group.repairedQty = safeAdd(group.repairedQty, batch.originalQty)
          group.repairedTotal = safeAdd(group.repairedTotal, batch.originalTotal)
          if not group.repairedQty or not group.repairedTotal then
            invalid = true
          else
            group.repairs[#group.repairs + 1] = { repairID = batch.repairEvidenceKey,
              batchID = batch.id, quantity = batch.originalQty, total = batch.originalTotal }
          end
        end
      end
    end
  end
  for pendingID, group in pairs(groups) do
    local pending = pendingByID(pendingID)
    if pending then
      if not isPositiveInteger(pending.quantity) or pending.itemID ~= group.itemID
          or pending.positionKey ~= group.positionKey or pending.character ~= group.character
          or pending.region ~= group.region or not isExactInteger(pending.completedAt)
          or not isStringOrNil(pending.itemName) or not validEvidenceKeys(pending.evidenceKeys)
          or (group.itemName and pending.itemName and group.itemName ~= pending.itemName) then
        invalid = true
      else
        group.itemName = group.itemName or pending.itemName
        group.completedAt = pending.completedAt
        group.completionEvidenceKeys = copyEvidenceKeys(pending.evidenceKeys)
        group.originalQty = safeAdd(group.repairedQty, pending.quantity)
      end
    else
      -- A full legacy repair has no remaining pending row from which to prove
      -- its original quantity or completion evidence. Keep the group invalid
      -- instead of inventing facts that could admit duplicate buyer mail.
      invalid = true
    end
    if not group.originalQty or not validRepairGroup(pendingID, group) then invalid = true end
    store[pendingID] = group
  end
  if invalid then store["__invalid_legacy_repair_group"] = false end
end

local function exactRepairMatches(batch, args)
  return batch and batch.source == "manual" and batch.repairedPendingID == args.pendingID
    and batch.itemID == args.itemID and batch.positionKey == args.positionKey
    and batch.originalQty == args.quantity and batch.originalTotal == args.total
    and batch.character == args.character and batch.region == args.region
end

-- Converts an exact quantity of one persisted unresolved purchase into manual
-- cost.  The repair key is an audit identity supplied by the dialog/caller:
-- replaying it returns the original batch, while a different key is a distinct
-- explicit repair.  Every validation precedes Record(), so a bad quantity,
-- scope, or identity leaves both the pending evidence and active basis alone.
function GC.Acquisitions.RepairPendingManual(args)
  if not db or type(args) ~= "table" or not isNonEmptyString(args.pendingID)
      or not isNonEmptyString(args.repairID) or not isPositiveInteger(args.itemID)
      or not isNonEmptyString(args.positionKey) or not isStringOrNil(args.itemName)
      or not isPositiveInteger(args.quantity) or not isPositiveInteger(args.total)
      or not isExactInteger(args.acquiredAt) or not isNonEmptyString(args.character)
      or not isNonEmptyString(args.region) or not positionKeyMatchesItem(args.positionKey, args.itemID)
      or type(db.acquisitionRepairGroups) ~= "table" then
    return nil, false
  end

  local existingGroup = db.acquisitionRepairGroups[args.pendingID]
  local groupState = existingGroup and validRepairGroup(args.pendingID, existingGroup) or nil
  if existingGroup and not groupState then return nil, false end
  local repeated = activeWithEvidence(args.repairID)
  if repeated then
    if not groupState or not exactRepairMatches(repeated, args) then return nil, false end
    for _, repair in ipairs(groupState.group.repairs) do
      if repair.repairID == args.repairID and repair.batchID == repeated.id then return repeated, false end
    end
    return nil, false
  end
  if hasEvidence(args.repairID) then return nil, false end

  local pending, pendingIndex = pendingByID(args.pendingID)
  if not pending or not isPositiveInteger(pending.quantity) or pending.itemID ~= args.itemID
      or pending.positionKey ~= args.positionKey or pending.character ~= args.character
      or pending.region ~= args.region or args.quantity > pending.quantity
      or not positionKeyMatchesItem(pending.positionKey, pending.itemID)
      or not isStringOrNil(pending.itemName) or not isExactInteger(pending.completedAt)
      or not validEvidenceKeys(pending.evidenceKeys)
      or (pending.itemName and args.itemName and pending.itemName ~= args.itemName) then
    return nil, false
  end

  local group = groupState and groupState.group or {
    pendingID = pending.id, itemID = pending.itemID, positionKey = pending.positionKey,
    itemName = pending.itemName, originalQty = pending.quantity, completedAt = pending.completedAt,
    character = pending.character, region = pending.region,
    completionEvidenceKeys = copyEvidenceKeys(pending.evidenceKeys), repairs = {},
    repairedQty = 0, repairedTotal = 0, mailEvidenceKeys = {}, mailEvidence = {},
  }
  if group.itemName and args.itemName and group.itemName ~= args.itemName then return nil, false end
  local repairedQty, repairedTotal = safeAdd(group.repairedQty, args.quantity), safeAdd(group.repairedTotal, args.total)
  if not repairedQty or not repairedTotal or repairedQty > group.originalQty
      or pending.quantity ~= group.originalQty - group.repairedQty then
    return nil, false
  end

  local batch, isNew = GC.Acquisitions.Record({ source = "manual", itemID = args.itemID,
    positionKey = args.positionKey, itemName = args.itemName or pending.itemName,
    quantity = args.quantity, total = args.total, acquiredAt = args.acquiredAt,
    evidenceKey = args.repairID, character = args.character, region = args.region })
  if not batch or not isNew then return nil, false end

  wrote()
  batch.repairedPendingID, batch.repairEvidenceKey = pending.id, args.repairID
  group.itemName = group.itemName or args.itemName or pending.itemName
  group.repairs[#group.repairs + 1] = { repairID = args.repairID, batchID = batch.id,
    quantity = args.quantity, total = args.total }
  group.repairedQty, group.repairedTotal = repairedQty, repairedTotal
  db.acquisitionRepairGroups[pending.id] = group
  pending.repairEvidenceKeys = type(pending.repairEvidenceKeys) == "table"
    and pending.repairEvidenceKeys or {}
  pending.repairEvidenceKeys[args.repairID] = true
  if args.quantity == pending.quantity then
    table.remove(db.acquisitionPending, pendingIndex)
  else
    pending.quantity = pending.quantity - args.quantity
  end
  return batch, true
end

local function uniqueBoundVariant(batch, candidates, context)
  if type(candidates) ~= "table" then return nil end
  local candidateKey
  for _, candidate in ipairs(candidates) do
    if type(candidate) ~= "table" or candidate.itemID ~= batch.itemID
        or candidate.character ~= context.char or candidate.region ~= context.region
        or not positionKeyMatchesItem(candidate.positionKey, batch.itemID) then
      return nil
    end
    if candidateKey and candidateKey ~= candidate.positionKey then return nil end
    candidateKey = candidate.positionKey
  end
  if not candidateKey then return nil end

  -- Current owned evidence enters the store through ObserveOwnedPosition.
  -- Require all durable scoped activity evidence for this item to agree too:
  -- a caller cannot hide a second known variant by passing just the convenient
  -- candidate to this explicit binding API.
  if type(db.acquisitionActivity) ~= "table" then return nil end
  local activityKey
  for mapKey, activity in pairs(db.acquisitionActivity) do
    if not validStoredActivity(mapKey, activity) then return nil end
    if activity.character == context.char and activity.region == context.region
        and activity.itemID == batch.itemID then
      if activityKey and activityKey ~= activity.positionKey then return nil end
      activityKey = activity.positionKey
    end
  end
  if activityKey ~= candidateKey then return nil end
  return candidateKey
end

-- Identity for a batch the client itself has classified, rather than one inferred from a live
-- lot. Core/CraftCapture.lua records a crafted batch keyless whenever the craft happened away
-- from the auction house -- which is where crafting happens -- because
-- C_AuctionHouse.GetItemKeyInfo, the only authority on whether an item sells as a commodity,
-- answers nowhere else. The Sell tab's bag walk puts that question to the authority the moment
-- the auction house opens, and this is how the answer reaches the batch.
--
-- Deliberately narrower than BindItemOnly below: only a still-keyless `craft` batch, only a key
-- that belongs to that batch's own item, only in the batch's own scope. Legacy item-only
-- evidence keeps the stricter path, which also demands the item have been LISTED -- and stock
-- the player has only just made never has been, which is exactly why it needs this one.
function GC.Acquisitions.BindClassifiedIdentity(batchID, positionKey, context)
  if not db or not isNonEmptyString(batchID) or not isNonEmptyString(positionKey)
      or not validContext(context) then
    return nil, false
  end
  local batch = batchByID(batchID)
  if not batch or batch.source ~= "craft" or batch.positionKey ~= nil
      or batch.character ~= context.char or batch.region ~= context.region
      or not isPositiveInteger(batch.itemID)
      or not positionKeyMatchesItem(positionKey, batch.itemID) then
    return nil, false
  end
  wrote()
  batch.positionKey = positionKey
  batch.positionBinding = { positionKey = positionKey, itemID = batch.itemID,
    character = context.char, region = context.region,
    scopeKey = GC.Acquisitions.ScopeKey(positionKey, context) }
  return batch, true
end

-- Item-only migrated evidence has no safe variant identity on its own.  This
-- is intentionally explicit and persisted: pure Sell composition may display
-- a uniquely compatible live variant, but only this API turns that fact into a
-- position key that a later exact sale may consume.
function GC.Acquisitions.BindItemOnly(batchID, candidates, context)
  if not db or not isNonEmptyString(batchID) or not validContext(context) then return nil, false end
  local batch = batchByID(batchID)
  if not batch or batch.character ~= context.char or batch.region ~= context.region
      or not isPositiveInteger(batch.itemID) or not isPositiveInteger(batch.remainingQty)
      or not isExactInteger(batch.remainingTotal) then
    return nil, false
  end
  local positionKey = uniqueBoundVariant(batch, candidates, context)
  if not positionKey then return nil, false end
  if batch.positionKey then return batch.positionKey == positionKey and batch or nil, false end
  wrote()
  batch.positionKey = positionKey
  batch.positionBinding = { positionKey = positionKey, itemID = batch.itemID,
    character = context.char, region = context.region,
    scopeKey = GC.Acquisitions.ScopeKey(positionKey, context) }
  return batch, true
end

-- Before 0.34.0 a DEALS buy of a realm item was filed under its level alone, "item:<id>:<level>:0:0",
-- with no random suffix or pet species, so SELL never found what an axe "of the Bear" cost. This
-- moves such a batch, still held, to the one key `seen` proves it is. `seen` is every stack in the
-- bags and every lot of the player's own on the auction house, as { itemID, positionKey, itemName }
-- with the item's full name (its link's, "Severing Axe of the Bear"); stock SELL could not key yet
-- comes with no positionKey. Moved only when exactly one key of the batch's item and level, with a
-- suffix or a species, carries the batch's own name, and nothing of the item is unkeyed or unnamed.
-- Marked decided once moved, or when two keys carry its name, which it is left under for good;
-- with none it is only not found yet (the piece may be in the bank) and is weighed again.
function GC.Acquisitions.RepairSuffixKeys(seen, context)
  if not db or type(seen) ~= "table" or not validContext(context) then return 0 end
  local moved = 0
  for _, batch in ipairs(db.acquisitions) do
    local itemID, level
    if type(batch) == "table" and type(batch.positionKey) == "string" then
      itemID, level = batch.positionKey:match("^item:(%d+):(-?%d+):0:0$")
    end
    if itemID and tonumber(itemID) == batch.itemID and not batch.suffixKeyChecked
        and isNonEmptyString(batch.sniperEvidenceKey) and isNonEmptyString(batch.itemName)
        and isPositiveInteger(batch.remainingQty)
        and batch.character == context.char and batch.region == context.region then
      local named, count, held = {}, 0, false
      for _, entry in ipairs(seen) do
        if type(entry) == "table" and entry.itemID == batch.itemID then
          local id, at, suffix, pet
          if type(entry.positionKey) == "string" then
            id, at, suffix, pet = entry.positionKey:match("^item:(%d+):(-?%d+):(-?%d+):(-?%d+)$")
          elseif entry.positionKey == nil then
            held = true -- stock SELL cannot key yet: it may be this very piece
          end
          if id == itemID and at == level and (tonumber(suffix) ~= 0 or tonumber(pet) ~= 0) then
            if not isNonEmptyString(entry.itemName) then
              held = true
            elseif entry.itemName == batch.itemName and not named[entry.positionKey] then
              named[entry.positionKey], count = true, count + 1
            end
          end
        end
      end
      if count > 1 then
        wrote()
        batch.suffixKeyChecked = true
      elseif count == 1 and not held then
        wrote()
        batch.positionKey, batch.suffixKeyChecked = next(named), true
        moved = moved + 1
      end
    end
  end
  return moved
end

-- Whether this exact piece was on the auction house at a moment from `from` to `to`, by what is kept of
-- its activity: the first and the last sight of it, the last post, the last sight at each price.
local function wasListedBetween(activity, from, to)
  if type(activity) ~= "table" then return false end
  local function within(at) return isExactInteger(at) and at >= from and at <= to end
  if within(activity.firstSeenAt) or within(activity.lastSeenAt) or within(activity.lastPostedAt) then return true end
  for _, at in pairs(type(activity.listedUnits) == "table" and activity.listedUnits or {}) do
    if within(at) then return true end
  end
  return false
end

-- Whether a sale on the ledger may be of `batch`'s version: the mail names the suffix, as the purchase's
-- mail did; a batch with a bare name, or none, may be any version of its item.
local function maySell(entry, batch)
  if entry.itemID ~= nil and entry.itemID ~= batch.itemID then return false end
  if isNonEmptyString(entry.itemName) and isNonEmptyString(batch.itemName) then
    return entry.itemName:find(batch.itemName, 1, true) ~= nil
  end
  return entry.itemID == batch.itemID
end

-- The written-off pieces of `lost` that did not sell since: each sale of the version later than the
-- write-off, that no purchase was found for or only one typed in by hand (`typed`, their sales' keys),
-- sold the oldest of them. SELL let a piece go up again with "no cost".
local function unsold(lost, typed, context)
  table.sort(lost, function(left, right) return lessByFIFO(left.batch, right.batch) end)
  for _, entry in ipairs(GC.Ledger and GC.Ledger.GetEntries and GC.Ledger.GetEntries() or {}) do
    if entry.kind == "sale" and entry.char == context.char and entry.region == context.region
        and isExactInteger(entry.at) and (typed[entry.key] or not db.acquisitionConsumptionEvidence[entry.key]) then
      for _, row in ipairs(lost) do
        if not row.sold and entry.at > row.writtenAt and maySell(entry, row.batch) then
          row.sold = true
          break
        end
      end
    end
  end
  local kept = {}
  for _, row in ipairs(lost) do
    if not row.sold then kept[#kept + 1] = row end
  end
  return kept
end

--- Gives a piece of gear that was written off its purchase back once the player has it in hand again:
--- otherwise SELL reads "no cost" for good, and may price it under what it cost. The Sold/used button
--- took whatever was in no bag and not up for auction, pieces back in the mailbox with it (a lot that
--- had expired on 19.12, written off on 21.12).
--- `seen` as RepairSuffixKeys has it, its lots answered on this visit: one sold since is in no hand.
--- Only as many pieces of an exact key as no open purchase accounts for, the newest purchase first, and
--- none while the item has an open purchase that may be the piece: one of an unknown version or price,
--- or one made on another computer (Core/SiteLots.lua). The same piece could also have dropped for the
--- player since, so it must have been up for auction between the purchase and the write-off (what is
--- bought to use or disenchant never is), and not sold after it (`unsold`). Returns the pieces given back.
function GC.Acquisitions.ReturnWrittenOff(seen, context, now)
  if not db or type(seen) ~= "table" or not validContext(context) or not isExactInteger(now) then return 0 end
  local short = {}
  for _, entry in ipairs(seen) do
    local key = type(entry) == "table" and entry.positionKey or nil
    if type(key) == "string" and key:find("^item:") then short[key] = (short[key] or 0) + 1 end
  end
  if next(short) == nil then return 0 end
  local unsure, written, typed = {}, {}, {}
  for _, pending in ipairs(GC.Acquisitions.GetPending(context)) do
    if pending.itemID then unsure[pending.itemID] = true end
  end
  for _, batch in ipairs(db.acquisitions) do
    if batch.character == context.char and batch.region == context.region then
      local key = batch.positionKey
      if isPositiveInteger(batch.remainingQty) then
        if key == nil then
          unsure[batch.itemID] = true
        elseif short[key] then
          short[key] = short[key] - batch.remainingQty
        end
      elseif key and short[key] then
        for evidence, present in pairs(type(batch.consumedEvidenceKeys) == "table" and batch.consumedEvidenceKeys or {}) do
          if present and not isWriteOffKey(evidence) then
            if batch.source == "manual" then typed[evidence] = true end
          elseif present and batch.originalQty == 1 and isPositiveInteger(batch.originalTotal) then
            -- Both write-off keys end in the second of the write-off.
            local writtenAt = tonumber(evidence:match("\1(%d+)$"))
            if writtenAt and wasListedBetween(db.acquisitionActivity[GC.Acquisitions.ScopeKey(key, context)],
                batch.acquiredAt or now, writtenAt) then
              written[#written + 1] = { batch = batch, evidence = evidence, writtenAt = writtenAt }
            end
          end
        end
      end
    end
  end
  -- Few saves have a row here, and the questions below walk the ledger and the other computer's lots.
  local lost, items = {}, {}
  for _, row in ipairs(written) do
    local itemID = row.batch.itemID
    if short[row.batch.positionKey] > 0 and not unsure[itemID] then
      lost[#lost + 1], items[itemID] = row, true
    end
  end
  if #lost == 0 then return 0 end
  for itemID in pairs(GC.SiteLots and GC.SiteLots.Items and GC.SiteLots.Items(context, items) or {}) do
    unsure[itemID] = true
  end
  lost = unsold(lost, typed, context)
  local returned = 0
  for index = #lost, 1, -1 do -- the newest first
    local row = lost[index]
    local batch = row.batch
    if short[batch.positionKey] > 0 and not unsure[batch.itemID] then
      wrote()
      -- The key stays in acquisitionConsumptionEvidence: other batches of the same write-off carry it.
      batch.consumedEvidenceKeys[row.evidence] = nil
      batch.remainingQty, batch.remainingTotal, batch.returnedAt = batch.originalQty, batch.originalTotal, now
      short[batch.positionKey] = short[batch.positionKey] - 1
      returned = returned + 1
    end
  end
  return returned
end

function GC.Acquisitions.HasEvidence(key)
  return hasEvidence(key)
end

local function validActivityArgs(positionKey, itemID, itemName, character, region, at)
  return type(positionKey) == "string" and positionKey ~= "" and isPositiveInteger(itemID)
    and positionKeyMatchesItem(positionKey, itemID)
    and isNonEmptyString(itemName) and isNonEmptyString(character) and isNonEmptyString(region)
    and isExactInteger(at)
end

local function recordActivity(positionKey, itemID, itemName, character, region, at, quantity, unitPrice)
  if not db or not validActivityArgs(positionKey, itemID, itemName, character, region, at) then return nil end
  if quantity ~= nil and not isPositiveInteger(quantity) then return nil end
  local context = { char = character, region = region }
  local scopeKey = GC.Acquisitions.ScopeKey(positionKey, context)
  if not scopeKey then return nil end
  local activity = db.acquisitionActivity[scopeKey]
  if activity then
    if not validStoredActivity(scopeKey, activity) or activity.itemID ~= itemID or activity.itemName ~= itemName
        or activity.character ~= character or activity.region ~= region
        or not isExactInteger(activity.firstSeenAt) then return nil end
    wrote()
    activity.firstSeenAt = math.min(activity.firstSeenAt, at)
  else
    activity = { scopeKey = scopeKey, positionKey = positionKey, itemID = itemID,
      itemName = itemName, character = character, region = region, firstSeenAt = at }
    wrote()
    db.acquisitionActivity[scopeKey] = activity
  end
  activity.lastSeenAt = isExactInteger(activity.lastSeenAt) and math.max(activity.lastSeenAt, at) or at
  if quantity then
    activity.lastPostedAt = isExactInteger(activity.lastPostedAt) and math.max(activity.lastPostedAt, at) or at
    activity.lastPostedQty = quantity
  end
  -- Recorded whether the lot was posted through GoldCap or merely observed among the player's
  -- own auctions: both are proof that this exact position stood on the auction house at this
  -- price, which is all the tiebreak needs.
  if unitPrice ~= nil then rememberListedUnit(activity, unitPrice, at) end
  return activity
end

-- Records positive evidence that a scoped position exists or was posted. It intentionally never
-- interprets a later missing owned-auctions result as a sale; paid seller mail is the sole sale
-- evidence that can consume a batch.
function GC.Acquisitions.ObserveOwnedPosition(positionKey, itemID, itemName, character, region, at, unitPrice)
  return recordActivity(positionKey, itemID, itemName, character, region, at, nil, unitPrice)
end

function GC.Acquisitions.RecordPost(positionKey, itemID, itemName, character, region, quantity, at, unitPrice)
  return recordActivity(positionKey, itemID, itemName, character, region, at, quantity, unitPrice)
end

local function validSaleEntry(entry)
  return type(entry) == "table" and entry.kind == "sale" and entry.source == "mail"
    and isNonEmptyString(entry.key) and isNonEmptyString(entry.itemName)
    and isPositiveInteger(entry.qty) and isPositiveInteger(entry.total) and isExactInteger(entry.at)
    and isNonEmptyString(entry.char) and isNonEmptyString(entry.region) and entry.pending == false
end

local function unresolved(reason)
  return { status = "unresolved", reason = reason }
end

-- The ids the character's own rows give one item name in one region: `ledger` rows that read an
-- id off the client (a bought item's attachment, a sniper buy, a lot's deposit; never a sale,
-- whose id is what is being looked for), purchase batches, spent ones too, listings, and the
-- lots on the saved owned roster under their own names (GC.Data.RecordOwnedLots), which is what
-- names a farmed piece of suffixed gear. `listings` holds, by item, the prices each was seen
-- listed at: the listings' and the roster lots' own.
local function idsByName(ledger, character, region)
  local byName = {}
  local function add(name, itemID)
    if isNonEmptyString(name) and isPositiveInteger(itemID) then
      byName[name] = byName[name] or {}
      byName[name][itemID] = true
    end
  end
  for _, row in ipairs(type(ledger) == "table" and ledger or {}) do
    if type(row) == "table" and row.kind ~= "sale" and row.char == character and row.region == region then
      add(row.itemName, row.itemID)
    end
  end
  for _, batch in ipairs(type(db.acquisitions) == "table" and db.acquisitions or {}) do
    if type(batch) == "table" and batch.character == character and batch.region == region then
      add(batch.itemName, batch.itemID)
    end
  end
  local listings = {}
  local function listed(itemID, unit)
    if isPositiveInteger(itemID) and isPositiveInteger(unit) then
      listings[itemID] = listings[itemID] or {}
      listings[itemID][unit] = true
    end
  end
  for _, activity in ipairs(GC.Acquisitions.GetActivities({ char = character, region = region })) do
    add(activity.itemName, activity.itemID)
    for unit in pairs(type(activity.listedUnits) == "table" and activity.listedUnits or {}) do
      listed(activity.itemID, unit)
    end
  end
  for _, lot in ipairs(type(db.ownedLots) == "table" and db.ownedLots or {}) do
    if type(lot) == "table" and lot.char == character and lot.region == region then
      add(lot.itemName, lot.itemID)
      listed(lot.itemID, lot.unitPrice)
    end
  end
  return { byName = byName, listings = listings }
end

--- The item a seller invoice sold, which the invoice never says: it carries the item's name and
--- the money (Core/Ledger.lua's readInboxMail). The one id the character's own rows of the
--- invoice's exact name carry (idsByName) that the character was seen listing at the invoice's
--- unit price: the lot it came from, since an auction sells at the price it was listed at. The
--- listing is matched by id, not by name: WoW: Forever names gear with its random suffix in the
--- mailbox ("Jade Bracers of the Defender") and by the bare item in a listing
--- (C_Item.GetItemNameByID, "Jade Bracers"). Seen at that price at any time: `listedUnits` keeps the
--- last time a price was seen, so a lot still read at its price after the mail came (the owner's
--- save: 32 seconds after) is no later listing. nil when no row names it, when no listing of it
--- stood at that price, or when two items of the name did (two quality ranks of a reagent at one
--- price). `ledger` is the ledger's rows (GoldCapDB.ledger); `cache`, kept by a caller naming many
--- sales, holds what the rows say per character and region.
function GC.Acquisitions.SaleItemID(entry, ledger, cache)
  if not db or type(entry) ~= "table" or not isNonEmptyString(entry.itemName)
      or not isNonEmptyString(entry.char) or not isNonEmptyString(entry.region)
      or not isPositiveInteger(entry.qty) or not isPositiveInteger(entry.total)
      or not isExactInteger(entry.at) then
    return nil
  end
  local scope = entry.char .. "\1" .. entry.region
  local index = type(cache) == "table" and cache[scope] or nil
  if not index then
    index = idsByName(ledger, entry.char, entry.region)
    if type(cache) == "table" then cache[scope] = index end
  end
  local unit = math.floor(entry.total / entry.qty)
  local found
  for itemID in pairs(index.byName[entry.itemName] or {}) do
    if index.listings[itemID] and index.listings[itemID][unit] then
      if found then return nil end
      found = itemID
    end
  end
  return found
end

-- What reconciling a sale of one character and region reads the same way whatever the sale: the
-- scoped positions still holding stock, and the ones whose activity record shows the character
-- had them, by every name a sale of them can carry (the activity's own, and each held purchase's).
-- `refusal` is the answer every sale gets before any name is looked at: two items under one
-- position, a quantity past exact, or an activity record that does not read.
local function saleScopes(context, boughtBy)
  local activeByScope = {}
  for _, batch in ipairs(GC.Acquisitions.GetActive(context)) do
    if batch.positionKey and not (boughtBy and isExactInteger(batch.acquiredAt) and batch.acquiredAt > boughtBy) then
      local scopeKey = GC.Acquisitions.ScopeKey(batch.positionKey, context)
      local candidate = activeByScope[scopeKey]
      if not candidate then
        candidate = { positionKey = batch.positionKey, scopeKey = scopeKey,
          itemID = batch.itemID, batches = {}, quantity = 0 }
        activeByScope[scopeKey] = candidate
      elseif candidate.itemID ~= batch.itemID then
        return { refusal = "invalid_position" }
      end
      local quantity = safeAdd(candidate.quantity, batch.remainingQty)
      if not quantity then return { refusal = "invalid_quantity" } end
      candidate.quantity = quantity
      candidate.batches[#candidate.batches + 1] = batch
    end
  end

  if type(db.acquisitionActivity) ~= "table" then return { refusal = "invalid_activity" } end
  local byName = {}
  local function add(name, scopeKey, activity)
    if type(name) ~= "string" then return end
    byName[name] = byName[name] or {}
    byName[name][scopeKey] = activity
  end
  for scopeKey, activity in pairs(db.acquisitionActivity) do
    if not validStoredActivity(scopeKey, activity) then return { refusal = "invalid_activity" } end
    local candidate = activeByScope[scopeKey]
    if candidate and activity.positionKey == candidate.positionKey and activity.itemID == candidate.itemID
        and activity.character == context.char and activity.region == context.region then
      add(activity.itemName, scopeKey, activity)
      for _, batch in ipairs(candidate.batches) do add(batch.itemName, scopeKey, activity) end
    end
  end
  return { activeByScope = activeByScope, byName = byName }
end

-- A seller invoice carries a name, never a trustworthy item id. Resolve it only through a
-- single scoped position with prior owned/post evidence, then consume that position's batches
-- atomically in FIFO order. No candidate or quantity failure mutates SavedVariables.
--
-- The name is the listing's, or a purchase's still held on the position: WoW: Forever lists gear
-- under its bare name and mails it under its suffixed one, which is also the name its purchase
-- mail gave the batch. A position of another item than the one the sale's row names (SaleItemID)
-- is no candidate; one of another suffix of it has no purchase under the sale's name.
-- `opts.boughtBy`, for a sale replayed long after it was read (RepairSaleItemIDs): only stock
-- acquired by then can be drawn on, so the replay never takes what the player bought since and
-- still holds.
-- `opts.cache`, a table kept by a caller reconciling many sales in one go (the mailbox scan, which
-- offers every sale in the inbox again on each update), holds what every sale is matched against
-- (saleScopes per character and region, and the evidence keys) for as long as no purchase store is
-- written: a sale that found no position finds none the next time either, so it costs a lookup by
-- name instead of a walk over every record.
function GC.Acquisitions.ReconcileSale(entry, opts)
  if not db or type(entry) ~= "table" then return unresolved("invalid_sale") end
  if type(entry.key) == "string" and db.acquisitionConsumptionEvidence[entry.key] then
    return { status = "duplicate" }
  end
  if entry.pending == true then return unresolved("pending") end
  if not validSaleEntry(entry) then return unresolved("invalid_sale") end
  local boughtBy = type(opts) == "table" and isExactInteger(opts.boughtBy) and opts.boughtBy or nil
  local cache = type(opts) == "table" and not boughtBy and type(opts.cache) == "table" and opts.cache or nil
  if hasEvidenceIn(cache, entry.key) then return unresolved("duplicate_evidence") end

  local context = { char = entry.char, region = entry.region }
  local scopes
  if cache then
    cache.saleScopes = type(cache.saleScopes) == "table" and cache.saleScopes or {}
    local slot = entry.char .. "\1" .. entry.region
    local kept = cache.saleScopes[slot]
    if not (type(kept) == "table" and kept.writes == writes and kept.db == db) then
      kept = { writes = writes, db = db, scopes = saleScopes(context) }
      cache.saleScopes[slot] = kept
    end
    scopes = kept.scopes
  else
    scopes = saleScopes(context, boughtBy)
  end
  if scopes.refusal then return unresolved(scopes.refusal) end

  local candidates, activityByScope = {}, {}
  for scopeKey, activity in pairs(scopes.byName[entry.itemName] or {}) do
    local candidate = scopes.activeByScope[scopeKey]
    if (entry.itemID == nil or entry.itemID == candidate.itemID) and activity.firstSeenAt <= entry.at then
      candidates[scopeKey] = candidate
      activityByScope[scopeKey] = activity
    end
  end

  local candidate, count
  for _, value in pairs(candidates) do candidate, count = value, (count or 0) + 1 end
  if count == nil then return unresolved("no_position") end
  if count ~= 1 then
    -- Two candidates sharing one item NAME is not always two guesses. The quality ranks of a
    -- reagent are different itemIDs with identical names -- "Brilliant Silver Ore" is both
    -- 237364 and 237365 -- and a seller's invoice carries the name and no id, so by every field
    -- the invoice has they are the same thing. What separates them is the price: an auction
    -- sells at exactly the price it was listed at, and total/qty IS that price. On a live
    -- client the two ranks stood at 6g55s and 34g59s, and every sale of either went uncosted
    -- for want of this one comparison -- leaving the purchase batches unconsumed forever, so
    -- the item's average cost was computed over stock the player had already sold.
    --
    -- A tiebreak, never an override: it runs only where the answer was going to be a refusal,
    -- and if two candidates were both listed at the price it refuses exactly as before.
    local unit = math.floor(entry.total / entry.qty)
    local narrowed, narrowedCount
    for scopeKey, value in pairs(candidates) do
      if GC.Acquisitions.WasListedAt(activityByScope[scopeKey], unit, entry.at) then
        narrowed, narrowedCount = value, (narrowedCount or 0) + 1
      end
    end
    if narrowedCount == 1 then candidate, count = narrowed, 1 end
  end
  if count ~= 1 then return unresolved("ambiguous_name") end
  if candidate.quantity < entry.qty then return unresolved("insufficient_quantity") end

  local allocation = allocationFor(candidate.batches, entry.qty)
  if not allocation or allocation.coverage ~= "COMPLETE" or not isExactInteger(allocation.knownCost) then
    return unresolved("insufficient_quantity")
  end
  local profit = entry.total - allocation.knownCost
  if not isSignedExactInteger(profit) then return unresolved("invalid_profit") end
  local realized = { key = entry.key, evidenceKey = entry.key, scopeKey = candidate.scopeKey,
    positionKey = candidate.positionKey, itemName = entry.itemName, character = entry.char,
    region = entry.region, quantity = entry.qty, cost = allocation.knownCost,
    proceeds = entry.total, profit = profit, at = entry.at }

  local consumed = GC.Acquisitions.Consume(candidate.positionKey, entry.qty, entry.key, entry.at,
    context, allocation)
  if not consumed then return unresolved("consume_failed") end
  db.acquisitionRealized[#db.acquisitionRealized + 1] = realized
  return { status = "applied", positionKey = candidate.positionKey, quantity = entry.qty,
    cost = realized.cost, proceeds = entry.total, profit = profit }
end

-- Units of an item on the auction house by this character's latest owned-auctions roster
-- (GoldCapDB.ownedLots, GC.Data.RecordOwnedLots): the rows of its newest read, not cancelled and not
-- run out by `at`. A roster read before units sold still counts them, which can only under-book.
local function unitsOnAuction(itemID, context, at)
  local rows = type(db.ownedLots) == "table" and db.ownedLots or {}
  local latest
  for _, row in ipairs(rows) do
    if type(row) == "table" and row.char == context.char and row.region == context.region
        and isExactInteger(row.seenAt) and (latest == nil or row.seenAt > latest) then
      latest = row.seenAt
    end
  end
  local units = 0
  for _, row in ipairs(rows) do
    if type(row) == "table" and row.char == context.char and row.region == context.region
        and row.seenAt == latest and row.itemID == itemID and row.cancelledAt == nil
        and isPositiveInteger(row.quantity) and not (isExactInteger(row.expiresAt) and row.expiresAt <= at) then
      units = safeAdd(units, row.quantity) or units
    end
  end
  return units
end

-- A sale to a merchant (Core/VendorSales.lua, WoW: Forever only; retail never calls this). The
-- buyback list names the item exactly, so the only question left is which units, and the store's
-- own convention answers it: the oldest first. Unlike ReconcileSale it takes what the books hold,
-- min(sold, held): a stack of bought and looted units sold together is the ordinary case, and
-- refusing it is what left these lots standing for good. Units on the auction house are no part of
-- it: they are in no bag, so a sale the bags bear out was of others, and those units are the
-- invoice's to spend (unitsOnAuction). It does not guess which variant was sold: an item whose lots
-- carry two position keys is left alone, and so is a version's key (an item level, a suffix or a
-- pet species) unless `positionKey`, the key SELL files the sold link under, is that same key.
-- `proceeds` is what the merchant paid for the whole stack, so a part taken is paid its share. The
-- realized row sits beside ReconcileSale's (source "vendor_sale"); no ledger row is written, since
-- the ledger is auction house money the companion uploads. The evidence key makes a replay book
-- nothing twice.
function GC.Acquisitions.RecordVendorSale(args)
  if not db or type(args) ~= "table" or not isPositiveInteger(args.itemID)
      or not isPositiveInteger(args.quantity) or not isExactInteger(args.proceeds)
      or not isExactInteger(args.at) or not isPositiveInteger(args.seq)
      or not isNonEmptyString(args.char) or not isNonEmptyString(args.region)
      or not isStringOrNil(args.itemName) or not isStringOrNil(args.positionKey) then
    return unresolved("invalid_sale")
  end
  local context = { char = args.char, region = args.region }
  local evidenceKey = table.concat({ "vendorsale", args.region, args.char, ("%d"):format(args.itemID),
    ("%d"):format(args.at), ("%d"):format(args.seq) }, "\1")
  if db.acquisitionConsumptionEvidence[evidenceKey] then return { status = "duplicate" } end

  local lots, keys, keyless, held = {}, {}, false, 0
  for _, batch in ipairs(GC.Acquisitions.GetActive(context)) do
    if batch.itemID == args.itemID then
      lots[#lots + 1] = batch
      if isNonEmptyString(batch.positionKey) then keys[batch.positionKey] = true else keyless = true end
      held = safeAdd(held, batch.remainingQty)
      if not held then return unresolved("invalid_quantity") end
    end
  end
  if #lots == 0 then return unresolved("no_position") end
  local positionKey, keyCount = nil, 0
  for key in pairs(keys) do positionKey, keyCount = key, keyCount + 1 end
  -- A keyless lot of a commodity is that commodity, which has one identity; beside a variant's key
  -- it could be another variant.
  if keyCount > 1 or (keyCount == 1 and keyless
      and positionKey ~= GC.Acquisitions.PositionKey(args.itemID, nil, true)) then
    return unresolved("ambiguous_position")
  end
  -- The bags count by item id, which cannot tell "of the Bear" from "of the Owl".
  local level, suffix, pet = tostring(positionKey):match("^item:%d+:(-?%d+):(-?%d+):(-?%d+)$")
  if level and (tonumber(level) ~= 0 or tonumber(suffix) ~= 0 or tonumber(pet) ~= 0)
      and args.positionKey ~= positionKey then
    return unresolved("other_version")
  end
  local take = math.min(args.quantity, held - unitsOnAuction(args.itemID, context, args.at))
  if take <= 0 then return unresolved("listed") end
  local allocation = allocationFor(lots, take)
  if not allocation or allocation.coverage ~= "COMPLETE" or not isExactInteger(allocation.knownCost) then
    return unresolved("insufficient_quantity")
  end
  local proceeds = take == args.quantity and args.proceeds or mulDivFloor(args.proceeds, take, args.quantity)
  local profit = proceeds and proceeds - allocation.knownCost
  if not isSignedExactInteger(profit) then return unresolved("invalid_profit") end
  local ids = {}
  for _, batch in ipairs(lots) do ids[batch.id] = true end
  if not GC.Acquisitions.Consume(positionKey, take, evidenceKey, args.at, context, allocation, { ids = ids }) then
    return unresolved("consume_failed")
  end
  db.acquisitionRealized[#db.acquisitionRealized + 1] = { evidenceKey = evidenceKey,
    scopeKey = positionKey and GC.Acquisitions.ScopeKey(positionKey, context) or nil,
    positionKey = positionKey, itemName = lots[1].itemName or args.itemName, character = args.char,
    region = args.region, quantity = take, cost = allocation.knownCost, proceeds = proceeds,
    profit = profit, at = args.at, source = "vendor_sale" }
  return { status = "applied", positionKey = positionKey, quantity = take, cost = allocation.knownCost,
    proceeds = proceeds, profit = profit }
end

-- Mail between the player's characters -----------------------------------------------------------
--
-- Units mailed from one of the player's characters to another take their cost with them: Park, on
-- the sender at the send, moves it off the sender's books into a parked lot, and Claim, on the
-- character the mail was addressed to, books it as a batch of its own. Core/Init.lua calls Park at
-- MAIL_SEND_SUCCESS, with what Core/HoldingsRecord.lua read off the Send Mail tab at SendMail, and
-- Claim once a session, as soon as the character's key is whole; Claim also reads the lots the
-- Companion carries over from the player's other WoW accounts (GoldCap_AppData.transfers).
--
-- Store: db.acquisitionTransfers = { v = 1,
--   lots = { { key, from, to, region, itemID, positionKey, itemName, qty, total, acquiredAt, source,
--     at } },
--   claimed = { [lot key] = at },
--   refused = { { at, from, to, region, itemID, positionKey, count, reason } } }
-- A lot is one source batch's share of one send: `from` the sender's character key, `to` the To
-- field as typed, `at` the send's time, `acquiredAt` and `source` the batch's own, `total` its
-- cost. `claimed` marks the lots this save has booked, by `at`. `refused` keeps the last mails that
-- parked nothing, and why. Made by the first Park, never by a read; a store a newer GoldCap wrote
-- (v above 1) is left exactly as it is, and nothing parks or claims while it is there.
--
-- Exactly once, on both sides. The sender's units leave under the send's consumption key, which
-- Consume refuses twice and nothing prunes. The receiver's batch carries the lot's key as its
-- evidence, which Record answers with the batch it already made; and since a hand-entered batch can
-- be removed with its evidence (RemoveManual), `claimed` keeps the key for as long as the lot can
-- be offered at all: a lot older than KEEP_SECONDS is never claimed.
local TRANSFERS = { VERSION = 1, KEEP_SECONDS = 90 * 86400, MAX_LOTS = 500, MAX_CLAIMED = 2000,
  MAX_REFUSED = 50 }
GC.Acquisitions.TRANSFERS = TRANSFERS

local function transferStore(create)
  if not db then return nil end
  local store = db.acquisitionTransfers
  if store == nil then
    if not create then return nil end
    store = { v = TRANSFERS.VERSION, lots = {}, claimed = {}, refused = {} }
    db.acquisitionTransfers = store
    return store
  end
  if type(store) ~= "table" or store.v ~= TRANSFERS.VERSION then return nil end
  store.lots = type(store.lots) == "table" and store.lots or {}
  store.claimed = type(store.claimed) == "table" and store.claimed or {}
  store.refused = type(store.refused) == "table" and store.refused or {}
  return store
end

local function validLot(lot)
  return type(lot) == "table" and isNonEmptyString(lot.key) and isNonEmptyString(lot.from)
    and isNonEmptyString(lot.to) and isNonEmptyString(lot.region) and isPositiveInteger(lot.itemID)
    and positionKeyMatchesItem(lot.positionKey, lot.itemID) and isStringOrNil(lot.itemName)
    and isPositiveInteger(lot.qty) and isExactInteger(lot.total) and isExactInteger(lot.acquiredAt)
    and SOURCES[lot.source] == true and isExactInteger(lot.at)
end

-- Keeps what is at most KEEP_SECONDS old by `now`: the newest MAX_LOTS lots, MAX_CLAIMED marks and
-- MAX_REFUSED refusals.
local function pruneTransfers(store, now)
  local keep = TRANSFERS.KEEP_SECONDS
  local lots = {}
  for _, lot in ipairs(store.lots) do
    if validLot(lot) and now - lot.at <= keep then lots[#lots + 1] = lot end
  end
  table.sort(lots, function(a, b)
    if a.at ~= b.at then return a.at < b.at end
    return a.key < b.key
  end)
  while #lots > TRANSFERS.MAX_LOTS do table.remove(lots, 1) end
  store.lots = lots

  local marks = {}
  for key, at in pairs(store.claimed) do
    if isNonEmptyString(key) and isExactInteger(at) and now - at <= keep then
      marks[#marks + 1] = { key = key, at = at }
    end
  end
  table.sort(marks, function(a, b)
    if a.at ~= b.at then return a.at > b.at end
    return a.key < b.key
  end)
  local claimed = {}
  for i = 1, math.min(#marks, TRANSFERS.MAX_CLAIMED) do claimed[marks[i].key] = marks[i].at end
  store.claimed = claimed

  local refused = {}
  for _, row in ipairs(store.refused) do
    if type(row) == "table" and isExactInteger(row.at) and now - row.at <= keep then refused[#refused + 1] = row end
  end
  while #refused > TRANSFERS.MAX_REFUSED do table.remove(refused, 1) end
  store.refused = refused
end

-- The key a mailed item's cost moves under when the sender's attachment came without one: the
-- item's only key among `lots`, the sender's active batches of it. A keyless batch beside it is
-- that key's only when the key is the commodity's, which has one identity, as RecordVendorSale reads
-- it. Else nil and why.
local function onlyKey(lots, itemID)
  if #lots == 0 then return nil, "no_cost" end
  local key, count, keyless = nil, 0, false
  local seen = {}
  for _, batch in ipairs(lots) do
    if isNonEmptyString(batch.positionKey) then
      if not positionKeyMatchesItem(batch.positionKey, itemID) then return nil, "invalid_position" end
      if not seen[batch.positionKey] then seen[batch.positionKey], key, count = true, batch.positionKey, count + 1 end
    else
      keyless = true
    end
  end
  if count == 0 then return nil, "no_key" end
  if count > 1 or (keyless and key ~= GC.Acquisitions.PositionKey(itemID, nil, true)) then
    return nil, "ambiguous_position"
  end
  return key
end

--- The item's only position key among `lots` (each { positionKey }), or nil and why: the rule a
--- mailed item's cost moves under, which a lot from goldcap.gg (Core/SiteLots.lua) also follows.
function GC.Acquisitions.OnlyKey(lots, itemID)
  return onlyKey(lots, itemID)
end

--- At a mail's MAIL_SEND_SUCCESS, on the sender: moves the cost of the units it carried off the
--- sender's books into parked lots for the character it went to (Claim).
--- `send` = { from, to, region, at, seq, forever, attachments = { { itemID, positionKey, count,
--- itemName } } }: `from` the sender's character key, `to` the To field as typed, `at` the time it
--- went, `seq` its number among this session's sends (two can go in one second), `forever` whether
--- this is WoW: Forever (GC.Game.IsAddressee). An attachment's `positionKey` is the key SELL files
--- its stack under, or nil when the client gave none; nil takes the item's only key among the
--- sender's active batches, and with two keys or none the attachment moves nothing.
--- Per key, the units move oldest first, at most what the sender's books hold under that key beyond
--- the item's units on the auction house (listed units are in no bag, so no mail carried them): the
--- rest of a stack was looted or farmed and has no cost to move. Every key moves through Consume
--- under its own send key, so the same send parked again moves nothing (status "duplicate"). One
--- lot per source batch, with that batch's purchase date and source. No ledger row and no realized
--- row: no money changed hands, and goldcap.gg already counts the player's characters as one.
--- A mail addressed to the sender itself moves nothing. Returns { status, lots, refused }, status
--- "parked", "nothing", "duplicate" or "invalid"; each refusal { itemID, positionKey, count,
--- reason } is also kept in the store unless it was a duplicate.
function GC.Acquisitions.Park(send)
  if not db or type(send) ~= "table" or not isNonEmptyString(send.from) or not isNonEmptyString(send.to)
      or not isNonEmptyString(send.region) or not isExactInteger(send.at) or not isPositiveInteger(send.seq)
      or type(send.attachments) ~= "table" then
    return { status = "invalid", lots = {}, refused = {} }
  end
  local store = transferStore(true)
  if not store then return { status = "invalid", lots = {}, refused = {} } end
  local result = { lots = {}, refused = {} }
  local duplicates = 0
  local function refuse(itemID, positionKey, count, reason)
    local row = { at = send.at, from = send.from, to = send.to, region = send.region, itemID = itemID,
      positionKey = positionKey, count = count, reason = reason }
    result.refused[#result.refused + 1] = row
    if reason == "duplicate" then duplicates = duplicates + 1 else store.refused[#store.refused + 1] = row end
  end
  local function finish()
    pruneTransfers(store, send.at)
    result.status = #result.lots > 0 and "parked"
      or (duplicates > 0 and duplicates == #result.refused and "duplicate") or "nothing"
    return result
  end

  local forever = send.forever == true
  if GC.Game and GC.Game.IsAddressee and GC.Game.IsAddressee(send.to, send.from, send.from, forever) then
    for _, a in ipairs(send.attachments) do
      if type(a) == "table" then refuse(a.itemID, a.positionKey, a.count, "self") end
    end
    return finish()
  end

  local context = { char = send.from, region = send.region }
  local byItem = {}
  for _, batch in ipairs(GC.Acquisitions.GetActive(context)) do
    byItem[batch.itemID] = byItem[batch.itemID] or {}
    local lots = byItem[batch.itemID]
    lots[#lots + 1] = batch
  end

  -- What each attachment moves under: its own key, or the item's only one. Stacks of one key add up.
  local wanted, order = {}, {}
  for _, a in ipairs(send.attachments) do
    if type(a) ~= "table" or not isPositiveInteger(a.itemID) or not isPositiveInteger(a.count)
        or not isStringOrNil(a.itemName) or (a.positionKey ~= nil and not positionKeyMatchesItem(a.positionKey, a.itemID)) then
      refuse(type(a) == "table" and a.itemID or nil, type(a) == "table" and a.positionKey or nil,
        type(a) == "table" and a.count or nil, "invalid_attachment")
    else
      local key, why = a.positionKey, nil
      if key == nil then key, why = onlyKey(byItem[a.itemID] or {}, a.itemID) end
      if not key then
        refuse(a.itemID, nil, a.count, why)
      else
        local w = wanted[key]
        if not w then
          w = { itemID = a.itemID, positionKey = key, count = 0, itemName = a.itemName }
          wanted[key] = w
          order[#order + 1] = key
        end
        w.count = safeAdd(w.count, a.count)
        if not w.count then return { status = "invalid", lots = {}, refused = result.refused } end
      end
    end
  end
  table.sort(order)

  for _, key in ipairs(order) do
    local w = wanted[key]
    local commodity = key == GC.Acquisitions.PositionKey(w.itemID, nil, true)
    local sendKey = table.concat({ "send", send.region, send.from, ("%d"):format(send.at),
      ("%d"):format(send.seq), key }, "\1")
    if db.acquisitionConsumptionEvidence[sendKey] then
      refuse(w.itemID, key, w.count, "duplicate")
    else
      local eligible, ids, held = {}, {}, 0
      for _, batch in ipairs(byItem[w.itemID] or {}) do
        if batch.positionKey == key or (commodity and not isNonEmptyString(batch.positionKey)) then
          eligible[#eligible + 1] = batch
          ids[batch.id] = true
          held = safeAdd(held, batch.remainingQty) or held
        end
      end
      -- The item's listed units count against every key of it: the roster names no version, and a
      -- version's unit taken while it sits listed would leave its sale with nothing to draw on.
      local take = math.min(w.count, held - unitsOnAuction(w.itemID, context, send.at))
      if #eligible == 0 then
        refuse(w.itemID, key, w.count, "no_cost")
      elseif take <= 0 then
        refuse(w.itemID, key, w.count, "listed")
      else
        local plan = allocationFor(eligible, take)
        local consumed = plan and plan.coverage == "COMPLETE"
          and GC.Acquisitions.Consume(key, take, sendKey, send.at, context, plan, { ids = ids }) or nil
        if not consumed then
          refuse(w.itemID, key, w.count, "consume_failed")
        else
          for _, allocation in ipairs(consumed.allocations) do
            local batch = batchByID(allocation.batchID)
            local lot = { key = sendKey .. "\1" .. allocation.batchID, from = send.from, to = send.to,
              region = send.region, itemID = w.itemID, positionKey = key,
              itemName = batch and batch.itemName or w.itemName, qty = allocation.quantity,
              total = allocation.cost, acquiredAt = batch and batch.acquiredAt or send.at,
              source = batch and batch.source or allocation.source, at = send.at }
            store.lots[#store.lots + 1] = lot
            result.lots[#result.lots + 1] = lot
          end
        end
      end
    end
  end
  return finish()
end

--- Once a session, on the character `context` names ({ char, region, forever }): books the parked
--- lots addressed to it as batches of its own, at their cost and purchase date, so its SELL and its
--- sales know what the units cost. It reads this save's lots and `shared` (lots read from another
--- account's save, or nil); a lot in both is one lot. Addressed to it is GC.Game.IsAddressee, in
--- the lot's region and from another character, at most KEEP_SECONDS old by `now`. A lot claimed
--- leaves the store's lots and is marked claimed; one whose cost floors to 0 copper is marked and
--- books nothing. Returns { claimed = { { key, batchID, qty, total } }, refused = { { key, reason } } }.
function GC.Acquisitions.Claim(context, shared, now)
  local result = { claimed = {}, refused = {} }
  if not db or not validContext(context) or not isExactInteger(now) then return result end
  local store = transferStore(false)
  if db.acquisitionTransfers ~= nil and not store then return result end
  local forever = context.forever == true

  local offered, seen = {}, {}
  local function offer(lot)
    if validLot(lot) and not seen[lot.key] then
      seen[lot.key] = true
      offered[#offered + 1] = lot
    end
  end
  for _, lot in ipairs(store and store.lots or {}) do offer(lot) end
  for _, lot in ipairs(type(shared) == "table" and shared or {}) do offer(lot) end
  table.sort(offered, function(a, b)
    if a.at ~= b.at then return a.at < b.at end
    return a.key < b.key
  end)

  for _, lot in ipairs(offered) do
    local marked = store and store.claimed[lot.key] ~= nil
    if not marked and lot.region == context.region and lot.from ~= context.char
        and now - lot.at <= TRANSFERS.KEEP_SECONDS
        and GC.Game and GC.Game.IsAddressee and GC.Game.IsAddressee(lot.to, lot.from, context.char, forever) then
      store = store or transferStore(true)
      if not store then return result end
      local batch
      if lot.total > 0 then
        batch = GC.Acquisitions.Record({ source = lot.source, itemID = lot.itemID, positionKey = lot.positionKey,
          itemName = lot.itemName, quantity = lot.qty, total = lot.total, acquiredAt = lot.acquiredAt,
          evidenceKey = lot.key, transferKey = lot.key, character = context.char, region = context.region })
      end
      if lot.total > 0 and not batch then
        result.refused[#result.refused + 1] = { key = lot.key, reason = "record_refused" }
      else
        store.claimed[lot.key] = lot.at
        result.claimed[#result.claimed + 1] = { key = lot.key, batchID = batch and batch.id or nil,
          qty = lot.qty, total = lot.total }
      end
    end
  end

  if store then
    local kept = {}
    for _, lot in ipairs(store.lots) do
      if not (type(lot) == "table" and store.claimed[lot.key] ~= nil) then kept[#kept + 1] = lot end
    end
    store.lots = kept
    pruneTransfers(store, now)
  end
  return result
end

--- Converts the unscoped pre-acquisition flip queue without ever pruning or
-- deleting it. Ledger rows are separately durable evidence: repeated passes
-- may attach newly-arrived rows, but acquisitionVersion prevents a second flip
-- import on an upgraded SavedVariables file.
function GC.Acquisitions.MigrateLegacy(flips, ledger)
  if not db then return end

  local importingFlips = db.acquisitionVersion < 1
  if importingFlips then
    for _, flip in ipairs(flips or {}) do
      if type(flip) == "table" then
        GC.Acquisitions.Record({
          source = "goldcap", itemID = flip.itemID, quantity = flip.qty,
          total = flip.paidTotal, acquiredAt = flip.boughtAt,
          targetUnit = flip.targetUnit,
        })
      end
    end
  end

  -- One read of the store for the whole pass (activeWithEvidenceIn, repairAllocationsValid), kept
  -- while nothing is written: at a login every row is usually on its batch already.
  local cache = {}
  for _, entry in ipairs(ledger or {}) do
    if validBuyEntry(entry) and entry.source == "goldcap_sniper" then
      local matched = activeWithEvidenceIn(cache, entry.key)
      if not matched then
        matched = oldestCompatible(db.acquisitions, function(batch)
          return batch.source == "goldcap" and not batch.sniperEvidenceKey
            and compatible(batch, entry) and batch.acquiredAt == entry.at
        end)
        if matched then
          wrote()
          matched.evidenceKeys[entry.key] = true
          matched.sniperEvidenceKey = entry.key
          matched.character = matched.character or entry.char
          matched.region = matched.region or entry.region
        else
          matched = GC.Acquisitions.Record({
            source = "goldcap", itemID = entry.itemID, itemName = entry.itemName,
            quantity = entry.qty, total = entry.total, acquiredAt = entry.at,
            evidenceKey = entry.key, character = entry.char, region = entry.region,
          })
          if matched then
            wrote()
            matched.sniperEvidenceKey = entry.key
          end
        end
      end
    elseif validBuyEntry(entry) and entry.source == "mail" then
      GC.Acquisitions.ReconcileBuy(entry, { cache = cache })
    end
  end
  if importingFlips then db.acquisitionVersion = 1 end
end

-- How old a finished batch is at least before Prune may drop it, whatever else it says.
local PRUNE_AFTER = 2 * 86400

--- Drops what nothing can ask about any more, once a login after the repairs (Core/Init.lua): a
--- player who buys a thousand items a night added as many batches a night for good, and every login,
--- every mail and every SELL render walked them all.
---   * A batch with nothing left (sold, used or written off), two days old, none of whose keys a
---     ledger row or a mail still in the inbox (`mailOccurrences`, after GC.Ledger.PruneOccurrences)
---     carries: the bought key, or a sale's, which the Sold tab's sources read (SourcesIndex). A
---     ledger row it left behind would book it again at the next login (MigrateLegacy). Kept: the
---     newest finished batch of each version a character bought, which tells the version of what it
---     buys elsewhere (GetIdentityEvidence), and every batch of a repair or a transfer.
---   * The write-off keys ("retired", "gone") only the dropped batches carried.
---   * A sale's realized row no ledger row has the key of: the Sold tab joins them on it and shows
---     no other. A merchant sale's (`vendor_sale`) has no ledger row and stays.
--- Returns the batches and the realized rows dropped.
function GC.Acquisitions.Prune(ledger, now)
  if not db or type(ledger) ~= "table" or not isExactInteger(now)
      or not validAcquisitionStoreShape(db.acquisitions) then
    return 0, 0
  end
  local held = {}
  for _, entry in ipairs(ledger) do
    if type(entry) == "table" and type(entry.key) == "string" then held[entry.key] = true end
  end
  for _, occurrence in ipairs(type(db.mailOccurrences) == "table" and db.mailOccurrences or {}) do
    if type(occurrence) == "table" and occurrence.present ~= false and type(occurrence.key) == "string" then
      held[occurrence.key] = true
    end
  end
  local function asked(batch)
    if held[batch.mailEvidenceKey] or held[batch.sniperEvidenceKey] then return true end
    for _, keys in ipairs({ batch.evidenceKeys, batch.consumedEvidenceKeys }) do
      for key, present in pairs(type(keys) == "table" and keys or {}) do
        if present and held[key] then return true end
      end
    end
    return false
  end
  -- The newest finished batch of each character's version.
  local exemplar = {}
  for _, batch in ipairs(db.acquisitions) do
    if type(batch.positionKey) == "string" and batch.remainingQty == 0 then
      local k = tostring(batch.region) .. "\1" .. tostring(batch.character) .. "\1" .. batch.positionKey
      local seen = exemplar[k]
      if not seen or lessByFIFO(seen, batch) then exemplar[k] = batch end
    end
  end
  local kept, dropped, droppedKeys = {}, 0, {}
  for _, batch in ipairs(db.acquisitions) do
    local finished = batch.remainingQty == 0 and isExactInteger(batch.acquiredAt)
      and now - batch.acquiredAt >= PRUNE_AFTER
    local protected = batch.repairedPendingID ~= nil or batch.repairEvidenceKey ~= nil
      or batch.transferKey ~= nil or batch.siteLot == true
    local isExemplar = type(batch.positionKey) == "string"
      and exemplar[tostring(batch.region) .. "\1" .. tostring(batch.character) .. "\1" .. batch.positionKey] == batch
    if finished and not protected and not isExemplar and not asked(batch) then
      dropped = dropped + 1
      for key, present in pairs(type(batch.consumedEvidenceKeys) == "table" and batch.consumedEvidenceKeys or {}) do
        if present and isWriteOffKey(key) then
          droppedKeys[key] = true
        end
      end
    else
      kept[#kept + 1] = batch
    end
  end
  local realizedDropped = 0
  if type(db.acquisitionRealized) == "table" then
    local rows = db.acquisitionRealized
    for index = 1, #rows do
      local row = rows[index]
      rows[index] = nil
      if type(row) == "table" and row.source ~= "vendor_sale" and type(row.evidenceKey) == "string"
          and not held[row.evidenceKey] then
        realizedDropped = realizedDropped + 1
      else
        rows[index - realizedDropped] = row
      end
    end
  end
  if dropped == 0 then return 0, realizedDropped end
  for _, batch in ipairs(kept) do
    for key in pairs(type(batch.consumedEvidenceKeys) == "table" and batch.consumedEvidenceKeys or {}) do
      droppedKeys[key] = nil
    end
  end
  wrote()
  local list = db.acquisitions
  for index = #list, 1, -1 do list[index] = nil end
  for index, batch in ipairs(kept) do list[index] = batch end
  for key in pairs(droppedKeys) do db.acquisitionConsumptionEvidence[key] = nil end
  return dropped, realizedDropped
end

-- One-shot repair for the 2026-08-17 phantom-buy incident. Incomplete inbox scans used to
-- Append a mail under a freshly-invented occurrence key without committing the occurrence, so
-- ONE purchase mail became several ledger buys and several phantom cost batches (see
-- Core/Ledger.lua's commitOccurrencePlan for the root fix). The phantoms have an exact shape:
-- an `auction_house` batch, untouched (nothing ever allocated from it), whose mail evidence
-- is a same-fingerprint twin of a mail already attached to a `goldcap` (sniper) batch of the
-- same item, quantity and total, minutes apart. Deletes the batch, its ledger entry and its
-- occurrence. Deliberately narrow: a legitimate identical non-sniper purchase inside the same
-- fifteen minutes would match this shape too, judged an acceptable trade against phantom cost
-- bases silently corrupting FIFO profit. Stamped once via db.mailDupRepairVersion.
function GC.Acquisitions.RepairDuplicateMailBuys()
  if not db or db.mailDupRepairVersion ~= nil then return 0 end
  db.mailDupRepairVersion = 1
  if type(db.acquisitions) ~= "table" then return 0 end
  local ledger = type(db.ledger) == "table" and db.ledger or {}
  local entryByKey = {}
  for _, entry in ipairs(ledger) do
    if type(entry) == "table" and entry.kind == "buy" and entry.source == "mail"
        and type(entry.key) == "string" then
      entryByKey[entry.key] = entry
    end
  end
  local anchors = {}
  for _, batch in ipairs(db.acquisitions) do
    if batch.source == "goldcap" and type(batch.mailEvidenceKey) == "string"
        and entryByKey[batch.mailEvidenceKey] then
      anchors[#anchors + 1] = batch
    end
  end
  local removedKeys, removed = {}, 0
  for _, anchor in ipairs(anchors) do
    local anchorEntry = entryByKey[anchor.mailEvidenceKey]
    for index = #db.acquisitions, 1, -1 do
      local batch = db.acquisitions[index]
      if batch ~= anchor and batch.source == "auction_house"
          and type(batch.mailEvidenceKey) == "string"
          and batch.mailEvidenceKey ~= anchor.mailEvidenceKey
          and not removedKeys[batch.mailEvidenceKey]
          and batch.itemID == anchor.itemID
          and batch.originalQty == anchor.originalQty
          and batch.originalTotal == anchor.originalTotal
          and batch.remainingQty == batch.originalQty
          and math.abs((batch.acquiredAt or 0) - (anchor.acquiredAt or 0)) <= 900 then
        local twin = entryByKey[batch.mailEvidenceKey]
        if twin and anchorEntry and twin.itemName == anchorEntry.itemName
            and twin.qty == anchorEntry.qty and twin.total == anchorEntry.total
            and twin.char == anchorEntry.char and twin.region == anchorEntry.region then
          wrote()
          table.remove(db.acquisitions, index)
          removedKeys[batch.mailEvidenceKey] = true
          removed = removed + 1
        end
      end
    end
  end
  if removed == 0 then return 0 end
  for index = #ledger, 1, -1 do
    local entry = ledger[index]
    if type(entry) == "table" and removedKeys[entry.key] then table.remove(ledger, index) end
  end
  if type(db.mailOccurrences) == "table" then
    for index = #db.mailOccurrences, 1, -1 do
      if removedKeys[db.mailOccurrences[index].key] then table.remove(db.mailOccurrences, index) end
    end
  end
  return removed
end

-- One-shot repair for the 2026-08-19 double-scan incident. The same five sale
-- mails were read with expiries 30 minutes apart by two scans 3 seconds apart,
-- so each minted a second occurrence key and a duplicate ledger sale (root fix:
-- Core/Ledger.lua's BUCKET_MATCH_TOLERANCE). The duplicate's shape: settled
-- mail sales identical in every value field, struck within a minute of each
-- other -- while two REAL stacks collected in one scan share one clock and
-- differ by exactly zero. The EARLIER row survives, matching the side the
-- server's own read-time collapse keeps, so the local and goldcap.gg sections
-- of the Sold tab tell one story. Stamped once via db.mailSaleRescanRepairVersion.
function GC.Acquisitions.RepairRescannedMailSales()
  if not db or db.mailSaleRescanRepairVersion ~= nil then return 0 end
  db.mailSaleRescanRepairVersion = 1
  local ledger = type(db.ledger) == "table" and db.ledger or {}
  local groups = {}
  for _, entry in ipairs(ledger) do
    if type(entry) == "table" and entry.kind == "sale" and entry.source == "mail"
        and entry.pending == false and type(entry.itemName) == "string"
        and type(entry.at) == "number" and type(entry.key) == "string" then
      local identity = table.concat({ tostring(entry.char), tostring(entry.region),
        entry.itemName, tostring(entry.qty), tostring(entry.total), tostring(entry.cut or 0) }, "\1")
      groups[identity] = groups[identity] or {}
      groups[identity][#groups[identity] + 1] = entry
    end
  end
  local removedKeys, removed = {}, 0
  for _, group in pairs(groups) do
    table.sort(group, function(left, right) return left.at < right.at end)
    local anchorAt
    for _, entry in ipairs(group) do
      if anchorAt and entry.at - anchorAt > 0 and entry.at - anchorAt <= 60 then
        removedKeys[entry.key] = true
        removed = removed + 1
      else
        anchorAt = entry.at
      end
    end
  end
  if removed == 0 then return 0 end
  for index = #ledger, 1, -1 do
    local entry = ledger[index]
    if type(entry) == "table" and removedKeys[entry.key] then table.remove(ledger, index) end
  end
  if type(db.mailOccurrences) == "table" then
    for index = #db.mailOccurrences, 1, -1 do
      if removedKeys[db.mailOccurrences[index].key] then table.remove(db.mailOccurrences, index) end
    end
  end
  return removed
end

-- One-shot repair for the sales the mailbox recorded without their item (root fix: Core/Ledger.lua's
-- ScanInbox, which now names it through SaleItemID). Every sale row before it had none, and WoW:
-- Forever's suffixed gear, whose mail names it otherwise than its listing does, went without an
-- icon in SOLD and without its purchase: three pieces on the owner's save, 2026-11-25. Each paid
-- sale row without an id that SaleItemID can name takes it, and one whose stock was never drawn
-- down is offered to ReconcileSale again, as a sale the mailbox has just read would be. Stamped
-- once via db.saleItemRepairVersion; returns how many rows it named and how many of those it
-- matched to their stock.
function GC.Acquisitions.RepairSaleItemIDs()
  if not db or db.saleItemRepairVersion ~= nil then return 0, 0 end
  db.saleItemRepairVersion = 1
  local ledger = type(db.ledger) == "table" and db.ledger or {}
  local rows, cache = {}, {}
  for _, entry in ipairs(ledger) do
    if type(entry) == "table" and entry.kind == "sale" and entry.source == "mail" and entry.itemID == nil
        and entry.pending == false then
      local itemID = GC.Acquisitions.SaleItemID(entry, ledger, cache)
      if itemID then rows[#rows + 1] = { entry = entry, itemID = itemID } end
    end
  end
  local matched = 0
  for _, row in ipairs(rows) do
    row.entry.itemID = row.itemID
    local result = GC.Acquisitions.ReconcileSale(row.entry, { boughtBy = row.entry.at })
    if type(result) == "table" and result.status == "applied" then matched = matched + 1 end
  end
  return #rows, matched
end

-- One-shot repair for the 2026-11-16 foreign-attachment read (root fix: Core/Ledger.lua's
-- readInboxMail, which now reads only an attachment the client says is there and drops an id
-- whose attachment names another item). A buyer invoice was filed under another item's id, so
-- its cost became a batch of that item: 30 fish bought for 480c stood in the Sell tab as 30
-- crates at 16c. The shape is exact only for a commodity, which has one name per id (gear shares
-- an id across its suffixes): a mail buy whose invoice names an item the player's own records
-- never call that id -- a post or an owned lot of it, or a purchase GoldCap made itself.
-- The row stays in the ledger, since the gold was really spent, but loses its id: the state a
-- buy mail with an unreadable attachment is already kept in, which no later pass files again.
-- Its batch goes whole when nothing was sold from it; otherwise only what is left goes, and the
-- sales already booked keep the cost they were booked at. Stamped once via
-- db.mailAttachmentRepairVersion; returns how many ledger rows it repaired.
local FOREIGN_MAIL_REPAIR_LIMIT = 3

function GC.Acquisitions.RepairForeignMailAttachments()
  if not db or db.mailAttachmentRepairVersion ~= nil then return 0 end
  db.mailAttachmentRepairVersion = 1
  local ledger = type(db.ledger) == "table" and db.ledger or {}
  local names = {}
  local function know(itemID, positionKey, itemName)
    if isPositiveInteger(itemID) and isNonEmptyString(itemName)
        and positionKey == GC.Acquisitions.PositionKey(itemID, nil, true) then
      names[itemID] = names[itemID] or {}
      names[itemID][itemName] = true
    end
  end
  for _, activity in pairs(type(db.acquisitionActivity) == "table" and db.acquisitionActivity or {}) do
    if type(activity) == "table" then know(activity.itemID, activity.positionKey, activity.itemName) end
  end
  for _, batch in ipairs(db.acquisitions or {}) do
    if type(batch) == "table" and (batch.source == "goldcap" or batch.source == "goldcap_buy") then
      know(batch.itemID, batch.positionKey, batch.itemName)
    end
  end
  local rows = {}
  for _, entry in ipairs(ledger) do
    if type(entry) == "table" and entry.kind == "buy" and entry.source == "mail"
        and isNonEmptyString(entry.key) and isPositiveInteger(entry.itemID)
        and isNonEmptyString(entry.itemName) and names[entry.itemID]
        and not names[entry.itemID][entry.itemName] then
      rows[#rows + 1] = entry
    end
  end
  -- The misread is one mail in many. Many commodities bought by mail under other names than the
  -- player's own records give them is a client whose language changed since those records were
  -- made, and then nothing is cut.
  if #rows == 0 or #rows > FOREIGN_MAIL_REPAIR_LIMIT then return 0 end
  local foreign = {}
  for _, entry in ipairs(rows) do
    foreign[entry.key] = true
    entry.itemID = nil
  end
  for index = #db.acquisitions, 1, -1 do
    local batch = db.acquisitions[index]
    if type(batch) == "table" and batch.source == "auction_house"
        and type(batch.mailEvidenceKey) == "string" and foreign[batch.mailEvidenceKey] then
      wrote()
      if batch.remainingQty == batch.originalQty
          and next(type(batch.consumedEvidenceKeys) == "table" and batch.consumedEvidenceKeys or {}) == nil then
        table.remove(db.acquisitions, index)
      else
        batch.remainingQty, batch.remainingTotal = 0, 0
      end
    end
  end
  return #rows
end

local function copyMailEvidence(entry)
  return { key = entry.key, kind = entry.kind, source = entry.source, itemID = entry.itemID,
    itemName = entry.itemName, qty = entry.qty, total = entry.total, at = entry.at,
    char = entry.char, region = entry.region }
end

sameMailEvidence = function(stored, entry)
  return stored and stored.key == entry.key and stored.kind == entry.kind
    and stored.source == entry.source and stored.itemID == entry.itemID
    and stored.itemName == entry.itemName and stored.qty == entry.qty
    and stored.total == entry.total and stored.at == entry.at
    and stored.char == entry.char and stored.region == entry.region
end

-- Reconciles mail against the durable identity created by RepairPendingManual.
-- The entire group is validated before Record() or table.remove(), so corrupt
-- state can never fall through to the generic full-mail batch path.
local function reconcileRepairGroup(state, entry)
  local group = state.group
  if state.mailEvidence then
    if not sameMailEvidence(state.mailEvidence, entry) then return nil, false end
    return batchByID(group.mailBatchID), false
  end

  if state.remainingQty == 0 then
    if group.repairedTotal ~= entry.total then return nil, false end
    if activeWithEvidence(entry.key) or pendingWithEvidence(entry.key) then return nil, false end
    local batch = batchByID(group.repairs[1].batchID)
    if not batch then return nil, false end
    attachMailEvidence(batch, entry)
    group.mailEvidenceKeys[entry.key] = true
    group.mailEvidence[entry.key] = copyMailEvidence(entry)
    group.mailBatchID = batch.id
    return batch, false
  end

  local residualQty = state.remainingQty
  local repairedAndResidual = safeAdd(group.repairedQty, residualQty)
  local residualTotal = entry.total - group.repairedTotal
  if repairedAndResidual ~= entry.qty or residualTotal <= 0 or not isPositiveInteger(residualTotal)
      or not state.pending or not state.pendingIndex then
    return nil, false
  end
  for key, present in pairs(group.completionEvidenceKeys) do
    if present and activeWithEvidence(key) then return nil, false end
  end
  if pendingWithEvidence(entry.key) then return nil, false end

  local residual, isNew = GC.Acquisitions.Record({ source = "auction_house", itemID = group.itemID,
    positionKey = group.positionKey, itemName = entry.itemName or group.itemName,
    quantity = residualQty, total = residualTotal, acquiredAt = group.completedAt,
    evidenceKey = entry.key, character = group.character, region = group.region })
  if not residual or not isNew then return nil, false end

  wrote()
  residual.promotedPendingID = group.pendingID
  for key, present in pairs(group.completionEvidenceKeys) do
    if present then residual.evidenceKeys[key] = true end
  end
  residual.mailEvidenceKey = entry.key
  group.mailEvidenceKeys[entry.key] = true
  group.mailEvidence[entry.key] = copyMailEvidence(entry)
  group.mailBatchID = residual.id
  table.remove(db.acquisitionPending, state.pendingIndex)
  return residual, true
end

--- Reconciles one stored buyer-mail ledger row. Mail evidence is one-to-one:
-- a key already present wins before any compatibility search, and a compatible
-- batch may only receive its first mail key. `opts.cache` is a table kept by a caller offering many
-- buyer mails in one go (the mailbox scan), as for ReconcileSale.
function GC.Acquisitions.ReconcileBuy(entry, opts)
  if not db or not validBuyEntry(entry) or entry.source ~= "mail" then return nil, false end
  if not isNonEmptyString(entry.char) or not isNonEmptyString(entry.region) then return nil, false end
  local cache = type(opts) == "table" and type(opts.cache) == "table" and opts.cache or nil
  if not repairAllocationsValid(cache) then return nil, false end
  local groupMail, groupMailState = repairGroupMailForEntry(entry)
  if groupMailState == "BLOCKED" then return nil, false end
  if groupMailState == "EXACT" then return reconcileRepairGroup(groupMail, entry) end
  if repairGroupOwnsEvidence(entry.key) then return nil, false end
  local hasItemID = isPositiveInteger(entry.itemID)
  -- A buyer invoice without its attachment item ID cannot authoritatively
  -- select an acquisition position. Keep the immutable ledger row visible for
  -- repair; exact name-only matches are still guesses and must not mutate cost.
  if not hasItemID then return nil, false end
  local repairGroup, repairGroupState = repairGroupForMail(entry, cache)
  if repairGroupState == "BLOCKED" then return nil, false end
  if repairGroupState == "EXACT" then return reconcileRepairGroup(repairGroup, entry) end
  local existing = activeWithEvidenceIn(cache, entry.key)
  if existing then
    if not existing.itemName then
      wrote()
      existing.itemName = entry.itemName
    end
    return existing, false
  end
  local resolved, resolvedIndex = pendingWithEvidence(entry.key)
  -- A batch claimed from a parked lot (Claim) is no purchase of this character's waiting for its
  -- mail: a purchase of the same item, quantity and total gets a batch of its own.
  local function activeMatch(batch)
    if batch.mailEvidenceKey or batch.repairedPendingID ~= nil or batch.repairEvidenceKey ~= nil
        or batch.transferKey ~= nil
        or not isPositiveInteger(batch.remainingQty)
        or not isExactInteger(batch.remainingTotal) then return false end
    return compatible(batch, entry)
  end
  local function pendingMatch(pending)
    if pending.mailEvidenceKey and pending.mailEvidenceKey ~= entry.key then return false end
    return compatiblePending(pending, entry)
  end


  local function promote(pending, pendingIndex)
    if not pending or not pendingIndex or not pendingMatch(pending) then return nil, false end
    for key, present in pairs(type(pending.evidenceKeys) == "table" and pending.evidenceKeys or {}) do
      if present and activeWithEvidence(key) then return nil, false end
    end
    if pending.mailEvidenceKey and pending.mailEvidenceKey ~= entry.key
        and activeWithEvidence(pending.mailEvidenceKey) then return nil, false end

    local wasLinked = (pending.evidenceKeys and pending.evidenceKeys[entry.key])
      or pending.mailEvidenceKey == entry.key
    local batch, isNew = GC.Acquisitions.Record({
      source = "auction_house", itemID = entry.itemID, positionKey = pending.positionKey,
      itemName = entry.itemName or pending.itemName, quantity = entry.qty, total = entry.total,
      acquiredAt = pending.completedAt, evidenceKey = entry.key,
      character = pending.character or entry.char, region = pending.region or entry.region,
    })
    if not batch or not isNew then return nil, false end
    wrote()
    if not wasLinked then
      -- Record could not discover this pending through the new mail key. Only
      -- now that the exact batch exists do we merge its attempt evidence and
      -- retire the pending row, preserving atomic failure semantics.
      for key, present in pairs(type(pending.evidenceKeys) == "table" and pending.evidenceKeys or {}) do
        if present then batch.evidenceKeys[key] = true end
      end
      if pending.mailEvidenceKey then batch.evidenceKeys[pending.mailEvidenceKey] = true end
      batch.positionKey = batch.positionKey or pending.positionKey
      batch.itemName = batch.itemName or pending.itemName
      batch.character = batch.character or pending.character
      batch.region = batch.region or pending.region
      batch.promotedPendingID = pending.id
      table.remove(db.acquisitionPending, pendingIndex)
    end
    batch.evidenceKeys[entry.key] = true
    batch.mailEvidenceKey = entry.key
    batch.itemName = batch.itemName or entry.itemName
    return batch, true
  end

  if resolved then return promote(resolved, resolvedIndex) end

  local batch = oldestCompatible(db.acquisitions, activeMatch)
  if batch then return attachMailEvidence(batch, entry), true end

  local pending = oldestCompatible(db.acquisitionPending, pendingMatch)
  if pending then
    for index, candidate in ipairs(db.acquisitionPending) do
      if candidate == pending then return promote(pending, index) end
    end
  end

  batch = GC.Acquisitions.Record({
    source = "auction_house", itemID = entry.itemID, itemName = entry.itemName,
    quantity = entry.qty, total = entry.total, acquiredAt = entry.at,
    evidenceKey = entry.key, character = entry.char, region = entry.region,
  })
  if batch then
    wrote()
    batch.mailEvidenceKey = entry.key
  end
  return batch, batch ~= nil
end

function GC.Acquisitions.GetAll()
  return (db and db.acquisitions) or {}
end

-- The same, for every character of this account in the context's region: what a craft may draw on
-- when the crafting character has no purchase of its own for a reagent (a warband bank, a mail or
-- a trade moved the mats). Callers take their own character's batches first.
function GC.Acquisitions.GetActiveAccount(context)
  if not db or not validContext(context) then return {} end
  local active = {}
  for _, batch in ipairs(db.acquisitions) do
    if batch.region == context.region and type(batch.character) == "string"
        and isPositiveInteger(batch.remainingQty) and isExactInteger(batch.remainingTotal) then
      active[#active + 1] = batch
    end
  end
  return sortedBatches(active)
end

function GC.Acquisitions.GetActive(context)
  if not db or not validContext(context) then return {} end
  local active = {}
  for _, batch in ipairs(db.acquisitions) do
    if batch.character == context.char and batch.region == context.region
        and isPositiveInteger(batch.remainingQty) and isExactInteger(batch.remainingTotal) then
      active[#active + 1] = batch
    end
  end
  return sortedBatches(active)
end

-- Every batch in scope that ever carried a position key, INCLUDING ones sold down to nothing.
--
-- GetActive above answers "what do I still hold", and it is right to drop a spent batch. But
-- SellPositions also needs the answer to a different question -- what IS this item on the
-- auction house -- and it was reading that off GetActive's output too. So when an item's last
-- keyed batch sold out, its identity evidence vanished with the stock, and every remaining
-- keyless batch became its own REPAIR_IDENTITY row: fourteen rows for one herb. Only the
-- key and the item matter here, so that is all this returns.
function GC.Acquisitions.GetIdentityEvidence(context)
  if not db or not validContext(context) then return {} end
  local evidence = {}
  for _, batch in ipairs(db.acquisitions) do
    if batch.character == context.char and batch.region == context.region
        and isPositiveInteger(batch.itemID)
        and type(batch.positionKey) == "string" and batch.positionKey ~= "" then
      evidence[#evidence + 1] = { itemID = batch.itemID, positionKey = batch.positionKey }
    end
  end
  return evidence
end

function GC.Acquisitions.GetPending(context)
  if not db then return {} end
  if not context then return db.acquisitionPending end
  if not validContext(context) then return {} end
  local pending = {}
  for _, row in ipairs(db.acquisitionPending) do
    if row.character == context.char and row.region == context.region then pending[#pending + 1] = row end
  end
  return pending
end

function GC.Acquisitions.GetActivities(context)
  if not db or type(db.acquisitionActivity) ~= "table" then return {} end
  local activities = {}
  for scopeKey, activity in pairs(db.acquisitionActivity) do
    if validStoredActivity(scopeKey, activity) and (not context or (validContext(context)
        and activity.character == context.char and activity.region == context.region)) then
      activities[#activities + 1] = activity
    end
  end
  table.sort(activities, function(left, right) return (left.scopeKey or "") < (right.scopeKey or "") end)
  return activities
end

function GC.Acquisitions.GetRealized(context)
  if not db then return {} end
  local realized = {}
  for _, row in pairs(db.acquisitionRealized) do
    if not context or (row.character == context.char and row.region == context.region) then
      realized[#realized + 1] = row
    end
  end
  table.sort(realized, function(left, right) return (left.at or 0) < (right.at or 0) end)
  return realized
end

--- Where the stock a sale drew on came from: the distinct `source` of every batch that sale's
--- evidence key consumed (Consume stamps the key into `consumedEvidenceKeys`), in batch order.
--- An exact join on the key, like the realized row it sits beside -- never a match by name. The
--- Sold tab names these in a sale's tooltip ("You paid · Sniper"). Empty when no batch
--- carries the key, which includes a batch since removed.
--- evidence key -> the sources of the batches that sale consumed, once each, in batch order: every
-- sale's answer from ONE pass over the store. A caller with many sales (the Sold tab's render)
-- reads this once instead of calling SourcesOf for each.
function GC.Acquisitions.SourcesIndex()
  local index = {}
  if not db then return index end
  for _, batch in ipairs(db.acquisitions) do
    local keys = batch.consumedEvidenceKeys
    if type(keys) == "table" and type(batch.source) == "string" then
      for key, consumed in pairs(keys) do
        if consumed == true and type(key) == "string" and key ~= "" then
          local entry = index[key]
          if not entry then entry = { list = {}, seen = {} }; index[key] = entry end
          if not entry.seen[batch.source] then
            entry.seen[batch.source] = true
            entry.list[#entry.list + 1] = batch.source
          end
        end
      end
    end
  end
  for key, entry in pairs(index) do index[key] = entry.list end
  return index
end

function GC.Acquisitions.SourcesOf(evidenceKey)
  if type(evidenceKey) ~= "string" or evidenceKey == "" then return {} end
  return GC.Acquisitions.SourcesIndex()[evidenceKey] or {}
end

function GC.Acquisitions.Allocate(batches, quantity)
  return allocationFor(batches, quantity)
end

function GC.Acquisitions.AllocateRange(batches, skippedQty, quantity)
  if not isExactInteger(skippedQty) or not isPositiveInteger(quantity) then return nil end
  local throughQuantity = safeAdd(skippedQty, quantity)
  if not throughQuantity then return nil end
  local through = allocationFor(batches, throughQuantity)
  local skipped = skippedQty == 0 and {
    allocations = {}, knownQty = 0, knownCost = 0,
  } or allocationFor(batches, skippedQty)
  if not through or not skipped then return nil end

  local before = {}
  for _, allocation in ipairs(skipped.allocations) do before[allocation.batchID] = allocation end
  local knownQty = through.knownQty - skipped.knownQty
  local knownCost = through.knownCost - skipped.knownCost
  if not isExactInteger(knownQty) or not isExactInteger(knownCost) then return nil end
  local result = {
    allocations = {}, knownQty = knownQty,
    knownCost = knownCost,
    requestedQty = quantity, coverage = "MISSING",
  }
  for _, allocation in ipairs(through.allocations) do
    local prior = before[allocation.batchID]
    local priorQty, priorCost = prior and prior.quantity or 0, prior and prior.cost or 0
    if allocation.quantity > priorQty then
      result.allocations[#result.allocations + 1] = {
        batchID = allocation.batchID,
        quantity = allocation.quantity - priorQty,
        cost = allocation.cost - priorCost,
        source = allocation.source,
      }
    end
  end
  if result.knownQty == quantity then
    result.coverage = "COMPLETE"
  elseif result.knownQty > 0 then
    result.coverage = "PARTIAL"
  end
  return result
end

-- `opts` is optional: `ids` ({ [batchID] = true }) names the batches the plan draws on, in place
-- of a position key (a craft's reagent whose lots are not all keyed yet); `crossChar` lets those
-- batches belong to any character of the account in this region, not only the context's own.
function GC.Acquisitions.Consume(positionKey, quantity, evidenceKey, at, context, prevalidatedPlan, opts)
  local ids = type(opts) == "table" and type(opts.ids) == "table" and opts.ids or nil
  if not db or (type(positionKey) ~= "string" and not (ids and prevalidatedPlan))
      or not isPositiveInteger(quantity)
      or type(evidenceKey) ~= "string" or evidenceKey == "" or not isExactInteger(at)
      or not validContext(context) or db.acquisitionConsumptionEvidence[evidenceKey] then
    return nil
  end
  local eligible, byID = {}, {}
  -- `opts.pool`: the batches to draw on, already GetActive's, with `ids` (WriteOff above).
  local pool = (ids and type(opts.pool) == "table") and opts.pool
    or (type(opts) == "table" and opts.crossChar) and GC.Acquisitions.GetActiveAccount(context)
    or GC.Acquisitions.GetActive(context)
  for _, batch in ipairs(pool) do
    if (ids and ids[batch.id]) or (not ids and batch.positionKey == positionKey) then
      eligible[#eligible + 1] = batch
      byID[batch.id] = batch
      if batch.consumedEvidenceKeys and batch.consumedEvidenceKeys[evidenceKey] then return nil end
    end
  end
  local plan = prevalidatedPlan or allocationFor(eligible, quantity)
  if not plan or plan.coverage ~= "COMPLETE" then return nil end

  local plannedQty, plannedCost, usedBatchIDs = 0, 0, {}
  local updates = {}
  for _, allocation in ipairs(plan.allocations) do
    local batch = byID[allocation.batchID]
    if usedBatchIDs[allocation.batchID] or not isPositiveInteger(allocation.quantity)
        or not isExactInteger(allocation.cost) then return nil end
    usedBatchIDs[allocation.batchID] = true
    local state = batch and copyBatchState(batch) or nil
    local taken = state and takeCost(state, allocation.quantity) or nil
    if taken ~= allocation.cost then return nil end
    plannedQty = safeAdd(plannedQty, allocation.quantity)
    plannedCost = safeAdd(plannedCost, allocation.cost)
    if not plannedQty or not plannedCost then return nil end
    updates[#updates + 1] = { batch = batch, state = state }
  end
  if plannedQty ~= quantity or plannedCost ~= plan.knownCost then return nil end
  wrote()
  for _, update in ipairs(updates) do
    update.batch.remainingQty = update.state.remainingQty
    update.batch.remainingTotal = update.state.remainingTotal
    update.batch.consumedEvidenceKeys[evidenceKey] = true
  end
  db.acquisitionConsumptionEvidence[evidenceKey] = true
  return {
    evidenceKey = evidenceKey,
    scopeKey = positionKey and GC.Acquisitions.ScopeKey(positionKey, context) or nil,
    quantity = quantity,
    cost = plannedCost,
    at = at,
    allocations = plan.allocations,
  }
end

-- What the player still has money tied up in for this item, per unit. Sums the FIFO
-- batches that have stock left (remainingQty > 0) rather than every batch ever recorded:
-- cost already recovered by a sale is not what "you paid" means on a tooltip. Returns nil
-- when nothing is held, which the tooltip renders as no line at all.
--
-- Scoped to the character and region the player is on, through GetActive, like every other
-- reader of this store. It used to match on itemID alone, so the number on the tooltip was
-- averaged across every character on the account and both regions -- stock this character
-- cannot see, at prices this realm never charged. `positionKey` narrows it further to one
-- variant when the caller knows which one it means; omitted, it keeps the old whole-item
-- answer (UI/Tooltip.lua asks that way).
function GC.Acquisitions.UnitCostFor(itemID, positionKey)
  if not db then return nil end
  local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
  local qty, total = 0, 0
  for _, batch in ipairs(GC.Acquisitions.GetActive(context)) do
    if batch.itemID == itemID and (positionKey == nil or batch.positionKey == positionKey) then
      qty = qty + batch.remainingQty
      total = total + batch.remainingTotal
    end
  end
  if qty <= 0 then return nil end
  return math.floor(total / qty)
end

