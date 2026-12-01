local _, GC = ...

-- WoW: Forever's browse of all gear between scans (Core/ForeverGearLoop.lua says why and what was
-- measured). Loaded by GoldCap_Camelot.toc alone, after UI/SniperFrame.lua, whose no-op hooks it
-- replaces (GC.Sniper._GearShare, GC.Sniper._GearTurn, GC.Sniper._GearBrowse, GC.Sniper._GearRingDue,
-- GC.Sniper._GearOtherKeyFloor). Retail never loads it.
--
-- While Auto is on and the Items board is up, where Auto's own pass stands down, weapons and then
-- armor are browsed whole, round after round. A key listed under what a vendor pays becomes a row
-- of the Items board at once (GC.ForeverDeals.Live) and is given a live Check on the next turn,
-- by the key the round saw it under. So does a key far under what its own version sells for on the
-- house (GC.ForeverDeals.LiveMarket, ClickUp 1an60dzy9nt), and a key of a piece goldcap.gg's gear
-- flips buy, in their window (GC.ForeverDeals.LiveGearFlip, Core/ForeverGearFlips.lua). It buys
-- nothing: a purchase is the player's click in the buy window, as for every other row.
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
local S = GC.Sniper
if not (Loop and S and GC.BookPass and GC.ForeverDeals and GC.ForeverValue) then return end

local LIM = {
  STALL_SECONDS = 20,   -- a page not answered in this long is not coming: the round ends
  HOLD_SECONDS = 5,     -- how long a stop waits for the page on the wire before giving it up
  REST_SECONDS = 2,     -- after a round cut short
  GAP_SECONDS = 0.5,    -- between two classes: the turn a waiting keys batch goes in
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
}

local G = { on = false, classAt = 1, active = nil, sent = false, outAt = nil, stopping = false,
  sending = false, run = 1, nextAt = 0, pokeAt = 0, ringAt = -LIM.RING_SECONDS, asked = {}, passes = {},
  round = 0 }
S._gear = G

local function trace(tag)
  if GC.Util and GC.Util.Trace then GC.Util.Trace(tag) end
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
local function marketFor(itemID, key, unit)
  local IM, D = GC.ForeverItemMarket, GC.Data
  -- goldcap.gg's gear flips (GCF1's G, Core/ForeverGearFlips.lua) first, by their own window, before
  -- anything is read of versions: whatever the key's suffix, and whether or not the payload tells
  -- versions apart. While a piece of the item is held the screen ends here: no second piece, and no
  -- "Under market" row of it either.
  local F = GC.ForeverGearFlips
  if F then
    local flip = F.Sighting(itemID, unit, time())
    if flip == false then return nil end
    if flip then
      flip.key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 }
      return flip
    end
  end
  if not (IM and D and D.ForeverVersionsKnown and D.ForeverVersionsKnown()) then return nil end
  local rule = IM.C.GEAR
  local version
  local top = D.ForeverVersionTop(itemID)
  if top then
    if unit > math.floor(math.min(top, rule.maxRef - 1) * rule.share) then return nil end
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
    ref = IM.Reference(version and D.ForeverVersionSales(itemID, version) or D.ForeverSales(itemID), true) or false
    refs[slot] = ref
  end
  if not ref or unit > ref.ceiling then return nil end
  return { ref = ref, version = version, ceiling = ref.ceiling, vendor = GC.ForeverValue.VendorUnit(itemID, false),
    key = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0 } }
end

-- Alone under the post across versions (the site's StrategyBuy `aloneUnderPost`): a gear flip's
-- Check searches the one key its row was seen under, and WoW: Forever files a random-suffix piece
-- under one key per suffix, so a cheaper lot of another suffix never reaches that search. The browse
-- reads every key with its cheapest lot: for each item G lists, the loop keeps them here, with the
-- round that read them (G.round, counted at each round's start) and the class:
--   flipKeys[itemID]["level:suffix"] = { itemLevel, itemSuffix, floor, round, class }
-- A key counts until a whole read of its class no longer lists it, as a row stands until a whole
-- round no longer sees it. A round given up (a purchase, the player's own search) lets nothing go.
-- And the Check passes only while the item's class (flipClass) was read whole lately, the last
-- whole read of it begun (readFrom) no more than LIM.KEY_SECONDS ago: S._GearMarketFresh. Otherwise
-- it waits (market_unread, the row kept), and the next whole read of the class asks again
-- (waiting). The auction house closing drops them all.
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
      keys[level .. ":" .. suffix] = { itemLevel = level, itemSuffix = suffix, floor = unit, round = G.round,
        class = G.classAt }
      flipClass[itemID] = G.classAt
    end
  end
end

local function dropUnlisted(class)
  for itemID, keys in pairs(flipKeys) do
    for k, seen in pairs(keys) do
      if seen.class == class and seen.round ~= G.round then keys[k] = nil end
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

-- Whether the loop read the item's class whole lately, its read begun LIM.KEY_SECONDS ago at most.
function S._GearMarketFresh(itemID)
  local from = flipClass[itemID] and readFrom[flipClass[itemID]]
  return from ~= nil and GetTime() - from <= LIM.KEY_SECONDS
end

local rounds = Loop.New({
  vendorFor = function(itemID) return GC.ForeverValue.VendorUnit(itemID, false) end,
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

-- The client is asked about an item with no kept vendor price: asking loads it, and its answer
-- (GET_ITEM_INFO_RECEIVED, below) is kept for every round after.
local function askAbout(list)
  for i = 1, #list do
    local itemID = list[i]
    if not GC.ForeverValue.VendorUnit(itemID) and not GC.ForeverValue.Known(itemID) then
      G.asked[itemID] = true
      if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
    end
  end
end

-- A key far under what its version sells for goes to the board as an "Under market" row, and a key
-- in the gear flips' window as a gear flip row.
local function takeMarket(m, settled)
  local flip = m.market.kind == "gearflip"
  local live = flip and GC.ForeverDeals.LiveGearFlip or GC.ForeverDeals.LiveMarket
  if live(m.itemID, m.unit, m.qty, m.market, time(), settled) ~= "new" then return false end
  rounds:Push(m.itemID, m.unit, GetTime())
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
  noteFlipKeys(tail)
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

local function endRound()
  local figures = rounds:EndRound(GetTime())
  if not figures then return end
  G.lastRound = figures.seconds -- DEALS' AUTO readout
  refs = {}
  -- Every key of each item is read now: its row settles on the sighting that makes most -- the
  -- cheapest key under the vendor price, a key far under its version's median, or a key in the gear
  -- flips' window -- and a row of an item the round saw none of these ways is of a lot that is gone.
  local fresh, seen = false, {}
  for itemID in pairs(figures.under) do seen[itemID] = true end
  for itemID in pairs(figures.market or {}) do seen[itemID] = true end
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
    if GC.ForeverDeals.LiveBest(itemID, sightings, time()) == "new" then
      local row = GC.ForeverDeals.LiveRow(itemID)
      if row then rounds:Push(itemID, row.unitPrice, GetTime()) end
      fresh = true
    end
    local keys = {}
    for i = 1, #under do keys[#keys + 1] = under[i] end
    for i = 1, #market do keys[#keys + 1] = market[i] end
    nameFrom(itemID, keys)
  end
  local gone = GC.ForeverDeals.LiveKeep(seen)
  figures.unread = G.unread
  Loop.NoteRound(GC.db, time(), figures)
  trace(("gear: round %.1f s, %d rows, %d under vendor, %d under market, %d unknown, %d gone"):format(figures.seconds,
    figures.rows, figures.underCount, figures.marketCount or 0, figures.unknown, gone))
  if fresh or gone > 0 then repaint() end
end

local function classDone()
  G.active, G.sent, G.outAt, G.stopping = nil, false, nil, false
  -- The class is read whole: every key of each of its items the board shows is known, so their
  -- Checks, the fold's rows' too, search the cheapest key with no browse by name of their own.
  for itemID, variants in pairs(rounds:Tracked()) do nameFrom(itemID, variants) end
  dropUnlisted(G.classAt)
  readFrom[G.classAt] = G.classFrom
  -- A gear flip of the class whose Check waited for this read is asked again on the next turn.
  for itemID in pairs(waiting) do
    if flipClass[itemID] == G.classAt then
      waiting[itemID] = nil
      local row = GC.ForeverDeals.LiveRow(itemID)
      if row then rounds:Requeue(itemID, row.unitPrice, GetTime()) end
    end
  end
  G.classAt = G.classAt + 1
  if G.classAt > #Loop.C.CLASSES then
    G.classAt = 1
    endRound()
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

local function newPass(classID)
  return GC.BookPass.New({
    now = time,
    sendBrowseQuery = function(query)
      trace("gear: SendBrowseQuery class " .. classID)
      G.sent = true
      sendOurs(C_AuctionHouse.SendBrowseQuery, query)
    end,
    requestMoreBrowseResults = function() sendOurs(C_AuctionHouse.RequestMoreBrowseResults) end,
    hasFullBrowseResults = function() return C_AuctionHouse.HasFullBrowseResults() end,
    getBrowseResults = function() return C_AuctionHouse.GetBrowseResults() end,
    triggerFor = function() return nil end,
    onHit = function() end,
    onRows = onRows,
    onPassDone = classDone,
  }, { widePassSeconds = math.huge, itemClassFilters = { { classID = classID } } })
end
for i, classID in ipairs(Loop.C.CLASSES) do G.passes[i] = newPass(classID) end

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
  G.classAt = 1
  G.nextAt = GetTime() + LIM.REST_SECONDS
  trace("gear: round given up (" .. tostring(why) .. ")")
end

-- Whether the loop may ask the auction house anything now. `windowAside`: as if the buy window,
-- and a purchase under way, were not up (G.Hold).
function G.MayRun(playerBusy, windowAside)
  if not G.on or not S._AutoOnItems(windowAside) then return false end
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
  for _, hit in ipairs(rounds:Waiting(GetTime())) do list[#list + 1] = hit end
  local live = {}
  for i = 1, #list do
    local row = GC.ForeverDeals.LiveRow(list[i].itemID)
    if row and row.unitPrice == list[i].unit then
      live[#live + 1] = { hit = list[i], row = row }
    else
      rounds:Take(list[i].itemID)
    end
  end
  return live
end

-- The new lots' Checks, oldest first: one query at most.
local function checkNext()
  local live = liveFinds()
  for i = 1, #live do
    local hit, row = live[i].hit, live[i].row
    local named = S._named[hit.itemID]
    if named then named.at = GetTime() end
    if S._CheckNow(row) then
      rounds:Take(hit.itemID)
      G.run = G.run + 1
      local key = named and named.entry and GC.KeyPoll.VariantKeyFor(named.entry, 0) or { itemID = hit.itemID }
      Loop.NoteHit(GC.db, time(), Loop.KeyText(key), hit.unit, row.refUnit, GetTime() - hit.at, row.forever)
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
function G.Tick()
  if not G.on then return end
  local now = GetTime()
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
      G.unread = 0
      G.classAt = 1
    end
    G.active, G.sent, G.outAt, G.stopping = G.passes[G.classAt], false, nil, false
    G.classFrom = now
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
function S._GearOutcome(itemID, decision, lotCount)
  if not GC.ForeverDeals.LiveRow(itemID) or type(decision) ~= "table" then return end
  local outcome
  if lotCount == 0 then
    outcome = "gone"
  elseif decision.candidate then
    outcome = "armed"
  else
    outcome = "refused:" .. tostring(decision.reasons and decision.reasons[1])
  end
  if decision.waiting then waiting[itemID] = true else waiting[itemID] = nil end
  Loop.NoteOutcome(GC.db, itemID, outcome)
end

local bought = GC.ForeverDeals.Bought
function GC.ForeverDeals.Bought(itemID, qty)
  if GC.ForeverDeals.LiveRow(itemID) then Loop.NoteOutcome(GC.db, itemID, "bought") end
  -- A round goes on through the buy window now (G.Hold): what it read of the item before the buy
  -- would put the lot just bought back on the board at the round's end. The next round reads it.
  rounds:Forget(itemID)
  return bought(itemID, qty)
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
  G.nextAt = GetTime() + LIM.REST_SECONDS
  G.ticker = G.ticker or C_Timer.NewTicker(0.25, G.Tick)
end

function G.Close()
  G.Abort("closed")
  G.on = false
  rounds:Clear()
  flipKeys, flipClass, readFrom, waiting = {}, {}, {}, {}
  for i = 1, #G.passes do G.passes[i]:Reset() end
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
