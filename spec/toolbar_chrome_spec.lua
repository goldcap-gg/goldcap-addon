local helper = require("spec.spec_helper")

-- Fix round (C1/I1 on the toolbar rework): `status` is a shared cross-view channel --
-- UI/Sell/Dock.lua's setStatus routes ~40 user-facing messages through it -- and must survive
-- setView's Deals-only chrome toggle, while `sessionText` must never be left showing a stale
-- or zero-buy figure. Self-contained per house style; reaches setView/refreshSessionText the
-- same debug.getupvalue way spec/auto_verify_spec.lua and spec/sniper_pin_feedback_spec.lua
-- already do (see their own comments on the seam: every closure in the SniperFrame.lua chunk
-- shares the same upvalue cell for a given module-local, so setting one through any function
-- that reaches it sets it for all of them).
describe("Toolbar chrome: shared status channel + honest session block", function()
  local function upvalue(fn, wanted)
    for i = 1, math.huge do
      local name, value = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then return value end
    end
    error("missing upvalue " .. wanted)
  end

  local function set(fn, wanted, value)
    for i = 1, math.huge do
      local name = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then debug.setupvalue(fn, i, value); return end
    end
    error("missing upvalue " .. wanted)
  end

  local function widget()
    local w = { shown = false }
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:SetActive(active) self.active = active end
    function w:SetText(text) self.text = text end
    function w:GetText() return self.text end
    function w:SetTextColor(...) self.color = { ... } end
    return w
  end

  local function loadSniper()
    _G.GetTime = function() return 100 end
    _G.time = function() return 1000 end
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    _G.GetCoinTextureString = function(copper) return tostring(copper) .. "c" end
    _G.ITEM_QUALITY_COLORS = {}

    local GC = {
      Theme = {
        ROW_H = 20,
        RAIL_W = 76,
        pad = { m = 8, s = 4, xs = 2 },
        tier = { WATCH = { 1, 1, 1 } },
        color = { watch = { 0.35, 0.72, 0.90 }, gold = { 0.83, 0.64, 0.22 }, fgDim = { 0.5, 0.5, 0.5 }, fgMuted = { 0.72, 0.71, 0.69 },
          fg = { 0.92, 0.91, 0.89 }, green = { 0, 1, 0 }, red = { 1, 0, 0 } },
      },
      AutoScan = { New = function()
        return { Input = function() end, State = function() return "OFF" end,
          PauseReasons = function() return {} end, Tick = function() end }
      end },
      Scanner = { New = function() return { Start = function() end, Stop = function() end } end },
      Data = { GetItemValue = function() return nil end },
      FullScan = {},
      -- setView's Sell branch calls these directly.
      Sell = { Show = function() end, Hide = function() end },
      db = { settings = { sniper = {} } },
    }
    if not _G.time then _G.time = os.time end
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/BoardRows.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)
    return GC
  end

  after_each(function()
    _G.GetTime, _G.time, _G.C_Timer, _G.Item = nil, os.time, nil, nil
    _G.GetCoinTextureString, _G.ITEM_QUALITY_COLORS = nil, nil
  end)

  -- Seen in WoW: Forever (2026-10-09), once the window's glass stopped hiding it: on Sell the line
  -- sat over MY LOTS. Sell says each message in its own dock, and still writes this line (Dock.lua's
  -- setStatus), so it is kept to Deals, and a message Sell left in it is not shown on the board.
  it("shows the status line on Deals only, without a message the Sell tab left in it", function()
    local GC = loadSniper()
    -- createFrame is a direct upvalue of OnAuctionHouseShow (it calls `frame = frame or
    -- createFrame()`); setView is a direct upvalue of createFrame (its rail buttons' OnClick
    -- closures call it) -- neither hop requires actually invoking createFrame's real widget
    -- construction.
    local createFrame = upvalue(GC.Sniper.OnAuctionHouseShow, "createFrame")
    local setView = upvalue(createFrame, "setView")

    local status = widget()
    status.shown = true
    local fakeFrame = {
      scroll = widget(), headerRow = widget(),
      dealsChrome = { widget(), widget(), widget(), widget(), widget() },
      dealsTab = widget(), sellTab = widget(), soldTab = widget(), buyTab = widget(),
      status = status,
    }
    set(setView, "frame", fakeFrame)

    setView("sell")
    assert.is_false(status.shown)

    status:SetText("Refreshing listings…")
    GC.Sell._lastStatus = "Refreshing listings…"
    setView("deals")
    assert.is_true(status.shown)
    assert.equal("", status.text)

    status:SetText("scanning auction house...")
    setView("sell")
    setView("deals")
    assert.equal("scanning auction house...", status.text)
  end)

  it("refreshSessionText hides the session block when the session has zero buys", function()
    local GC = loadSniper()
    -- refreshSessionText is a direct upvalue of OnAuctionHouseShow: its 0.25s ticker closure
    -- calls it by name, which pulls it into OnAuctionHouseShow's own upvalue chain too (see
    -- this file's describe-block comment on the shared-cell seam).
    local refreshSessionText = upvalue(GC.Sniper.OnAuctionHouseShow, "refreshSessionText")

    local sessionText = widget()
    sessionText.shown = true -- starts visible, so the assertion below proves a real flip
    set(refreshSessionText, "frame", { sessionText = sessionText })
    GC.Sniper.session.buys = 0

    refreshSessionText()

    assert.is_false(sessionText.shown)
  end)

  -- I1(b): OnAuctionHouseClosed's session wipe plus its own refreshSessionText() call,
  -- exercised directly against refreshSessionText rather than through the full
  -- GC.Sniper.OnAuctionHouseClosed pipeline (stopScanning/abortFullScan/resetAllPurchases/...),
  -- which needs a much larger stub surface for no additional coverage of THIS behavior -- the
  -- fix is entirely "wipe the session fields, then call refreshSessionText()", and that is
  -- exactly what this test drives.
  it("simulates an AH-close session wipe: refreshSessionText hides a stale session block on Deals", function()
    local GC = loadSniper()
    local refreshSessionText = upvalue(GC.Sniper.OnAuctionHouseShow, "refreshSessionText")

    local sessionText = widget()
    set(refreshSessionText, "frame", { sessionText = sessionText })
    -- What the block says is spec/session_stats_spec.lua's.
    GC.SessionStats = { Paint = function() end, Fit = function() end }

    -- A session with buys, rendered once mid-visit (the module-local `view` defaults to
    -- "deals", matching the toolbar's own view at that point).
    GC.Sniper.session.buys, GC.Sniper.session.spent, GC.Sniper.session.estProfit = 2, 500, 900
    refreshSessionText()
    assert.is_true(sessionText.shown)

    -- ...the wipe GC.Sniper.OnAuctionHouseClosed performs (session fields zeroed), immediately
    -- followed by the same refreshSessionText() call the fix added right after it.
    GC.Sniper.session.buys, GC.Sniper.session.spent, GC.Sniper.session.estProfit = 0, 0, 0
    refreshSessionText()

    assert.is_false(sessionText.shown)
  end)

  local function fakeToolbarFrame()
    return {
      scroll = widget(), headerRow = widget(),
      dealsChrome = { widget(), widget(), widget(), widget(), widget() },
      dealsTab = widget(), sellTab = widget(), soldTab = widget(), buyTab = widget(),
      status = widget(),
    }
  end

  -- One throttled search slot serves the whole addon: a Deals scan running behind the Sell
  -- tab starved the pricing walk's queries silently. setView now feeds Auto a pause/resume
  -- reason on every transition into/out of the Sell view; feedAuto is stubbed via
  -- debug.setupvalue on setView itself, same seam this file already uses for frame/view.
  it("setView pauses Auto entering Sell and resumes it leaving Sell for Deals", function()
    local GC = loadSniper()
    local createFrame = upvalue(GC.Sniper.OnAuctionHouseShow, "createFrame")
    local setView = upvalue(createFrame, "setView")

    local calls = {}
    set(setView, "feedAuto", function(event) calls[#calls + 1] = event end)
    set(setView, "frame", fakeToolbarFrame())

    setView("sell")
    assert.same({ "pause:sell" }, calls)

    setView("deals")
    assert.same({ "pause:sell", "resume:sell" }, calls)
  end)

  -- Sold never queries the AH, so it neither pauses nor is resumed-from unless the player
  -- was actually leaving Sell.
  it("setView('sold') resumes Auto only when coming from Sell, not from Deals", function()
    local GC = loadSniper()
    local createFrame = upvalue(GC.Sniper.OnAuctionHouseShow, "createFrame")
    local setView = upvalue(createFrame, "setView")

    local calls = {}
    set(setView, "feedAuto", function(event) calls[#calls + 1] = event end)
    set(setView, "frame", fakeToolbarFrame())

    setView("sold") -- Deals -> Sold: nothing to pause or resume
    assert.same({}, calls)

    setView("sell")
    assert.same({ "pause:sell" }, calls)

    setView("sold") -- Sell -> Sold: releases the search slot
    assert.same({ "pause:sell", "resume:sell" }, calls)
  end)

  -- The BUY tab reaches the same single throttled search slot the pricing walk and Auto's own
  -- pass share, so it stands down exactly as Sell does -- and, like Sell, it must not resume a
  -- pause it never set when the player arrives from some other view.
  it("setView pauses Auto entering Buy and resumes it leaving Buy", function()
    local GC = loadSniper()
    local createFrame = upvalue(GC.Sniper.OnAuctionHouseShow, "createFrame")
    local setView = upvalue(createFrame, "setView")

    local calls = {}
    set(setView, "feedAuto", function(event) calls[#calls + 1] = event end)
    set(setView, "frame", fakeToolbarFrame())

    setView("sold") -- Deals -> Sold: neither reason is involved
    assert.same({}, calls)

    setView("buy")
    assert.same({ "pause:buy" }, calls)

    setView("deals")
    assert.same({ "pause:buy", "resume:buy" }, calls)
  end)

  -- Plain words since in game 2026-09-23 (spec/auto_pause_reasons_spec.lua has the rest).
  it("renders 'AUTO · PAUSED: SELL TAB' when the sell pause reason is the one set", function()
    local GC = loadSniper()
    local createFrame = upvalue(GC.Sniper.OnAuctionHouseShow, "createFrame")
    local setView = upvalue(createFrame, "setView")
    local feedAuto = upvalue(setView, "feedAuto")
    local refreshAutoButton = upvalue(feedAuto, "refreshAutoButton")
    local autoButtonText = upvalue(refreshAutoButton, "autoButtonText")

    assert.equal("AUTO · PAUSED: SELL TAB", autoButtonText("PAUSED", { sell = true }))
  end)
end)

-- I1 (fix wave, sell honesty): reproduces the bug through the actual Auto button click rather
-- than the FSM/upvalue seam above -- onAutoToggleClick is a `local function` closed over
-- inside createFrame's own body (never a module upvalue reachable via debug.getupvalue the
-- way setView/feedAuto are), so the only way to drive it for real is a real `frame.autoBtn`,
-- which needs a real createFrame() construction. Follows spec/loadorder_spec.lua and
-- spec/sniper_panel_inset_spec.lua's own recipe: the full GoldCap.toc load order against a
-- fully rigged CreateFrame stub, then a real GC.Sniper.Toggle(), to get real autoBtn/sellTab
-- widgets back and read their real OnClick handlers off `.scripts.OnClick`.
describe("Auto toggle click: sell pause survives an off->on cycle while Sell is showing", function()
  -- Copied from spec/sniper_panel_inset_spec.lua's own stubFrame() (itself copied from
  -- spec/loadorder_spec.lua) -- kept as a per-spec double per the addon's engineering notes' own note on
  -- this pattern, rather than shared, so a change to either spec's construction needs does not
  -- silently perturb this one.
  local function stubFrame()
    local f
    f = {
      RegisterEvent = function() end,
      UnregisterEvent = function() end,
      scripts = {},
      SetScript = function(self, name, fn) self.scripts = self.scripts or {}; self.scripts[name] = fn end,
      SetSize = function() end,
      SetPoint = function() end,
      SetMovable = function() end,
      EnableMouse = function() end,
      RegisterForDrag = function() end,
      Show = function() end,
      Hide = function() end,
      IsShown = function() return false end,
      SetText = function() end,
      GetStringWidth = function() return 0 end,
      SetTexture = function() end,
      SetTexCoord = function() end,
      SetDesaturated = function() end,
      SetGradient = function() end,
      SetTextColor = function() end,
      SetJustifyH = function() end,
      SetWidth = function() end,
      SetScrollChild = function() end,
      StartMoving = function() end,
      StopMovingOrSizing = function() end,
      CreateFontString = function() return stubFrame() end,
      CreateTexture = function() return stubFrame() end,
      TitleText = { SetText = function() end },
      EnableMouseWheel = function() end,
      SetVerticalScroll = function() end,
      GetVerticalScroll = function() return 0 end,
      GetVerticalScrollRange = function() return 0 end,
      SetWordWrap = function() end,
      SetMaxLines = function() end,
      SetSpacing = function() end,
      Enable = function() end,
      Disable = function() end,
      GetFontString = function() return nil end,
      SetResizable = function() end,
      SetResizeBounds = function() end,
      StartSizing = function() end,
      ClearAllPoints = function() end,
      GetPoint = function() return nil end,
      GetHeight = function() return 0 end,
      GetFrameLevel = function() return 1 end,
      SetFrameLevel = function() end,
      SetColorTexture = function() end,
      SetBlendMode = function() end,
      SetTextureSliceMargins = function() end,
      SetVertexColor = function() end,
      SetAllPoints = function() end,
      SetHeight = function() end,
      SetFont = function() end,
      GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
      RegisterForClicks = function() end,
      SetPushedTexture = function() end,
      SetNormalTexture = function() end,
      SetDisabledTexture = function() end,
      SetFrameStrata = function() end,
      -- The window declares its own layering (SniperFrame's createFrame/SetDocked):
      -- HIGH + toplevel while floating, the host's strata while docked.
      SetToplevel = function() end,
      GetFrameStrata = function() return "MEDIUM" end,
      GetWidth = function() return 0 end,
      HookScript = function() end,
      IsEnabled = function() return true end,
      SetAlpha = function() end,
      CreateAnimationGroup = function()
        return {
          CreateAnimation = function()
            return {
              SetFromAlpha = function() end,
              SetToAlpha = function() end,
              SetDuration = function() end,
              SetSmoothing = function() end,
              SetOrder = function() end,
              SetTarget = function() end,
            }
          end,
          SetLooping = function() end,
          SetScript = function() end,
          Play = function() end,
          Stop = function() end,
          IsPlaying = function() return false end,
        }
      end,
      EnableKeyboard = function() end,
      SetPropagateKeyboardInput = function() end,
      SetAutoFocus = function() end,
      SetMaxLetters = function() end,
      GetText = function() return "" end,
      ClearFocus = function() end,
      SetChecked = function() end,
      GetChecked = function() return false end,
      SetCheckedTexture = function() end,
      SetOrientation = function() end,
      SetMinMaxValues = function() end,
      SetValueStep = function() end,
      SetObeyStepOnDrag = function() end,
      SetThumbTexture = function() end,
      SetValue = function() end,
      GetValue = function() return 0 end,
    }
    return f
  end

  -- The window as the client makes it: CreateFrame hands it back shown, and Show() or Hide() runs
  -- its OnShow or OnHide only when the state actually changes.
  local function clientShown(f)
    f.shown = true
    f.IsShown = function(self) return self.shown end
    f.IsVisible = function(self) return self.shown end
    f.Show = function(self)
      if self.shown then return end
      self.shown = true
      if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    f.Hide = function(self)
      if not self.shown then return end
      self.shown = false
      if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    return f
  end

  local function loadAddon()
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.CreateFrame = function(_, name)
      local f = stubFrame()
      if name == "GoldCapSniperFrame" then clientShown(f) end
      if name and name ~= "" then
        _G[name] = f
      end
      return f
    end
    _G.UISpecialFrames = _G.UISpecialFrames or {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.hooksecurefunc = _G.hooksecurefunc or function() end
    _G.GetTime = _G.GetTime or function() return 0 end
    _G.PlaySound = _G.PlaySound or function() end
    _G.SOUNDKIT = _G.SOUNDKIT or { MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = _G.C_Timer or { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.GetCoinTextureString = _G.GetCoinTextureString or function(amount) return tostring(amount) .. "c" end

    local GC = {}
    local toc = assert(io.open("GoldCap/GoldCap.toc", "r"))
    local files = {}
    for rawLine in toc:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        files[#files + 1] = line
      end
    end
    toc:close()
    for _, rel in ipairs(files) do
      local chunk, err = loadfile("GoldCap/" .. rel:gsub("\\", "/"))
      assert(chunk, err)
      chunk("GoldCap", GC)
    end
    return GC
  end

  local function buildFrame()
    local GC = loadAddon()
    GC.Sniper.Toggle() -- constructs and shows the real window; frame = frame or createFrame()
    local frame = _G.GoldCapSniperFrame
    assert(frame, "GC.Sniper.Toggle() did not publish _G.GoldCapSniperFrame")
    assert.is_function(frame.autoBtn.scripts.OnClick)
    assert.is_function(frame.sellTab.scripts.OnClick)

    return frame, GC
  end

  local function teardown()
    _G.CreateFrame, _G.CreateColor = nil, nil
    _G.GoldCapSniperFrame = nil
    _G.UISpecialFrames = nil
    _G.SlashCmdList = nil
    _G.C_AddOns = nil
    _G.GoldCap_MarketData = nil
    _G.SLASH_GOLDCAP1 = nil
    _G.hooksecurefunc = nil
    _G.GetTime = nil
    _G.PlaySound = nil
    _G.SOUNDKIT = nil
    _G.C_Timer = nil
    _G.GetCoinTextureString = nil
  end

  after_each(teardown)

  local function upvalue(fn, wanted)
    for i = 1, math.huge do
      local name, value = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then return value end
    end
    error("missing upvalue " .. wanted)
  end

  -- Owner, WoW: Forever 11.10: AUTO lit on the first visit with nothing scanning, and the first
  -- click on it seemed to do nothing. The window's first Show() ran no OnShow (the client makes a
  -- frame shown), so the "tab" pause Auto was armed with on opening the auction house stayed on.
  it("opens the first window through its own OnShow, so Auto is not left paused for it", function()
    local GC = loadAddon()
    local feedAuto = upvalue(GC.Sniper._OnPlayerBrowse, "feedAuto")
    local autoScan = upvalue(GC.Sniper.ScanActive, "autoScan")
    feedAuto("toggleOn")
    feedAuto("tabHidden") -- what opening the auction house does while the window is not up yet
    assert.is_true(autoScan:PauseReasons().tab)
    GC.Sniper.Toggle()
    assert.is_true(_G.GoldCapSniperFrame:IsShown())
    assert.is_falsy(autoScan:PauseReasons().tab)
  end)

  it("re-arms the sell pause when Auto is toggled off then back on while Sell is the active view", function()
    local frame = buildFrame()
    local autoScan = upvalue(frame.autoBtn.scripts.OnClick, "autoScan")

    frame.autoBtn.scripts.OnClick() -- OFF -> IDLE: arms Auto for the first time (still on Deals)
    frame.sellTab.scripts.OnClick() -- Deals -> Sell: setView("sell") feeds pause:sell for real
    assert.is_true(autoScan:PauseReasons().sell)

    frame.autoBtn.scripts.OnClick() -- ON -> OFF: toggleOff wipes every reason
    assert.is_falsy(autoScan:PauseReasons().sell)

    frame.autoBtn.scripts.OnClick() -- OFF -> IDLE again, still on Sell: toggleOn also wipes
    -- every reason -- without the I1 fix this leaves the walk racing Auto's own browse query.
    assert.is_true(autoScan:PauseReasons().sell)
  end)

  -- 0.9.2's board switch: two chips at the top of the deals board, built exactly like the Sell
  -- tab's own deck switch and carried in f.dealsChrome, so they leave with the rest of the
  -- Deals-only chrome rather than sitting over the Sell tab meaning nothing.
  -- The real window: setView hides the Sold tab on every switch, and Sold.Hide used to show the
  -- line again after setView had hidden it, so Sell came up with it over MY LOTS.
  it("keeps the status line off every tab but Deals, and writes it again when Deals comes back", function()
    local frame = buildFrame()
    local status = frame.status
    status.shown, status.text, status.writes = true, "scanning auction house...", {}
    status.Show = function(self) self.shown = true end
    status.Hide = function(self) self.shown = false end
    status.SetText = function(self, text) self.text = text; self.writes[#self.writes + 1] = text end
    status.GetText = function(self) return self.text end

    for _, tab in ipairs({ "sellTab", "buyTab", "sellTab" }) do
      frame[tab].scripts.OnClick()
      assert.is_false(status.shown, tab)
    end
    -- A Deals scan writes the line behind the other tabs too.
    status:SetText("scanning auction house...")
    status.writes = {}
    frame.dealsTab.scripts.OnClick()
    assert.is_true(status.shown)
    assert.same({ "", "scanning auction house..." }, status.writes)
  end)

  it("hides the board chips with the rest of the Deals chrome, and brings them back", function()
    local frame = buildFrame()
    assert.is_table(frame.boardChips)

    local calls = {}
    for id, chip in pairs(frame.boardChips) do
      chip.Show = function() calls[id] = "show" end
      chip.Hide = function() calls[id] = "hide" end
    end

    frame.sellTab.scripts.OnClick()
    assert.same({ commodities = "hide", items = "hide" }, calls)

    frame.dealsTab.scripts.OnClick()
    assert.same({ commodities = "show", items = "show" }, calls)
  end)

  -- The count is what the switch is FOR while the player is on Commodities: it says how much
  -- is waiting on the other board without moving any of it onto this one. An empty board shows
  -- no number rather than promising one that is not there ("0"). Since 2026-11-23 the boards are
  -- tabs (Theme.BoardTab): the count sits on the tab's icon, and the name stays the name.
  it("carries the Items store's count on its tab, and no number when it is empty", function()
    local frame, GC = buildFrame()
    -- Retail names the board FLIPS; WoW: Forever keeps ITEMS (UI/SniperFrame_Camelot.lua).
    assert.equal("FLIPS", frame.boardChips.items.label)
    assert.equal("COMMODITIES", frame.boardChips.commodities.label)
    assert.is_nil(frame.boardChips.items.countValue)

    GC.Sniper._realmDeals[900] = { itemID = 900 }
    GC.Sniper._realmDeals[901] = { itemID = 901 }
    GC.Sniper._PaintBoardChips()
    assert.equal("FLIPS", frame.boardChips.items.label)
    assert.equal(2, frame.boardChips.items.countValue)

    GC.Sniper._realmDeals[900] = nil
    GC.Sniper._realmDeals[901] = nil
    GC.Sniper._PaintBoardChips()
    assert.is_nil(frame.boardChips.items.countValue)
  end)

  -- The visit's result left the tabs' row for the toolbar (owner, 2026-12-28): a first buy no longer takes
  -- the lines off the tabs of a 1100-wide window.
  it("keeps the tabs' lines when the first buy comes in", function()
    local _, GC = buildFrame()
    local function tab(wide, narrow)
      local t = { lines = true }
      function t:ShowSub(on) self.lines = on end
      function t:Fit() end
      function t:GetWidth() return self.lines and wide or narrow end
      return t
    end
    local chips = { commodities = tab(126, 107), items = tab(123, 73), blackwater = tab(128, 104) }
    local shown = { IsShown = function() return true end, ClearAllPoints = function() end, SetPoint = function() end }
    local owner = { boardChips = chips, boardY = -60, boardRowH = 36, _readoutOn = true, sessionText = shown,
      readoutTop = shown, readoutBottom = shown, GetWidth = function() return 1100 end }
    GC.Sniper._LayoutBoardRow(owner)
    assert.is_true(chips.items.lines)
    assert.equal(230, owner._readoutWidth)
  end)

  -- Review 2026-11-06: the gold line takes the room between the ITEMS chip and the toggle (or the edge) and
  -- wraps there.
  it("bounds the gold line between the chips and the toggle", function()
    local _, GC = buildFrame()
    local function text(shown)
      local w = { shown = shown, points = {}, alpha = 1 }
      function w:ClearAllPoints() self.points = {} end
      function w:SetPoint(point, rel, relPoint) self.points[point] = { rel, relPoint } end
      function w:IsShown() return self.shown end
      function w:SetAlpha(a) self.alpha = a end
      return w
    end
    local items = text(true)
    local owner = { boardChips = { items = items }, boardY = -60, boardRowH = 24,
      lackToggle = text(true), goldLine = text(true) }
    GC.Sniper._LayoutBoardRow(owner)
    assert.equal(items, owner.goldLine.points.LEFT[1])
    assert.equal(owner.lackToggle, owner.goldLine.points.RIGHT[1])
    owner.lackToggle.shown = false
    GC.Sniper._LayoutBoardRow(owner)
    assert.equal(owner, owner.goldLine.points.RIGHT[1])
  end)

  -- The visit's result stands left of WHEEL (or SCAN) while the status line keeps WIN.STATUS_MIN (190) beside
  -- AUTO; short of that it drops its word, then goes up to the floating window's title strip, if that is free.
  describe("the visit's result in the toolbar", function()
    local GC, owner, box

    local function anchor(w)
      w.points = {}
      function w:ClearAllPoints() self.points = {} end
      function w:SetPoint(point, rel) self.points[point] = rel end
      return w
    end
    local function button(width, shown)
      local b = anchor({ shown = shown ~= false })
      function b:GetWidth() return width end
      function b:IsShown() return self.shown end
      return b
    end

    before_each(function()
      GC = select(2, buildFrame())
      -- The plaque as UI/SessionStats.lua paints it: a figure 50 wide and a word 50 wide, 150 in all.
      box = button(0)
      box.figureWidth, box.wordWidth, box.icon, box.tall = 50, 50, 20, 26
      box.word = { SetShown = function(self, on) self.on = on end }
      box.figure = { SetShown = function(self, on) self.on = on end }
      box.coins = anchor({})
      function box:SetSize(w, h) self.size = { w, h } end
      function box:SetAlpha() end
      owner = { sessionText = box, toolbarDivider = anchor({ SetAlpha = function(self, a) self.alpha = a end }),
        fullScanBtn = button(32), wheelBtn = button(70), autoBtn = button(132), closeBtn = button(20),
        staleText = button(0, false), width = 1100 }
      function owner:GetWidth() return self.width end
    end)

    local function place(width)
      owner.width, owner._visitPlace = width, nil
      GC.Sniper._PlaceVisit(owner)
      return box.points.RIGHT, box.size, box.word.on
    end

    it("stands left of WHEEL with its word where the window is wide", function()
      local beside, size, worded = place(1100)
      assert.equal(owner.wheelBtn, beside)
      assert.same({ 150, 26 }, size)
      assert.is_true(worded)
      assert.equal(box, owner.toolbarDivider.points.RIGHT)
      assert.equal(0, owner.toolbarDivider.alpha)
    end)

    it("stands left of SCAN where WHEEL is not up", function()
      owner.wheelBtn.shown = false
      assert.equal(owner.fullScanBtn, (place(1100)))
    end)

    it("drops its word, then goes up to the title strip as the window narrows", function()
      local beside, size, worded = place(760)
      assert.same({ owner.wheelBtn, false }, { beside, worded })
      assert.equal(92, size[1])
      beside, size, worded = place(640)
      assert.same({ owner.closeBtn, { 150, 22 }, true }, { beside, size, worded })
      assert.equal(owner.wheelBtn, owner.toolbarDivider.points.RIGHT)
      assert.equal(1, owner.toolbarDivider.alpha)
    end)

    it("is its coin alone where the title strip is not free: docked, or saying how old the prices are", function()
      owner.goldcapDockHost = {}
      local beside, size = place(640)
      assert.same({ owner.wheelBtn, { 32, 26 }, false }, { beside, size, box.figure.on })
      owner.goldcapDockHost, owner.staleText.shown = nil, true
      beside, size = place(640)
      assert.same({ owner.wheelBtn, { 32, 26 } }, { beside, size })
    end)

    it("gives the divider back to WHEEL when it goes", function()
      place(1100)
      box.shown = false
      place(1100)
      assert.equal(owner.wheelBtn, owner.toolbarDivider.points.RIGHT)
      assert.equal(1, owner.toolbarDivider.alpha)
    end)
  end)

  -- The tabs' lines (what is on each board) go whole when the row is short of room: the gold line
  -- and the session total keep their minimum beside the tabs, and nothing is cut.
  it("drops the tabs' lines on a narrow window and keeps them on a wide one", function()
    local _, GC = buildFrame()
    local function tab()
      local t = { lines = true, points = {} }
      function t:ShowSub(on) self.lines = on end
      function t:Fit() end
      function t:GetWidth() return self.lines and 190 or 120 end
      function t:ClearAllPoints() self.points = {} end
      function t:SetPoint(point, rel) self.points[point] = rel end
      function t:IsShown() return true end
      return t
    end
    local chips = { commodities = tab(), items = tab(), blackwater = tab() }
    local owner = { boardChips = chips, boardY = -60, boardRowH = 36, width = 640 }
    function owner:GetWidth() return self.width end
    GC.Sniper._LayoutBoardRow(owner)
    assert.is_false(chips.items.lines)
    owner.width = 1100
    GC.Sniper._LayoutBoardRow(owner)
    assert.is_true(chips.items.lines)
    assert.is_true(chips.blackwater.lines)
  end)

  -- Review 2026-11-06: WoW: Forever's Items board is its own scan's non-commodity rows
  -- (GC.ForeverDeals.Rows, board "items"), which the chip never counted.
  it("counts WoW: Forever's own Items rows on the chip", function()
    local frame, GC = buildFrame()
    local saved = { scan = GC.ForeverScan, deals = GC.ForeverDeals }
    GC.ForeverScan = { Enabled = function() return true end }
    -- Built, never Rows: the ticker paints this, and must not rebuild the deal tables (3c).
    GC.ForeverDeals = { Rows = function() error("the chip count must not build the board") end,
      Built = function()
        return { { itemID = 1, board = "items" }, { itemID = 2, board = "commodities" }, { itemID = 3, board = "items" } }
      end }
    GC.Sniper._PaintBoardChips()
    GC.ForeverScan, GC.ForeverDeals = saved.scan, saved.deals
    assert.equal(2, frame.boardChips.items.countValue)
  end)

  -- Variant B (owner, 2026-11-23): AUTO wears a pocket watch before its words; SCAN and HIDDEN are
  -- square game icons whose words are kept as `.label` for the tooltip's first line, HIDDEN with
  -- its count on the icon.
  it("puts the game's icons on AUTO, SCAN and HIDDEN and keeps their words as the label", function()
    local frame, GC = buildFrame()
    assert.is_truthy(frame.autoBtn.leadIcon)
    assert.equal("AUTO", frame.autoBtn.label)
    assert.is_truthy(frame.fullScanBtn.faceIcon)
    assert.equal("SCAN", frame.fullScanBtn.label)
    assert.is_truthy(frame.verifyBtn.faceIcon)
    GC.Sniper._hiddenItemCount = 4
    GC.Sniper._PaintBoardChips()
    upvalue(GC.Sniper.OnAuctionHouseShow, "refreshVerifyButton")()
    assert.equal("HIDDEN 4", frame.verifyBtn.label)
    assert.equal(4, frame.verifyBtn.countValue)
  end)

  it("switches the board on a chip click and paints the one that is up", function()
    local frame, GC = buildFrame()
    GC.db = GC.db or { settings = { sniper = {} } }
    GC.db.settings = GC.db.settings or { sniper = {} }
    GC.db.settings.sniper = GC.db.settings.sniper or {}

    assert.equal("commodities", GC.Sniper._Board())

    frame.boardChips.items.scripts.OnClick()
    assert.equal("items", GC.Sniper._Board())
    assert.equal("items", GC.db.settings.sniper.board)

    frame.boardChips.commodities.scripts.OnClick()
    assert.equal("commodities", GC.Sniper._Board())
  end)

  it("does not re-arm a sell pause on the same off->on cycle while Deals is the active view", function()
    local frame = buildFrame()
    local autoScan = upvalue(frame.autoBtn.scripts.OnClick, "autoScan")

    frame.autoBtn.scripts.OnClick() -- OFF -> IDLE, still on Deals
    frame.autoBtn.scripts.OnClick() -- ON -> OFF
    frame.autoBtn.scripts.OnClick() -- OFF -> IDLE

    assert.is_falsy(autoScan:PauseReasons().sell)
  end)
end)
