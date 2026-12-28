-- What the Sell tab's services (GoldCap/Services/Sell) share, in the first of their files to load:
-- GC.SellState, the state they and the screen read; GC.SellView,
-- what they ask of the screen, which the view's files (UI/Sell/) fill; and GC.SellUtil, the checks every one
-- of them makes on a number, a position and a pin.
local _, GC = ...

GC.Sell = GC.Sell or {}

-- Every service's module table, empty until its own file fills it, so a file can hold any other's
-- at load and call into it at run time, whichever loaded first. Calls between them go through the
-- table, never through a copy taken at load, so a spec that replaces one reaches every caller.
-- Fresh on every load, as the file locals they replace were: a reload starts every file over.
GC.SellQuotes, GC.SellBags, GC.SellCompose = {}, {}, {}
GC.SellOwned, GC.SellWalk, GC.SellPost = {}, {}, {}

GC.Sell.QUOTE_STALE_SECONDS = (GC.QuoteCache and GC.QuoteCache.MAX_AGE_SECONDS) or 10
-- How old a quote may be and still back a Post or a Repost.
--
-- The Sniper's 10s window is right for a purchase: it commits gold against one
-- price point. A listing competes over hours, and 10s made Post effectively
-- unclickable -- pricing the whole tab takes longer than that, so by the time
-- the walk finished the first row's quote had already expired, and clicking Post
-- only ever started another walk. Wide enough that a click lands, narrow enough
-- that the price on screen is the price you get.
--
-- Two minutes since 2026-12-04 (owner's choice, ClickUp 1an60e00rj6): at 45 s a reopened
-- auction house, or a row a few presses away, had to be checked again first, one search at a
-- time, and posting waited on it. A listing undercut in those two minutes is what the walk's
-- next look at the row, and the cancel suggestions, are for.
GC.Sell.SELL_QUOTE_ACTION_AGE = 120
-- A quote younger than this is not re-asked about: it is already fresh enough for every
-- decision on this screen, and re-pricing it burns one of the walk's throttled server round
-- trips that a never-priced row further down the list needed. 30 sits under
-- SELL_QUOTE_ACTION_AGE (120) by more than a whole pass takes, so a quote is renewed before
-- the Post/Repost window on it ever closes. This is what turned the permanent
-- "PRICING N/24" grind into an empty steady-state pass.
GC.Sell.QUOTE_REWALK_AGE = 30
-- How long "the auction house answered: nothing listed" is remembered and treated like a
-- fresh quote. Without this, an item with zero live listings was indistinguishable from one
-- never asked about -- its cache entry was wiped on the empty answer -- so EVERY pass re-asked
-- it (or burned the full request timeout on one that never answers), which is what ground a
-- tab full of niche items to a crawl. A manual Refresh wipes these: the player asked for real.
GC.Sell.EMPTY_ANSWER_AGE = 60

GC.SellState = {
  positions = {}, ownedLots = {}, quotes = {},
  -- Whether this session has read the player's own auctions yet (GC.Sell.OnOwnedAuctions). Until
  -- it has, ownedLots is empty and a listed lot looks like one in no bag and on no auction.
  ownedRead = false,
  -- ...and whether one of those reads answered a query (not a re-read of the client's cache, which
  -- can miss a lot): what a listed piece is weighed against in GC.Acquisitions.RepairSuffixKeys.
  ownedAnswered = false,
  -- The same since the auction house was last opened: the lots of the visit before may have sold.
  ownedThisVisit = false,
  -- A copy of the rows the read that made the lots gave, those lots, and when (GetTime): a read with
  -- the same rows soon after keeps them (GC.Sell.OnOwnedAuctions).
  ownedRows = nil, ownedRowsLots = nil, ownedRowsAt = nil,
  -- The sold rows the owned list still holds until their gold is collected (NormalizeOwnedLots'
  -- second list), for MY LOTS' SOLD OUT, its banner and the deck's badge (Core/SoldLots.lua).
  soldLots = {},
  -- Whether the last answer of the owned list held no lot at all (GC.Sell.OnOwnedAuctions).
  ownedAnswerEmpty = nil,
  -- When each sold row was first seen, for "51 min ago" (GC.SoldLots.Stamp), and when the last
  -- owned read was. Kept for the session: a sale stays dated across closing the auction house.
  soldSeen = {}, soldReadAt = nil,
  -- The MY LOTS section each position was last filed under with a live price, by positionKey
  -- (GC.SellViewModel.LotSections): a refresh that drops the prices for a moment leaves it there.
  lotSections = {},
  -- The posting queue, DERIVED, never stored: rebuilt by Compose.Positions() every time positions
  -- are, straight from GC.PostQueue.Build(positions). There is deliberately no separate stateful
  -- queue with an index into it -- a post empties that item from the bags, so the entry drops out
  -- of the very next build on its own. A stored queue is a second source of truth that can
  -- disagree with the bags, which is exactly the class of bug this codebase has been bitten by
  -- before (see the price-ladder and market-value postmortems). Both default to {} so the toolbar
  -- control has something sane to paint before the very first compose ever runs.
  queueEntries = {}, queueSkipped = {},
  -- The positions in the bags the player has not marked for selling, each with the reason it
  -- would have been held back for: out of the queue, their rows still tagged, and the dock's hint
  -- when nothing on hand is selling (Core/PostQueue.lua's Build).
  notSelling = {},
  -- The cancel twin, same statelessness contract: rebuilt from the positions on every compose,
  -- never kept as its own list with an index. A confirmed cancel makes the lot vanish from
  -- GetOwnedAuctions, so the entry drops out of the very next build on its own.
  -- `cancelJudged`: the same list with the lots whose cancel is on its way from a row's own button
  -- still in it, nil with none: where their rows stand until the answer.
  cancelEntries = {}, cancelSkipped = {}, cancelJudged = nil,
  -- What the last compose built the positions from, for a price answer to price them again
  -- without composing (Services/Sell/Compose.lua's Reprice): GC.SellPositions.Build's input and its
  -- second answer, the items whose market figures it read, the positions it made and a key of what
  -- else it read. `bagsMoved`: the bags changed since (GC.Sell.OnBagsChanged).
  composeArgs = nil, composeBasis = nil, composeLooked = nil, composedPositions = nil, composeInputs = nil,
  bagsMoved = false,
  bagStock = {},
  -- itemIDs whose OWNED lots could not be told commodity-from-item yet (Owned.Classify).
  -- Read by GC.Sell.OnItemKeyInfo, which re-keys those lots the moment the client learns the
  -- answer -- without it a lot stayed filed under a guessed key until the next owned-auctions
  -- query happened to come round.
  ownedAwaitingKind = {},
  -- Still "all": hiding the player's live listings behind a filter to answer "what
  -- can I list" would trade one blind spot for another. What changed is the order
  -- -- everything postable now sorts to the top (see SellViewModel.Order) -- and a
  -- Sellable chip for narrowing to it deliberately.
  -- Prices the seller typed, keyed by position. Deliberately NOT persisted and deliberately not
  -- a second source of truth about what to list at: BuildPostPlan is still the one place a post
  -- price is decided, and this is only what gets handed to it. Cleared when the position is
  -- posted (the stock leaves the bags and the row with it) or when the box is emptied.
  priceOverrides = {},
  -- How many units the seller asked one Post to list, keyed the same way and kept the same way:
  -- not persisted, handed to BuildPostPlan, spent with the post that carried it
  -- (GC.Sell._SpendPrice). Only ever under what one click could list; "all of it" is no entry.
  quantityOverrides = {},
  -- The duration (1, 2 or 3) the player picked for a position's next post, keyed the same way:
  -- written only by WoW: Forever's post panel, read by GC.Sell.PostDurationFor and by the click's
  -- own copy of it (Services/Sell/Post.lua), forgotten when the auction house closes.
  durationOverrides = {},
  -- The client's deposit quotes (GC.SellBags.Deposit), by positionKey .. "\1" .. duration:
  -- { quantity, deposit }. The click cannot quote, so a post's pin copies the one quoted at paint
  -- or compose for the same quantity and duration. Forgotten when the auction house closes.
  depositQuotes = {},
  -- WoW: Forever: this visit's posts certain to be ours (GC.Sell.OnAuctionCreated), by
  -- positionKey: a list of { auctionID, quantity, unitPrice }. Core/ForeverPace.lua counts each as
  -- already up until the owned list holds its auctionID, so a second POST before that list catches
  -- up does not list another batch. Forgotten when the auction house closes.
  pacePosted = {},
  -- The dock walks the selling list once a visit (owner, 2026-10-10): what was posted this visit,
  -- and what the player passed over with SKIP, by positionKey. Out of the walk until the auction
  -- house is closed (GC.Sell._HoldDoneInQueue, GC.Sell.Reset); a row click still puts either in
  -- the dock. queueDone is what they took out of the queue, for the rows' tags.
  postedThisVisit = {},
  -- Posted whole, by positionKey: how many the bags held when all of it went up. The row leaves
  -- the posting deck at once, for as long as the bags still count exactly that (UI/Sell/List.lua).
  postedOut = {},
  passedThisVisit = {},
  queueDone = {},
  -- The item the player put in the dock by clicking its row, by positionKey; nil while the dock
  -- shows the walk's next. Once posted or passed it moves to the item after it (UI.Dock.MoveOn).
  dockKey = nil,
  -- The item the player put in the dock by key (UI/Sell/Keys.lua): the dock waits on its price
  -- rather than pass it over (UI.Dock.Current).
  dockPicked = nil,
  -- The item whose last POST was answered "enough are up already", by positionKey, and when
  -- (GC.Sell.PlanPress).
  heldPress = nil, heldPressAt = nil,
  -- Whether the WHEEL button is lit, so that the mouse wheel posts (UI/Sell/Keys.lua). For the visit.
  wheelLit = nil,
  -- The followed group the GROUPS row (UI/Sell/Toolbar.lua) narrows the posting deck and POST's
  -- walk to: nil for all of it, "mine" for every followed group's items, else one group's key
  -- (Core/GroupRules.lua's GroupOf), with its name as the chip showed it. Kept until the auction
  -- house is closed (GC.Sell.Reset).
  group = nil, groupName = nil,
  -- "post" and "listed" are the two DECKS this tab is built on (SellViewModel.Deck). "cancelqueue"
  -- is a transient FOCUS state the CANCEL control sets for a single render, so its head entry
  -- lands on row 1 -- a deck is what the switch paints, a focus state is not.
  filterMode = "post",
  -- Where each position sits, remembered across renders (SellViewModel.Settle). Thrown away only
  -- when the player changes the list -- a deck, a chip, a group -- or the auction house closes
  -- (GC.Sell.Reset), never by a refresh of any kind, a quote landing or an owned-auction scan.
  -- Those change numbers, not places.
  rowPlaces = {},
  -- `drawnPlaces` (nil until the list is first drawn) is where each row is drawn, which the SELLING
  -- split and MY LOTS's sections move away from rowPlaces; the pricing walk asks in that order.
  -- `priority` holds items a CLICK asked about while a pass was already running (Post/Repost on a
  -- row whose quote had aged out). Deliberately outside `queue`: splicing into that array put the
  -- item in a slot the walk then stepped over -- and a queue rebuilt by Walk.Begin, which is
  -- what the owned-auctions phase ends in, dropped it outright. Walk.Advance drains this before
  -- the queue's own next step, so the row the player is standing on is answered first.
  -- `passEndedAt` is when the last whole pass ended, which times the next (Walk.lua's
  -- scheduleNextWalk) and survives the auction house closing; `fullPass` marks the walk running as
  -- one; `visit` is a Refresh for the auction house opening or the tab being shown (Walk.Begin);
  -- `lots` says the last pass took in all of MY LOTS, not the posting deck's 40 (Walk.Follow).
  -- `sent` counts every message this tab has put on the auction house (a price check, the
  -- listings query, the bulk batch): GC.Sell.OnThrottleReady answers whether its turn sent one.
  refresh = { generation = 0, phase = "idle", queue = {}, index = 0, pending = nil, awaiting = nil,
    drain = {}, priority = {}, sent = 0 },
  walkRepeatToken = 0, watchdogToken = 0, quoteExpiryGeneration = 0,
  -- The armed post, cancel and removal: the row each stands on and what its first click pinned.
  postingRow = nil, postingPin = nil,
  repostingRow = nil, repostPin = nil,
  -- The cancel last sent and not yet answered, `{ auctionID, at, inQueue }` (Post.CancelSent in
  -- Services/Sell/Cancel.lua), when the last one was sent, when the pointer was last on a row's
  -- Cancel lot, and the CANCEL button's run (Core/CancelRun.lua).
  cancelOut = nil, cancelAt = nil, cancelHoverAt = nil, cancelRun = nil,
  removingRow = nil, removePin = nil,
  -- renderRows holds a render back while a post, a cancel or a removal is armed; the disarm that
  -- lets the last of them go renders it.
  deferredRender = false,
  -- One-shot: Compose.Positions() runs on every refresh tick, and re-merging the persisted store
  -- on every one of them would let a persisted quote silently resurrect over a quote this
  -- session has already, correctly, forgotten (an empty answer via Walk.SkipPending). Guarded on
  -- GC.db existing at all -- the very first compose can run before ADDON_LOADED has -- so a
  -- session with no store yet simply retries on the next compose instead of flipping the flag on
  -- nothing.
  quotesSeeded = false,
  -- One entry per rested item, `{ at = when, answered = did the auction house actually reply }`.
  -- The second field is the whole point. A request that timed out and a reply that genuinely
  -- carried no listings both earn the item a rest -- re-asking either on the very next pass is
  -- what burned the walk's slots -- but only one of them is an ANSWER, and only an answer may be
  -- shown to the player as "none"/"Nothing listed". This was a bare timestamp, so an item that
  -- never came back was reported on screen, and by /gc sellstate, as the auction house saying it
  -- was unlisted.
  emptyAnswers = {},
  -- Where every position's current ItemLocation is built and cached: at paint time (renderRows,
  -- through its two call sites in UI/Sell/List.lua), never inside a click. WoW: Forever's taint
  -- engine blocks a protected auction house call once the same hardware click has run Blizzard's
  -- own Lua-side ItemLocation mixin code ahead of it -- whether or not the result is kept -- so
  -- onPostClick in UI/Sell/Dock.lua never calls ItemLocation:CreateFromBagAndSlot, or
  -- GC.Sell._SlotKey (which does, for a non-commodity stack), itself. Mirrors Auctionator: it
  -- builds itemInfo.location when a bag item is picked, well before its own Post click
  -- (Source_ModernAH/Selling/Hooks.lua's SelectOwnItem), and the click only reads that stored field.
  bagLocationCache = {},
  -- positionKey -> the last name a position was shown under, for the session. The client names an
  -- item it has not loaded yet "" (ContainerItemInfo.itemName is a string that is never nil, and an
  -- owned lot's link reads "[]" the same way), and on WoW: Forever items went unloaded in the middle
  -- of a REFRESH: rows painted blank, and some stayed blank until something repainted them. Keyed by
  -- position, not item: every caged pet is item 82800, "Pet Cage". Never reset -- a position's name
  -- does not change within a session.
  knownNames = {},
}

-- What the services ask of the screen. The view's files (UI/Sell/) fill every slot when they load; until they
-- have, and in a spec that loads the services alone, each does nothing and the tab reads as never
-- built.
local function nothing() end
GC.SellView = {
  render = nothing,      -- renderRows: rebuild the rows from the composed positions
  status = nothing,      -- setStatus(text): the status line, and the buttons that carry it
  pin = nothing,         -- UI.List.Repin: the rows the dock reads drawn again after the queue moved
  paintQueue = nothing,  -- the dock's POST control
  paintCancel = nothing, -- the dock's CANCEL control
  paintDeck = nothing,   -- the deck switch's two counts
  notePost = nothing,    -- GC.Sell._NotePost(text, tone, seconds): the dock's note on the player's own post
  endPostNote = nothing, -- GC.Sell._EndPostNote(heldOnly): that note let go
  moveOn = nothing,      -- UI.Dock.MoveOn(positionKey): the dock, and an open panel, go on to the next item
  leave = nothing,       -- UI.List.Leave(positionKey): a row posted whole fades out and the list closes up
  attached = function() return false end, -- GC.Sell.Attach has built the tab
  isShown = nothing,     -- the tab's own shown flag; nil until it is built
  dockPosition = nothing, -- the position the dock's POST would post now (UI.Dock.Current)
}

local MAX_EXACT = 9007199254740991

local function exact(value)
  return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
    and value == math.floor(value) and value >= 0 and value <= MAX_EXACT
end

local function safeAdd(left, right)
  if not exact(left) or not exact(right) or left > MAX_EXACT - right then return nil end
  return left + right
end

local function safeMultiply(left, right)
  if not exact(left) or not exact(right) or (left ~= 0 and right > math.floor(MAX_EXACT / left)) then return nil end
  return left * right
end

-- One key per position for the typed price. The scope key carries the character and region as
-- well, which is what keeps a price chosen on one character from following the same item onto
-- another; positionKey alone is the fallback for a position composed before a scope exists.
local function overrideKey(position)
  if type(position) ~= "table" then return nil end
  -- positionKey, not scopeKey: the decoration (Core/SellPositions) has to key the same table,
  -- and it runs over positions that do not all carry a scope yet. The Sell tab composes for
  -- one character at a time anyway, so this cannot leak a price across characters in practice.
  local key = position.positionKey
  return type(key) == "string" and key ~= "" and key or nil
end

-- What Post would list this position at right now: the seller's own number when they have
-- given one, otherwise whatever GoldCap worked out. Both go through the SAME grid rounding
-- BuildPostPlan applies, for the lot's kind, so the figure in the box is the figure that gets
-- sent: on WoW: Forever a copper price typed for an item rounds up to the next whole silver
-- there, as any typed copper does on retail (a green at 1s 10c never went up, owner, 2026-11-06).
local function effectivePostUnit(position)
  local key = overrideKey(position)
  local chosen = key and GC.SellState.priceOverrides[key] or nil
  local rec = type(position.postRecommendation) == "table" and position.postRecommendation.unit or nil
  local unit = chosen or rec
  if not exact(unit) or unit <= 0 then return nil, chosen ~= nil end
  local isCommodity = GC.SellPositions and GC.SellPositions.IsCommodity
  local commodity = isCommodity and isCommodity(position) or false
  return (GC.Flips.SilverUp and GC.Flips.SilverUp(unit, commodity)) or unit, chosen ~= nil
end

-- What SELL lowered this position's price from, and why (Core/ForeverLowered.lua's ForPosition), or
-- nil. Read live, as effectivePostUnit is: a price typed since the last compose is the seller's own.
local function loweredPrice(position)
  local key = overrideKey(position)
  if key and GC.SellState.priceOverrides[key] then return nil end
  return type(position.lowered) == "table" and position.lowered or nil
end

-- How many units Post would list for this position right now, the most it could, whether the
-- first is the seller's own number, and why (GC.SellPositions.PostQuantity's word). The most is
-- what one click can list (the largest stack of a normal item, a commodity's whole pool:
-- SellPositions' postableQty, else the bag count); a number the seller gave counts only under it.
-- The rest is the one quantity rule the post plan and the queue read too, at the price and the
-- duration this post would go up at. Read live, like effectivePostUnit, so the row, the panel and
-- the queue move as the number is typed.
local function postQuantity(position)
  local most = exact(position.postableQty) and position.postableQty > 0 and position.postableQty
    or exact(position.bagQty) and position.bagQty or 0
  local key = overrideKey(position)
  local chosen = key and GC.SellState.quantityOverrides[key] or nil
  local qty, why = GC.SellPositions.PostQuantity(position, chosen, most, (effectivePostUnit(position)),
    (GC.Sell.PostDurationFor(position)))
  -- Held from the queue because enough are up (WoW: Forever), but POST lists all of it when the player
  -- asks (GC.Sell.PlanPress), and that is the number to show: a ring in the bags stood at HOW MANY 0 and
  -- YOU GET 0 under a lit POST (owner, 2026-12-27).
  if why == "enough" then qty = most end
  return qty, most, why == "typed", why
end

-- A listing duration index the posting calls take (1, 2 or 3), or nil for anything else.
local function validIndex(v)
  return (v == 1 or v == 2 or v == 3) and v or nil
end

local function context()
  return GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
end

local function activeScope(position)
  local scope = context()
  if type(position) ~= "table" or type(position.positionKey) ~= "string"
      or type(scope) ~= "table" or type(scope.char) ~= "string" or scope.char == ""
      or type(scope.region) ~= "string" or scope.region == "" then return nil, nil end
  local scopeKey
  if GC.Acquisitions and GC.Acquisitions.ScopeKey then
    scopeKey = GC.Acquisitions.ScopeKey(position.positionKey, scope)
  else
    scopeKey = table.concat({ scope.region, scope.char, position.positionKey }, "\1")
  end
  if scopeKey ~= position.scopeKey then return nil, nil end
  return scope, scopeKey
end

local function exactRenderEntry(row, pin)
  return row and pin and type(row.renderEntryID) == "string" and row.renderEntryID ~= ""
    and row.renderEntryID == pin.renderEntryID and pin.row == row and pin.action == row.action
    and pin.position == row.position
end

-- The name GC.Util.ItemName knows (it asks the client to load one nobody can say yet: the walk's
-- next pass, five seconds on, finds it), else "Item N".
local function itemName(itemID)
  return GC.Util.ItemName(itemID) or (GC.L["Item %d"]):format(itemID or 0)
end

GC.SellUtil = { exact = exact, safeAdd = safeAdd, safeMultiply = safeMultiply, overrideKey = overrideKey,
  effectivePostUnit = effectivePostUnit, loweredPrice = loweredPrice, postQuantity = postQuantity,
  validIndex = validIndex,
  context = context, activeScope = activeScope, exactRenderEntry = exactRenderEntry, itemName = itemName }

-- The tab's journal, kept in the save (GoldCapDB.sellJournal, the last JOURNAL_KEEP lines): what
-- each POST press did, when each price check went out and came back and who asked for it, and
-- what became of each post. /gc board's timeline holds about eight seconds of a busy auction
-- house, and a posting session needs minutes: owner, 2026-12-04, POST took two or three presses
-- on rows the walk had not reached, and the first press after reopening the auction house seemed
-- to do nothing. A line is "<time()> <GetTime()> <what> <fields...>", one string, so the save
-- holds a line per entry. Never written in a click ahead of its protected call: a press that
-- posts is noted after the call (UI/Sell/Dock.lua's onPostClick).
GC.SellJournal = { KEEP = 2000 }
function GC.SellJournal.Note(what, ...)
  local db = GC.db
  if type(db) ~= "table" then return end
  local list = db.sellJournal
  if type(list) ~= "table" then
    list = {}
    db.sellJournal = list
  end
  local clock = _G.GetTime and _G.GetTime() or 0
  local parts = { tostring(time()), ("%.2f"):format(clock), tostring(what) }
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  list[#list + 1] = table.concat(parts, " ")
  while #list > GC.SellJournal.KEEP do table.remove(list, 1) end
end

-- A position's quote id for the journal: the key the walk searches by.
function GC.SellJournal.Key(position)
  if type(position) ~= "table" then return "?" end
  return tostring(position.quoteKey or position.itemID or "?")
end

-- What the pricing walk searches for. A quote id is an itemID -- a commodity, or an item priced
-- by its bare key as the tab always has -- or, for an item-level variant keyed from its bag
-- slot's own ItemKey (GC.Sell._SlotKey), that variant's position key "item:id:level:suffix:pet":
-- its market is its own, and the bare key answers with the item's cheapest variant, which is
-- another item's price. Returns the itemID and the ItemKey to search and read by.
function GC.Sell._QuoteItemKey(id)
  if type(id) == "number" then return id, C_AuctionHouse.MakeItemKey(id) end
  local itemID, level, suffix, pet = tostring(id):match("^item:(%d+):(%d+):(%d+):(%d+)$")
  itemID = tonumber(itemID)
  if not itemID then return nil, nil end
  return itemID, C_AuctionHouse.MakeItemKey(itemID, tonumber(level), tonumber(suffix), tonumber(pet))
end

-- The followed group a position's item is in, its key and its name (Core/GroupRules.lua's
-- GroupOf, read by the item ID its key starts with: "commodity:<id>", "item:<id>:..."), or nil:
-- in no group, a key naming no item, or no GroupRules loaded (both games load it).
function GC.Sell.GroupKeyOf(positionKey)
  local itemID = type(positionKey) == "string" and tonumber(positionKey:match("^%a+:(%d+)")) or nil
  if not (itemID and GC.GroupRules and GC.GroupRules.GroupOf) then return nil end
  local key, name = GC.GroupRules.GroupOf(itemID)
  return key, name
end

-- Whether a position is in what the GROUPS row picked (GC.SellState.group): everything with
-- nothing picked, any followed group's item under "mine", else that one group's items.
function GC.Sell.InPickedGroup(positionKey)
  local picked = GC.SellState.group
  if picked == nil then return true end
  local key = GC.Sell.GroupKeyOf(positionKey)
  if picked == "mine" then return key ~= nil end
  return key == picked
end

-- The seller's default price (Settings, POSTING, retail only like the row that sets it): "match",
-- "under" or "market", which every item opens at in place of GoldCap's own price
-- (Core/SellPositions.lua's decoratePosition); nil, GoldCap's own, for anything else. Not in
-- GC.DEFAULTS, so a save that never chose one holds nothing (the precedent cancelUndercutPct set).
function GC.Sell.DefaultPrice()
  local settings = type(GC.db) == "table" and GC.db.settings
  local sniper = type(settings) == "table" and settings.sniper
  local id = type(sniper) == "table" and sniper.defaultPrice or nil
  if id == "match" or id == "under" or id == "market" then return id end
  return nil
end

-- The duration index (1 to 3) a position's next post goes up at, and why: "picked" (the player
-- chose it for this post, GC.SellState.durationOverrides), "rule" (a followed group's), "slow"
-- (WoW: Forever's slow sellers, set only by Core/ForeverPace.lua) or "setting"
-- (settings.sniper.postDuration, 2 when that is not one of the three). Each counts only when it is
-- 1, 2 or 3. The live rule for paint, quotes and the queue; the Post click keeps a plain-field copy
-- (Services/Sell/Post.lua's PreparePost), and spec/forever_post_duration_spec.lua pins that the two
-- agree.
function GC.Sell.PostDurationFor(position)
  local key = overrideKey(position)
  local picked = validIndex(key and GC.SellState.durationOverrides[key])
  if picked then return picked, "picked" end
  local p = type(position) == "table" and position or {}
  -- WoW: Forever's gear flips post for 24 h (Core/SellPositions.lua's flipDurationIndex).
  local flip = validIndex(p.flipDurationIndex)
  if flip then return flip, "gearflip" end
  local rule = validIndex(p.ruleDurationIndex)
  if rule then return rule, "rule" end
  local slow = validIndex(p.slowDurationIndex)
  if slow then return slow, "slow" end
  local settings = type(GC.db) == "table" and type(GC.db.settings) == "table" and GC.db.settings.sniper
  return validIndex(type(settings) == "table" and settings.postDuration) or 2, "setting"
end

-- WoW: Forever's "Post slow sellers for 24 h" (Settings): on unless the player turned it off. Not
-- in GC.DEFAULTS, so a retail save never holds the key (the cancelUndercutPct precedent).
function GC.Sell.SlowSellersOn()
  local settings = type(GC.db) == "table" and GC.db.settings
  local sniper = type(settings) == "table" and settings.sniper
  return not (type(sniper) == "table" and sniper.foreverSlowSellers24h == false)
end

-- WoW: Forever's "Lower the price of gear that keeps coming back" (Settings): the same, on unless
-- turned off.
function GC.Sell.LowersReturned()
  local settings = type(GC.db) == "table" and GC.db.settings
  local sniper = type(settings) == "table" and settings.sniper
  return not (type(sniper) == "table" and sniper.foreverLowerReturned == false)
end

-- The plan of one press of POST (GC.SellPositions.BuildPostPlan). An item held because enough are up
-- already never comes to the dock by itself (UI/Sell/Window.lua's Dock.Queued): in the dock because the
-- player put it there, where HOW MANY and YOU GET say what goes up, a press lists all of it, as MAX
-- would, `opts.overrideQuantity` saying so. A row's own POST, with the item not in the dock, is answered
-- once and brings it there; pressed again it lists it. A second has to pass, as before a cancel's confirm
-- (Cancel.lua's REPOST_ARM_SECONDS): a double click is one press.
local PRESS_AGAIN_SECONDS = 1
function GC.Sell.PlanPress(position, bagState, live, opts, key)
  local S, now = GC.SellState, GetTime and GetTime() or time()
  local plan, reason = GC.SellPositions.BuildPostPlan(position, bagState, live, opts)
  local docked = reason == "enough_listed" and key ~= nil and S.dockKey == key
  local asked = docked and S.heldPress == key
  if docked and not (asked and now - S.heldPressAt < PRESS_AGAIN_SECONDS) then
    S.quantityOverrides[key], opts.overrideQuantity = GC.SellPositions.ALL, GC.SellPositions.ALL
    plan, reason = GC.SellPositions.BuildPostPlan(position, bagState, live, opts)
  end
  if reason ~= "enough_listed" then
    S.heldPress, S.heldPressAt = nil, nil
    return plan, reason
  end
  S.pressNote = "enough" -- onPostClick brings the item to the dock on it (UI/Sell/Dock.lua)
  if not asked then S.heldPress, S.heldPressAt = key, now end
  return plan, reason
end

-- What a post held for its sale pace says (GC.SellPositions.PostQuantity's "enough"): the units
-- already up at or under the price (`listed`), the hours the post would run, and how many POST adds.
function GC.Sell.EnoughListedText(listed, durationIndex, quantity)
  local hours = GC.GroupRules and GC.GroupRules.HoursOf and GC.GroupRules.HoursOf(durationIndex)
  if not (exact(listed) and hours) then return GC.L["Cannot post this position"] end
  return (GC.L["Your %d already up cover about %d h of sales. POST lists %d more."]):format(listed, hours, quantity)
end

-- WoW: Forever, the way this tab has always told it (Core/ForeverScan.lua's Enabled, set at
-- ADDON_LOADED from the interface number): the one place the Sell services ask, so what differs
-- there reaches Core as an option and Core never asks which game it is.
function GC.Sell.OnForever()
  return GC.ForeverScan ~= nil and type(GC.ForeverScan.Enabled) == "function" and GC.ForeverScan.Enabled() == true
end

-- WoW: Forever: the least a post of the position (`positionKey`) must earn, after the cut, the
-- vendor and the deposit, to go up: the minimum of the DEALS board it was bought from. A
-- commodity's ("commodity:<id>", GC.SellPositions.IsCommodity) is COMMODITIES', an item's is
-- ITEMS'; a position not known to be either takes COMMODITIES', as a Deals row does.
function GC.Sell.MinimumProfit(positionKey)
  local item = type(positionKey) == "string" and positionKey ~= "" and positionKey:find("commodity:", 1, true) ~= 1
  return GC.ForeverDeals.MinimumProfit(GC.db and GC.db.settings and GC.db.settings.sniper,
    item and "items" or "commodities")
end

-- Retail's vendor price for one of an item: C_Item.GetItemInfo's 11th answer, the same figure the
-- VENDOR card sells by. Read straight from the client: Forever's lookup (GC.ForeverValue.VendorUnit)
-- keeps every answer in the saved data, which retail has no reason to grow. nil while the client
-- has not loaded the item, and then nothing is held back.
local function retailVendorUnit(itemID)
  local item = _G.C_Item
  local getInfo = type(item) == "table" and item.GetItemInfo or _G.GetItemInfo
  if type(getInfo) ~= "function" then return nil end
  local ok, _, _, _, _, _, _, _, _, _, _, sellPrice = pcall(getInfo, itemID)
  if ok and type(sellPrice) == "number" and sellPrice > 0 then return sellPrice end
  return nil
end

-- What the POST queue is built with (Core/PostQueue.lua's Build): the player's selling list, the
-- marks kept in the saved data (GC.Sell.SetSelling), and the vendor's price, so it holds back what
-- a vendor pays at least as much for after the cut (below_vendor). `quantities` are the
-- numbers the seller typed into "how many" (quantityOverrides), so the queue lists and values
-- what each Post will actually send. `group` and `inGroup` are what the GROUPS row picked: the
-- queue holds that group's items alone, each selling unless the player unmarked it. Before the
-- saved data is loaded there are no marks and no list: every position is queued, as before the
-- selling list.
-- Read-only lookups: it runs inside Compose.Positions, which the Cancel click also calls.
function GC.Sell._QueueOpts()
  local opts = { marks = type(GC.db) == "table" and GC.db.sellMarks or nil, quantities = GC.SellState.quantityOverrides,
    group = GC.SellState.group, inGroup = GC.Sell.InPickedGroup }
  if not GC.Sell.OnForever() then
    opts.vendorUnit = retailVendorUnit
  elseif GC.ForeverValue and GC.ForeverValue.VendorUnit then
    opts.vendorUnit = GC.ForeverValue.VendorUnit
  end
  -- ...and the deposit a post puts up, so it holds back a post the deposit is not worth
  -- (below_deposit, 2026-11-06). Retail weighs no deposit.
  if GC.Sell.OnForever() and GC.SellBags and GC.SellBags.Deposit then
    opts.depositFor = GC.SellBags.Deposit
  end
  -- ...and the duration and the price each post goes up at, which the sale pace is read at
  -- (GC.SellPositions.PostQuantity: the units already up at or under the price count against it).
  -- The price is read live, as the panel and the click read it, so a price typed since the last
  -- compose holds or frees the item at once (the price box rebuilds the queue).
  if GC.Sell.OnForever() then
    opts.durationFor = function(p) return (GC.Sell.PostDurationFor(p)) end
    opts.unitFor = function(p) return (effectivePostUnit(p)) end
    opts.minimumProfit = GC.ForeverDeals and function(p) return GC.Sell.MinimumProfit(p.positionKey) end or nil
    opts.returnHold = GC.ForeverPace and GC.ForeverPace.RETURN_HOLD
    -- ...and an item the auction house answered nobody has up joins the queue at its own price, as
    -- long as POST would post on that answer (GC.PostQueue's no_fresh_price).
    opts.nobodyElse = function(p)
      return GC.SellWalk.RestedEmptyPostable(p.quoteKey or p.itemID, time())
    end
  end
  return opts
end
