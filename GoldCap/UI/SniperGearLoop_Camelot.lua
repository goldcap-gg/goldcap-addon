local _, GC = ...

-- WoW: Forever's browse of all gear between scans (Core/ForeverGearLoop.lua says why and what was
-- measured). Loaded by GoldCap_Camelot.toc alone, after UI/SniperFrame.lua, whose no-op hooks it
-- replaces (GC.Sniper._GearShare, GC.Sniper._GearTurn, GC.Sniper._GearBrowse, GC.Sniper._GearRingDue,
-- GC.Sniper._GearOtherKeyFloor). Retail never loads it.
--
-- While Auto is on and the Items board is up, where Auto's own pass stands down, weapons and then
-- armor, in the parts of the client's armor tree (Loop.C.PARTS), are browsed whole, round after
-- round. While goldcap.gg's gear flips list pieces (GCF1's G), a ring of the blue and purple gear
-- alone (Loop.C.RING, about a second) goes before each part, and the gear flips are its own: their
-- keys, the read their Check weighs, and a lot of theirs seen within one part's read rather than
-- once a round (ClickUp 1an60e00aga). A key listed under what a vendor pays becomes a row
-- of the Items board at once (GC.ForeverDeals.Live) and is given a live Check on the next turn,
-- by the key the round saw it under. So does a key far under what its own version sells for on the
-- house (GC.ForeverDeals.LiveMarket, ClickUp 1an60dzy9nt), and a key of a piece goldcap.gg's gear
-- flips buy, in their window (GC.ForeverDeals.LiveGearFlip, Core/ForeverGearFlips.lua). It buys
-- nothing: a purchase is the player's click in the buy window, as for every other row.
--
-- Pets are a round's last part, with no ring before it: each is measured against the item's own
-- figure, as the full scan's rows of what is no gear are (notGearFor).
--
-- Only what the player ticked on ITEMS is read (Core/ForeverKinds.lua, the menu in
-- UI/SniperFrame_Camelot.lua): the parts left unticked are skipped, the ring reads the ticked gear's
-- classes and subclasses alone, and with no part ticked the loop stands down. Weapons alone are a
-- round of about 8 pages instead of 57.
--
-- One browse list serves everybody, so the loop keeps to the arbiter's rules:
--   * it sends only in a turn GC.Sniper.OnThrottleReady hands it, one message a turn, in the
--     pass's place of the pass/tail alternation or in turn with the Checks and drills
--     (GC.Sniper._GearShare), and never while a pass is armed or paging;
--   * it stands down for the full scan, the player's own search or pane, any board but Items, Auto
--     off or paused, and a browse by an item's name;
--   * the buy window only holds it (G.Hold): the class being read goes on a page at a time while
--     the window is up, nothing else is sent (S._GearWindowPage), and the next class, and the finds'
--     Checks, wait for it to close. A purchase under way holds the pages too;
--   * anybody else's browse sent while a round is out ends the round (the list is theirs now);
--   * a keys batch of ours waits for the class being read, and goes between two classes.
local Loop = GC.ForeverGearLoop
local K = GC.ForeverKinds
local S = GC.Sniper
if not (Loop and K and S and GC.BookPass and GC.ForeverDeals and GC.ForeverValue) then return end

local LIM = {
  STALL_SECONDS = 20,   -- a page not answered in this long is not coming: the round ends
  HOLD_SECONDS = 5,     -- how long a stop waits for the page on the wire before giving it up
  REST_SECONDS = 2,     -- after a round cut short
  GAP_SECONDS = 0.5,    -- between two classes: the turn a waiting keys batch goes in
  PETS_SECONDS = 5,     -- between two rounds of pets alone, a page each: no page a second for one page
  BETWEEN_SECONDS = 20, -- a round held between its classes this long starts over
  -- The buy window holds the class being read instead of ending the round: viewing an item sent
  -- ITEMS back to Weapons (Stuvi, Discord 2026-11-30). The list stays the client's through it: an
  -- item search between two pages, and a purchase, leave it whole, and the next page continues it
  -- (GoldCapDB.browseBidTrace, 01.12.2026: 5,500 to 7,500 rows across item searches, still 7,500
  -- after a buy). A window up longer than this ends the round as before: what was read grows old.
  WINDOW_HOLD_SECONDS = 60,
  -- The first page after a hold not answered in this long starts the round over, rather than
  -- waiting out STALL_SECONDS: a resume must never cost more than the restart it replaces.
  RESUME_STALL_SECONDS = 5,
  RING_SECONDS = 10,    -- the bell for a lot its Check would buy, at most this often
  -- A gear flip's Check of a piece with suffixes passes only while the whole read of its item's class
  -- it weighs began this long ago at most (flipKeys, below), and not what the loop read before it
  -- stood down. The next read of a class begins a round after the last: the owner's rounds took
  -- 70 to 107 s (GoldCapDB.foreverGearLoop.rounds, 26-30.11.2026), so 60 s left a Check a few seconds
  -- a round and it waited the rest. A round and a half of the longest measured.
  KEY_SECONDS = 160,
  -- How long a Check's verdict stands before the board's walk asks again (GC.Sniper._RecheckSeconds),
  -- for a row of a kind the loop reads: each round reads its lot again, and drops the row with the lot.
  -- At the walk's own 30 s the top 24 rows took 663 of 1,284 requests in 19 minutes, 77 lots asked over
  -- and over, and a round took 114 to 168 s (owner's client, GoldCapDB.browseBidTrace, 2026-12-17).
  -- Inside the 120 s a BUY stands unchecked (UI/SniperFrame.lua's LIM.VERIFY_TRUST_SECONDS).
  RECHECK_SECONDS = 90,
  -- The loop is reading while a page of it was answered this lately.
  READING_SECONDS = 20,
}

local G = { on = false, classAt = 1, active = nil, sent = false, outAt = nil, stopping = false,
  sending = false, run = 1, nextAt = 0, pokeAt = 0, ringAt = -LIM.RING_SECONDS, asked = {}, passes = {},
  round = 0, ringBefore = nil, ringRun = 0, ringFrom = nil,
  -- The kinds ticked on ITEMS (Core/ForeverKinds.lua): their key, the set, the first part they read
  -- (nil with none ticked), and the keys of the round's last whole ring (`ringRead`: of the ring
  -- being read), for its journal line.
  kindsKey = nil, ticked = nil, firstPart = nil, ringKeys = 0, ringRead = 0 }
S._gear = G

local function trace(tag)
  if GC.Util and GC.Util.Trace then GC.Util.Trace(tag) end
end

-- goldcap.gg's gear flips' screen of a lot (Core/ForeverGearFlips.lua's Sighting), for the whole
-- reads and the ring alike. A lot in the window that waits on the vendor price the client gives
-- this session has its answer read the moment it comes (GC.ForeverDeals.OnItemInfo, below), while
-- the client holds the item.
local function flipSighting(F, itemID, unit)
  local flip, asked = F.Sighting(itemID, unit, time())
  if asked then G.asked[itemID] = true end
  return flip
end

-- ClickUp 1an60dzy9nt: a key far under what its own version sold for on the house (GCF1's V,
-- GC.ForeverItemMarket's gear rule). It is screened against the dearest version's median first,
-- so the version -- the key's sample link, which the client answers right after the browse (HERO
-- probe P3, GC.Buy._VersionOfKey) -- is read only for a key that could be a deal at all. Gear the
-- site lists no versions of is measured against the item's own figure (S) when the key has no
-- suffix, and only once the payload tells versions apart at all: before V, S's figure may be every
-- version together. A key whose version the client did not say is counted (G.unread, the round's
-- journal line).
-- `refs` keeps a round's answers per item and version: a class holds many keys of one item.
local refs = {}
G.unread = 0

-- A key of a part that is no gear (pets): the item has no versions, and is held to the rule the full
-- scan's rows of such items are (Core/ForeverDeals.lua's itemUnderMarket).
local function notGearFor(itemID, key, unit)
  local IM, D = GC.ForeverItemMarket, GC.Data
  local ref = IM and D and D.ForeverSales and IM.Reference(D.ForeverSales(itemID), false) or nil
  if not ref or unit > ref.ceiling then return nil end
  return { ref = ref, ceiling = ref.ceiling, vendor = GC.ForeverValue.VendorUnit(itemID, false),
    key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 } }
end

local function marketFor(itemID, key, unit)
  if Loop.C.PARTS[G.classAt].notGear then return notGearFor(itemID, key, unit) end
  local IM, D = GC.ForeverItemMarket, GC.Data
  -- goldcap.gg's gear flips (GCF1's G, Core/ForeverGearFlips.lua) first, by their own window, before
  -- anything is read of versions: whatever the key's suffix, and whether or not the payload tells
  -- versions apart. While a piece of the item is held the screen ends here: no second piece, and no
  -- "Under market" row of it either.
  local F = GC.ForeverGearFlips
  if F then
    local flip = flipSighting(F, itemID, unit)
    if flip == false then return nil end
    if flip then
      flip.key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 }
      return flip
    end
  end
  if not (IM and D and D.ForeverVersionsKnown and D.ForeverVersionsKnown()) then return nil end
  local version
  local top = D.ForeverVersionTop(itemID)
  if top then
    -- Which version it is, and so what it sells for and how fast, is not read yet: the most any may cost.
    if unit > IM.MostUnit(top) then return nil end
    version = GC.Buy and GC.Buy._VersionOfKey and GC.Buy._VersionOfKey(itemID,
      { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0, species = key.battlePetSpeciesID or 0 })
    if not version then
      G.unread = G.unread + 1
      return nil
    end
  elseif (key.itemSuffix or 0) ~= 0 then
    -- A suffixed key of an item the site lists no version of: S's figure is another version's.
    return nil
  end
  local slot = itemID .. ":" .. (version or "")
  local ref = refs[slot]
  if ref == nil then
    ref = IM.Reference(version and D.ForeverVersionSales(itemID, version) or D.ForeverSales(itemID), true, version,
      GC.ForeverValue.CachedQuality(itemID) == 2) or false
    refs[slot] = ref
  end
  if not ref or unit > ref.ceiling then return nil end
  return { ref = ref, version = version, ceiling = ref.ceiling, vendor = GC.ForeverValue.VendorUnit(itemID, false),
    key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 } }
end

-- Alone under the post across versions (the site's StrategyBuy `aloneUnderPost`): a gear flip's
-- Check searches the one key its row was seen under, and WoW: Forever files a random-suffix piece
-- under one key per suffix, so a cheaper lot of another suffix never reaches that search. The browse
-- reads every key with its cheapest lot, and the ring (Loop.C.RING) every key of every blue and
-- purple piece, which is every piece G lists: for each, the loop keeps them here from the ring, with
-- the ring that read them (G.ringRun, counted at each ring's start) and the read (RING_SLOT):
--   flipKeys[itemID]["level:suffix"] = { itemLevel, itemSuffix, floor, round, class }
-- A key counts until a whole ring no longer lists it, as a row stands until a whole round no longer
-- sees it. A ring given up (a purchase, the player's own search) lets nothing go. And the Check
-- passes only while the item's keys (flipClass) were read whole lately, the last whole ring begun
-- (readFrom) no more than LIM.KEY_SECONDS ago: S._GearMarketFresh. Otherwise it waits
-- (market_unread, the row kept), and the next whole ring asks again (waiting). The auction house
-- closing drops them all.
local RING_SLOT = "ring"
local flipKeys, flipClass, readFrom, waiting = {}, {}, {}, {}
local function noteFlipKeys(rows)
  local D = GC.Data
  if not (D and D.ForeverGear and type(rows) == "table") then return end
  for i = 1, #rows do
    local row = rows[i]
    local key = type(row) == "table" and row.itemKey or nil
    local itemID = type(key) == "table" and key.itemID or nil
    local unit = type(row) == "table" and row.minPrice or nil
    if type(itemID) == "number" and type(unit) == "number" and unit > 0 and D.ForeverGear(itemID) then
      local level, suffix = key.itemLevel or 0, key.itemSuffix or 0
      local keys = flipKeys[itemID]
      if not keys then
        keys = {}
        flipKeys[itemID] = keys
      end
      keys[level .. ":" .. suffix] = { itemLevel = level, itemSuffix = suffix, floor = unit, round = G.ringRun,
        class = RING_SLOT }
      flipClass[itemID] = RING_SLOT
    end
  end
end

local function dropUnlisted(class, run)
  for itemID, keys in pairs(flipKeys) do
    for k, seen in pairs(keys) do
      if seen.class == class and seen.round ~= run then keys[k] = nil end
    end
    if next(keys) == nil then flipKeys[itemID] = nil end
  end
end

-- The cheapest lot of the item's keys but `key`, the one the Check searched: its level too when it
-- names one. nil when the loop keeps none.
function S._GearOtherKeyFloor(itemID, key)
  local keys = flipKeys[itemID]
  if not (keys and type(key) == "table") then return nil end
  local level, suffix, low = key.itemLevel or 0, key.itemSuffix or 0, nil
  for _, seen in pairs(keys) do
    local same = seen.itemSuffix == suffix and (level == 0 or seen.itemLevel == level)
    if not same and (not low or seen.floor < low) then low = seen.floor end
  end
  return low
end

-- Whether a ring read the item's keys whole lately, begun LIM.KEY_SECONDS ago at most.
function S._GearMarketFresh(itemID)
  local from = flipClass[itemID] and readFrom[flipClass[itemID]]
  return from ~= nil and GetTime() - from <= LIM.KEY_SECONDS
end

local rounds = Loop.New({
  -- A lot is under the vendor price the client gave this session: a kept one may be from before a
  -- hotfix (Core/ForeverValue.lua). A lot under the kept one alone is asked about (askAbout).
  vendorFor = function(itemID) return (GC.ForeverValue.ConfirmedVendorUnit(itemID, false)) end,
  keptFor = function(itemID) return GC.ForeverValue.VendorUnit(itemID, false) end,
  known = function(itemID) return GC.ForeverValue.Known(itemID) end,
  listed = function(itemID) return GC.ForeverDeals.Listed(itemID) end,
  marketFor = marketFor,
  -- A new row waiting for its Check: a find for DEALS' AUTO readout, unless its item already had
  -- a row there (GC.ForeverDeals.Found counts each item once per appearance).
  onPush = function(itemID) GC.ForeverDeals.Found(itemID) end,
})
G.rounds = rounds

-- An item's keys, left where a browse by its name leaves them (GC.Sniper._named). An "Under market"
-- row is priced for one version, so its Check searches that version's key alone; a gear flip's row
-- searches the key the round saw its lot under, which a cheaper key of the item under the floor
-- would otherwise take from it.
local function nameFrom(itemID, variants)
  local row = GC.ForeverDeals.LiveRow(itemID)
  if row and (row.forever == "market" or row.forever == "gearflip") and row.keySuffix ~= nil
      and type(variants) == "table" then
    local only = {}
    for i = 1, #variants do
      local v = variants[i]
      if v.itemSuffix == row.keySuffix and v.itemLevel == row.keyLevel then only[#only + 1] = v end
    end
    if #only > 0 then variants = only end
  end
  S._named[itemID] = { at = GetTime(), entry = { itemID = itemID, variants = variants }, loop = true }
end

-- The keys the loop read stand for as long as the board shows the item's row, past the minute a
-- browse by the item's name stands for (LIM.NAMED_TTL_SECONDS). A row read longer ago than that had
-- its Check, the buy window's on opening it, browse by the item's name, and that browse replaced
-- the list the class was paging: the round was given up, and ITEMS went back to Weapons each time an
-- item was opened (owner, 01.12.2026: nine browses by name in a minute, GoldCapDB.browseBidTrace).
-- Only which key the Check searches comes from here: what it finds there is what it buys or not.
-- The scan's rows too (GC.ForeverDeals.Listed), named once their class is read whole, and only keys
-- with lots: an item the read saw none of leaves the board at the class's end.
local function kept(itemID)
  local named = S._named[itemID]
  if not (named and named.loop and GC.ForeverDeals.Listed(itemID)) then return nil end
  local variants = named.entry and named.entry.variants
  if type(variants) ~= "table" or #variants == 0 then return nil end
  return named
end
local namedEntry, namedFresh = S._NamedEntry, S._NamedFresh
if type(namedEntry) == "function" and type(namedFresh) == "function" then
  function S._NamedEntry(itemID)
    local entry = namedEntry(itemID)
    if entry then return entry end
    local named = kept(itemID)
    return named and named.entry or nil
  end
  function S._NamedFresh(itemID)
    return namedFresh(itemID) or kept(itemID) ~= nil
  end
end

-- The gear flips' count (ClickUp 1an60e0083n): each lot of a piece the loop finds, and each step
-- of it once (Loop.GearFind, Loop.GearStep).
local function gearStep(itemID, unit, what)
  Loop.GearStep(GC.db, time(), itemID, unit, what)
end

-- A row the board just took waits for its Check, by its own name (GC.ForeverDeals.KeyOf): the
-- versions of an item each wait for theirs. A gear flip's is a find of the count.
local function push(row)
  rounds:Push(GC.ForeverDeals.KeyOf(row), row.unitPrice, GetTime(), row.forever)
  if row.forever == "gearflip" then Loop.GearFind(GC.db, time(), row.itemID, row.unitPrice) end
end

-- The key a version's row was seen under, as the journal writes one; nil for any other row.
local function rowKeyText(row)
  return row.slot ~= nil
    and Loop.KeyText({ itemID = row.itemID, itemLevel = row.keyLevel, itemSuffix = row.keySuffix }) or nil
end

-- A lot under the vendor price goes to the board. True when it is a new row there (or its price
-- moved): that one waits for its Check, which rings when it answers a buy (GC.Sniper._GearRingDue).
local function take(itemID, variant, settled)
  if GC.ForeverDeals.Live(itemID, variant.floor, variant.qty, variant.vendor, time(), settled) ~= "new" then
    return false
  end
  rounds:Push(itemID, variant.floor, GetTime())
  trace(("gear: %d/%d/%d at %d, vendor %d"):format(itemID, variant.itemLevel or 0, variant.itemSuffix or 0,
    variant.floor, variant.vendor))
  return true
end

local function repaint()
  if S.OnForeverFold then S.OnForeverFold(true) end
end

-- A lot its Check would buy rings (UI/SniperFrame.lua's stampVerdict), at most once in
-- LIM.RING_SECONDS. The gap is spent only on a bell that plays.
function S._GearRingDue(sniper)
  if not (type(sniper) == "table" and sniper.sound) then return true end
  if GetTime() - G.ringAt < LIM.RING_SECONDS then return false end
  G.ringAt = GetTime()
  return true
end

-- The client is asked about an item with no kept vendor price, or one it has not given this
-- session: asking loads it, and its answer (GET_ITEM_INFO_RECEIVED, below) is kept for every round
-- after.
local function askAbout(list)
  for i = 1, #list do
    local itemID = list[i]
    local _, answered = GC.ForeverValue.ConfirmedVendorUnit(itemID)
    if not answered then
      G.asked[itemID] = true
      if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
    end
  end
end

-- The ring's finds (ClickUp 1an60e00aga), for the save's journal (Loop.NoteHit, Loop.NoteRing):
--   ringTag[key]      the unit of a lot the ring saw first, by its row's name, until its Check is written down;
--   ringFound[itemID] { unit, at, part }: a lot the ring saw first, until the next whole read of its
--                     part (Loop.C.PARTS) says whether it was still up at that price.
local ringTag, ringFound = {}, {}

-- A key far under what its version sells for goes to the board as an "Under market" row, and a key
-- in the gear flips' window as a gear flip row. `ring`: the ring saw it (its part, or nil).
local function takeMarket(m, settled, ring)
  local flip = m.market.kind == "gearflip"
  local live = flip and GC.ForeverDeals.LiveGearFlip or GC.ForeverDeals.LiveMarket
  local answer, row = live(m.itemID, m.unit, m.qty, m.market, time(), settled)
  if answer ~= "new" then return false end
  push(row)
  if ring then
    ringTag[GC.ForeverDeals.KeyOf(row)] = m.unit
    ringFound[m.itemID] = { unit = m.unit, at = GetTime(), part = ring.part }
    Loop.NoteRing(GC.db, time(), "finds")
  end
  if flip then
    trace(("gear: %s at %d, gear flip up to %d, usual %d"):format(Loop.KeyText(m.key), m.unit, m.market.buy,
      m.market.usual))
  else
    trace(("gear: %s at %d, median %d (version %s)"):format(Loop.KeyText(m.key), m.unit, m.market.ref.ref,
      tostring(m.market.version)))
  end
  return true
end

local function onRows(tail)
  local under, ask, market = rounds:Fold(tail)
  local fresh, touched = false, {}
  for i = 1, #under do
    local u = under[i]
    touched[u.itemID] = true
    local key = u.key
    if take(u.itemID, { floor = u.unit, qty = u.qty, vendor = u.vendor, itemLevel = key.itemLevel,
        itemSuffix = key.itemSuffix }) then
      fresh = true
    end
  end
  for i = 1, #market do
    touched[market[i].itemID] = true
    if takeMarket(market[i]) then fresh = true end
  end
  -- Its keys so far go to the Check at once: it searches the cheapest of them (an "Under market"
  -- row's own key), with no browse of its own.
  for itemID in pairs(touched) do nameFrom(itemID, rounds:Variants(itemID)) end
  askAbout(ask)
  if fresh then repaint() end
end

-- The part of Loop.C.PARTS an item is read in (C_Item.GetItemInfoInstant needs no load), nil when
-- the client does not say.
local function partOf(itemID)
  local info = C_Item and C_Item.GetItemInfoInstant
  if type(info) ~= "function" then return nil end
  local ok, _, _, _, _, _, classID, subClassID = pcall(info, itemID)
  if not ok then return nil end
  return Loop.PartOf(classID, subClassID)
end

-- The ring's gear flip sightings, each as the round keeps a key ({ itemLevel, itemSuffix, floor,
-- qty, market }), by item: `ringNext` while a ring is read, `ringSight` the last whole ring's, begun
-- at `ringSightAt`. And when this round's whole read of each part began (`partReadAt`, by its index):
-- the round's end weighs an item by whichever of the two read it later.
local ringNext, ringSight, ringSightAt, partReadAt = {}, {}, nil, {}

-- A page of the ring: every key of every piece G lists. Their keys are the gear flips' (flipKeys);
-- a key in a flip's window is a gear flip row at once, as a whole read's would be, with its Check
-- searching that key. Nothing else is judged here: under the vendor price and under market are the
-- whole reads', which read these keys too.
local function ringRows(tail)
  G.ringRead = G.ringRead + (type(tail) == "table" and #tail or 0)
  noteFlipKeys(tail)
  local D, F = GC.Data, GC.ForeverGearFlips
  if not (D and D.ForeverGear and F and F.Sighting and type(tail) == "table") then return end
  local fresh, touched = false, {}
  for i = 1, #tail do
    local row = tail[i]
    local key = type(row) == "table" and row.itemKey or nil
    local itemID = type(key) == "table" and key.itemID or nil
    local unit, qty = type(row) == "table" and row.minPrice or nil, type(row) == "table" and row.totalQuantity or nil
    if type(itemID) == "number" and type(unit) == "number" and unit > 0 and type(qty) == "number" and qty > 0
        and D.ForeverGear(itemID) then
      local flip = flipSighting(F, itemID, unit)
      if type(flip) == "table" then
        flip.key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 }
        local list = ringNext[itemID]
        if not list then
          list = { part = partOf(itemID) }
          ringNext[itemID] = list
        end
        list[#list + 1] = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0, battlePetSpeciesID = 0,
          floor = unit, qty = qty, market = flip }
        touched[itemID] = true
        if takeMarket({ itemID = itemID, key = key, unit = unit, qty = qty, market = flip }, nil, list) then
          fresh = true
        end
      end
    end
  end
  for itemID in pairs(touched) do nameFrom(itemID, ringNext[itemID]) end
  if fresh then repaint() end
end

local function endRound()
  local figures = rounds:EndRound(GetTime())
  if not figures then return end
  G.lastRound = figures.seconds -- DEALS' AUTO readout
  refs = {}
  -- Every key of each item is read now: its row settles on the sighting that makes most -- the
  -- cheapest key under the vendor price, a key far under its version's median, or a key in the gear
  -- flips' window -- and a row of an item the round saw none of these ways is of a lot that is gone.
  -- The last whole ring read a piece G lists after this round's read of its part (or the part's read
  -- is not known): its gear flip sightings are the latest word on the item, and a lot only the ring
  -- saw stays on the board rather than leaving it until the next ring puts it back.
  local fresh, seen, later = false, {}, {}
  for itemID in pairs(figures.under) do seen[itemID] = true end
  for itemID in pairs(figures.market or {}) do seen[itemID] = true end
  for itemID, list in pairs(ringSight) do
    local readAt = list.part and partReadAt[list.part]
    if ringSightAt and (not readAt or ringSightAt > readAt) then
      seen[itemID] = true
      later[itemID] = list
    end
  end
  for itemID in pairs(seen) do
    local sightings, best = {}, nil
    local under = figures.under[itemID] or {}
    for i = 1, #under do
      if not best or under[i].floor < best.floor then best = under[i] end
    end
    if best then sightings[1] = { unit = best.floor, qty = best.qty, vendor = best.vendor } end
    local market = figures.market and figures.market[itemID] or {}
    for i = 1, #market do
      sightings[#sightings + 1] = { kind = market[i].market.kind or "market", unit = market[i].floor,
        qty = market[i].qty, info = market[i].market }
    end
    for _, v in ipairs(later[itemID] or {}) do
      sightings[#sightings + 1] = { kind = "gearflip", unit = v.floor, qty = v.qty, info = v.market }
    end
    local answer, rows = GC.ForeverDeals.LiveBest(itemID, sightings, time())
    if answer == "new" then
      for i = 1, #rows do push(rows[i]) end
      fresh = true
    end
    local keys = {}
    for i = 1, #under do keys[#keys + 1] = under[i] end
    for i = 1, #market do keys[#keys + 1] = market[i] end
    for _, v in ipairs(later[itemID] or {}) do keys[#keys + 1] = v end
    nameFrom(itemID, keys)
  end
  local gone = GC.ForeverDeals.LiveKeep(seen)
  figures.unread, figures.ringKeys = G.unread, G.ringKeys
  Loop.NoteRound(GC.db, time(), figures)
  trace(("gear: round %.1f s, %d rows, %d under vendor, %d under market, %d unknown, %d gone"):format(figures.seconds,
    figures.rows, figures.underCount, figures.marketCount or 0, figures.unknown, gone))
  if fresh or gone > 0 then repaint() end
end

-- A lot the ring saw first, against the whole read of its part that began after it: still listed
-- there at that price or under, or gone, which a loop without the ring would never have seen
-- (Loop.NoteRing "only"). A lot the player bought is neither (GC.ForeverDeals.Bought, below).
local function weighRingFinds(part, from)
  for itemID, find in pairs(ringFound) do
    if find.part == nil or GetTime() - find.at > 600 then
      ringFound[itemID] = nil
    elseif find.part == part and find.at < from then
      ringFound[itemID] = nil
      local listed = false
      for _, v in ipairs(rounds:Variants(itemID) or {}) do
        if v.floor <= find.unit then listed = true end
      end
      if not listed then Loop.NoteRing(GC.db, time(), "only") end
    end
  end
end

local function classDone()
  G.active, G.sent, G.outAt, G.stopping = nil, false, nil, false
  -- The part is read whole: every key of each of its items the board shows is known, so their
  -- Checks, the fold's rows' too, search the cheapest key with no browse by name of their own.
  for itemID, variants in pairs(rounds:Tracked()) do nameFrom(itemID, variants) end
  partReadAt[G.classAt] = G.classFrom
  weighRingFinds(G.classAt, G.classFrom)
  -- The next part the player ticked on ITEMS; past the last, the round is read whole.
  local nextPart, rest = K.NextPart(G.ticked, G.classAt), LIM.GAP_SECONDS
  if nextPart then
    G.classAt = nextPart
  else
    G.classAt = G.firstPart
    endRound()
    if Loop.C.PARTS[G.firstPart].notGear then rest = LIM.PETS_SECONDS end
  end
  G.nextAt = GetTime() + rest
end

-- A ring read whole: the gear flips' keys are its, a key it no longer lists is gone, and a gear
-- flip whose Check waited for a read of its keys is asked again on the next turn.
local function ringDone()
  G.active, G.sent, G.outAt, G.stopping = nil, false, nil, false
  Loop.NoteGear(GC.db, time(), "rings")
  dropUnlisted(RING_SLOT, G.ringRun)
  readFrom[RING_SLOT] = G.ringFrom
  G.ringKeys = G.ringRead
  ringSight, ringSightAt, ringNext = ringNext, G.ringFrom, {}
  for itemID in pairs(waiting) do
    if flipClass[itemID] == RING_SLOT then
      waiting[itemID] = nil
      local row = GC.ForeverDeals.LiveRow(itemID)
      if row then rounds:Requeue(itemID, row.unitPrice, GetTime(), row.forever) end
    end
  end
  G.nextAt = GetTime() + LIM.GAP_SECONDS
end

-- Ours, for the hook below and for the player's-search hook (UI/AuctionHouseTab.lua).
local function sendOurs(fn, ...)
  local tab = GC.AuctionHouseTab
  G.sending = true
  -- Out from before the call: only an answer to a page that is out is the class's (S._GearBrowse).
  G.outAt = GetTime()
  if tab then tab.addonBrowse = true end
  local ok, err = pcall(fn, ...)
  if tab then tab.addonBrowse = false end
  if ok and GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("gear") end
  G.sending = false
  S._browseOutAt = time()
  if not ok then trace("gear: send failed: " .. tostring(err)) end
end

-- A pass of one part of Loop.C.PARTS, or of the ring (Loop.C.RING), with its rows and its end.
local function newPass(part, rows, done)
  return GC.BookPass.New({
    now = time,
    sendBrowseQuery = function(query)
      trace("gear: SendBrowseQuery " .. part.name)
      G.sent = true
      sendOurs(C_AuctionHouse.SendBrowseQuery, query)
    end,
    requestMoreBrowseResults = function() sendOurs(C_AuctionHouse.RequestMoreBrowseResults) end,
    hasFullBrowseResults = function() return C_AuctionHouse.HasFullBrowseResults() end,
    getBrowseResults = function() return C_AuctionHouse.GetBrowseResults() end,
    triggerFor = function() return nil end,
    onHit = function() end,
    onRows = rows,
    onPassDone = done,
  }, { widePassSeconds = math.huge, itemClassFilters = part.itemClassFilters, filters = part.filters })
end
for i, part in ipairs(Loop.C.PARTS) do G.passes[i] = newPass(part, onRows, classDone) end
G.ring = newPass(Loop.C.RING, ringRows, ringDone)

-- Whether the ring goes before the next part: while G lists the gear flips' pieces.
local function ringWanted()
  local D = GC.Data
  return GC.ForeverGearFlips ~= nil and D ~= nil and D.ForeverGearRule ~= nil and D.ForeverGearRule() ~= nil
end

-- Ends the round out: what it read says nothing of the keys it did not reach, so no row leaves
-- the board for it. The next round starts from the first class.
function G.Abort(why)
  local pass = G.active
  if not pass and not rounds:InRound() then return end
  G.active, G.sent, G.outAt, G.stopping = nil, false, nil, false
  G.heldAt, G.resumed = nil, nil
  if pass then pass:Abort() end
  rounds:AbortRound()
  refs = {}
  ringNext = {}
  G.classAt, G.ringBefore = 1, nil
  G.nextAt = GetTime() + LIM.REST_SECONDS
  trace("gear: round given up (" .. tostring(why) .. ")")
end

-- Whether the loop may ask the auction house anything now. `windowAside`: as if the buy window,
-- and a purchase under way, were not up (G.Hold).
function G.MayRun(playerBusy, windowAside)
  if not G.on or not S._AutoOnItems(windowAside) then return false end
  -- No gear and no pets ticked on ITEMS: nothing for the loop to read.
  if not G.firstPart then return false end
  local scan = GC.ForeverScan
  if not (scan and scan.Enabled and scan.Enabled()) then return false end
  if scan.IsBusy() or not scan.Fold() then return false end
  if playerBusy == nil then
    local tab = GC.AuctionHouseTab
    playerBusy = tab and tab.PlayerIsBusy and tab.PlayerIsBusy()
  end
  if playerBusy then return false end
  if S._bookPass:IsPaging() or S._bookPass:PendingStart() then return false end
  if S._KeysOutstanding() or S._BrowseOwned() or S._NamingBusy() then return false end
  if not windowAside and S.IsPurchaseQuiet() then return false end
  return true
end

-- Whether what holds the loop now is the buy window, or a purchase under way, and nothing else:
-- the round waits for it (WINDOW_HOLD_SECONDS at most) rather than being given up, and once the
-- window closes the class goes on from the page it stood at. Anything else holding the loop ends
-- the round as before, and so does anybody's browse sent meanwhile (foreign, below): a Check's
-- browse by the item's name replaces the list.
function G.Hold(now, playerBusy)
  if not G.MayRun(playerBusy, true) then return false end
  G.heldAt = G.heldAt or now
  return now - G.heldAt <= LIM.WINDOW_HOLD_SECONDS
end

-- The loop may run again: a class that waited out a hold goes on, its first page given
-- RESUME_STALL_SECONDS to answer.
local function unhold()
  if not G.heldAt then return end
  G.heldAt = nil
  if G.active then
    G.resumed = true
    trace("gear: class goes on after the buy window")
  end
end

-- A page of ours is out and may still be answered.
local function onWire()
  return G.outAt ~= nil and GetTime() - G.outAt <= LIM.HOLD_SECONDS
end

-- The class's next page, if it goes: the pass/tail alternation's turn is the tail's next. (Here,
-- ahead of S._GearWindowPage, which sends one too.)
local page

-- The new lots still worth a Check, oldest first. A lot whose row has left the board, or moved to
-- another price, has nothing to check and is let go.
local function liveFinds()
  local list = {}
  local waitingHits, late = rounds:Waiting(GetTime())
  for _, hit in ipairs(waitingHits) do list[#list + 1] = hit end
  for _, hit in ipairs(late) do
    if hit.kind == "gearflip" then gearStep(hit.itemID, hit.unit, "late") end
  end
  local live = {}
  for i = 1, #list do
    local row = GC.ForeverDeals.LiveRow(list[i].itemID)
    if row and row.unitPrice == list[i].unit then
      live[#live + 1] = { hit = list[i], row = row }
    else
      rounds:Take(list[i].itemID)
      if list[i].kind == "gearflip" then gearStep(list[i].itemID, list[i].unit, "left") end
    end
  end
  -- The one that makes the most first, and of equals the oldest. Oldest first made every find of a
  -- busy round wait out the others, whatever they were worth (the owner's save, 2026-12-17: 156 finds
  -- in 144 s at a Check a second, each Checked 25 to 30 s after it was seen).
  for i = 1, #live do live[i].at = i end
  table.sort(live, function(a, b)
    local pa, pb = a.row.profit or 0, b.row.profit or 0
    if pa ~= pb then return pa > pb end
    return a.at < b.at
  end)
  return live
end

-- The new lots' Checks, in liveFinds' order: one query at most.
local function checkNext()
  local live = liveFinds()
  for i = 1, #live do
    local hit, row = live[i].hit, live[i].row
    local named = S._named[row.itemID]
    if named then named.at = GetTime() end
    if S._CheckNow(row) then
      rounds:Take(hit.itemID)
      G.run = G.run + 1
      local key = rowKeyText(row) or Loop.KeyText(named and named.entry and GC.KeyPoll.VariantKeyFor(named.entry, 0)
        or { itemID = row.itemID })
      local via = ringTag[hit.itemID] == hit.unit and "ring" or nil
      ringTag[hit.itemID] = nil
      Loop.NoteHit(GC.db, time(), key, hit.unit, row.refUnit, GetTime() - hit.at, row.forever, via)
      if row.forever == "gearflip" then gearStep(hit.itemID, hit.unit, "checked") end
      return true
    end
  end
  return false
end

function page()
  if not G.active:OnThrottleReady() then return false end
  G.run = 0
  S._slotTurn = "tail"
  return true
end

-- The buy window's turn (GC.Sniper.OnThrottleReady asks it ahead of its purchase hold): while the
-- window is all that holds the loop, the class being read goes on, one page a turn. Only a page,
-- measured on the owner's client (GoldCapDB.browseBidTrace, 01.12.2026):
--   * a page leaves the item results the window's bid reads: its lot was still in them after four
--     pages and six searches of other items, and three lots were bought with a page between their
--     search and the bid;
--   * a new class's query empties them at once (/gcprobe pages: the lot "NOT in results", and Buy
--     had to search it again), so the next class waits for the window to close;
--   * a find's Check is a search of another item, which can push the lot out (25.11.2026: three of
--     them did), so the finds wait too.
-- Nothing while the window's own search, or a purchase, is under way (GC.Sniper._QuietZoneOpen).
function S._GearWindowPage()
  local pass = G.active
  if not (G.on and pass and G.sent) or G.outAt then return false end
  if not pass:Wants() or pass:PendingStart() then return false end
  if G.MayRun() or not G.Hold(GetTime()) then return false end
  if S._QuietZoneOpen and S._QuietZoneOpen() then return false end
  if not page() then return false end
  trace("gear: a page while the buy window is up")
  -- WINDOW_HOLD_SECONDS is for a class left standing: one still being read has nothing growing old.
  G.heldAt = GetTime()
  return true
end

-- Whether the class is being read on while the buy window is up, for DEALS' AUTO readout: at work,
-- not paused (UI/SniperFrame.lua's GC.Sniper._AutoReadoutState).
function S._GearWindowPaging()
  if not (G.on and G.active and G.heldAt) then return false end
  return not (S._QuietZoneOpen and S._QuietZoneOpen())
end

-- The arbiter's first word on the Items board (GC.Sniper.OnThrottleReady, ahead of its drills).
-- While a page is wanted and a find's Check or a drill waits, the two take turns by the rule the
-- Items polls share the slot with their drills by (GC.DrillQueue.SlotTurn): a page, then a Check
-- or a drill, a find or drill near its age limit first, and a page at least one slot in three. The
-- loop's own finds go before the drills: their lots are bought within seconds. The pages used to
-- wait for every Check and drill, and while finds kept coming a round took 200 s instead of 19
-- (2026-11-24). With no page wanted, or nothing waiting, the arbiter's own order stands. True when
-- the turn is spent.
function S._GearShare(playerBusy, canDrill)
  if not G.on or not G.active or not G.MayRun(playerBusy) or not G.active:Wants() then return false end
  local finds = #liveFinds() > 0
  local queue = S._drillQueue
  local drills = queue ~= nil and queue:Depth() > 0 and canDrill()
  if not (finds or drills) then return false end
  local urgent = rounds:Urgent(GetTime()) or (drills and queue:Urgent())
  if GC.DrillQueue.SlotTurn({ batch = true, drill = true, urgent = urgent, run = G.run }) == "batch" then
    return page()
  end
  if finds and checkNext() then return true end
  -- The drills' turn: the arbiter's next step sends one.
  if drills then G.run = G.run + 1 end
  return false
end

-- The arbiter's turn (GC.Sniper.OnThrottleReady). `last`: the tail had nothing to ask, so the turn
-- is the loop's whoever's it was. True when the turn is spent.
function S._GearTurn(playerBusy, last)
  if not G.on then return false end
  if not G.MayRun(playerBusy) then
    if G.active then
      -- A page still on the wire is waited for, with nothing else sent over it: its answer is
      -- this round's, and read as anybody else's it would be folded into theirs. Held by the buy
      -- window, the class keeps that answer and waits; held by anything else, it ends there.
      if G.Hold(GetTime(), playerBusy) then return G.sent and onWire() end
      if G.sent and onWire() then
        G.stopping = true
        return true
      end
      G.Abort("held")
    end
    return false
  end
  unhold()
  G.stopping = false
  if not last and checkNext() then return true end
  local pass = G.active
  if not pass or not pass:Wants() then return false end
  if not last and S._slotTurn == "tail" then return false end
  return page()
end

-- The board's walk asks again about a row the loop reads itself only this often, while it reads.
-- (`partAt`: an item's part, asked of the client once; the walk asks for each row once a second.)
local recheckSeconds, partAt = S._RecheckSeconds, {}
if type(recheckSeconds) == "function" then
  function S._RecheckSeconds(deal, v)
    local seconds = recheckSeconds(deal, v)
    if not (G.on and G.ticked and G.readAt) or GetTime() - G.readAt > LIM.READING_SECONDS then return seconds end
    local part = partAt[deal.itemID] or partOf(deal.itemID)
    partAt[deal.itemID] = part
    if not (part and G.ticked[Loop.C.PARTS[part].name]) then return seconds end
    return math.max(seconds, LIM.RECHECK_SECONDS)
  end
end

-- A browse answer (GC.Sniper.OnBrowseResults, OnBrowseResultsAdded). True when it is the loop's.
function S._GearBrowse(added)
  local pass = G.active
  if not pass or not G.sent then return false end
  -- A pass whose query is out owns the list (the loop never sends beside one).
  if S._bookPass:IsPaging() and not S._bookPass:PendingStart() then
    G.Abort("pass")
    return false
  end
  -- No page of ours is out and the event brings no rows: the client's own refresh of the list after
  -- a purchase (AUCTION_HOUSE_BROWSE_RESULTS_UPDATED with nothing asked and the list as it was,
  -- GoldCapDB.browseBidTrace 01.12.2026) adds no page to the class. The list is still the class's,
  -- so nobody else reads it either.
  if not G.outAt and type(added) ~= "table" then return true end
  -- A keys batch written off just before this page went may still answer first.
  if S._keysOrphan and S._IsOrphanAnswer(C_AuctionHouse.GetBrowseResults()) then return true end
  G.outAt, G.resumed = nil, nil
  G.readAt = GetTime()
  if G.stopping then
    G.Abort("held")
    return true
  end
  pass:OnResultsAdded(added)
  return true
end

-- Four times a second while the auction house is open: starts a class when the loop may run,
-- ends a round that may not go on or whose page never came, and asks for the turn a waiting send
-- has nothing to ride on (an idle client that is ready already sends no readiness event).
-- The time the auction house stands open while G lists pieces, added to the count as it goes
-- (Loop.C.GEAR_OPEN_EVERY_SECONDS) and when it closes: the time the loop had to find them.
local function addOpen(now, closing)
  if not G.openAt then return end
  local seconds = math.floor(now - G.openAt)
  if seconds < (closing and 1 or Loop.C.GEAR_OPEN_EVERY_SECONDS) then return end
  G.openAt = G.openAt + seconds
  if ringWanted() then Loop.NoteGear(GC.db, time(), "open", seconds) end
end

-- The kinds ticked on ITEMS, read off the save each tick (the menu writes it, UI/SniperFrame_Camelot.lua).
-- A change gives the round up: what it read was of the old choice. The ring is made again for the
-- new one, and the next round starts at its first part.
local function readKinds()
  local scan = GC.ForeverScan
  local ticked = K.Ticked(scan and scan.Prefs and scan.Prefs() or nil)
  local key = K.Key(ticked)
  if key == G.kindsKey then return end
  -- A page of ours on the wire is waited for, as every stop waits (G.stopping): given up now, the
  -- list would be free for a keys batch, which would take the page's answer for its own. Its answer
  -- gives the round up (S._GearBrowse), and the next tick takes the new choice.
  if G.active and G.sent and onWire() then
    G.stopping = true
    return
  end
  if G.kindsKey then G.Abort("kinds") end
  G.kindsKey, G.ticked, G.firstPart = key, ticked, K.NextPart(ticked, 0)
  G.ring = newPass(K.Ring(ticked) or Loop.C.RING, ringRows, ringDone)
end

function G.Tick()
  if not G.on then return end
  readKinds()
  local now = GetTime()
  addOpen(now)
  if G.active then
    local stall = G.resumed and LIM.RESUME_STALL_SECONDS or LIM.STALL_SECONDS
    if G.sent and G.outAt and now - G.outAt > stall then return G.Abort("stall") end
    if not G.MayRun() then
      if G.Hold(now) then
        -- No readiness event rides a quiet client: the window's page is asked for here, once a
        -- second at most, as a class's own pages are below.
        if G.active:Wants() and not G.active:PendingStart() and now - G.pokeAt >= 1 and GC.Util.ThrottleReady()
            and GC.Util.ClaimThrottleSend("sniper") then
          G.pokeAt = now
          S.OnThrottleReady()
        end
        return
      end
      if G.sent and onWire() then G.stopping = true else G.Abort("held") end
      return
    end
    unhold()
  else
    if not G.MayRun() then
      -- Between two classes a hold is waited out (a keys batch goes there), but not for long: the
      -- class already read grows old, and the round's end would speak for lots long gone. The buy
      -- window is waited out for WINDOW_HOLD_SECONDS.
      local window = rounds:InRound() and G.Hold(now)
      if rounds:InRound() and not window and now - G.nextAt > LIM.BETWEEN_SECONDS then G.Abort("held") end
      return
    end
    G.heldAt = nil
    if now < G.nextAt then return end
    if not rounds:InRound() then
      rounds:BeginRound(now)
      G.round = G.round + 1
      G.unread, G.ringKeys = 0, 0
      G.classAt = G.firstPart
      partReadAt = {}
    end
    -- The ring goes once before each part of gear while G lists pieces; then the part.
    if G.ringBefore ~= G.classAt and not Loop.C.PARTS[G.classAt].notGear and ringWanted() then
      G.ringBefore = G.classAt
      G.active = G.ring
      G.ringRun, G.ringFrom, ringNext, G.ringRead = G.ringRun + 1, now, {}, 0
    else
      G.active = G.passes[G.classAt]
      G.classFrom = now
    end
    G.sent, G.outAt, G.stopping = false, nil, false
    G.active:Start("classes")
  end
  -- A class's first query is asked for at once; a page, which nearly always has a readiness event
  -- of its own coming, once a second at most.
  if G.active:Wants() and (G.active:PendingStart() or now - G.pokeAt >= 1) and GC.Util.ThrottleReady()
      and GC.Util.ClaimThrottleSend("sniper") then
    G.pokeAt = now
    S.OnThrottleReady()
  end
end

-- A keys batch of ours answers into the same list: held while a class is being read.
for _, name in ipairs({ "_TrySendKeysBatch", "_TrySendCapBatch" }) do
  local send = S[name]
  if type(send) == "function" then
    S[name] = function(...)
      if G.active then return false end
      return send(...)
    end
  end
end

-- A browse by an item's name that no Check of the player's waits on (the background walk's, a
-- hover's) waits while a class is read, as it does for a paging pass, and goes between two
-- classes: sent between two pages it would end every round the board has rows for. The player's
-- own Check carries its attempt and goes; the round ends for it (below).
local sendNaming = S._SendNaming
if type(sendNaming) == "function" then
  S._SendNaming = function(itemID, attempt)
    if G.active and not attempt then return "wait" end
    return sendNaming(itemID, attempt)
  end
end

-- Anybody else's browse replaces the list the round was paging: the player's, another addon's, a
-- pass, a browse by an item's name. The round ends there.
local function foreign()
  if G.active and G.sent and not G.sending then G.Abort("list taken") end
end
if type(hooksecurefunc) == "function" and C_AuctionHouse then
  for _, name in ipairs({ "SendBrowseQuery", "SearchForItemKeys", "SearchForFavorites" }) do
    if type(C_AuctionHouse[name]) == "function" then pcall(hooksecurefunc, C_AuctionHouse, name, foreign) end
  end
end

-- What became of a find (ClickUp 1an60dzy9nt): its Check's answer, from the one routing point every
-- live decision on a lot goes through (UI/SniperFrame.lua's evaluateLiveItemDeal), and the buy.
-- Written into the find's line of the save's journal, for reading where lots are lost.
-- `key`: the name of the row the Check was of, when an item has several.
function S._GearOutcome(itemID, decision, lotCount, key)
  local row = GC.ForeverDeals.LiveRow(key or itemID)
  if not row or type(decision) ~= "table" then return end
  local outcome
  if lotCount == 0 then
    outcome = "gone"
  elseif decision.candidate then
    outcome = "armed"
  else
    outcome = "refused:" .. tostring(decision.reasons and decision.reasons[1])
  end
  if decision.waiting then waiting[itemID] = true else waiting[itemID] = nil end
  Loop.NoteOutcome(GC.db, itemID, outcome, rowKeyText(row))
  if row.forever == "gearflip" then
    gearStep(itemID, row.unitPrice, outcome)
    -- Armed to be posted under another copy of the piece, not at the row's own post.
    if decision.candidate and (decision.exitUnit or 0) < (row.postUnit or 0) then
      gearStep(itemID, row.unitPrice, "under")
    end
  end
end

local bought = GC.ForeverDeals.Bought
function GC.ForeverDeals.Bought(itemID, qty, deal)
  local row = GC.ForeverDeals.LiveRow(deal and deal.slot or itemID)
  if row then
    Loop.NoteOutcome(GC.db, itemID, "bought", rowKeyText(row))
    if row.forever == "gearflip" then gearStep(itemID, row.unitPrice, "bought") end
  end
  -- A round goes on through the buy window now (G.Hold): what it read of the item before the buy
  -- would put the lot just bought back on the board at the round's end. The next round reads it.
  -- Of a version's row, only what it read of that version: the item's others still stand.
  if deal and deal.slot then
    rounds:Forget(itemID, { itemLevel = deal.keyLevel, itemSuffix = deal.keySuffix })
    rounds:Take(deal.slot)
  else
    rounds:Forget(itemID)
  end
  ringFound[itemID] = nil
  return bought(itemID, qty, deal)
end

-- The vendor price of an item the loop asked about is kept the moment the client has it.
local onItemInfo = GC.ForeverDeals.OnItemInfo
function GC.ForeverDeals.OnItemInfo(itemID)
  if onItemInfo then onItemInfo(itemID) end
  if G.asked[itemID] then
    G.asked[itemID] = nil
    GC.ForeverValue.Quality(itemID)
  end
end

-- The auction house opening and closing, on a frame of the loop's own: the Sniper's handlers
-- (GC.Sniper.OnAuctionHouseShow, OnAuctionHouseClosed) stay as they are.
function G.Open()
  G.on = true
  G.openAt = GetTime()
  G.nextAt = GetTime() + LIM.REST_SECONDS
  G.ticker = G.ticker or C_Timer.NewTicker(0.25, G.Tick)
end

function G.Close()
  G.Abort("closed")
  G.on = false
  addOpen(GetTime(), true)
  G.openAt = nil
  rounds:Clear()
  flipKeys, flipClass, readFrom, waiting = {}, {}, {}, {}
  ringNext, ringSight, ringSightAt, partReadAt, ringTag, ringFound = {}, {}, nil, {}, {}, {}
  for i = 1, #G.passes do G.passes[i]:Reset() end
  G.ring:Reset()
  if G.ticker then
    G.ticker:Cancel()
    G.ticker = nil
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:SetScript("OnEvent", function(_, event)
  if event == "AUCTION_HOUSE_SHOW" then G.Open() else G.Close() end
end)
