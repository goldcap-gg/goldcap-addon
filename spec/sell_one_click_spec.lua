local helper = require("spec.spec_helper")

-- ClickUp 1an60e00rj6. A press of POST on a row with no fresh price only fetches one, and the post
-- takes a second press: owner, 2026-12-04, two presses in ten (GoldCapDB.sellJournal), each price
-- a check of about 0.7 s away. The tab now asks ahead of the presses: the rows under a pressed or
-- posted one, and the row under the pointer; a press while its row is being checked asks nothing
-- more; the walk does not ask again what a press has just had checked; and an answer of nothing
-- listed young enough to post on outlives closing and reopening the auction house.
describe("Sell: one press of POST", function()
  local GC, S, Walk, now, sent

  local function position(n, extra)
    local p = { itemID = n, positionKey = "item:" .. n, quoteKey = n, bagQty = 1 }
    for k, v in pairs(extra or {}) do p[k] = v end
    return p
  end

  before_each(function()
    now = 1000
    _G.time = function() return now end
    _G.C_Timer = { After = function() end }
    _G.C_AuctionHouse = {
      QueryOwnedAuctions = function() end,
      GetOwnedAuctions = function() return {} end,
    }
    GC = {
      Sell = {},
      Sniper = { IsAHOpen = function() return true end, IsBusy = function() return false end },
      SellPositions = { NormalizeOwnedLots = function() return {} end, Build = function() return {} end },
    }
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadSell(GC)
    GC.db = {}
    S, Walk = GC.SellState, GC.SellWalk
    sent = {}
    GC.SellQuotes.driver = {
      isReady = function() return true end,
      keyInfo = function() return { isCommodity = false } end,
      send = function(itemID) sent[#sent + 1] = itemID end,
      item = function() return 100 end, itemLevels = function() return nil end,
      commodity = function() return 100 end, commodityLevels = function() return nil end,
    }
    -- A pass with its own row out, so asks queue behind it rather than going at once.
    S.refresh.phase = "waiting_result"
    S.refresh.pending = { itemID = 999, kind = "item", generation = S.refresh.generation, at = now }
  end)

  after_each(function() _G.time, _G.C_Timer, _G.C_AuctionHouse = os.time, nil, nil end)

  it("asks about the three rows drawn under a pressed one, not those with a fresh price", function()
    local rows = { position(1), position(2), position(3), position(4), position(5), position(6) }
    S.positions = rows
    S.drawnPlaces = { ["item:1"] = 1, ["item:2"] = 2, ["item:3"] = 3, ["item:4"] = 4, ["item:5"] = 5, ["item:6"] = 6 }
    GC.QuoteCache.Set(S.quotes, 3, 500, now - 5) -- row 3 was checked five seconds ago
    Walk.Ahead(rows[1])
    assert.same({ 2, 4 }, S.refresh.priority)
  end)

  it("does not ask again a row of the pass that a press has had checked since", function()
    S.refresh.pending, S.refresh.phase = nil, "pricing"
    S.refresh.queue, S.refresh.index = { 7, 8 }, 0
    GC.QuoteCache.Set(S.quotes, 7, 500, now - 1)
    Walk.Advance()
    assert.same({ 8 }, sent)
  end)

  it("asks nothing more when POST is pressed while its row is being checked", function()
    local p = position(4)
    S.positions = { p }
    local label
    local row = { position = p, action = { SetLabel = function(_, text) label = text end } }
    GC.SellPost.PreparePost(row)
    assert.same({ 4 }, S.refresh.priority)
    assert.equal("Pricing…", label)
    S.pressNote = nil
    GC.SellPost.PreparePost(row)
    assert.same({ 4 }, S.refresh.priority)
    assert.equal("pricing-out", S.pressNote)
    assert.is_true(Walk.Pricing(p))
  end)

  it("says Pricing only while a press would wait: a price young enough to post on is posted on", function()
    local p = position(5)
    S.refresh.priority = { 5 }
    assert.is_true(Walk.Pricing(p))
    GC.QuoteCache.Set(S.quotes, 5, 500, now - 35) -- owed a check (over 30 s), still postable (2 min)
    assert.is_false(Walk.Pricing(p))
  end)

  it("asks one hovered row at a time, and keeps a row a press asked for", function()
    local a, b = position(1), position(2)
    Walk.Hover(a)
    assert.same({ 1 }, S.refresh.priority)
    Walk.Hover(b)
    assert.same({ 2 }, S.refresh.priority)
    Walk.RefreshFor(b, "click")
    Walk.Hover(a)
    assert.same({ 1, 2 }, S.refresh.priority)
  end)

  -- The journal: hovered 6607, pressed 7447 (priced already), came back to 6607 -- no price.
  it("keeps a hovered row's ask when the pointer crosses a row that has a price", function()
    local a, priced = position(1), position(2)
    GC.QuoteCache.Set(S.quotes, 2, 500, now - 3)
    Walk.Hover(a)
    Walk.Hover(priced)
    assert.same({ 1 }, S.refresh.priority)
  end)

  -- The journal: a press's own price waited three seconds behind three rows asked for ahead of it.
  it("puts a press and the pointer ahead of the rows asked for ahead of presses", function()
    S.positions = { position(1), position(2), position(3), position(4) }
    S.drawnPlaces = { ["item:1"] = 1, ["item:2"] = 2, ["item:3"] = 3, ["item:4"] = 4 }
    Walk.Ahead(S.positions[1])
    assert.same({ 2, 3, 4 }, S.refresh.priority)
    Walk.Hover(position(9))
    assert.same({ 9, 2, 3, 4 }, S.refresh.priority)
    Walk.RefreshFor(S.positions[4], "click")
    assert.same({ 4, 9, 2, 3 }, S.refresh.priority)
  end)

  -- The journal: hovered 9832, pressed it, and its ask waited behind later ones once the pointer
  -- moved on.
  it("lets a press take over a hovered row's ask, first in line and kept past the next hover", function()
    local a, b = position(1), position(2)
    S.positions = { a, b }
    S.refresh.priority = { 7 }
    Walk.Hover(a)
    assert.same({ 1, 7 }, S.refresh.priority)
    S.refresh.priority = { 7, 1 }
    GC.SellPost.PreparePost({ position = a, action = { SetLabel = function() end } })
    assert.equal("pricing-out", S.pressNote)
    assert.same({ 1, 7 }, S.refresh.priority)
    Walk.Hover(b)
    assert.same({ 2, 1, 7 }, S.refresh.priority)
  end)

  it("does not ask again a row whose check is on the wire", function()
    S.refresh.pending.itemID = 5
    Walk.RefreshFor(position(5), "dock")
    assert.same({}, S.refresh.priority)
  end)

  -- The watchdog stops a walk without clearing its asks: a press there must ask, not wait on nothing.
  it("asks again on a press when the walk that held its ask has stopped", function()
    local p = position(6)
    S.positions = { p }
    S.refresh.pending, S.refresh.phase, S.refresh.priority = nil, "error", { 6 }
    assert.is_false(Walk.Checking(6))
    GC.SellPost.PreparePost({ position = p, action = { SetLabel = function() end } })
    assert.same({ 6 }, sent)
  end)

  it("starts a pass of the rows whose price is due when a post lands with no walk going", function()
    local p = position(8)
    GC.SellPositions.Build = function() return { p } end -- what the tab composes: this one row
    S.refresh.pending, S.refresh.phase = nil, "done"
    GC.Sell.RefreshListings()
    assert.same({ 8 }, sent)
  end)

  -- The journal: a row waiting on its item key was sent once the key came, and the ask taken off
  -- the list was the front one, the row just hovered and pressed.
  it("takes the sent row's ask off the list, not the one a press put in front of it", function()
    local keyed = {}
    GC.SellQuotes.driver.keyInfo = function(id) if keyed[id] then return { isCommodity = false } end end
    S.refresh.pending, S.refresh.phase = nil, "pricing"
    Walk.RefreshFor(position(3), "dock")
    assert.equal(3, S.refresh.awaiting)
    keyed[4] = true
    Walk.Hover(position(4))
    keyed[3] = true
    GC.Sell.OnItemKeyInfo(3)
    assert.same({ 3 }, sent)
    assert.same({ 4 }, S.refresh.priority)
  end)

  it("keeps young answers of nothing listed when the auction house opens again, not on REFRESH", function()
    S.refresh.pending, S.refresh.phase = nil, "done"
    S.emptyAnswers[1] = { at = now - 12, answered = true }
    GC.Sell.Refresh(nil, true)
    assert.is_truthy(S.emptyAnswers[1])
    S.refresh.pending, S.refresh.phase = nil, "done"
    GC.Sell.Refresh()
    assert.is_nil(S.emptyAnswers[1])
  end)

  it("asks nothing on hover while a post is armed or on its way", function()
    S.postingRow = { postStage = "posting" }
    Walk.Hover(position(3))
    assert.same({}, S.refresh.priority)
  end)

  -- The journal (2026-12-05): a post queued behind the throttle, the check of the row below it sent
  -- in the same click, the check answered and the post never created. The client holds one
  -- message back, and the next one sent throws it away.
  it("sends no check while a post of ours waits for its answer, and asks the moment it is answered", function()
    local asked = 0
    _G.C_AuctionHouse.QueryOwnedAuctions = function() asked = asked + 1 end
    _G.C_AuctionHouse.GetAuctionInfoByID = function() return nil end -- WoW: Forever names nothing
    local rows = { position(1), position(2) }
    S.positions = rows
    S.drawnPlaces = { ["item:1"] = 1, ["item:2"] = 2 }
    S.refresh.pending, S.refresh.phase = nil, "pricing"
    S.postingRow = { postStage = "posting", position = rows[1] }
    S.postingPin = { sent = true, positionKey = "item:1", itemID = 1, quantity = 1 }
    Walk.Ahead(rows[1])
    Walk.RefreshFor(position(3), "dock")
    assert.same({}, sent)
    assert.same({ 3, 2 }, S.refresh.priority)
    GC.Sell.OnAuctionCreated(700)
    assert.is_nil(S.postingRow)
    assert.same({ 3 }, sent)
    -- One message at the post's end: the listings wait for the Tick, not behind the check.
    assert.equal(0, asked)
    assert.is_true(S.refresh.ownedWanted)
  end)

  it("sends no listings query and no bulk batch from the Tick over a post of ours", function()
    local batches = 0
    GC.SellView.isShown = function() return true end
    GC.Sniper.CurrentView = function() return "sell" end
    GC.Sniper._TrySendKeysBatchFor = function() batches = batches + 1 return true end
    S.refresh.bulkWanted = true
    S.postingRow = { postStage = "confirming" }
    GC.Sell.Tick()
    assert.equal(0, batches)
    S.postingRow = nil
    GC.Sell.Tick()
    assert.equal(1, batches)
  end)

  it("asks nothing for the player's own auctions while a post of ours waits for its answer", function()
    local asked = 0
    _G.C_AuctionHouse.QueryOwnedAuctions = function() asked = asked + 1 end
    S.postingRow = { postStage = "posting" }
    local went, waiting = GC.SellOwned.Request()
    assert.is_false(went)
    assert.is_true(waiting)
    S.refresh.ownedWanted = true
    GC.Sell.Tick()
    assert.equal(0, asked)
    S.postingRow = nil
    GC.Sell.Tick()
    assert.equal(1, asked)
  end)

  it("keeps an answer of nothing listed young enough to post on when the auction house closes", function()
    S.emptyAnswers[1] = { at = now - 9, answered = true }
    S.emptyAnswers[2] = { at = now - GC.Sell.SELL_QUOTE_ACTION_AGE - 5, answered = true }
    S.emptyAnswers[3] = { at = now - 2, answered = false }
    GC.Sell.Reset()
    assert.is_truthy(S.emptyAnswers[1])
    assert.is_nil(S.emptyAnswers[2])
    assert.is_nil(S.emptyAnswers[3])
  end)
end)
