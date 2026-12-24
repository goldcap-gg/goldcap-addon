-- What the player bought on another computer, as goldcap.gg's FIFO still holds it open. The
-- Companion writes the account's open lots into this install's GoldCap_AppData.openLots, one entry a
-- lot: `k` the addon ledger keys the site knows it by, `c` the character, `r` the region, `i` the
-- item, `o` the units still open, `t` what they cost in copper, `at` when bought, `s` where from.
-- SELL, MY LOTS and its SOLD OUT rows cost from them the units this computer's own purchase batches
-- do not cover (SiteLots.Costing). Display only: read into memory at load, never written to the
-- save, and never handed to what books a cost: Record, Consume, Retire, ReconcileSale, Park and
-- Claim read GC.Acquisitions.GetActive, which never holds one. Both games, each from its own
-- install's AppData.
local _, GC = ...

local SiteLots = { lots = {}, same = {} }
GC.SiteLots = SiteLots

local function whole(v) return type(v) == "number" and v == math.floor(v) and v >= 0 and v < 2 ^ 53 end
local function text(v) return type(v) == "string" and v ~= "" end

local function parsed(e)
  if type(e) ~= "table" or type(e.k) ~= "table" or #e.k == 0 then return nil end
  for _, key in ipairs(e.k) do if not text(key) then return nil end end
  if not (text(e.c) and text(e.r) and whole(e.i) and e.i > 0 and whole(e.o) and e.o > 0 and whole(e.t)
      and whole(e.at) and text(e.s)) then
    return nil
  end
  return { keys = e.k, char = e.c, region = e.r:lower(), itemID = e.i, open = e.o, cost = e.t, at = e.at,
    source = e.s }
end

--- The valid entries of `raw` (GoldCap_AppData.openLots), each checked alone: a malformed one is
--- dropped alone. Anything but a list is none.
function SiteLots.Parse(raw)
  local out = {}
  if type(raw) ~= "table" then return out end
  for _, entry in ipairs(raw) do out[#out + 1] = parsed(entry) end
  return out
end

--- At load: this install's lots, from `appData` (_G.GoldCap_AppData). No key, no lots.
function SiteLots.Adopt(appData)
  SiteLots.lots = SiteLots.Parse(type(appData) == "table" and appData.openLots or nil)
  SiteLots.same = {}
end

local function anyOwn(keys, own)
  for _, key in ipairs(keys) do if own(key) then return true end end
  return false
end

--- Pure: `lots` (Parse) of `context`'s character as purchase batches. The allocator draws them after
--- every batch of the character's own (`siteLot`, Core/Acquisitions.lua lessByFIFO), oldest `at`
--- first, `o` units at `t`. `opts`: sameChar(c) whether a lot's character is this one; own(key)
--- whether a key is this computer's (its ledger's or a purchase's); floor, the oldest purchase a lot
--- may be (nil: any); keyOf(itemID), the position key the item's units are held under, or nil.
function SiteLots.Batches(lots, context, opts)
  local out, region = {}, context.region:lower()
  for index, lot in ipairs(lots) do
    if lot.region == region and (not opts.floor or lot.at >= opts.floor) and opts.sameChar(lot.char) then
      local key = opts.keyOf(lot.itemID)
      if key and not anyOwn(lot.keys, opts.own) then
        out[#out + 1] = { id = "site:" .. index, siteLot = true, itemID = lot.itemID, positionKey = key,
          character = context.char, region = context.region, originalQty = lot.open, originalTotal = lot.cost,
          remainingQty = lot.open, remainingTotal = lot.cost, acquiredAt = lot.at, source = lot.source }
      end
    end
  end
  return out
end

-- WoW: Forever's earlier keys of the character (GC.Game.OldCharacterKeys): a row written before
-- 0.41.1 carries one of them, the bare name among them. Asked once a session per key.
local function oldKeys(char, region)
  local memo = SiteLots.same[char]
  if memo.olds then return memo.olds end
  local db, set = GC.db, {}
  local server = char:match("%-(%d+)$")
  local realm = server and type(db) == "table" and type(db.realmByServer) == "table" and db.realmByServer[server]
  local ok, olds = pcall(GC.Game.OldCharacterKeys, db, char, realm or GC.Game.RealmName(), region,
    GC.Util.Ask(_G.UnitGUID, "player"))
  for _, key in ipairs(ok and type(olds) == "table" and olds or {}) do set[key] = true end
  memo.olds = set
  return set
end

-- Whether a lot's `c` is `context`'s character: the key itself, the name and realm as mail reaches it
-- (GC.Game.IsAddressee: any spelling of the realm, a bare name on retail, the full name with any
-- server number on WoW: Forever), or one of its earlier WoW: Forever keys.
local function sameCharacter(c, context)
  local memo = SiteLots.same[context.char]
  if not memo then memo = { seen = {} }; SiteLots.same[context.char] = memo end
  if memo.seen[c] == nil then
    local forever = GC.Game.IsForever(GC.Game.Passport())
    memo.seen[c] = c == context.char or GC.Game.IsAddressee(c, context.char, context.char, forever)
      or (forever and oldKeys(context.char, context.region)[c] == true)
  end
  return memo.seen[c]
end

-- While the ledger holds GC.Ledger.MAX_ENTRIES rows it has dropped its oldest, so a lot bought
-- before its oldest row may be one of this computer's own whose row is gone: not used.
local function ledgerFloor(entries)
  if #entries < GC.Ledger.MAX_ENTRIES then return nil end
  local floor
  for _, entry in ipairs(entries) do
    if type(entry.at) == "number" and (not floor or entry.at < floor) then floor = entry.at end
  end
  return floor
end

-- What Batches asks of the lots, for `context`'s character: all but `keyOf`.
local function asked(context)
  local entries = GC.Ledger.GetEntries()
  local ledgerKeys
  return {
    sameChar = function(c) return sameCharacter(c, context) end,
    floor = ledgerFloor(entries),
    own = function(key)
      if not ledgerKeys then
        ledgerKeys = {}
        for _, entry in ipairs(entries) do if entry.key ~= nil then ledgerKeys[entry.key] = true end end
      end
      return ledgerKeys[key] == true or GC.Acquisitions.HasEvidence(key)
    end,
  }
end

--- Which of `wanted` ({ [itemID] = true }) `context`'s character has an open lot of from another
--- computer, as a set of the same shape, held here or not.
function SiteLots.Items(context, wanted)
  local out = {}
  if #SiteLots.lots == 0 or type(context) ~= "table" or not (text(context.char) and text(context.region)) then
    return out
  end
  -- Only these: whether a lot is this computer's own walks every batch, once a lot.
  local lots = {}
  for _, lot in ipairs(SiteLots.lots) do
    if wanted[lot.itemID] then lots[#lots + 1] = lot end
  end
  if #lots == 0 then return out end
  local opts = asked(context)
  opts.keyOf = function() return "any" end
  for _, batch in ipairs(SiteLots.Batches(lots, context, opts)) do out[batch.itemID] = true end
  return out
end

--- The costing view of `context`'s character: its own active purchase batches
--- (GC.Acquisitions.GetActive) and after them the site's lots of it that are not this computer's.
--- `seen` is a list of lists of { itemID, positionKey } the character holds (bag stock, owned
--- lots, sold rows): with the own active batches' keys, they say which position an item's lot
--- costs, the item's only key (GC.Acquisitions.OnlyKey). A version sold down to nothing is not
--- held, and does not count. For the readers that only show a cost; never for one
--- that books it.
function SiteLots.Costing(context, seen)
  local acq = GC.Acquisitions
  local batches = acq.GetActive(context)
  if #SiteLots.lots == 0 or type(context) ~= "table" or not (text(context.char) and text(context.region)) then
    return batches
  end
  local held = {}
  local function note(itemID, positionKey)
    if type(itemID) == "number" and text(positionKey) then
      held[itemID] = held[itemID] or {}
      held[itemID][#held[itemID] + 1] = { positionKey = positionKey }
    end
  end
  for _, batch in ipairs(batches) do note(batch.itemID, batch.positionKey) end
  for _, list in ipairs(seen or {}) do
    for _, record in ipairs(type(list) == "table" and list or {}) do
      if type(record) == "table" then note(record.itemID, record.positionKey) end
    end
  end
  local opts = asked(context)
  opts.keyOf = function(itemID) return held[itemID] and acq.OnlyKey(held[itemID], itemID) or nil end
  for _, batch in ipairs(SiteLots.Batches(SiteLots.lots, context, opts)) do batches[#batches + 1] = batch end
  return batches
end
