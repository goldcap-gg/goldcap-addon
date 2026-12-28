-- The calls the Sniper makes into the Sell tab's services: OnThrottleReady (the tab's turn on the
-- throttled slot), Refresh (the auction house opens, the tab is shown, the player presses REFRESH),
-- Tick (once a second while it is open) and Reset (it closes; spec/sell_state_reset_spec.lua holds
-- what Reset clears and what it keeps). Moved from UI/SellFrame.lua as they were.
local _, GC = ...

local S, View = GC.SellState, GC.SellView
local Compose, Owned, Walk, Post = GC.SellCompose, GC.SellOwned, GC.SellWalk, GC.SellPost

-- The tab's turn on the one throttled slot (Walk.Turn): the readiness event (Core/Init.lua) and the
-- Sniper's arbiter, whose tail this tab is while it is on screen (UI/SniperFrame.lua's
-- OnThrottleReady), both hand it here. True when a message went out (refresh.sent): a turn that sent
-- nothing, for any of the walk's reasons (a key not cached yet, a fence, a post on the wire, the
-- player busy, the claim refused), is the arbiter's to give to the scan in the same call, so no slot
-- is left idle. Except while the player presses through the cancel run: the turn is kept for the
-- next press, or a page of the scan would go out ahead of every cancel.
function GC.Sell.OnThrottleReady()
  Post.CancelReady()
  local before = S.refresh.sent or 0
  Walk.Turn()
  return (S.refresh.sent or 0) ~= before or Post.CancelRunning()
end

-- The once-a-second nudge from UI/SniperFrame.lua's auction-house ticker, like GC.Buy.Tick.
function GC.Sell.Tick()
  -- The listings again after a cancel, once, when the throttle lets it through: the client's
  -- own list is a cache that nothing else refreshes (see GC.Sell.cancelledLots). Once for a whole
  -- run of cancels, after it: each read takes a slot and composes the tab.
  if S.refresh.ownedWanted and not Post.CancelRunning() and Owned.Request() then S.refresh.ownedWanted = nil end
  GC.Sell.TrySendBulk()
  -- A batch that never answered: once the wait is over, hand the tab's turn back. Nothing else
  -- would -- the ready event that the walk stood still through has been and gone.
  if S.refresh.bulkSent and not GC.Sell.BulkOutstanding() then
    S.refresh.bulkSent = nil
    GC.Sell.OnThrottleReady()
  end
end

-- `automatic` marks the self-driven repeat below, which politely stands aside
-- for anything already in flight. A press of the button does not: it means "do
-- it now", and refusing while a phase was set is what made the button dead.
-- The one exception is a press that finds a full pass already reading books: it joins that pass.
-- Otherwise whatever was in flight is let go of behind a drain tombstone, exactly the way
-- Reset already did it, so a late terminal event is consumed rather than
-- credited to this run.
-- `visit`: the auction house opening or the tab being shown, not a press (Walk.Begin).
function GC.Sell.Refresh(automatic, visit)
  if automatic and S.refresh.phase ~= "idle" and S.refresh.phase ~= "done" and S.refresh.phase ~= "error" then
    return
  end
  -- A press, or a post's refresh, while a full pass is already reading books joins that pass:
  -- it asks for the bulk price and the listings query and leaves the walk, its place and its
  -- count alone. Restarting it would drop the search on the wire and start over at 1/N.
  local phase = S.refresh.phase
  if not automatic and not visit and S.refresh.fullPass
      and (phase == "pricing" or phase == "waiting_result" or phase == "draining") then
    S.refresh.bulkWanted, S.refresh.ownedWanted = true, true
    Compose.Positions()
    View.render()
    GC.Sell.TrySendBulk()
    View.status(GC.L["Checking prices…"])
    return
  end
  -- No refresh moves a row: a press, a post's refresh and coming back to the tab change the
  -- numbers, and the order the list settled on stays for the visit (S.rowPlaces; Reset lets it go).
  Walk.Abandon()
  S.quoteExpiryGeneration = S.quoteExpiryGeneration + 1
  S.refresh.generation = S.refresh.generation + 1
  S.refresh.phase, S.refresh.queue, S.refresh.index = "owned", {}, 0
  S.refresh.visit = not automatic and visit == true or nil
  Walk.MarkProgress()
  if not automatic then
    -- A manual press means "ask for real": remembered no-listing answers are wiped so every
    -- row gets a genuine re-ask instead of being gagged by a minute-old empty result. A visit
    -- (the auction house opened again, the tab shown) keeps what a price that young would keep.
    Walk.ForgetRests(visit == true)
  end
  -- Draw what is already known before asking the server anything. Bag contents
  -- need no auction house at all, and every path below can fail -- the auction
  -- house not being open being the ordinary one. Without this, opening the Sell
  -- tab anywhere but at an auctioneer showed an empty list and a line of text,
  -- when the answer to "what could I sell" was sitting in the player's bags.
  -- A visit with the tab not on screen (the auction house opening on another tab) counts the bags
  -- for the tab's number and composes nothing: GC.Sell.Show composes when the tab comes up.
  if visit and Walk.Parked() then
    Compose.CountBags()
  else
    Compose.Positions()
    View.render()
  end
  View.status(automatic and GC.L["Checking prices…"] or GC.L["Refreshing listings…"])
  if automatic then
    -- The repeat prices only. Owned lots change through OWNED_AUCTIONS_UPDATED /
    -- AUCTION_CANCELED events regardless, and re-querying them here cost a throttled round
    -- trip plus its wait on every 5-second tick before a single price was asked -- and was
    -- one more phase the walk could wedge in.
    Walk.Begin()
    Walk.ArmWatchdog()
    return
  end
  -- The whole tab in one message, before anything else is asked: if it goes, the listings
  -- query takes the next ready tick (the waiting_owned path below is exactly that).
  S.refresh.bulkWanted, S.refresh.bulkLanded = true, nil
  if GC.Sell.TrySendBulk() then
    S.refresh.phase = "waiting_owned"
    Walk.ArmWatchdog()
    return
  end
  local sent, waiting = Owned.Request()
  if waiting then
    S.refresh.phase = "waiting_owned"
    View.status(GC.L["Waiting for Auction House…"])
  elseif not sent then
    S.refresh.phase = "idle"
    View.status(GC.L["Auction House is not open"])
  end
  Walk.ArmWatchdog()
end
function GC.Sell.Reset()
  GC.SellJournal.Note("reset")
  Walk.Abandon()
  S.refresh.generation = S.refresh.generation + 1
  S.refresh.phase, S.refresh.queue, S.refresh.index = "idle", {}, 0
  -- The rest of what the walk accumulates goes with the quote cache. It used to outlive it: the
  -- rested-item list carried a stale "nothing listed" into a session that had not asked anything
  -- yet, the skipped count made the next pass finish with "N did not answer" about items from
  -- the previous one, and a click's pending price request survived a close it could no longer be
  -- answered by.
  --
  -- refresh.drain is the deliberate exception and must NOT be cleared here: its whole job is to
  -- consume the late terminal of a request that was in flight when this ran, which is precisely
  -- a request from before the reset (spec/sell_action_safety_spec.lua's close test, and
  -- sell_refresh_state_spec's [I1], both pin that).
  S.refresh.priority = {}
  S.refresh.awaitingPriority = nil
  S.refresh.hoverID = nil
  S.refresh.skipped = 0
  S.refresh.waitingNoted = false
  Walk.ForgetRests(true)
  for key in pairs(S.ownedAwaitingKind) do S.ownedAwaitingKind[key] = nil end
  S.ownedThisVisit = false
  -- Cached ItemLocations are a live session's own bag snapshot; the next visit's first paint
  -- rebuilds whatever it finds (cacheBagLocation), so nothing here is lost, only stopped from
  -- outliving the visit it was pinned to.
  for key in pairs(S.bagLocationCache) do S.bagLocationCache[key] = nil end
  -- Nothing is answered once the auction house has closed: every post that went out and was never
  -- answered -- the late ones and the one on the wire -- drops the price and quantity typed for it
  -- (GC.Sell._SpendPrice). A Confirm nobody pressed sent nothing, and keeps it.
  for _, late in ipairs(GC.Sell._lateAnswers) do GC.Sell._SpendPrice(late.pin) end
  if S.postingPin and S.postingPin.sent then GC.Sell._SpendPrice(S.postingPin) end
  GC.Sell._lateAnswers = {}
  GC.Sell._owedUntil = nil
  -- A new visit starts the selling list again: the dock walks all of it once more.
  for key in pairs(S.postedThisVisit) do S.postedThisVisit[key] = nil end
  for key in pairs(S.postedOut) do S.postedOut[key] = nil end
  for key in pairs(S.passedThisVisit) do S.passedThisVisit[key] = nil end
  S.queueDone, S.dockKey, S.heldPress = {}, nil, nil
  -- The wheel scrolls again until its button is pressed: left posting from another visit, it would put up
  -- the bags of a player who only means to read the list.
  S.wheelLit = nil
  -- And the GROUPS row starts at all of it (UI/Sell/Toolbar.lua).
  S.group, S.groupName = nil, nil
  -- The order the list settled on is this visit's: the next one sorts its rows again, while the
  -- tab is off screen, rather than a press of REFRESH re-sorting them under the cursor.
  S.rowPlaces = {}
  -- A duration picked for a post is for this visit, and the deposit quotes are the client's for
  -- the bags of this visit.
  for key in pairs(S.durationOverrides) do S.durationOverrides[key] = nil end
  for key in pairs(S.depositQuotes) do S.depositQuotes[key] = nil end
  -- And this visit's posts (WoW: Forever's sale pace): the next visit's owned list holds them.
  for key in pairs(S.pacePosted) do S.pacePosted[key] = nil end
  -- The CANCEL button's run (UI/Sell/Dock.lua) ends with the visit: its confirm was for the lots
  -- on screen then, and a press after reopening arms again.
  S.cancelRun, S.cancelOut = nil, nil
  -- The quotes STAY, books and all, and so does the persisted mirror. Reset's only caller is the
  -- auction house closing (UI/SniperFrame.lua), which is not the player asking to forget anything.
  -- Wiping the store defeated the whole point of keeping one: every visit re-priced every position
  -- from a dash (reported in game, "ЦІНИ 4/17" on a list of seventeen). Wiping the session's
  -- quotes did the same to the books: reopening the auction house read every one again a moment
  -- after the last pass (owner, 2026-11-02). Every quote carries its age: the walk owes a real
  -- answer to anything older than QUOTE_REWALK_AGE, and nothing older than SELL_QUOTE_ACTION_AGE
  -- backs a post (Quotes.Fresh), so nothing here can pass an old price off as a live one.
  --
  -- Seeding is armed again: Quotes.Seed runs once per session, and fills only what this session
  -- holds no quote for.
  S.quotesSeeded = false
  S.quoteExpiryGeneration = S.quoteExpiryGeneration + 1
  S.walkRepeatToken = S.walkRepeatToken + 1
  S.watchdogToken = S.watchdogToken + 1
  Post.DisarmPost()
  Post.DisarmRepost()
  Post.DisarmRemove()
  -- A window left open on this tab gives the wheel back to its list now, not at the next answer.
  if View.attached() then View.paintQueue() end
end
