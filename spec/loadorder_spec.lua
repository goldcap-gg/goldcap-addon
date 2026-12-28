local helper = require("spec.spec_helper") -- side effect: seeds _G.time for load-time use

describe("TOC load order", function()
  -- Shared by both TOCs below: retail (GoldCap.toc, every money global present) and WoW:
  -- Forever (GoldCap_Camelot.toc, none of them -- final review M2). Same stub rig, same
  -- assertions, so the Forever case is checked exactly as thoroughly as retail already was.
  local function runLoadOrderCheck(tocPath, stubCoinGlobals)
    local function stubFrame()
      local f
      f = {
        RegisterEvent = function() end,
        UnregisterEvent = function() end,
        SetScript = function() end,
        SetSize = function() end,
        SetPoint = function() end,
        SetMovable = function() end,
        EnableMouse = function() end,
        RegisterForDrag = function() end,
        Show = function() end,
        Hide = function() end,
        -- Fix round 1 (T10, C2): hardcoded false, NOT stateful (Show()/Hide() above don't flip
        -- it). Real WoW frames are shown BY DEFAULT and Show()/Hide() actually toggle IsShown --
        -- this stub's constant false masks that entirely, which is exactly how C2 (SettingsFrame
        -- .lua's build() returning an already-visible panel, so the first
        -- GC.SettingsUI.Toggle() call immediately hid it again) slipped past this test:
        -- GC.SettingsUI.Toggle()'s two calls in this file both hit the same `else Show()` branch
        -- regardless of what build() actually left the panel's real shown-state as. Do not treat
        -- a clean run through this stub as proof of correct IsShown()-branching logic -- that
        -- needs an in-game check (see task-10-report.md's checklist) or a stateful IsShown stub.
        IsShown = function() return false end,
        SetShown = function() end,
        SetText = function() end,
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
        CreateLine = function() return stubFrame() end,
        TitleText = { SetText = function() end },
        EnableMouseWheel = function() end,
        SetVerticalScroll = function() end,
        GetVerticalScroll = function() return 0 end,
        GetVerticalScrollRange = function() return 0 end,
        SetWordWrap = function() end,
        SetNonSpaceWrap = function() end,
        SetMaxLines = function() end,
        -- Settings' VENDOR card lays its rows out from its labels' heights (flowVendor), once
        -- during construction.
        GetStringHeight = function() return 0 end,
        -- Deals empty-state panel (createFrame's f.emptyText): a multi-line FontString with
        -- explicit line spacing, set once at construction.
        SetSpacing = function() end,
        Enable = function() end,
        Disable = function() end,
        GetFontString = function() return nil end,
        -- E.2/E.3/E.4 (Sniper v2 UI polish): resize/reposition/texture-fill widget API
        -- SniperFrame.lua's createFrame/createRow now touch during frame construction.
        SetResizable = function() end,
        SetResizeBounds = function() end,
        StartSizing = function() end,
        ClearAllPoints = function() end,
        GetPoint = function() return nil end,
        GetHeight = function() return 0 end,
        GetFrameLevel = function() return 1 end,
        SetFrameLevel = function() end,
        SetColorTexture = function() end,
        -- WoW: Forever's week chart (UI/ForeverWeek_Camelot.lua): a Line's own methods
        -- (SimpleLineAPIDocumentation.lua) and a texture's round mask.
        SetThickness = function() end,
        SetStartPoint = function() end,
        SetEndPoint = function() end,
        SetMask = function() end,
        -- Theme.Button's hover is a HIGHLIGHT-layer texture drawn by the engine rather than an
        -- OnEnter/OnLeave repaint, and it sets an additive blend at construction time.
        SetBlendMode = function() end,
        -- Sniper v4 (rail mount): Theme.Rail/Theme.RailButton/Theme.Card build their chrome
        -- from a nine-slice PNG (slicedTexture in Theme.lua) recolored via vertex color --
        -- both calls run synchronously during createFrame now that the rail is part of the
        -- window's real construction path, not just Theme.lua's own spec.
        SetTextureSliceMargins = function() end,
        SetVertexColor = function() end,
        SetAllPoints = function() end,
        -- D (Sniper v2 Sell view): GC.Sell.Attach/renderRows stamp the scroll child's height
        -- the same way the Deals view's refreshRows always has -- now reachable from
        -- GC.Sniper.Toggle() too, since it refreshes the Sell tab's rows on every show.
        SetHeight = function() end,
        -- Sniper v3 (Theme.lua): Label/Num fontstrings and Chip/Button custom fonts
        -- re-font via SetFont; Label reads the native font path via GetFont first.
        SetFont = function() end,
        GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
        RegisterForClicks = function() end,
        SetPushedTexture = function() end,
        SetNormalTexture = function() end,
        SetDisabledTexture = function() end,
        -- Sniper v3 (SniperFrame.lua T5 chrome rebuild): the purchase dialog now floats via
        -- its own strata, and persistWindowGeometry reads GetWidth alongside the pre-existing
        -- GetHeight now that the window is width-resizable too.
        SetFrameStrata = function() end,
        -- The window declares its own layering (SniperFrame's createFrame/SetDocked):
        -- HIGH + toplevel while floating, the host's strata while docked.
        SetToplevel = function() end,
        GetFrameStrata = function() return "MEDIUM" end,
        GetWidth = function() return 0 end,
        -- Sniper v3 fix round 1: setPlainTooltip now HookScript's onto fullScanBtn/toggleBtn
        -- (I4, so it doesn't clobber Theme.Button's own OnEnter/OnLeave hover-brighten) --
        -- called synchronously during createFrame, so the stub needs it even though the
        -- registered closures themselves are never invoked by this headless test. IsEnabled/
        -- SetAlpha back Theme.Button's OnEnter/OnDisable guards (I3) for the same reason --
        -- exercised only if those closures ever ran, which they don't here, but kept for
        -- parity with the real Button widget API this file now leans on.
        HookScript = function() end,
        IsEnabled = function() return true end,
        SetAlpha = function() end,
        -- Sniper v3 §3 (SniperFrame.lua T7 Auto wiring): the Auto button's "scanning" pulse
        -- and a pooled row's ping-flash both build a real AnimationGroup/Alpha animation
        -- synchronously during createFrame/createRow -- unlike the OnClick/OnEnter closures
        -- above, CreateAnimationGroup's RETURN VALUE is used immediately (SetLooping,
        -- :CreateAnimation(...):SetFromAlpha(...), etc.), so this needs real methods, not a
        -- bare no-op. Play/Stop/SetScript are only ever called from deferred closures this
        -- headless test never invokes, same as HookScript's own targets above, but kept for
        -- parity with the real AnimationGroup/Animation API this file now leans on.
        CreateAnimationGroup = function()
          return {
            CreateAnimation = function()
              return {
                SetFromAlpha = function() end,
                SetToAlpha = function() end,
                SetDuration = function() end,
                SetSmoothing = function() end,
                SetOrder = function() end,
                -- fix round 1: createRow's flash animation now targets the highlight
                -- texture explicitly (SetTarget) rather than owning the group itself.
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
        -- Sniper v3 T10 (UI/SettingsFrame.lua): the settings overlay captures Escape directly
        -- (EnableKeyboard + OnKeyDown, not UISpecialFrames -- see that file's own comment for
        -- why) rather than closing the whole Sniper window; the stub methods themselves are
        -- never invoked by this headless test (nothing simulates a keypress), kept for parity
        -- like HookScript/CreateAnimationGroup above.
        EnableKeyboard = function() end,
        SetPropagateKeyboardInput = function() end,
        -- T10 EditBox widgets (HOT/GOOD discount %, min sold/day, dump-trend cap %): built and
        -- immediately given an initial value (bindNumberField's `display()` runs synchronously
        -- during panel construction), so SetAutoFocus/SetMaxLetters/GetFont (existing) and
        -- SetText (existing) all run for real here, unlike the deferred-only stubs above.
        -- GetText/ClearFocus back the OnEditFocusLost/OnEscapePressed scripts, which this test
        -- never triggers -- kept for parity, same reasoning as HookScript's targets.
        SetAutoFocus = function() end,
        SetMaxLetters = function() end,
        GetText = function() return "" end,
        ClearFocus = function() end,
        -- T10 CheckButton widgets (Sound on SAFE deal / Auto-scan on next AH visit, batch-5 pill
        -- toggles): SetChecked runs for real
        -- (bindCheckbox's display() during construction); GetChecked/SetCheckedTexture back the
        -- OnClick script this test never fires -- kept for parity.
        SetChecked = function() end,
        GetChecked = function() return false end,
        SetCheckedTexture = function() end,
        -- T10 Slider widget (font scale): SetOrientation/SetMinMaxValues/SetValueStep/
        -- SetObeyStepOnDrag/SetThumbTexture/SetValue all run for real during construction
        -- (bindFontSlider's display() calls SetValue synchronously); GetValue backs the
        -- OnValueChanged script this test never fires -- kept for parity.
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
    -- T10: CreateFrame("Frame", "GoldCapSniperFrame", UIParent) auto-publishes the frame to
    -- _G[name] in the real client (documented WidgetAPI behavior for any named frame) --
    -- UI/SettingsFrame.lua's GC.SettingsUI.Toggle() looks the Sniper window up that way rather
    -- than through a getter exposed from UI/SniperFrame.lua. This stub replicates that one
    -- piece of real behavior (it previously discarded the name argument entirely, which never
    -- mattered before nothing looked a frame up by its global name).
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.CreateFrame = function(_, name)
      local f = stubFrame()
      if name and name ~= "" then
        _G[name] = f
      end
      return f
    end
    _G.UISpecialFrames = _G.UISpecialFrames or {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    -- Sniper v3: persistWindowGeometry is wired via hooksecurefunc(frame,
    -- "StopMovingOrSizing", ...) rather than an OnDragStop/OnMouseUp script, since
    -- Theme.TitleBar's drag region isn't exposed for a direct script hook -- see
    -- SniperFrame.lua's createFrame for the full reasoning.
    _G.hooksecurefunc = _G.hooksecurefunc or function() end
    -- Sniper v3 §3: GetTime/PlaySound/SOUNDKIT/C_Timer.NewTicker are all only ever reached
    -- from deferred closures (the AutoScan ticker, the ping sound, event-driven pause/resume
    -- feeds) that this headless test -- which only exercises GC.Sniper.Toggle(), never
    -- OnAuctionHouseShow/Closed or a real browse-results event -- never actually invokes. Set
    -- defensively anyway, same "kept for parity" reasoning as the stub methods above, so a
    -- future test that DOES reach one of those paths doesn't have to discover the gap itself.
    _G.GetTime = _G.GetTime or function() return 0 end
    _G.PlaySound = _G.PlaySound or function() end
    _G.SOUNDKIT = _G.SOUNDKIT or { MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = _G.C_Timer or { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    -- Sniper v3 Task 9 (the Sell view's rebuilt flips table): GC.Sniper.Toggle()'s show path
    -- unconditionally calls GC.Sell.Refresh() -> renderRows() -> updateSummary(), which now
    -- formats the summary strip's invested/projected/profit figures (Theme.Num) even with
    -- zero flips -- unlike the old bags-vs-mail checklist, which never touched formatAmount
    -- until there was at least one row. GetCoinTextureString(0) is real WoW-client behavior
    -- this headless test never needed a stub for before.
    --
    -- WoW: Forever has neither this global nor C_CurrencyInfo (probed 2026-09-24): the caller
    -- passes stubCoinGlobals = false for GoldCap_Camelot.toc so this run proves GC.Util.CoinText's
    -- own pure fallback (Task 1) is what actually renders these same coin strings there.
    if stubCoinGlobals then
      _G.GetCoinTextureString = _G.GetCoinTextureString or function(amount) return tostring(amount) .. "c" end
    else
      _G.GetCoinTextureString = nil
      _G.C_CurrencyInfo = nil
    end

    local GC = {}
    local toc = assert(io.open(tocPath, "r"))
    local files = {}
    for rawLine in toc:lines() do
      -- Lua 5.5 makes for-loop control variables const, so trim into a new local
      local line = rawLine:gsub("%s+$", "")
      -- Any line starting with # is a comment to the client, not only the ## directives --
      -- GoldCap_Camelot.toc's own plain-# line (see Core/Game.lua's TOC, added in Task 2) was
      -- read as a bogus file path here until this matched "^#" instead of "^##".
      if line ~= "" and not line:match("^#") then
        files[#files + 1] = line
      end
    end
    toc:close()
    assert.is_true(#files >= 7)
    local acquisitionsIndex, purchaseCaptureIndex, ledgerIndex, quoteCacheIndex, flipsIndex, sellPositionsIndex, postQueueIndex, sellViewModelIndex, sellFrameIndex, appLedgerIndex, soldFrameIndex
    for i, rel in ipairs(files) do
      if rel == "Core/Acquisitions.lua" then acquisitionsIndex = i end
      if rel == "Core/PurchaseCapture.lua" then purchaseCaptureIndex = i end
      if rel == "Core/Ledger.lua" then ledgerIndex = i end
      if rel == "Core/QuoteCache.lua" then quoteCacheIndex = i end
      if rel == "Core/Flips.lua" then flipsIndex = i end
      if rel == "Core/SellPositions.lua" then sellPositionsIndex = i end
      if rel == "Core/PostQueue.lua" then postQueueIndex = i end
      if rel == "UI/SellViewModel.lua" then sellViewModelIndex = i end
      if rel == helper.SELL_UI_FILES[1] then sellFrameIndex = i end
      if rel == "Core/AppLedger.lua" then appLedgerIndex = i end
      if rel == "UI/SoldFrame.lua" then soldFrameIndex = i end
    end
    assert.is_number(acquisitionsIndex)
    assert.is_number(purchaseCaptureIndex)
    assert.is_true(acquisitionsIndex < purchaseCaptureIndex)
    assert.is_number(ledgerIndex)
    assert.is_true(acquisitionsIndex < ledgerIndex)
    assert.is_number(quoteCacheIndex)
    assert.is_number(flipsIndex)
    assert.is_true(quoteCacheIndex < flipsIndex)
    assert.is_number(sellPositionsIndex)
    assert.is_true(flipsIndex < sellPositionsIndex)
    -- PostQueue.Build consumes SellPositions.Build's own return shape, so it belongs right
    -- after it in the pipeline, and (the property that actually matters -- see the design doc's
    -- "one click, one control" constraint) strictly before UI/Sell/Frame.lua, the first of the view's
    -- files, which are the only ones that will ever call it.
    assert.is_number(postQueueIndex)
    assert.is_true(sellPositionsIndex < postQueueIndex)
    assert.is_number(sellViewModelIndex)
    assert.is_number(sellFrameIndex)
    assert.is_true(sellViewModelIndex < sellFrameIndex)
    assert.is_true(postQueueIndex < sellFrameIndex)
    -- The Sold tab renders what AppLedger adopted, so the data module loads
    -- strictly before the UI that reads it; SoldFrame follows the Sell view's
    -- files in the .toc (same tab family, same window).
    assert.is_number(appLedgerIndex)
    assert.is_number(soldFrameIndex)
    assert.is_true(appLedgerIndex < soldFrameIndex)
    assert.is_true(sellFrameIndex < soldFrameIndex)

    for _, rel in ipairs(files) do
      local chunk, err = loadfile("GoldCap/" .. rel:gsub("\\", "/"))
      assert.truthy(chunk, err)
      chunk("GoldCap", GC)
    end

    -- Item 6 (addon polish batch): a second, shorter slash alias -- both strings share the
    -- same SlashCmdList.GOLDCAP handler, no new command-table entry needed.
    assert.equal("/goldcap", _G.SLASH_GOLDCAP1)
    assert.equal("/gc", _G.SLASH_GOLDCAP2)
    assert.is_function(GC.slashHandlers.import)
    assert.is_function(GC.slashHandlers.status)
    assert.is_function(GC.UI.ShowImportDialog)
    assert.is_function(GC.Tooltip.BuildLines)
    assert.is_function(GC.Scanner.New)
    assert.is_function(GC.QuoteCache.Set)
    assert.is_function(GC.QuoteCache.Get)
    assert.is_function(GC.Acquisitions.Init)
    assert.is_function(GC.Acquisitions.Record)
    assert.is_function(GC.Acquisitions.Allocate)
    assert.is_function(GC.SellPositions.Build)
    assert.is_function(GC.SellPositions.BuildPostPlan)
    assert.is_function(GC.SellPositions.BuildRepostPlan)
    assert.is_function(GC.PostQueue.Build)
    assert.is_function(GC.PostQueue.Without)
    assert.is_function(GC.SellViewModel.Filter)
    assert.is_function(GC.PurchaseCapture.Init)
    assert.is_function(GC.DealMath.Evaluate)
    assert.is_function(GC.SniperDecision.Evaluate)
    assert.is_function(GC.slashHandlers.sniper)
    assert.is_function(GC.Sniper.Toggle)
    -- Regression: `/gc sniper` was once assigned twice in Core/Init.lua -- a diagnostic
    -- handler added later for the commodity purchase path (now `/gc purchase`) silently
    -- overwrote this one, so the command stopped toggling the window at all. Route the
    -- call through a spy rather than only checking both exist, so a future duplicate
    -- assignment of the same key fails here too.
    do
      local toggleCalls = 0
      local realToggle = GC.Sniper.Toggle
      GC.Sniper.Toggle = function(...) toggleCalls = toggleCalls + 1 return realToggle(...) end
      GC.slashHandlers.sniper()
      -- Plan 3e: OnSlash hands a handler the rest of the line. A word with text after it, in any
      -- case, still reaches the same handler; retail's commands take no argument and ignore it.
      GC.OnSlash("  SNIPER  now please ")
      GC.Sniper.Toggle = realToggle
      assert.equal(2, toggleCalls)
    end
    -- A word GoldCap does not know prints the help: the version, then one line per command this
    -- game has, each with what it does (owner 2026-11-06: one line of names broke mid-command and
    -- named seven). A command whose file this TOC does not load has no line: disenchant, route and
    -- minimap are retail's. Every line names a command that answers; diagnostics stay off it.
    do
      local headers, lines = {}, {}
      local realPrint, realGlobalPrint = GC.Print, _G.print
      GC.Print = function(msg) headers[#headers + 1] = msg end
      _G.print = function(msg) lines[#lines + 1] = msg end
      GC.OnSlash("nonsense")
      GC.Print, _G.print = realPrint, realGlobalPrint
      assert.equal(1, #headers)
      assert.falsy(headers[1]:find("@", 1, true))
      local shown = {}
      for _, line in ipairs(lines) do
        local command, what = line:match("/gc (%a+)|r: (.+)$")
        assert.truthy(command, line)
        assert.is_function(GC.slashHandlers[command], command)
        assert.truthy(#what > 0)
        shown[command] = true
      end
      local retail = tocPath == "GoldCap/GoldCap.toc"
      for _, command in ipairs({ "sniper", "sales", "ledger", "companion", "import", "status", "welcome", "reset" }) do
        assert.truthy(shown[command], command)
      end
      assert.equal(retail, shown.disenchant == true)
      assert.is_true(shown.minimap == true) -- the minimap button is on both games
      assert.equal(retail, shown.route == true)
      for _, diagnostic in ipairs({ "forever", "sell", "board", "purchase", "taint", "buy", "buywait", "craft", "sellstate" }) do
        assert.falsy(shown[diagnostic], diagnostic)
      end
    end
    assert.is_function(GC.SettingsUI.Toggle)
    -- `/goldcap reset` is the way back to a window that has ended up somewhere unreachable --
    -- the button that does the same job lives inside the window it would rescue. Both go
    -- through this one export, so the pair is pinned here like every other cross-file contract.
    assert.is_function(GC.slashHandlers.reset)
    assert.is_function(GC.SettingsUI.ResetWindow)
    -- `/gc buy`: diagnostics for the BUY tab's run/attempt state, the same
    -- guard-then-dispatch shape Core/Init.lua uses for `/gc sell` and `/gc board`.
    assert.is_function(GC.slashHandlers.buy)
    assert.is_function(GC.Buy.DebugPrint)
    -- `/gc purchase`: diagnostics for the commodity purchase path, same shape again.
    assert.is_function(GC.slashHandlers.purchase)
    assert.is_function(GC.Sniper.DebugPurchase)

    -- Batch 5: RESET WINDOW (UI/SettingsFrame.lua) reads the live default straight off
    -- SniperFrame.lua's own WIN table via this export, instead of a mirrored constant that can
    -- (and did) go stale -- pin the real default here so a future change to WIN.FRAME_WIDTH/
    -- HEIGHT is caught the same way loadorder catches every other cross-file contract.
    assert.same({ 720, 600 }, { GC.Sniper.DefaultWindowSize() })

    -- exercise real frame construction through the stubbed CreateFrame
    assert.has_no.errors(function() GC.Sniper.Toggle() end)
    -- T10: GC.Sniper.Toggle() above publishes _G.GoldCapSniperFrame (see the CreateFrame stub's
    -- own comment) -- GC.SettingsUI.Toggle() finds it that way and builds+shows the settings
    -- overlay on this first call, then hides it again on the second (IsShown toggle).
    assert.has_no.errors(function() GC.SettingsUI.Toggle() end)
    assert.has_no.errors(function() GC.SettingsUI.Toggle() end)

    _G.CreateFrame, _G.CreateColor = nil, nil
    _G.GoldCapSniperFrame = nil
    _G.UISpecialFrames = nil
    _G.SlashCmdList = nil
    _G.C_AddOns = nil
    _G.GoldCap_MarketData = nil
    _G.SLASH_GOLDCAP1 = nil
    _G.SLASH_GOLDCAP2 = nil
    _G.hooksecurefunc = nil
    _G.GetTime = nil
    _G.PlaySound = nil
    _G.SOUNDKIT = nil
    _G.C_Timer = nil
    _G.GetCoinTextureString = nil
    _G.C_CurrencyInfo = nil
  end

  it("loads every TOC file in order and wires slash handlers", function()
    runLoadOrderCheck("GoldCap/GoldCap.toc", true)
  end)

  -- Final review M2: nothing committed proved the Forever TOC loads at all without retail's
  -- money global -- only Task 1's isolated coin_text_spec.lua did. GetCoinTextureString,
  -- C_CurrencyInfo and GoldCap_MarketData are all absent in WoW: Forever (probed 2026-09-24;
  -- the Camelot TOC omits Data/MarketData.lua by design -- see camelot_toc_spec.lua), and this
  -- runs the exact same load-and-wire assertions against that TOC with all three nil.
  it("loads the Forever TOC and wires slash handlers with no money global and no price snapshot", function()
    assert.is_nil(_G.GoldCap_MarketData)
    runLoadOrderCheck("GoldCap/GoldCap_Camelot.toc", false)
  end)
end)
