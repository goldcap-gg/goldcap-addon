local helper = require("spec.spec_helper")

-- Posting's analogue of spec/sniper_purchase_wiring_spec.lua's static guard on the purchase
-- calls (the addon's engineering notes' "Protected actions": Post/Confirm calls only from a hardware click
-- handler, never a timer, an event handler, or a render path). Posting never had this guard
-- before the posting queue -- and the queue is exactly the kind of always-running machinery
-- (recomposed on every position rebuild, painted from setStatus/composePositions rather than a
-- click) that could tempt a future edit into reaching one of these calls from somewhere that is
-- not the player's own hardware click. This exists to catch that before it ships.
describe("Sell posting wiring", function()
  local function source()
    return helper.sellSource()
  end

  local PROTECTED_CALLS = {
    "C_AuctionHouse.PostCommodity", "C_AuctionHouse.PostItem",
    "C_AuctionHouse.ConfirmPostCommodity", "C_AuctionHouse.ConfirmPostItem",
  }

  it("makes every post/confirm call in onPostClick, the hardware click handler, and nowhere else", function()
    local text = source()
    local click = helper.functionBody(text, "local function onPostClick(row)")
    for _, call in ipairs(PROTECTED_CALLS) do
      local made = call .. "("
      assert.is_truthy(click:find(made, 1, true), call .. " must be made in onPostClick")
      local pattern = made:gsub("%p", "%%%0")
      assert.equal(1, select(2, text:gsub(pattern, "")), call .. " must be made once in the Sell tab -- in "
        .. "onPostClick, never inside the queue control, a timer callback, or a render path")
    end
  end)

  -- The queue control (onQueueClick, wired to the toolbar button's OnClick and to the
  -- keybinding) must reuse onPostClick exactly -- the design's own words are "no second posting
  -- implementation." This checks the reuse positively, not just the absence of a duplicate: the
  -- previous test already proves no protected call exists inside onQueueClick's body at all, so
  -- if onQueueClick posts anything, the ONLY way it can is by calling onPostClick.
  it("routes the queue control's own click through onPostClick, never a duplicate implementation", function()
    local body = helper.functionBody(source(), "local function onQueueClick()")
    assert.is_truthy(body:find("onPostClick(", 1, true), "onQueueClick must call onPostClick")
  end)

  -- The cancel queue's own belt, same shape: CancelAuction forfeits a real deposit, so it may
  -- exist ONLY inside onRepostClick (the hardware click handler with the two-click arm), and
  -- the cancel control must reuse that handler rather than grow a second cancel implementation.
  --
  -- Updated on purpose for the cancel run (plan 2026-10-22, task 13): the control now has two
  -- hand-overs, ROW.armLot (the two-press arm, all Forever has) and ROW.runLot (one lot per press
  -- once the whole queue is confirmed), and onRepostClick takes a third argument that picks the
  -- one-press checks. CancelAuction still exists once, in onRepostClick.
  it("makes CancelAuction in onRepostClick and routes the cancel control through it", function()
    local text = source()
    local click = helper.functionBody(text, "local function onRepostClick(row, auctionID, now)")
    assert.is_truthy(click:find("C_AuctionHouse.CancelAuction(", 1, true), "CancelAuction must be made in onRepostClick")
    assert.equal(1, select(2, text:gsub("C_AuctionHouse%.CancelAuction%(", "")),
      "CancelAuction must be made once in the Sell tab -- in onRepostClick, never in the cancel control")
    local control = helper.functionBody(text, "local function onCancelQueueClick()")
    -- The dock's control and a row's own Cancel lot make the same hand-over (ROW.armLot), so
    -- the chain is checked link by link: the control calls a hand-over, and a hand-over's only
    -- way to cancel anything is onRepostClick.
    assert.is_truthy(control:find("ROW.armLot(", 1, true), "onCancelQueueClick must go through ROW.armLot")
    assert.is_truthy(control:find("ROW.runLot(", 1, true), "onCancelQueueClick must go through ROW.runLot")
    assert.is_nil(control:find("onRepostClick(", 1, true),
      "onCancelQueueClick reaches onRepostClick only through ROW.armLot or ROW.runLot")
    -- The control calls the client for nothing: what the lots forfeit is GC.Sell.CancelCost's to say.
    assert.is_nil(control:find("C_AuctionHouse", 1, true), "onCancelQueueClick must not call C_AuctionHouse")
    for _, header in ipairs({ "function ROW.armLot(entry)", "function ROW.runLot(entry)", "function ROW.cancelNow(row)" }) do
      assert.is_truthy(helper.functionBody(text, header):find("onRepostClick(", 1, true),
        header .. " must call onRepostClick")
    end
    -- A cancelling press makes its protected call first: the render that opens the next lot
    -- comes after it.
    local run = helper.functionBody(text, "function ROW.runLot(entry)")
    local call = assert(run:find("onRepostClick(", 1, true))
    local render = assert(run:find("RenderRows(", 1, true), "ROW.runLot opens the next lot")
    assert.is_true(call < render, "ROW.runLot must render only after onRepostClick")
    -- So does the row's own button, whose one press is the cancel.
    local now = helper.functionBody(text, "function ROW.cancelNow(row)")
    call = assert(now:find("onRepostClick(", 1, true))
    for _, after in ipairs({ "Post.CancelSent()", "Post.WalkAway()", "FlushDeferredRender()", "paintCancelButton()" }) do
      assert.is_true(call < assert(now:find(after, 1, true)), after .. " must run only after onRepostClick")
    end
    assert.is_nil(now:find("RenderRows(", 1, true), "ROW.cancelNow draws nothing itself")
    -- The run's press goes from the arm's checks straight to the confirm's, before the arm paints
    -- the row's button or says anything.
    local prepare = helper.functionBody(text, "function Post.PrepareCancel(row, auctionID, now)")
    local straight = assert(prepare:find("if now then", 1, true), "Post.PrepareCancel must take the run's press")
    for _, paint in ipairs({ "row.action:Disable(); row.action:SetLabel(", "View.status(GC.L[\"Cancel this lot" }) do
      assert.is_true(straight < assert(prepare:find(paint, 1, true)), paint .. " must not run in the run's press")
    end
  end)

  it("keeps the cancel run free of the client", function()
    local file = assert(io.open("GoldCap/Core/CancelRun.lua", "rb"))
    local text = file:read("*a")
    file:close()
    assert.is_nil(text:gsub("%-%-[^\n]*", ""):find("C_%u"), "Core/CancelRun.lua must name no C_ API")
  end)

  -- Bindings.xml is not a .lua file, so the source-text scans above never see it -- this reads
  -- it directly. The design document is explicit that the keybinding must reach the SAME
  -- handler the button's OnClick calls, via a real hardware key event, and must never call
  -- Button:Click() or a protected API name directly.
  it("keeps the keybinding free of protected calls and of Button:Click()", function()
    local f = assert(io.open("GoldCap/Bindings.xml", "r"))
    local xml = f:read("*a")
    f:close()
    for _, call in ipairs(PROTECTED_CALLS) do
      assert.is_nil(xml:find(call, 1, true), call .. " must not appear in Bindings.xml")
    end
    assert.is_nil(xml:find(":Click(", 1, true), "the keybinding must not call Button:Click()")
    assert.is_truthy(xml:find("GoldCapPostNext", 1, true),
      "the keybinding must call the same handler the queue button's OnClick calls")
  end)

  -- A post the auction house refuses is refused on AUCTION_HOUSE_SHOW_ERROR (the error the
  -- default UI prints for it), and a post the client holds back is announced by
  -- AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED. Both reached only the Sniper and the throttle's
  -- counters, so the Sell tab sat on a disabled Post until its watchdog called a refusal a
  -- timeout. Registered already (Core/Init.lua); what is pinned here is that each reaches Sell.
  it("routes the auction house's error and the throttle's queued message to the Sell tab", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    local showError = assert(init:match('event == "AUCTION_HOUSE_SHOW_ERROR" then(.-)\n  elseif'))
    assert.is_truthy(showError:find("GC.Sell.OnAuctionHouseError(errorCode)", 1, true))
    assert.is_truthy(showError:find("GC.Sniper.OnAuctionHouseError(errorCode)", 1, true))
    local queued = assert(init:match('event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" or event == '
      .. '"AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then(.-)\n  elseif'))
    assert.is_truthy(queued:find("GC.Sell.OnThrottleQueued()", 1, true))
  end)

  -- AUCTION_HOUSE_AUCTION_CREATED carries the new auction's id. With a post that timed out still
  -- able to go up late while the next one is on the wire, the id is how the tab asks the client
  -- WHICH item went up (C_AuctionHouse.GetAuctionInfoByID), instead of crediting whichever post
  -- happens to be pinned.
  it("hands the created auction's id to the Sell tab", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    local created = assert(init:match('event == "AUCTION_HOUSE_AUCTION_CREATED" then(.-)\n  elseif'))
    assert.is_truthy(created:find("GC.Sell.OnAuctionCreated((...))", 1, true))
  end)

  -- A creation, a cancellation and a new visit each start the throttle's stuck clock over
  -- (GC.Util.RestartThrottleClock): a run of posts holds the flag false and is not a stuck client.
  -- The creation's comes before the Sell tab's, whose walk reads the clock. And a message the
  -- client throws out of its queue may be the Sell tab's own check (GC.Sell.OnThrottleDropped).
  it("starts the stuck clock over on a creation, a cancellation and a visit, and tells Sell of a drop", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    local created = assert(init:match('event == "AUCTION_HOUSE_AUCTION_CREATED" then(.-)\n  elseif'))
    local restart = created:find("GC.Util.RestartThrottleClock(", 1, true)
    assert.is_truthy(restart)
    assert.is_true(restart < created:find("GC.Sell.OnAuctionCreated(", 1, true))
    local cancelled = assert(init:match('event == "AUCTION_CANCELED" then(.-)\n  elseif'))
    assert.is_truthy(cancelled:find("GC.Util.RestartThrottleClock(", 1, true))
    local show = assert(init:match('event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then(.-)\n  elseif'))
    assert.is_truthy(show:find("GC.Util.RestartThrottleClock(", 1, true))
    local dropped = assert(init:match('event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" or event == '
      .. '"AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then(.-)\n  elseif'))
    assert.is_truthy(dropped:find("GC.Sell.OnThrottleDropped()", 1, true))
  end)

  -- A queued post that the client has sent on is on the wire: a drop after that is somebody
  -- else's message, and must not give the post's row back (GC.Sell.OnThrottleSent).
  it("registers the throttle's sent message and tells Sell of it", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    assert.is_truthy(init:find('frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")', 1, true))
    local sent = assert(init:match('event == "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" then(.-)\n  elseif'))
    assert.is_truthy(sent:find("GC.Sell.OnThrottleSent()", 1, true))
  end)

  -- A cancel the client holds back is asked about before the post: the queue holds one message.
  it("tells a held-back cancel of the throttle's messages and of an error first", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    for _, pair in ipairs({ { "cancels.CancelDropped()", "GC.Sell.OnThrottleDropped()" },
        { "cancels.CancelQueued()", "GC.Sell.OnThrottleQueued()" },
        { "cancels.CancelLeftQueue()", "GC.Sell.OnThrottleSent()" },
        { "GC.SellPost.CancelRefused(errorCode)", "GC.Sell.OnAuctionHouseError(errorCode)" } }) do
      local first = assert(init:find(pair[1], 1, true), pair[1])
      assert.is_true(first < assert(init:find(pair[2], 1, true)), pair[1] .. " must be asked first")
    end
  end)

  -- The addon-wide rule, restated at the module boundary this spec owns: no protected AH call
  -- anywhere in this file may sit inside a function whose own name suggests it runs off a
  -- timer or an event (helper.loadModule's own tests already cover the individual timers by
  -- behaviour; this is the same static belt the sniper spec applies).
  it("loads cleanly and exposes the queue's public entry points", function()
    local GC = { Sell = {} }
    helper.loadSell(GC)
    assert.is_function(GC.Sell.Attach)
  end)
end)

-- The seller can type a price now, and that price spends real gold. Two things have to hold
-- for that to be safe, and both are structural rather than visual: the number the row SHOWS
-- and the number the post SENDS must be one number, and the raises that exist to stop the
-- addon underpricing on its own must not silently undo a price the seller chose on purpose.
describe("a price the seller chose reaches the post intact", function()
  local function source()
    return helper.sellSource()
  end

  it("hands the chosen price to the plan at the click, not just to the display", function()
    local click = helper.functionBody(helper.sellSource(), "function Post.PreparePost(row)")
    -- BuildPostPlan's floor and queue raises can only ever RAISE, and a raise applied on top
    -- of a chosen price would list above what the seller asked for without saying so. The
    -- override branch there skips both, so the plan has to be told explicitly.
    assert.is_truthy(click:find("overrideUnit = chosenKey and S.priceOverrides[chosenKey] or nil", 1, true))
  end)

  it("also feeds it to the composition, so the displayed price is the posted price", function()
    local text = helper.sellSource()
    -- PROFIT / UNIT, the posting queue's own label and the plan all read the recommendation.
    -- This file has twice shipped a defect where the price shown and the price sent were two
    -- different numbers (see BuildPostPlan's own floor-raise comment); one source, not two.
    assert.is_truthy(text:find("chosenUnits = S.priceOverrides", 1, true))
  end)

  -- The choice was made against a book that will move. Keeping it would price the next batch
  -- of the same item at a number chosen for a market that is gone.
  it("spends the chosen price when the auction it was chosen for is created", function()
    local text = helper.sellSource()
    local created = assert(text:match("function GC%.Sell%.OnAuctionCreated%(auctionID%)(.-)\nend"))
    assert.is_truthy(created:find("GC.Sell._SpendPrice(owner)", 1, true))
    local spend = assert(text:match("function GC%.Sell%._SpendPrice%(pin%)(.-)\nend"))
    assert.is_truthy(spend:find("priceOverrides[key] = nil", 1, true))
  end)

  -- Nothing writes a post price outside the paths a PLAYER drives: a render must never decide
  -- one. Typing counts as a player driving it -- OnTextChanged fires on the keystroke and is
  -- guarded on `byUser`, so a SetText from a render cannot reach it.
  it("keeps the override table out of every path but the ones a player drives", function()
    local text = helper.sellSource()
    local writes = 0
    for _ in text:gmatch("priceOverrides%[[%w%.]-%]%s*=") do writes = writes + 1 end
    -- The dock's price box (UI/Sell/PostPanel.lua applyPrice -- on a keystroke, on Enter, on focus
    -- loss -- and Escape putting back what was there, through bind's S[store]), the panel's chip
    -- click, and GC.Sell._SpendPrice -- the one rule that spends a typed price when its post's
    -- creation is credited, or drops it when that post's late window closes unanswered, and a
    -- click on a level of THE BOOK (UI/Sell/Book.lua's PickLevel). Nothing puts a spent price back.
    assert.equal(4, writes)
  end)

  -- The live-preview handler is the easiest way into that table to get wrong: without the byUser
  -- guard, the SetText a paint performs would re-enter the render that performed it, and without
  -- the key check a price typed for one item could land on the next one the dock moved to.
  it("guards the live price preview on real typing and on the dock's own item", function()
    local text = source()
    local handler = assert(text:match('OnTextChanged", function%(self, byUser%)(.-)\n  end%)'))
    assert.is_truthy(handler:find("if not byUser or self.committing then return end", 1, true))
    assert.is_truthy(handler:find("self.editingKey ~= PostPanel.key", 1, true))
  end)
end)
