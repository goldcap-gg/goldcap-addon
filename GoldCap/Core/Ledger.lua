local _, GC = ...

GC.Ledger = {}

local db
local MAX_EXACT = 9007199254740991

-- Roughly a year of active goldmaking at a few dozen mails a day, and far below
-- the size at which SavedVariables writes start costing a noticeable logout
-- pause. The ledger is never pruned by AGE -- unlike db.flips, which is a
-- resale to-do list -- because a profit history whose old rows silently vanish
-- is worse than no history at all.
GC.Ledger.MAX_ENTRIES = 5000

-- Every money field an auction invoice reports, joined. Deliberately EXCLUDES
-- moneyDelay/etaHour/etaMin: those are exactly the fields that change when a
-- "Sale Pending" invoice matures into a paid one on the very same mail, and
-- keying on them would turn one sale into two rows -- the most common
-- accounting bug in this class of addon.
function GC.Ledger.EntryKey(fields)
  return table.concat({
    tostring(fields.sender or ""),
    tostring(fields.itemName or ""),
    tostring(fields.count or 0),
    tostring(fields.bid or 0),
    tostring(fields.buyout or 0),
    tostring(fields.deposit or 0),
    tostring(fields.consignment or 0),
    tostring(fields.expiresAt or 0),
  }, "\1")
end

function GC.Ledger.Init(database)
  db = database
  db.ledger = db.ledger or {}
  db.gold = db.gold or {}
  db.purse = type(db.purse) == "table" and db.purse or {}
  db.mailOccurrences = type(db.mailOccurrences) == "table" and db.mailOccurrences or {}
  db.mailOccurrenceSeq = type(db.mailOccurrenceSeq) == "number"
    and db.mailOccurrenceSeq == math.floor(db.mailOccurrenceSeq)
    and db.mailOccurrenceSeq >= 0 and db.mailOccurrenceSeq <= MAX_EXACT
    and db.mailOccurrenceSeq or 0
  db.mailOccurrenceGeneration = type(db.mailOccurrenceGeneration) == "number"
    and db.mailOccurrenceGeneration == math.floor(db.mailOccurrenceGeneration)
    and db.mailOccurrenceGeneration >= 0 and db.mailOccurrenceGeneration <= MAX_EXACT
    and db.mailOccurrenceGeneration or 0
  for _, occurrence in ipairs(db.mailOccurrences) do
    if type(occurrence.sequence) == "number" and occurrence.sequence == math.floor(occurrence.sequence)
        and occurrence.sequence >= 0 and occurrence.sequence <= MAX_EXACT
        and occurrence.sequence > db.mailOccurrenceSeq then
      db.mailOccurrenceSeq = occurrence.sequence
    end
    if type(occurrence.lastPresentGeneration) == "number"
        and occurrence.lastPresentGeneration == math.floor(occurrence.lastPresentGeneration)
        and occurrence.lastPresentGeneration >= 0 and occurrence.lastPresentGeneration <= MAX_EXACT
        and occurrence.lastPresentGeneration > db.mailOccurrenceGeneration then
      db.mailOccurrenceGeneration = occurrence.lastPresentGeneration
    end
    if type(occurrence.retiredGeneration) == "number"
        and occurrence.retiredGeneration == math.floor(occurrence.retiredGeneration)
        and occurrence.retiredGeneration >= 0 and occurrence.retiredGeneration <= MAX_EXACT
        and occurrence.retiredGeneration > db.mailOccurrenceGeneration then
      db.mailOccurrenceGeneration = occurrence.retiredGeneration
    end
  end
end

-- Task 9 Step 4b: counts ledger entries genuinely NEW this session (both RecordSniperBuy and
-- ScanInbox funnel through Append below, so incrementing there covers both without either
-- caller needing to know about the counter). Deliberately module-local, not persisted --
-- "this session" means "since the addon loaded", the same window SavedVariables stays
-- unflushed for (WoW only writes them to disk on /reload or logout), which is exactly the gap
-- the Sell tab's pending-sync hint exists to explain. A dedupe-skipped mailbox re-scan
-- (Append's repeat-key UPDATE branch) must NOT bump this -- it isn't a new fact reaching the
-- ledger, just the same invoice being re-read.
local sessionEventCount = 0

function GC.Ledger.SessionEventCount()
  return sessionEventCount
end

-- `byKey`, from ledgerKeys below, answers the same in one lookup.
local function indexOf(key, byKey)
  if byKey then return byKey[key] end
  local entries = db and db.ledger
  if not entries then return nil end
  for i = 1, #entries do
    if entries[i].key == key then return i end
  end
  return nil
end

-- The ledger's rows by key, the first row of each as indexOf finds it, for a mailbox pass that
-- looks up every mail in the inbox (planSnapshot, then append): read once, where indexOf walked the
-- whole ledger for each. Filled into `byKey` when given, so append can redo it in place.
local function ledgerKeys(byKey)
  byKey = byKey or {}
  for key in pairs(byKey) do byKey[key] = nil end
  local entries = db.ledger
  for i = #entries, 1, -1 do
    local key = entries[i].key
    if type(key) == "string" then byKey[key] = i end
  end
  return byKey
end

-- The character at the keyboard (GC.Game.CharacterKey: "Name-Realm", on WoW: Forever
-- "Name Surname-<server>"), the key every ledger row and gold reading carries. Nil under busted
-- and before the player exists.
local function playerChar()
  return GC.Game and GC.Game.CharacterKey and GC.Game.CharacterKey() or nil
end

-- The character's faction, only when it is one of the two: a Pandaren who has not chosen yet
-- answers "Neutral", and none is written. A client that cannot answer right now -- the player
-- being torn down for PLAYER_LOGOUT, whose forced gold reading is the last of the session --
-- gets the answer this session last had: a character cannot change faction without logging out.
local factionSeen
local function playerFaction()
  if type(UnitFactionGroup) ~= "function" then return factionSeen end
  local ok, faction = pcall(UnitFactionGroup, "player")
  if not ok or faction == nil then return factionSeen end
  factionSeen = (faction == "Alliance" or faction == "Horde") and faction or nil
  return factionSeen
end

local function compatibleKeyOwner(stored, entry)
  if type(stored) ~= "table" or type(entry) ~= "table" then return false end
  if stored.kind ~= nil and entry.kind ~= nil and stored.kind ~= entry.kind then return false end
  if stored.char ~= nil and entry.char ~= nil and stored.char ~= entry.char then return false end
  if stored.region ~= nil and entry.region ~= nil and stored.region ~= entry.region then return false end
  return true
end

-- Evicts one row to make space: the oldest ALREADY-UPLOADED row first, because
-- losing it costs nothing (the server has it), and only when there is no such
-- row does it fall back to the oldest row overall.
--
-- In a live client only the fallback ever runs: nothing marks rows uploaded
-- today. See MarkUploaded below for why, and for the one channel that could
-- change it.
local function evictOne(entries)
  local victim, victimAt
  for i = 1, #entries do
    if entries[i].uploaded and (victimAt == nil or (entries[i].at or 0) < victimAt) then
      victim, victimAt = i, entries[i].at or 0
    end
  end
  if not victim then
    for i = 1, #entries do
      if victimAt == nil or (entries[i].at or 0) < victimAt then
        victim, victimAt = i, entries[i].at or 0
      end
    end
  end
  if victim then table.remove(entries, victim) end
end

-- Returns entry, isNew. A repeat key UPDATES the stored row rather than
-- appending: the mailbox re-reports the same invoice on every
-- MAIL_INBOX_UPDATE until the player collects it, and a Sale Pending row
-- legitimately changes once, when the money lands. `byKey` (ledgerKeys), given by the mailbox
-- pass, is kept up to date with the row added and any row evicted.
local function append(entry, byKey)
  if not db or type(entry) ~= "table" or type(entry.key) ~= "string" or entry.key == "" then
    return entry, false, "invalid_entry"
  end
  local entries = db.ledger

  -- Every caller writes the character at the keyboard, so its faction is this one. A row for
  -- another character (none is written today) keeps whatever it carries: a faction is never
  -- guessed. On WoW: Forever the faction picks the auction house a trade was made on.
  if entry.faction == nil and type(entry.char) == "string" and entry.char == playerChar() then
    entry.faction = playerFaction()
  end

  local existing = indexOf(entry.key, byKey)
  if existing then
    local stored = entries[existing]
    if not compatibleKeyOwner(stored, entry) then return stored, false, "incompatible_key" end
    -- A seller invoice can be observed as pending before its proceeds land. A
    -- later complete snapshot must be allowed to promote it, but a stale or
    -- reordered pending observation must never turn a paid immutable fact back
    -- into a pending one. The inbox reconciler below normally avoids that
    -- pairing; this guard keeps the ledger monotonic if an old SavedVariables
    -- occurrence or a direct caller ever presents the unsafe update anyway.
    if stored.kind == "sale" and stored.pending == false and entry.pending == true then
      return stored, false
    end
    for k, v in pairs(entry) do stored[k] = v end
    -- The row's contents changed, so any prior upload is now out of date.
    stored.uploaded = nil
    return stored, false
  end

  entries[#entries + 1] = entry
  if byKey then byKey[entry.key] = #entries end
  sessionEventCount = sessionEventCount + 1
  local evicted = false
  while #entries > GC.Ledger.MAX_ENTRIES do
    evictOne(entries)
    evicted = true
  end
  if evicted and byKey then ledgerKeys(byKey) end
  return entry, true
end

function GC.Ledger.Append(entry)
  return append(entry)
end

function GC.Ledger.GetEntries()
  return (db and db.ledger) or {}
end

--- Marks rows the server has already accepted, so evictOne can drop those
-- first. Returns how many keys matched a stored row.
--
-- NOTHING CALLS THIS IN A LIVE CLIENT. That is not a loose wire: the companion
-- is the thing that knows what was uploaded, and it cannot write
-- SavedVariables -- WoW rewrites that file wholesale on logout and would
-- discard any outside edit -- so it tracks uploads in its own uploaded.json
-- (companion/src-tauri/src/upload.rs) and the flag here stays unset.
--
-- Kept rather than deleted along with evictOne's first branch, because the
-- channel that would feed it already exists and is already used the other way:
-- the companion writes GoldCap_AppData/AppData.lua for prices (Core/Data.lua),
-- and publishing its uploaded keys through the same file would let Init call
-- this on load. It also only pays off in the one case worth protecting -- the
-- ledger reaching MAX_ENTRIES while the companion has been away long enough
-- for the oldest rows to be ones the server has never seen.
function GC.Ledger.MarkUploaded(keys)
  if not db then return 0 end
  local marked = 0
  for _, key in ipairs(keys or {}) do
    local i = indexOf(key)
    if i then
      db.ledger[i].uploaded = true
      marked = marked + 1
    end
  end
  return marked
end

-- Expiry is bucketed to five minutes so two scans of the SAME mail, taken
-- minutes apart, land on the same key: daysLeft is a float counting down in
-- real time, so an unbucketed expiry drifts by seconds on every read.
local BUCKET_SECONDS = 300

local function expiryBucket(now, daysLeft)
  if type(now) ~= "number" or now ~= now or now == math.huge or now == -math.huge
      or now < 0 or now > MAX_EXACT
      or type(daysLeft) ~= "number" or daysLeft ~= daysLeft
      or daysLeft == math.huge or daysLeft == -math.huge or daysLeft < 0 then return nil end
  local expiresAt = now + daysLeft * 86400
  if expiresAt ~= expiresAt or expiresAt == math.huge or expiresAt > MAX_EXACT then return nil end
  return math.floor(expiresAt / BUCKET_SECONDS)
end
-- Core/MailStock.lua keys the attachments it has seen by the same bucket.
GC.Ledger.ExpiryBucket = expiryBucket
GC.Ledger.BUCKET_SECONDS = BUCKET_SECONDS

local function valueFingerprint(fields)
  local copy = {}
  for key, value in pairs(fields) do copy[key] = value end
  copy.expiresAt = 0
  return GC.Ledger.EntryKey(copy)
end

local function scopedMailIdentity(fields, context, invoiceClass)
  return table.concat({ tostring(context and context.region or ""),
    tostring(context and context.char or ""), invoiceClass, valueFingerprint(fields) }, "\1")
end

local function exactNonNegative(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
    and value == math.floor(value) and value >= 0 and value <= MAX_EXACT
end

local function occurrenceIsActive(occurrence)
  return type(occurrence) == "table" and occurrence.present ~= false
end

-- Two reads of the SAME mail can disagree about its expiry by far more than
-- the bucket width: on 2026-08-19 five sale mails read 30 minutes "younger"
-- between two scans 3 seconds apart (a placeholder daysLeft on a fresh
-- delivery), and the old ±1-bucket match re-keyed all five into duplicate
-- sales that doubled proceeds. 13 buckets (65 minutes) covers that jump plus
-- the hour a Sale Pending payout can shift the final mail's expiry. Distinct
-- identical mails never depended on this margin being tight: co-present
-- twins are split by the snapshot multiset (`used` in planSnapshot), and a
-- collected mail's occurrence is retired before its value-twin can arrive.
local BUCKET_MATCH_TOLERANCE = 13
-- Core/MailStock.lua matches the attachments it has seen within the same tolerance.
GC.Ledger.BUCKET_MATCH_TOLERANCE = BUCKET_MATCH_TOLERANCE

local function occurrenceMatches(occurrence, identity, bucket, invoiceClass, context)
  return occurrenceIsActive(occurrence) and occurrence.identity == identity
    and occurrence.invoiceClass == invoiceClass
    and occurrence.char == context.char and occurrence.region == context.region
    and exactNonNegative(occurrence.expiryBucket)
    and math.abs(occurrence.expiryBucket - bucket) <= BUCKET_MATCH_TOLERANCE
    and type(occurrence.key) == "string" and occurrence.key ~= ""
end

local function occurrenceSequence(occurrence)
  return exactNonNegative(occurrence and occurrence.sequence) and occurrence.sequence or 0
end

local function validOccurrence(occurrence)
  return type(occurrence) == "table" and type(occurrence.key) == "string" and occurrence.key ~= ""
    and type(occurrence.identity) == "string" and occurrence.identity ~= ""
    and (occurrence.invoiceClass == "buy" or occurrence.invoiceClass == "sale")
    and type(occurrence.char) == "string" and occurrence.char ~= ""
    and type(occurrence.region) == "string" and occurrence.region ~= ""
    and exactNonNegative(occurrence.expiryBucket) and exactNonNegative(occurrence.sequence)
    and (occurrence.present == nil or type(occurrence.present) == "boolean")
    and (occurrence.lastPresentGeneration == nil or exactNonNegative(occurrence.lastPresentGeneration))
    and (occurrence.retiredGeneration == nil or exactNonNegative(occurrence.retiredGeneration))
end

local function validOccurrenceStore()
  if type(db.mailOccurrences) ~= "table" then return false end
  local keys = {}
  for _, occurrence in ipairs(db.mailOccurrences) do
    if not validOccurrence(occurrence) or keys[occurrence.key] then return false end
    keys[occurrence.key] = true
  end
  return true
end

local function occurrenceKeySet()
  local keys = {}
  for _, occurrence in ipairs(db.mailOccurrences) do
    if type(occurrence.key) == "string" and occurrence.key ~= "" then keys[occurrence.key] = true end
  end
  return keys
end

local function storedForOccurrence(occurrence, byKey)
  local storedIndex = occurrence and indexOf(occurrence.key, byKey)
  return storedIndex and db.ledger[storedIndex] or nil
end

-- `byIdentity` holds the occurrences of each identity in store order (planSnapshot), the only ones
-- occurrenceMatches can take.
local function occurrenceCandidates(mail, context, used, byIdentity, byKey)
  local candidates = {}
  local probe = { kind = mail.invoiceClass, char = context.char, region = context.region }
  for _, occurrence in ipairs(byIdentity[mail.identity] or {}) do
    if not used[occurrence.key] and occurrenceMatches(occurrence, mail.identity, mail.bucket,
        mail.invoiceClass, context) then
      local stored = storedForOccurrence(occurrence, byKey)
      if not stored or compatibleKeyOwner(stored, probe) then
        candidates[#candidates + 1] = { occurrence = occurrence, stored = stored }
      end
    end
  end
  table.sort(candidates, function(left, right)
    return occurrenceSequence(left.occurrence) < occurrenceSequence(right.occurrence)
  end)
  return candidates
end

-- Pending and paid seller invoices have the same stable value fingerprint, but
-- not the same accounting state.  Select from the complete snapshot with the
-- state rules here rather than the transient scan order: paid prefers paid,
-- then promotes one pending; pending may reuse only a pending/unknown slot and
-- can never regress a paid one.
local function selectOccurrence(mail, context, used, byIdentity, byKey)
  local candidates = occurrenceCandidates(mail, context, used, byIdentity, byKey)
  if mail.invoiceClass ~= "sale" then return candidates[1] and candidates[1].occurrence or nil end

  local paid, pending, unknown
  for _, candidate in ipairs(candidates) do
    if candidate.stored and candidate.stored.pending == false then
      paid = paid or candidate.occurrence
    elseif candidate.stored and candidate.stored.pending == true then
      pending = pending or candidate.occurrence
    else
      unknown = unknown or candidate.occurrence
    end
  end
  if mail.entry.pending then return pending or unknown end
  return paid or pending or unknown
end

local function legacyOccurrenceKey(mail, context, used, occurrenceKeys)
  local legacyCandidates = {}
  for _, adjacent in ipairs({ mail.bucket, mail.bucket - 1, mail.bucket + 1 }) do
    local fields = {}
    for key, value in pairs(mail.fields) do fields[key] = value end
    fields.expiresAt = adjacent
    legacyCandidates[GC.Ledger.EntryKey(fields)] = true
  end
  for _, stored in ipairs(db.ledger) do
    if legacyCandidates[stored.key] and not used[stored.key] and not occurrenceKeys[stored.key]
        and compatibleKeyOwner(stored, { kind = mail.invoiceClass,
          char = context.char, region = context.region }) then
      return stored.key
    end
  end
  return nil
end

local function scanOrder(left, right)
  local function rank(mail)
    if mail.invoiceClass ~= "sale" then return 3 end
    return mail.entry.pending and 2 or 1
  end
  local leftRank, rightRank = rank(left), rank(right)
  if leftRank ~= rightRank then return leftRank < rightRank end
  if left.identity ~= right.identity then return left.identity < right.identity end
  return left.index < right.index
end

local function validMailGeneration(value)
  return exactNonNegative(value) and value < MAX_EXACT
end

-- Plans an entire inbox snapshot before touching SavedVariables.  This gives
-- a complete scan one deterministic multiset reconciliation and lets a bad
-- mailbox read fail closed without retiring or shuffling any prior occurrence.
-- `byKey` is the pass's ledgerKeys.
local function planSnapshot(mails, context, byKey)
  if not validOccurrenceStore() then return nil end
  local generation = db.mailOccurrenceGeneration
  if not validMailGeneration(generation) then return nil end
  local sequence = db.mailOccurrenceSeq
  if not exactNonNegative(sequence) then return nil end

  local used, planned, occurrenceKeys = {}, {}, occurrenceKeySet()
  local ordered = {}
  for _, mail in ipairs(mails) do ordered[#ordered + 1] = mail end
  table.sort(ordered, scanOrder)
  local byIdentity = {}
  for _, occurrence in ipairs(db.mailOccurrences) do
    local list = byIdentity[occurrence.identity]
    if not list then
      list = {}
      byIdentity[occurrence.identity] = list
    end
    list[#list + 1] = occurrence
  end

  for _, mail in ipairs(ordered) do
    local occurrence = selectOccurrence(mail, context, used, byIdentity, byKey)
    if occurrence then
      used[occurrence.key] = true
      mail.entry.key = occurrence.key
    else
      if sequence >= MAX_EXACT then return nil end
      sequence = sequence + 1
      local key = legacyOccurrenceKey(mail, context, used, occurrenceKeys)
      if not key then key = table.concat({ "mail", mail.identity, tostring(mail.bucket), tostring(sequence) }, "\1") end
      if used[key] or occurrenceKeys[key] then return nil end
      used[key] = true
      occurrenceKeys[key] = true
      mail.entry.key = key
      planned[#planned + 1] = { key = key, identity = mail.identity, expiryBucket = mail.bucket,
        invoiceClass = mail.invoiceClass, char = context.char, region = context.region,
        sequence = sequence, present = true, lastPresentGeneration = generation + 1 }
    end
  end

  for _, mail in ipairs(mails) do
    if type(mail.entry.key) ~= "string" or mail.entry.key == "" then return nil end
    local existing = indexOf(mail.entry.key, byKey)
    if existing and not compatibleKeyOwner(db.ledger[existing], mail.entry) then return nil end
  end
  return { mails = mails, planned = planned, used = used, sequence = sequence,
    generation = generation + 1 }
end

-- How long past its expiry a mail's occurrence is kept although no complete scan has missed it: the
-- expiry a scan reads can sit an hour off (BUCKET_MATCH_TOLERANCE), and a day covers that whole.
local OCCURRENCE_GRACE = 86400

--- Drops the occurrences no mail can answer to any more, once a login (Core/Init.lua): a mail a
--- complete scan found gone (`present == false`, which nothing ever matches again), or one past its
--- expiry by a day. Never one a ledger row still carries the key of: the row and its occurrence leave
--- together, so a rescan can never mint a second key for a mail that is still in the inbox (the
--- 2026-08-17 duplicates). A player who buys a thousand items a night kept a thousand of these a
--- night for good, and every inbox update walked them all. Returns how many went.
function GC.Ledger.PruneOccurrences(now)
  if not db or type(now) ~= "number" or not validOccurrenceStore() then return 0 end
  local onLedger = {}
  for _, entry in ipairs(type(db.ledger) == "table" and db.ledger or {}) do
    if type(entry) == "table" and type(entry.key) == "string" then onLedger[entry.key] = true end
  end
  local list, count, dropped = db.mailOccurrences, #db.mailOccurrences, 0
  for index = 1, count do
    local occurrence = list[index]
    local expired = occurrence.expiryBucket * BUCKET_SECONDS + OCCURRENCE_GRACE < now
    list[index] = nil
    if not onLedger[occurrence.key] and (occurrence.present == false or expired) then
      dropped = dropped + 1
    else
      list[index - dropped] = occurrence
    end
  end
  return dropped
end

-- `complete` gates the ABSENCE inference and the presence/generation bookkeeping, exactly as
-- before -- but the NEW occurrences a plan allocated, and the sequence numbers they consumed,
-- persist on EVERY scan. An entry was just Appended under each planned occurrence's key, and
-- an occurrence store that forgets that key re-invents a fresh one on the next inbox tick and
-- Appends the SAME mail again. That is precisely how one purchase mail became four ledger
-- buys and three phantom cost batches in one mailbox visit (2026-08-17): WoW streams inbox
-- rows, so the first scans of a visit are almost always incomplete, and every incomplete
-- scan re-keyed every not-yet-committed mail. Everything else -- retiring absentees, the
-- present flags, the generation counter -- still requires a complete snapshot: a mail's
-- absence cannot be inferred from a partial view.
local function commitOccurrencePlan(plan, context, complete)
  db.mailOccurrenceSeq = plan.sequence
  for _, occurrence in ipairs(plan.planned) do db.mailOccurrences[#db.mailOccurrences + 1] = occurrence end
  if not complete then return end
  db.mailOccurrenceGeneration = plan.generation
  for _, occurrence in ipairs(db.mailOccurrences) do
    if occurrence.char == context.char and occurrence.region == context.region then
      if plan.used[occurrence.key] then
        occurrence.present, occurrence.lastPresentGeneration, occurrence.retiredGeneration = true,
          plan.generation, nil
      elseif occurrenceIsActive(occurrence) then
        occurrence.present, occurrence.retiredGeneration = false, plan.generation
      end
    end
  end
end

-- The auction mails that never carry an invoice: an expired, a cancelled and an outbid lot. Mail
-- probe, retail 2026-10-11: GetInboxInvoiceInfo answers nil for them on every read, from delivery
-- until the last attachment is taken, so a pass that held a nil invoice as "not loaded yet" stayed
-- incomplete for as long as one sat in the inbox, and a sale collected beside it was never
-- retired. Only the subject tells them from a sale mail still loading, which reads "Retrieving
-- data" until its subject and invoice arrive together. The formats are the client's own (Init
-- passes AUCTION_EXPIRED_MAIL_SUBJECT and its siblings), so the match holds in every language
-- wherever the item name sits; the text around the name must run to three characters at least,
-- so a bare "%s" can never claim every mail.
local function escapePattern(text)
  return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

local function noInvoicePatterns(formats)
  local patterns = {}
  if type(formats) ~= "table" then return patterns end
  for _, format in pairs(formats) do
    local head, tail
    if type(format) == "string" then head, tail = format:match("^(.-)%%%d*%$?s(.*)$") end
    if head and #head + #tail >= 3 then
      patterns[#patterns + 1] = "^" .. escapePattern(head) .. ".+" .. escapePattern(tail)
    end
  end
  return patterns
end

-- The two lapsed-auction subjects that bring a lot back, for SELL's unsold rounds
-- (Core/MailReturns.lua): `subjects` is the scan's noInvoiceSubjects, keyed by the client's own
-- names (expired = AUCTION_EXPIRED_MAIL_SUBJECT, cancelled = AUCTION_REMOVED_MAIL_SUBJECT). An
-- outbid mail brings back gold, not a lot.
local function returnPatterns(subjects)
  if type(subjects) ~= "table" then return {} end
  local kinds = {}
  for _, reason in ipairs({ "expired", "cancelled" }) do
    if type(subjects[reason]) == "string" then
      kinds[#kinds + 1] = { reason = reason, patterns = noInvoicePatterns({ subjects[reason] }) }
    end
  end
  return kinds
end

local ATTACHMENT_SLOTS = 16

-- Whether HasInboxItem decides which slots of this row hold an item. Blizzard's own mail window
-- asks it before every GetInboxItem (Blizzard_MailFrame/MailFrame.lua, retail and Forever
-- alike), but only of the mail that is open, and the readers here ask it of every row. A row the
-- header counts attachments on while HasInboxItem finds none in any slot is the client
-- contradicting itself, and is read as it was before HasInboxItem was asked. So is every row on
-- a client without it.
local function trustsHasInboxItem(api, index, itemCount)
  if not api.HasInboxItem then return false end
  if type(itemCount) ~= "number" or itemCount <= 0 then return true end
  for slot = 1, ATTACHMENT_SLOTS do
    local ok, has = pcall(api.HasInboxItem, index, slot)
    if not ok then return false end
    if has then return true end
  end
  return false
end

-- The item in one attachment slot of an inbox row, as (name, itemID, count), or nil for a slot
-- that holds nothing. With `gated` (trustsHasInboxItem) a slot HasInboxItem calls empty is empty,
-- whatever GetInboxItem answers for it.
local function inboxAttachment(api, index, slot, gated)
  if gated then
    local okHas, has = pcall(api.HasInboxItem, index, slot)
    if okHas and not has then return nil end
  end
  local ok, name, itemID, _, count = pcall(api.GetInboxItem, index, slot)
  if not ok or itemID == nil then return nil end
  return name, itemID, count
end

-- The lot a lapsed-auction mail brought back: a list of { itemID, count, reason, expiresAt }, one
-- per item it holds (a lot is one item, in as many stacks as the auction house split it into), or
-- {} for a mail of no lot, or false while the client has not loaded every attachment yet.
-- `itemCount` is the header's own count of the attachments; a slot emptied by a take leaves a
-- hole, so the slots are read until that many are found.
local function returnedLot(api, index, subject, now, daysLeft, itemCount, kinds)
  local reason
  for _, kind in ipairs(kinds) do
    for _, pattern in ipairs(kind.patterns) do
      if subject:find(pattern) then reason = kind.reason; break end
    end
    if reason then break end
  end
  if not reason then return {} end
  local bucket = expiryBucket(now, daysLeft)
  if not bucket or not exactNonNegative(itemCount) then return false end
  local counts, order, found = {}, {}, 0
  local gated = trustsHasInboxItem(api, index, itemCount)
  for slot = 1, ATTACHMENT_SLOTS do
    if found >= itemCount then break end
    local _, itemID, count = inboxAttachment(api, index, slot, gated)
    if itemID ~= nil then
      if type(itemID) ~= "number" then return false end
      found = found + 1
      if not counts[itemID] then order[#order + 1] = itemID end
      counts[itemID] = (counts[itemID] or 0) + (type(count) == "number" and count or 1)
    end
  end
  if found < itemCount then return false end
  local lots = {}
  for _, itemID in ipairs(order) do
    lots[#lots + 1] = { itemID = itemID, count = counts[itemID], reason = reason,
      expiresAt = bucket * BUCKET_SECONDS }
  end
  return lots
end

-- `kinds` (returnPatterns) is given only by ScanInbox, and only where the returns log is loaded:
-- then a lapsed auction's lot comes back as the third value (returnedLot).
local function readInboxMail(api, index, context, now, noInvoice, kinds)
  local headerOk, _, _, sender, subject, _, _, daysLeft, attachments, _, _, _, canReply =
    pcall(api.GetInboxHeaderInfo, index)
  if not headerOk then return nil, "incomplete" end
  local invoiceOk, invoiceType, itemName, _, bid, buyout, deposit, consignment,
    moneyDelay, _, _, itemCount = pcall(api.GetInboxInvoiceInfo, index)
  if not invoiceOk then return nil, "incomplete" end
  local isSale = invoiceType == "seller" or invoiceType == "seller_temp_invoice"
  local isBuy = invoiceType == "buyer"
  if not isSale and not isBuy then
    -- canReply is the locale-independent ordinary-mail signal, and a lapsed auction's subject
    -- is the other positive answer. Anything else is unreadable rather than positively without
    -- an invoice, and cannot retire evidence.
    if canReply == true then return nil, "ignored" end
    if type(subject) == "string" then
      for _, pattern in ipairs(noInvoice or {}) do
        if subject:find(pattern) then
          return nil, "ignored", kinds and returnedLot(api, index, subject, now, daysLeft, attachments, kinds)
        end
      end
    end
    return nil, "incomplete"
  end

  local fields = { sender = sender, itemName = itemName, count = itemCount or 1,
    bid = bid or 0, buyout = buyout or 0, deposit = deposit or 0,
    consignment = consignment or 0 }
  if type(itemName) ~= "string" or itemName == "" or not exactNonNegative(fields.count)
      or fields.count == 0 or not exactNonNegative(fields.bid) or not exactNonNegative(fields.buyout)
      or not exactNonNegative(fields.deposit) or not exactNonNegative(fields.consignment)
      or not exactNonNegative(moneyDelay or 0) then
    return nil, "incomplete"
  end
  local bucket = expiryBucket(now, daysLeft)
  if not bucket then return nil, "incomplete" end

  -- A buy mail has the item attached, so its id is readable. A sale mail has
  -- money attached and nothing else. Attachment lookup remains best-effort:
  -- losing a cache lookup must not turn authoritative invoice evidence into an
  -- invented item identity or abort a trustworthy invoice snapshot.
  --
  -- The id is the first attachment the client says is there (a stack already taken leaves its
  -- slot empty), and only while that attachment does not name another item than the invoice
  -- does. Forever, 2026-11-16: an invoice for 30 fish came back with a crate's id, and the fish
  -- became 30 crates at a sixteenth of their price in the Sell tab's cost. An attachment whose
  -- name has not loaded yet is no contradiction, so it is read as before.
  local itemID
  if isBuy then
    local gated = trustsHasInboxItem(api, index, attachments)
    for slot = 1, ATTACHMENT_SLOTS do
      local boughtName, boughtID = inboxAttachment(api, index, slot, gated)
      if boughtID ~= nil then
        if type(boughtID) == "number" and (boughtName == nil or boughtName == itemName) then
          itemID = boughtID
        end
        break
      end
    end
  end
  local pending = invoiceType == "seller_temp_invoice"
  local invoiceClass = isSale and "sale" or "buy"
  return {
    fields = fields, bucket = bucket, invoiceClass = invoiceClass,
    identity = scopedMailIdentity(fields, context, invoiceClass),
    entry = { kind = invoiceClass, source = "mail", itemName = itemName, itemID = itemID,
      qty = fields.count, total = pending and (moneyDelay or 0) or (bid or 0),
      cut = isSale and (consignment or 0) or 0, deposit = deposit or 0, pending = pending,
      at = now, char = context.char, region = context.region },
  }
end

-- Whether a scan can record anything at all: a ledger, and a character and a region to record
-- under.
local function canRecord(context)
  return db ~= nil and type(context) == "table"
    and type(context.char) == "string" and context.char ~= ""
    and type(context.region) == "string" and context.region ~= ""
end

-- Whether this mailbox visit has shown any row yet. Mail probe, retail 2026-10-11:
-- GetInboxNumItems() reads 0 at MAIL_SHOW on every visit and the rows arrive 0.2 to 0.3 s later,
-- so an empty pass before the first row is the inbox not loaded yet, never an empty inbox. That
-- pass used to retire every occurrence, and each mail left in the inbox was recorded again on
-- the next visit: six sale mails left there on 2026-09-23 became 18 ledger rows. An empty pass
-- after rows were seen is the player having emptied the inbox, and still retires them.
local inboxRowsSeen = false

-- What the last pass offered its mails to the books with (ScanInbox's row loop): each mail's
-- contents by its occurrence key, and the books and the ledger as the loop left them. A pass that
-- finds only those mails, fewer of them and none changed, over books nobody has written since,
-- would name, write and match exactly what that loop did: "Open all" takes one mail per
-- MAIL_INBOX_UPDATE, and on the owner's save (2026-12-11, 5000 ledger rows) each such pass took
-- ~30 ms naming every sale again, a stutter per mail. Forgotten by the pass that opens the mailbox.
local lastOffer

local function offerSig(e, itemID)
  return table.concat({ tostring(e.kind), tostring(e.itemName), tostring(itemID), tostring(e.qty),
    tostring(e.total), tostring(e.cut), tostring(e.deposit), tostring(e.pending) }, "\1")
end

local function offerSigs(mails)
  local sigs, items = {}, {}
  for _, mail in ipairs(mails) do
    local e = mail.entry
    sigs[e.key], items[e.key] = offerSig(e, e.itemID), e.itemID
  end
  return sigs, items
end

local function booksMark()
  local entries = db.ledger
  local last = entries[#entries]
  local writes = GC.Acquisitions and GC.Acquisitions.Writes and GC.Acquisitions.Writes() or 0
  return table.concat({ tostring(entries), #entries, tostring(last and last.key), writes }, "\1")
end

-- A bought item taken from its mail leaves the mail one update longer with nothing attached: the id
-- read off the attachment is gone, and the row keeps its own (append overwrites nothing with a
-- missing field), so that is the id the last offer saw (owner's save, 2026-12-11: every update an
-- item was taken in still cost ~27 ms).
local function nothingNew(mails)
  if not lastOffer or lastOffer.books ~= booksMark() then return false end
  for _, mail in ipairs(mails) do
    local e = mail.entry
    local itemID = e.itemID
    if itemID == nil then itemID = lastOffer.items[e.key] end
    if lastOffer.sigs[e.key] ~= offerSig(e, itemID) then return false end
  end
  return true
end

-- The item a new sale mail sold, for SELL's unsold rounds (Core/SellRounds.lua): the position the
-- sale was applied to when ReconcileSale placed it, else the item its row names (SaleItemID), else
-- the one item this character listed under the mail's name (farmed goods have no purchase to
-- place the sale on). `listed` is the scan's
-- own cache, so the listing index is built at most once per scan. nil when neither names it.
local function soldItemID(stored, reconciled, context, listed)
  if type(reconciled) == "table" and reconciled.status == "applied" and reconciled.positionKey then
    local id = GC.SoldView.PositionItemID(reconciled.positionKey)
    if id then return id end
  end
  if type(stored.itemID) == "number" then return stored.itemID end
  if listed.index == nil then
    listed.index = GC.SoldView.ListedIndex(GC.Acquisitions and GC.Acquisitions.GetActivities
      and GC.Acquisitions.GetActivities(context) or {})
  end
  return GC.SoldView.ListedItemID(listed.index, stored.itemName, context.char, context.region)
end

-- Walks the inbox and records every auction invoice it can read.  Occurrence
-- reconciliation deliberately waits until every row in the snapshot is known
-- good; a partial read is informative only to the mailbox UI and cannot erase
-- durable presence state. `opening` is true for the pass MAIL_SHOW runs.
function GC.Ledger.ScanInbox(api, context, now, opening)
  if not canRecord(context) then return 0 end
  now = now or time()
  local ok, count, total = pcall(api.GetInboxNumItems)
  if not ok or not exactNonNegative(count) then return 0 end
  if opening then inboxRowsSeen, lastOffer = false, nil end

  -- An unreadable row no longer discards the whole pass. WoW streams mail data, so immediately
  -- after MAIL_SHOW some rows have neither header nor invoice loaded yet; on a busy mailbox at
  -- least one is unreadable on nearly every scan, and aborting meant a perfectly readable sale
  -- sitting beside it was never recorded. That is how a ledger ends up holding one mail-sourced
  -- entry from days ago while every sale since went missing.
  --
  -- The all-or-nothing rule was protecting one specific thing -- occurrence reconciliation,
  -- which infers a mail is GONE from its absence and cannot do that from a partial view. So
  -- that step, and only that step, still requires a complete snapshot. Recording an invoice we
  -- positively read is safe either way: it is evidence of presence, not of absence.
  local mails, complete = {}, true
  if count == 0 and not inboxRowsSeen then complete = false end
  if count > 0 then inboxRowsSeen = true end
  -- The inbox shows at most 100 mails (MAX_INBOX_SIZE in Blizzard_MailFrame/MailFrame.lua), and
  -- the second return counts them all: a mail past the shown ones is out of view, not gone.
  local allShown = not (exactNonNegative(total) and total > count)
  if not allShown then complete = false end
  local noInvoice = noInvoicePatterns(api.noInvoiceSubjects)
  -- The lots that came back, for SELL's unsold rounds: this scan sees every lapsed-auction mail
  -- whoever takes it, so the returns log is written here and nowhere else. Both games load
  -- Core/MailReturns.lua; where it is not loaded no attachment is read. On WoW: Forever the
  -- subjects are unverified: a subject global the client lacks matches no mail and logs nothing.
  local kinds = GC.MailReturns and returnPatterns(api.noInvoiceSubjects) or nil
  local lots, lotsRead = {}, true
  for index = 1, count do
    local mail, state, lot = readInboxMail(api, index, context, now, noInvoice, kinds)
    if state == "incomplete" then complete = false end
    if mail then mail.index = index; mails[#mails + 1] = mail end
    if lot == false then
      lotsRead = false
    elseif lot then
      for _, one in ipairs(lot) do lots[#lots + 1] = one end
    end
  end
  -- Before the invoices, and stamped with the same `now` as a new sale below: a lot and a sale of
  -- one item first read in the same pass leave a round (SellRounds counts a return stamped in the
  -- same second as the item's last sale as after it: a batch's unsold lots expire after its sales).
  -- WoW: Forever (Core/ForeverDeposits.lua, which only GoldCap_Camelot.toc loads): each lot logged
  -- for the first time costs its share of the deposit, one ledger row, and a round in its run.
  if kinds then
    local _, fresh = GC.MailReturns.Observe(lots, context, now, complete and lotsRead)
    if GC.ForeverDeposits and fresh then GC.ForeverDeposits.OnReturns(fresh, context, now) end
  end
  -- What waits in the mailbox, which BUY and the craft queue count as held (Core/MailStock.lua,
  -- retail only). Every pass goes to it: it keeps its own visit, and its own rule for an empty one.
  if GC.MailStock then GC.MailStock.Observe(api, count, total, context.char, now, opening) end
  local byKey = ledgerKeys()
  local plan = planSnapshot(mails, context, byKey)
  if not plan then return 0 end
  commitOccurrencePlan(plan, context, complete)
  if nothingNew(plan.mails) then return 0 end
  local sigs, items = offerSigs(plan.mails)

  -- `reconciling` is ReconcileSale's and ReconcileBuy's cache for this pass: every mail still in the
  -- inbox is offered again on each update, and what it is matched against is read once.
  local created, listed, named, reconciling = 0, {}, {}, {}
  for _, mail in ipairs(plan.mails) do
    -- The invoice names a sale's item by name alone: the item id comes from the player's own rows
    -- of that exact name, the lot it came from (GC.Acquisitions.SaleItemID), before the row is
    -- written, so SOLD, the upload and ReconcileSale below all read it off the row.
    if mail.entry.kind == "sale" and mail.entry.itemID == nil and GC.Acquisitions
        and GC.Acquisitions.SaleItemID then
      mail.entry.itemID = GC.Acquisitions.SaleItemID(mail.entry, db.ledger, named)
    end
    local stored, isNew, appendError = append(mail.entry, byKey)
    if not appendError and stored then
      if stored.kind == "buy" and GC.Acquisitions and GC.Acquisitions.ReconcileBuy then
        GC.Acquisitions.ReconcileBuy(stored, { cache = reconciling })
      end
      local reconciled
      if stored.kind == "sale" and GC.Acquisitions and GC.Acquisitions.ReconcileSale then
        reconciled = GC.Acquisitions.ReconcileSale(stored, { cache = reconciling })
      end
      -- A new sale ends the item's run of unsold rounds: a followed flip group's next post
      -- starts at the usual price again. Both games (both modules are guarded). On WoW: Forever
      -- it also ends this character's run of returns (Core/ForeverDeposits.lua), and the record
      -- of a gear flip piece bought before it (Core/ForeverGearFlips.lua).
      if isNew and stored.kind == "sale" and GC.SoldView
          and (GC.SellRounds or GC.ForeverDeposits or GC.ForeverGearFlips) then
        local soldID = soldItemID(stored, reconciled, context, listed)
        if soldID then
          if GC.SellRounds then GC.SellRounds.Sold(soldID, stored.at) end
          if GC.ForeverDeposits then GC.ForeverDeposits.Sold(soldID, stored.at, context) end
          if GC.ForeverGearFlips then GC.ForeverGearFlips.Sold(soldID, stored.at, context) end
        end
      end
      if isNew then
        created = created + 1
        -- Only new sale evidence contributes to personal sale-rate history;
        -- pending -> paid is the same immutable invoice, not a second sale.
        if mail.entry.kind == "sale" and GC.Data and GC.Data.RecordSaleEvent then
          GC.Data.RecordSaleEvent(mail.entry.itemName)
        end
      end
    end
  end
  lastOffer = { sigs = sigs, items = items, books = booksMark() }

  -- Sold tab: a mailbox scan is exactly when new sale rows appear, so the
  -- tab's local section refreshes live if it is currently up. Guarded --
  -- Core files must not assume UI files loaded (specs load Ledger alone).
  if GC.Sold and GC.Sold.RefreshIfShown then GC.Sold.RefreshIfShown() end

  return created
end

local sniperSeq = 0

local function isExactInteger(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
      and value == math.floor(value) and value >= 0 and value <= MAX_EXACT
end

local function isPositiveInteger(value)
  return isExactInteger(value) and value > 0
end

local function isNonNegativeInteger(value)
  return isExactInteger(value)
end

local function isReasonsArray(reasons)
  if type(reasons) ~= "table" then return false end
  for i = 1, #reasons do
    if type(reasons[i]) ~= "string" then return false end
  end
  return true
end

local function copyReasons(reasons)
  local copy = {}
  for i = 1, #reasons do copy[i] = reasons[i] end
  return copy
end

--- Records a purchase made through the Sniper. Unlike a mail invoice this has
-- no natural dedupe key -- two identical buys a second apart are two real buys
-- -- so the key carries a monotonic counter instead of the money fields.
-- `deal` is the discovery context; `purchase` is the immutable successful-purchase fact. Its
-- exact total is the ledger cost basis, and decision fields are saved under stable camelCase
-- names for later companion/API persistence.
--
-- A buy on the player's own live price cap (`purchase.cap == true`, see UI/SniperFrame.lua's
-- purchaseFacts) is a sniper purchase like any other and is recorded, but it was never made on
-- a decision the engine can give evidence for: no stress exit, no region reference, no decision
-- version. Its row therefore carries none of the seven evidence fields. That is a shape both
-- readers downstream already take: the Companion keeps a row whose evidence group is absent or
-- incomplete and drops only the group (savedvars.rs, decision_evidence), and the site's upload
-- schema treats the group as optional, all-or-nothing (apps/api ledger entrySchema). `cap` on
-- the row says why it has none; nothing downstream carries that field today.
function GC.Ledger.RecordSniperBuy(deal, purchase, context, now)
  if not db then return nil end
  if type(deal) ~= "table" or type(purchase) ~= "table"
      or not isPositiveInteger(deal.itemID) or purchase.itemID ~= deal.itemID
      or not isPositiveInteger(purchase.quantity) or not isPositiveInteger(purchase.total)
      or not isNonNegativeInteger(purchase.unitDisplay) or purchase.unitDisplay ~= math.floor(purchase.total / purchase.quantity) then
    return nil
  end
  local capBuy = purchase.cap == true
  if not capBuy and (not isPositiveInteger(purchase.decisionVersion)
      -- SAFE, or the one other thing a sniper purchase can be: a realm lot bought on a
      -- candidate (Core/SniperDecision.lua's EvaluateRealm), which is never SAFE because
      -- nothing measures how fast a realm item sells. `unverified` is what has to be present
      -- for that -- a bare WATCH fact is still refused, so no other path can slip a purchase
      -- past this gate by simply not being SAFE.
      or not (purchase.decisionStatus == "SAFE"
        or (purchase.decisionStatus == "WATCH" and purchase.unverified == true))
      or not isReasonsArray(purchase.decisionReasons)
      or not isPositiveInteger(purchase.stressUnit)
      or not isNonNegativeInteger(purchase.expectedProfit)
      or not isPositiveInteger(purchase.recommendedQuantity)
      or not isNonNegativeInteger(purchase.sourceAt)) then
    return nil
  end
  now = now or time()
  sniperSeq = sniperSeq + 1

  -- The mail twin normally supplies the name, but only if the player opens
  -- the mailbox with the addon running. Best-effort here: the client has the
  -- item cached (the Sniper just displayed it), so ask it. nil is fine --
  -- the server resolves names by id as a fallback.
  local itemName = deal.itemName
  if not itemName and C_Item and C_Item.GetItemNameByID then
    local ok, name = pcall(C_Item.GetItemNameByID, deal.itemID)
    if ok and type(name) == "string" then itemName = name end
  end

  local entry = {
    key = table.concat({ "snipe", tostring(deal.itemID), tostring(now), tostring(sniperSeq) }, "\1"),
    kind = "buy",
    source = "goldcap_sniper",
    itemID = deal.itemID,
    itemName = itemName,
    qty = purchase.quantity,
    total = purchase.total,
    cut = 0,
    deposit = 0,
    pending = false,
    mv = deal.mv,
    discount = deal.discount,
    at = now,
    char = context and context.char or nil,
    region = context and context.region or nil,
  }
  if capBuy then
    -- Persisted only on a cap buy, so every other row keeps its exact shape.
    entry.cap = true
  else
    entry.decisionVersion = purchase.decisionVersion
    entry.decisionStatus = purchase.decisionStatus
    -- Persisted only when true, so every row written before realm buys existed keeps its exact
    -- shape. It stays in the saved ledger: the Companion's reader builds its upload row field by
    -- field and does not carry it (savedvars.rs), so the site cannot tell this buy apart by it.
    entry.unverified = purchase.unverified == true or nil
    entry.decisionReasons = copyReasons(purchase.decisionReasons)
    entry.stressUnit = purchase.stressUnit
    entry.expectedProfit = purchase.expectedProfit
    entry.recommendedQuantity = purchase.recommendedQuantity
    entry.sourceAt = purchase.sourceAt
  end
  return (GC.Ledger.Append(entry))
end

--- "Name-Realm" plus region, for stamping entries. Every lookup is guarded
-- because specs (and the TOC load-order spec) run with no player present.
--
-- The region comes from the CLIENT, not from GetStatus() -- see GC.Data.ClientRegion for
-- the full reasoning. In short: this row records where a transaction happened, and that
-- cannot depend on which region's price snapshot the player last imported. It did, and an
-- EU account that imported a KR snapshot spent a day writing `kr` onto EU sales, which the
-- server's FIFO could never pair with the `eu` buys behind them.
--
-- GetStatus() survives only as the fallback for a client that cannot name its own portal:
-- there, this is exactly the old behaviour and never worse than it.
function GC.Ledger.Context()
  local status = GC.Data and GC.Data.GetStatus and GC.Data.GetStatus() or nil
  local client = GC.Data and GC.Data.ClientRegion and GC.Data.ClientRegion() or nil
  return {
    char = playerChar(),
    region = client or (status and status.region) or nil,
    faction = playerFaction(),
  }
end

--- Repairs rows already written with a region the character cannot have been in.
--
-- A "Name-Realm" exists in exactly ONE region -- a realm belongs to a region and never
-- moves -- so every row a character wrote must agree on it. Where they disagree, the
-- majority is the truth: the corruption is a burst (one import, a few scans) inside a long
-- history, never the other way round. That rule needs no knowledge of realms, so it repairs
-- characters the player is not logged into and regions this build has never heard of.
--
-- Deliberately NOT "rewrite anything that disagrees with the current client": a player who
-- genuinely plays two regions from one install shares this SavedVariables file, and that
-- rule would silently rewrite their other region's whole history. A tie is left alone for
-- the same reason -- with no majority there is no evidence, only a guess -- except for the
-- character actually at the keyboard, whose live portal IS evidence and is passed in.
--
-- Repaired rows lose `uploaded` so they go up again. The server's copy is what feeds the
-- website's FIFO, and it carries the wrong region until it is re-sent.
function GC.Ledger.RepairCharacterRegions(currentChar, currentRegion)
  if not db or type(db.ledger) ~= "table" then return {} end

  local tally = {}
  for _, entry in ipairs(db.ledger) do
    local char, region = entry.char, entry.region
    if type(char) == "string" and char ~= "" and type(region) == "string" and region ~= "" then
      local counts = tally[char] or {}
      counts[region] = (counts[region] or 0) + 1
      tally[char] = counts
    end
  end

  local truth = {}
  for char, counts in pairs(tally) do
    local best, bestCount, tied = nil, 0, false
    for region, count in pairs(counts) do
      if count > bestCount then best, bestCount, tied = region, count, false
      elseif count == bestCount then tied = true end
    end
    if tied and char == currentChar and type(currentRegion) == "string" and currentRegion ~= ""
        and counts[currentRegion] then
      best, tied = currentRegion, false
    end
    if best and not tied then truth[char] = best end
  end

  local repaired = {}
  for _, entry in ipairs(db.ledger) do
    local want = entry.char and truth[entry.char] or nil
    if want and type(entry.region) == "string" and entry.region ~= "" and entry.region ~= want then
      entry.region = want
      entry.uploaded = nil
      repaired[#repaired + 1] = entry
    end
  end
  return repaired
end

-- ~7 months of five-minute samples at typical play rates. The curve exists to
-- answer "how much of my gold growth does the ledger actually explain", which
-- needs shape, not resolution.
GC.Ledger.MAX_GOLD_POINTS = 2000
local GOLD_MIN_INTERVAL = 300

--- Records a per-character gold reading. Debounced because PLAYER_MONEY fires
-- on every loot, vendor sale and repair. `force` (used on PLAYER_LOGOUT)
-- bypasses the interval but NOT the unchanged-amount check: a flat line needs
-- one point, not one per session.
function GC.Ledger.RecordGold(copper, context, now, force)
  if not db or type(copper) ~= "number" then return false end
  now = now or time()
  local points = db.gold
  local char = context and context.char or nil

  local last
  for i = #points, 1, -1 do
    if points[i].char == char then last = points[i] break end
  end

  if last then
    -- GetMoney() answers 0 when the client hasn't loaded the player's money
    -- yet, or has already torn it down -- which is precisely what the forced
    -- PLAYER_LOGOUT sample tends to catch. Observed in real SavedVariables: a
    -- 259k-gold character logging a single 0 between two identical real
    -- readings. A curve that dives to zero and back is always that artifact,
    -- never an event, and one such point flips the dashboard's coverage figure
    -- from "explains 60%" to a large negative delta. Refused even when forced,
    -- because forced is when it happens.
    if copper == 0 and last.copper > 0 then return false end
    if last.copper == copper then return false end
    if not force and (now - (last.at or 0)) < GOLD_MIN_INTERVAL then return false end
  end

  points[#points + 1] = {
    at = now,
    copper = copper,
    char = char,
    region = context and context.region or nil,
    faction = context and context.faction or nil,
  }
  while #points > GC.Ledger.MAX_GOLD_POINTS do
    table.remove(points, 1)
  end
  return true
end

function GC.Ledger.GetGold()
  return (db and db.gold) or {}
end

-- The character's gold as last seen, to the copper: db.purse[char] = { copper, at, missedAt }. The client
-- writes the save at a logout and a /reload, never when it crashes or is closed by force, and then all since
-- the save before is lost, what each purchase cost with it: a player's 35 pieces of one night, "no cost" on
-- every one (30.12). Nothing in a save says what it lacks. The gold does: it is not the sum it holds.
local MISSED_FOR = 7 * 86400
local RELOAD_WITHIN = 300

--- As the character comes into the world, at every change of its gold and at the logout. A 0 moves the time
-- alone: the client answers it before it has the money and once it has torn it down (RecordGold, above).
function GC.Ledger.KeepMoney(copper, context, now)
  local char = context and context.char or nil
  if not db or not char or type(copper) ~= "number" then return end
  if copper > 0 then
    if type(db.purse[char]) ~= "table" then db.purse[char] = {} end
    db.purse[char].copper = copper
  end
  if type(db.purse[char]) == "table" then db.purse[char].at = now or time() end
end

--- When the save last saw the character, if its gold has moved since with GoldCap not there to see it;
-- nil otherwise, and at 0. A /reload writes the save, and gold still comes in while the interface loads (a
-- kill's share): with a save that fresh nothing is lost. An old one there means GoldCap was off until now.
function GC.Ledger.MissedSession(copper, context, now, reloaded)
  local p = db and context and context.char and db.purse[context.char] or nil
  if type(p) ~= "table" or type(copper) ~= "number" or copper == 0 or p.copper == copper then return nil end
  now = now or time()
  if reloaded and now - (p.at or 0) <= RELOAD_WITHIN then return nil end
  p.missedAt = now
  return p.at
end

--- Whether the character missed one in the last week.
function GC.Ledger.MissedLately(context, now)
  local p = db and context and context.char and db.purse[context.char] or nil
  return type(p) == "table" and type(p.missedAt) == "number" and (now or time()) - p.missedAt <= MISSED_FOR
end
