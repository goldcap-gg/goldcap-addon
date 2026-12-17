local _, GC = ...

-- WoW: Forever: gear listed under what a vendor pays, found while it is still there.
--
-- The Deals board is built from the full scan, which the server allows once in fifteen minutes and
-- which is about thirty seconds old by the time a row of it is checked. A lot under the vendor
-- price with a real margin is bought inside those seconds: Precision Bow at 22s against a vendor's
-- 24s 26c was in the 12:08 scan and gone from the live search four seconds after the save (owner's
-- client, 2026-11-16). So between scans the auction house is browsed class by class, weapons then
-- armor, round after round (UI/SniperGearLoop_Camelot.lua owns the requests). Measured the same
-- day: 2,263 weapon keys in 5 pages and 2.9 s, 11,700 armor keys in 24 pages and 15.5 s, six
-- rounds back to back with no throttling. A browse row is one item key (item, level, suffix) with
-- its cheapest price and how many are up, which is all the vendor test needs. The server does not
-- honour the price sort, so a class is read whole. It does honour subclasses and qualities: armor
-- is read in parts, and the pieces the gear flips buy have a ring of their own (C.PARTS, C.RING).
-- Pets are read last, a page of their own.
--
-- Pure: this module judges rows and keeps a round's figures. It sends nothing and reads no clock
-- but the one it is handed.
GC.ForeverGearLoop = GC.ForeverGearLoop or {}
local L = GC.ForeverGearLoop

L.C = {
  -- What a round reads, in this order, each part whole (ClickUp 1an60e00aga; probes on the owner's
  -- client, 2026-12-02, GoldCapDB.splitBrowseProbe): weapons (3,640 keys in 8 pages), then armor in
  -- the parts of the client's own armor tree (Camelot Blizzard_AuctionData.lua, where cloaks are
  -- cloth): cloth 15 pages, leather 11, mail 10, the rest 12. Read in parts, armor gave every key
  -- read whole gave (10 of 22,530 missed, each relisted while its part was read, none of another
  -- subclass) in the same 30 s, and the server sent no key outside a part's subclasses. A ring
  -- (RING) goes between two parts. Enum.ItemClass and Enum.ItemArmorSubclass values: Weapon 2,
  -- Armor 4; Generic 0, Cloth 1, Leather 2, Mail 3, Plate 4, Cosmetic 5, Shield 6, Libram 7, Idol 8,
  -- Totem 9, Sigil 10, Relic 11.
  PARTS = {
    { name = "weapons", itemClassFilters = { { classID = 2 } } },
    { name = "cloth", itemClassFilters = { { classID = 4, subClassID = 1 } } },
    { name = "leather", itemClassFilters = { { classID = 4, subClassID = 2 } } },
    { name = "mail", itemClassFilters = { { classID = 4, subClassID = 3 } } },
    { name = "rest", itemClassFilters = { { classID = 4, subClassID = 0 }, { classID = 4, subClassID = 4 },
      { classID = 4, subClassID = 5 }, { classID = 4, subClassID = 6 }, { classID = 4, subClassID = 7 },
      { classID = 4, subClassID = 8 }, { classID = 4, subClassID = 9 }, { classID = 4, subClassID = 10 },
      { classID = 4, subClassID = 11 } } },
    -- Pets (Miscellaneous / CompanionPet, the query of Blizzard's own Pet category): 46 keys on the
    -- owner's market on 2026-12-17, one page. They came with the full scan alone, so a cheap one put up
    -- after it was seen a quarter of an hour later or never. `notGear`: judged as the full scan's rows
    -- of such items are (GC.ForeverItemMarket's NOT_GEAR), and never in the ring.
    { name = "pets", notGear = true, itemClassFilters = { { classID = 15, subClassID = 2 } } },
  },
  -- Blue and purple weapons and armor alone, read before each part while goldcap.gg's gear flips
  -- list pieces (GCF1's G, Core/ForeverGearFlips.lua). Enum.AuctionHouseFilter.RareQuality and
  -- EpicQuality, as Blizzard's search bar sends the qualities it ticks; the server sends no other
  -- quality. Measured 2026-12-02 (GoldCapDB.rareBrowseProbe, splitBrowseProbe): about 690 keys in 2
  -- pages and a second, every key of every piece G listed that the whole reads saw (473 rows), five
  -- rings a round adding 4 s to it with no throttling. A lot of a piece the flips buy is seen within
  -- one part's read, 11 s at most, rather than once a round (60 to 78 s).
  RING = { name = "ring", itemClassFilters = { { classID = 2 }, { classID = 4 } }, filters = { 9, 10 } },
  -- Items a page may ask the client about when no vendor price is kept for them, or one is kept that
  -- the client has not given this session and a lot is under. Asking is a load
  -- (Core/ForeverValue.lua): thousands at once made 130-200 ms frames (owner's client, 2026-11-13).
  -- At about 0.6 s a page a new install learns the ~4,700 unloaded armor items over a few rounds,
  -- and the answers are kept in the save from then on.
  ASKS_PER_PAGE = 25,
  -- A hit whose Check could not go out is let go after this long: the next round reports the lot
  -- again if it is still up.
  HIT_WAIT_SECONDS = 30,
  -- A hit with this little of that wait left is urgent: its Check goes ahead of the next page
  -- (GC.DrillQueue.SlotTurn, UI/SniperGearLoop_Camelot.lua's GC.Sniper._GearShare).
  URGENT_SECONDS = 10,
  -- Thirty rounds: a minute of weapons-only rounds (about 8 pages each, Core/ForeverKinds.lua), a
  -- minute of cloth and two of everything, the kinds menu's in-game check, all stay in the journal.
  KEEP_ROUNDS = 30,
  KEEP_HITS = 30,
  -- How long the gear flips' count remembers a lot it found (L.GearFind): the longest a lot stands.
  GEAR_LOT_SECONDS = 48 * 3600,
  -- How often the time the auction house stands open is added to the count, so a /reload or a
  -- logout with it open loses no more than this.
  GEAR_OPEN_EVERY_SECONDS = 30,
}

local function whole(n)
  return type(n) == "number" and n == n and n > 0 and n == math.floor(n)
end

--- The part of C.PARTS (its index) an item of `classID` and `subClassID` is read in, nil for one no
--- part reads.
function L.PartOf(classID, subClassID)
  for i, part in ipairs(L.C.PARTS) do
    for _, f in ipairs(part.itemClassFilters) do
      if f.classID == classID and (f.subClassID == nil or f.subClassID == subClassID) then return i end
    end
  end
  return nil
end

--- "item/level/suffix", the key as the save and the trace print it.
function L.KeyText(key)
  if type(key) ~= "table" then return "?" end
  return ("%d/%d/%d"):format(key.itemID or 0, key.itemLevel or 0, key.itemSuffix or 0)
end

--- One round's bookkeeping. `driver`:
---   vendorFor(itemID)  what a vendor pays for one, once the client gave it this session
---                      (GC.ForeverValue.ConfirmedVendorUnit, asking nothing); nil before that, or
---                      when none is paid. A lot is judged under it alone
---   keptFor(itemID)    (optional) what a vendor pays for one as the kept answers say, confirmed or
---                      not: a lot under it whose vendorFor is nil is asked about, not judged
---   known(itemID)      whether an answer about the item is kept (a kept "no vendor price" included)
---   listed(itemID)     whether the board already shows a row of the item (optional)
---   marketFor(itemID, key, unit)  (optional, ClickUp 1an60dzy9nt) the key's version judged against
---                      what that version sells for (GC.ForeverItemMarket), an answer when `unit` is
---                      a deal at it, else nil
---   onPush(itemID)     (optional) a lot the board took as a new row, for DEALS' AUTO readout
function L.New(driver)
  local obj = {}
  local round = nil      -- { startedAt, rows, pages, under = { [itemID] = { variants } }, asked }
  local queue = {}       -- hits waiting for their Check: { itemID, unit, at }
  local asked = {}       -- itemID -> true: the client was asked about it this session

  function obj:BeginRound(now)
    round = { startedAt = now, rows = 0, pages = 0, under = {}, keys = {}, underCount = 0, unknown = 0, hits = 0,
      market = {}, marketCount = 0 }
  end

  function obj:InRound() return round ~= nil end

  -- When the round under way began, nil between rounds.
  function obj:StartedAt() return round and round.startedAt or nil end

  -- A page of browse rows. Answers:
  --   under    the rows cheaper than the vendor price, each { itemID, key, unit, qty, vendor };
  --   ask      items the client may be asked about now (ASKS_PER_PAGE at most, each once a
  --            session): those with no kept answer, and those under a kept vendor price the client
  --            has not given this session (a hotfix may have changed it since);
  --   market   the rows far under what their version sells for, each { itemID, key, unit, qty,
  --            market } (`market`: driver.marketFor's answer).
  function obj:Fold(rows)
    local under, ask, market = {}, {}, {}
    if not round or type(rows) ~= "table" then return under, ask, market end
    round.pages = round.pages + 1
    for i = 1, #rows do
      local row = rows[i]
      local key = type(row) == "table" and row.itemKey or nil
      local itemID = type(key) == "table" and key.itemID or nil
      if whole(itemID) then
        round.rows = round.rows + 1
        local unit, qty = row.minPrice, row.totalQuantity
        if whole(unit) and whole(qty) then
          local vendor = driver.vendorFor(itemID)
          local isUnder = whole(vendor) and unit < vendor
          local deal = driver.marketFor and driver.marketFor(itemID, key, unit) or nil
          -- Every key with lots of an item the board shows, or is about to, is kept for its Check.
          local keys = round.keys[itemID]
          if not keys and (isUnder or deal or (driver.listed and driver.listed(itemID))) then
            keys = {}
            round.keys[itemID] = keys
          end
          local variant
          if keys then
            variant = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0,
              battlePetSpeciesID = key.battlePetSpeciesID or 0, floor = unit, qty = qty, vendor = vendor,
              market = deal }
            keys[#keys + 1] = variant
          end
          if deal then
            local seen = round.market[itemID]
            if not seen then
              seen = {}
              round.market[itemID] = seen
              round.marketCount = round.marketCount + 1
            end
            seen[#seen + 1] = variant
            market[#market + 1] = { itemID = itemID, key = key, unit = unit, qty = qty, market = deal }
          end
          if whole(vendor) then
            if isUnder then
              local seen = round.under[itemID]
              if not seen then
                seen = {}
                round.under[itemID] = seen
                round.underCount = round.underCount + 1
              end
              seen[#seen + 1] = variant
              under[#under + 1] = { itemID = itemID, key = key, unit = unit, qty = qty, vendor = vendor }
            end
          else
            local kept = driver.keptFor and driver.keptFor(itemID) or nil
            local waits = whole(kept) and unit < kept
            if waits or not driver.known(itemID) then
              if not waits then round.unknown = round.unknown + 1 end
              if not asked[itemID] and #ask < L.C.ASKS_PER_PAGE then
                asked[itemID] = true
                ask[#ask + 1] = itemID
              end
            end
          end
        end
      end
    end
    return under, ask, market
  end

  --- The keys with lots this round has read of an item the board shows, shaped as a browse by the
  --- item's name leaves them (UI/SniperFrame.lua's GC.Sniper._named): the Check searches the
  --- cheapest. For an item under the vendor price, from its first such key on.
  function obj:Variants(itemID)
    return round and round.keys[itemID] or nil
  end

  --- Every item the round keeps keys of, with them.
  function obj:Tracked()
    return round and round.keys or {}
  end

  --- The round read both classes whole. Answers its figures, with `under`: the items it saw under
  --- the vendor price, and `market`: the items it saw far under what their version sells for. A
  --- live row of any other item is of a lot that is gone.
  function obj:EndRound(now)
    local r = round
    round = nil
    if not r then return nil end
    return { seconds = now - r.startedAt, rows = r.rows, pages = r.pages, under = r.under,
      underCount = r.underCount, unknown = r.unknown, hits = r.hits, market = r.market,
      marketCount = r.marketCount }
  end

  --- The round was cut short (a scan, the player's own search, the auction house closing): what it
  --- saw proves nothing about the lots it did not reach.
  function obj:AbortRound() round = nil end

  --- The player bought a lot of the item: what the round read of it before the buy is of lots that
  --- may be gone, and its end would put the row back. The next round reads the item again, and its
  --- waiting Check goes too. With `key` ({ itemLevel, itemSuffix }) only what was read of that key:
  --- the item's other versions are rows of their own.
  function obj:Forget(itemID, key)
    if round then
      for _, seen in ipairs({ round.under, round.market, round.keys }) do
        local rest = {}
        for _, v in ipairs(key and seen[itemID] or {}) do
          if v.itemLevel ~= key.itemLevel or v.itemSuffix ~= key.itemSuffix then rest[#rest + 1] = v end
        end
        seen[itemID] = #rest > 0 and rest or nil
      end
    end
    if not key then self:Take(itemID) end
  end

  --- A lot the board took as a new row waits for its Check. `itemID`: the row's name on the board,
  --- its item or its item and version (GC.ForeverDeals.KeyOf), as for every function of the queue.
  --- `kind`: its row's ("gearflip" for a gear flip's), kept with it for the gear flips' count
  --- (L.NoteGear).
  function obj:Push(itemID, unit, now, kind)
    if round then round.hits = round.hits + 1 end
    if driver.onPush then driver.onPush(itemID) end
    for i = #queue, 1, -1 do
      if queue[i].itemID == itemID then table.remove(queue, i) end
    end
    queue[#queue + 1] = { itemID = itemID, unit = unit, at = now, kind = kind }
  end

  --- A lot already on the board waits for another Check (a gear flip's that waited for a read of
  --- its class): queued as Push queues, and counted as no new find.
  function obj:Requeue(itemID, unit, now, kind)
    for i = #queue, 1, -1 do
      if queue[i].itemID == itemID then table.remove(queue, i) end
    end
    queue[#queue + 1] = { itemID = itemID, unit = unit, at = now, kind = kind }
  end

  --- The waiting hits, oldest first, without those past HIT_WAIT_SECONDS, which are let go and
  --- answered second.
  function obj:Waiting(now)
    local late = {}
    for i = #queue, 1, -1 do
      if now - queue[i].at > L.C.HIT_WAIT_SECONDS then late[#late + 1] = table.remove(queue, i) end
    end
    return queue, late
  end

  --- Whether a waiting hit is near HIT_WAIT_SECONDS (URGENT_SECONDS left).
  function obj:Urgent(now)
    for i = 1, #queue do
      if now - queue[i].at >= L.C.HIT_WAIT_SECONDS - L.C.URGENT_SECONDS then return true end
    end
    return false
  end

  function obj:Take(itemID)
    for i = #queue, 1, -1 do
      if queue[i].itemID == itemID then return table.remove(queue, i) end
    end
    return nil
  end

  function obj:Clear()
    round, queue = nil, {}
  end

  return obj
end

--- The save's journal of the loop (GoldCapDB.foreverGearLoop, made by the first round, only on
--- Forever): the last rounds and the last lots found, for reading how the loop does in the game.
---   { v = 1, rounds = { "at seconds rows pages under unknown market unread ringKeys" },
---     hits = { "at key unit vVendor|mMedian|gUsual checkedAfter [=outcome ...]" } }
--- A gear flip's find (Core/ForeverGearFlips.lua) is "g" and its usual price; its rounds count it
--- under `market`. A find the ring saw first (C.RING) ends in " ring". `ring` (made by the first ring
--- find, ClickUp 1an60e00aga) counts the ring's worth: { since, finds, only }: `finds` the lots of a
--- gear flip the ring saw first, `only` those the next whole read of their part no longer listed
--- at that price, which a loop without the ring would never have seen. `gear` (L.NoteGear) counts
--- what became of the gear flips' finds.
--- `unread`: keys cheap enough for their dearest version whose own version the client did not say
--- (no sample link yet), so a round with no market find can be told from one that could not look.
--- A round line before 0.33.0 has neither; a find's outcomes (NoteOutcome) follow it.
--- `ringKeys`: the keys the round's last whole ring read (C.RING, or the ticked gear's alone,
--- Core/ForeverKinds.lua): one ring's, so rounds of any choice compare. 0 with no ring; a line before
--- 0.53.0 has none. A narrowed armor ring sends subclass and quality
--- filters together, which no probe had measured: this is how the game says it answers them.
function L.Journal(root, create)
  if type(root) ~= "table" then return nil end
  local j = root.foreverGearLoop
  if j == nil and create then
    j = { v = 1, rounds = {}, hits = {} }
    root.foreverGearLoop = j
  end
  if type(j) ~= "table" or j.v ~= 1 or type(j.rounds) ~= "table" or type(j.hits) ~= "table" then return nil end
  return j
end

local function keep(list, line, cap)
  list[#list + 1] = line
  while #list > cap do table.remove(list, 1) end
end

function L.NoteRound(root, at, figures)
  local j = L.Journal(root, true)
  if not j or type(figures) ~= "table" then return end
  keep(j.rounds, ("%d %.1f %d %d %d %d"):format(at, figures.seconds or 0, figures.rows or 0,
    figures.pages or 0, figures.underCount or 0, figures.unknown or 0)
    .. (" %d %d %d"):format(figures.marketCount or 0, figures.unread or 0, figures.ringKeys or 0), L.C.KEEP_ROUNDS)
end

-- `ref`: what a vendor pays, for kind "market" the version's median sale, for kind "gearflip" the
-- usual price.
local HIT_KIND = { market = "m", gearflip = "g" }
function L.NoteHit(root, at, keyText, unit, ref, checkedAfter, kind, via)
  local j = L.Journal(root, true)
  if not j then return end
  keep(j.hits, ("%d %s %d %s%d %s"):format(at, keyText, unit, HIT_KIND[kind] or "v", ref,
    checkedAfter and ("%.1f"):format(checkedAfter) or "-") .. (via == "ring" and " ring" or ""), L.C.KEEP_HITS)
end

--- One more of the ring's counts (`what`: "finds" or "only", above).
function L.NoteRing(root, at, what)
  local j = L.Journal(root, true)
  if not j or (what ~= "finds" and what ~= "only") then return end
  if type(j.ring) ~= "table" then j.ring = { since = at, finds = 0, only = 0 } end
  j.ring[what] = (tonumber(j.ring[what]) or 0) + 1
end

--- The gear flips' count (ClickUp 1an60e0083n), made by its first note: where the lots of the pieces
--- goldcap.gg's gear flips buy are lost between the loop's find and the buy.
---   gear = { since, open, rings, found, again, checked, left, late, gone, armed, bought, goneAtBuy,
---            ["refused:<reason>"] }
--- `open`: the seconds the auction house stood open while G listed pieces; `rings`: the whole rings
--- (C.RING) read, so the loop's own running time; `found`: the lots of a piece new on the board, and
--- `again` those the count had found before (the board starts empty after a /reload and on each
--- visit to the auction house). The rest count a lot once, whatever the sessions and the Checks:
--- `checked` its Check went out; `left` it was let go before one, its row gone from the board or
--- moved (bought by somebody else, or another lot settled the row); `late` it waited
--- HIT_WAIT_SECONDS for one; and what the Check and the player made of it (NoteOutcome's outcomes):
--- `goneAtBuy` the player's buy got "The item was not found." (UI/SniperFrame_Camelot.lua).
--- `under` counts beside `armed`: the Check priced the piece under another copy of it.
--- A lot can count under more than one: refused while its keys were unread, then armed.
--- `gearLots` keeps the lots found, by "item:unit", for GEAR_LOT_SECONDS: { at, <step> = true }.
local GEAR_COUNTS = { open = true, rings = true, found = true, again = true, checked = true, left = true,
  late = true, gone = true, armed = true, under = true, bought = true, goneAtBuy = true }
local function gearCount(what)
  return type(what) == "string" and (GEAR_COUNTS[what] or what:find("^refused:") ~= nil)
end

--- One more of the counts (`n` of them, 1 when nil; whole seconds for `open`).
function L.NoteGear(root, at, what, n)
  if not gearCount(what) then return end
  local add = n == nil and 1 or (type(n) == "number" and n == n and n >= 0 and math.floor(n)) or nil
  if not add then return end
  local j = L.Journal(root, true)
  if not j then return end
  if type(j.gear) ~= "table" then j.gear = { since = at } end
  j.gear[what] = (tonumber(j.gear[what]) or 0) + add
end

--- A lot of a piece new on the board: `found`, or `again` for one the count already keeps.
function L.GearFind(root, at, itemID, unit)
  if not (whole(itemID) and whole(unit)) then return end
  local j = L.Journal(root, true)
  if not j then return end
  if type(j.gearLots) ~= "table" then j.gearLots = {} end
  for key, lot in pairs(j.gearLots) do
    if type(lot) ~= "table" or type(lot.at) ~= "number" or at - lot.at > L.C.GEAR_LOT_SECONDS then
      j.gearLots[key] = nil
    end
  end
  local key = itemID .. ":" .. unit
  if j.gearLots[key] then return L.NoteGear(root, at, "again") end
  j.gearLots[key] = { at = at }
  L.NoteGear(root, at, "found")
end

--- A step of a lot GearFind keeps (`what`, above), counted once a lot. A lot it does not keep (a
--- row of the full scan's) counts nothing.
function L.GearStep(root, at, itemID, unit, what)
  if not gearCount(what) then return end
  local j = L.Journal(root, false)
  local lot = j and type(j.gearLots) == "table" and j.gearLots[tostring(itemID) .. ":" .. tostring(unit)] or nil
  if type(lot) ~= "table" or lot[what] then return end
  lot[what] = true
  L.NoteGear(root, at, what)
end

--- What became of the newest find of the item: "gone" (its Check found no lot), "armed" (Buy is
--- ready), "refused:<reason>", "bought", "goneAtBuy" (the buy was answered "The item was not
--- found."). The same outcome twice in a row is written once. `keyText` (L.KeyText): the newest find
--- of that key, for an item with a row a version.
function L.NoteOutcome(root, itemID, outcome, keyText)
  local j = L.Journal(root, false)
  if not j or type(itemID) ~= "number" or type(outcome) ~= "string" then return end
  local prefix = keyText and " " .. keyText .. " " or " " .. itemID .. "/"
  for i = #j.hits, 1, -1 do
    local line = j.hits[i]
    if line:find(prefix, 1, true) then
      local tag = " =" .. outcome
      if line:sub(-#tag) ~= tag then j.hits[i] = line .. tag end
      return
    end
  end
end
