local _, GC = ...

-- Which game client this is. WoW: Forever reports WOW_PROJECT_ID 1, the same as retail, so
-- the interface number is the only reliable tell: retail's are six digits (120100), every
-- other client is below (Classic Era 11508, Anniversary 20505, MoP Classic 50500, Forever
-- 16001). The passport is written into GoldCapDB.client on every load; the companion sends
-- it with every upload and keeps another game's files away from the retail routes
-- (docs/companion/AGENTS.md "Client passport").
GC.Game = GC.Game or {}
GC.Game.RETAIL_MIN_INTERFACE = 100000

local function defaultApi()
  return { GetBuildInfo = _G.GetBuildInfo, GetCurrentRegion = _G.GetCurrentRegion }
end

function GC.Game.Passport(api)
  api = api or defaultApi()
  if type(api.GetBuildInfo) ~= "function" then return nil end
  local ok, version, build, _, toc = pcall(api.GetBuildInfo)
  if not ok or type(toc) ~= "number" or type(version) ~= "string" or build == nil then return nil end
  local regionId
  if type(api.GetCurrentRegion) == "function" then
    local rok, region = pcall(api.GetCurrentRegion)
    if rok and type(region) == "number" then regionId = region end
  end
  return { interface = toc, build = version .. "." .. tostring(build), regionId = regionId }
end

function GC.Game.IsRetail(passport)
  if passport == nil then return true end
  return passport.interface >= GC.Game.RETAIL_MIN_INTERFACE
end

-- WoW: Forever's interface numbers (16001 in the beta). A range, not one value: the number
-- moves with every Forever patch, the way retail's does.
GC.Game.FOREVER_MIN_INTERFACE = 16000
GC.Game.FOREVER_MAX_INTERFACE = 16999

function GC.Game.IsForever(passport)
  if passport == nil or type(passport.interface) ~= "number" then return false end
  return passport.interface >= GC.Game.FOREVER_MIN_INTERFACE and passport.interface <= GC.Game.FOREVER_MAX_INTERFACE
end

-- ---------------------------------------------------------------------------------------------
-- The realm's name. WoW: Forever's client 1.60.1.71037 answers GetRealmName() with "" and
-- GetNormalizedRealmName() with nil (owner's save: the last row with a realm 2026-11-19, the first
-- without 2026-11-21; a player's report the same day). Every row then went out keyed "Name-": the
-- scan's fold had no realm and never uploaded, and the cost batches keyed "Name-Realm" stopped
-- matching ("no cost for N"). The answer, in the order it can be trusted:
--   1. the live API, remembered per server (the GUID's "Player-<server>-…") whenever it answers;
--   2. what it last said on this server;
--   3. the realm this character's own rows in the save were written with, when there is one;
--   4. nil. Never a guess: a region has several realms.
-- The character's own surname is never a realm, whichever of them names it. A player's save held
-- his for one (2026-11-30, US: "Kertain-Calyon" rows, then realmByServer["6928"] = "Calyon" while
-- GetRealmName() answered ""); only the live answer can have put it there first, though no probe
-- caught it. goldcap.gg learned his server under his surname for everyone on it.
-- ---------------------------------------------------------------------------------------------

GC.Game._historyMissed = {}

local function realmApi()
  return {
    GetRealmName = _G.GetRealmName, GetNormalizedRealmName = _G.GetNormalizedRealmName,
    UnitGUID = _G.UnitGUID, UnitName = _G.UnitName, UnitNameUnmodified = _G.UnitNameUnmodified,
    db = function() return GC.db end,
  }
end

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, value = pcall(fn, ...)
  return ok and value or nil
end

local function named(value) return type(value) == "string" and value ~= "" and value or nil end

-- A tail of digits only is a server number (WoW: Forever's "Name Surname-6949"), never a realm.
local function realmLike(value) return named(value) and not value:match("^%d+$") and value or nil end

--- The server number in a player GUID ("Player-6949-00C1ADCA" -> "6949"), or nil.
function GC.Game.ServerId(guid)
  return type(guid) == "string" and guid:match("^Player%-(%d+)%-") or nil
end

-- This character's surname (WoW: Forever), or nil: the second value UnitNameUnmodified or
-- UnitName answers, the tail of a first value that holds the full name, else the saved key's
-- ("Name Surname-6949", charKeyByGuid) while the client does not answer. Retail answers no second
-- value for the player.
local function ownSurname(api, db)
  local sep = GC.Game.SURNAME_SEPARATOR
  for i = 1, 2 do
    local read = i == 1 and api.UnitNameUnmodified or api.UnitName
    if type(read) == "function" then
      local ok, first, surname = pcall(read, "player")
      if ok and named(first) then
        if named(surname) then return surname end
        local at = first:find(sep, 1, true)
        if at then return named(first:sub(at + #sep)) end
        break
      end
    end
  end
  local guid = ask(api.UnitGUID, "player")
  local byGuid = type(db) == "table" and type(db.charKeyByGuid) == "table" and db.charKeyByGuid or nil
  local key = byGuid and guid and byGuid[guid]
  local name = type(key) == "string" and key:match("^(.-)%-%d+$") or nil
  local at = name and name:find(sep, 1, true)
  return at and named(name:sub(at + #sep)) or nil
end

-- The realms this character's own rows were written with ("Name-Realm" in a `char` or
-- `character` field anywhere in the save), when exactly one: two realms under one name are two
-- characters, and neither is a safe answer. "Name-<surname>" is not a realm.
local function fromHistory(db, name, surname)
  if type(db) ~= "table" or not named(name) then return nil end
  local prefix, found, seen = name .. "-", nil, {}
  local function walk(t, depth)
    if depth > 6 or seen[t] then return end
    seen[t] = true
    for key, value in pairs(t) do
      if type(value) == "table" then
        walk(value, depth + 1)
      elseif (key == "char" or key == "character") and type(value) == "string"
          and value:sub(1, #prefix) == prefix and #value > #prefix then
        local realm = realmLike(value:sub(#prefix + 1))
        if realm == surname then realm = nil end
        if realm and found and found ~= realm then found = false end
        if realm and found == nil then found = realm end
      end
    end
  end
  walk(db, 0)
  return found or nil
end

--- This character's realm name, or nil. `api` replaces the client for specs.
function GC.Game.RealmName(api)
  api = api or realmApi()
  local db = api.db and api.db() or nil
  local server = GC.Game.ServerId(ask(api.UnitGUID, "player"))
  local known = type(db) == "table" and type(db.realmByServer) == "table" and db.realmByServer or nil
  local surname = ownSurname(api, db)
  local function realmOf(value)
    local realm = realmLike(value)
    return realm ~= surname and realm or nil
  end
  -- A surname remembered for a server, or kept as its former name, is forgotten.
  if server and surname and known and known[server] == surname then known[server] = nil end
  local wasByServer = type(db) == "table" and type(db.realmWasByServer) == "table" and db.realmWasByServer or nil
  if server and surname and wasByServer and wasByServer[server] == surname then wasByServer[server] = nil end
  local function remember(realm)
    realm = realmOf(realm)
    if realm and server and type(db) == "table" then
      db.realmByServer = db.realmByServer or {}
      -- A realm the client names anew keeps its first name here: old keys carry it (OldCharacterKeys).
      local was = realmOf(db.realmByServer[server])
      if was and was ~= realm then
        db.realmWasByServer = type(db.realmWasByServer) == "table" and db.realmWasByServer or {}
        db.realmWasByServer[server] = db.realmWasByServer[server] or was
      end
      db.realmByServer[server] = realm
    end
    return realm
  end
  local live = realmOf(ask(api.GetRealmName))
  if live then return remember(live) end
  if server and known and named(known[server]) then return known[server] end
  -- The history walk reads the whole save: once a session per server when it finds nothing.
  local missKey = tostring(server)
  if GC.Game._historyMissed[missKey] and not api.fresh then return nil end
  -- The first name only: WoW: Forever's UnitName may answer "Name Surname" in one value.
  local first = named(ask(api.UnitName, "player"))
  local recovered = fromHistory(db, first and first:match("^[^ ]+"), surname)
  -- A realm the save knows for another server is that server's character, not this one's.
  for other, realm in pairs(known or {}) do
    if other ~= server and realm == recovered then recovered = nil end
  end
  if not recovered then
    GC.Game._historyMissed[missKey] = true
    return nil
  end
  return remember(recovered)
end

--- The realm as the client normalizes it for "Name-Realm" whispers and mail (no spaces, no
-- hyphens), or nil: GetNormalizedRealmName when it answers, else RealmName normalized.
function GC.Game.NormalizedRealmName(api)
  api = api or realmApi()
  local live = named(ask(api.GetNormalizedRealmName))
  if live and live ~= ownSurname(api, api.db and api.db() or nil) then return live end
  local realm = GC.Game.RealmName(api)
  return realm and (realm:gsub("[%s%-]", "")) or nil
end

-- ---------------------------------------------------------------------------------------------
-- The character key every ledger row, gold reading, lot and holding carries.
--   Retail: "Name-Realm", as it always was (the bare name while the realm is unknown).
--   WoW: Forever: "Name Surname-<server>". Its client names no realm, but full names are unique in
--   the region and the GUID carries the server number. A key without the surname is handed out but
--   not remembered (the surname may arrive later); a full one is remembered for the session and in
--   the save by GUID, and given back while the client no longer answers (PLAYER_LOGOUT).
-- ---------------------------------------------------------------------------------------------

GC.Game.KEY_MAX_BYTES = 64 -- goldcap.gg cuts `char` there
-- Blizzard's CHARACTERNAME_SURNAME_SEPARATOR (Blizzard_FrameXMLUtil/Camelot/NameUtil.lua).
GC.Game.SURNAME_SEPARATOR = " "

local function keyApi()
  local api = realmApi()
  api.Passport = GC.Game.Passport
  return api
end

-- "Name Surname" as Blizzard's NameUtil.GetUnmodifiedUnitFullName builds it, and whether the
-- surname is in it. The first value may already be the full name.
local function fullName(first, surname)
  if not named(first) then return nil end
  local sep = GC.Game.SURNAME_SEPARATOR
  if first:find(sep, 1, true) then return first, true end
  if named(surname) then return first .. sep .. surname, true end
  return first, false
end

--- The character key, or nil while the client cannot say. `api` replaces the client for specs.
function GC.Game.CharacterKey(api)
  api = api or keyApi()
  if not GC.Game.IsForever(ask(api.Passport)) then
    local name = ask(api.UnitName, "player")
    local realm = GC.Game.RealmName(api)
    return (name and realm) and (name .. "-" .. realm) or name
  end
  local db = api.db and api.db() or nil
  local guid = ask(api.UnitGUID, "player")
  local byGuid = type(db) == "table" and type(db.charKeyByGuid) == "table" and db.charKeyByGuid or nil
  local server = GC.Game.ServerId(guid)
  -- UnitNameUnmodified first (the name as it is, not as a setting shows it), UnitName when it has
  -- no answer.
  local first, surname
  for _, read in ipairs({ api.UnitNameUnmodified, api.UnitName }) do
    if type(read) == "function" then
      local ok, a, b = pcall(read, "player")
      if ok and named(a) then first, surname = a, b break end
    end
  end
  local name, full = fullName(first, surname)
  local key = (name and server and #server <= 10 and not name:find("-", 1, true)) and (name .. "-" .. server) or nil
  if key and #key > GC.Game.KEY_MAX_BYTES then key = nil end
  if key and full then
    GC.Game._charKey = key
    if type(db) == "table" and (not byGuid or byGuid[guid] ~= key) then
      db.charKeyByGuid = byGuid or {}
      db.charKeyByGuid[guid] = key
    end
    return key
  end
  local saved = byGuid and guid and byGuid[guid]
  if saved then GC.Game._charKey = saved end
  return saved or GC.Game._charKey or key
end

-- ---------------------------------------------------------------------------------------------
-- Moving a character's rows to a new key. Where the save holds the key:
--   - a `char` or `character` field (ledger, gold, lots, acquisitions, returns seen, deposits posts),
--     and a holdings send's `from` and `to`: this region's, or with no region;
--   - a table keyed "X", "X<region>" or "X\1<region>" (craft.chars, mailStock.chars, holdings.chars,
--     buyProgress, hoard.room, foreverDeposits.streaks, forever.heroChars);
--   - a string that starts "<region>\1X\1": a scope key (GC.Acquisitions.ScopeKey) as a table key
--     (acquisitionActivity) or a `scopeKey` field, and a mail occurrence's `identity`, which must
--     move with its `char` or a mail still in the box is read as a new one.
-- Never the `key` of a ledger row, nor the keys that point at one (evidence, consumption): the
-- Companion knows a row it sent by its `key`, and a new one would go up as a second row.
-- realmSalesReconciled loses the old keys' marks: the sales are offered again under the new key,
-- and ReconcileSale answers a sale it consumed before with "duplicate".
-- A key without a hyphen (a bare "Name") is a word other tables may hold, so it moves only in the
-- tables above that are keyed by character.
-- ---------------------------------------------------------------------------------------------

GC.Game.CHAR_TABLES = { "craft.chars", "mailStock.chars", "holdings.chars", "buyProgress", "hoard.room",
  "foreverDeposits.streaks", "forever.heroChars" }

local function charTables(db)
  local set = {}
  for _, path in ipairs(GC.Game.CHAR_TABLES) do
    local t = db
    for part in path:gmatch("[^.]+") do t = type(t) == "table" and t[part] or nil end
    if type(t) == "table" then set[t] = true end
  end
  return set
end

-- `into` takes `from`'s fields, except that a `firstSeenAt` keeps the earlier stamp and another
-- `...At` the later one.
local function merge(into, from)
  for k, v in pairs(from) do
    local old = into[k]
    if type(k) == "string" and type(v) == "number" and type(old) == "number" and k:match("At$") then
      into[k] = (k == "firstSeenAt") and math.min(old, v) or math.max(old, v)
    else
      into[k] = v
    end
  end
end

--- Moves what was written under the keys in `olds` (oldest first) to `new`, in `region`. A key that
--- already has its twin under `new` is merged into it, the old side winning (the later old key over
--- the earlier); with `newWins`, what `new` held before the move wins over every old key instead.
--- Returns how many it rewrote; nothing is written when there is nothing to move.
function GC.Game.RenameCharacter(db, olds, new, region, newWins)
  if type(db) ~= "table" or type(olds) ~= "table" or not named(new) then return 0 end
  local rank, scoped, fixed, seen = {}, {}, 0, {}
  local suffix = named(region)
  for i, old in ipairs(olds) do
    if named(old) and old ~= new then
      rank[old] = i
      if suffix then scoped[suffix .. "\1" .. old .. "\1"] = i end
    end
  end
  local newScope = suffix and (suffix .. "\1" .. new .. "\1")
  local function rescoped(value)
    if type(value) ~= "string" or not newScope then return nil end
    local head = value:match("^[^\1]*\1[^\1]*\1")
    local i = head and scoped[head]
    return i and (newScope .. value:sub(#head + 1)), i
  end
  local tails = suffix and { "", suffix, "\1" .. suffix } or { "" }
  local tables = charTables(db)
  -- Where table key `key` of `t` moves, and the rank of the old key it names.
  local function movedKey(t, key)
    if type(key) ~= "string" then return nil end
    for _, tail in ipairs(tails) do
      local base = key:sub(1, #key - #tail)
      if key:sub(#base + 1) == tail and rank[base] and (tables[t] or base:find("-", 1, true)) then
        return new .. tail, rank[base]
      end
    end
    return rescoped(key)
  end
  local function walk(t, depth)
    if depth > 6 or seen[t] then return end
    seen[t] = true
    local sameRegion = t.region == nil or region == nil or t.region == region
    local moves = {}
    for key, value in pairs(t) do
      local to, at = movedKey(t, key)
      if to then moves[#moves + 1] = { key, to, at } end
      if type(value) == "table" then
        walk(value, depth + 1)
      elseif sameRegion and rank[value] and (key == "char" or key == "character"
          or ((key == "from" or key == "to") and value:find("-", 1, true))) then
        t[key] = new
        fixed = fixed + 1
      elseif key == "scopeKey" or key == "identity" then
        local moved = rescoped(value)
        if moved then t[key], fixed = moved, fixed + 1 end
      end
    end
    table.sort(moves, function(a, b) return a[3] < b[3] end)
    -- With newWins, the fields `new` held before the move, laid back over the old keys' afterwards.
    local held = {}
    for _, move in ipairs(newWins and moves or {}) do
      local to = move[2]
      if held[to] == nil and type(t[to]) == "table" then
        held[to] = {}
        for k, v in pairs(t[to]) do held[to][k] = v end
      end
    end
    for _, move in ipairs(moves) do
      local from, to = t[move[1]], move[2]
      if type(from) == "table" and type(t[to]) == "table" then
        merge(t[to], from)
      elseif t[to] == nil then
        t[to] = from
      end
      t[move[1]] = nil
      fixed = fixed + 1
    end
    for to, fields in pairs(held) do merge(t[to], fields) end
  end
  local reconciled = type(db.realmSalesReconciled) == "table" and db.realmSalesReconciled or {}
  for old in pairs(rank) do
    if reconciled[old] ~= nil then reconciled[old], fixed = nil, fixed + 1 end
  end
  walk(db, 0)
  return fixed
end

--- Rewrites what this character wrote without a realm ("Name-") to "Name-Realm" (RenameCharacter),
--- once the realm is known. Returns how many it rewrote.
function GC.Game.RepairRealmless(db, name, realm, region)
  if not named(name) or not named(realm) then return 0 end
  return GC.Game.RenameCharacter(db, { name .. "-" }, name .. "-" .. realm, region)
end

-- The first name of a key: "Jimar" for "Jimar Scorpy-6949", "Jimar-Realm" and "Jimar".
local function firstName(key) return type(key) == "string" and key:match("^[^ %-]+") or nil end

--- The keys a WoW: Forever character `key` ("Name Surname-<server>", GUID `guid`) was written under
--- before, oldest first: "Name-<realm>" (`realm`: this server's realm, after the name the realm had
--- before the client renamed it, db.realmWasByServer), "Name-", "Name", and "Name-<server>" when
--- `key` has a surname.
--- The first three were shared by every character of this first name (the client gave the first
--- name alone, and a realm the save may have learned from another character's rows). They are this
--- character's only when no other character of the account played longer: another GUID with this
--- first name in charKeyByGuid, or one in forever.road (Core/ForeverRoad.lua: time played, per GUID)
--- the save has no name for. A rival whose time is not known, or this character's own, holds them
--- back too. "Name-" and "Name" are held back as well while a `char` or `character` field in
--- `region` names this first name on another realm.
--- Returns the keys, and true when shared keys were held back. Nil for a key that is not a Forever key.
function GC.Game.OldCharacterKeys(db, key, realm, region, guid)
  if type(key) ~= "string" then return nil end
  local name, server = key:match("^([^%-]+)%-(%d+)$")
  if not name then return nil end
  local first = firstName(name)
  local byGuid = type(db) == "table" and type(db.charKeyByGuid) == "table" and db.charKeyByGuid or {}
  local forever = type(db) == "table" and type(db.forever) == "table" and db.forever or {}
  local road = type(forever.road) == "table" and forever.road or {}
  local function played(g)
    local r = road[g]
    return type(r) == "table" and type(r.played) == "number" and r.played or nil
  end
  local mine, withheld = guid and played(guid), false
  local function rival(g)
    local theirs = played(g)
    if not mine or not theirs or theirs >= mine then withheld = true end
  end
  for g, value in pairs(byGuid) do
    if g ~= guid and firstName(value) == first then rival(g) end
  end
  for g in pairs(road) do
    if g ~= guid and byGuid[g] == nil then rival(g) end
  end
  local olds = {}
  local wasByServer = type(db) == "table" and type(db.realmWasByServer) == "table" and db.realmWasByServer or {}
  local was = realmLike(wasByServer[server])
  -- "Name-<surname>": what this character was keyed under while its client answered the realm with
  -- the surname (Core/Game.lua RealmName). The full name is unique in the region, so it is this
  -- character's even when another shares the first name.
  local at = name:find(GC.Game.SURNAME_SEPARATOR, 1, true)
  local surname = at and named(name:sub(at + #GC.Game.SURNAME_SEPARATOR)) or nil
  if not withheld then
    if was and was ~= realm and was ~= surname then olds[#olds + 1] = first .. "-" .. was end
    if realmLike(realm) and realm ~= surname then olds[#olds + 1] = first .. "-" .. realm end
  end
  local ours = { [key] = true, [first .. "-"] = true, [first] = true, [first .. "-" .. server] = true }
  for _, old in ipairs(olds) do ours[old] = true end
  if surname then ours[first .. "-" .. surname] = true end
  local other = withheld
  -- A key with a server number is a character charKeyByGuid already speaks for.
  local function look(value)
    if type(value) == "string" and not ours[value] and firstName(value) == first
        and not value:match("%-%d+$") then
      other = true
    end
  end
  local seen = {}
  local function walk(t, depth)
    if other or depth > 6 or seen[t] then return end
    seen[t] = true
    local sameRegion = t.region == nil or region == nil or t.region == region
    for k, value in pairs(t) do
      if type(value) == "table" then walk(value, depth + 1)
      elseif sameRegion and (k == "char" or k == "character") then look(value) end
    end
  end
  if type(db) == "table" then walk(db, 0) end
  if not other then olds[#olds + 1], olds[#olds + 2] = first .. "-", first end
  if surname then olds[#olds + 1] = first .. "-" .. surname end
  if name ~= first then olds[#olds + 1] = first .. "-" .. server end
  return olds, withheld
end

--- WoW: Forever: moves this character's earlier keys (OldCharacterKeys) to `key`, once per key
--- (db.charKeyMoved): while shared keys are held back it is not marked, and the next session asks
--- again. `realm` is its server's realm, or nil; `guid` its GUID; nothing moves without a `region`.
--- Returns how many it rewrote.
function GC.Game.MoveCharacter(db, key, realm, region, guid)
  if type(db) ~= "table" or not named(region) then return 0 end
  if type(db.charKeyMoved) == "table" and db.charKeyMoved[key] then return 0 end
  local olds, withheld = GC.Game.OldCharacterKeys(db, key, realm, region, guid)
  if not olds then return 0 end
  -- Rows written under `key` before the move are this session's: they win over the earlier keys'.
  local fixed = GC.Game.RenameCharacter(db, olds, key, region, true)
  if not withheld then
    db.charKeyMoved = type(db.charKeyMoved) == "table" and db.charKeyMoved or {}
    db.charKeyMoved[key] = true
  end
  return fixed
end

-- WoW: Forever's client stopped naming the realm on 2026-11-19 (00:00 UTC). Sales before it
-- matched their stock when they arrived.
GC.Game.REALMLESS_SINCE = 1795046400

--- Offers this character's sales since REALMLESS_SINCE that consumed no stock back to
-- GC.Acquisitions.ReconcileSale, once per character (db.realmSalesReconciled). ReconcileSale
-- refuses a duplicate and changes nothing on any refusal. Returns how many it applied.
function GC.Game.ReconcileRealmlessSales(db, char, reconcile)
  reconcile = reconcile or (GC.Acquisitions and GC.Acquisitions.ReconcileSale)
  if type(db) ~= "table" or not named(char) or type(reconcile) ~= "function" then return 0 end
  db.realmSalesReconciled = type(db.realmSalesReconciled) == "table" and db.realmSalesReconciled or {}
  if db.realmSalesReconciled[char] then return 0 end
  local consumed = type(db.acquisitionConsumptionEvidence) == "table" and db.acquisitionConsumptionEvidence or {}
  local sales = {}
  for _, entry in ipairs(type(db.ledger) == "table" and db.ledger or {}) do
    if type(entry) == "table" and entry.kind == "sale" and entry.source == "mail" and entry.char == char
        and type(entry.at) == "number" and entry.at >= GC.Game.REALMLESS_SINCE
        and type(entry.key) == "string" and not consumed[entry.key] then
      sales[#sales + 1] = entry
    end
  end
  -- Oldest first: the stock they consume goes oldest first too.
  table.sort(sales, function(a, b) return a.at < b.at end)
  local applied = 0
  for _, entry in ipairs(sales) do
    local result = reconcile(entry)
    if type(result) == "table" and result.status == "applied" then applied = applied + 1 end
  end
  db.realmSalesReconciled[char] = true
  return applied
end

-- ---------------------------------------------------------------------------------------------
-- Names as a player types them, in a mail's To field, against a character key. The case rule
-- came from Core/Alts.lua, which only the retail TOC loads, so that WoW: Forever folds a name the
-- same way.
-- ---------------------------------------------------------------------------------------------

-- Upper and lower case for the letters of the realms GoldCap's languages play on, as code points:
-- ASCII; Latin-1 Supplement (U+00C0 to U+00DE and U+0020 above, but × and ÷); Latin Extended-A,
-- whose pairs are an upper case even and its lower case odd, but from U+0139 to U+0148 and U+0179
-- to U+017E the other way round (ı, İ, ĸ, ŉ, ſ have no pair there); and Cyrillic (U+0410 to U+042F
-- and U+0020 above, U+0400 to U+040F and U+0050 above, and the pairs from U+0490, Ukrainian Ґ, to
-- U+04BF, upper even). Lua's own upper and lower stop at ASCII. The client documents C_Intl.ToLower
-- and ToUpper in both games, locale-dependent and allowed to return nothing, and nothing measured
-- them; a name compared on one character and typed on another must fold the same way, so this
-- table is the one rule.
local EVEN_UPPER = { { 0x0100, 0x012F }, { 0x0132, 0x0137 }, { 0x014A, 0x0177 }, { 0x0490, 0x04BF } }
local ODD_UPPER = { { 0x0139, 0x0148 }, { 0x0179, 0x017E } }

local function within(code, ranges)
  for _, r in ipairs(ranges) do
    if code >= r[1] and code <= r[2] then return true end
  end
  return false
end

local function lowerCode(code)
  if (code >= 0x41 and code <= 0x5A) or (code >= 0xC0 and code <= 0xDE and code ~= 0xD7)
    or (code >= 0x0410 and code <= 0x042F) then
    return code + 0x20
  end
  if code >= 0x0400 and code <= 0x040F then return code + 0x50 end
  if (within(code, EVEN_UPPER) and code % 2 == 0) or (within(code, ODD_UPPER) and code % 2 == 1) then
    return code + 1
  end
  return code
end

local function upperCode(code)
  if (code >= 0x61 and code <= 0x7A) or (code >= 0xE0 and code <= 0xFE and code ~= 0xF7)
    or (code >= 0x0430 and code <= 0x044F) then
    return code - 0x20
  end
  if code >= 0x0450 and code <= 0x045F then return code - 0x50 end
  if (within(code, EVEN_UPPER) and code % 2 == 1) or (within(code, ODD_UPPER) and code % 2 == 0) then
    return code - 1
  end
  return code
end

-- One UTF-8 character.
local CHAR = "[%z\1-\127\192-\255][\128-\191]*"

-- `s` with each character of one or two bytes put through `map` on its code point; longer ones
-- (no case among them here) as they are.
local function mapChars(s, map)
  return (s:gsub(CHAR, function(ch)
    local b1, b2 = ch:byte(1, 2)
    local code
    if #ch == 1 then
      code = b1
    elseif #ch == 2 then
      code = (b1 - 0xC0) * 64 + (b2 - 0x80)
    else
      return ch
    end
    local mapped = map(code)
    if mapped == code then return ch end
    if mapped < 0x80 then return string.char(mapped) end
    return string.char(0xC0 + math.floor(mapped / 64), 0x80 + mapped % 64)
  end))
end

--- `s` in lower case, for comparing names whatever case they were typed in.
function GC.Game.Lower(s)
  return mapChars(s, lowerCode)
end

--- `s` with its first letter in upper case and the rest as it is.
function GC.Game.UpperFirst(s)
  local first, rest = s:match("^(" .. CHAR .. ")(.*)$")
  if not first then return s end
  return mapChars(first, upperCode) .. rest
end

--- A realm as typed or listed, for comparing: lower case, without spaces, hyphens or apostrophes
--- (the client's own names drop spaces, "Azjol-Nerub" is AzjolNerub, and Mal'Ganis keeps its own).
function GC.Game.RealmKey(realm)
  return (GC.Game.Lower(realm):gsub("[%s%-']", ""):gsub("\226\128\153", ""))
end

-- A name as compared: lower case, runs of white space as one space, none at either end.
local function nameKey(name)
  return (GC.Game.Lower(name):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- A character key's name and what follows its first hyphen: the realm on retail, the server number
-- on WoW: Forever. A name never holds a hyphen; a realm's can ("Azjol-Nerub").
local function keyParts(key)
  if type(key) ~= "string" then return nil end
  return key:match("^([^%-]+)%-(.+)$")
end

-- WoW: Forever: whether a first name typed alone (`first`, folded) reaches the character named
-- `name` when `from` (both folded full names, or a first name while a surname is unknown) sent it.
-- Whether Forever's To field takes a first name, and whose mail it is when two characters share
-- one, is not known yet: the mail probe asks the client. Until it answers, a first name alone
-- reaches no one.
local function firstNameReaches(_first, _name, _from)
  return false
end

--- Whether a mail addressed `to`, the To field as typed, by the character `from` reaches the
--- character `char` (`from` and `char` are character keys, GC.Game.CharacterKey).
--- Retail: the name and the realm, whatever the case, spaces, hyphens or apostrophes, so
--- "Veolis-TarrenMill" reaches "Veolis-Tarren Mill"; a name with no realm is on `from`'s realm.
--- WoW: Forever (`forever` true): the full name, "Name Surname", whatever the case and whatever
--- server number follows it, typed or in the key: full names are unique in a region, and two
--- characters of one realm can carry different server numbers. A key whose surname is not known
--- yet is reached by no full name, and a first name alone goes through firstNameReaches.
function GC.Game.IsAddressee(to, from, char, forever)
  local charName, charRest = keyParts(char)
  if type(to) ~= "string" or not charName then return false end
  if forever then
    local typed = nameKey(to:match("^[^%-]*"))
    if typed == "" then return false end
    if not typed:find(" ", 1, true) then
      return firstNameReaches(typed, nameKey(charName), nameKey(keyParts(from) or ""))
    end
    return typed == nameKey(charName)
  end
  local name, dash, realm = to:match("^%s*([^%-]*)(%-?)(.*)$")
  name = name:match("^(.-)%s*$")
  if name == "" or name:find("%s") then return false end
  if dash == "" then
    local _, fromRealm = keyParts(from)
    realm = fromRealm
  end
  if not realm or GC.Game.RealmKey(realm) == "" then return false end
  return GC.Game.Lower(name) == GC.Game.Lower(charName) and GC.Game.RealmKey(realm) == GC.Game.RealmKey(charRest)
end
