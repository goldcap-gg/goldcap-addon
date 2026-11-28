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

  local GC, pressed, opened

  local function load()
    pressed, opened = 0, {}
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
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("Core/Caps.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)
    -- The two things a step may reach: the buy window's own click handler, and the row's.
    set(GC.Sniper._PressPrimary, "onDialogPrimaryClick", function() pressed = pressed + 1 end)
    set(GC.Sniper.StepKey, "onBuyClick", function(row) opened[#opened + 1] = row end)
  end

  -- The window, shown, with the board's ScrollFrame over UI coordinates 100 to 500 (bottom-up).
  local function window(shown)
    local f = { shown = shown ~= false, scroll = { GetTop = function() return 500 end,
      GetBottom = function() return 100 end } }
    function f:IsVisible() return self.shown end
    set(GC.Sniper.StepKey, "frame", f)
    return f
  end

  -- The buy window, up, its main button shown and enabled unless told otherwise.
  local function buyWindow(opts)
    opts = opts or {}
    local btn = { shown = opts.buttonShown ~= false, enabled = opts.enabled ~= false }
    function btn:IsVisible() return self.shown end
    function btn:IsEnabled() return self.enabled end
    local d = { shown = opts.shown ~= false, primaryBtn = btn,
      slider = { Leaving = function() return opts.leaving == true end } }
    function d:IsVisible() return self.shown end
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
    local r = { deal = deal, buy = buy, top = top }
    function r:IsShown() return true end
    function r:IsVisible() return true end
    function r:GetTop() return self.top end
    function r:GetBottom() return self.top - 32 end
    return r
  end

  local function board(list, view, ahOpen)
    set(GC.Sniper.StepKey, "rows", list)
    set(GC.Sniper.StepKey, "view", view or "deals")
    set(GC.Sniper.StepKey, "ahOpen", ahOpen ~= false)
  end

  before_each(load)

  after_each(function()
    _G.GetTime, _G.C_Timer, _G.C_AuctionHouse = nil, nil, nil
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

  it("labels the key in the player's language", function()
    GC.L = setmetatable({}, { __index = function(_, k) return "xx " .. k end })
    GC.Sniper.RefreshBindingName()
    assert.equal("xx DEALS: next step", _G.BINDING_NAME_GOLDCAP_SNIPER_STEP)
    _G.BINDING_NAME_GOLDCAP_SNIPER_STEP = nil
  end)
end)
