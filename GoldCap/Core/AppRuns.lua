local _, GC = ...

-- Buy runs (Core/BuyRun.lua draws them; this module is where they come from). Two sources,
-- both landing in the same `GC.db.runs` table keyed by code:
--
--   "app"   -- the companion's Runs plan writes `GoldCap_AppRuns` to
--             Interface/AddOns/GoldCap_AppData/Runs.lua, adopted by Adopt() below the same
--             way Core/AppLedger.lua adopts `GoldCap_AppLedger`. Unlike that ledger summary
--             (memory only, since nothing there survives a session anyway), a run is useful
--             for as long as the player is still shopping it, so it is folded into the
--             persisted SavedVariables `db.runs` rather than kept in a module-local.
--   "paste" -- a `GCR1;...` string pasted into UI/ImportDialog.lua's box, parsed by
--             ImportString() below, for a player without the companion.
--   "game"  -- a list made in the game (BUY 2.0): "+ New", the item box, or a TSM or Auctionator
--             string imported into one (Core/ListStrings.lua). Named by the player, or "List N"
--             in the player's language until they do (`num`, see Label).
--
-- Adopt() replaces every "app" run wholesale on each call (the companion's file is a
-- snapshot of everything it currently knows, not a diff) but never touches a "paste" or a
-- "game" run -- those exist only because the companion did not provide them, so nothing it says
-- can make them stale. Both are the player's own, "in game" in the BUY tab (IsLocal), and they
-- never leave the client: the companion uploads ledger rows, never `runs`, and drops a run code
-- that is not the site's eight letters and digits from the rows it does upload -- which a "game-"
-- code never is.
GC.AppRuns = {}

-- Everything stored beside a run, keyed by its code, that goes when the run goes (Adopt, Remove).
-- A list of names, not of the stores themselves: whichever store is nil would leave a hole in an
-- array constructor, and ipairs stops dead at the first one, skipping every store after it.
local PER_RUN = { "runCaps", "runsArchived", "runSplits", "runNotices", "runLineCaps", "runFavourites" }

local function num(v) return type(v) == "number" and v or nil end
local function itemLevel(v)
  local n = num(v)
  return (n and n > 0 and n < math.huge and n == math.floor(n)) and n or nil
end

-- The realm a hit was seen on (v3). A line bound to another realm is still a line -- the auction
-- house search simply finds nothing for it there -- so the pair is carried and the caller decides
-- what to say about it. Either half may be missing; neither half present is no realm at all.
local function copyRealm(raw)
  if type(raw) ~= "table" then return nil end
  local id = num(raw.id)
  local name = type(raw.n) == "string" and raw.n ~= "" and raw.n or nil
  if not (id or name) then return nil end
  return { id = id, n = name }
end

-- The recipe that crafts this line's item (v3): `r` the recipe id, `n` how many units one craft
-- yields, `c` what one craft's reagents cost at the region's prices when the run was fetched, and
-- `i` the reagents themselves. Copied FIELD BY FIELD, not referenced: the companion rewrites its
-- global wholesale on every sync, while a run in SavedVariables outlives it, and a stored run
-- that pointed into that table would change under the player. A recipe yielding nothing, or
-- naming no reagent, is dropped -- there is nothing the tab could do with it.
local function copyCraft(raw)
  if type(raw) ~= "table" then return nil end
  local craftedQty = num(raw.n)
  if not craftedQty or craftedQty <= 0 then return nil end
  local reagents = {}
  for _, entry in ipairs(type(raw.i) == "table" and raw.i or {}) do
    local id, qty = num(entry.i), num(entry.q)
    if id and qty and qty > 0 then
      reagents[#reagents + 1] = {
        i = id, q = qty, n = type(entry.n) == "string" and entry.n or nil,
        v = entry.v == true, u = num(entry.u), vu = num(entry.vu),
      }
    end
  end
  if #reagents == 0 then return nil end
  return { r = num(raw.r), n = craftedQty, c = num(raw.c) or 0, i = reagents }
end

-- The versions of an item a line buys (`ver`, HERO plan 13.11): bonus keys
-- (Core/ForeverGear.lua's BonusKey: "12718", "0", "6654.12729"), comma-separated, sorted, at most
-- VER_MAX characters. Absent means any version, as every line before it; the HERO tab pins the
-- versions it picked, so "Add" never buys "... of the Owl" for a "... of the Monkey"; an import on
-- WoW: Forever pins the random suffixes a TSM group names. Junk reads as absent: there is no
-- version in it to keep. A list of versions too long for VER_MAX keeps the ones that fit, in order,
-- and never reads as any version: a version left out is one not bought, never one bought by
-- mistake. 160 holds 26 five-digit bonus IDs; the most versions of one item a browse listed is 24
-- (Carving Knife, probe 08.11).
local VER_MAX = 160
local function verKeys(ver)
  if type(ver) ~= "string" or ver == "" then return nil end
  local keys, seen = {}, {}
  for key in ver:gmatch("[^,]+") do
    if not key:match("^%d[%d%.]*$") then return nil end
    if not seen[key] then
      seen[key] = true
      keys[#keys + 1] = key
    end
  end
  if #keys == 0 then return nil end
  table.sort(keys)
  local length = #keys[1]
  if length > VER_MAX then return nil end
  for i = 2, #keys do
    length = length + 1 + #keys[i]
    if length > VER_MAX then
      for j = #keys, i, -1 do keys[j] = nil end
      break
    end
  end
  return keys
end

local function copyVer(ver)
  local keys = verKeys(ver)
  return keys and table.concat(keys, ",") or nil
end

-- Two lines of one item made one: the versions of both, or any version when either buys any. A
-- union too long for VER_MAX keeps the first line's versions and as many of the second's as fit:
-- a version left out is one not bought, never one bought by mistake.
local function joinVer(a, b)
  local keys, more = verKeys(a), verKeys(b)
  if not (keys and more) then return nil end
  local seen = {}
  for _, key in ipairs(keys) do seen[key] = true end
  local length = #table.concat(keys, ",")
  for _, key in ipairs(more) do
    if not seen[key] and length + 1 + #key <= VER_MAX then
      seen[key] = true
      keys[#keys + 1] = key
      length = length + 1 + #key
    end
  end
  table.sort(keys)
  return table.concat(keys, ",")
end

--- The versions two lines of one item buy together (`ver`, see verKeys): nil, any version, when
--- either is nil or junk; else their union, at most VER_MAX characters. Every `ver` a list is given
--- is built here: Core/ListStrings.lua and Core/TsmMigrate.lua join the suffixes a TSM group names
--- with it, and UI/BuyAddBox.lua the links shift-clicked into the item box.
GC.AppRuns.JoinVer = joinVer

local function copyLine(raw)
  if type(raw) ~= "table" then return nil end
  local i, q = num(raw.i), num(raw.q)
  if not (i and q) then return nil end
  return {
    i = i, q = q, v = raw.v == true, n = type(raw.n) == "string" and raw.n or nil,
    -- The v2 price fields: `u` the site's own reference price for a unit at the moment the run
    -- was fetched, `vu` what a vendor charges for one, `ch`/`cp` the hour of the day (UTC) the
    -- item is usually cheapest and by how much. Every one is optional -- a v1 file, or a v2 line
    -- the site could not price, simply carries nil and the tab behaves exactly as it did.
    u = num(raw.u), vu = num(raw.vu), ch = num(raw.ch), cp = num(raw.cp),
    -- The v3 fields: `cc` an absolute copper ceiling for one unit (an alert group's own target
    -- price, which is not a percentage of anything), `rl` the realm a hit is bound to, `cr` the
    -- recipe that crafts this item. Optional, like every price field above them.
    cc = num(raw.cc), rl = copyRealm(raw.rl), cr = copyCraft(raw.cr),
    -- The item-level floor of an alert group's gear member (caps fixes 5h): the companion writes
    -- `minIlvl` only when the member has one, so absent is no floor. Only a positive whole number
    -- is a level; anything else drops the floor, never the line.
    minIlvl = itemLevel(raw.minIlvl),
    -- BUY 2.0: `mk` says the route this list was saved from crafts the item itself, at least as
    -- many as the list needs -- a line to craft, never to buy. Only `true` is the flag.
    mk = raw.mk == true or nil,
    -- The versions of the item the line buys (joinVer above); absent, any.
    ver = copyVer(raw.ver),
    -- What the line is called apart from its item, on a list that has the item twice (AddLines): its
    -- progress and its cap are kept under it (lineId). Absent, the item id is.
    id = (type(raw.id) == "string" and raw.id ~= "") and raw.id or nil,
    -- The unit price the player saw in the BUY search when they added the line: its cap while the item
    -- has no market price (Core/BuyRun.lua).
    sp = (num(raw.sp) and raw.sp > 0) and math.floor(raw.sp) or nil,
    -- What the character held of the item when the player added the line by hand (the BUY box,
    -- the auction house search): the line asks for `q` MORE than that. Absent on every list that
    -- is a shopping list for something (the site's, a craft queue's), where what is held counts.
    h = (num(raw.h) and raw.h >= 0) and math.floor(raw.h) or nil,
  }
end

-- A line's own key: its item id, unless it was added beside another line of the same item (AddLines).
local function lineId(line) return line.id or line.i end
GC.AppRuns.LineId = lineId

-- One line per item id, quantities summed. A run is allowed to name the same reagent twice --
-- two recipes on one shopping list do it constantly -- but Core/BuyRun.lua keys its purchase
-- state by item id, so two lines of the same item share one `bought`: buying the first marked
-- the second done, and the second line's quantity could never be bought at all. Merging under-
-- buys nothing; it is the same total, asked for once. The FIRST line keeps the position, the
-- name and the vendor flag: a later duplicate must not be able to turn a line the player can
-- buy into a vendor stop they cannot.
local function mergeLines(rawLines)
  local lines, byItem = {}, {}
  for _, rawLine in ipairs(rawLines) do
    local line = copyLine(rawLine)
    if line then
      local seen = byItem[lineId(line)]
      if seen then
        seen.q = seen.q + line.q
        seen.ver = joinVer(seen.ver, line.ver)
        -- The higher floor of the two: a merge must never lower the level the player asked for.
        if line.minIlvl and (not seen.minIlvl or line.minIlvl > seen.minIlvl) then
          seen.minIlvl = line.minIlvl
        end
      else
        byItem[lineId(line)] = line
        lines[#lines + 1] = line
      end
    end
  end
  return lines
end

local function copyRun(raw, origin)
  if type(raw) ~= "table" then return nil end
  if type(raw.code) ~= "string" or raw.code == "" then return nil end
  if type(raw.lines) ~= "table" then return nil end
  local lines = mergeLines(raw.lines)
  if #lines == 0 then return nil end
  return {
    code = raw.code,
    name = type(raw.name) == "string" and raw.name or nil,
    updatedAt = num(raw.updatedAt) or time(),
    lines = lines,
    origin = origin,
    -- v3 run fields. `k` marks a run that is an alert group's live hits rather than a saved
    -- list; `by` names the owner of a run the player follows; `src` is the plan it came from
    -- ("Cooking 1-100"). All three are the site's to set and the addon's to carry: the tab reads
    -- them, nothing here invents them.
    k = raw.k == "alert" and "alert" or nil,
    by = (type(raw.by) == "string" and raw.by ~= "") and raw.by or nil,
    src = (type(raw.src) == "string" and raw.src ~= "") and raw.src or nil,
  }
end

-- What the site changed about a run the addon already had, or nil when it changed nothing worth
-- saying. Both halves have to differ: `updatedAt` alone moves whenever the site touches the row,
-- and a line set alone cannot move without it. Lines are compared by item id AND quantity, so a
-- recompute that only moved a number is still a changed plan -- with nothing added or removed,
-- which is a shape the band has its own wording for.
--
-- An alert run's lines ARE the alert group's live hits, not a plan: they change on essentially
-- every sync by design, so a notice here would sit permanently on a run that has no plan behind
-- it. The band already has its own wording for an alert run (a hit count) -- see
-- UI/BuyFrame.lua -- so an alert group's hits arriving and expiring is not news for this notice.
local function noticeFor(old, new)
  if new.k == "alert" then return nil end
  if type(old) ~= "table" or (old.updatedAt or 0) == (new.updatedAt or 0) then return nil end
  local before, after = {}, {}
  for _, line in ipairs(old.lines or {}) do before[line.i] = line.q end
  for _, line in ipairs(new.lines or {}) do after[line.i] = line.q end
  local added, removed, changed = 0, 0, false
  for id, qty in pairs(after) do
    if before[id] == nil then
      added, changed = added + 1, true
    elseif before[id] ~= qty then
      changed = true
    end
  end
  for id in pairs(before) do
    if after[id] == nil then removed, changed = removed + 1, true end
  end
  if not changed then return nil end
  return { at = time(), added = added, removed = removed }
end

-- What this character bought against an alert group's hits, minus the hits that are gone. An
-- alert run's lines ARE the group's live hits: one that expired is gone for good, and a later
-- hit for the same item is a different lot at a different price, which starts from nothing
-- bought. Nothing else ever prunes `buyProgress` -- it is keyed by the run code, and an alert
-- group's code does not change -- so without this a hit that came back would arrive already
-- part bought, against gold spent days ago on a lot nobody can see any more. Every character's
-- copy goes together: the score is per character, the expiry is not.
--
-- A saved list is left alone. Its lines are a plan the site recomputes, not hits: a line that
-- went today is one the player may put back tomorrow, and the run's score is still the run's.
local function pruneAlertProgress(db, run)
  if run.k ~= "alert" or type(db.buyProgress) ~= "table" then return end
  local live = {}
  for _, line in ipairs(run.lines) do live[line.i] = true end
  for _, byChar in pairs(db.buyProgress) do
    local forRun = type(byChar) == "table" and byChar[run.code] or nil
    if type(forRun) == "table" then
      for itemID in pairs(forRun) do
        if not live[itemID] then forRun[itemID] = nil end
      end
    end
  end
end

-- Reads `_G.GoldCap_AppRuns` (see this file's header for the shape and where it comes from)
-- and, when it is both well-formed and strictly newer than what is already stored, replaces
-- every "app" run in `GC.db.runs` with the ones it carries and stamps `GC.db.runsMeta`.
-- Anything malformed -- a bad version, a run with no code, a line with no item id -- is
-- dropped silently rather than repaired: same contract as AppLedger.Adopt, because the
-- companion is optional and a partly-broken write should not block the parts that are fine.
-- Returns whether it actually adopted anything, so a caller (none yet; kept for parity with
-- the interface and for a future "companion synced" toast) can tell a no-op from a real sync.
function GC.AppRuns.Adopt()
  local raw = _G.GoldCap_AppRuns
  -- v1, v2 and v3 are the same file; v2 lines carry prices and v3 lines carry a cap, a realm and
  -- a recipe (see copyLine). An unknown version is refused rather than half-read: a field this
  -- build does not know the meaning of is not a field it may guess at.
  if type(raw) ~= "table" or (raw.v ~= 1 and raw.v ~= 2 and raw.v ~= 3) then return false end
  if type(raw.generatedAt) ~= "number" then return false end
  if type(raw.runs) ~= "table" then return false end

  local db = GC.db
  if type(db) ~= "table" then return false end
  db.runsMeta = db.runsMeta or {}
  if raw.generatedAt <= (db.runsMeta.generatedAt or 0) then return false end

  local kept = {}
  for code, run in pairs(db.runs or {}) do
    if run.origin == "paste" or run.origin == "game" then kept[code] = run end
  end
  if type(db.runNotices) ~= "table" then db.runNotices = {} end
  for _, rawRun in ipairs(raw.runs) do
    local run = copyRun(rawRun, "app")
    if run then
      -- When the site's prices on these lines were fetched: a WoW: Forever crowd price seen after
      -- this moment is the fresher look and wins over a line's own `u` (Core/BuyRun.lua).
      run.pricedAt = raw.generatedAt
      -- Compared against what this code held BEFORE the replacement: `db.runs` is still the
      -- previous generation here, and a paste is never compared -- the site did not write it,
      -- so it has nothing to say about it having changed.
      local old = db.runs and db.runs[run.code] or nil
      if old and old.origin == "app" then
        local notice = noticeFor(old, run)
        if notice then db.runNotices[run.code] = notice end
      end
      pruneAlertProgress(db, run)
      kept[run.code] = run
    end
  end

  db.runs = kept
  -- A run the site deleted takes every per-run setting with it, and its place in the player's
  -- order. Nothing else would ever clear them, and a code the site later reuses would come back
  -- carrying a cap, a split or a notice nobody chose for it (PER_RUN says why it names fields).
  for _, field in ipairs(PER_RUN) do
    local store = db[field]
    if type(store) == "table" then
      for code in pairs(store) do
        if not kept[code] then store[code] = nil end
      end
    end
  end
  if type(db.runOrder) == "table" then
    for i = #db.runOrder, 1, -1 do
      if not kept[db.runOrder[i]] then table.remove(db.runOrder, i) end
    end
  end
  -- ...and a notice the band has already stopped showing goes with it. A notice is a claim about
  -- today (UI/BuyFrame.lua drops one a day old), so a run the site keeps sending would otherwise
  -- hold one that nobody will ever be shown again, in SavedVariables, for as long as it exists.
  for code, notice in pairs(db.runNotices) do
    local at = type(notice) == "table" and tonumber(notice.at) or nil
    if not at or (time() - at) >= 86400 then db.runNotices[code] = nil end
  end
  db.runsMeta = { generatedAt = raw.generatedAt }
  return true
end

local function archivedSet()
  local db = GC.db
  if type(db) ~= "table" then return nil end
  if type(db.runsArchived) ~= "table" then db.runsArchived = {} end
  return db.runsArchived
end

--- Whether this run has been put away. The flag lives beside the runs rather than on them,
--- because Adopt() replaces every "app" run wholesale on each sync and a flag stored on the run
--- itself would be handed back to the picker by the next one.
function GC.AppRuns.IsArchived(code)
  local set = archivedSet()
  return (set ~= nil and code ~= nil and set[code] == true) or false
end

--- Whether this run is an alert group's live hits rather than a saved list. The site owns it
--- entirely: it appears when the group has hits and goes when it does not, so there is nothing
--- here for the player to archive or remove.
function GC.AppRuns.IsAlert(code)
  local run = GC.AppRuns.Get(code)
  return (run ~= nil and run.k == "alert") or false
end

--- Whether this run belongs to somebody else and the player merely follows it. Same answer for
--- the same reason: Unfollow lives on goldcap.gg, and a local Remove would only last until the
--- next sync brought it back.
function GC.AppRuns.IsShared(code)
  local run = GC.AppRuns.Get(code)
  return (run ~= nil and type(run.by) == "string" and run.by ~= "") or false
end

--- Puts a run away, or takes it back out. Restoring CLEARS the entry rather than storing false,
--- so an unarchived run leaves nothing behind in SavedVariables to explain later.
function GC.AppRuns.SetArchived(code, archived)
  local set = archivedSet()
  if not set or type(code) ~= "string" or code == "" then return false end
  -- Neither an alert run nor a followed one may be put away: the site decides whether they are
  -- there at all, and a run that came back on the next sync with a stale flag on it would go
  -- straight into the Archived section unseen. Clearing a flag is always allowed, so one left
  -- behind by an older build has a way out.
  if archived and (GC.AppRuns.IsAlert(code) or GC.AppRuns.IsShared(code)) then return false end
  set[code] = archived and true or nil
  return true
end

-- The player's order over the default one: favourites first, then every list where the player
-- moved it (`runOrder`), then any list never placed -- a new one, or one the site added since --
-- in the default order after them.
local function playerOrder(base)
  local db = GC.db
  local order = type(db.runOrder) == "table" and db.runOrder or {}
  local rank = {}
  for i, code in ipairs(order) do
    if rank[code] == nil then rank[code] = i end
  end
  local keyed = {}
  for i, run in ipairs(base) do
    keyed[i] = { run = run, fav = GC.AppRuns.IsFavourite(run.code) and 0 or 1, rank = rank[run.code] or (#order + i) }
  end
  table.sort(keyed, function(a, b)
    if a.fav ~= b.fav then return a.fav < b.fav end
    return a.rank < b.rank
  end)
  local out = {}
  for i, k in ipairs(keyed) do out[i] = k.run end
  return out
end

-- Own app runs, then followed ones, then the player's own (made in the game or pasted), then
-- alert groups; each group newest first -- the player's own by when they were made, since adding an
-- item must not move a list. The player's favourites and order (playerOrder) then sit over all of
-- it but the alert groups, which stay last. `opts.archived` asks for the other half instead -- the
-- runs that have been put away -- because the picker and the menu's archived section each want
-- exactly one of the two.
function GC.AppRuns.List(opts)
  local wantArchived = type(opts) == "table" and opts.archived == true
  local db = GC.db
  if type(db) ~= "table" or type(db.runs) ~= "table" then return {} end
  local own, shared, localRuns, alerts = {}, {}, {}, {}
  for _, run in pairs(db.runs) do
    if GC.AppRuns.IsArchived(run.code) == wantArchived then
      if run.k == "alert" then
        alerts[#alerts + 1] = run
      elseif run.origin == "paste" or run.origin == "game" then
        localRuns[#localRuns + 1] = run
      elseif type(run.by) == "string" and run.by ~= "" then
        shared[#shared + 1] = run
      else
        own[#own + 1] = run
      end
    end
  end
  local function newestFirst(a, b)
    local x, y = a.createdAt or a.updatedAt or 0, b.createdAt or b.updatedAt or 0
    if x ~= y then return x > y end
    return tostring(a.code) < tostring(b.code)
  end
  table.sort(own, newestFirst)
  table.sort(shared, newestFirst)
  table.sort(localRuns, newestFirst)
  table.sort(alerts, newestFirst)
  local result = {}
  -- Own lists first, then the ones the player follows, then their own pastes, then the alert
  -- groups: the picker reads as "yours, then other people's, then what your alerts found", and
  -- a first visit (UI/BuyFrame.lua's ensureRun takes the first) never lands on somebody else's.
  for _, bucket in ipairs({ own, shared, localRuns }) do
    for _, run in ipairs(bucket) do result[#result + 1] = run end
  end
  if not wantArchived then result = playerOrder(result) end
  for _, run in ipairs(alerts) do result[#result + 1] = run end
  return result
end

-- What a vendor charges for one of an item, whole copper, when any list the player holds marks it
-- a vendor stop (`v`) and carries the vendor's price (`vu`) -- on the line itself or on a reagent
-- of the recipe attached to a line. The newest list that says so wins. nil when none does: a
-- price on a line that is not a vendor stop is a ceiling for the auction house, not what a
-- merchant sells it for. Craft costing prices a vendor reagent it never saw bought with this.
function GC.AppRuns.VendorUnitFor(itemID)
  local db = GC.db
  if type(db) ~= "table" or type(db.runs) ~= "table" or type(itemID) ~= "number" then return nil end
  local best, bestAt
  local function offer(run, unit)
    if type(unit) == "number" and unit > 0 and unit == math.floor(unit)
        and (not bestAt or (run.updatedAt or 0) > bestAt) then
      best, bestAt = unit, run.updatedAt or 0
    end
  end
  for _, run in pairs(db.runs) do
    for _, line in ipairs(type(run.lines) == "table" and run.lines or {}) do
      if line.i == itemID and line.v == true then offer(run, line.vu) end
      for _, reagent in ipairs(type(line.cr) == "table" and type(line.cr.i) == "table" and line.cr.i or {}) do
        if reagent.i == itemID and reagent.v == true then offer(run, reagent.vu) end
      end
    end
  end
  return best
end

function GC.AppRuns.Get(code)
  local db = GC.db
  if type(db) ~= "table" or type(db.runs) ~= "table" then return nil end
  return db.runs[code]
end

-- djb2, folded into 32 bits with plain arithmetic (Lua 5.1 has no bitwise operators) --
-- not cryptographic, just a stable 8-hex-digit fingerprint so two different pastes with no
-- code of their own don't collide onto the same run slot.
local function hash8(str)
  local h = 5381
  for i = 1, #str do
    h = (h * 33 + str:byte(i)) % 4294967296
  end
  -- In two 16-bit halves: WoW's string.format stores a %x argument as a 32-bit signed integer and
  -- raises on anything from 2^31 up -- half of all hashes, so half of the site's code-less strings
  -- failed to import (review). Same eight digits as "%08x" of the whole would give.
  return ("%04x%04x"):format(math.floor(h / 65536), h % 65536)
end

local function decodeURIComponent(s)
  return (s:gsub("%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

-- Parses `GCR1;<code>;<uri-encoded name>;<itemId>=<qty>[=v][@usual][~vendorUnit],...` -- the
-- manual-paste twin of the companion's `GoldCap_AppRuns` global, for a player without the
-- companion running. The suffixes may come in any order and any of them may be absent. A
-- pasted run never carries per-line names (the string has none to carry): UI/ImportDialog.lua
-- and whatever draws the run fall back to the client's own item name for each line.
--
-- ParseRunString hands the run back unsaved (UI/BuyLists.lua adds its lines to a list the player
-- picked); ImportString also stores it into `GC.db.runs` (origin "paste"), the same way a
-- successful GCS1 price import is applied immediately rather than just handed back parsed --
-- there is no second "now save it" step for a manual paste to skip.
function GC.AppRuns.ParseRunString(str)
  if type(str) ~= "string" then return nil, "bad_header" end
  str = str:gsub("%s+", "")
  local code, rawName, rest = str:match("^GCR1;([^;]*);([^;]*);(.*)$")
  if not code then return nil, "bad_header" end

  local parsed = {}
  for token in rest:gmatch("[^,]+") do
    local id, qty, suffix = token:match("^(%d+)=(%d+)(.*)$")
    if id then
      -- Suffixes in any order: `=v` marks a vendor stop, `@n` the site's usual unit price, `~n`
      -- the vendor's. Each recognised piece is struck out and whatever is left must be empty --
      -- a token with anything else in it is a typo, not a line, and is dropped exactly as an
      -- unparseable token always was.
      local leftover = suffix:gsub("=v", ""):gsub("@%d+", ""):gsub("~%d+", "")
      if leftover == "" then
        parsed[#parsed + 1] = {
          i = tonumber(id), q = tonumber(qty),
          v = suffix:find("=v", 1, true) ~= nil,
          u = tonumber(suffix:match("@(%d+)")),
          vu = tonumber(suffix:match("~(%d+)")),
        }
      end
    end
  end
  -- Same merge Adopt does, for the same reason (see mergeLines): a pasted string can name one
  -- item twice just as easily as the companion's file can.
  local lines = mergeLines(parsed)
  if #lines == 0 then return nil, "no_lines" end

  if code == "" then code = "paste-" .. hash8(rest) end
  local name = decodeURIComponent(rawName)
  if name == "" then name = nil end

  return { code = code, name = name, updatedAt = time(), lines = lines, origin = "paste" }
end

function GC.AppRuns.ImportString(str)
  local run, err = GC.AppRuns.ParseRunString(str)
  if not run then return nil, err end
  local db = GC.db
  if type(db) == "table" then
    db.runs = db.runs or {}
    db.runs[run.code] = run
    -- A paste is the player asking for this run now; a flag left over from archiving an
    -- earlier copy would drop the fresh one straight into the Archived section unseen.
    if type(db.runsArchived) == "table" then db.runsArchived[run.code] = nil end
  end
  return run
end

-- Forgets a run. Any origin is accepted, but an "app" run is the companion's mirror of a list
-- on goldcap.gg and Adopt() brings it back on the next sync -- the caller decides whether to
-- offer that (UI/BuyLists.lua offers it for the player's own lists only, as Delete).
function GC.AppRuns.Remove(code)
  local db = GC.db
  if type(db) ~= "table" or type(db.runs) ~= "table" or type(code) ~= "string" then return false end
  if not db.runs[code] then return false end
  -- An alert run and a followed run are the site's: Unfollow and the alert group itself live on
  -- goldcap.gg, and removing one here would last exactly until the next sync.
  if GC.AppRuns.IsAlert(code) or GC.AppRuns.IsShared(code) then return false end
  db.runs[code] = nil
  -- Everything stored beside the run goes with it, for the same reason Adopt prunes: nothing
  -- else would.
  for _, field in ipairs(PER_RUN) do
    local store = db[field]
    if type(store) == "table" then store[code] = nil end
  end
  if type(db.runOrder) == "table" then
    for i = #db.runOrder, 1, -1 do
      if db.runOrder[i] == code then table.remove(db.runOrder, i) end
    end
  end
  return true
end

-- ---------------------------------------------------------------------------
-- The player's own lists (BUY 2.0): made in the game and kept in SavedVariables, beside the
-- pasted ones. GoldCapDB.runs holds them like any run; `runFavourites` (code -> true) and
-- `runOrder` (codes, the player's order) hold what the player decided about every list.
-- ---------------------------------------------------------------------------

-- The one list a 0.17 build could make in the game, before a player could have more than one.
local OLD_QUICK = "quick"

--- Whether a run is the player's own -- made in the game or pasted -- rather than goldcap.gg's.
--- Takes the run or its code.
function GC.AppRuns.IsLocal(runOrCode)
  local run = type(runOrCode) == "table" and runOrCode or GC.AppRuns.Get(runOrCode)
  return type(run) == "table" and (run.origin == "game" or run.origin == "paste")
end

--- What a run is called on screen: its own name; "List N" in the player's language for a list made
--- in the game that has none; its code otherwise -- never an invented label.
function GC.AppRuns.Label(run)
  if type(run) ~= "table" then return "" end
  if type(run.name) == "string" and run.name ~= "" then return run.name end
  if run.origin == "game" and type(run.num) == "number" then return (GC.L["List %d"]):format(run.num) end
  return run.code or "?"
end

local function labelTaken(label, except)
  local db = GC.db
  for code, run in pairs(type(db) == "table" and type(db.runs) == "table" and db.runs or {}) do
    if code ~= except and GC.AppRuns.Label(run) == label then return true end
  end
  return false
end

-- The smallest N no other list is called "List N" by, so a new list is never a second "List 2".
local function nextNumber(except)
  local n = 1
  while labelTaken((GC.L["List %d"]):format(n), except) do n = n + 1 end
  return n
end

function GC.AppRuns.NextNumber() return nextNumber(nil) end

local function cleanName(name)
  if type(name) ~= "string" then return nil end
  name = name:gsub("%c", " "):gsub("^%s+", ""):gsub("%s+$", "")
  return name ~= "" and name or nil
end

--- Makes a list in the game, named `name` or "List N", holding `lines` ({ i, q }, one per item) or
--- nothing yet. Returns the run.
function GC.AppRuns.NewList(name, lines)
  local db = GC.db
  if type(db) ~= "table" then return nil end
  if type(db.runs) ~= "table" then db.runs = {} end
  -- A code no list ever had: what was bought, its caps and its ledger rows are filed under it, and a
  -- deleted list's must never be handed to a new one. Never the site's eight letters and digits
  -- either, so the companion leaves it off the rows it uploads.
  local seq = math.max(0, math.floor(tonumber(db.listSeq) or 0))
  repeat seq = seq + 1 until db.runs["game-" .. seq] == nil
  db.listSeq = seq
  name = cleanName(name)
  local now = time()
  local run = {
    code = "game-" .. seq, origin = "game", name = name, num = (not name) and nextNumber() or nil,
    createdAt = now, updatedAt = now, lines = mergeLines(lines or {}),
  }
  db.runs[run.code] = run
  return run
end

--- Names one of the player's own lists; an empty name puts "List N" back. A goldcap.gg list is
--- renamed on goldcap.gg -- the next sync would undo it here.
function GC.AppRuns.Rename(code, name)
  local run = GC.AppRuns.Get(code)
  if not GC.AppRuns.IsLocal(run) then return false end
  name = cleanName(name)
  if run.origin == "game" and name == nil then
    run.name = nil
    if not (run.num and not labelTaken((GC.L["List %d"]):format(run.num), code)) then
      run.num = nextNumber(code)
    end
    return true
  end
  -- Typing the default back is keeping the default, which then follows the player's language.
  if run.origin == "game" and run.num and name == (GC.L["List %d"]):format(run.num) then name = nil end
  run.name = name
  return true
end

function GC.AppRuns.IsFavourite(code)
  local db = GC.db
  return type(db) == "table" and type(db.runFavourites) == "table" and code ~= nil
    and db.runFavourites[code] == true
end

--- Pins a list to the top of the picker and the column, or takes the pin off. An alert group's live
--- hits come and go with the group, and stay where the site puts them: after every list.
function GC.AppRuns.SetFavourite(code, on)
  local db = GC.db
  local run = GC.AppRuns.Get(code)
  if not run or run.k == "alert" then return false end
  if type(db.runFavourites) ~= "table" then db.runFavourites = {} end
  db.runFavourites[code] = on and true or nil
  return true
end

-- The lists the player orders, in the order they are shown: every live one but the alert groups.
local function ordered()
  local out = {}
  for _, run in ipairs(GC.AppRuns.List()) do
    if run.k ~= "alert" then out[#out + 1] = run end
  end
  return out
end

local function indexOf(list, code)
  for i, run in ipairs(list) do
    if run.code == code then return i end
  end
  return nil
end

--- Whether `code` can move one place up (-1) or down (+1): favourites move among favourites, the
--- rest among the rest.
function GC.AppRuns.CanMove(code, delta)
  local list = ordered()
  local i = indexOf(list, code)
  local other = i and list[i + delta] or nil
  return other ~= nil and GC.AppRuns.IsFavourite(other.code) == GC.AppRuns.IsFavourite(code)
end

--- Moves a list one place, and keeps the whole order as the player now sees it.
function GC.AppRuns.Move(code, delta)
  if not GC.AppRuns.CanMove(code, delta) then return false end
  local list = ordered()
  local i = indexOf(list, code)
  list[i], list[i + delta] = list[i + delta], list[i]
  local order = {}
  for n, run in ipairs(list) do order[n] = run.code end
  GC.db.runOrder = order
  return true
end

--- Adds lines ({ i, q, ver?, sp? }) to one of the player's own lists: the line that buys the same
--- versions of the item grows by the quantity, anything else goes at the end as a line of its own, so
--- "of Power" and "of Defense" added one after the other are one of each, each with its own cap and its
--- own count. They were one line, "(2 versions) ×2", which two of either filled (owner's recording,
--- 22.12). Returns the run, how many lines were given and each one's key (lineId), or nil.
function GC.AppRuns.AddLines(code, lines)
  local run = GC.AppRuns.Get(code)
  if not GC.AppRuns.IsLocal(run) then return nil end
  local keys = {}
  for _, raw in ipairs(lines or {}) do
    local line = copyLine(raw)
    if line then
      local have, used, twin = nil, {}, false
      for _, l in ipairs(run.lines) do
        used[lineId(l)] = true
        if l.i == line.i then
          twin = true
          if l.ver == line.ver then have = have or l end
        end
      end
      if have then
        -- More of a line that never said what was held: what covered it until now still does, and
        -- the rest of what is held is the player's own stock, which the units added are not for.
        if line.h and not have.h then have.h = math.max(line.h - have.q, 0) end
        have.q = have.q + line.q
        if line.minIlvl and (not have.minIlvl or line.minIlvl > have.minIlvl) then have.minIlvl = line.minIlvl end
        if line.sp and (not have.sp or line.sp > have.sp) then have.sp = line.sp end
      else
        line.id = nil
        if twin then
          local id = ("%d/%s"):format(line.i, line.ver or "any")
          while used[id] do id = id .. "+" end
          line.id = id
        end
        run.lines[#run.lines + 1] = line
      end
      keys[#keys + 1] = lineId(have or line)
    end
  end
  if #keys > 0 then run.updatedAt = time() end
  -- Added to, it is the player's list now: never left in the Archived section unseen.
  local db = GC.db
  if type(db.runsArchived) == "table" then db.runsArchived[code] = nil end
  return run, #keys, keys
end

function GC.AppRuns.AddLine(code, itemID, qty)
  if type(itemID) ~= "number" or itemID <= 0 then return nil end
  qty = (type(qty) == "number" and qty > 0) and math.floor(qty) or 1
  return (GC.AppRuns.AddLines(code, { { i = itemID, q = qty } }))
end

--- Takes one line (its key, lineId) off one of the player's own lists. The list stays, empty or not:
--- the player made it, and Delete is how it goes.
function GC.AppRuns.RemoveLine(code, id)
  local run = GC.AppRuns.Get(code)
  if not GC.AppRuns.IsLocal(run) then return false end
  for i, line in ipairs(run.lines) do
    if lineId(line) == id then
      table.remove(run.lines, i)
      run.updatedAt = time()
      return true
    end
  end
  return false
end

-- What every character's BUY progress counts as bought for the line `itemID` (its key) of `code` goes down by
-- `by`, and what it cost with it, in proportion; nothing left is no entry.
local function lowerBought(db, code, itemID, by)
  if type(db.buyProgress) ~= "table" then return end
  for _, byChar in pairs(db.buyProgress) do
    local forRun = type(byChar) == "table" and byChar[code] or nil
    local saved = type(forRun) == "table" and forRun[itemID] or nil
    local bought = type(saved) == "table" and tonumber(saved.bought) or nil
    if bought then
      local left = math.max(0, bought - by)
      if left == 0 then
        forRun[itemID] = nil
      else
        saved.spent = math.floor((tonumber(saved.spent) or 0) * left / bought)
        saved.bought = left
      end
    end
  end
end

--- Replaces the lines of a list made in the game with `lines` ({ i, q, h?, v?, vu?, ver?, cc?, minIlvl? },
--- one per item): the craft queue's list (UI/CraftQueueView.lua), which follows the queue, and a group moved
--- from TSM again (Services/TsmMove.lua), whose prices and levels move too. Code, name, caps and
--- place stay. Where a line now asks for fewer, or went, what each character bought for it goes
--- down by as much: BUY buys a line's need less the larger of what it sees held and what it bought
--- for the list (Core/BuyRun.lua), and the units the list no longer asks for are ones a craft used,
--- which counted as bought would keep BUY from buying what is still short. A line that asks for more
--- keeps what was bought for it, held or still in the mailbox. keepBought: a list whose lines ask for
--- fewer because the player took a piece off (the HERO tab's), where nothing was used: what was
--- bought stays bought. Returns the run and whether a line changed, or nil for any other list.
function GC.AppRuns.SetLines(code, lines, keepBought)
  local run = GC.AppRuns.Get(code)
  if not (type(run) == "table" and run.origin == "game") then return nil end
  local fresh = mergeLines(lines or {})
  local old, asked = {}, {}
  for _, line in ipairs(type(run.lines) == "table" and run.lines or {}) do old[lineId(line)] = line end
  local changed = #fresh ~= #(run.lines or {})
  for _, line in ipairs(fresh) do
    local was = old[lineId(line)]
    asked[lineId(line)] = line.q
    if not (was and was.q == line.q and was.h == line.h and was.v == line.v and was.vu == line.vu
        and was.ver == line.ver and was.cc == line.cc and was.minIlvl == line.minIlvl) then
      changed = true
    end
  end
  if not changed then return run, false end
  run.lines, run.updatedAt = fresh, time()
  if keepBought then return run, true end
  for itemID, was in pairs(old) do
    local by = (tonumber(was.q) or 0) - (asked[itemID] or 0)
    if by > 0 then lowerBought(GC.db, code, itemID, by) end
  end
  return run, true
end

--- A 0.17 quick list becomes a list made in the game, "List N", in place: same code, so its lines,
--- its caps, what was bought on it and the BUY tab's choice of it all stay where they are.
function GC.AppRuns.Migrate()
  local db = GC.db
  if type(db) ~= "table" or type(db.runs) ~= "table" then return false end
  local run = db.runs[OLD_QUICK]
  if type(run) ~= "table" or run.quick ~= true then return false end
  run.quick = nil
  run.origin = "game"
  run.num = run.num or nextNumber(OLD_QUICK)
  run.createdAt = run.createdAt or run.updatedAt
  return true
end
