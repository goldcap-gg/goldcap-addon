-- The Sell tab's pricing walk: one throttled search per item, the deck on screen first, each answer
-- read into a quote and its book; the timers that let an item that does not answer go, the
-- watchdog that lets a phase go, the repeat that keeps prices live while the tab is up, and the
-- one-item walk a Post or a Repost asks for. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Compose, Owned, Walk, Post = GC.SellQuotes, GC.SellCompose, GC.SellOwned, GC.SellWalk, GC.SellPost
local exact, context = GC.SellUtil.exact, GC.SellUtil.context
local QUOTE_STALE_SECONDS, SELL_QUOTE_ACTION_AGE = GC.Sell.QUOTE_STALE_SECONDS, GC.Sell.SELL_QUOTE_ACTION_AGE
local QUOTE_REWALK_AGE, EMPTY_ANSWER_AGE = GC.Sell.QUOTE_REWALK_AGE, GC.Sell.EMPTY_ANSWER_AGE

-- How long a yielded pricing walk (purchase in flight, throttle window closed) waits before
-- asking again from the same queue position -- see Walk.Advance's retryLater.
local QUOTE_RETRY_SECONDS = 2
-- Gap between automatic re-pricing passes while the tab is open and the auction house is up, from
-- the end of one pass to the start of the next. Prices stay live on their own instead of waiting
-- for Refresh. It was 5 seconds, and with every quote owed again at QUOTE_REWALK_AGE the tab never
-- stopped pricing: BOOKS ran again a few seconds after each pass (owner, 2026-11-02: once a minute
-- is plenty). The item in the dock is kept fresh between passes on its own (keepDockFresh).
local WALK_REPEAT_SECONDS = 60
-- How often the wait between passes looks at the dock's item.
local DOCK_CHECK_SECONDS = 5
-- A phase that answers no event is a wedge: Refresh used to refuse to run while
-- one was in flight, so a single unanswered owned-auctions query or item-key
-- lookup made the button dead for the rest of the session.
local PHASE_WATCHDOG_SECONDS = 15
local quoteTimeoutToken, keyTimeoutToken = 0, 0

-- Which items the pricing walk asks the server about.
--
-- This used to be every position. A full inventory is easily sixty sellable stacks, the walk
-- repeats, and sixty throttled round trips on a loop would crowd out the Sniper's own scans.
-- So: only what can be acted on (stock in the bags, or a live listing), and capped, but for MY
-- LOTS on screen: a pass is all of it, or 220 lots were read as their first 40 (2026-12-11).
local QUOTE_WALK_CAP = 40
-- When this item was last rested, or nil. Written as a table (State.lua's emptyAnswers) and read here so every
-- caller agrees on the shape.
function Walk.RestedAt(itemID)
  local rest = S.emptyAnswers[itemID]
  return type(rest) == "table" and type(rest.at) == "number" and rest.at or nil
end
-- Did the auction house ANSWER, and recently enough that the answer still stands?
function Walk.RestedEmptyFresh(itemID, now)
  local rest = S.emptyAnswers[itemID]
  local at = Walk.RestedAt(itemID)
  return at ~= nil and (now - at) <= EMPTY_ANSWER_AGE and rest.answered == true
end
-- Did it answer recently enough to post on: the window a price has (SELL_QUOTE_ACTION_AGE), as
-- "nothing listed" is a price too. The walk asks again sooner (RestedEmptyFresh above).
function Walk.RestedEmptyPostable(itemID, now)
  local rest = S.emptyAnswers[itemID]
  local at = Walk.RestedAt(itemID)
  return at ~= nil and (now - at) <= SELL_QUOTE_ACTION_AGE and rest.answered == true
end
-- How long a drain tombstone may fence off an item. The fence exists so a LATE answer to an
-- abandoned request cannot be credited to a new request for the same item -- but it used to
-- be permanent, cleared only by the very event that never comes for a silently-lost request,
-- and ONE such item then wedged every later pass in "draining" until the watchdog shot it.
-- Past this window the lost answer is not arriving; the fence lifts and the item is asked
-- again (Walk.Advance).
local DRAIN_MAX_SECONDS = 15

-- Whether a position has a row on the deck that is up: bag stock on the posting deck, a live
-- lot on the other. Kept on `refresh` rather than as two more file locals -- UI/SellFrame.lua,
-- where they were written, sat at Lua 5.1's limit of 200.
function S.refresh.onDeck(position)
  if S.filterMode == "listed" or S.filterMode == "cancelqueue" then return (position.listedQty or 0) > 0 end
  return (position.bagQty or 0) > 0
end

-- How far the walk has got through the rows of the deck on screen: asked about, out of queued.
-- The queue covers both decks, and the Refresh button read "BOOKS 4/27" over a list of ten.
-- Counted when asked rather than when the queue is built, so a deck change mid-walk is followed.
function S.refresh.deckProgress()
  local shown = {}
  for _, position in ipairs(S.positions) do
    -- By quote id, as the walk queues them: a variant's entry is its own key (_QuoteItemKey).
    if position.itemID and S.refresh.onDeck(position) then shown[position.quoteKey or position.itemID] = true end
  end
  local done, total = 0, 0
  for index, itemID in ipairs(S.refresh.queue) do
    if shown[itemID] then
      total = total + 1
      if index <= S.refresh.index then done = done + 1 end
    end
  end
  return done, total
end

function Walk.Queue()
  local actionable = {}
  for _, position in ipairs(S.positions) do
    local inBags = type(position.bagQty) == "number" and position.bagQty > 0
    local listed = type(position.listedQty) == "number" and position.listedQty > 0
    -- Membership, not just order: a still-fresh quote is excluded from the pass entirely.
    -- Freshness used to decide only the ORDER, so every pass re-asked the server about the
    -- whole tab -- see QUOTE_REWALK_AGE (State.lua) for what that cost. A remembered "nothing
    -- listed" answer counts as fresh too (EMPTY_ANSWER_AGE, State.lua).
    -- Resting, whether the rest was earned by an answer or by silence: both cost the same
    -- throttled round trip to repeat. Only the DISPLAY distinguishes them (see renderRows).
    local quoteID = position.quoteKey or position.itemID
    local restingSince = Walk.RestedAt(quoteID)
    local answeredEmpty = restingSince ~= nil and (time() - restingSince) <= EMPTY_ANSWER_AGE
    -- A PRESS of Refresh is served by the bulk fill (GC.Sell.TrySendBulk): one message
    -- re-prices every commodity on the tab, which is what a press asks for. The walk does not
    -- also re-ask about all of them -- at one search per throttled round trip that is twelve
    -- seconds for a tab of twenty-seven, every press (measured in game). It asks about what is
    -- still owed a real quote: rows never priced, rows gone stale, rows holding a bulk price.
    -- A bulk price is a placeholder the walk still owes a real answer: it has no book under
    -- it and may not back a post (see Quotes.Fresh), however young it is.
    local held = S.quotes[quoteID]
    local due = (type(held) == "table" and (held.bulk == true or held.bookless == true))
      or ((position.displayMarketUnit == nil or type(position.quoteAge) ~= "number"
      or position.quoteAge > QUOTE_REWALK_AGE) and not answeredEmpty)
    -- An unresolved position is priced anyway when it is a COMMODITY holding stock: the
    -- identity question is about cost, and a commodity's market price is exact for its
    -- itemID no matter whose stock it is -- leaving every tiered reagent caught in identity
    -- repair at "—" forever read as this walk being broken. Unresolved variant ITEMS stay
    -- excluded: a basic-key quote can be a different variant's price, and a wrong number is
    -- worse than none.
    local commodity = type(position.positionKey) == "string"
      and position.positionKey:find("commodity:", 1, true) == 1
    local pricable = not position.unresolved or commodity
    if pricable and position.itemID and (inBags or listed) and due then
      actionable[#actionable + 1] = position
    end
  end
  -- Ordered as the player reads the tab. Ordering by value starved the tail: a row that had just
  -- been priced sorted to the front of the very next pass, ahead of rows never priced at all, so
  -- the bottom of a long list never got asked about. Membership (above) is what keeps the tail
  -- fed now -- only DUE rows are in the pass, so a row just answered is not asked again -- and
  -- what is left is walked top to bottom. Need and value only order rows with no place on screen.
  -- The deck on screen first, in the order it is drawn. The queue covers BOTH decks -- stock
  -- in the bags and every live lot -- so a walk of twenty-seven over a deck showing ten spent
  -- its first seconds on rows of the other deck while the ones being looked at waited.
  local need, weight, onScreen, place = {}, {}, {}, {}
  local lots = S.filterMode == "listed" or S.filterMode == "cancelqueue"
  -- The place a row is DRAWN at (S.drawnPlaces, kept by Walk.Follow), not the one it settled
  -- at: the SELLING split draws a marked row above an unmarked one worth more, and walking by the
  -- settled place read a NOT SELLING helm's book while the ore at the top had none (owner,
  -- 2026-11-01). Before the list has been drawn at all, the settled place.
  local places = S.drawnPlaces or S.rowPlaces
  for index, position in ipairs(actionable) do
    onScreen[position] = S.refresh.onDeck(position)
    place[position] = places[position.positionKey] or math.huge
    local age = position.quoteAge
    local rested = Walk.RestedAt(position.quoteKey or position.itemID) -- "nothing listed" has an age too
    if type(age) ~= "number" and rested then age = time() - rested end
    need[position] = (type(age) ~= "number" or position.displayMarketUnit == nil and not rested)
      and math.huge or age
    local unit = position.freshMarketUnit or position.displayMarketUnit
    local qty = position.bagQty or 0
    weight[position] = (unit and qty > 0 and unit * qty)
      or (type(position.listedValue) == "number" and position.listedValue) or 0
    position.__walkOrder = index
  end
  table.sort(actionable, function(left, right)
    if onScreen[left] ~= onScreen[right] then return onScreen[left] end
    -- MY LOTS: no price first, then the oldest past its use, so a pass and the next visit go on
    -- down the list. The first 40 were owed again before each next pass, and nothing below was read.
    if lots and onScreen[left] and need[left] ~= need[right]
        and math.max(need[left], need[right]) > SELL_QUOTE_ACTION_AGE then return need[left] > need[right] end
    -- Within the deck on screen, top to bottom as drawn; need and value order the rest, and
    -- break ties between rows that have no place yet.
    if onScreen[left] and place[left] ~= place[right] then return place[left] < place[right] end
    if need[left] ~= need[right] then return need[left] > need[right] end
    if weight[left] ~= weight[right] then return weight[left] > weight[right] end
    return left.__walkOrder < right.__walkOrder
  end)
  local seen, result = {}, {}
  for _, position in ipairs(actionable) do
    if #result >= QUOTE_WALK_CAP and not (lots and onScreen[position]) then break end
    local quoteID = position.quoteKey or position.itemID
    if not seen[quoteID] then seen[quoteID], result[#result + 1] = true, quoteID end
  end
  return result
end

-- The list was drawn: where each row sits now, and the part of this pass not yet asked put in
-- that order. A group, a deck, a chip or a search changes what is drawn, and the pass, built once
-- for the whole list, read every other row's book first: "BOOKS 32/40" over a group of five with
-- two still bookless (owner, 2026-11-02).
function Walk.Follow(drawn)
  local places = {}
  for index, position in ipairs(drawn or {}) do
    if type(position.positionKey) == "string" then places[position.positionKey] = index end
  end
  S.drawnPlaces = places
  local queue = S.refresh.queue
  -- A queue item waiting on its key is queue[index + 1], and sending it counts that slot: it stays.
  local from = S.refresh.index + ((S.refresh.awaiting ~= nil and not S.refresh.awaitingPriority) and 2 or 1)
  if from >= #queue then return end
  local rank, tail = {}, {}
  for order, quoteID in ipairs(Walk.Queue()) do rank[quoteID] = order end
  for at = from, #queue do tail[#tail + 1] = { id = queue[at], at = at } end
  -- Rows no longer due keep their turn, after the rest.
  table.sort(tail, function(left, right)
    local l, r = rank[left.id] or math.huge, rank[right.id] or math.huge
    if l ~= r then return l < r end
    return left.at < right.at
  end)
  for offset, entry in ipairs(tail) do queue[from + offset - 1] = entry.id end
end

function Walk.ScheduleExpiry()
  S.quoteExpiryGeneration = S.quoteExpiryGeneration + 1
  local token = S.quoteExpiryGeneration
  if not (C_Timer and C_Timer.After) then return end
  local delay
  for _, position in ipairs(S.positions) do
    if position.freshMarketUnit and type(position.quoteAge) == "number" then
      -- Must be the same window the rest of the tab treats as fresh. Left at the
      -- Sniper's 10s it would wake while the quote was still good and then never
      -- wake again, so a quote that HAD gone stale kept rendering as current.
      local remaining = SELL_QUOTE_ACTION_AGE - position.quoteAge + 1
      if remaining > 0 and (not delay or remaining < delay) then delay = remaining end
    end
  end
  if not delay then return end
  C_Timer.After(delay, function()
    if token ~= S.quoteExpiryGeneration then return end
    Compose.Positions()
    View.render()
  end)
end

-- Whether the Sell CONTENT is the tab actually on screen right now, as opposed to merely
-- attached. `Compose.Positions()`/`GC.Sell.Refresh()` run regardless of which tab the player
-- is looking at (bag counts and the tab badge stay current either way) -- this is the
-- narrower check that guards the expensive part, rebuilding the visible ROWS.
--
-- The container's own flag answers only which tab of the window is up: hiding a parent leaves a
-- child's shown flag alone. So the window is asked too -- closed with its X or Escape while on
-- Sell, or docked and hidden because the player picked another auction-house tab, the walk used
-- to carry on pricing a screen nobody could see. Reopening it runs GC.Sell.Refresh
-- (GC.Sniper.Toggle), which is what picks the walk and any deferred render back up.
function Walk.Shown()
  if not View.isShown() then return false end
  return not (GC.Sniper and GC.Sniper.IsWindowShown) or GC.Sniper.IsWindowShown()
end

function Walk.Live()
  return Walk.Shown() and GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()
end

-- Keeps the prices on screen live instead of frozen at whatever the last button
-- press fetched. Without it the market column ages out and PROFIT / UNIT falls
-- back to Unknown until the player presses Refresh, which is the sort of chore a
-- program should not be delegating.
--
-- The item POST is about to post is asked about again once its quote is owed one (QUOTE_REWALK_AGE),
-- so the press finds a quote young enough to post on (SELL_QUOTE_ACTION_AGE) between passes a
-- minute apart. Not while the player is busy on the auction house, and not an item the walk would
-- not ask about either: no stock, an answer of nothing listed that still stands, an unresolved item.
-- Whether a quote id is owed a check: no price, a bulk or bookless one (shown, never posted on),
-- or one older than QUOTE_REWALK_AGE -- young enough still, that is, for a press to land inside
-- SELL_QUOTE_ACTION_AGE. A standing answer of nothing listed is not owed one.
-- Lets go of the answers of nothing listed, all of them or (`keepYoung`) all but those young enough
-- to post on (SELL_QUOTE_ACTION_AGE), as a price that young is kept. Closing and reopening the
-- auction house a few seconds later made the walk ask them again, and a press on one fetch
-- instead of post (owner, 2026-12-04: "nothing else listed" answers 9 and 12 s old). A silence
-- (answered = false) never outlives the visit.
function Walk.ForgetRests(keepYoung)
  local now = time()
  for key, rest in pairs(S.emptyAnswers) do
    local keep = keepYoung and type(rest) == "table" and rest.answered == true and type(rest.at) == "number"
      and now - rest.at <= GC.Sell.SELL_QUOTE_ACTION_AGE
    if not keep then S.emptyAnswers[key] = nil end
  end
end

-- Takes an ask off the asked-for list by its id. Not by its place: a press or the pointer puts its
-- ask in front (askFor), so the one at the front is not always the one being sent. Taking the
-- front dropped the row just hovered and pressed, and left the sent one to be asked again
-- (owner's journal, 2026-12-04).
local function dropAsk(itemID)
  for i, waitingID in ipairs(S.refresh.priority) do
    if waitingID == itemID then
      table.remove(S.refresh.priority, i)
      return
    end
  end
end

function Walk.Owed(quoteID, now)
  now = now or time()
  if Walk.RestedEmptyFresh(quoteID, now) then return false end
  local held = S.quotes[quoteID]
  return type(held) ~= "table" or held.bulk == true or held.bookless == true
    or type(held.at) ~= "number" or now - held.at > QUOTE_REWALK_AGE
end

-- Whether a post or a cancel of ours is sent and not yet answered. This tab sends nothing on the
-- auction house meanwhile (Walk.Advance, Owned.Request, GC.Sell.TrySendBulk): the client holds one
-- message back behind the throttle, and the next one sent throws it away. A cancel waits behind
-- the throttle just as a post does.
function Walk.PostOrCancelOut()
  local row = S.postingRow
  if row ~= nil and (row.postStage == "posting" or row.postStage == "confirming") then return true end
  return Post.CancelOut()
end

-- The quote id of a position the walk may ask about ahead of a press: stock in the bags (`lots`:
-- listed, for a press that cancels), an identity it can search by, the player not busy on the
-- auction house, and a check owed. nil otherwise.
local function askable(position, lots)
  local quoteID = type(position) == "table" and (position.quoteKey or position.itemID) or nil
  if not quoteID or ((lots and position.listedQty or position.bagQty) or 0) <= 0 then return nil end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy() then return nil end
  local commodity = type(position.positionKey) == "string" and position.positionKey:find("commodity:", 1, true) == 1
  if position.unresolved and not commodity then return nil end
  if not Walk.Owed(quoteID) then return nil end
  return quoteID
end

local function keepDockFresh()
  local position = View.dockPosition()
  if askable(position) then Walk.RefreshFor(position, "dock") end
end

local function scheduleNextWalk()
  S.walkRepeatToken = S.walkRepeatToken + 1
  local token = S.walkRepeatToken
  if not (C_Timer and C_Timer.After) then return end
  local function tick()
    if token ~= S.walkRepeatToken or not Walk.Live() then return end
    local phase = S.refresh.phase
    local settled = phase == "done" or phase == "idle" or phase == "error"
    if settled and time() >= (S.refresh.passEndedAt or 0) + WALK_REPEAT_SECONDS then
      return GC.Sell.Refresh(true)
    end
    if settled then keepDockFresh() end
    C_Timer.After(DOCK_CHECK_SECONDS, tick)
  end
  C_Timer.After(DOCK_CHECK_SECONDS, tick)
end

-- Let go of a request we are no longer waiting for, leaving a tombstone so its
-- late terminal event is consumed rather than mistaken for the next run's.
function Walk.Abandon()
  local pending = S.refresh.pending
  if pending then
    S.refresh.drain[pending.kind .. ":" .. pending.itemID] = {
      abandonedGeneration = pending.generation,
      terminals = 1,
      at = time(),
    }
  end
  S.refresh.pending, S.refresh.awaiting = nil, nil
  quoteTimeoutToken = quoteTimeoutToken + 1
end

function Walk.MarkProgress()
  S.refresh.progressAt = time()
end

local function finishQuoteWalk()
  -- The next pass is timed from the end of this one; a one-item ask (Walk.RefreshFor) is not a pass.
  if S.refresh.fullPass then S.refresh.passEndedAt, S.refresh.fullPass = time(), nil end
  S.refresh.phase = "done"
  S.refresh.pending, S.refresh.awaiting = nil, nil
  local skipped = S.refresh.skipped or 0
  GC.SellJournal.Note("walk-done", "asked=" .. tostring(S.refresh.index), "skipped=" .. skipped)
  View.status(skipped > 0
    and (GC.L["Prices up to date · %d did not answer"]):format(skipped)
    or GC.L["Prices up to date"])
  View.render()
  scheduleNextWalk()
end

-- One item failing is not the pass failing.
--
-- This used to park the whole machine in "error" and stop, so a single item that
-- did not answer within the request window ended the pass -- and with a tab full
-- of bag stock, the automatic repeat then restarted from the top and hit the
-- same item again. Items further down the queue were never reached at all, which
-- is why most rows sat with no market price no matter how long you waited.
--
-- `timedOut` distinguishes the two failures. A timeout taught us nothing, so any
-- quote already on hand is kept and left to age visibly; an answer that came
-- back empty or nonsensical means there is genuinely nothing on sale, and the
-- stale quote must go rather than be presented as current.
function Walk.SkipPending(pending, timedOut)
  if S.refresh.pending ~= pending or pending.generation ~= S.refresh.generation then return end
  GC.SellJournal.Note("skip", tostring(pending.itemID), timedOut and "timeout" or "empty")
  -- Either way -- an empty answer or no answer at all -- this item earned a rest: re-asking
  -- it on the very next pass is what burned the walk's slots (and, for the silent ones, a
  -- whole request timeout each) on items with nothing to say. See EMPTY_ANSWER_AGE.
  -- `answered` is the honest half: a timeout taught us nothing, so nothing on screen may claim
  -- the auction house said this item is unlisted (see renderRows and /gc sellstate).
  S.emptyAnswers[pending.itemID] = { at = time(), answered = not timedOut }
  if timedOut then
    -- A late terminal event for this request must still be consumed rather than
    -- credited to whatever the walk is asking about by then.
    S.refresh.drain[pending.kind .. ":" .. pending.itemID] = {
      abandonedGeneration = pending.generation,
      terminals = 1,
      at = time(),
    }
  else
    S.quotes[pending.itemID] = nil
    local persisted = Quotes.Persisted()
    if persisted then persisted[pending.itemID] = nil end
  end
  S.refresh.pending = nil
  S.refresh.skipped = (S.refresh.skipped or 0) + 1
  S.refresh.phase = "pricing"
  Walk.MarkProgress()
  Walk.Advance()
end

local function scheduleQuoteTimeout(pending)
  if not (C_Timer and C_Timer.After) then return end
  quoteTimeoutToken = quoteTimeoutToken + 1
  local token = quoteTimeoutToken
  C_Timer.After(QUOTE_STALE_SECONDS, function()
    if token == quoteTimeoutToken then Walk.SkipPending(pending, true) end
  end)
end

-- Three of the refresh phases wait on an event that is not guaranteed to arrive:
-- an owned-auctions query, an item-key lookup, and a drain waiting for the
-- terminal of a request that already timed out. Each one used to hold the
-- machine in a phase Refresh refused to leave, so a single unanswered call made
-- the button dead until the player logged out. This lets the phase go.
function Walk.ArmWatchdog()
  S.watchdogToken = S.watchdogToken + 1
  local token = S.watchdogToken
  if not (C_Timer and C_Timer.After) then return end
  local function tick()
    if token ~= S.watchdogToken then return end
    local phase = S.refresh.phase
    if phase == "idle" or phase == "done" or phase == "error" then return end
    if time() - (S.refresh.progressAt or 0) >= PHASE_WATCHDOG_SECONDS then
      Walk.Abandon()
      S.refresh.phase = "error"
      if S.refresh.fullPass then S.refresh.passEndedAt, S.refresh.fullPass = time(), nil end
      View.status(GC.L["The auction house did not answer. GoldCap asks again on its own."])
      scheduleNextWalk()
      return
    end
    C_Timer.After(PHASE_WATCHDOG_SECONDS, tick)
  end
  C_Timer.After(PHASE_WATCHDOG_SECONDS, tick)
end

-- The Sell CONTENT is attached but not on screen: the player is looking at Deals, Sold or the
-- Sniper. Everything that costs nothing carries on (bag composition, owned lots, the tab's own
-- count), but forty throttled server round trips for prices nobody is looking at are forty the
-- Sniper's scans and the player's own searches do not get. Parked, not cancelled -- GC.Sell.Show
-- calls Refresh unconditionally, which starts the pass for real the moment the tab is up.
--
-- `container == nil` is NOT parked: nothing has been attached yet, so there is no tab to be
-- hidden, and refusing to price there would refuse it forever.
function Walk.Parked()
  return View.attached() and not Walk.Shown()
end

-- An item key that never resolves used to hold the pass in "waiting_key" until the phase
-- watchdog declared the whole thing dead -- and Walk.RefreshFor's one-item walk armed no
-- watchdog at all, so there it sat in "PRICING…" for the rest of the session. One item failing
-- is not the pass failing: rest it and carry on, exactly as Walk.SkipPending does.
local function scheduleKeyTimeout(itemID, fromPriority)
  if not (C_Timer and C_Timer.After) then return end
  keyTimeoutToken = keyTimeoutToken + 1
  local token, generation = keyTimeoutToken, S.refresh.generation
  C_Timer.After(QUOTE_STALE_SECONDS, function()
    if token ~= keyTimeoutToken or generation ~= S.refresh.generation then return end
    if S.refresh.phase ~= "waiting_key" or S.refresh.awaiting ~= itemID then return end
    -- Never answered, so nothing here may later read as the auction house saying "nothing
    -- listed" -- see the emptyAnswers comment.
    S.emptyAnswers[itemID] = { at = time(), answered = false }
    S.refresh.awaiting, S.refresh.awaitingPriority = nil, nil
    if fromPriority then dropAsk(itemID) else S.refresh.index = S.refresh.index + 1 end
    S.refresh.skipped = (S.refresh.skipped or 0) + 1
    S.refresh.phase = "pricing"
    Walk.MarkProgress()
    Walk.Advance()
  end)
end

function Walk.Advance()
  -- "draining" belongs here as much as the other two: the fence branch below parks in it, and
  -- with it excluded nothing could ever come back -- not this function's own retry, not
  -- OnThrottleReady's tail -- so one fenced item held the pass until the watchdog shot it.
  if S.refresh.phase ~= "pricing" and S.refresh.phase ~= "waiting_key" and S.refresh.phase ~= "draining" then return end
  if S.refresh.pending then return end
  -- Stands still while this tab's own bulk batch is out. The arbiter holds its passes for an
  -- outstanding batch for a reason: a search sent on top of an unanswered SearchForItemKeys
  -- takes its answer with it -- the batch never landed, and the walk's first two searches
  -- came back empty besides (seen in game: the top two rows at "--" with the walk at 21/27).
  -- FoldBulk and the ticker are what start it again.
  if GC.Sell.BulkOutstanding() then return end
  if Walk.Parked() then
    -- Give the queue up rather than hold a phase nobody is watching: a held phase is one
    -- Refresh(automatic) refuses to leave.
    S.refresh.queue, S.refresh.index, S.refresh.awaiting, S.refresh.awaitingPriority = {}, 0, nil, nil
    S.refresh.phase = "idle"
    return
  end
  if S.refresh.index >= #S.refresh.queue and #S.refresh.priority == 0 then return finishQuoteWalk() end
  -- Yields to a Check or a purchase -- short, and the player is waiting on it --
  -- but NOT to the background full scan. Under Auto that scan never stops, and
  -- standing aside for it meant the Sell tab priced nothing at all while Auto
  -- was on: Refresh looked hung until a reload happened to catch a gap.
  local blocking = GC.Sniper and (GC.Sniper.IsSearchCritical or GC.Sniper.IsBusy)
  -- A yield needs its own way back. Nothing fires when a purchase's quiet zone
  -- ends, and the throttle-ready event can land while the walk has nothing
  -- pending to catch it -- so a yield used to sit until the 15s phase watchdog
  -- declared the pass dead and restarted it from item 1, which then yielded
  -- again: a live client showed "PRICING…" with two rows priced and the other
  -- 38 blank for as long as the tab stayed open. Re-ask in place instead, on a
  -- short timer, keeping the queue position; the token makes repeated yields
  -- collapse into one pending retry, and the generation check drops a retry
  -- that outlives the walk it was armed for.
  local function retryLater()
    if not (C_Timer and C_Timer.After) then return end
    S.refresh.retryToken = (S.refresh.retryToken or 0) + 1
    local token, generation = S.refresh.retryToken, S.refresh.generation
    C_Timer.After(QUOTE_RETRY_SECONDS, function()
      if token ~= S.refresh.retryToken or generation ~= S.refresh.generation then return end
      Walk.Advance()
    end)
  end
  -- Nothing goes out while a post or a cancel of ours waits for its answer, an asked-for row's check
  -- included.
  -- The client holds one message back behind the throttle, and the next one sent meanwhile throws
  -- it away: the owner's journal (2026-12-05) has a post queued, a check of the row below sent in
  -- the same click, the check answered and the post never created.
  -- And while the player cancels lot after lot, only what those presses need is asked.
  if Walk.PostOrCancelOut() or (Post.KeepsSlot() and #S.refresh.priority == 0) then
    Walk.MarkProgress()
    retryLater()
    return
  end
  if blocking and blocking() then
    -- Yielding is the walk working correctly, not stalling, so the watchdog must
    -- not read it as an unanswered request.
    Walk.MarkProgress()
    View.status(GC.L["Waiting for the purchase to finish…"])
    retryLater()
    return
  end
  -- ...and so, just as much, while a keys batch this tab did not send is still out: one still in
  -- flight from the board the player just left (the Sniper's price caps, its Items poll, BUY's).
  -- Same evidence as the wait for this tab's own batch above -- a search sent on top of it takes
  -- its answer and comes back empty. It is written off after eight seconds while this tab is on
  -- screen (UI/SniperFrame.lua's _KeysOutstanding), so the wait is short, and nothing announces
  -- its end: the walk comes back by itself, like the yields around it.
  if GC.Sniper and GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding() then
    Walk.MarkProgress()
    retryLater()
    return
  end
  if not Quotes.driver.isReady() then
    -- The throttle window is closed -- IsThrottledMessageSystemReady() is false -- so the walk
    -- is stalled on purpose, not stuck, and this must feed the watchdog exactly like the
    -- purchase-yield branch above. I4 (fix wave, sell honesty): the code cannot actually tell
    -- WHY the slot is busy -- another search, the walk's own last query still cooling down, or
    -- the player's own Post -- so say only what is known, once per walk rather than every tick.
    Walk.MarkProgress()
    if not S.refresh.waitingNoted then
      S.refresh.waitingNoted = true
      -- Its own words, not the posting line's: this is the walk pricing rows in the
      -- background, and "Waiting for the Auction House…" beside a queue with nothing posting
      -- read as though a post the player never made was stuck (2026-09-26).
      View.status(GC.L["Checking prices: waiting for the Auction House…"])
    end
    retryLater()
    return
  end
  -- The tab-wide pass is background traffic, and the player outranks it the same way they
  -- outrank Auto, the verify walk and the watch loop: posting or buying on Blizzard's panes,
  -- reading their own search, or working another addon's tab. It was the one sender that did
  -- not ask, so with the Sell tab open it re-priced forty items back to back, every pass,
  -- while Auctionator's Selling tab sat on "Fetching item info..." waiting for a turn on the
  -- same throttled slot (reported in game). A click's own item still goes: that IS the player.
  local playerBusy = GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy
    and GC.AuctionHouseTab.PlayerIsBusy()
  -- Three sources, in the order a seller would expect: the key we are already waiting on, then
  -- whatever a click asked for (refresh.priority), then the pass's own queue. A queue item
  -- waiting on its key does not hold a click up while the pass is paused: it is still
  -- queue[index + 1], and is picked up again from there.
  local itemID, fromPriority
  if S.refresh.awaiting and not (playerBusy and not S.refresh.awaitingPriority) then
    itemID, fromPriority = S.refresh.awaiting, S.refresh.awaitingPriority == true
  elseif S.refresh.priority[1] then
    itemID, fromPriority = S.refresh.priority[1], true
  else
    itemID, fromPriority = S.refresh.queue[S.refresh.index + 1], false
    -- A row of the pass that a press, the dock or a hover has had checked since the pass was
    -- built, and whose answer still stands, is not asked again: the journal showed the walk
    -- re-asking an item 0.5 s after a press had (owner, 2026-12-04).
    if itemID ~= nil and not Walk.Owed(itemID) then
      S.refresh.index = S.refresh.index + 1
      return Walk.Advance()
    end
  end
  if playerBusy and not fromPriority then
    -- Let go of a key the pass was waiting on, timeout and all: left armed, it fired under the
    -- pause -- posting outlasts it -- and wrote the item off as never having answered, even
    -- with the key already in. It is still queue[index + 1], and is asked for again from there.
    if S.refresh.awaiting and not S.refresh.awaitingPriority then
      S.refresh.awaiting, S.refresh.awaitingPriority = nil, nil
      S.refresh.phase = "pricing"
      keyTimeoutToken = keyTimeoutToken + 1
    end
    Walk.MarkProgress()
    View.status(GC.L["Pricing paused while you use the Auction House"])
    retryLater()
    return
  end
  if Quotes.driver.keyInfo(itemID) then
    local info = Quotes.driver.keyInfo(itemID)
    local kind = info.isCommodity and "commodity" or "item"
    local tombstone = S.refresh.drain[kind .. ":" .. itemID]
    if tombstone and type(tombstone.at) == "number" and time() - tombstone.at > DRAIN_MAX_SECONDS then
      -- The lost answer this fence was guarding against is too old to still arrive -- see
      -- DRAIN_MAX_SECONDS. Lift it and ask for real instead of wedging in "draining".
      S.refresh.drain[kind .. ":" .. itemID] = nil
      tombstone = nil
    end
    if tombstone then
      tombstone.resumeGeneration = S.refresh.generation
      S.refresh.phase = "draining"
      -- Waiting behind a fence is the walk working, not stalling: feed the watchdog and come
      -- back by itself, exactly like the two yield branches above. Without these the only exit
      -- was the watchdog killing the pass over one item, 15s later.
      Walk.MarkProgress()
      View.status(GC.L["Refresh waiting for prior result"])
      retryLater()
      return
    end
    -- The last gate before the query goes out. Quotes.driver.isReady() above is a pure read of the
    -- throttle flag; THIS is the one call that spends the pacing budget a stuck flag puts the
    -- addon on, and it is asked here rather than up there so a decline further down (the drain
    -- fence, an uncached key) never spends it. The Sniper claims under its own name, so the
    -- board and this walk each get a turn instead of whichever of the two happens to ask first
    -- taking every one of them -- which is exactly what left this tab reading "PRICING… 0/20"
    -- through a hundred and twenty ready events.
    if Quotes.driver.claimSend and not Quotes.driver.claimSend() then
      Walk.MarkProgress()
      retryLater()
      return
    end
    S.refresh.awaiting, S.refresh.awaitingPriority = nil, nil
    if fromPriority then dropAsk(itemID) else S.refresh.index = S.refresh.index + 1 end
    S.refresh.pending = { itemID = itemID, kind = kind, generation = S.refresh.generation, at = time() }
    S.refresh.phase = "waiting_result"
    -- With the throttle flag and how long it has read false: a forced send shows as "0/5.0" or more.
    GC.SellJournal.Note("check", tostring(itemID), fromPriority and "asked" or "walk", kind,
      "flag=" .. (GC.Util and GC.Util.ThrottleState and GC.Util.ThrottleState() or "?"))
    Walk.MarkProgress()
    View.status(fromPriority and GC.L["Checking this item's price…"]
      or (GC.L["Pricing %d/%d…"]):format(S.refresh.index, #S.refresh.queue))
    -- The client says inside the call whether it held the check back (GC.Sell.OnThrottleQueued),
    -- and a check held back is the one a drop throws out (GC.Sell.OnThrottleDropped).
    S.refresh.sending = true
    Quotes.driver.send(itemID)
    S.refresh.sending = nil
    S.refresh.sent = (S.refresh.sent or 0) + 1
    scheduleQuoteTimeout(S.refresh.pending)
  else
    -- Armed once per item, not once per poke: OnThrottleReady drives this function again while
    -- the same key is still outstanding, and re-arming there would push the deadline out
    -- forever.
    local alreadyWaiting = S.refresh.awaiting == itemID
    S.refresh.awaiting, S.refresh.awaitingPriority, S.refresh.phase = itemID, fromPriority, "waiting_key"
    if not alreadyWaiting then scheduleKeyTimeout(itemID, fromPriority) end
  end
end

function Walk.Begin()
  if Walk.Parked() then
    -- The tab is not on screen. Composition and the owned lots have already been done by the
    -- caller; the forty throttled round trips have not, and will not until GC.Sell.Show asks.
    S.refresh.queue, S.refresh.index, S.refresh.phase = {}, 0, "idle"
    S.refresh.pending, S.refresh.awaiting, S.refresh.awaitingPriority = nil, nil, nil
    return
  end
  S.refresh.queue, S.refresh.index, S.refresh.phase, S.refresh.pending, S.refresh.awaiting = Walk.Queue(), 0, "pricing", nil, nil
  S.refresh.awaitingPriority = nil
  GC.SellJournal.Note("walk-begin", "queue=" .. #S.refresh.queue)
  S.refresh.skipped = 0
  S.refresh.waitingNoted = false
  S.refresh.fullPass = true
  -- A visit (the auction house opened again, the tab shown) within a minute of the last pass asks
  -- only about rows with no book yet: the books on screen stand, and the next pass keeps its time.
  -- Reopening the auction house used to read every book again (owner, 2026-11-02).
  local visit = S.refresh.visit
  S.refresh.visit = nil
  if visit and S.refresh.passEndedAt and time() - S.refresh.passEndedAt < WALK_REPEAT_SECONDS then
    S.refresh.fullPass = nil
    local bookless = {}
    for _, quoteID in ipairs(S.refresh.queue) do
      local held = S.quotes[quoteID]
      if type(held) ~= "table" or held.bulk == true or held.bookless == true then bookless[#bookless + 1] = quoteID end
    end
    S.refresh.queue = bookless
  end
  -- refresh.priority deliberately survives: it holds the items a CLICK asked about, and this
  -- rebuild is exactly what used to throw them away.
  if #S.refresh.queue == 0 and #S.refresh.priority == 0 then return finishQuoteWalk() end
  Walk.Advance()
end

-- The tab's turn on the one throttled slot: GC.Sell.OnThrottleReady (Services/Sell/Session.lua).
function Walk.Turn()
  -- A bulk fill that a press asked for goes before anything else this tab sends. It was tried
  -- only at the press itself and from a once-a-second ticker, and lost both ways: at the press
  -- the throttle was still shut by the walk's own search in flight, and after it the walk took
  -- every ready tick the moment it came -- so the one message that prices the whole tab went
  -- out last, or not at all, and a press looked exactly as slow as it always had (seen in game).
  if S.refresh.bulkWanted and GC.Sell.TrySendBulk() then return end
  -- ...and nothing else goes out over an unanswered batch, the listings query included.
  if GC.Sell.BulkOutstanding() then return end
  if S.refresh.phase == "waiting_owned" then
    local sent, waiting = Owned.Request()
    if sent then
      S.refresh.phase = "owned"
    elseif not waiting then
      S.refresh.phase = "idle"
      View.status(GC.L["Auction House is not open"])
    end
    return
  end
  if S.refresh.pending and time() - S.refresh.pending.at > QUOTE_STALE_SECONDS then
    Walk.SkipPending(S.refresh.pending, true)
    return
  end
  Walk.Advance()
end

local function quoteResolved(kind, itemID, unit, levels)
  GC.SellJournal.Note("answer", tostring(itemID), kind, (S.refresh.pending and S.refresh.pending.itemID == itemID)
    and "pending" or "unasked", type(levels) == "table" and ("levels=" .. #levels) or "levels=-")
  local drainKey = kind .. ":" .. itemID
  local tombstone = S.refresh.drain[drainKey]
  if tombstone then
    tombstone.terminals = tombstone.terminals - 1
    local resume = tombstone.terminals <= 0 and tombstone.resumeGeneration == S.refresh.generation
      and S.refresh.phase == "draining"
    if tombstone.terminals <= 0 then S.refresh.drain[drainKey] = nil end
    if resume then
      S.refresh.phase = "pricing"
      Walk.Advance()
    elseif S.refresh.phase == "error" then
      S.refresh.phase = "idle"
    end
    return
  end
  local pending = S.refresh.pending
  if not pending or pending.kind ~= kind or pending.itemID ~= itemID or pending.generation ~= S.refresh.generation then return end
  if not exact(unit) or unit <= 0 then
    -- An empty READ is not an empty ANSWER. GetNum*SearchResults reports whatever result set
    -- the client holds for this key right now, and these events are raised by the Sniper's
    -- searches too -- so a zero can mean "the auction house says nothing is listed" or "our own
    -- reply is not in that slot". Only the first may wipe a quote and gag the item for a
    -- minute; without the client's own proof this is treated as a timeout, which keeps the
    -- quote and leaves the fence to catch the real answer when it lands.
    local proven = Quotes.driver.hasFullResults == nil
      or Quotes.driver.hasFullResults(itemID, kind == "commodity") ~= false
    Walk.SkipPending(pending, not proven)
    return
  end
  S.refresh.pending = nil
  S.refresh.phase = "pricing"
  Walk.MarkProgress()
  S.emptyAnswers[itemID] = nil -- a real price supersedes any remembered GC.L["nothing listed"]
  -- Stamped from when the QUERY went out, not from now. The auction house's results events
  -- carry no request identifier, so a reply cannot be proven to belong to the request waiting
  -- for it (the addon's engineering notes says the same of commodity purchases) -- the drain fence below is
  -- the best this file can do, and past DRAIN_MAX_SECONDS a lost reply can still be credited to
  -- a re-ask. Dating the quote from the ask errs the only safe way: it can make a price look
  -- older than it is, never fresher, so it ages out and is re-asked rather than backing a post.
  GC.QuoteCache.Set(S.quotes, itemID, unit, pending.at or time())
  -- Mirror the result into the persisted store: whatever Set just did to `quotes[itemID]` --
  -- write it in (it never clears here, since `unit` is already known-valid above, but the
  -- contract matches Set's either way) so a later reload can seed from it.
  local persisted = Quotes.Persisted()
  if persisted then
    local resolved = S.quotes[itemID]
    persisted[itemID] = resolved and { unit = resolved.unit, at = resolved.at } or nil
  end
  if unit and S.quotes[itemID] then S.quotes[itemID].levels = levels end
  -- The player's own lots of this exact item take what stands under and at their price.
  if Owned.StampRivals then Owned.StampRivals(kind, itemID, levels) end
  -- Carry what this walk just saw out of the game (live-prices spec).
  -- Summarize gives the TRUE floor; `unit` here is the competing-not-own
  -- price and must not masquerade as the book minimum. Guarded like every
  -- other cross-module call in this file: specs load only the modules a
  -- given test needs, so GC.Book/GC.Data may be absent outside the client.
  -- An item's own floor only: a variant's answer is one variant's, not the item's.
  local summary = type(itemID) == "number" and GC.Book and GC.Book.Summarize(levels)
  if summary and GC.Data and GC.Data.RecordLiveObservation then
    local scope = context()
    GC.Data.RecordLiveObservation(GC.db, { itemID = itemID,
      region = scope and scope.region, minUnit = summary.minUnit,
      listings = summary.listings, totalQty = summary.totalQty,
      levels = levels }, time())
  end
  -- This answer's positions priced again, not every position composed again (Compose.Reprice).
  Compose.Reprice(itemID)
  View.render()
  Walk.Advance()
end

-- `itemKey` is the key the answer is for (Core/Init.lua hands it on). An answer for an item-level
-- variant this walk asked about -- or is still draining -- is that variant's, filed under its
-- quote id; anything else goes by itemID, exactly as before.
function GC.Sell.OnItemSearchResults(itemID, itemKey)
  local id = itemID
  local variant = type(itemKey) == "table" and GC.Acquisitions and GC.Acquisitions.PositionKey
    and GC.Acquisitions.PositionKey(itemID, itemKey, false) or nil
  if variant and ((S.refresh.pending and S.refresh.pending.itemID == variant) or S.refresh.drain["item:" .. variant]) then
    id = variant
  end
  quoteResolved("item", id, Quotes.driver.item(id), Quotes.driver.itemLevels(id))
end
function GC.Sell.OnCommoditySearchResults(itemID) quoteResolved("commodity", itemID, Quotes.driver.commodity(itemID), Quotes.driver.commodityLevels(itemID)) end

-- Post and Repost both need a quote fresher than they have. This used to call
-- the full Refresh, which re-queried the owned auctions and then every priced
-- item in the tab, one throttled round trip at a time -- so the "press it again
-- in a moment" the button promised could be a minute away, by which point the
-- quote for THIS item had aged out again and the next click started another
-- walk. That loop is why Post could not be pressed at all.
--
-- One item, one query. If a walk is already running the item is spliced in as
-- its next step rather than restarting anything.
-- Puts a quote id on the asked-for list (refresh.priority), once, and starts a one-item walk when
-- none is running: what a press (Walk.RefreshFor) and an ask ahead of one (Walk.Prefetch) share.
--
-- Held OUTSIDE refresh.queue -- see the refresh table's own comment. Inserting into that array
-- dropped the item into a slot the walk stepped over whenever it was waiting on an item key, and
-- the queue rebuild that ends the owned phase threw it away outright. On an idle tab too:
-- refresh.priority is how Walk.Advance knows a click asked for this, and a click is the one
-- request that does not stand aside for the player being busy elsewhere.
--
-- `first`: a press and the pointer go ahead of the asks made ahead of presses -- the journal showed
-- a press's own price waiting three seconds behind three rows asked for ahead of it (owner,
-- 2026-12-04).
local function askFor(itemID, first)
  -- Already on the wire, or waiting on its item key: its answer is coming, and a second ask would
  -- only send the same search again after it.
  if (S.refresh.pending and S.refresh.pending.itemID == itemID) or S.refresh.awaiting == itemID then
    itemID = nil
  end
  for i, waitingID in ipairs(S.refresh.priority) do
    if waitingID == itemID then
      if not first then itemID = nil break end
      table.remove(S.refresh.priority, i)
      break
    end
  end
  if itemID ~= nil then
    if first then table.insert(S.refresh.priority, 1, itemID)
    else S.refresh.priority[#S.refresh.priority + 1] = itemID end
  end
  -- The dock's POST says "PRICING…" while its item's price is on the way (UI/Sell/Dock.lua).
  View.paintQueue()
  if S.refresh.phase == "idle" or S.refresh.phase == "done" or S.refresh.phase == "error" then
    S.refresh.generation = S.refresh.generation + 1
    S.refresh.queue, S.refresh.index, S.refresh.fullPass = {}, 0, nil
    S.refresh.pending, S.refresh.awaiting, S.refresh.awaitingPriority = nil, nil, nil
    S.refresh.phase = "pricing"
    Walk.MarkProgress()
    Walk.Advance()
    -- This one-item walk armed no watchdog at all, so an item that landed in "waiting_key" or
    -- behind a drain fence left the machine sitting there: "PRICING…" for the rest of the
    -- session, with the automatic repeat refusing to run (it will not leave a set phase) and
    -- nothing but a manual REFRESH to get out.
    Walk.ArmWatchdog()
  else
    -- A pass paused for the player has nothing in flight and is only waiting on its retry
    -- timer; ask now rather than make the click wait for it. With a request already out, or
    -- outside the pricing phases, Walk.Advance declines on its own.
    Walk.Advance()
  end
end

local function noteAsk(itemID, why)
  GC.SellJournal.Note("ask", tostring(itemID), why or "-", "phase=" .. tostring(S.refresh.phase),
    "out=" .. tostring(S.refresh.pending and S.refresh.pending.itemID or "-"))
end

-- `why`, for the journal only (GC.SellJournal): "click" (a press of POST, Repost or Cancel that found
-- no fresh price), "dock" (the dock's item kept fresh between passes), nil otherwise.
function Walk.RefreshFor(position, why)
  local itemID = type(position) == "table" and (position.quoteKey or position.itemID) or nil
  noteAsk(itemID, why)
  if not itemID then return GC.Sell.Refresh() end
  if not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then
    View.status(GC.L["Auction House is not open"])
    return
  end
  -- A press owns the ask now: the pointer leaving the button no longer takes it back (Walk.Hover).
  if S.refresh.hoverID == itemID then S.refresh.hoverID = nil end
  View.status(GC.L["Checking this item's price…"])
  askFor(itemID, true)
end

-- Whether a check of this quote id is out, waiting on its item key, or asked for with a walk
-- running to ask it. A walk the watchdog stopped can leave asks behind; those are not checks, and a
-- press on such a row asks again (Post.PreparePost) rather than wait on nothing.
function Walk.Checking(quoteID)
  if quoteID == nil then return false end
  local phase = S.refresh.phase
  if phase == "idle" or phase == "done" or phase == "error" then return false end
  if S.refresh.pending and S.refresh.pending.itemID == quoteID then return true end
  if S.refresh.awaiting == quoteID then return true end
  for _, waitingID in ipairs(S.refresh.priority) do
    if waitingID == quoteID then return true end
  end
  return false
end

-- A press on a row whose check is already asked for owns that ask: first in line, and no longer the
-- pointer's to give away (Walk.Hover). The journal showed a press on the row just hovered wait
-- behind three later asks once the pointer moved on (owner, 2026-12-04).
function Walk.Claim(quoteID)
  if quoteID == nil then return end
  if S.refresh.hoverID == quoteID then S.refresh.hoverID = nil end
  for i, waitingID in ipairs(S.refresh.priority) do
    if waitingID == quoteID then
      if i > 1 then
        table.remove(S.refresh.priority, i)
        table.insert(S.refresh.priority, 1, quoteID)
      end
      return
    end
  end
end

-- Whether a press of this position's POST would only wait: its price is being checked, and none
-- it could post on is at hand (Post.PreparePost's postQuote). The row and the dock say "Pricing…".
function Walk.Pricing(position)
  local quoteID = type(position) == "table" and (position.quoteKey or position.itemID) or nil
  if not Walk.Checking(quoteID) then return false end
  return Quotes.Fresh(position) == nil and not Walk.RestedEmptyPostable(quoteID, time())
end

-- Asks about a row before it is pressed, so the press finds a price to post on. A press of POST
-- on a row with no fresh price only fetches one, and the post needs a second press: owner,
-- 2026-12-04, two presses in ten on rows the walk had not reached, each price a check of about
-- 0.7 s away (GoldCapDB.sellJournal). Quiet: the status line is the press's. True when asked.
function Walk.Prefetch(position, why, lots)
  local quoteID = askable(position, lots)
  if not quoteID or Walk.Checking(quoteID) then return false end
  if not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then return false end
  noteAsk(quoteID, why)
  askFor(quoteID)
  return true
end

-- The rows drawn below one the player pressed, this many of them: where the next presses land.
-- The walk goes top to bottom at about 0.65 s a row, and a player skipping rows outruns it.
local AHEAD_ROWS = 3
function Walk.Ahead(position)
  local places = S.drawnPlaces or S.rowPlaces
  local from = type(position) == "table" and places and places[position.positionKey]
  if type(from) ~= "number" then return end
  local below = {}
  for _, other in ipairs(S.positions) do
    local at = places[other.positionKey]
    if type(at) == "number" and at > from and S.refresh.onDeck(other) then
      below[#below + 1] = { at = at, position = other }
    end
  end
  table.sort(below, function(left, right) return left.at < right.at end)
  for i = 1, math.min(AHEAD_ROWS, #below) do Walk.Prefetch(below[i].position, "ahead") end
end

-- The pointer on a row's POST: its row is asked about, ahead of the asks made ahead of presses, one
-- row at a time. A hovered row whose check has not gone out yet gives way to the next row the
-- pointer asks about -- not to one with a price already, which asks nothing: the pointer crosses
-- such rows on its way back to the first (owner's journal, 2026-12-04). Not while a post is armed
-- or on its way: the press that matters then is that post's.
function Walk.Hover(position)
  if S.postingRow or type(position) ~= "table" then return end
  local quoteID = askable(position)
  if not quoteID or Walk.Checking(quoteID) then return end
  if not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then return end
  local previous = S.refresh.hoverID
  if previous ~= nil and not (S.refresh.pending and S.refresh.pending.itemID == previous)
      and S.refresh.awaiting ~= previous then
    for i, waitingID in ipairs(S.refresh.priority) do
      if waitingID == previous then
        table.remove(S.refresh.priority, i)
        break
      end
    end
  end
  noteAsk(quoteID, "hover")
  askFor(quoteID, true)
  S.refresh.hoverID = quoteID
end
