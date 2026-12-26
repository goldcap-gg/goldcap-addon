local _, GC = ...

-- Sniper fast loop, phase 1 (design doc §1 Book pass): a pure state machine over an injected
-- driver, like Core/AutoScan.lua -- no WoW API calls live here. Pages one SendBrowseQuery to
-- completion (HasFullBrowseResults), folding every row into
-- book[itemID] = { floor, qty, seenAt } and firing driver.onHit for anything that crosses
-- below its trigger. The caller (UI/SniperFrame.lua) owns the query's itemClassFilters (an
-- Enum lookup, a WoW global this module never touches), the trigger formula
-- (Core/Trigger.lua) and what happens with a hit or a row -- this module only knows "paging"
-- vs "not", and "the book says X changed" vs "the book says X is the same as last time".
--
-- It also never decides WHEN to send. Both of its sends -- the opening query and each next
-- page -- happen only inside OnThrottleReady, so the caller's arbiter is the single allocator
-- of the client's one throttled search slot; see obj:Start and obj:Wants below.
GC.BookPass = {}

function GC.BookPass.New(driver, opts)
  opts = opts or {}
  local widePassSeconds = opts.widePassSeconds or 300
  -- Whole-market coverage: how soon an unchanged floor whose hit the drill queue let go of
  -- undrilled (obj:Lost) may be reported again. A moved floor is reported at once, as always.
  local rehitSeconds = opts.rehitSeconds or 120
  -- How long a row stays readable through Seen() after Reset() -- the tooltip's live line
  -- (UI/SniperFrame.lua's LiveFloor). 0 keeps nothing, as before.
  local seenSeconds = opts.seenSeconds or 0
  local classFilters = opts.itemClassFilters or {}
  -- A classes pass's Enum.AuctionHouseFilter list, as Blizzard's search bar sends the qualities it
  -- ticks: WoW: Forever's ring of blue and purple gear (UI/SniperGearLoop_Camelot.lua). None
  -- otherwise, every quality, as every pass has always been sent.
  local qualityFilters = opts.filters or {}
  -- Which rows are worth carrying over Reset(): driver.keepSeen(itemID, row) when the caller has one
  -- (the tooltip's own test, UI/SniperFrame.lua's _LiveRow), else any row that is not one of its
  -- item's variants. A row nothing would print is a row kept for nothing.
  local keepSeen = driver.keepSeen or function(_, row) return not row.variants end

  local obj = {}
  local book = {}          -- itemID -> { floor, qty, seenAt, kind, variants, itemLevel }; SURVIVES
                            -- Abort() and every Start(). `variants` (true or nil): see foldRow.
  local classesSeen = {}   -- itemID -> true, for any item EVER folded by a classes pass this
                            -- session (survives Abort()/Start(), cleared only by Reset())
  local lost = {}          -- itemID -> true: its last hit left the drill queue undrilled (obj:Lost)
  local reportedAt = {}    -- itemID -> driver.now() of its last hit
  local rehits = 0         -- hits reported again after a loss, since /reload (/gc board; Reset leaves it)
  local recent = {}        -- itemID -> a row the tooltip could print (keepSeen), carried over Reset()
                            -- while younger than seenSeconds; see prune
  local passKeys = {}      -- itemID -> the variant key of its first row THIS pass (see foldRow)
  local kind = nil         -- nil | "classes" | "wide"
  local paging = false
  local pendingStart = false
  local pendingPage = false
  local rawWatermark = 0   -- #driver.getBrowseResults() already folded/emitted THIS pass
  local pagesThisPass = 0
  local passStartedAt = nil
  -- The clock starts at construction, not at the first pass: an untouched addon load must
  -- not force the very first pass (right after the AH opens, when speed matters most) to be
  -- the slow unfiltered one.
  local lastWideAt = driver.now()

  -- Lets go of every carried row Seen() can no longer answer with: past seenSeconds, or shadowed by
  -- this visit's book (Seen answers from the book first). An emptied table keeps the slots it grew
  -- to, so an empty one is replaced -- a big realm's close carries tens of thousands of rows -- also
  -- when Reset's own writes emptied it.
  local function prune()
    if next(recent) == nil then recent = {} return end
    local now = driver.now()
    local left = false
    for itemID, row in pairs(recent) do
      if book[itemID] or now - (row.seenAt or 0) >= seenSeconds then
        recent[itemID] = nil
      else
        left = true
      end
    end
    if not left then recent = {} end
  end

  local function queryFor(k)
    if k == "wide" then
      return { searchString = "", sorts = {}, filters = {}, itemClassFilters = {} }
    end
    return { searchString = "", sorts = {}, filters = qualityFilters, itemClassFilters = classFilters }
  end

  -- Hit = floor < trigger AND (floor changed since the previous pass OR qty grew). The first
  -- sighting of an item ever (prev == nil) counts as "changed": it seeds the book AND hits,
  -- per the design doc's "the first pass ... emits hits for everything below trigger".
  -- Whole-market coverage: an unchanged floor is news again once the drill queue has let its last
  -- hit go undrilled (obj:Lost) -- at most once per rehitSeconds, so a queue that keeps refusing an
  -- item is not handed it on every 7-14 s pass.
  local function foldRow(row)
    local itemKey = row.itemKey
    local itemID = itemKey and itemKey.itemID
    local floor = row.minPrice
    if not itemID or not floor or floor <= 0 then return end
    local qty = row.totalQuantity
    local prev = book[itemID]
    local now = driver.now()
    local trigger = driver.triggerFor(itemID, qty)
    local changed = not prev or prev.floor ~= floor or (qty or 0) > (prev.qty or 0)
    local again = not changed and lost[itemID] == true
      and (now - (reportedAt[itemID] or 0)) >= rehitSeconds
    -- driver.watchMoves(itemID): an item to drill again whenever its floor moves, at any price.
    local moved = prev ~= nil and prev.floor ~= floor and driver.watchMoves ~= nil
      and driver.watchMoves(itemID) == true
    local hit = (trigger and floor < trigger and (changed or again)) or moved
    -- The book is keyed by item, the browse list by item KEY: gear comes back as one row per item
    -- level, and every caged pet as item 82800 with its own species. The row kept is the last one
    -- folded, which says nothing about the item as a whole -- so an item seen as two variants in one
    -- pass is marked, for the rest of this visit, and Seen()'s reader (UI/SniperFrame.lua's
    -- LiveFloor) does not print it as the item's price. A caged pet is marked from its first row:
    -- whatever else is listed, its row is one species of the cage, never the cage's floor.
    local variantKey = (itemKey.itemLevel or 0) .. ":" .. (itemKey.itemSuffix or 0) .. ":"
      .. (itemKey.battlePetSpeciesID or 0)
    local variants = (prev and prev.variants) or (itemKey.battlePetSpeciesID or 0) > 0
      or (passKeys[itemID] ~= nil and passKeys[itemID] ~= variantKey) or nil
    passKeys[itemID] = passKeys[itemID] or variantKey
    -- The level is kept too: gear the auction house lists at ONE level is never marked above, and
    -- its row is that level's floor, not the item's -- the reader refuses a leveled row of anything
    -- that is not a commodity.
    book[itemID] = { floor = floor, qty = qty, seenAt = now, kind = kind, variants = variants,
      itemLevel = itemKey.itemLevel }
    if kind == "classes" then classesSeen[itemID] = true end
    if hit then
      lost[itemID] = nil
      reportedAt[itemID] = now
      if again then rehits = rehits + 1 end
      driver.onHit({ itemID = itemID, floor = floor, qty = qty, prev = prev, rehit = again or nil })
    end
  end

  local function finishPass()
    paging = false
    if kind == "wide" then lastWideAt = driver.now() end
    driver.onPassDone({ kind = kind, pages = pagesThisPass, items = rawWatermark, startedAt = passStartedAt,
      seconds = passStartedAt and (driver.now() - passStartedAt) or 0 })
    kind = nil
  end

  -- `added` is a page event's own rows (AUCTION_HOUSE_BROWSE_RESULTS_ADDED's addedBrowseResults),
  -- the rows the client appended to the list, as Blizzard's own browse list reads them. Without
  -- them the tail is cut from the whole list so far, which the client builds anew on every call:
  -- on a wide pass thousands of rows, many megabytes and tens of milliseconds a page, of which
  -- all but the last page were already folded. The rows are only read here, never written:
  -- Blizzard's list holds the same tables.
  local function handleResults(added)
    if not paging then return end
    pagesThisPass = pagesThisPass + 1
    local tail
    if type(added) == "table" then
      tail = added
      rawWatermark = rawWatermark + #added
    else
      local results = driver.getBrowseResults()
      tail = {}
      for i = rawWatermark + 1, #results do tail[#tail + 1] = results[i] end
      rawWatermark = #results
    end
    for i = 1, #tail do foldRow(tail[i]) end
    driver.onRows(tail, rawWatermark)
    if driver.hasFullBrowseResults() then
      finishPass()
    else
      pendingPage = true
    end
  end

  -- Start ARMS a pass; it never sends one. There is a single throttled search slot and the
  -- arbiter (UI/SniperFrame.lua's OnThrottleReady) is its only allocator -- a pass that sent
  -- its own first query the moment the throttle happened to be ready took that slot before
  -- the arbiter could weigh it against a drill-down, the watch loop or the verify walk. With
  -- Auto's two-second breather the pass is armed again almost immediately, so "whoever asks
  -- the client first" resolved to "the pass, always", and the checks that judge the rows on
  -- screen only ran once the scan stopped. The caller pokes the arbiter after arming (see
  -- startFullScan) so an idle-but-ready client still starts at once.
  function obj:Start(k)
    kind = k
    paging = true
    pendingStart = true
    pendingPage = false
    rawWatermark = 0
    pagesThisPass = 0
    passStartedAt = driver.now()
    for itemID in pairs(passKeys) do passKeys[itemID] = nil end
    prune()
  end

  function obj:OnResultsUpdated() handleResults() end
  function obj:OnResultsAdded(added) handleResults(added) end

  -- Sends whichever of "the pass hasn't started yet" or "a page is due" is pending, at most
  -- one per call. Returns true only if it actually sent something -- the arbiter's own
  -- contract (see UI/SniperFrame.lua's OnThrottleReady) for every slot consumer in this file.
  function obj:OnThrottleReady()
    if pendingStart then
      pendingStart = false
      driver.sendBrowseQuery(queryFor(kind))
      return true
    end
    if not pendingPage then return false end
    pendingPage = false
    driver.requestMoreBrowseResults()
    return true
  end

  -- Does the pass want the slot? Asked by the arbiter BEFORE it decides whose turn it is --
  -- OnThrottleReady above both answers and acts, so it cannot be the question as well.
  function obj:Wants() return pendingStart or pendingPage end

  -- Narrower: armed and never sent. A pending PAGE always has a browse event behind it and
  -- therefore a throttle-ready event to ride; a pending START may have nothing at all coming,
  -- which is why the caller's ticker nudges the arbiter for this case and only this one.
  function obj:PendingStart() return pendingStart end

  -- A pass given up says so (driver.onAbort, when the driver has one): whoever waits for its end
  -- (Core/ForeverScan.lua's browse, through UI/SniperFrame.lua) would otherwise wait out its own
  -- timer for an onPassDone that is never coming.
  function obj:Abort()
    local was, k = paging, kind
    paging = false
    pendingStart = false
    pendingPage = false
    kind = nil
    if was and driver.onAbort then driver.onAbort({ kind = k, pages = pagesThisPass, items = rawWatermark }) end
  end

  -- Everything this module remembers is a claim about one Auction House session's order
  -- book: the book itself (what each item's floor was last time we looked) and whatever pass
  -- was mid-flight. Neither survives the AH closing -- a book kept across the close makes the
  -- first pass of the next session silent about every item whose price has not moved since,
  -- which is exactly the pass that most needs to say something. The wide-pass clock is NOT
  -- reset: it paces an expensive unfiltered pass against wall time, and reopening the AH does
  -- not make one more urgent. `forget`: nothing of this visit is to be told later either.
  function obj:Reset(forget)
    -- The book itself must not survive (see above), but what it saw may still be told: each row
    -- younger than seenSeconds that the tooltip could print (keepSeen) moves to `recent`, in place
    -- of whatever an earlier close left there for its item, and anything older there is let go.
    -- Only those: every other row of the last book would be kept for nothing until the next close.
    local now = driver.now()
    for itemID, row in pairs(forget and {} or book) do
      recent[itemID] = (now - (row.seenAt or 0) < seenSeconds and keepSeen(itemID, row)) and row or nil
    end
    for itemID in pairs(book) do book[itemID] = nil end
    prune()
    for itemID in pairs(passKeys) do passKeys[itemID] = nil end
    for itemID in pairs(classesSeen) do classesSeen[itemID] = nil end
    for itemID in pairs(lost) do lost[itemID] = nil end
    for itemID in pairs(reportedAt) do reportedAt[itemID] = nil end
    kind = nil
    paging = false
    pendingStart = false
    pendingPage = false
    rawWatermark = 0
    pagesThisPass = 0
    passStartedAt = nil
  end

  function obj:IsPaging() return paging end

  -- The pass under way, for DEALS' AUTO readout (Core/AutoReadout.lua): its kind, the pages and
  -- rows read so far and its seconds. nil between passes.
  function obj:Progress()
    if not paging then return nil end
    return { kind = kind, pages = pagesThisPass, items = rawWatermark,
      seconds = passStartedAt and (driver.now() - passStartedAt) or 0 }
  end

  function obj:IsWidePassDue()
    return (driver.now() - lastWideAt) >= widePassSeconds
  end

  function obj:Book() return book end

  -- What the book last saw of an item: this session's row, or the one carried over the last
  -- Reset() while it is younger than seenSeconds. The caller applies its own window.
  function obj:Seen(itemID) return book[itemID] or recent[itemID] end

  -- Lets go of what the last closes carried that is past seenSeconds now. The caller schedules it
  -- seenSeconds after a close (UI/SniperFrame.lua's OnAuctionHouseClosed), when every row that close
  -- carried has aged out; a later close's rows are younger and stay, and the book is never touched,
  -- so a visit open when it runs keeps everything it has seen.
  function obj:Prune() prune() end

  -- True once an itemID has ever been folded by a CLASSES pass this session (i.e. it is
  -- in-class), regardless of what pass folded it most recently. Distinct from "does the book
  -- have a row for it right now" -- an item can leave the book (Reset) but classesSeen only
  -- clears with it.
  function obj:SeenByClasses(itemID) return classesSeen[itemID] == true end

  -- The drill queue let this item's hit at `floor` go undrilled (UI/SniperFrame.lua's
  -- _OnDrillLost): its unchanged floor may be reported again, rehitSeconds after the last report.
  -- Only while the book still shows that floor. An entry for a floor the book has since moved off
  -- can age out after the new floor's own hit was drilled, and says nothing about the floor on
  -- offer now; an item the book has never seen is news at its first sighting anyway.
  function obj:Lost(itemID, floor)
    local entry = book[itemID]
    if entry and entry.floor == floor then lost[itemID] = true end
  end

  function obj:Rehits() return rehits end

  return obj
end
