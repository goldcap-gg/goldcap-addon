-- The Sell tab's post and removal: what each click checks and pins before the protected call its
-- handler makes (UI/Sell/Dock.lua's onPostClick -- nothing here makes one), the timeouts that give
-- a row back, the answers that come late, and the auction house's created, error and queued
-- events. A lot's cancel is Services/Sell/Cancel.lua, on this same GC.SellPost. The only widget it
-- touches is the clicked row's own button, through the button's methods, and never on the way to
-- a protected call. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Quotes, Bags, Compose, Owned, Walk, Post = GC.SellQuotes, GC.SellBags, GC.SellCompose, GC.SellOwned,
  GC.SellWalk, GC.SellPost
local exact, safeMultiply, overrideKey, effectivePostUnit = GC.SellUtil.exact, GC.SellUtil.safeMultiply,
  GC.SellUtil.overrideKey, GC.SellUtil.effectivePostUnit
local activeScope, exactRenderEntry, itemName = GC.SellUtil.activeScope, GC.SellUtil.exactRenderEntry,
  GC.SellUtil.itemName
local validIndex = GC.SellUtil.validIndex

-- The auction's listing duration: 1 = 12h, 2 = 24h, 3 = 48h, matching the `duration` argument
-- the two posting calls in onPostClick (UI/Sell/Dock.lua) take -- see Core/Init.lua's own comment
-- on settings.sniper.postDuration for the same mapping. Read fresh on every post rather than
-- cached once, so a change in the settings panel takes effect on the very next click with no
-- reload. Falls back to 2 (this addon's long-standing default) for a missing settings table, a
-- value nobody has ever set, or anything that is not exactly one of the three durations the API
-- accepts -- a typo or a hand-edited SavedVariables value must never reach a protected call.
local function postDuration()
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper
  local value = settings and settings.postDuration
  if value == 1 or value == 2 or value == 3 then return value end
  return 2
end
-- One silver, in copper: the grid an item's (non-commodity) price is on, on every client
-- (GC.Flips.PriceStep). A local, like postDuration above, because PreparePost reads it inside
-- the Post click, ahead of the protected call.
local ITEM_PRICE_STEP = 100
local POST_TIMEOUT_SECONDS = 8
-- Removing a manual cost has no deposit at stake, so it skips REPOST_ARM_SECONDS' forced delay
-- (Services/Sell/Cancel.lua)
-- before the second click counts -- that delay exists to stop an accidental double-click from
-- burning a deposit, and there is no deposit here. The confirmation window still expires, the
-- same way a repost's does.
local REMOVE_TIMEOUT_SECONDS = 8
local postTimeoutToken
local removeArmToken = 0

local function restorePostRow(row)
  if not row then return end
  row.postStage = nil
  if row.action then
    row.action:Enable(); row.action.helpKey = "Post"; row.action:SetLabel(GC.L["Post"])
    if row.action.SetBusy then row.action:SetBusy(false) end
  end
end

local function restoreRemoveRow(row)
  if not row then return end
  row.removeStage = nil
  if row.action then row.action:Enable(); row.action.helpKey = "Remove"; row.action:SetLabel(GC.L["Remove"]) end
end

function Post.FlushDeferredRender()
  if S.deferredRender and not S.postingRow and not S.repostingRow and not S.removingRow then View.render() end
end

function Post.DisarmPost()
  local row = S.postingRow
  S.postingRow, S.postingPin = nil, nil
  postTimeoutToken = (postTimeoutToken or 0) + 1
  restorePostRow(row)
  Post.FlushDeferredRender()
  -- "Posting…" and "Click Confirm to post" in the dock were about this post and go with it; an
  -- outcome (Posted, the auction house's refusal) is noted by the caller after this and stays
  -- its few seconds. The dock's POST lets go of its spinner here too, whatever else repaints.
  View.endPostNote(true)
  View.paintQueue()
end

function Post.DisarmRemove()
  local row = S.removingRow
  S.removingRow, S.removePin = nil, nil
  removeArmToken = (removeArmToken or 0) + 1
  restoreRemoveRow(row)
  Post.FlushDeferredRender()
end

-- How long the dock keeps a post's outcome, in seconds: a moment for a post that went up, long
-- enough to read for one that did not.
GC.Sell.POST_NOTE_SECONDS = { posted = 1.5, failed = 10 }

-- Posts we stopped waiting for that the auction house may still answer: the watchdog gave up on
-- one that was SENT, or an AUCTION_HOUSE_SHOW_ERROR -- which names no request, so it can be
-- somebody else's -- freed its row. Each keeps its pin for LATE_ANSWER_SECONDS, so an
-- AUCTION_HOUSE_AUCTION_CREATED that comes after is still credited to it (GC.Sell.OnAuctionCreated):
-- the dock says Posted over "did not answer", the hold is released and its typed price spent. The
-- owned-auctions list writes the durable record, as for any auction on it. While one is open, that
-- item is not posted again (onPostClick holds it, the dock's queue skips it): a second post of a
-- stack the first may still be taking is the double post.
--
-- The window is 60 s. The watchdog is 8 s; the slowest round trip this tab already waits for
-- is a cancel, given 30 s (REPOST_CANCEL_TIMEOUT_SECONDS) after one was seen to take more than
-- ten; a post the client queued behind the throttle goes out only when a slot frees. Twice the
-- cancel's budget covers those without keeping an item from posting for long when its post
-- really was lost -- and a post after the window needs a fresh quote anyway (45 s).
--
-- It used to be one slot, kept for 8 s and only for a timed-out CONFIRM: a first-click post the
-- watchdog gave up on was thrown away when it went up late -- never recorded against its batch,
-- the typed price never spent, so the next stack of the item quietly inherited it.
GC.Sell.LATE_ANSWER_SECONDS = 60
GC.Sell._lateAnswers = {}

-- The late answers still in their window, oldest first; the rest are forgotten here. A window
-- that closes unanswered keeps its typed price, like a refused post: it stays on the row for the
-- retry (GC.Sell._SpendPrice).
function GC.Sell._LiveLate()
  local live, now = {}, time()
  for _, late in ipairs(GC.Sell._lateAnswers) do
    if now - late.at <= GC.Sell.LATE_ANSWER_SECONDS then live[#live + 1] = late end
  end
  GC.Sell._lateAnswers = live
  return live
end

-- A late answer ended by a guess -- a creation the client names nothing about, or a shared error
-- the order rule gives it -- may still be owed its real answer until its minute is over: the guess
-- can have been somebody else's (Blizzard's own Sell pane, another request's "busy"). Until then
-- a post that goes out is not certain of the next creation either -- it can be that late post's --
-- so `clean` waits for it (review sell-fix4 M1). `GC.Sell._owedUntil`: when the last such minute
-- ends.
function GC.Sell._OweAnswer(late)
  local untilAt = late.at + GC.Sell.LATE_ANSWER_SECONDS
  if untilAt > (GC.Sell._owedUntil or 0) then GC.Sell._owedUntil = untilAt end
end

-- Whether a post going out now is certain to be what the next creation answers: no late answer
-- open, and none owed (GC.Sell._OweAnswer).
function GC.Sell._Certain()
  return #GC.Sell._LiveLate() == 0 and time() > (GC.Sell._owedUntil or 0)
end

-- The one rule for a typed price (the price column's own choice, priceOverrides), and for a
-- typed quantity (quantityOverrides) with it: each was chosen for ONE listing, against a book
-- that will move, and five of ten is a choice about this post, not about the next five. The
-- post that carried them spends them when a creation is credited to that post, and they are
-- dropped when the auction house closes over a post that went out and was never answered --
-- carried into the next visit after an outcome nobody saw, they would shape that listing with
-- numbers chosen for a market that is gone. Only then: a post whose minute ran out unanswered
-- keeps them, on the row, for the retry, as a refused one does. Dropping them there, behind the
-- row, left the row showing a price while the next Post sent GoldCap's (review sell-fix4 I1);
-- at a close the next visit composes before anything can be pressed. Only what that post
-- carried: a number the player has typed since is their next choice and stays. Nothing ever
-- puts a spent one back.
function GC.Sell._SpendPrice(pin)
  local key = type(pin) == "table" and pin.positionKey or nil
  if type(key) == "string" and pin.override ~= nil and pin.override == S.priceOverrides[key] then
    S.priceOverrides[key] = nil
  end
  if type(key) == "string" and pin.overrideQuantity ~= nil and pin.overrideQuantity == S.quantityOverrides[key] then
    S.quantityOverrides[key] = nil
  end
end

function GC.Sell._LateFor(positionKey, scopeKey)
  for _, late in ipairs(GC.Sell._LiveLate()) do
    if late.pin.positionKey == positionKey and late.pin.scopeKey == scopeKey then return late end
  end
  return nil
end

-- The dock's queue leaves out an item whose last post may still be answered, and counts it held
-- back with the reason: its head is what the dock's POST posts, and held there it would stand
-- in front of every other item for the whole window.
function GC.Sell._HoldLateInQueue()
  if #GC.Sell._LiveLate() == 0 then return end
  local kept = {}
  for _, entry in ipairs(S.queueEntries) do
    if GC.Sell._LateFor(entry.positionKey, entry.scopeKey) then
      S.queueSkipped[#S.queueSkipped + 1] = { positionKey = entry.positionKey, itemID = entry.itemID,
        itemName = entry.itemName, reason = "awaiting_answer" }
    else
      kept[#kept + 1] = entry
    end
  end
  S.queueEntries = kept
end

-- Called while `pin` is still the post on the wire, before it is let go. Only a post that was
-- sent: a Confirm nobody pressed asked the auction house nothing.
function GC.Sell._AwaitLate(pin)
  if not (type(pin) == "table" and pin.sent) then return end
  local live = GC.Sell._LiveLate()
  live[#live + 1] = { pin = pin, at = time() }
  GC.Sell._HoldLateInQueue()
  View.paintQueue()
end

local function schedulePostTimeout(row)
  if not (C_Timer and C_Timer.After) then return end
  postTimeoutToken = (postTimeoutToken or 0) + 1
  local token = postTimeoutToken
  C_Timer.After(POST_TIMEOUT_SECONDS, function()
    local stage = row.postStage
    if token == postTimeoutToken and S.postingRow == row
        and (stage == "posting" or stage == "confirm" or stage == "confirming") then
      -- A post that was sent can still go up after this; keep listening for it.
      local sent = S.postingPin and S.postingPin.sent
      GC.SellJournal.Note("post-timeout", GC.SellJournal.Key(row.position), stage)
      GC.Sell._AwaitLate(S.postingPin)
      -- Held while it may still go up (Compose's awaiting_answer): the dock moves on meanwhile,
      -- whether the item came to it by the walk or by a click on its row.
      if sent then View.moveOn(S.postingPin.positionKey) end
      if sent and S.dockKey == S.postingPin.positionKey then S.dockKey = nil end
      Post.DisarmPost()
      -- Said by what is actually true. A Confirm nobody pressed asked the auction house nothing:
      -- the player's confirmation lapsed. A post that went out is still listened for and the
      -- item held meanwhile, so "try again" there would be contradicted by the very next press
      -- (review I3). Only a post that never left -- its call raised -- is free to try again.
      View.notePost(stage == "confirm" and GC.L["Post confirmation expired"]
        or sent and GC.L["No answer yet, listening for a minute"]
        or GC.L["The auction house did not answer. Try again"], "red", GC.Sell.POST_NOTE_SECONDS.failed)
      Walk.Advance() -- the checks that waited out the post go now (a creation's go in RefreshListings)
    end
  end)
end

-- Everything a Post click does before the protected call: the guards, the plan, the pin, the
-- row's stage and the timeout that recovers the row. Returns the call for onPostClick to make
-- -- { confirm = true, pin = pin } or { pin = S.postingPin } -- or nil when the click ends here,
-- having already said why. On the way to a returned call it only reads and writes plain fields:
-- the button, the dock and the spinner wait for the handler, after the call.
-- The quote a post is made against: the fresh live one, or an empty book for an item the auction
-- house ANSWERED has nothing listed, recently (Walk.RestedEmptyFresh: an answer, not a timeout).
-- Waiting for a live price there waited forever (owner, 2026-10-21). An empty book has no price of
-- its own, nobody being there to undercut, so the post lists at the seller's number. One table per
-- answer, so the Confirm finds the very quote its post was armed on.
local function postQuote(position)
  local quote = Quotes.Fresh(position)
  if quote then return quote end
  local quoteID = position.quoteKey or position.itemID
  if not Walk.RestedEmptyPostable(quoteID, time()) then return nil end
  local rest = S.emptyAnswers[quoteID]
  rest.book = rest.book or { empty = true, at = rest.at }
  return rest.book
end

-- Whether a press of this position's POST would post rather than fetch a price first: the dock
-- passes over one that would not (UI.Dock.Current). postQuote's test, writing nothing: the dock
-- asks it in the press, ahead of the protected call.
function Post.Ready(position)
  if type(position) ~= "table" then return false end
  if Quotes.Fresh(position) then return true end
  return Walk.RestedEmptyPostable(position.quoteKey or position.itemID, time())
end

function Post.PreparePost(row)
  -- A post already on its way answers every further press with nothing. Its buttons are
  -- disabled, but the keybinding reaches here through onQueueClick whatever they look like --
  -- and the stale-quote branch just below let go of a post in flight the moment its quote
  -- passed SELL_QUOTE_ACTION_AGE, handing the row back as Post for the next press to post the
  -- same stack again.
  if S.postingRow == row and (row.postStage == "posting" or row.postStage == "confirming") then
    S.pressNote = "in-flight"
    return
  end
  -- With another post out, that post's answer is the one to wait for -- said at once, before any
  -- hold or any search for a fresh price, and leaving the dock saying what that post is doing.
  if S.postingRow and S.postingRow ~= row then
    S.pressNote = "other-post-out"
    View.status(GC.L["Finish the pending post first"])
    return
  end
  -- Nor is a new post of an item whose last post the auction house may still be answering (see
  -- GC.Sell._lateAnswers): the stack it would send is the one that post may be taking.
  if row.postStage ~= "confirm" and row.position
      and GC.Sell._LateFor(row.position.positionKey, row.position.scopeKey) then
    S.pressNote = "late-answer-owed"
    View.notePost(GC.L["Last post may still go up. Wait a minute"], "fg",
      GC.Sell.POST_NOTE_SECONDS.failed)
    return
  end
  local position = row.position
  local quote = postQuote(position)
  if not quote then
    -- For the journal (GC.SellJournal): how old the price it had was, and whether it was the bulk
    -- fill's, which shows a price but never posts on one.
    local held = position and S.quotes[position.quoteKey or position.itemID]
    S.pressNote = type(held) == "table" and type(held.at) == "number"
      and ("fetch age=%d%s"):format(time() - held.at, held.bulk and " bulk" or "") or "fetch none"
    if S.postingRow == row then Post.DisarmPost() end
    -- Same silent first click as Repost had: without this the button looks
    -- broken. The status line alone is not enough -- it sits in the Sniper's
    -- toolbar, a window's width from the button that was just pressed -- so the
    -- button says it too. The next render restores the label once the price
    -- lands, which is one query away now rather than a whole pass.
    if row.action then row.action:SetLabel(GC.L["Pricing…"]) end
    View.status(GC.L["Fetching a fresh price for this item. Press Post again in a moment"])
    -- A press while this row's check is already out asks nothing more: the price is on its way,
    -- and a second ask was the third press (owner, 2026-12-04).
    local quoteID = position and (position.quoteKey or position.itemID)
    if Walk.Checking(quoteID) then
      S.pressNote = "pricing-out"
      Walk.Claim(quoteID)
      return
    end
    Walk.RefreshFor(position, "click")
    -- The rows beside it are where the next presses land.
    Walk.Ahead(position)
    return
  end
  if S.postingRow == row and row.postStage ~= "confirm" then
    S.pressNote = "already-armed"
    return
  end
  if row.postStage == "confirm" then
    local pin = S.postingPin
    local scope, scopeKey = activeScope(position)
    local bagState = pin and Bags.ClickSafe(position, pin.isCommodity and nil or pin.quantity) or nil
    local sameQuote = pin and quote == pin.quote and quote.at == pin.quoteAt and quote.unit == pin.quoteUnit
    local checkedTotal = pin and safeMultiply(pin.unitPrice, pin.quantity) or nil
    local confirmAvailable = pin and C_AuctionHouse
      and ((pin.isCommodity and C_AuctionHouse.ConfirmPostCommodity)
        or (not pin.isCommodity and C_AuctionHouse.ConfirmPostItem))
    -- The price and the number the seller sees now are the ones the Confirm must send: one
    -- changed since the post was armed lets it go (the dock's boxes and the panel's chips do that
    -- themselves; this is the press's own check -- review).
    local chosenKey = overrideKey(position)
    local sameChoice = pin and chosenKey and pin.override == S.priceOverrides[chosenKey]
      and pin.overrideQuantity == S.quantityOverrides[chosenKey]
      and pin.pickedDuration == S.durationOverrides[chosenKey]
    if not sameChoice or not exactRenderEntry(row, pin) or not scope or scopeKey ~= pin.scopeKey
        or pin.positionKey ~= position.positionKey or pin.scopeKey ~= position.scopeKey
        or pin.itemID ~= position.itemID or pin.variantKey ~= position.positionKey
        or not exact(pin.quantity) or pin.quantity <= 0 or not exact(pin.unitPrice) or pin.unitPrice <= 0
        or not pin.location or not bagState or bagState.itemID ~= pin.itemID
        or bagState.positionKey ~= pin.variantKey or bagState.bag ~= pin.bag or bagState.slot ~= pin.slot
        or not exact(bagState.exactQty) or bagState.exactQty < pin.quantity
        or not checkedTotal or checkedTotal ~= pin.total
        or (not pin.isCommodity and pin.buyout ~= checkedTotal)
        or not sameQuote or not confirmAvailable
        or (pin.duration ~= 1 and pin.duration ~= 2 and pin.duration ~= 3) then
      Post.DisarmPost()
      S.pressNote = sameQuote and "confirm-expired" or "confirm-price-moved"
      if not sameQuote then Walk.RefreshFor(position, "click")
      else View.status(GC.L["Post confirmation expired"]) end
      return
    end
    -- Plain field write only, before the call: row.postStage = "confirming" is what the
    -- re-entrancy guard at the top of this function reads. The busy look -- Disable() (runs
    -- GoldCap's own OnDisable script), SetLabel() (GoldCap Lua, not a widget call) and SetBusy()
    -- (lazily creates a Blizzard SpinnerTemplate frame -- mixin OnLoad the first time, and
    -- SpinnerMixin's OnShow every time after) -- moves after the call, beside _NotePost (final
    -- review C3): all three can run Blizzard or GoldCap Lua ahead of the protected call in
    -- onPostClick (UI/Sell/Dock.lua), which is exactly what WoW: Forever's taint engine blocks on.
    row.postStage = "confirming"
    -- The confirming click gets its own full window. Sharing the first click's clock meant the
    -- time a player spent reading the confirmation came out of the time the server had to
    -- answer it -- see schedulePostTimeout. Armed BEFORE the call for the same reason the first
    -- click arms it before posting: a call that raises aborts onPostClick (UI/Sell/Dock.lua), and
    -- the timeout is what recovers the row if that happens. C_Timer.After only registers a
    -- callback -- it does not read anything GoldCap-owned synchronously, so arming here is not a
    -- taint risk.
    schedulePostTimeout(row)
    return { confirm = true, pin = pin }
  end
  local bagState = Bags.ClickSafe(position)
  -- Passed explicitly as well as through the position's decoration (Compose.Positions):
  -- BuildPostPlan's own floor and
  -- queue raises can only ever raise, and a raise on top of a chosen price would silently undo
  -- the choice. The override branch there skips both.
  local chosenKey = overrideKey(position)
  local chosenQty = chosenKey and S.quantityOverrides[chosenKey] or nil
  -- The duration, decided before the plan and pinned once with it (below): GC.Sell.PostDurationFor's
  -- order (State.lua) -- the duration the player picked for this post, WoW: Forever's gear flips, a
  -- followed group's rule (Core/GroupRules.lua's index, 1 to 3), WoW: Forever's slow sellers, then
  -- the setting -- copied here as plain field reads, the only kind that belongs ahead of the
  -- protected call (spec/forever_post_duration_spec.lua pins that the two agree).
  local pickedDuration = chosenKey and S.durationOverrides[chosenKey] or nil
  local duration = validIndex(pickedDuration) or validIndex(position.flipDurationIndex)
    or validIndex(position.ruleDurationIndex) or validIndex(position.slowDurationIndex) or postDuration()
  -- An empty book is priced by the seller alone: the number in the box, typed or recommended.
  local unit = quote.unit
  if quote.empty then
    unit = effectivePostUnit(position)
    if not unit then View.status(GC.L["Nothing listed on the AH right now"]); return end
  end
  local opts = { overrideUnit = chosenKey and S.priceOverrides[chosenKey] or nil, overrideQuantity = chosenQty,
    durationIndex = duration }
  local plan, reason = GC.Sell.PlanPress(position, bagState, { unit = unit, fresh = true }, opts, chosenKey)
  chosenQty = opts.overrideQuantity -- a second press of a held item lists all of it
  if not plan then
    if reason == "enough_listed" then
      View.status(GC.L["Enough of these are up already. Press POST again to list yours anyway"])
    else
      View.status(reason == "ambiguous_variant" and GC.L["No exact bag variant"] or GC.L["Cannot post this position"])
    end
    return
  end
  local scope, scopeKey = activeScope(position)
  if not scope or type(row.renderEntryID) ~= "string" or row.renderEntryID == ""
      or plan.positionKey ~= position.positionKey or plan.scopeKey ~= position.scopeKey
      or plan.scopeKey ~= scopeKey or plan.itemID ~= position.itemID
      or not exact(plan.quantity) or plan.quantity <= 0 or not exact(plan.unitPrice) or plan.unitPrice <= 0 then
    View.status(GC.L["Cannot post this position"])
    return
  end
  local info = Quotes.driver.keyInfo(plan.itemID)
  if not info then View.status(GC.L["No exact auction key"]); return end
  if (info.isCommodity and not (C_AuctionHouse and C_AuctionHouse.PostCommodity))
      or (not info.isCommodity and not (C_AuctionHouse and C_AuctionHouse.PostItem)) then
    View.status(GC.L["Posting unavailable"])
    return
  end
  local buyout = not info.isCommodity and safeMultiply(plan.unitPrice, plan.quantity) or nil
  if not info.isCommodity and not buyout then View.status(GC.L["Cannot post this position"]); return end
  -- Never hand PostItem a price with copper in it. WoW: Forever, 2026-11-06 (owner):
  -- SupportsCopperValues() is true there and Blizzard's own item sell frame shows a copper box,
  -- but a green belt posted at 1s 10c never went up -- not in the Auctions tab, its 1s deposit
  -- not taken -- and no error came back; every item lot in a scan sits on whole silver. The plan
  -- is priced on that grid already (BuildPostPlan, by the position's kind); this is the net for a
  -- position the client calls an item while its key said commodity. Refused here, before any
  -- protected call, with a plain modulo on the plan's own number.
  if not info.isCommodity and plan.unitPrice % ITEM_PRICE_STEP ~= 0 then
    View.status(GC.L["This item posts at whole silver only. Set a price without copper"])
    return
  end
  local commodityTotal = info.isCommodity and safeMultiply(plan.unitPrice, plan.quantity) or nil
  if info.isCommodity and (not commodityTotal or not exact(bagState.exactQty) or bagState.exactQty < plan.quantity) then
    View.status(GC.L["No exact bag stack"])
    return
  end
  if not bagState.bag or not bagState.slot then
    View.status(GC.L["No exact bag stack"])
    return
  end
  if not info.isCommodity then
    bagState = Bags.ClickSafe(position, plan.quantity)
    if not bagState.bag or not bagState.slot or not bagState.stackQty or bagState.stackQty < plan.quantity then
      View.status(GC.L["No exact bag stack"])
      return
    end
  end
  -- Never build the bag/slot location fresh here: Bags.ResolveLocation only reuses the one
  -- cacheBagLocation already built at the last paint, re-proven by a plain C API just above (and,
  -- for a commodity, again inside Bags.ResolveLocation itself) -- see the comment above
  -- Bags.LiveState in Bags.lua for why building it in this click is exactly what WoW: Forever's
  -- taint engine
  -- blocks ahead of the protected call in onPostClick (UI/Sell/Dock.lua).
  local location = Bags.ResolveLocation(position)
  if not location then View.status(GC.L["No exact bag stack"]); return end
  S.postingRow = row
  -- The duration (decided above) is pinned once, here, rather than re-read at Confirm time:
  -- everything else about a post is pinned the same way (unitPrice, quantity, ...) precisely so
  -- the two clicks of a two-click post cannot disagree about what they are doing. A duration
  -- changed in the settings panel between the two clicks must not let a post start at one
  -- duration and confirm at another; one picked for this post lets the Confirm go (pickedDuration,
  -- above). `deposit` is the client's quote for this very quantity and duration, made at paint or
  -- compose (GC.SellBags.Deposit): the click cannot quote, and a quote for another quantity is none.
  local quoted = S.depositQuotes[plan.positionKey .. "\1" .. duration]
  S.postingPin = { scopeKey = plan.scopeKey, positionKey = plan.positionKey, itemID = plan.itemID,
    variantKey = bagState.positionKey, quantity = plan.quantity, bag = bagState.bag, slot = bagState.slot,
    quoteAt = quote.at, quoteUnit = quote.unit, quote = quote, location = location, isCommodity = info.isCommodity,
    unitPrice = plan.unitPrice, buyout = buyout, total = commodityTotal or buyout, row = row, action = row.action,
    position = position, renderEntryID = row.renderEntryID, character = scope.char, region = scope.region,
    duration = duration, override = chosenKey and S.priceOverrides[chosenKey] or nil, overrideQuantity = chosenQty,
    pickedDuration = pickedDuration, deposit = quoted and quoted.quantity == plan.quantity and quoted.deposit or nil,
    -- The sale pace set the number and this post lists all it still wants (GC.Sell.OnAuctionCreated
    -- ends the item's walk on it); one stack short of the pace keeps the walk on the item.
    paceCapped = plan.quantityWhy == "pace" and plan.paceCovered == true }
  -- Plain field write only, before the call: row.postStage = "posting" is what the re-entrancy
  -- guard at the top of this function reads. The busy look -- Disable() (runs GoldCap's own
  -- OnDisable script), SetLabel() (GoldCap Lua, not a widget call) and SetBusy() (lazily creates
  -- a Blizzard SpinnerTemplate frame -- mixin OnLoad the first time, and SpinnerMixin's OnShow
  -- every time after) -- moves after the call, beside _NotePost (final review C3): all three can
  -- run Blizzard or GoldCap Lua ahead of the protected call in onPostClick (UI/Sell/Dock.lua),
  -- which is exactly what WoW: Forever's taint engine blocks on. The owner could not tell a
  -- pressed Post from a dead one when it only dimmed; it still says so, just a beat later, once
  -- the call is behind it.
  row.postStage = "posting"
  -- Armed BEFORE the call: a call that raises (a client "bad argument") aborts onPostClick
  -- (UI/Sell/Dock.lua), and armed after it the row and the dock stayed on "Posting…" until the
  -- auction house closed, with every other Post answering "Finish the pending post first" (review
  -- I2). An answer that lands inside the call lets this go through Post.DisarmPost's token, like any
  -- other. C_Timer.After only registers a callback -- it does not read anything GoldCap-owned
  -- synchronously, so arming here is not a taint risk the way the busy look in onPostClick is.
  schedulePostTimeout(row)
  return { pin = S.postingPin }
end

-- A post the auction house took without asking for a Confirm, or a Confirm it took: on its way now
-- (Blizzard's own sell frame reads the answer the same way), and anything that gives up on it from
-- here listens for it late. `clean`: no late answer open or owed as it went out, so the next
-- creation can only be its own (GC.Sell.OnAuctionCreated books it then, and only then).
function Post.Sent(pin)
  pin.sent, pin.clean = true, GC.Sell._Certain()
  GC.SellJournal.Note("post-sent", tostring(pin.variantKey or pin.itemID), pin.queued and "queued" or "-")
  -- A run of posts holds the throttle flag false, and is not a stuck client: nothing goes out forced
  -- over this post (GC.Util.RestartThrottleClock).
  if GC.Util and GC.Util.RestartThrottleClock then GC.Util.RestartThrottleClock("post sent") end
  -- The rows beside the one just posted are where the next presses land: asked about now, they
  -- have a price by the time a press does (Walk.Ahead). Called after the protected call -- this
  -- whole function is (UI/Sell/Dock.lua's onPostClick) -- and it only queues: the throttle the post
  -- has just taken holds the search until the next ready event.
  local row = S.postingRow
  if row and row.position then Walk.Ahead(row.position) end
end

-- The "What you paid" affordance for a hand-entered cost: a mistaken "Set cost" entry used to
-- have no way back out short of raw SavedVariables surgery. Mirrors onRepostClick's arm/confirm
-- shape (first click arms with explicit text, a second click within the window executes) but
-- without its deposit-guard forced delay -- there is no deposit here to protect against a fast
-- double-click, only a typo to walk back.
--
-- `row.batch.ids` is however many acquisition batch ids this row stands for -- one for a lone
-- purchase, several for a collapsed run (SellViewModel.Expansion). Every id in the list shares
-- one source, because that is one of Expansion's own collapse keys, so the button only ever
-- appears when the whole run is manual and removes the whole run when confirmed.
function Post.Remove(row)
  if S.removingRow and S.removingRow ~= row then
    Post.DisarmRemove()
    View.status(GC.L["Previous removal selection cleared"])
    return
  end
  if row.removeStage == "armed" then
    local pin = S.removePin
    if not exactRenderEntry(row, pin) then
      Post.DisarmRemove()
      View.status(GC.L["Removal confirmation expired"])
      return
    end
    local removed = 0
    for _, id in ipairs(pin.ids) do
      if GC.Acquisitions.RemoveManual(id) then removed = removed + 1 end
    end
    Post.DisarmRemove()
    View.status(removed > 0
      and (removed > 1 and (GC.L["Removed %d entries"]):format(removed) or GC.L["Removed"])
      or GC.L["Nothing to remove"])
    GC.Sell.Refresh()
    return
  end
  if S.postingRow or S.repostingRow then
    View.status(GC.L["Finish the pending post or repost first"])
    return
  end
  local ids = row.batch and row.batch.ids
  if type(ids) ~= "table" or #ids == 0 or type(row.renderEntryID) ~= "string" or row.renderEntryID == "" then
    View.status(GC.L["Cannot remove this entry"])
    return
  end
  S.removingRow, S.removePin = row, { ids = ids, row = row, action = row.action,
    position = row.position, renderEntryID = row.renderEntryID }
  row.removeStage = "armed"
  row.action.helpKey = "Remove?"; row.action:SetLabel(GC.L["Remove?"])
  View.status(#ids > 1
    and GC.L["Removes every entered-by-hand purchase in this run. Click again to confirm"]
    or GC.L["Removes this entered-by-hand purchase. Click again to confirm"])
  removeArmToken = removeArmToken + 1
  local token = removeArmToken
  if C_Timer and C_Timer.After then
    C_Timer.After(REMOVE_TIMEOUT_SECONDS, function()
      if token == removeArmToken and S.removingRow == row and row.removeStage == "armed" then
        Post.DisarmRemove()
        View.status(GC.L["Removal confirmation expired"])
      end
    end)
  end
end

-- What a completed post owes the rest of the addon, from the pin alone -- written only for a post
-- that is CERTAINLY the one the auction house answered (GC.Sell.OnAuctionCreated).
local function recordPostedPin(pin)
  if GC.Acquisitions and GC.Acquisitions.RecordPost then
    -- Derived as total/quantity rather than read off the pin, deliberately: a sale invoice
    -- carries a total and a quantity and nothing else, so the price this remembers has to be
    -- computed the same way the price it will be matched against is (Acquisitions.ReconcileSale).
    local postedUnit = math.floor(pin.total / pin.quantity)
    GC.Acquisitions.RecordPost(pin.positionKey, pin.itemID, itemName(pin.itemID), pin.character,
      pin.region, pin.quantity, time(), postedUnit)
  end
end

-- The pin's own fields, with nothing said about the row it came from. Everything RecordPost
-- needs and nothing a render can invalidate.
local function postPinSound(pin)
  return type(pin) == "table" and exact(pin.quantity) and pin.quantity > 0
    and exact(pin.total) and pin.total > 0 and type(pin.character) == "string" and pin.character ~= ""
    and type(pin.region) == "string" and pin.region ~= ""
end

-- "Posted · Eternium Ore ×246" -- which post went up, since the dock's label beside it has
-- already moved on to the next item.
function GC.Sell._PostedText(pin)
  -- The position's own name: a caged pet's is the pet's, where the item's is "Pet Cage" for every
  -- one of them (final review M4).
  local name = type(pin.position) == "table" and pin.position.itemName or itemName(pin.itemID)
  return GC.L["Posted"] .. " · " .. ("%s ×%d"):format(name, pin.quantity or 0)
end

-- The ItemKey an AUCTION_HOUSE_AUCTION_CREATED is about, when the client can say: the event
-- carries the new auction's id, and C_AuctionHouse.GetAuctionInfoByID answers with it. That
-- answer is Nilable, and nothing in Blizzard's own UI looks up an auction it has just created,
-- so nil is to be expected in game. Also returns what the client said, for the trace.
function GC.Sell._CreatedKey(auctionID)
  if type(auctionID) ~= "number" or not (C_AuctionHouse and C_AuctionHouse.GetAuctionInfoByID) then return nil, nil end
  local ok, info = pcall(C_AuctionHouse.GetAuctionInfoByID, auctionID)
  if not ok then return nil, nil end
  local key = type(info) == "table" and info.itemKey or nil
  return type(key) == "table" and type(key.itemID) == "number" and key or nil, info
end

-- Whether a pin's variant is the one an ItemKey names: item level, suffix and pet species, which
-- two variants of one item -- two positions -- differ in. A commodity has one variant.
function GC.Sell._SameVariant(pin, key)
  local level, suffix, pet = tostring(pin.positionKey):match("^item:%d+:(%d+):(%d+):(%d+)$")
  if not level then return true end
  return tonumber(level) == (key.itemLevel or 0) and tonumber(suffix) == (key.itemSuffix or 0)
    and tonumber(pet) == (key.battlePetSpeciesID or 0)
end

-- Which of our SENT posts a creation belongs to, or nil for one that is none of ours. The
-- candidates are the late answers (sent, and older) and `wire`, the post still on the wire --
-- never a post waiting for its Confirm, which has sent nothing. Where the client names the item,
-- only posts of that item are candidates and the oldest owns it, answers coming in the order the
-- posts went out; between two of them the named variant decides. Where it names nothing (WoW:
-- Forever names no creation) the post on the wire owns it. A late answer that is chosen is taken
-- out of the window: one creation is one post. When another post could have owned it, the choice
-- is a guess, and the post on the wire is no longer certain of the next creation (`clean`).
--
-- Unnamed, it went to the oldest late answer until 2026-12-05. A late answer is a post not
-- answered in POST_TIMEOUT_SECONDS, and one the client threw away is never answered: the owner's
-- journal has the next post's creation credited to such a post, that post left armed to its own
-- timeout and late in its turn, and so on for every post after it, eight seconds of POSTING…
-- each. A wrong guess the other way frees the post on the wire before its own answer comes: a
-- "Posted" line on the other item, and a press of the wire's item in that gap can send its stack
-- again.
--
-- Before that it went to the post on the wire whenever the client named nothing, and nothing was
-- listened for late: that freed a post still out (the next press sent its stack again), booked it
-- as posted when it was refused, and took a pending Confirm for an answer (review I1). A guess is
-- never booked now (`clean`), and `wire` is only a post that was sent.
--
-- `info` is what the client said besides the key, GetAuctionInfoByID's AuctionInfo: a quantity
-- it names must be the post's; for gear, a buyout it names must be the post's total -- two posts
-- of one item are told apart by it.
function GC.Sell._CreationOwner(named, wire, info)
  local live = GC.Sell._LiveLate()
  local function fits(pin)
    if named and pin.itemID ~= named.itemID then return false end
    if type(info) == "table" then
      if type(info.quantity) == "number" and type(pin.quantity) == "number" and info.quantity ~= pin.quantity then
        return false
      end
      if not pin.isCommodity and type(info.buyoutAmount) == "number" and type(pin.buyout) == "number"
          and info.buyoutAmount ~= pin.buyout then
        return false
      end
    end
    return true
  end
  local candidates = {}
  for index, late in ipairs(live) do
    if fits(late.pin) then candidates[#candidates + 1] = { pin = late.pin, index = index } end
  end
  if wire and fits(wire) then table.insert(candidates, named and #candidates + 1 or 1, { pin = wire }) end
  local chosen = candidates[1]
  if named and #candidates > 1 then
    for _, candidate in ipairs(candidates) do
      if GC.Sell._SameVariant(candidate.pin, named) then chosen = candidate break end
    end
  end
  if chosen and chosen.pin == wire and #candidates > 1 then wire.clean = false end
  if chosen and chosen.index then
    local late = table.remove(live, chosen.index)
    if wire then wire.clean = false end
    -- Unnamed, it is the order rule's guess: the real answer may still come (_OweAnswer).
    if not named then GC.Sell._OweAnswer(late) end
  end
  return chosen and chosen.pin or nil
end

-- Refresh talks in the window's toolbar; off the tab the list is only composed again, and Show
-- refreshes it when the tab comes back. The owned list is asked for either way -- off the tab a
-- query alone, no walk -- so an auction credited there is on record (OnOwnedAuctions) before the
-- player can close the auction house from Deals or BUY (review sell-fix4 M2). Not while a post of
-- ours is on the wire: a "busy" the query drew would be read as that post's; its own creation
-- asks next.
--
-- On the tab it is the listings and the screen composed again, and the walk goes on as it was. It
-- used to be a press of REFRESH: one batch re-pricing every commodity, which the walk stands still
-- behind, and a pass started over -- three seconds after every post with no price asked, while the
-- rows the next presses land on waited for theirs (owner's journal, 2026-12-04). A post moves no
-- price the walk reads: those are the cheapest somebody else is selling at.
function GC.Sell._RefreshAfterPost()
  if View.attached() and not View.isShown() then
    Compose.Positions()
    if not S.postingRow then Owned.Request() end
  else
    GC.Sell.RefreshListings()
  end
end

-- The listings again and the screen composed afresh, with the walk left going: what a post asks for
-- on the tab (above). The listings go once the throttle lets them through when they cannot go now
-- (GC.Sell.Tick), as after a cancel. With no walk going, a pass of the rows whose price is due starts
-- (the self-driven one, GC.Sell.Refresh(true)): a pass ends in under half a minute and the next came
-- only a minute later, while a press posts only on a price under 45 s old.
--
-- One message at a post's end: the walk's next check, which waited out the post (Walk.Advance), else
-- the listings. Whatever does not go now goes from the Tick. Sent together, the second waits behind
-- the throttle, and the next press throws it away (owner's journal, 2026-12-05).
function GC.Sell.RefreshListings()
  local phase = S.refresh.phase
  if phase == "idle" or phase == "done" or phase == "error" then
    GC.Sell.Refresh(true)
  else
    Compose.Positions()
    View.render()
    Walk.Advance()
  end
  if S.postingRow or S.refresh.pending or not Owned.Request() then S.refresh.ownedWanted = true end
end

--
-- What it writes down depends on how sure it is. The owned-auctions list the refresh asks for
-- next is the durable record for every auction on it, ours or not (OnOwnedAuctions ->
-- ObserveOwnedPosition, with the auction's own key and price). A creation adds a booking of its
-- own only when it is CERTAINLY the post on the wire's -- no late answer open when that post went
-- out or taken since (`clean`) -- so a post the player closes the auction house straight after is
-- still on record. Everything the order rule decides while a late answer is open is a guess, and
-- a guess only moves the screen: the Posted line, the hold released, the typed price spent. It
-- used to be booked and then settled against the owned list -- corrected, restored, replayed --
-- to reach what that list writes seconds later anyway; every round found a new edge in it.
function GC.Sell.OnAuctionCreated(auctionID)
  local named, info = GC.Sell._CreatedKey(auctionID)
  -- What the client said, for the owner to read with /gc board and /gc sell: whether
  -- GetAuctionInfoByID names a just-created auction at all decides how often the order rule
  -- in _CreationOwner is the one doing the work.
  local said = type(info) ~= "table" and "nil" or type(info.itemKey) ~= "table" and "no itemKey"
    or table.concat({ tostring(info.itemKey.itemID), info.itemKey.itemLevel or 0, info.itemKey.itemSuffix or 0,
      info.itemKey.battlePetSpeciesID or 0 }, ":")
  GC.Sell._createdSeen = ("sell: created %s -> %s"):format(tostring(auctionID), said)
  if GC.Util and GC.Util.Trace then GC.Util.Trace(GC.Sell._createdSeen) end
  GC.SellJournal.Note("created", tostring(auctionID), said)
  local pin, row = S.postingPin, S.postingRow
  -- Only a post that was SENT: a creation is a server answer, never the answer to a post call
  -- that raised and sent nothing (review NM1).
  local wire = pin and pin.sent and row and (row.postStage == "posting" or row.postStage == "confirming")
    and pin or nil
  local owner = GC.Sell._CreationOwner(named, wire, info)
  if not owner then return end
  -- Posted is done for this visit, and the dock moves on to the next item (GC.Sell._HoldDoneInQueue):
  -- a post of a number the player typed, or of everything the item had in the bags -- that one
  -- would otherwise stand in the dock again until the bags caught up. A normal item with another
  -- stack still in the bags is not done: one post lists one stack, and POST lists the next. On
  -- WoW: Forever a post that lists all its sale pace still wants (`paceCapped`) is done too: the
  -- rest stays in the bags on purpose, and POST would only hold it "Enough listed". A stack short
  -- of the pace is not: POST lists the next one.
  local whole = type(owner.position) == "table" and exact(owner.quantity)
    and owner.quantity >= (owner.position.bagQty or 0)
  if type(owner.positionKey) == "string" and (owner.overrideQuantity or whole or owner.paceCapped) then
    S.postedThisVisit[owner.positionKey] = true
    View.moveOn(owner.positionKey) -- the item after it, and its panel if this one's was open
    if S.dockKey == owner.positionKey then S.dockKey = nil end
  end
  -- All of it went up: its row goes now, not when the bags next catch up (owner, 2026-10-11).
  -- Only when it is certainly this post's -- the client named the item, or it is the post on the
  -- wire with no late answer open -- never on the order rule's guess: a guessed item may well
  -- still be in the bags, and its row is how it gets posted.
  local certain = named ~= nil or (owner == wire and wire.clean)
  if whole and certain and type(owner.positionKey) == "string" then
    S.postedOut[owner.positionKey] = owner.position.bagQty or 0
    View.leave(owner.positionKey)
  end
  -- WoW: Forever (a position with a sale pace, Core/ForeverPace.lua): the lot counts as already up
  -- at once, by its auction's own id, until the owned list holds that id, so a second POST before
  -- the list catches up does not list another batch. Only when it is certainly this post's: a
  -- guess notes nothing, and a post with no id counts from the owned list alone.
  if certain and exact(auctionID) and auctionID > 0 and type(owner.positionKey) == "string"
      and type(owner.position) == "table" and owner.position.paceTargets then
    local list = S.pacePosted[owner.positionKey] or {}
    list[#list + 1] = { auctionID = auctionID, quantity = owner.quantity, unitPrice = owner.unitPrice }
    S.pacePosted[owner.positionKey] = list
  end
  -- WoW: Forever (Core/ForeverDeposits.lua, which only GoldCap_Camelot.toc loads): what this post
  -- put up, for the day it expires or is cancelled. Only when it is certainly this post's: a guess
  -- records nothing, and a lot with no record later costs only what can be quoted again.
  if certain and GC.ForeverDeposits then
    -- Posted at Blackwater or at the faction house: each lists its own lots (OnOwnedRoster).
    local scope = GC.Ledger.Context()
    scope.neutral = GC.ForeverScan and GC.ForeverScan.Neutral and GC.ForeverScan.Neutral()
    GC.ForeverDeposits.RecordPost(auctionID, owner, scope, time())
  end
  GC.Sell._SpendPrice(owner)
  if owner ~= wire then
    -- A post we stopped waiting for, going up late (GC.Sell._lateAnswers): the dock said the
    -- auction house had not answered, or named an error that was not this post's. It did answer,
    -- late -- say that instead, and let the item post again. The post on the wire, if any, stays
    -- armed for its own answer.
    View.notePost(GC.Sell._PostedText(owner), "green", GC.Sell.POST_NOTE_SECONDS.posted)
    GC.Sell._RefreshAfterPost()
    return
  end
  if pin.clean and exactRenderEntry(row, pin) and (row.postStage == "posting" or row.postStage == "confirming")
      and pin.positionKey == row.position.positionKey and pin.scopeKey == row.position.scopeKey
      and pin.itemID == row.position.itemID and postPinSound(pin) then
    recordPostedPin(pin)
  end
  Post.DisarmPost()
  -- Said for a moment, then the list moves on as it always has: the stack leaves the bags, the
  -- row goes or shrinks, and the dock's POST names the next item.
  View.notePost(GC.Sell._PostedText(pin), "green", GC.Sell.POST_NOTE_SECONDS.posted)
  GC.Sell._RefreshAfterPost()
end

-- AUCTION_HOUSE_POST_ERROR carries nothing. It answers a post that needed confirming -- the
-- auction house's warning before a maintenance-window update -- and the default UI shows
-- AUCTION_POSTING_ERROR_TEXT for it ("Items can't be posted right now.|n|nThe auction house is
-- about to undergo a major update."), so that is what the dock says, on one line. Blizzard's own
-- Sell pane raises it too: with no post of ours out, it keeps the old generic line.
function GC.Sell.OnPostError()
  local ours = S.postingRow ~= nil
  GC.SellJournal.Note("post-error", ours and "ours" or "-")
  Post.DisarmPost()
  Post.DisarmRepost()
  if ours then
    View.notePost(GC.Util and GC.Util.ClientLine and GC.Util.ClientLine(_G.AUCTION_POSTING_ERROR_TEXT)
      or GC.L["Posting failed"], "red", GC.Sell.POST_NOTE_SECONDS.failed)
  else
    View.status(GC.L["Posting failed"])
  end
  GC.Sell._RefreshAfterPost()
end

-- AUCTION_HOUSE_SHOW_ERROR, the auction house's error channel (Core/Init.lua routes it here as
-- well as to the Sniper). A refused post -- no gold for the deposit, an item the auction house
-- will not take, "Internal auction error." -- is refused here and nowhere else, and this used to
-- reach the Sniper only: the row sat disabled until the watchdog called the refusal a timeout.
-- The event names no request, so it is read as the post's answer only while a post of ours is on
-- the wire -- the same one-slot correlation OnAuctionCreated makes -- and in the client's own
-- words where it has them (GC.Util.AuctionHouseErrorText).
--
-- The code says whose it can be (AuctionHouseUtil.GetErrorText's own table, by name): a bid or a
-- purchase code is not the post's answer at all -- the post stays out; a code only a post can
-- raise is the post's refusal, whole -- nothing listened for, nothing held, press again at once;
-- a code a post shares with other requests -- "The Auction House is busy." (IsBusy) is one -- is
-- the post's when nothing else of ours is out, so busy can be pressed again at once, and
-- otherwise may be somebody else's, so the post is let go of but listened for (review I2: every
-- refusal used to hold the item for a minute).
GC.Sell.ERROR_CODES = {
  bid = { "HigherBid", "BidIncrement", "BidOwn", "MinBid", "DoubleBid", "ItemHasQuote" },
  post = { "NotEnoughItems", "RepairItem", "UsedCharges", "QuestItem", "BoundItem", "ConjuredItem",
    "LimitedDurationItem", "IsBag", "EquippedBag", "WrappedItem", "LootItem" },
}

function GC.Sell._ErrorKind(code)
  local enum = Enum and Enum.AuctionHouseError
  if type(enum) == "table" then
    for kind, names in pairs(GC.Sell.ERROR_CODES) do
      for _, name in ipairs(names) do
        if enum[name] ~= nil and enum[name] == code then return kind end
      end
    end
  end
  return "shared"
end

-- Whether a request of ours other than the post is out and could be what an error answers:
-- this tab's own search or cancel, a purchase (either window's), a keys batch. (A late post still
-- open is not asked here: OnAuctionHouseError's order rule has already answered that case.)
function GC.Sell._OtherRequestOut()
  if S.refresh.pending then return true end
  -- This tab's own owned-auctions query: every Posted sends one.
  if S.refresh.phase == "owned" then return true end
  -- A Deals page or a Sniper search still in flight. Showing this tab aborts the Sniper's pass at
  -- once, so it no longer reads as paging (GC.Sniper.IsBusy) -- but what it sent just before is
  -- still out and can still be answered, "busy" included (review NM-C, NM-F).
  if GC.Sniper and GC.Sniper.RequestOut and GC.Sniper.RequestOut() then return true end
  if GC.Sniper and GC.Sniper.IsBusy and GC.Sniper.IsBusy() then return true end
  if S.repostingRow and S.repostingRow.repostStage == "cancelling" then return true end
  if GC.PurchaseSlot and GC.PurchaseSlot.IsBusy and GC.PurchaseSlot.IsBusy() then return true end
  -- A purchase either window confirmed is out until it is answered, which can be after its claim
  -- has gone stale and IsBusy has stopped saying so (GC.PurchaseSlot.ConfirmOwed).
  if GC.PurchaseSlot and GC.PurchaseSlot.ConfirmOwed and GC.PurchaseSlot.ConfirmOwed() then return true end
  -- Final money review M2: and one either window stopped waiting on -- BUY's "unknown", the
  -- Sniper's released confirm -- which can still answer for as long as its record is kept.
  if GC.Buy and GC.Buy.HasStranded and GC.Buy.HasStranded() then return true end
  if GC.Sniper and GC.Sniper.HasStrandedConfirmed and GC.Sniper.HasStrandedConfirmed() then return true end
  if GC.Sniper and GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding() then return true end
  return false
end

function GC.Sell.OnAuctionHouseError(errorCode)
  local row = S.postingRow
  if not (row and (row.postStage == "posting" or row.postStage == "confirming")) then return end
  GC.SellJournal.Note("ah-error", tostring(errorCode), GC.SellJournal.Key(row.position))
  local kind = GC.Sell._ErrorKind(errorCode)
  if kind == "bid" then return end
  local text = GC.Util and GC.Util.AuctionHouseErrorText and GC.Util.AuctionHouseErrorText(errorCode)
    or GC.L["Posting failed"]
  -- The order rule, as for a creation: while a post we stopped waiting for is still unanswered
  -- and this one has gone out, that older post's answer comes first. The refusal ends the OLDEST
  -- late answer -- nothing booked, its item free again -- and this post stays armed for its own
  -- answer. It used to free this one: the next press sent its stack twice, and its creation was
  -- then booked as the late item (review NI1). An error while this post has not been sent yet
  -- fired inside the post call itself, and is this post's.
  local sent = S.postingPin and S.postingPin.sent
  if sent then
    local live = GC.Sell._LiveLate()
    if #live > 0 then
      GC.Sell._OweAnswer(table.remove(live, 1))
      S.postingPin.clean = false
      View.notePost(text, "red", GC.Sell.POST_NOTE_SECONDS.failed)
      Compose.Positions() -- the dock's queue offers that item again
      return
    end
  end
  -- A shared code with something else of ours out may be that request's: this post can still go
  -- up, and the late answer corrects the line below to Posted.
  if kind == "shared" and sent and GC.Sell._OtherRequestOut() then GC.Sell._AwaitLate(S.postingPin) end
  Post.DisarmPost()
  View.notePost(text, "red", GC.Sell.POST_NOTE_SECONDS.failed)
  Walk.Advance() -- the checks that waited out the post go now
end

-- AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED: the client is holding a message back until the
-- throttle frees a slot. It fires as the post call queues the post, so while ours is on its way
-- the dock says what the wait is rather than a bare "Posting…". The row keeps turning; the post
-- goes out on its own when the slot frees, and the watchdog still bounds the wait.
function GC.Sell.OnThrottleQueued()
  -- This tab's own price check, held back inside its own send (Walk.Advance): marked, for a drop
  -- to know it threw that check out (GC.Sell.OnThrottleDropped).
  if S.refresh.sending and S.refresh.pending then
    S.refresh.pending.queued = true
    return
  end
  local row = S.postingRow
  if not (row and (row.postStage == "posting" or row.postStage == "confirming")) then return end
  local pin = S.postingPin
  if pin then pin.queued = true end
  -- The post itself is held only if this fires inside its call, before Post.Sent: one queued after
  -- that is somebody else's message, behind ours (GC.Sell.OnThrottleDropped).
  if pin and not pin.sent then
    pin.inQueue = true
    GC.SellJournal.Note("post-queued", GC.SellJournal.Key(row.position))
  end
  View.notePost(GC.L["Waiting for the Auction House…"])
end

-- AUCTION_HOUSE_THROTTLED_MESSAGE_SENT: the post held back went out; a drop after it is not its.
function GC.Sell.OnThrottleSent()
  local pin = S.postingPin
  if not (pin and pin.inQueue) then return end
  pin.inQueue = nil
  GC.SellJournal.Note("post-left-queue", tostring(pin.variantKey or pin.itemID))
end

-- AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED (Core/Init.lua). The client holds one message back
-- behind the throttle and throws it away when another is sent. The owner's journal (2026-12-05)
-- has the check of the row a press waited on held back at a creation and the next press of POST
-- throwing it out; nothing told the walk, which waited out the check's ten seconds and then the
-- fifteen of the fence a timeout puts up, the press saying "Pricing…" all along. A check that never
-- reached the server can have no late answer, so it takes no fence and no rest: it goes back to the
-- front of the asks for the walk's next turn, the post's answer or the next ready event. The event
-- names nothing, so a check that has left the queue since could be let go by somebody else's drop,
-- which costs one search asked twice. Nothing is sent from here: the event fires inside the call
-- that threw the check out, a press of POST's own.
-- A post held back in its own call and not sent on since is the one message held: the drop is its.
-- Journal 2026-12-11: Purser asks for its auctions 1 s after every creation, blind to the throttle,
-- and threw four posts out. Never sent, so nothing to listen for or hold: the row is free at once
-- (it turned 8 s, then the item was held a minute). Nothing is sent from here.
function GC.Sell.OnThrottleDropped()
  if S.postingPin and S.postingPin.inQueue then
    GC.SellJournal.Note("post-dropped", GC.SellJournal.Key(S.postingRow and S.postingRow.position))
    Post.DisarmPost()
    View.notePost(GC.L["The auction house did not answer. Try again"], "red", GC.Sell.POST_NOTE_SECONDS.failed)
    return
  end
  local pending = S.refresh.pending
  if not (pending and pending.queued) then return end
  GC.SellJournal.Note("check-dropped", tostring(pending.itemID))
  S.refresh.pending = nil
  S.refresh.phase = "pricing"
  local asks = S.refresh.priority
  for i = #asks, 1, -1 do
    if asks[i] == pending.itemID then table.remove(asks, i) end
  end
  table.insert(asks, 1, pending.itemID)
  Walk.MarkProgress()
end

-- An arm that is still a QUESTION -- a post awaiting Confirm, a cancel or a removal awaiting
-- its second click -- is answered "no" by a click on a row or on the panel's X. Without this
-- that click was swallowed by the render the arm holds back, for as long as the arm lived
-- (twenty seconds for a cancel): rows would not open, the panel would not shut, and the tab
-- looked hung. Anything already SENT keeps its pin until the server answers.
function Post.WalkAway()
  if S.postingRow and S.postingRow.postStage == "confirm" then Post.DisarmPost() end
  if S.repostingRow and S.repostingRow.repostStage == "armed" then Post.DisarmRepost() end
  if S.removingRow and S.removingRow.removeStage == "armed" then Post.DisarmRemove() end
end
