local helper = require("spec.spec_helper")

-- The DEALS key (Bindings.xml's GOLDCAP_SNIPER_STEP) and the mouse wheel over the buy window: one
-- press is one step of the purchase the mouse makes, and never anything the mouse could not do. A
-- key reaches a button no click can land on (dark, or on a window on its way out), so the gate is
-- the button's own state. With no buy window up, the key opens the top deal the player can see,
-- through the row's own click path, and that press does nothing more.
describe("Sniper step key", function()
  local function set(fn, wanted, value)
    for i = 1, math.huge do
      local name = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then debug.setupvalue(fn, i, value); return end
    end
    error("missing upvalue " .. wanted)
  end

  local GC, pressed, opened, tips, scrolledTo
  local savedTooltip = _G.GameTooltip

  local function load()
    pressed, opened, tips, scrolledTo = 0, {}, {}, nil
    _G.GameTooltip = { Hide = function() tips[#tips + 1] = "hide" end }
    _G.GetTime = function() return 100 end
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return true end,
      MakeItemKey = function(itemID) return { itemID = itemID } end,
    }
    GC = {
      Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 }, tier = { WATCH = { 1, 1, 1 } },
        color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 },
          fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 } } },
      AutoScan = { New = function() return { Input = function() end, State = function() return "OFF" end,
        PauseReasons = function() return {} end, Tick = function() end } end },
      Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end },
      Scanner = { New = function() return {} end },
      Sell = { Refresh = function() end, Reset = function() end, Hide = function() end, Show = function() end },
      SniperDecision = { Evaluate = function() return {} end, MarketFromValue = function() return {} end,
        ReasonText = function(t) return tostring(t) end },
      FullScan = {},
      WatchSet = { Observe = function() end, Select = function() return {} end },
      SettingsUI = { IsShown = function() return false end },
      Print = function() end,
      db = { settings = { sniper = { sound = false, wheelStep = false } } },
    }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("Core/Caps.lua", GC)
    helper.loadModule("Core/BuyOverLimit.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)
    -- The board's render is the real window's; these rows are drawn by hand.
    set(GC.Sniper.MovePick, "refreshRows", function() end)
    -- The two things a step may reach: the buy window's own click handler, and the row's.
    set(GC.Sniper._PressPrimary, "onDialogPrimaryClick", function() pressed = pressed + 1 end)
    set(GC.Sniper.StepKey, "onBuyClick", function(row) opened[#opened + 1] = row end)
  end

  -- The window, shown, with the board's ScrollFrame over UI coordinates 100 to 500 (bottom-up).
  local function window(shown)
    local f = { shown = shown ~= false, scroll = { offset = 0,
      GetTop = function() return 500 end, GetBottom = function() return 100 end,
      GetHeight = function() return 400 end, GetVerticalScrollRange = function() return 1000 end } }
    function f.scroll:GetVerticalScroll() return self.offset end
    function f.scroll:SetVerticalScroll(v) self.offset = v; scrolledTo = v end
    function f:IsVisible() return self.shown end
    set(GC.Sniper.StepKey, "frame", f)
    -- The scroll child's top edge: the rows hang from it (row tops below are on the same axis).
    set(GC.Sniper._ScrollToRow, "content", { GetTop = function() return 500 end })
    return f
  end

  -- The buy window, up, its main button shown and enabled unless told otherwise.
  local function buyWindow(opts)
    opts = opts or {}
    local btn = { shown = opts.buttonShown ~= false, enabled = opts.enabled ~= false }
    function btn:IsVisible() return self.shown end
    function btn:IsEnabled() return self.enabled end
    local d = { shown = opts.shown ~= false, primaryBtn = btn, row = opts.row, deal = opts.row and opts.row.deal,
      slider = { Leaving = function() return opts.leaving == true end } }
    function d:IsVisible() return self.shown end
    function d.close() d.shown = false end
    set(GC.Sniper.StepKey, "dialog", d)
    return d
  end

  -- A pooled board row whose middle sits at `top - 16`; its Check/Buy button shown and enabled
  -- unless told otherwise.
  local function row(deal, top, opts)
    opts = opts or {}
    local buy = { shown = opts.buyShown ~= false, enabled = opts.enabled ~= false }
    function buy:IsShown() return self.shown end
    function buy:IsEnabled() return self.enabled end
    local function texture()
      local t = { shown = false }
      function t:Show() self.shown = true end
      function t:Hide() self.shown = false end
      return t
    end
    local r = { deal = deal, buy = buy, top = top, highlight = texture(), ring = texture() }
    function r.drawTooltip(self) tips[#tips + 1] = self.deal.itemID end
    function r:IsShown() return true end
    function r:IsVisible() return true end
    function r:GetTop() return self.top end
    function r:GetBottom() return self.top - 32 end
    return r
  end

  local function board(list, view, ahOpen)
    set(GC.Sniper._StepTarget, "rows", list)
    set(GC.Sniper._StepTarget, "view", view or "deals")
    set(GC.Sniper._StepTarget, "ahOpen", ahOpen ~= false)
  end

  local function hover(r) set(GC.Sniper._PointerRow, "hoveredRow", r) end

  before_each(load)

  after_each(function()
    _G.GetTime, _G.C_Timer, _G.C_AuctionHouse, _G.GameTooltip = nil, nil, nil, savedTooltip
    _G.GetCursorPosition = nil
  end)

  it("presses the buy window's main button once per press, and opens nothing", function()
    window()
    buyWindow()
    board({ row({ itemID = 1 }, 480) })
    assert.equal("primary", GC.Sniper.StepKey())
    assert.equal(1, pressed)
    assert.same({}, opened)
  end)

  it("does nothing on a dark button, a hidden button or a window on its way out", function()
    window()
    board({ row({ itemID = 1 }, 480) })
    for _, opts in ipairs({ { enabled = false }, { buttonShown = false }, { leaving = true } }) do
      buyWindow(opts)
      assert.is_nil(GC.Sniper.StepKey())
    end
    assert.equal(0, pressed)
    assert.same({}, opened) -- a buy window up, even a dark one, is the press's: no other deal opens
  end)

  it("opens the top deal the player can see when no buy window is up", function()
    window()
    set(GC.Sniper.StepKey, "dialog", nil)
    local header = row({ itemID = 1, kind = "header" }, 520)
    local above = row({ itemID = 2 }, 560) -- scrolled up out of the board
    local dark = row({ itemID = 3 }, 480, { enabled = false })
    local top = row({ itemID = 4 }, 440)
    local next = row({ itemID = 5 }, 400)
    board({ above, header, dark, top, next })
    assert.equal("open", GC.Sniper.StepKey())
    assert.same({ top }, opened)
    assert.equal(0, pressed)
  end)

  it("opens one again once the buy window has gone", function()
    window()
    local d = buyWindow()
    d.shown = false
    local top = row({ itemID = 4 }, 440)
    board({ top })
    assert.equal("open", GC.Sniper.StepKey())
    assert.same({ top }, opened)
  end)

  it("does nothing with the window hidden, the auction house shut or another tab up", function()
    set(GC.Sniper.StepKey, "dialog", nil)
    local top = row({ itemID = 4 }, 440)
    window(false)
    board({ top })
    assert.is_nil(GC.Sniper.StepKey())
    window()
    board({ top }, "deals", false)
    assert.is_nil(GC.Sniper.StepKey())
    board({ top }, "sell")
    assert.is_nil(GC.Sniper.StepKey())
    assert.same({}, opened)
  end)

  -- WoW: Forever, 2026-11-28: a wheel bound to the key opened the top deal and bid on it 22 ms later.
  it("waits until the button has shown what it says for half a second", function()
    window()
    local d = buyWindow()
    board({ row({ itemID = 1 }, 480) })
    d.primarySince = 99.7 -- GetTime() is 100
    assert.is_nil(GC.Sniper.StepKey())
    assert.equal(0, pressed)
    assert.same({}, opened)
    d.primarySince = 99.5
    assert.equal("primary", GC.Sniper.StepKey())
    assert.equal(1, pressed)
  end)

  it("lets the mouse wheel press the main button only when the player turned it on", function()
    window()
    buyWindow()
    assert.is_nil(GC.Sniper.WheelStep())
    assert.equal(0, pressed)
    GC.db.settings.sniper.wheelStep = true
    assert.equal("primary", GC.Sniper.WheelStep())
    assert.equal(1, pressed)
    buyWindow({ enabled = false })
    assert.is_nil(GC.Sniper.WheelStep())
    assert.equal(1, pressed)
  end)

  -- 0.42.0: a buy past the player's own limits ("Buy anyway", Core/BuyOverLimit.lua) is the
  -- mouse's alone: neither the key nor the wheel presses it, at Buy anyway or at its Confirm. At
  -- Buy anyway the key closes the window instead of going dead (GC.Sniper._DeadEnd); at Confirm a
  -- purchase is open on the server and the key leaves it alone.
  it("never presses a buy past the player's limits, by key or by wheel", function()
    window()
    GC.db.settings.sniper.wheelStep = true
    local over = GC.BuyOverLimit.Mark({ entryTotal = 13400 },
      { quantity = 6, under = 5, levels = { { unitPrice = 2100, quantity = 1 }, { unitPrice = 2500, quantity = 9 } } })
    local r = { deal = { itemID = 1 }, purchaseStage = "ready", decisionSnapshot = over }
    local d = buyWindow({ row = r })
    assert.is_nil(GC.Sniper.WheelStep())
    assert.equal("close", GC.Sniper.StepKey())
    assert.is_false(d.shown)
    buyWindow({ row = r })
    r.purchaseStage, r.decisionSnapshot, r.quoteSnapshot = "confirm", {}, { decision = over }
    assert.is_nil(GC.Sniper.StepKey())
    assert.is_nil(GC.Sniper.WheelStep())
    assert.equal(0, pressed)
    r.quoteSnapshot = nil
    assert.equal("primary", GC.Sniper.StepKey())
    assert.equal(1, pressed)
  end)

  -- A number typed into the amount commits on the press that leaves the box: a key's press keeps
  -- it to the limits (GC.Sniper._CommitQty reads `byKey`), and the mark goes with the press.
  it("marks the commit its press makes as the key's", function()
    window()
    local d = buyWindow({ row = { deal = { itemID = 1 }, purchaseStage = "ready" } })
    local seen
    set(GC.Sniper._PressPrimary, "onDialogPrimaryClick", function() seen = d.byKey end)
    assert.equal("primary", GC.Sniper.StepKey())
    assert.is_true(seen)
    assert.is_nil(d.byKey)
  end)

  -- The keys that choose the deal (2026-11-29, owner: go through the deals with the keys, see what
  -- each item is, hide what does not fit, buy what does).
  describe("the pick", function()
    local a, b, c
    before_each(function()
      window()
      set(GC.Sniper.StepKey, "dialog", nil)
      hover(nil)
      a, b, c = row({ itemID = 1 }, 480), row({ itemID = 2 }, 440), row({ itemID = 3 }, 400)
      board({ row({ itemID = 9, kind = "header" }, 520), a, b, c })
    end)

    it("moves down and up the deals, skipping headers, framed and with the item's tooltip", function()
      assert.equal(a, GC.Sniper.MovePick(1))
      assert.is_true(a.highlight.shown and a.ring.shown)
      assert.equal(1, tips[#tips])
      assert.equal(b, GC.Sniper.MovePick(1))
      assert.is_false(a.highlight.shown or a.ring.shown)
      assert.is_true(b.highlight.shown and b.ring.shown)
      assert.equal(2, tips[#tips])
      assert.equal(c, GC.Sniper.MovePick(1))
      assert.equal(c, GC.Sniper.MovePick(1)) -- the last deal stays the last
      assert.equal(b, GC.Sniper.MovePick(-1))
    end)

    it("starts from the bottom going up, and from the row under the cursor", function()
      assert.equal(c, GC.Sniper.MovePick(-1))
      GC.Sniper.ClearPick()
      hover(a)
      assert.equal(b, GC.Sniper.MovePick(1))
    end)

    it("scrolls a deal below the board into view", function()
      local low = row({ itemID = 4 }, 60) -- under the board's bottom edge (100)
      board({ a, b, c, low })
      GC.Sniper._pick = { itemID = 3, slot = 3 }
      GC.Sniper.MovePick(1)
      -- 440 down from the child's top and 32 tall, against 400 of board: scrolled by 72.
      assert.equal(72, scrolledTo)
    end)

    it("opens the picked deal with the DEALS key, not the top one", function()
      GC.Sniper.MovePick(1)
      GC.Sniper.MovePick(1)
      assert.equal("open", GC.Sniper.StepKey())
      assert.same({ b }, opened)
    end)

    it("opens nothing when the picked deal cannot be bought", function()
      local dark = row({ itemID = 5 }, 360, { enabled = false })
      board({ a, dark })
      GC.Sniper._pick = { itemID = 5, slot = 2 }
      assert.is_nil(GC.Sniper.StepKey())
      assert.same({}, opened)
    end)

    -- The cursor rests on a row and the keys move on from it: F opens the framed deal, whose
    -- tooltip is up, not the row the cursor happens to be resting on.
    it("opens the picked deal, not the row the cursor rests on", function()
      hover(a)
      assert.equal(b, GC.Sniper.MovePick(1))
      assert.is_false(a.highlight.shown) -- the keys took the board from the cursor
      GC.Sniper.StepKey()
      assert.same({ b }, opened)
    end)

    it("opens the row under the cursor once the cursor has taken the board back", function()
      GC.Sniper.MovePick(1)
      GC.Sniper.ClearPick() -- what a row's OnEnter does
      hover(c)
      GC.Sniper.StepKey()
      assert.same({ c }, opened)
    end)

    -- The board scrolled by the keys slides rows under a cursor at rest, and the client tells
    -- those rows the cursor entered and left them.
    it("keeps the pick while the cursor has not moved since the last key press", function()
      local x, y = 300, 200
      _G.GetCursorPosition = function() return x, y end
      GC.Sniper.MovePick(1)
      assert.is_true(GC.Sniper._PickHoldsCursor())
      x = 301
      assert.is_false(GC.Sniper._PickHoldsCursor())
      _G.GetCursorPosition = nil
      assert.is_false(GC.Sniper._PickHoldsCursor())
    end)

    it("draws the pick on the deal that moves up into its place once its own has left", function()
      GC.Sniper.MovePick(1)
      GC.Sniper.MovePick(1) -- on b, the second deal
      -- b is bought: the render puts c where b was.
      c.top = 440
      board({ a, c })
      GC.Sniper._PaintPick(false)
      assert.is_true(c.highlight.shown)
      assert.equal(3, tips[#tips])
      assert.same({ key = 3, slot = 2 }, GC.Sniper._pick)
    end)

    it("does not draw the same tooltip again on every render", function()
      GC.Sniper.MovePick(1)
      local n = #tips
      GC.Sniper._PaintPick(false)
      GC.Sniper._PaintPick(false)
      assert.equal(n, #tips)
    end)

    it("skips the open deal: the buy window closes and the pick moves on", function()
      local d = buyWindow({ row = b })
      assert.equal(c, GC.Sniper.MovePick(1))
      assert.is_false(d.shown)
    end)

    it("leaves a buy window with a purchase in it alone", function()
      b.purchaseStage = "confirm"
      local d = buyWindow({ row = b })
      assert.is_nil(GC.Sniper.MovePick(1))
      assert.is_nil(GC.Sniper.HideKey())
      assert.is_true(d.shown)
    end)

    -- The window has given up waiting on its purchase: an auction house error over an item's bid
    -- (Discord #bug-reports, 2026-11-30: "The item was not found." and the Hide key did nothing).
    -- The keys do what Cancel does, as the mouse could.
    local function givenUp(stage, commodity)
      b.purchaseStage, b.purchaseToken = stage, 7
      b.purchaseDeal = commodity and { itemID = 2, isCommodity = true } or { itemID = 2, auctionID = 55 }
      local d = buyWindow({ row = b })
      d.cancelBtn = { enabled = true }
      function d.cancelBtn:IsEnabled() return self.enabled end
      d.status = { SetText = function(self, text) self.text = text end, SetTextColor = function() end }
      local f = window()
      f.status = { SetText = function() end }
      GC.Sniper.OnAuctionHouseError(10)
      return d
    end

    it("leaves the buy window once an error has stopped its bid, as Cancel does", function()
      local d = givenUp("buying")
      assert.is_truthy(d.status.text)
      assert.equal(c, GC.Sniper.MovePick(1))
      assert.is_false(d.shown)
    end)

    it("hides the deal of a buy window an error has stopped", function()
      local hidden = {}
      GC.Sniper._ToggleHidden = function(itemID) hidden[#hidden + 1] = itemID; return true end
      local d = givenUp("buying")
      assert.equal(2, GC.Sniper.HideKey())
      assert.same({ 2 }, hidden)
      assert.is_false(d.shown)
    end)

    it("still leaves a bid alone with Cancel dark, or once the row has moved on to another attempt", function()
      local d = givenUp("buying")
      d.cancelBtn.enabled = false
      assert.is_nil(GC.Sniper.HideKey())
      assert.is_true(d.shown)
      d.cancelBtn.enabled = true
      b.purchaseToken = 8
      assert.is_nil(GC.Sniper.MovePick(1))
      assert.is_true(d.shown)
    end)

    it("marks nothing over a commodity purchase the server is still answering", function()
      local d = givenUp("confirm", true)
      assert.is_nil(GC.Sniper.HideKey())
      assert.is_true(d.shown)
    end)

    -- Discord 2026-12-11: a player buying by key without looking at the screen kept pressing on a
    -- deal that was gone. A window with nothing left for the key to press closes on its press, and
    -- the press after opens the next deal (GC.Sniper._DeadEnd, GC.Sniper._LeaveDeadEnd).
    describe("on a window with nothing left to press", function()
      it("closes a Gone window, and the next press opens the deal now at the top", function()
        local d = buyWindow({ enabled = false })
        d.primaryWord = "Gone"
        GC.Sniper._MarkDeadEnd(nil)
        assert.equal("close", GC.Sniper.StepKey())
        assert.is_false(d.shown)
        assert.equal(0, pressed)
        assert.equal("open", GC.Sniper.StepKey())
        assert.same({ a }, opened)
      end)

      it("closes a Check the market said no to, and opens the next deal, never that one again", function()
        b.purchaseStage, b.decisionSnapshot = "check", { status = "AVOID" }
        local d = buyWindow({ row = b })
        d.primaryWord = "Check"
        GC.Sniper._MarkDeadEnd(b)
        assert.equal("close", GC.Sniper.StepKey())
        assert.is_false(d.shown)
        assert.equal(0, pressed)
        assert.equal("open", GC.Sniper.StepKey())
        assert.same({ c }, opened) -- b is still on the board, and the pick has gone past it
      end)

      it("closes a window an error has stopped, and opens the next deal", function()
        local d = givenUp("buying")
        assert.equal("close", GC.Sniper.StepKey())
        assert.is_false(d.shown)
        assert.equal("open", GC.Sniper.StepKey())
        assert.same({ c }, opened)
      end)

      it("lets the mark go once the window shows another answer", function()
        b.purchaseStage, b.decisionSnapshot = "check", { status = "AVOID" }
        local d = buyWindow({ row = b })
        d.primaryWord = "Check"
        GC.Sniper._MarkDeadEnd(b)
        b.decisionSnapshot = { status = "WATCH" } -- an error's "Check again": a new question
        assert.equal("primary", GC.Sniper.StepKey())
        b.decisionSnapshot = d.deadEnd.snap
        d.primaryWord = "Buy" -- a new Check armed the buy
        assert.equal("primary", GC.Sniper.StepKey())
        d.primaryWord = "Check"
        b.purchaseStage = "requerying"
        assert.equal("primary", GC.Sniper.StepKey())
        assert.equal(3, pressed)
        assert.is_true(d.shown)
      end)

      -- The row under a resting cursor keeps its deal through every render (refreshRows skips it),
      -- so the press after the close would open the gone deal again from it.
      it("takes the board from a cursor resting on the gone deal's row", function()
        local function hovered()
          for i = 1, math.huge do
            local name, value = debug.getupvalue(GC.Sniper.StepKey, i)
            if not name then return nil end
            if name == "hoveredRow" then return value end
          end
        end
        hover(a)
        -- The board's render as the real one does it: every row but the one under the cursor takes
        -- the deal now in its place, the gone item having left the board.
        set(GC.Sniper.MovePick, "refreshRows", function()
          if hovered() ~= a and a.deal.itemID == 1 then a.deal = { itemID = 4 } end
        end)
        local d = buyWindow({ enabled = false })
        d.primaryWord = "Gone"
        GC.Sniper._MarkDeadEnd(nil)
        assert.equal("close", GC.Sniper.StepKey())
        assert.equal("open", GC.Sniper.StepKey())
        assert.equal(4, opened[1].deal.itemID)
      end)

      it("closes only on an answer the next Check would give again", function()
        assert.is_true(GC.Sniper._AnswerStands({ reasons = { "price_rose" } }))
        assert.is_true(GC.Sniper._AnswerStands({ reasons = { "capital_limit" } }))
        assert.is_true(GC.Sniper._AnswerStands({ reasons = { "buy_cap" } }))
        for _, notYet in ipairs({ "market_unread", "live_verification_required", "deposit_missing",
            "book_missing", "requote_broke_safety" }) do
          assert.is_false(GC.Sniper._AnswerStands({ reasons = { notYet, "price_rose" } }))
        end
        assert.is_false(GC.Sniper._AnswerStands({ reasons = {} }))
      end)

      it("waits half a second from the button's word, as a press would", function()
        local d = buyWindow({ enabled = false })
        d.primaryWord, d.primarySince = "Gone", 99.8 -- GetTime() is 100
        GC.Sniper._MarkDeadEnd(nil)
        assert.is_nil(GC.Sniper.StepKey())
        assert.is_true(d.shown)
        d.primarySince = 99.5
        assert.equal("close", GC.Sniper.StepKey())
      end)

      it("never closes a commodity purchase the server is still answering", function()
        local d = givenUp("confirm", true)
        d.primaryBtn.enabled = false
        assert.is_nil(GC.Sniper.StepKey())
        assert.is_true(d.shown)
      end)

      it("leaves the mouse wheel as it was", function()
        GC.db.settings.sniper.wheelStep = true
        local d = buyWindow({ enabled = false })
        d.primaryWord = "Gone"
        GC.Sniper._MarkDeadEnd(nil)
        assert.is_nil(GC.Sniper.WheelStep())
        assert.is_true(d.shown)
      end)
    end)

    it("hides the picked deal and keeps the pick in its place", function()
      local hidden = {}
      GC.Sniper._ToggleHidden = function(itemID) hidden[#hidden + 1] = itemID; return true end
      GC.Sniper.MovePick(1)
      GC.Sniper.MovePick(1)
      assert.equal(2, GC.Sniper.HideKey())
      assert.same({ 2 }, hidden)
      assert.same({ key = 2, slot = 2 }, GC.Sniper._pick)
    end)

    it("hides the buy window's deal and closes the window", function()
      local hidden = {}
      GC.Sniper._ToggleHidden = function(itemID) hidden[#hidden + 1] = itemID; return true end
      local d = buyWindow({ row = c })
      assert.equal(3, GC.Sniper.HideKey())
      assert.same({ 3 }, hidden)
      assert.is_false(d.shown)
    end)

    it("never shows a hidden item again", function()
      local hidden = {}
      GC.Sniper._ToggleHidden = function(itemID) hidden[#hidden + 1] = itemID; return true end
      GC.db.settings.sniper.hiddenItems = { [1] = true }
      GC.Sniper.MovePick(1)
      assert.is_nil(GC.Sniper.HideKey())
      assert.same({}, hidden)
    end)

    it("goes with its frame and tooltip when cleared, and does nothing on another tab", function()
      GC.Sniper.MovePick(1)
      GC.Sniper.ClearPick()
      assert.is_false(a.highlight.shown)
      assert.equal("hide", tips[#tips])
      assert.is_nil(GC.Sniper._pick)
      board({ a, b, c }, "sell")
      assert.is_nil(GC.Sniper.MovePick(1))
      assert.is_nil(GC.Sniper.HideKey())
    end)
  end)

  it("shows the key on the main button, but not on a buy past the player's limits", function()
    helper.loadModule("Core/BuyOverLimit.lua", GC)
    _G.GetBindingKey = function() return "F" end
    _G.GetBindingText = function(key) return key end
    local r = row({ itemID = 4 }, 480)
    local d = buyWindow({ row = r })
    local hint = { shown = false }
    function hint:Show() self.shown = true end
    function hint:Hide() self.shown = false end
    function hint:SetText(text) self.text = text end
    function hint:SetTextColor() end
    d.primaryBtn.keyHint = hint
    r.decisionSnapshot = { quantity = 5 }
    GC.Sniper._PaintKeyHint()
    assert.is_true(hint.shown)
    assert.equal("F", hint.text)
    r.decisionSnapshot = { quantity = 9, over = { units = 4 } }
    GC.Sniper._PaintKeyHint()
    assert.is_false(hint.shown)
    _G.GetBindingKey, _G.GetBindingText = nil, nil
  end)

  it("hands the panel the board's buy while the check runs, never over a refusal the board kept", function()
    local deal = { qty = 60, unitPrice = 320, capTotal = 19200, estProfit = 60, refUnit = 321, ceiling = 320 }
    local kept = { buyable = true }
    assert.same({ quantity = 60, entryTotal = 19200, refUnit = 321, stressProfit = 60, ceiling = 320 },
      GC.Sniper._BoardBuy(deal, kept))
    assert.is_nil(GC.Sniper._BoardBuy(deal))                              -- a row the board shows as Check
    assert.is_nil(GC.Sniper._BoardBuy(deal, { buyable = false }))
    assert.equal(640, GC.Sniper._BoardBuy({ qty = 2, unitPrice = 320, estProfit = 1 }, kept).entryTotal)
    assert.is_nil(GC.Sniper._BoardBuy({ qty = 2, unitPrice = 320 }, kept))                -- no profit to show
    assert.is_nil(GC.Sniper._BoardBuy({ qty = 2, unitPrice = 320, estProfit = -5 }, kept))
    assert.is_nil(GC.Sniper._BoardBuy({ kind = "header" }, kept))
  end)

  it("labels the key in the player's language", function()
    GC.L = setmetatable({}, { __index = function(_, k) return "xx " .. k end })
    GC.Sniper.RefreshBindingName()
    assert.equal("xx DEALS: next step", _G.BINDING_NAME_GOLDCAP_SNIPER_STEP)
    assert.equal("xx DEALS: next deal", _G.BINDING_NAME_GOLDCAP_DEALS_NEXT)
    assert.equal("xx DEALS: previous deal", _G.BINDING_NAME_GOLDCAP_DEALS_PREV)
    assert.equal("xx DEALS: hide deal", _G.BINDING_NAME_GOLDCAP_DEALS_HIDE)
    _G.BINDING_NAME_GOLDCAP_SNIPER_STEP, _G.BINDING_NAME_GOLDCAP_DEALS_NEXT = nil, nil
    _G.BINDING_NAME_GOLDCAP_DEALS_PREV, _G.BINDING_NAME_GOLDCAP_DEALS_HIDE = nil, nil
  end)
end)
