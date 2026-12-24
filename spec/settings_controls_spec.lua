local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- Loads UI/SettingsFrame.lua standalone (like sell_widget_behavior_spec.lua loads
-- the Sell view) against a minimal fake Theme -- this spec is about the controls
-- (pill toggle / segmented duration / slider thumb), not the panel layout Task 4 already
-- covers via loadorder_spec.lua's real-Theme construction pass.
describe("Settings controls", function()
  local GC
  local refreshRailActiveCalls, settingsChangedCalls

  -- Same recording double shape as soldframe_spec.lua/sell_widget_behavior_spec.lua's own
  -- region() -- `.points`/`.scripts`/`.variant`/`.label` are bookkeeping the double alone
  -- defines; production code never reads them back (ui_widget_field_spec.lua's DOUBLE_ONLY
  -- guard covers the same rule for SoldFrame and the Sell view).
  local function region(kind, parent)
    local r = { __frame = true, kind = kind, parent = parent, shown = true, points = {},
                scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = r end
    function r:SetPoint(point, relative, relativePoint, x, y)
      self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    end
    function r:ClearAllPoints() self.points = {} end
    function r:SetAllPoints(rel) self.points[#self.points + 1] = { "ALL", rel } end
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetWidth() return self.width or 0 end
    function r:GetHeight() return self.height or 0 end
    function r:SetJustifyH(j) self.justify = j end
    function r:SetWordWrap(v) self.wordWrap = v end
    function r:SetNonSpaceWrap(v) self.nonSpaceWrap = v end
    function r:SetText(t) self.textValue = t end
    function r:GetText() return self.textValue or "" end
    function r:SetLabel(t) self.label = t end
    function r:SetVariant(v) self.variant = v end
    function r:SetTextColor(...) self.colorValue = { ... } end
    function r:SetColorTexture(...) self.colorTexture = { ... } end
    function r:SetTexture(f) self.texture = f end
    function r:SetTexCoord() end
    function r:SetTextureSliceMargins(...) self.sliceMargins = { ... } end
    function r:SetVertexColor(...) self.vertexColor = { ... } end
    -- M10: the pill toggle's hover wash is a HIGHLIGHT-layer texture with an additive blend
    -- (Theme.Button's own hover precedent), built synchronously in makeToggle.
    function r:SetBlendMode(m) self.blendMode = m end
    function r:SetFont(...) self.font = { ... } end
    function r:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
    function r:SetSpacing(s) self.spacing = s end
    -- T6: mirrors the real WidgetAPI (Show/Hide dispatch OnShow/OnHide) -- SettingsFrame.lua's
    -- rail-gear wiring only runs off those events, not off build()'s own state, so a fake that
    -- flipped `.shown` without firing them would leave that wiring untestable here.
    function r:Show()
      self.shown = true
      if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function r:Hide()
      self.shown = false
      if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function r:IsShown() return self.shown end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:EnableMouse() end
    function r:EnableKeyboard() end
    function r:SetPropagateKeyboardInput() end
    function r:SetFrameStrata(s) self.strata = s end
    -- The overlay derives its own frame LEVEL off the Sniper window's rather than pinning a
    -- strata (see UI/SettingsFrame.lua's raiseLevel), so the double has to answer both.
    function r:GetFrameLevel() return self.level or 1 end
    function r:SetFrameLevel(level) self.level = level end
    function r:SetScript(name, fn)
      -- Real CheckButtons flip their own checked state BEFORE OnClick fires (documented
      -- WidgetAPI behavior) -- production's bindCheckbox reads self:GetChecked() inside its
      -- OnClick to decide the new stored value, so the double has to replicate that ordering
      -- or a simulated click here would read the state from before the click.
      if name == "OnClick" and self.kind == "CheckButton" then
        self.scripts[name] = function(...)
          self.checked = not self.checked
          return fn(...)
        end
      else
        self.scripts[name] = fn
      end
    end
    -- M9: HookScript must CHAIN with whatever script is already stored, not replace it -- the
    -- real WidgetAPI runs every hook after the frame's own SetScript handler, so a fake that
    -- overwrote here would silently discard SettingsFrame.lua's OnShow refresh loop the moment
    -- the gear-tint HookScript (T6, below) got wired onto the same event.
    function r:HookScript(name, fn)
      local prev = self.scripts[name]
      self.scripts[name] = function(...)
        if prev then prev(...) end
        return fn(...)
      end
    end
    function r:CreateTexture(_, layer) local t = region("Texture", self); t.layer = layer; return t end
    function r:CreateFontString(_, layer) local t = region("FontString", self); t.layer = layer; return t end
    function r:RegisterForClicks() end
    function r:SetAutoFocus() end
    function r:SetMaxLetters(n) self.maxLetters = n end
    -- The real WidgetAPI fires OnEditFocusLost synchronously from ClearFocus, and this whole
    -- screen is built on that ordering: Enter and Escape both clear focus, and the commit lives
    -- in the focus-lost script (SettingsFrame.lua's bindNumberField). A fake that just dropped
    -- a flag would let Escape look like it abandoned an edit that production would have saved.
    function r:ClearFocus()
      self.focused = false
      if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function r:SetFocus()
      self.focused = true
      if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    function r:HasFocus() return self.focused == true end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked end
    function r:SetCheckedTexture() end
    function r:SetOrientation(o) self.orientation = o end
    function r:SetMinMaxValues(a, b) self.min, self.max = a, b end
    function r:SetValueStep(s) self.step = s end
    function r:SetObeyStepOnDrag() end
    function r:SetThumbTexture(t) self.thumb = t end
    function r:SetValue(v) self.value = v end
    function r:GetValue() return self.value or 0 end
    function r:SetScrollChild(child) self.scrollChild = child end
    -- FontString:GetStringHeight as the client answers it: 14px a line, a line holding 6px a
    -- character, the text wrapped to the string's own width when it wraps and has one.
    if kind == "FontString" then
      function r:GetStringHeight()
        local n = #(self.textValue or "")
        if n == 0 then return 0 end
        if self.wordWrap and (self.width or 0) > 0 then return math.ceil(n * 6 / self.width) * 14 end
        return 14
      end
      -- ...and GetUnboundedStringWidth the same way: the text on one line, 6px a character.
      function r:GetUnboundedStringWidth() return #(self.textValue or "") * 6 end
    end
    return r
  end

  local function fakeTheme()
    return {
      MEDIA = "",
      FONT_MONO = "mono",
      RAIL_W = 76,
      color = { bg = { 0.05, 0.05, 0.07 }, panel = { 0.08, 0.09, 0.11 }, panelHi = { 0.10, 0.11, 0.14 },
                border = { 1, 1, 1, 0.06 }, gold = { 0.83, 0.64, 0.22 }, goldHi = { 0.91, 0.76, 0.35 },
                fg = { 0.92, 0.91, 0.89 }, fgDim = { 0.55, 0.54, 0.52 },
                amber = { 0.96, 0.77, 0.41 } },
      pad = { xs = 4, s = 8, m = 12, l = 16 },
      Scale = function() return 1 end,
      SetScale = function() end,
      OnRescale = function() end,
      Panel = function(parent) return region("Frame", parent) end,
      Card = function(parent) return region("Frame", parent) end,
      Label = function(parent) return region("FontString", parent) end,
      Num = function(parent) return region("FontString", parent) end,
      Button = function(parent, _, rounded) local b = region("Button", parent); b.rounded = rounded; return b end,
      SlicedTexture = function(parent, layer) local t = region("Texture", parent); t.layer = layer; return t end,
      ShapeTexture = function(parent, layer) local t = region("Texture", parent); t.layer = layer; return t end,
      Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
      -- Every numeric field/toggle wires a hover explanation through this -- the double just
      -- has to hand back something SOMETHING can call, not pick a real side (that geometry is
      -- theme_tooltip_anchor_spec.lua's job against the real Theme.lua).
      TooltipAnchor = function() return "ANCHOR_RIGHT" end,
    }
  end

  -- Depth-first walk of the recording double's children, for the two lookup helpers below --
  -- production code never reads `.children`, only this spec does (same as soldframe_spec.lua's
  -- own traversal helpers).
  local function walk(node, visit)
    visit(node)
    for _, child in ipairs(node.children or {}) do walk(child, visit) end
  end

  local function segmentsOf(panel)
    local found = {}
    walk(panel, function(node)
      if node.kind == "Button" and (node.label == "12H" or node.label == "24H" or node.label == "48H") then
        found[node.label] = node
      end
    end)
    return found
  end

  -- A row's toggle is built (and appended to the card's children) immediately before its own
  -- label -- toggleRow in SettingsFrame.lua calls makeToggle() then Theme.Label() in that
  -- order -- so the label's immediately-preceding sibling is its own toggle, not the other
  -- toggle row sharing the same card parent.
  local function toggleOf(panel, rowLabelText)
    local labelNode
    walk(panel, function(node)
      if node.kind == "FontString" and node.textValue == rowLabelText then labelNode = node end
    end)
    assert.is_not_nil(labelNode, "no row label " .. tostring(rowLabelText))
    local siblings = labelNode.parent.children
    local labelIndex
    for i, child in ipairs(siblings) do
      if child == labelNode then labelIndex = i end
    end
    local toggle = siblings[labelIndex - 1]
    assert.is_not_nil(toggle and toggle.knob and toggle.checkButton,
      "no toggle immediately before row label " .. tostring(rowLabelText))
    return toggle
  end

  local function cardTitles(panel)
    local titles = {}
    walk(panel, function(node)
      if node.kind == "FontString" and node.textValue then titles[node.textValue] = true end
    end)
    return titles
  end

  local function buttonLabeled(panel, text)
    local found
    walk(panel, function(node)
      if node.kind == "Button" and node.label == text then found = node end
    end)
    return found
  end

  -- The card frame itself, found via its own title FontString's parent -- both left cards now
  -- carry a same-labeled DEFAULTS button, so a test that means ONE card's button needs the
  -- card handle to scope the lookup rather than buttonLabeled's whole-panel walk.
  local function cardByTitle(panel, titleText)
    local found
    walk(panel, function(node)
      if node.kind == "FontString" and node.textValue == titleText then found = node.parent end
    end)
    assert.is_not_nil(found, "no card titled " .. tostring(titleText))
    return found
  end

  local function buttonIn(cardFrame, text)
    for _, child in ipairs(cardFrame.children) do
      if child.kind == "Button" and child.label == text then return child end
    end
    return nil
  end

  -- A numeric field's editbox: fieldRow builds the box immediately before its own label (same
  -- construction order toggleOf's own comment describes for toggleRow), so the label's
  -- immediately-preceding sibling is its field box, carrying `.editBox` per makeEditBox.
  local function fieldOf(panel, rowLabelText)
    local labelNode
    walk(panel, function(node)
      if node.kind == "FontString" and node.textValue == rowLabelText then labelNode = node end
    end)
    assert.is_not_nil(labelNode, "no row label " .. tostring(rowLabelText))
    local siblings = labelNode.parent.children
    local labelIndex
    for i, child in ipairs(siblings) do
      if child == labelNode then labelIndex = i end
    end
    local box = siblings[labelIndex - 1]
    assert.is_not_nil(box and box.editBox, "no field box immediately before row label " .. tostring(rowLabelText))
    return box
  end

  -- The overlay panel itself. Module-level `panel` inside SettingsFrame.lua isn't reachable
  -- from a spec any other way, and it can no longer be picked out of the window's children by
  -- its strata: it deliberately pins none now (it wins on frame LEVEL inside its parent's
  -- strata -- see raiseLevel there, and spec/sniper_window_layering_spec.lua for why). The
  -- upvalue is exact where a shape match was only ever a guess.
  local function settingsPanel()
    for i = 1, math.huge do
      local name, value = debug.getupvalue(GC.SettingsUI.Toggle, i)
      if not name then break end
      if name == "panel" then return value end
    end
    error("missing upvalue panel")
  end

  before_each(function()
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    -- Any-method-is-a-no-op stub: the hover explanation wiring (attachExplanation) calls
    -- GameTooltip:SetOwner/AddLine/Show, none of which any test here asserts on -- the content
    -- those calls build is Theme.TooltipAnchor's/GC.DEFAULTS' concern, already covered where
    -- it lives (theme_tooltip_anchor_spec.lua, this file's DEFAULTS-button tests below).
    _G.GameTooltip = setmetatable({}, { __index = function() return function() end end })
    GC = { db = { settings = { sniper = {
      maxCapitalShare = 0.1, minimumProfitCopper = 10000, minimumRoi = 0.15,
      dumpTrendPct = 40, spikeTrendPct = 30, wallAbsorbHours = 2, sound = true, auto = false,
      postDuration = 2, maxQuantity = 200,
    } } } }
    -- Read by defaultLine/boolDefaultLine (the tooltip's line 3) and by each left card's own
    -- DEFAULTS button -- deliberately different from the "current value" fixture above so a
    -- test can tell a freshly-reset field apart from one that merely never changed.
    GC.DEFAULTS = { settings = { sniper = {
      maxCapitalShare = 0.05, minimumProfitCopper = 50000, minimumRoi = 0.10,
      dumpTrendPct = 10, spikeTrendPct = 30, wallAbsorbHours = 2, sound = true, auto = false,
      overcut = true, postDuration = 2, maxQuantity = 200, lowestQuality = 1,
    } } }
    GC.Theme = fakeTheme()
    -- T7: RefreshRailActive is GC.Sniper's own export (SniperFrame.lua, right after setView) --
    -- SettingsFrame.lua's OnHide calls it to re-apply the active tab's Disable() on close. The
    -- fake just counts calls; which tab it would restore is SniperFrame.lua's own concern,
    -- covered by SniperFrame's specs, not this one.
    refreshRailActiveCalls = 0
    settingsChangedCalls = 0
    GC.Sniper = {
      DefaultWindowSize = function() return 720, 600 end,
      RefreshRailActive = function() refreshRailActiveCalls = refreshRailActiveCalls + 1 end,
      OnSettingsChanged = function() settingsChangedCalls = settingsChangedCalls + 1 end,
    }
    _G.GoldCapSniperFrame = region("Frame")
    -- T6: SettingsFrame.lua reads the gear off sniperFrame.rail.gear (SniperFrame.lua's own
    -- `f.rail = rail`, ~:5153) -- a plain region("Button") already records SetVariant calls
    -- into `.variant`, same as every other fake button in this file.
    -- T7: `.buttons` mirrors Theme.Rail's own shape (rail.buttons.deals/sell/sold) -- region's
    -- Enable/Disable already record `.enabled`, same double every other fake button in this
    -- file uses.
    _G.GoldCapSniperFrame.rail = {
      gear = region("Button"),
      buttons = { deals = region("Button"), sell = region("Button"), sold = region("Button") },
    }
    -- The real engine, for the one thing the panel takes from it: the bound on "Max units per
    -- buy". A stubbed constant would let the field and the engine drift apart unseen.
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    -- The nine skins' defs, which the Skin row names and tints its menu from.
    helper.loadModule("UI/Kit/Tokens.lua", GC)
    helper.loadModule("UI/Kit/Skins.lua", GC)
    -- The deal sound's choices and names, which its row offers (UI/DealSound.lua).
    helper.loadModule("UI/DealSound.lua", GC)
    helper.loadModule("UI/SettingsFrame.lua", GC)
  end)

  after_each(function()
    _G.CreateFrame = nil
    _G.GoldCapSniperFrame = nil
    _G.GameTooltip = nil
  end)

  it("paints the current auction duration as the active segment and switches on click", function()
    GC.db.settings.sniper.postDuration = 2 -- 24h, see SettingsFrame.lua's storedDurationIndex
    GC.SettingsUI.Toggle()
    local seg = segmentsOf(_G.GoldCapSniperFrame)
    assert.equal("active", seg["24H"].variant)
    assert.equal("ghost", seg["12H"].variant)
    assert.equal("ghost", seg["48H"].variant)

    seg["48H"].scripts.OnClick(seg["48H"])

    assert.equal(3, GC.db.settings.sniper.postDuration) -- postDuration 3 == 48h
    assert.equal("active", seg["48H"].variant)
    assert.equal("ghost", seg["24H"].variant)
  end)

  -- WoW: Forever's own auction house offers 2/8/24-hour listings, not retail's 12/24/48
  -- (Auctionator 339's Source_Forever/Constants.lua; Blizzard's own Forever window shows
  -- "8 Hours", "2 Hours"). The wire value C_AuctionHouse.PostCommodity/PostItem take is the
  -- same index (1/2/3) either way -- only the hour label a player reads was wrong.
  describe("in WoW: Forever", function()
    local function segmentsOfHours(panel, labels)
      local found = {}
      walk(panel, function(node)
        if node.kind == "Button" then
          for _, label in ipairs(labels) do
            if node.label == label then found[label] = node end
          end
        end
      end)
      return found
    end

    before_each(function()
      helper.loadModule("Core/Game.lua", GC)
      -- Task S: the Forever branch of the settings panel reads GC.Util.CoinText (the min-profit
      -- field's tooltip default) and GC.ForeverDeals.MinimumProfit/.C (the field's own effective
      -- value and its built-in default) -- neither loaded by the outer before_each above, which
      -- only needs SniperDecision for the retail-shaped fields.
      helper.loadModule("Core/Util.lua", GC)
      helper.loadModule("Core/ForeverDeals.lua", GC)
      -- LOOT: the farm session's settings card reads its defaults and basis (Core/ForeverFarm.lua).
      for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua" }) do
        helper.loadModule(f, GC)
      end
      _G.GetBuildInfo = function() return "1.60.1", "69977", "Sep 23 2026", 16001 end
    end)

    it("builds LOOT: the card on until turned off, its worth typed as money, and gold an hour's basis", function()
      GC.SettingsUI.Toggle()
      local t = toggleOf(_G.GoldCapSniperFrame, "Card for valuable loot")
      assert.equal("RIGHT", t.knob.points[1][1])
      t.checkButton.scripts.OnClick(t.checkButton)
      assert.is_false(GC.db.settings.sniper.lootCard)
      local box = fieldOf(_G.GoldCapSniperFrame, "Card for one item worth")
      assert.equal("1g", box.editBox:GetText())
      box.editBox:SetText("50s")
      box.editBox.scripts.OnEditFocusLost(box.editBox)
      assert.equal(5000, GC.db.settings.sniper.lootCardMin)
      local loot = cardByTitle(_G.GoldCapSniperFrame, "LOOT")
      local vendor = buttonIn(loot, "VENDOR")
      vendor.scripts.OnClick(vendor)
      assert.equal("vendor", GC.db.settings.sniper.farmBasis)
      local best = buttonIn(loot, "BEST")
      best.scripts.OnClick(best)
      assert.is_nil(GC.db.settings.sniper.farmBasis)
    end)

    it("turns the farm window on and off from LOOT, off until then", function()
      local asked = {}
      GC.FarmMini = { SetOn = function(on) asked[#asked + 1] = on end }
      GC.SettingsUI.Toggle()
      local t = toggleOf(_G.GoldCapSniperFrame, "Farm window")
      assert.is_false(t.checkButton:GetChecked())
      t.checkButton.scripts.OnClick(t.checkButton)                -- the box flips itself, as the client's does
      assert.is_true(GC.db.settings.sniper.farmMini)
      t.checkButton.scripts.OnClick(t.checkButton)
      assert.is_false(GC.db.settings.sniper.farmMini)
      assert.same({ true, false }, asked)
      GC.FarmMini = nil
    end)

    it("turns sharing farm sessions on and off from LOOT, and the card's DEFAULTS leaves it alone", function()
      local share = false
      GC.FarmClient = { Share = function() return share end, SetShare = function(on) share = on end }
      GC.SettingsUI.Toggle()
      local t = toggleOf(_G.GoldCapSniperFrame, "Share farm sessions")
      assert.is_false(t.checkButton:GetChecked())
      t.checkButton.scripts.OnClick(t.checkButton)
      assert.is_true(share)
      t.checkButton.scripts.OnClick(t.checkButton)
      assert.is_false(share)
      assert.is_nil(GC.db.settings.sniper.farmShare)
      GC.FarmClient = nil
    end)

    after_each(function() _G.GetBuildInfo = nil end)

    it("builds no VENDOR card", function()
      GC.SettingsUI.Toggle()
      assert.is_nil(cardTitles(_G.GoldCapSniperFrame)["VENDOR"])
    end)

    it("labels the three segments 2H/8H/24H instead of 12H/24H/48H", function()
      GC.db.settings.sniper.postDuration = 2
      GC.SettingsUI.Toggle()
      local seg = segmentsOfHours(_G.GoldCapSniperFrame, { "2H", "8H", "24H" })
      assert.is_not_nil(seg["2H"])
      assert.is_not_nil(seg["8H"])
      assert.is_not_nil(seg["24H"])
      assert.equal("active", seg["8H"].variant) -- postDuration 2 == the middle tier
      assert.equal("ghost", seg["2H"].variant)
      assert.equal("ghost", seg["24H"].variant)
    end)

    it("still writes the same wire value (1/2/3) a click always did -- only the label changed",
      function()
        GC.SettingsUI.Toggle()
        local seg = segmentsOfHours(_G.GoldCapSniperFrame, { "2H", "8H", "24H" })
        seg["8H"].scripts.OnClick(seg["8H"])
        assert.equal(2, GC.db.settings.sniper.postDuration)
        seg["2H"].scripts.OnClick(seg["2H"])
        assert.equal(1, GC.db.settings.sniper.postDuration)
        seg["24H"].scripts.OnClick(seg["24H"])
        assert.equal(3, GC.db.settings.sniper.postDuration)
      end)

    -- Task S (V2: widened to Post above the cheapest): only what a Forever code path actually
    -- reads shows -- RISK CHECKS (dumpTrendPct/spikeTrendPct/wallAbsorbHours, retail Evaluate-only),
    -- Min return per buy % (minimumRoi, same reader), capStopAndOpen (no Forever cap row ever
    -- exists, Core/Caps.lua) and Post above the cheapest (overcut: the candidate it needs comes
    -- from marketStats.p25/reach, and GC.ForeverScan.ValueFor never forwards a p25 or a reach
    -- figure, so the toggle has no effect there) are gone outright, not merely hidden behind
    -- something else -- and nothing they left behind leaves a gap: DISPLAY still follows
    -- AUTOMATION & ALERTS with no card-shaped hole where RISK CHECKS was.
    it("hides RISK CHECKS, Min return per buy %, the live-price-cap toggle and Post above the cheapest, with no gap left behind",
      function()
        GC.SettingsUI.Toggle()
        local titles = cardTitles(_G.GoldCapSniperFrame)
        assert.is_true(titles["WHAT COUNTS AS A DEAL"])
        assert.is_nil(titles["RISK CHECKS"])
        assert.is_true(titles["POSTING"])
        assert.is_true(titles["AUTOMATION & ALERTS"])
        assert.is_true(titles["DISPLAY"])

        local labels = {}
        walk(_G.GoldCapSniperFrame, function(node)
          if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
        end)
        assert.is_nil(labels["Min return per buy %"])
        assert.is_nil(labels["Dump-trend cap %"])
        assert.is_nil(labels["Spike-trend threshold %"])
        assert.is_nil(labels["Wall absorb window (hours)"])
        assert.is_nil(labels["Stop and open the buy window on your price"])
        assert.is_nil(labels["Post above the cheapest"])

        -- Reachable in Forever (see SettingsFrame.lua's own comments on each): still built.
        assert.is_true(labels["COMMODITIES: min profit per buy"])
        assert.is_true(labels["ITEMS: min profit per item"])
        assert.is_nil(labels["Min profit per buy"])
        assert.is_true(labels["Max wallet per buy %"])
        assert.is_true(labels["Max units per buy"])
        assert.is_true(labels["Duration"])
        assert.is_true(labels["Buy cap (% of usual price)"])
        assert.is_true(labels["Sound on SAFE deal"])
        assert.is_true(labels["Auto-scan on next AH visit"])
        assert.is_true(labels["Mouse wheel on the buy window"])
      end)

    -- Followed groups (plan 2026-10-22, task 12): the cancel threshold is retail only, and the
    -- POSTING card keeps its two rows there. So is the default price (2026-10-25).
    it("Forever POSTING has no cancel threshold row and no default price", function()
      GC.SettingsUI.Toggle()
      local labels = {}
      walk(_G.GoldCapSniperFrame, function(node)
        if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
      end)
      assert.is_nil(labels["Min. undercut to cancel (%)"])
      assert.is_nil(labels["Default price"])
      -- Duration, the buy cap, the slow-seller switch, and the one that lowers a price.
      assert.equal(24 + 4 * 26 + 6, cardByTitle(_G.GoldCapSniperFrame, "POSTING").height)
      assert.is_true(labels["Post slow sellers for 24 h"])
      assert.is_true(labels["Lower the price of gear that keeps coming back"])
    end)

    -- Not in GC.DEFAULTS, so an unset save shows it on (as the code reads it) until it is turned off.
    it("the slow-seller switch is on until turned off", function()
      assert.is_nil(GC.db.settings.sniper.foreverSlowSellers24h)
      GC.SettingsUI.Toggle()
      local card = cardByTitle(_G.GoldCapSniperFrame, "POSTING")
      local toggle = toggleOf(card, "Post slow sellers for 24 h")
      assert.is_true(toggle.checkButton:GetChecked())
      -- Its default line, on the hover the row's label and switch share.
      local lines = {}
      _G.GameTooltip = setmetatable({ AddLine = function(_, text) lines[#lines + 1] = text end },
        { __index = function() return function() end end })
      toggle.scripts.OnEnter(toggle)
      assert.equal("Default: on", lines[#lines])
      toggle.checkButton.scripts.OnClick(toggle.checkButton)
      assert.is_false(GC.db.settings.sniper.foreverSlowSellers24h)
      toggle.checkButton.scripts.OnClick(toggle.checkButton)
      assert.is_true(GC.db.settings.sniper.foreverSlowSellers24h)
    end)

    -- SELL's prices follow it at once, where the tab is built.
    it("the switch that lowers a price is on until turned off, and SELL prices by it at once", function()
      local composed, rendered = 0, 0
      GC.SellCompose = { Positions = function() composed = composed + 1 end }
      GC.SellView = { attached = function() return true end, render = function() rendered = rendered + 1 end }
      GC.SettingsUI.Toggle()
      local toggle = toggleOf(cardByTitle(_G.GoldCapSniperFrame, "POSTING"), "Lower the price of gear that keeps coming back")
      assert.is_true(toggle.checkButton:GetChecked())
      toggle.checkButton.scripts.OnClick(toggle.checkButton)
      assert.is_false(GC.db.settings.sniper.foreverLowerReturned)
      assert.same({ 1, 1 }, { composed, rendered })
    end)

    -- The note is a row of its own: three lines at the 640 minimum, and Max units per buy under
    -- them rather than drawn over the third.
    it("moves Max units per buy under the vendor-wallet note, however many lines it takes", function()
      GC.SettingsUI.Toggle()
      local card = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
      card.width = 256
      card.scripts.OnSizeChanged(card, 256, card.height)
      -- The note follows "Max gold per buy", the row under Max wallet per buy % since the player's
      -- own per-buy cap joined it (Discord 2026-12-11).
      local wallet, note, units
      for _, child in ipairs(card.children) do
        if child.kind == "FontString" and child.textValue == "Max gold per buy" then wallet = child end
        if child.kind == "FontString" and child.textValue
            and child.textValue:find("At 5% or more", 1, true) then note = child end
        if child.kind == "FontString" and child.textValue == "Max units per buy" then units = child end
      end
      assert.equal(256 - 2 * 12, note.width)
      local lines = note:GetStringHeight() / 14
      assert.is_true(lines > 1)
      local function topOf(node)
        for _, p in ipairs(node.points) do if p[1] == "TOPLEFT" then return p[3] end end
      end
      assert.equal(topOf(wallet) - 26, topOf(note))
      assert.equal(topOf(note) - (lines * 14 + 6), topOf(units))
    end)

    it("shows the vendor-wallet carve-out as a grey note under Max wallet per buy %", function()
      GC.SettingsUI.Toggle()
      local labels = {}
      walk(_G.GoldCapSniperFrame, function(node)
        if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
      end)
      assert.is_true(labels["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."])
    end)

    describe("the Forever min-profit fields, one a DEALS board", function()
      local COMMODITIES, ITEMS = "COMMODITIES: min profit per buy", "ITEMS: min profit per item"

      it("show what GC.ForeverDeals.MinimumProfit would actually apply, not retail's own field",
        function()
          -- minimumProfitCopper at retail's own shipped default (50000) and neither Forever key
          -- ever touched: the built-in 20c applies to both.
          GC.db.settings.sniper.minimumProfitCopper = 50000
          GC.db.settings.sniper.foreverMinimumProfitCopper = nil
          GC.db.settings.sniper.foreverCommodityMinimumProfitCopper = nil
          GC.SettingsUI.Toggle()
          assert.equal("20c", fieldOf(_G.GoldCapSniperFrame, COMMODITIES).editBox:GetText())
          assert.equal("20c", fieldOf(_G.GoldCapSniperFrame, ITEMS).editBox:GetText())
        end)

      it("each saves its own key, and neither moves the other nor retail's", function()
        GC.db.settings.sniper.minimumProfitCopper = 30000
        GC.SettingsUI.Toggle()
        local items = fieldOf(_G.GoldCapSniperFrame, ITEMS)
        items.editBox:SetText("40s")
        items.editBox.scripts.OnEditFocusLost(items.editBox)
        assert.equal(4000, GC.db.settings.sniper.foreverMinimumProfitCopper)
        assert.is_nil(GC.db.settings.sniper.foreverCommodityMinimumProfitCopper)
        assert.equal("20c", fieldOf(_G.GoldCapSniperFrame, COMMODITIES).editBox:GetText())
        local commodities = fieldOf(_G.GoldCapSniperFrame, COMMODITIES)
        commodities.editBox:SetText("5c")
        commodities.editBox.scripts.OnEditFocusLost(commodities.editBox)
        assert.equal(5, GC.db.settings.sniper.foreverCommodityMinimumProfitCopper)
        assert.equal(4000, GC.db.settings.sniper.foreverMinimumProfitCopper)
        assert.equal(30000, GC.db.settings.sniper.minimumProfitCopper)
      end)

      it("each takes the amount as the game says money, and shows it back that way", function()
        GC.SettingsUI.Toggle()
        for label, key in pairs({ [COMMODITIES] = "foreverCommodityMinimumProfitCopper",
            [ITEMS] = "foreverMinimumProfitCopper" }) do
          local eb = fieldOf(_G.GoldCapSniperFrame, label).editBox
          for _, case in ipairs({ { "45s", 4500, "45s" }, { "1g", 10000, "1g" }, { "1g 50s", 15000, "1g 50s" },
              { "4s50c", 450, "4s 50c" }, { "0g", 0, "0c" }, { "50c", 50, "50c" }, { "0", 0, "0c" } }) do
            eb:SetText(case[1])
            eb.scripts.OnEditFocusLost(eb)
            assert.equal(case[2], GC.db.settings.sniper[key], case[1])
            assert.equal(case[3], eb:GetText(), case[1])
          end
          -- What it cannot read leaves the saved amount, and shows it again.
          eb:SetText("lots")
          eb.scripts.OnEditFocusLost(eb)
          assert.equal(0, GC.db.settings.sniper[key])
          assert.equal("0c", eb:GetText())
        end
      end)

      -- Owner, 2026-12-02: "50" made a player's minimum 50g. A bare number is refused here, and
      -- the field says how to type it; every other box keeps reading it as gold.
      it("refuse a bare number, keep what they had and say to type a unit", function()
        local said = {}
        _G.UIErrorsFrame = { AddMessage = function(_, text) said[#said + 1] = text end }
        GC.SettingsUI.Toggle()
        for label, key in pairs({ [COMMODITIES] = "foreverCommodityMinimumProfitCopper",
            [ITEMS] = "foreverMinimumProfitCopper" }) do
          local eb = fieldOf(_G.GoldCapSniperFrame, label).editBox
          eb:SetText("5s")
          eb.scripts.OnEditFocusLost(eb)
          for _, bare in ipairs({ "50", "2", "1.5", " 7 " }) do
            eb:SetText(bare)
            eb.scripts.OnEditFocusLost(eb)
            assert.equal(500, GC.db.settings.sniper[key], bare)
            assert.equal("5s", eb:GetText(), bare)
          end
          for _, case in ipairs({ { "50c", 50 }, { "5s", 500 }, { "1g 50s", 15000 }, { "0c", 0 } }) do
            eb:SetText(case[1])
            eb.scripts.OnEditFocusLost(eb)
            assert.equal(case[2], GC.db.settings.sniper[key], case[1])
          end
        end
        assert.equal(8, #said)
        assert.equal("Type it with a unit: 50c, 5s or 1g", said[1])
        _G.UIErrorsFrame = nil
      end)

      it("name their own DEALS tab in their explanations", function()
        GC.SettingsUI.Toggle()
        local function hover(label)
          local lines = {}
          _G.GameTooltip = setmetatable({ AddLine = function(_, text) lines[#lines + 1] = text end },
            { __index = function() return function() end end })
          local box = fieldOf(_G.GoldCapSniperFrame, label)
          box.scripts.OnEnter(box)
          return lines
        end
        local c = hover(COMMODITIES)
        assert.equal(COMMODITIES, c[1])
        assert.truthy(c[2]:find("On COMMODITIES, skip a buy unless the whole buy", 1, true))
        assert.equal("Default: " .. GC.Util.CoinText(20), c[3])
        local i = hover(ITEMS)
        assert.truthy(i[2]:find("On ITEMS, skip an item unless the one piece", 1, true))
        assert.equal("Default: " .. GC.Util.CoinText(20), i[3])
      end)

      it("a card DEFAULTS click un-sets both overrides rather than hard-resetting to the built-in 20c",
        function()
          GC.db.settings.sniper.minimumProfitCopper = 30000 -- retail's own, never Forever's
          GC.db.settings.sniper.foreverMinimumProfitCopper = 777
          GC.db.settings.sniper.foreverCommodityMinimumProfitCopper = 5
          GC.SettingsUI.Toggle()

          local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
          local resetBtn = buttonIn(whatCounts, "DEFAULTS")
          resetBtn.scripts.OnClick(resetBtn)

          assert.is_nil(GC.db.settings.sniper.foreverMinimumProfitCopper)
          assert.is_nil(GC.db.settings.sniper.foreverCommodityMinimumProfitCopper)
          assert.equal("20c", fieldOf(_G.GoldCapSniperFrame, ITEMS).editBox:GetText())
          assert.equal("20c", fieldOf(_G.GoldCapSniperFrame, COMMODITIES).editBox:GetText())
        end)

      -- The right column (POSTING, AUTOMATION & ALERTS, DISPLAY) stays the taller from a 360 px card
      -- up, so the scroll content, and the window the owner keeps at about 830 px, is no taller for
      -- what the left one holds. At the narrowest card, where its labels take two lines, the left may
      -- pass it by at most one row (TOOLTIPS' third, 0.61.3): the page scrolls there as it did.
      it("leave the left column no taller than the right, or by one row at the narrowest card", function()
        GC.SettingsUI.Toggle()
        local function columnHeight(titles, width)
          local h = 0
          for i, title in ipairs(titles) do
            local card = cardByTitle(_G.GoldCapSniperFrame, title)
            card.width = width
            card.scripts.OnSizeChanged(card, width, card.height)
            h = h + card.height + (i > 1 and 12 or 0)
          end
          return h
        end
        for _, case in ipairs({ { 256, 26 }, { 360, 0 }, { 440, 0 } }) do
          local width, over = case[1], case[2]
          local left = columnHeight({ "WHAT COUNTS AS A DEAL", "TOOLTIPS", "LOOT" }, width)
          local right = columnHeight({ "POSTING", "AUTOMATION & ALERTS", "DISPLAY" }, width)
          assert.is_true(left <= right + over, ("at %d: left %s, right %s"):format(width, left, right))
        end
      end)

      it("the week's sales have their switch under TOOLTIPS, on until the player turns it off", function()
        GC.SettingsUI.Toggle()
        local t = toggleOf(cardByTitle(_G.GoldCapSniperFrame, "TOOLTIPS"), "Last 7 days' sales")
        assert.is_true(t.checkButton:GetChecked())
        t.checkButton.scripts.OnClick(t.checkButton)
        assert.is_false(GC.db.settings.sniper.tipSales)
        t.checkButton.scripts.OnClick(t.checkButton)
        assert.is_true(GC.db.settings.sniper.tipSales)
      end)

      it("the vendor note has its switch under DISPLAY, which draws the note again as it is clicked", function()
        local seen = {}
        GC.MerchantNote = { Refresh = function() seen[#seen + 1] = GC.db.settings.sniper.vendorNote end }
        GC.SettingsUI.Toggle()
        local t = toggleOf(cardByTitle(_G.GoldCapSniperFrame, "DISPLAY"), "Note at vendors")
        assert.is_true(t.checkButton:GetChecked())
        t.checkButton.scripts.OnClick(t.checkButton)
        t.checkButton.scripts.OnClick(t.checkButton)
        assert.same({ false, true }, seen)
      end)

      it("the gear upgrade line has its switch under TOOLTIPS, on until the player turns it off", function()
        GC.db.settings.sniper.tipUpgrade = nil
        GC.SettingsUI.Toggle()
        local t = toggleOf(_G.GoldCapSniperFrame, "Gear upgrades")
        assert.equal("RIGHT", t.knob.points[1][1])
        t.checkButton.scripts.OnClick(t.checkButton)
        assert.is_false(GC.db.settings.sniper.tipUpgrade)
        t.checkButton.scripts.OnClick(t.checkButton)
        assert.is_true(GC.db.settings.sniper.tipUpgrade)
      end)
    end)
  end)

  -- Players' asks (2026-12-22). The vendor note is WoW: Forever's: retail has the Sell to vendor card.
  it("the profession window panel has its switch under DISPLAY, and retail has none for the vendor note", function()
    local seen = {}
    GC.CraftPanel = { ApplySwitch = function() seen[#seen + 1] = GC.db.settings.sniper.craftWindow end }
    GC.SettingsUI.Toggle()
    local t = toggleOf(cardByTitle(_G.GoldCapSniperFrame, "DISPLAY"), "Profession window panel")
    assert.is_true(t.checkButton:GetChecked())
    t.checkButton.scripts.OnClick(t.checkButton)
    t.checkButton.scripts.OnClick(t.checkButton)
    assert.same({ false, true }, seen)
    assert.is_nil(cardTitles(_G.GoldCapSniperFrame)["Note at vendors"])
  end)

  it("toggle knob follows the checked state and a click flips the setting", function()
    GC.db.settings.sniper.sound = true
    GC.SettingsUI.Toggle()
    local t = toggleOf(_G.GoldCapSniperFrame, "Sound on SAFE deal")
    assert.equal("RIGHT", t.knob.points[1][1])

    t.checkButton.scripts.OnClick(t.checkButton)

    assert.is_false(GC.db.settings.sniper.sound)
    assert.equal("LEFT", t.knob.points[1][1])
  end)

  it("gives the toggle's checkbutton an engine-driven HIGHLIGHT hover wash (M10)", function()
    GC.db.settings.sniper.sound = true
    GC.SettingsUI.Toggle()
    local t = toggleOf(_G.GoldCapSniperFrame, "Sound on SAFE deal")
    local hover
    for _, child in ipairs(t.checkButton.children) do
      if child.layer == "HIGHLIGHT" then hover = child end
    end
    assert.is_not_nil(hover, "no HIGHLIGHT texture on the toggle's checkButton")
    assert.equal("badge.png", hover.texture)
    assert.equal("ADD", hover.blendMode)
    assert.same({ GC.Theme.color.gold[1], GC.Theme.color.gold[2], GC.Theme.color.gold[3], 0.18 }, hover.vertexColor)
  end)

  it("builds the five kit cards (WHAT COUNTS AS A DEAL/RISK CHECKS replacing DEAL THRESHOLDS/SAFETY) and a rounded DONE button", function()
    GC.SettingsUI.Toggle()
    local titles = cardTitles(_G.GoldCapSniperFrame)
    assert.is_true(titles["WHAT COUNTS AS A DEAL"])
    assert.is_true(titles["RISK CHECKS"])
    assert.is_true(titles["POSTING"])
    assert.is_true(titles["AUTOMATION & ALERTS"])
    assert.is_true(titles["DISPLAY"])
    assert.is_nil(titles["DEAL THRESHOLDS"])
    assert.is_nil(titles["SAFETY"])

    local done = buttonLabeled(_G.GoldCapSniperFrame, "DONE")
    assert.is_not_nil(done)
    assert.equal("plaque", done.rounded)
  end)

  it("drops the HOT/GOOD tier fields from the UI entirely", function()
    GC.SettingsUI.Toggle()
    local labels = {}
    walk(_G.GoldCapSniperFrame, function(node)
      if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
    end)
    assert.is_nil(labels["HOT — min discount %"])
    assert.is_nil(labels["HOT — min sold/day"])
    assert.is_nil(labels["GOOD — min discount %"])
    assert.is_nil(labels["GOOD — min sold/day"])
  end)

  it("Min profit/Min return/Max wallet live on WHAT COUNTS AS A DEAL, and the brakes on RISK CHECKS", function()
    GC.SettingsUI.Toggle()
    local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
    local brakes = cardByTitle(_G.GoldCapSniperFrame, "RISK CHECKS")
    assert.is_not_nil(fieldOf(whatCounts, "Min profit per buy (gold)"))
    assert.is_not_nil(fieldOf(whatCounts, "Min return per buy %"))
    assert.is_not_nil(fieldOf(whatCounts, "Max wallet per buy %"))
    assert.is_not_nil(fieldOf(brakes, "Dump-trend cap %"))
    assert.is_not_nil(fieldOf(brakes, "Spike-trend threshold %"))
    assert.is_not_nil(fieldOf(brakes, "Wall absorb window (hours)"))
  end)

  -- 0.43.0 split WoW: Forever's minimum profit a board; retail keeps its one gold row and its key.
  it("retail keeps one Min profit per buy (gold) row, on minimumProfitCopper, and no Forever row", function()
    GC.SettingsUI.Toggle()
    local labels = {}
    walk(_G.GoldCapSniperFrame, function(node)
      if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
    end)
    assert.is_nil(labels["COMMODITIES: min profit per buy"])
    assert.is_nil(labels["ITEMS: min profit per item"])
    local eb = fieldOf(_G.GoldCapSniperFrame, "Min profit per buy (gold)").editBox
    eb:SetText("7")
    eb.scripts.OnEditFocusLost(eb)
    assert.equal(70000, GC.db.settings.sniper.minimumProfitCopper)
    assert.is_nil(GC.db.settings.sniper.foreverMinimumProfitCopper)
    assert.is_nil(GC.db.settings.sniper.foreverCommodityMinimumProfitCopper)
  end)

  -- Task S: retail's own panel is pinned byte-identical in behaviour -- every row this file
  -- built before Task S still builds, none of the Forever-only surfaces leak in, and nothing
  -- silently rides along with a future Forever-only change to this same file.
  it("has no LOOT card on retail", function()
    GC.SettingsUI.Toggle()
    assert.is_nil(cardTitles(_G.GoldCapSniperFrame)["LOOT"])
  end)

  it("[Task S] retail keeps every existing card and row unchanged", function()
    GC.SettingsUI.Toggle()
    local titles = cardTitles(_G.GoldCapSniperFrame)
    assert.is_true(titles["WHAT COUNTS AS A DEAL"])
    assert.is_true(titles["RISK CHECKS"])
    assert.is_true(titles["POSTING"])
    assert.is_true(titles["AUTOMATION & ALERTS"])
    assert.is_true(titles["DISPLAY"])

    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Min profit per buy (gold)"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Min return per buy %"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Max wallet per buy %"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Max units per buy"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Dump-trend cap %"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Spike-trend threshold %"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Wall absorb window (hours)"))
    assert.is_not_nil(fieldOf(_G.GoldCapSniperFrame, "Buy cap (% of usual price)"))
    assert.is_not_nil(toggleOf(_G.GoldCapSniperFrame, "Sound on SAFE deal"))
    assert.is_not_nil(toggleOf(_G.GoldCapSniperFrame, "Auto-scan on next AH visit"))
    assert.is_not_nil(toggleOf(_G.GoldCapSniperFrame, "Post above the cheapest"))
    assert.is_not_nil(toggleOf(_G.GoldCapSniperFrame, "Stop and open the buy window on your price"))

    local labels = {}
    walk(_G.GoldCapSniperFrame, function(node)
      if node.kind == "FontString" and node.textValue then labels[node.textValue] = true end
    end)
    assert.is_nil(labels["Min profit per buy"])
    assert.is_nil(labels["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."])
  end)

  -- Followed groups (plan 2026-10-22, task 12): "cancel only when undercut by more than N%",
  -- a whole percent from 0 to 20. Kept out of GC.DEFAULTS, so an unset save reads 0.
  it("retail POSTING has the cancel threshold row", function()
    GC.SettingsUI.Toggle()
    local posting = cardByTitle(_G.GoldCapSniperFrame, "POSTING")
    -- Duration, Default price and the line under it, Buy cap, the cancel threshold.
    assert.equal(24 + 5 * 26 + 6, posting.height)
    local labels = cardTitles(posting)
    assert.is_nil(labels["Post slow sellers for 24 h"])
    assert.is_nil(labels["Lower the price of gear that keeps coming back"])
    local box = fieldOf(posting, "Min. undercut to cancel (%)")
    assert.equal("0", box.editBox:GetText())
    box.editBox:SetText("25")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(20, GC.db.settings.sniper.cancelUndercutPct)
    box.editBox:SetText("-3")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(0, GC.db.settings.sniper.cancelUndercutPct)
    box.editBox:SetText("5")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(5, GC.db.settings.sniper.cancelUndercutPct)
    -- Its label wraps instead of being cut: it is the card's last row, with room under it.
    local label
    walk(posting, function(node)
      if node.kind == "FontString" and node.textValue == "Min. undercut to cancel (%)" then label = node end
    end)
    assert.is_true(label.wordWrap)
  end)

  -- The seller's default price (owner, 2026-10-25): GOLDCAP, MATCH, UNDERCUT or MARKET, beside its
  -- label while the four fit there, else on lines of their own under it, never cut. Unset is
  -- GoldCap's own, and GOLDCAP writes nothing.
  it("retail POSTING picks the default price, its buttons beside the label or under it", function()
    GC.SettingsUI.Toggle()
    local posting = cardByTitle(_G.GoldCapSniperFrame, "POSTING")
    local label
    walk(posting, function(node)
      if node.kind == "FontString" and node.textValue == "Default price" then label = node end
    end)
    assert.is_not_nil(label)
    local buttons = {}
    for _, text in ipairs({ "GOLDCAP", "MATCH", "UNDERCUT", "MARKET" }) do
      buttons[#buttons + 1] = assert(buttonIn(posting, text), text)
    end
    assert.is_nil(buttonIn(posting, "COST"))
    local function at(node)
      for _, p in ipairs(node.points) do if p[1] == "TOPLEFT" then return p[2], p[3] end end
    end
    assert.equal("active", buttons[1].variant)

    -- Wide: "Default price" (78) and the four (4 x 48 + 3 x 2) fit on its row, at the right edge.
    posting.width = 400
    posting.scripts.OnSizeChanged(posting, 400, posting.height)
    local x, y = at(buttons[1])
    assert.equal(400 - 12 - 198, x)
    assert.equal(-(24 + 26), y)

    -- The 640 minimum: under the label, from the card's left edge, on one line.
    posting.width = 256
    posting.scripts.OnSizeChanged(posting, 256, posting.height)
    x, y = at(buttons[1])
    assert.equal(12, x)
    assert.equal(-(24 + 26 + 24), y)
    x, y = at(buttons[4])
    assert.equal(12 + 3 * 50, x)
    assert.equal(-(24 + 26 + 24), y)

    -- Narrower still: the line breaks, and nothing is drawn past the edge.
    posting.width = 150
    posting.scripts.OnSizeChanged(posting, 150, posting.height)
    x, y = at(buttons[3])
    assert.equal(12, x)
    assert.equal(-(24 + 26 + 24 + 24), y)

    buttons[2].scripts.OnClick(buttons[2])
    assert.equal("match", GC.db.settings.sniper.defaultPrice)
    assert.equal("active", buttons[2].variant)
    assert.equal("ghost", buttons[1].variant)
    buttons[4].scripts.OnClick(buttons[4])
    assert.equal("market", GC.db.settings.sniper.defaultPrice)
    buttons[1].scripts.OnClick(buttons[1])
    assert.is_nil(GC.db.settings.sniper.defaultPrice)
    assert.equal("active", buttons[1].variant)
  end)

  it("minimumRoi field round-trips UI percent 10..200 to a stored fraction 0.10..2.00, clamped at both ends", function()
    GC.db.settings.sniper.minimumRoi = 0.15
    GC.SettingsUI.Toggle()
    local box = fieldOf(_G.GoldCapSniperFrame, "Min return per buy %")
    assert.equal("15", box.editBox:GetText())

    box.editBox:SetText("55")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(0.55, GC.db.settings.sniper.minimumRoi)
    assert.equal("55", box.editBox:GetText())

    -- Below Core/SniperDecision.lua's normalizeConfig floor of 0.10 (10%) -- the box must not
    -- accept anything that floor would just silently re-clamp back up.
    box.editBox:SetText("1")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(0.10, GC.db.settings.sniper.minimumRoi)

    box.editBox:SetText("500")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(2.00, GC.db.settings.sniper.minimumRoi)
  end)

  -- Escape is how a player backs out of a field -- and it committed instead. Its handler clears
  -- focus, clearing focus is what fires the commit, so a number typed and then abandoned was
  -- saved anyway (clamped to the field's range, which is how "999" became a real 200% setting).
  it("Escape abandons a half-typed number instead of saving it", function()
    GC.db.settings.sniper.minimumRoi = 0.15
    GC.SettingsUI.Toggle()
    local box = fieldOf(_G.GoldCapSniperFrame, "Min return per buy %")
    box.editBox:SetFocus()
    box.editBox:SetText("999")

    box.editBox.scripts.OnEscapePressed(box.editBox)

    assert.equal(0.15, GC.db.settings.sniper.minimumRoi)
    assert.equal("15", box.editBox:GetText()) -- and the box shows what is actually stored
    assert.is_false(box.editBox:HasFocus())
  end)

  -- The gold wash that marks the focused field was left painted on every box the player had
  -- ever typed in: makeEditBox wires the tint off on focus loss, and bindNumberField's own
  -- focus-lost script replaces that handler wholesale.
  it("drops the focus tint when the field loses focus", function()
    GC.SettingsUI.Toggle()
    local box = fieldOf(_G.GoldCapSniperFrame, "Min return per buy %")
    -- The rounded fill editBoxBg recolors -- the box's first child, built before its editbox.
    local fill = box.children[1]
    box.editBox:SetFocus()
    assert.same({ 0.83, 0.64, 0.22, 0.25 }, fill.vertexColor) -- gold wash, fakeTheme's palette

    box.editBox:ClearFocus()

    assert.same({ 0.05, 0.05, 0.07, 1 }, fill.vertexColor)
  end)

  -- The ceiling on one purchase was a constant nobody could see or move. It is a field now, and
  -- its bounds are the engine's own: a box that stored 9000 would show a number
  -- SniperDecision.normalizeConfig then quietly cut back to 5000.
  it("Max units per buy lives on WHAT COUNTS AS A DEAL and stores a whole number, 1 to the engine's ceiling", function()
    GC.SettingsUI.Toggle()
    local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
    local box = fieldOf(whatCounts, "Max units per buy")
    assert.is_not_nil(box)
    assert.equal("200", box.editBox:GetText())

    box.editBox:SetText("1800")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(1800, GC.db.settings.sniper.maxQuantity)

    box.editBox:SetText("999999")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(GC.SniperDecision.MAX_QUANTITY_CEILING, GC.db.settings.sniper.maxQuantity)
    assert.equal("5000", box.editBox:GetText())

    box.editBox:SetText("0")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(1, GC.db.settings.sniper.maxQuantity)

    local resetBtn = buttonIn(whatCounts, "DEFAULTS")
    resetBtn.scripts.OnClick(resetBtn)
    assert.equal(200, GC.db.settings.sniper.maxQuantity)
  end)

  -- The lowest item quality DEALS finds under the market: its name between two arrows, the row
  -- built as fieldRow's, Common by default, Poor to Epic, and the card's DEFAULTS puts Common back.
  it("Lowest item quality steps Poor to Epic by its arrows, Common by default", function()
    GC.SettingsUI.Toggle()
    local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
    local labelNode
    walk(whatCounts, function(node)
      if node.kind == "FontString" and node.textValue == "Lowest item quality" then labelNode = node end
    end)
    assert.is_not_nil(labelNode)
    local siblings, control = labelNode.parent.children, nil
    for i, child in ipairs(siblings) do
      if child == labelNode then control = siblings[i - 1] end
    end
    local down, up = buttonIn(control, "<"), buttonIn(control, ">")
    local function shown()
      local text
      walk(control, function(node) if node.kind == "FontString" and node.textValue then text = node.textValue end end)
      return text
    end
    assert.equal("Common", shown())

    local before = settingsChangedCalls
    down.scripts.OnClick(down)
    assert.same({ 0, "Poor", 1 }, { GC.db.settings.sniper.lowestQuality, shown(), settingsChangedCalls - before })
    down.scripts.OnClick(down) -- already the lowest: nothing changed, nothing told
    assert.same({ 0, "Poor", 1 }, { GC.db.settings.sniper.lowestQuality, shown(), settingsChangedCalls - before })
    for _ = 1, 6 do up.scripts.OnClick(up) end
    assert.same({ 4, "Epic" }, { GC.db.settings.sniper.lowestQuality, shown() })

    local resetBtn = buttonIn(whatCounts, "DEFAULTS")
    resetBtn.scripts.OnClick(resetBtn)
    assert.same({ 1, "Common" }, { GC.db.settings.sniper.lowestQuality, shown() })
  end)

  -- Review 2026-09-27: raising "Max wallet per buy %" to get past a "needs 40k" changed nothing
  -- on the board -- the verdicts still carried the gold worked out at the old share, and the
  -- rows holding them stayed out of the background check until the gold itself changed. A
  -- saved change tells the sniper, which throws those verdicts away; an unchanged one does not.
  it("tells the sniper when a saved setting changes, and only then", function()
    GC.SettingsUI.Toggle()
    local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
    local box = fieldOf(whatCounts, "Max wallet per buy %")

    box.editBox:SetText("20")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(0.20, GC.db.settings.sniper.maxCapitalShare)
    assert.equal(1, settingsChangedCalls)

    box.editBox:SetText("20")
    box.editBox.scripts.OnEditFocusLost(box.editBox)
    assert.equal(1, settingsChangedCalls)

    local resetBtn = buttonIn(whatCounts, "DEFAULTS")
    resetBtn.scripts.OnClick(resetBtn)
    assert.equal(2, settingsChangedCalls)
  end)

  -- A player with 2,000g, 2026-12-14, asked for 30 or 40% with a warning that it is a big risk.
  describe("Max wallet per buy % past 20", function()
    local whatCounts, box
    local function warning()
      for _, row in ipairs(whatCounts.rows) do
        local text = row.label.textValue
        if text and text:find("Big risk", 1, true) then return row, text end
      end
    end
    local function type_(text)
      box.editBox:SetText(text)
      box.editBox.scripts.OnEditFocusLost(box.editBox)
    end
    before_each(function()
      GC.SettingsUI.Toggle()
      whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
      box = fieldOf(whatCounts, "Max wallet per buy %")
    end)

    it("takes up to 50, the engine's own most", function()
      type_("40")
      assert.equal(0.40, GC.db.settings.sniper.maxCapitalShare)
      type_("90")
      assert.equal("50", box.editBox:GetText())
      assert.equal(GC.SniperDecision.MAX_CAPITAL_SHARE, GC.db.settings.sniper.maxCapitalShare)
    end)

    it("warns under the field while it is past 20, and takes no room before", function()
      assert.is_nil(warning())
      type_("20")
      assert.is_nil(warning())
      local height = whatCounts:GetHeight()
      type_("40")
      local row, text = warning()
      assert.is_false(row.hidden)
      assert.is_true(row.label:IsShown())
      assert.equal("Big risk: one purchase may take up to 40% of your gold. If it does not sell, that gold is stuck.", text)
      assert.is_true(whatCounts:GetHeight() > height)
      type_("15")
      assert.is_true(row.hidden)
      assert.is_false(row.label:IsShown())
      assert.equal(height, whatCounts:GetHeight())
    end)

    it("DEFAULTS takes the warning away with the share", function()
      type_("50")
      local row = warning()
      local resetBtn = buttonIn(whatCounts, "DEFAULTS")
      resetBtn.scripts.OnClick(resetBtn)
      assert.equal("5", box.editBox:GetText())
      assert.is_true(row.hidden)
    end)
  end)

  -- Grey junk is the game's own Sell All Junk button's, so the card has no toggle for it.
  it("the VENDOR card holds the Better at vendor toggle and Forget kept items, which empties vendorKeep only", function()
    GC.db.settings.sniper.vendorWorth = true
    GC.db.vendorKeep = {}
    GC.SettingsUI.Toggle()
    local card = cardByTitle(_G.GoldCapSniperFrame, "VENDOR")
    assert.is_not_nil(toggleOf(card, "Better at vendor"))
    local labels = {}
    for _, child in ipairs(card.children) do
      if child.kind == "FontString" and child.textValue then labels[#labels + 1] = child.textValue end
    end
    assert.same({ "VENDOR", "Better at vendor" }, labels)
    local forget = buttonIn(card, "Forget kept items")
    assert.is_not_nil(forget)
    assert.is_false(forget.enabled) -- nothing kept yet

    GC.db.vendorKeep = { [123] = true, [456] = true }
    GC.SettingsUI.Toggle() -- close and reopen: the panel re-reads its state on show
    GC.SettingsUI.Toggle()
    assert.is_true(forget.enabled)
    forget.scripts.OnClick(forget)
    assert.same({}, GC.db.vendorKeep)
    assert.is_true(GC.db.settings.sniper.vendorWorth)
    assert.is_false(forget.enabled)
  end)

  -- Nothing is cut with "...". The VENDOR labels fit one line at the narrowest window and the
  -- largest scale (spec/button_label_width_spec.lua); should one still need two, its row wraps,
  -- the rows under it move down and the card grows, on every resize.
  it("the VENDOR rows wrap and grow instead of cutting a label", function()
    GC.db.vendorKeep = {}
    GC.SettingsUI.Toggle()
    local card = cardByTitle(_G.GoldCapSniperFrame, "VENDOR")
    local function labelIn(text)
      for _, child in ipairs(card.children) do
        if child.kind == "FontString" and child.textValue == text then return child end
      end
      error("no label " .. text)
    end
    -- The TOPLEFT offset a widget was last placed at (the short SetPoint form: point, x, y).
    local function top(node)
      for _, p in ipairs(node.points) do
        if p[1] == "TOPLEFT" then return type(p[2]) == "number" and p[3] or p[5] end
      end
    end
    local worth = labelIn("Better at vendor")
    local forget = buttonIn(card, "Forget kept items")
    assert.is_true(worth.wordWrap)
    for _, p in ipairs(worth.points) do assert.not_equal("RIGHT", p[1]) end -- its height is its own

    card.width = 259 -- the left column at the 640 minimum
    card.scripts.OnSizeChanged(card, 259, card.height)
    assert.equal(191, worth.width)
    assert.same({ -24, -47 }, { top(worth), top(forget) })
    assert.equal(82, card.height)

    card.width = 120 -- 52px of row: the label takes two lines
    card.scripts.OnSizeChanged(card, 120, card.height)
    assert.same({ -24, -55 }, { top(worth), top(forget) })
    assert.equal(90, card.height)
  end)

  -- No Settings label is cut with "..." (group-rules review M11: most labels were, at the 640
  -- minimum in most languages, and at the largest font scale in English too; M7: the cancel
  -- threshold's wrapped label ran past its card). Every row's label wraps in what its control
  -- leaves it, a word wider than that breaks, and its row grows: the rows under it, the card and
  -- the scroll child follow. The fake measures 6px a character and 14px a line.
  describe("every row label", function()
    local ROWS = {
      ["WHAT COUNTS AS A DEAL"] = { "Min profit per buy (gold)", "Min return per buy %", "Max wallet per buy %",
        "Max units per buy", "Lowest item quality" },
      ["RISK CHECKS"] = { "Dump-trend cap %", "Spike-trend threshold %", "Wall absorb window (hours)" },
      ["POSTING"] = { "Duration", "Buy cap (% of usual price)", "Min. undercut to cancel (%)" },
      ["AUTOMATION & ALERTS"] = { "Sound on SAFE deal", "Deal sound", "Even with sound effects off",
        "Auto-scan on next AH visit", "Post above the cheapest",
        "Stop and open the buy window on your price", "Mouse wheel on the buy window" },
      ["DISPLAY"] = { "Font scale", "Window position & size", "Language", "Skin", "Profession window panel" },
    }

    local function labelIn(card, text)
      for _, child in ipairs(card.children) do
        if child.kind == "FontString" and child.textValue == text then return child end
      end
      error("no label " .. text)
    end
    -- The TOPLEFT or TOPRIGHT offset a widget was last placed at (the short SetPoint form).
    local function top(node, point)
      for _, p in ipairs(node.points) do
        if p[1] == (point or "TOPLEFT") then return type(p[2]) == "number" and p[3] or p[5] end
      end
    end
    local function scrollChild(panel)
      local scroll
      walk(panel, function(node) if node.kind == "ScrollFrame" then scroll = node end end)
      return scroll.scrollChild
    end
    local function layOut(card, width)
      card.width = width
      card.scripts.OnSizeChanged(card, width, card.height)
    end

    it("wraps, breaks a long word and is bound by its width alone", function()
      GC.SettingsUI.Toggle()
      for title, labels in pairs(ROWS) do
        local card = cardByTitle(_G.GoldCapSniperFrame, title)
        for _, text in ipairs(labels) do
          local label = labelIn(card, text)
          assert.is_true(label.wordWrap, text)
          assert.is_true(label.nonSpaceWrap, text)
          for _, p in ipairs(label.points) do assert.not_equal("RIGHT", p[1], text) end
        end
      end
    end)

    it("takes the room its control leaves, and its row grows for a second line", function()
      GC.SettingsUI.Toggle()
      local panel = settingsPanel()
      -- 256 is a card at the 640 minimum. "Stop and open the buy window on your price" needs two
      -- lines in the 188 a toggle leaves, and so does "Open GoldCap with the auction house" (34);
      -- the line under that one takes three across the card (48); the rest of AUTOMATION & ALERTS,
      -- the deal sound's picker and its master-volume switch with them, one line each, the mouse
      -- wheel's row last.
      local automation = cardByTitle(panel, "AUTOMATION & ALERTS")
      layOut(automation, 256)
      local stop = labelIn(automation, "Stop and open the buy window on your price")
      assert.equal(256 - 12 - 36 - 8 - 12, stop.width)
      assert.equal(-(24 + 5 * 26 + 34 + 48), top(stop))
      assert.equal(-(24 + 5 * 26 + 34 + 48 + 34), top(labelIn(automation, "Mouse wheel on the buy window")))
      assert.equal(24 + 5 * 26 + 34 + 48 + 34 + 26 + 6, automation.height)

      -- DISPLAY: "Font scale" in the 58 the slider leaves and "Window position & size" in the 104
      -- the reset button leaves take two lines; the button and the language row move down.
      local display = cardByTitle(panel, "DISPLAY")
      layOut(display, 256)
      assert.equal(256 - 12 - 166 - 8 - 12, labelIn(display, "Font scale").width)
      assert.equal(256 - 12 - 120 - 8 - 12, labelIn(display, "Window position & size").width)
      assert.equal(-(24 + 34), top(labelIn(display, "Window position & size")))
      assert.equal(-(24 + 34) + 3, top(buttonIn(display, "RESET WINDOW"), "TOPRIGHT"))
      assert.equal(-(24 + 34 + 34), top(labelIn(display, "Language")))
      assert.equal(24 + 34 + 34 + 26 + 26 + 26 + 6, display.height)

      -- M7: the cancel threshold's label wraps inside POSTING, which grows for it. Default price
      -- takes its label's line and a line of buttons under it (24 + 26), and its rule three lines
      -- (48).
      local posting = cardByTitle(panel, "POSTING")
      layOut(posting, 256)
      assert.equal(256 - 12 - 64 - 8 - 12, labelIn(posting, "Min. undercut to cancel (%)").width)
      assert.equal(24 + 26 + (24 + 26) + 48 + 26 + 34 + 6, posting.height)

      -- The scroll child follows the taller column.
      local left, right = 7, 7
      for i, title in ipairs({ "WHAT COUNTS AS A DEAL", "RISK CHECKS", "VENDOR" }) do
        left = left + (i > 1 and 12 or 0) + cardByTitle(panel, title).height
      end
      for i, title in ipairs({ "POSTING", "AUTOMATION & ALERTS", "DISPLAY" }) do
        right = right + (i > 1 and 12 or 0) + cardByTitle(panel, title).height
      end
      assert.equal(math.max(left, right) + GC.Theme.pad.m, scrollChild(panel).height)
    end)

    it("lays every card out again when the font scale changes", function()
      local hooks = {}
      GC.Theme.OnRescale = function(fn) hooks[#hooks + 1] = fn end
      GC.SettingsUI.Toggle()
      local automation = cardByTitle(settingsPanel(), "AUTOMATION & ALERTS")
      automation.width = 256
      for _, fn in ipairs(hooks) do fn(1.3) end
      assert.equal(188, labelIn(automation, "Stop and open the buy window on your price").width)
      assert.equal(24 + 5 * 26 + 34 + 48 + 34 + 26 + 6, automation.height)
    end)
  end)

  -- Owner, 2026-11-06: whether the window opens with the auction house had no switch, and where to
  -- find the window then was said nowhere.
  it("writes the Open GoldCap with the auction house toggle to settings.sniper.autoOpen", function()
    GC.db.settings.sniper.autoOpen = true
    GC.SettingsUI.Toggle()
    local card = cardByTitle(_G.GoldCapSniperFrame, "AUTOMATION & ALERTS")
    local toggle = toggleOf(card, "Open GoldCap with the auction house")
    toggle.checkButton.scripts.OnClick(toggle.checkButton)
    assert.is_false(GC.db.settings.sniper.autoOpen)
    assert.is_true(cardTitles(card)["Off: open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."])
  end)

  it("writes the Mouse wheel on the buy window toggle to settings.sniper.wheelStep", function()
    GC.db.settings.sniper.wheelStep = false
    GC.SettingsUI.Toggle()
    local card = cardByTitle(_G.GoldCapSniperFrame, "AUTOMATION & ALERTS")
    local toggle = toggleOf(card, "Mouse wheel on the buy window")
    toggle.checkButton.scripts.OnClick(toggle.checkButton)
    assert.is_true(GC.db.settings.sniper.wheelStep)
  end)

  it("writes the Better at vendor toggle to settings.sniper", function()
    GC.db.settings.sniper.vendorWorth = true
    GC.db.vendorKeep = {}
    GC.SettingsUI.Toggle()
    local card = cardByTitle(_G.GoldCapSniperFrame, "VENDOR")
    local toggle = toggleOf(card, "Better at vendor")
    toggle.checkButton.scripts.OnClick(toggle.checkButton)
    assert.is_false(GC.db.settings.sniper.vendorWorth)
  end)

  it("a card's DEFAULTS button resets only that card's own fields to GC.DEFAULTS", function()
    GC.db.settings.sniper.minimumProfitCopper = 999999
    GC.db.settings.sniper.minimumRoi = 1.5
    GC.db.settings.sniper.maxCapitalShare = 0.19
    GC.db.settings.sniper.dumpTrendPct = 77 -- RISK CHECKS field -- must NOT move
    GC.SettingsUI.Toggle()

    local whatCounts = cardByTitle(_G.GoldCapSniperFrame, "WHAT COUNTS AS A DEAL")
    local resetBtn = buttonIn(whatCounts, "DEFAULTS")
    assert.is_not_nil(resetBtn)
    resetBtn.scripts.OnClick(resetBtn)

    assert.equal(GC.DEFAULTS.settings.sniper.minimumProfitCopper, GC.db.settings.sniper.minimumProfitCopper)
    assert.equal(GC.DEFAULTS.settings.sniper.minimumRoi, GC.db.settings.sniper.minimumRoi)
    assert.equal(GC.DEFAULTS.settings.sniper.maxCapitalShare, GC.db.settings.sniper.maxCapitalShare)
    assert.equal(77, GC.db.settings.sniper.dumpTrendPct) -- untouched -- RISK CHECKS owns its own button

    local box = fieldOf(_G.GoldCapSniperFrame, "Max wallet per buy %")
    assert.equal("5", box.editBox:GetText()) -- GC.DEFAULTS.maxCapitalShare 0.05 -> 5%
  end)

  -- The same reset RESET WINDOW performs, published so `/goldcap reset` can reach it (see
  -- Core/Init.lua): the button is inside the window, which is no use when the window is what
  -- has gone missing. It must work whether or not this screen was ever opened.
  it("publishes the window reset without needing the settings screen to be built", function()
    GC.db.settings.sniper.window = { point = "TOPLEFT", x = 9000, y = -9000, width = 1400, height = 1200 }

    GC.SettingsUI.ResetWindow()

    assert.is_nil(GC.db.settings.sniper.window)
    assert.same({ 720, 600 }, { _G.GoldCapSniperFrame.width, _G.GoldCapSniperFrame.height })
    assert.same({ { "CENTER" } }, _G.GoldCapSniperFrame.points)
  end)

  -- Owner, 2026-11-23: players asked for a quieter deal sound than the raid's ready check. The row
  -- shows the pick, the menu offers the game's own sounds, and picking one stores it and plays it.
  it("offers a deal sound picker that stores the pick and plays it", function()
    local played = {}
    _G.PlaySound = function(kit, channel) played[#played + 1] = { kit, channel }; return true end
    GC.db.settings.sniper.dealSound = nil
    GC.SettingsUI.Toggle()
    local button = buttonLabeled(_G.GoldCapSniperFrame, "Map ping")
    assert.is_not_nil(button)
    local captured
    _G.MenuUtil = {
      CreateRadioContextMenu = function(_, isSelected, setSelected, ...)
        captured = { isSelected = isSelected, setSelected = setSelected, entries = { ... } }
      end,
    }
    button.scripts.OnClick(button)
    assert.equal(#GC.DealSound.CHOICES, #captured.entries)
    assert.is_true(captured.isSelected("ping"))
    captured.setSelected("whisper")
    assert.equal("whisper", GC.db.settings.sniper.dealSound)
    assert.equal("Whisper", button.label)
    assert.same({ { 3081, "Master" } }, played)
    _G.MenuUtil, _G.PlaySound = nil, nil
  end)

  it("writes the master-volume switch to settings.sniper.soundMaster, on until turned off", function()
    GC.db.settings.sniper.soundMaster = nil
    GC.SettingsUI.Toggle()
    local t = toggleOf(_G.GoldCapSniperFrame, "Even with sound effects off")
    assert.is_true(t.checkButton:GetChecked())
    t.checkButton.scripts.OnClick(t.checkButton) -- the fake's click flips it, as the engine's does
    assert.is_false(GC.db.settings.sniper.soundMaster)
  end)

  it("offers a language picker that writes the setting and re-applies it", function()
    GC.SettingsUI.Toggle()
    local button = buttonLabeled(_G.GoldCapSniperFrame, "Game language")
    assert.is_not_nil(button)

    -- MenuUtil is the engine's own menu framework (Patch 11.0, replacing the deprecated
    -- UIDropDownMenu). Stubbed here to capture what the picker hands it.
    local captured
    _G.MenuUtil = {
      CreateRadioContextMenu = function(owner, isSelected, setSelected, ...)
        captured = { owner = owner, isSelected = isSelected, setSelected = setSelected,
                     entries = { ... } }
      end,
    }
    button.scripts.OnClick(button)

    assert.equal(13, #captured.entries) -- auto + 11 client locales + ukUA
    assert.is_true(captured.isSelected("auto"))
    captured.setSelected("ukUA")
    assert.equal("ukUA", GC.db.settings.locale)
    assert.is_true(captured.isSelected("ukUA"))
    assert.is_false(captured.isSelected("auto"))
    assert.equal("Українська", button.label)

    _G.MenuUtil = nil
  end)

  -- The Skin row: a choice among nine looks, applied once at load, so picking one stores it and asks
  -- for a reload rather than re-skinning anything live.
  describe("the Skin row", function()
    local captured, reloads
    local function skinButton()
      local display = cardByTitle(settingsPanel(), "DISPLAY")
      -- Built right after its label, as the Language row's button is.
      for i, child in ipairs(display.children) do
        if child.kind == "FontString" and child.textValue == "Skin" then return display.children[i + 1] end
      end
    end
    local function hintAndReload()
      local display = cardByTitle(settingsPanel(), "DISPLAY")
      local hint, reload
      for _, child in ipairs(display.children) do
        if child.kind == "FontString" and child.textValue == "Applies after a reload" then hint = child end
        if child.kind == "Button" and child.label == "Reload now" then reload = child end
      end
      return hint, reload
    end
    before_each(function()
      reloads = 0
      _G.ReloadUI = function() reloads = reloads + 1 end
      _G.MenuUtil = {
        CreateRadioContextMenu = function(owner, isSelected, setSelected, ...)
          captured = { owner = owner, isSelected = isSelected, setSelected = setSelected, entries = { ... } }
        end,
      }
      GC.SettingsUI.Toggle()
    end)
    after_each(function()
      _G.ReloadUI, _G.MenuUtil, _G.FACTION_HORDE, _G.FACTION_ALLIANCE = nil, nil, nil, nil
    end)

    it("names the stored skin on its button", function()
      GC.db.settings.sniper.skin = "classic"
      GC.SettingsUI.Toggle()
      GC.SettingsUI.Toggle()
      assert.is_not_nil(skinButton())
      assert.equal("Classic", skinButton().label)
    end)

    it("shows GoldCap when the stored skin is unknown", function()
      GC.db.settings.sniper.skin = "nonsense"
      GC.SettingsUI.Toggle()
      GC.SettingsUI.Toggle()
      assert.equal("GoldCap", skinButton().label)
    end)

    it("lists the nine skins in order, each behind two swatches of its own colours", function()
      local button = skinButton()
      button.scripts.OnClick(button)
      local Skins = GC.Kit.Skins
      assert.equal(9, #captured.entries)
      for i, id in ipairs(Skins.ORDER) do
        local entry = captured.entries[i]
        assert.equal(id, entry[2])
        local function tint(c)
          return ("%d:%d:%d"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
            math.floor(c[3] * 255 + 0.5))
        end
        local swatch = "|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%s|t"
        local top = swatch:format(tint(Skins.defs[id].color.windowTop))
        local gold = swatch:format(tint(Skins.defs[id].color.gold))
        assert.equal(1, entry[1]:find(top, 1, true), id)
        assert.equal(#top + 1, entry[1]:find(gold, 1, true), id)
      end
    end)

    -- Owner, round B 2026-11-10: the list read "Орда" and "Альянс" among English names. A skin's
    -- name is its name in every language, whatever the client calls the factions.
    it("names every skin in English, whatever the client's language", function()
      _G.FACTION_HORDE, _G.FACTION_ALLIANCE = "Орда", "Альянс"
      skinButton().scripts.OnClick(skinButton())
      local names = { "GoldCap", "Forever", "Pixel", "Parchment", "Horde", "Alliance", "Midnight", "Classic",
        "Leather" }
      for i, name in ipairs(names) do
        local label = captured.entries[i][1]
        assert.equal(name, label:sub(-#name), name)
      end
      _G.FACTION_HORDE, _G.FACTION_ALLIANCE = nil, nil
    end)

    it("picking a skin stores it and asks for a reload", function()
      local hint, reload = hintAndReload()
      assert.is_false(hint:IsShown())
      assert.is_false(reload:IsShown())
      local button = skinButton()
      button.scripts.OnClick(button)
      local before = GC.Theme.color.gold
      captured.setSelected("pixel")
      assert.equal("pixel", GC.db.settings.sniper.skin)
      assert.is_true(captured.isSelected("pixel"))
      assert.equal("Pixel", button.label)
      assert.is_true(hint:IsShown())
      assert.is_true(reload:IsShown())
      assert.equal(before, GC.Theme.color.gold)
      assert.equal(0, reloads)
    end)

    it("picking the skin already applied takes the reload hint away again", function()
      local hint, reload = hintAndReload()
      assert.equal("goldcap", GC.Kit.Skins.Current().id)
      skinButton().scripts.OnClick(skinButton())
      captured.setSelected("pixel")
      assert.is_true(hint:IsShown())
      captured.setSelected("goldcap")
      assert.equal("goldcap", GC.db.settings.sniper.skin)
      assert.is_false(hint:IsShown())
      assert.is_false(reload:IsShown())
      -- and asking for the applied one first never shows it
      captured.setSelected("goldcap")
      assert.is_false(hint:IsShown())
    end)

    it("still asks for the reload when the settings open again before it", function()
      skinButton().scripts.OnClick(skinButton())
      captured.setSelected("leather")
      GC.SettingsUI.Toggle()
      GC.SettingsUI.Toggle()
      local hint, reload = hintAndReload()
      assert.is_true(hint:IsShown())
      assert.is_true(reload:IsShown())
    end)

    it("Reload now reloads", function()
      local _, reload = hintAndReload()
      skinButton().scripts.OnClick(skinButton())
      captured.setSelected("horde")
      reload.scripts.OnClick(reload)
      assert.equal(1, reloads)
    end)
  end)

  it("rail gear lights up while the overlay is open (T6)", function()
    local gear = _G.GoldCapSniperFrame.rail.gear
    GC.SettingsUI.Toggle() -- opens: build() then Show()
    assert.equal("active", gear.variant)

    GC.SettingsUI.Toggle() -- closes
    assert.equal("ghost", gear.variant)
  end)

  it("tints the gear icon along with the plate (M8)", function()
    local gear = _G.GoldCapSniperFrame.rail.gear
    gear.icon = region("Texture", gear)
    GC.SettingsUI.Toggle() -- opens
    assert.same(GC.Theme.color.goldHi, { gear.icon.vertexColor[1], gear.icon.vertexColor[2], gear.icon.vertexColor[3] })

    GC.SettingsUI.Toggle() -- closes
    assert.same(GC.Theme.color.fgDim, { gear.icon.vertexColor[1], gear.icon.vertexColor[2], gear.icon.vertexColor[3] })
  end)

  it("still runs the OnShow refresh loop after the gear-tint hook is chained onto it (M9)", function()
    -- Regression for the fake HookScript bug: it used to REPLACE the production OnShow refresh
    -- loop (SetScript) with the T6 gear-tint hook (HookScript on the same event), so a value
    -- changed while the panel was closed would never repaint on re-open. The segment control is
    -- the easiest observable: its variant only updates inside bindDurationSegments' display(),
    -- one of the refreshers that loop calls.
    GC.SettingsUI.Toggle() -- opens
    GC.SettingsUI.Toggle() -- closes
    GC.db.settings.sniper.postDuration = 1 -- 12h, changed while the panel was closed
    GC.SettingsUI.Toggle() -- re-opens: OnShow must still run the refresh loop
    local seg = segmentsOf(_G.GoldCapSniperFrame)
    assert.equal("active", seg["12H"].variant)
    assert.equal("ghost", seg["24H"].variant)
    assert.equal("ghost", seg["48H"].variant)
  end)

  it("Hide() before the panel is ever built is a no-op (T7)", function()
    assert.has_no.errors(function() GC.SettingsUI.Hide() end)
  end)

  -- The sheet lies over every deal row while it is up, so the sniper asks this before it spends
  -- a "your price" ring on a row (UI/SniperFrame.lua's GC.Sniper._RowOnScreen).
  it("IsShown() says whether the sheet is up, and is false before it is ever built", function()
    assert.is_false(GC.SettingsUI.IsShown())
    GC.SettingsUI.Toggle()
    assert.is_true(GC.SettingsUI.IsShown())
    GC.SettingsUI.Hide()
    assert.is_false(GC.SettingsUI.IsShown())
  end)

  it("enables all three rail tab buttons while open, so a rail click can still land (T7)", function()
    local buttons = _G.GoldCapSniperFrame.rail.buttons
    GC.SettingsUI.Toggle() -- opens
    assert.is_true(buttons.deals.enabled)
    assert.is_true(buttons.sell.enabled)
    assert.is_true(buttons.sold.enabled)
  end)

  it("Hide() hides the panel, un-tints the gear, and restores the active rail tab (T7)", function()
    local gear = _G.GoldCapSniperFrame.rail.gear
    GC.SettingsUI.Toggle() -- opens
    assert.equal("active", gear.variant)
    -- build()'s own initial panel:Hide() (SettingsFrame.lua's C2 fix) already fired OnHide once
    -- before the panel was ever shown -- reset the counter so this only measures the explicit
    -- Hide() call below.
    refreshRailActiveCalls = 0

    GC.SettingsUI.Hide()

    assert.is_false(settingsPanel():IsShown())
    assert.equal("ghost", gear.variant)
    assert.equal(1, refreshRailActiveCalls)
  end)
  describe("the settings cards", function()
    -- The cards scroll under the header, so the window keeps its 470 and a column taller than the
    -- drawer is reached by scrolling.
    it("sits in the scroll child, which is as tall as the taller column", function()
      local file = assert(io.open("GoldCap/UI/SniperFrame.lua"))
      local source = file:read("*a")
      file:close()
      assert.equal(470, tonumber(source:match("WIN%.RESIZE_MIN_HEIGHT = (%d+)")))
      GC.SettingsUI.Toggle()
      local panel = settingsPanel()
      local scroll
      walk(panel, function(node) if node.kind == "ScrollFrame" then scroll = node end end)
      assert.is_not_nil(scroll, "the cards are not in a scroll frame")
      assert.equal(panel, scroll.parent)
      local content = scroll.scrollChild
      local left, right = {}, {}
      for _, title in ipairs({ "WHAT COUNTS AS A DEAL", "RISK CHECKS", "VENDOR" }) do
        left[#left + 1] = cardByTitle(panel, title)
      end
      -- RISK CHECKS and VENDOR stack, each on its own anchor.
      assert.equal(left[2], left[3].points[1][2])
      for _, title in ipairs({ "POSTING", "AUTOMATION & ALERTS", "DISPLAY" }) do
        right[#right + 1] = cardByTitle(panel, title)
      end
      local function column(cards)
        local height = 7
        for i, c in ipairs(cards) do
          assert.equal(content, c.parent)
          height = height + (i > 1 and 12 or 0) + c.height
        end
        return height
      end
      assert.equal(math.max(column(left), column(right)) + GC.Theme.pad.m, content.height)
      -- The bar shows only when there is something to scroll.
      assert.is_true(scroll.scrollBarHideable)
    end)
  end)
end)
