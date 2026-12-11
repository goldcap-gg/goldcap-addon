local _, GC = ...
local B = GC.Kit.Tokens.blizzard
local Theme = GC.Theme

GC.SettingsUI = GC.SettingsUI or {}

-- ============================================================================
-- T10: in-game settings panel. An overlay Theme.Panel drawn ON TOP of the
-- Sniper window's own content -- never a second floating window. The title
-- bar (title text, gear, close) lives on GoldCapSniperFrame itself and stays
-- visible/live above this overlay: the gear toggles the overlay back off, and
-- the window's own [X] still closes the whole addon window regardless of
-- whether the overlay is showing.
-- ============================================================================

local function cfg()
  return GC.db and GC.db.settings and GC.db.settings.sniper
end

-- ---------------------------------------------------------------------------
-- Minimal Theme-consistent widgets (editbox / pill toggle / segmented
-- duration / slider). Theme.lua has factories for Panel/Card/Chip/Num/Label/
-- Button/TitleBar because every one of those is reused across SniperFrame +
-- the Sell view + ImportDialog + Tooltip. Nothing else in the addon needs a
-- slider, a toggle, or a raw numeric input -- this settings screen is the
-- only consumer -- so adding first-class Theme factories for them now would
-- be speculative API surface nobody else calls. These stay built inline,
-- reusing Theme's own colors/fonts/pad/slice constants so they still look
-- like Theme widgets.
--
-- Every control on this screen now sits on the kit's own chrome: the editbox
-- background (editBoxBg below) and the pill toggle's track/knob are sliced
-- badge.png (Theme.SlicedTexture, margin 6, valid at their sizes) tinted via
-- SetVertexColor rather than ringed with a separate recolorable border -- a
-- vertex-colored sliced texture has no independent edge layer to brighten,
-- only a whole-fill tint. The one holdout is the font-scale slider's track:
-- at 4px tall it is well under BADGE_SLICE's 6px margin, so nine-slicing it
-- would notch the corners into the fill -- a plain SetColorTexture bar is the
-- correct primitive there, not a workaround. There is no longer a shared
-- "bordered box" helper: the old checkbox/slider-track look it backed is
-- gone, and the editbox's rounded box is a one-off (editBoxBg below).
-- ---------------------------------------------------------------------------

-- Rounded editbox background: sliced badge.png (margin 6, valid at this box's 64x20 size),
-- recolored between Theme.color.bg and a faint gold wash via :SetFocusTint(on) rather than a
-- recolorable border -- see the design comment above for why nothing on this screen uses a
-- separate recolorable edge anymore.
local function editBoxBg(parent)
  local f = CreateFrame("Frame", nil, parent)
  local bg = Theme.ShapeTexture(f, "BACKGROUND", "chip", Theme.color.bg)
  bg:SetAllPoints()

  function f:SetFocusTint(on)
    if on then
      bg:SetVertexColor(Theme.color.gold[1], Theme.color.gold[2], Theme.color.gold[3], 0.25)
    else
      bg:SetVertexColor(Theme.color.bg[1], Theme.color.bg[2], Theme.color.bg[3], 1)
    end
  end

  return f
end

-- Numeric editbox: mono font, centered, gold tint on focus (SetFocusTint). Returns the rounded
-- wrapper box (positionable) with `.editBox` set to the real EditBox (for :GetText/:SetText/
-- binding scripts). Validation/clamp policy lives in bindNumberField below, not here -- this
-- only builds the widget.
local function makeEditBox(parent, width, height)
  local box = editBoxBg(parent)
  box:SetSize(width, height or 20)

  local eb = CreateFrame("EditBox", nil, box)
  eb:SetPoint("TOPLEFT", 4, -1)
  eb:SetPoint("BOTTOMRIGHT", -4, 1)
  eb:SetAutoFocus(false)
  eb:SetJustifyH("CENTER")
  eb:SetMaxLetters(6)
  eb:SetFont(Theme.FONT_MONO, 12 * Theme.Scale(), "")
  eb:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
  -- Escape clears focus (cancels the in-progress edit) rather than bubbling up to the
  -- overlay's own ESC-closes-panel handler below -- EditBox's OnEscapePressed is a distinct
  -- script event that fires before any generic keyboard capture on a parent, so this alone is
  -- enough to keep "backspace out of a bad number" from also closing the whole settings panel.
  eb:SetScript("OnEscapePressed", eb.ClearFocus)
  eb:SetScript("OnEnterPressed", eb.ClearFocus) -- commits via OnEditFocusLost below
  eb:SetScript("OnEditFocusGained", function() box:SetFocusTint(true) end)
  eb:SetScript("OnEditFocusLost", function() box:SetFocusTint(false) end)

  -- Live font-scale slider support: Theme.Num/Chip re-font themselves on rescale via Theme.lua's
  -- own private weak-keyed `widgetFonts` table (UI/Kit/Fonts.lua), which isn't reachable from outside.
  -- Theme.OnRescale is the public hook for exactly this case (a non-Theme-factory widget that
  -- still needs to track T.Scale()).
  Theme.OnRescale(function(scale)
    eb:SetFont(Theme.FONT_MONO, 12 * scale, "")
  end)

  box.editBox = eb
  return box
end

-- Pill toggle: one control, two paints. The CheckButton underneath owns click + state
-- (bindCheckbox's contract below -- GetChecked/SetChecked, auto-flip on click, no template so
-- it carries none of UICheckButtonTemplate's default artwork/sizing); :Paint() moves the knob
-- and tints the track. Track and knob are both sliced badge.png (margin 6, valid at their 36x20
-- / 16x16 sizes) recolored via SetVertexColor -- gold wash + bright knob when on, dim track/knob
-- when off -- rather than a checkmark glyph.
local function makeToggle(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(36, 20)

  box.track = Theme.ShapeTexture(box, "BACKGROUND", "chip", Theme.color.bg)
  box.track:SetAllPoints()

  box.knob = Theme.ShapeTexture(box, "OVERLAY", "chip", Theme.color.fgDim)
  box.knob:SetSize(16, 16)

  local cb = CreateFrame("CheckButton", nil, box)
  cb:SetAllPoints()
  box.checkButton = cb

  -- M10: hover affordance, engine-driven -- a HIGHLIGHT-layer sliced badge.png (margin 6, valid
  -- at the 36x20 track it's sized to), additive blend, the same gold @ ~0.18 wash T.Button's own
  -- hover texture uses (Theme.lua's file-local HOVER_WASH isn't exported, so this is built from
  -- Theme.color.gold directly rather than duplicated as a second unlinked constant). Nothing is
  -- painted in OnEnter/OnLeave -- the addon's engineering notes' "never paint hover by hand" rule.
  cb:EnableMouse(true)
  local hover = cb:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(hover, "chip")
  hover:SetAllPoints()
  hover:SetBlendMode("ADD")
  local hg = Theme.color.gold
  hover:SetVertexColor(hg[1], hg[2], hg[3], 0.18)

  function box:Paint()
    local on = cb:GetChecked()
    local g, d, b = Theme.color.gold, Theme.color.fgDim, Theme.color.bg
    self.knob:ClearAllPoints()
    if on then
      self.track:SetVertexColor(g[1], g[2], g[3], 0.30)
      self.knob:SetVertexColor(Theme.color.goldHi[1], Theme.color.goldHi[2], Theme.color.goldHi[3], 1)
      self.knob:SetPoint("RIGHT", -2, 0)
    else
      self.track:SetVertexColor(b[1], b[2], b[3], b[4] or 1)
      self.knob:SetVertexColor(d[1], d[2], d[3], 1)
      self.knob:SetPoint("LEFT", 2, 0)
    end
  end

  return box
end

-- Slider: a bare CreateFrame("Slider") -- deliberately NOT OptionsSliderTemplate, which also
-- creates its own title/low/high FontString trio and a default Blizzard thumb texture that
-- would have to be hidden/reworked piece by piece to match Theme. The bare Slider widget type
-- still gives real drag/click-to-set/keyboard-step mechanics for free via
-- SetMinMaxValues/SetValueStep/SetObeyStepOnDrag -- only the visuals (track + thumb) are ours,
-- so this is "Blizzard template for functionality, restyled" rather than a hand-rolled drag
-- implementation. The track is a plain 4px Theme.color.bg fill, not sliced: a 4px bar is
-- shorter than BADGE_SLICE's 6px margin, so nine-slicing it would notch the corners into the
-- fill -- flat is the correct primitive at this size, not a fallback. The thumb, at 12x16, is
-- comfortably above the margin and gets the kit's sliced badge.png like every other control.
local function makeSlider(parent, width, min, max, step)
  local track = parent:CreateTexture(nil, "BACKGROUND")
  track:SetColorTexture(Theme.color.bg[1], Theme.color.bg[2], Theme.color.bg[3], Theme.color.bg[4] or 1)
  track:SetSize(width, 4)

  local slider = CreateFrame("Slider", nil, parent)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(width, 16)
  slider:SetPoint("LEFT", track, "LEFT", 0, 0) -- vertically centers the 16px slider on the 4px track
  slider:SetMinMaxValues(min, max)
  slider:SetValueStep(step)
  slider:SetObeyStepOnDrag(true)

  local thumb = Theme.ShapeTexture(slider, "OVERLAY", "chip", Theme.color.gold)
  thumb:SetSize(12, 16)
  slider:SetThumbTexture(thumb)

  return slider, track
end

-- ---------------------------------------------------------------------------
-- Binding helpers: wire a built widget to a GC.db.settings.sniper[key], with
-- validation/clamp policy centralized here rather than duplicated per field.
-- ---------------------------------------------------------------------------

-- Binds an editbox to GC.db.settings.sniper[key]. `toUI`/`toStorage` convert between the value
-- as TYPED (UI units) and the value as STORED (storage units) -- e.g. hotDiscount/goodDiscount
-- are stored as 0..1 FRACTIONS (see Core/Init.lua's GC.DEFAULTS) while this settings screen
-- shows/accepts whole PERCENT (1-90); hotMinSold/goodMinSold/dumpTrendPct need no conversion,
-- so those fields simply omit toUI/toStorage. `min`/`max` clamp in UI units, matching the task
-- brief's ranges (discounts 1-90, sold 0-1000, trend 1-99). Invalid (non-numeric) OR
-- out-of-range input on focus-lost is clamped/reverted and the box is re-stamped from the
-- stored value -- never left showing something that was silently rejected without visual
-- feedback.
--
-- A saved change tells the sniper (settingsChanged): the verdicts it holds were reached under
-- the value that was there before.
local function settingsChanged()
  if GC.Sniper and GC.Sniper.OnSettingsChanged then GC.Sniper.OnSettingsChanged() end
end

local function bindNumberField(box, key, opts)
  local eb = box.editBox
  local toUI = opts.toUI or function(v) return v end
  local toStorage = opts.toStorage or function(v) return v end

  local function display()
    local c = cfg()
    local stored = c and c[key]
    if stored == nil then
      -- Task S: opts.defaultValue lets a field's "nothing saved yet" figure come from CODE
      -- instead of GC.DEFAULTS -- the Forever min-profit field's own key is deliberately absent
      -- from GC.DEFAULTS (see SettingsFrame.lua's foreverMinProfitRow), so its fallback is
      -- whatever GC.ForeverDeals.MinimumProfit would actually apply right now, not a flat 0.
      if opts.defaultValue then
        stored = opts.defaultValue()
      else
        local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
        stored = d and d[key] or 0
      end
    end
    -- opts.format: an amount shows as the player types it ("4s 50c"), not as a bare count.
    eb:SetText(opts.format and opts.format(stored) or string.format("%.0f", toUI(stored)))
  end

  -- Escape means "forget what I typed", and it did the opposite: makeEditBox's OnEscapePressed
  -- clears focus, clearing focus fires the commit below, and the half-typed number was saved --
  -- the one key a player presses to get OUT of a field was the one that could not be taken
  -- back. It restores the box from storage and takes the commit out of the loop for that
  -- keypress instead; the clamp/round below would otherwise write a rounded version of the
  -- stored value straight back over it.
  local abandoning = false
  eb:SetScript("OnEscapePressed", function(self)
    abandoning = true
    display()
    self:ClearFocus()
    abandoning = false
  end)

  eb:SetScript("OnEditFocusLost", function(self)
    box:SetFocusTint(false) -- makeEditBox's own focus-lost handler; this script replaces it
    if abandoning then return end
    local num
    if opts.parse then num = opts.parse(self:GetText() or "") else num = tonumber(self:GetText()) end
    local c = cfg()
    if not num or not c then
      display()
      return
    end
    if num < opts.min then num = opts.min end
    if num > opts.max then num = opts.max end
    num = math.floor(num + 0.5) -- every field here is whole-number in UI units
    local before = c[key]
    c[key] = toStorage(num)
    display()
    if c[key] ~= before then settingsChanged() end
  end)

  display()
  return display
end

-- Binds a pill toggle to a boolean GC.db.settings.sniper[key]. display() and the OnClick
-- handler both re-run box:Paint() so the knob/track repaint whether the value changed from
-- inside this screen (a click) or from outside it (OnShow's refresh loop below).
local function bindCheckbox(box, key, onWhenUnset, onChange)
  local cb = box.checkButton

  local function display()
    local c = cfg()
    local value = c and c[key]
    if value == nil then value = onWhenUnset end
    cb:SetChecked(value and true or false)
    box:Paint()
  end

  cb:SetScript("OnClick", function(self)
    local c = cfg()
    if c then c[key] = self:GetChecked() and true or false end
    box:Paint()
    if onChange and c then onChange(c[key]) end
  end)

  display()
  return display
end

-- GC.db.settings.sniper.postDuration stores one of the three durations
-- C_AuctionHouse.PostCommodity/PostItem accept -- 1 = shortest, 2 = middle, 3 = longest, see
-- Core/Init.lua's own comment on that field. The WIRE value is a plain index, never an hour
-- count -- Blizzard's own API never sees hours, only 1/2/3 -- so it means 12h/24h/48h on retail
-- and 2h/8h/24h in WoW: Forever (Auctionator 339's Source_Forever/Constants.lua; Blizzard's own
-- Forever window shows "8 Hours", "2 Hours") without changing at all. Only the LABEL a player
-- reads depends on which client this is; see durationHours below.

-- Same "invalid/missing falls back to the default" contract as Services/Sell/Post.lua's own
-- postDuration() reader -- these controls must never show, let alone write, a value that
-- reader would refuse to post at.
local function storedDurationIndex()
  local c = cfg()
  local value = c and c.postDuration
  if value == 1 or value == 2 or value == 3 then return value end
  local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
  local default = d and d.postDuration
  return (default == 1 or default == 2 or default == 3) and default or 2
end

-- The three hour labels the wire's 1/2/3 map to on THIS client, shortest first. Read fresh
-- (like every other GC.Game.IsForever gate in this addon) rather than cached once, so a build
-- that could not tell would never wedge into the wrong table for the session.
local function durationHours()
  if GC.Game and GC.Game.IsForever and GC.Game.IsForever(GC.Game.Passport and GC.Game.Passport()) then
    return { 2, 8, 24 }
  end
  return { 12, 24, 48 }
end

-- Task S: which rows this screen builds at all. Same "read fresh" contract as durationHours
-- above -- every other GC.Game.IsForever gate in this addon reads the passport again rather than
-- caching it once, so a build that could not tell would never wedge into the wrong shape for the
-- session.
local function isForeverClient()
  return (GC.Game and GC.Game.IsForever and GC.Game.IsForever(GC.Game.Passport and GC.Game.Passport())) and true or false
end

-- Binds the three segment buttons, ordered shortest to longest: `buttons[i]` is the wire value
-- `i`, directly -- no separate hours-keyed lookup needed, since the segments are always built in
-- wire order (see the caller). display() paints the current duration's button "active" and every
-- other "ghost"; each button writes its own position on click, then repaints -- same db key,
-- same 1/2/3 value type the old cycling button wrote.
local function bindDurationSegments(buttons)
  local function display()
    local current = storedDurationIndex()
    for i, button in ipairs(buttons) do
      button:SetVariant(i == current and "active" or "ghost")
    end
  end

  for i, button in ipairs(buttons) do
    button:SetScript("OnClick", function()
      local c = cfg()
      if not c then return end
      c.postDuration = i
      display()
    end)
  end

  display()
  return display
end

-- Binds the font-scale slider straight to GC.Theme.SetScale -- live (every drag tick rescales
-- the whole addon's already-built widgets via Theme's OnRescale hooks and the kit's widgetFonts), and
-- self-persisting (Theme.SetScale itself writes GC.db.settings.sniper.fontScale on every call,
-- see Theme.lua -- no extra plumbing needed here).
-- Fix round 1 (M4): `display()` below calls slider:SetValue(...) to re-sync the widget from
-- Theme's current scale (on build, and every panel Show -- see the OnShow refresh loop) -- in
-- the REAL client SetValue fires OnValueChanged exactly like a user drag does, so without a
-- guard, every re-sync would re-enter Theme.SetScale with a value that's already current. Harmless
-- by itself (SetScale is idempotent for an unchanged value), but wasteful (re-walks every
-- registered OnRescale hook + the kit's widgetFonts table on every panel open) and, if a future
-- Theme.OnRescale hook ever gains a side effect beyond re-fonting, a latent re-entrancy trap. A
-- module-local suppress flag distinguishes "this SetValue came from display()" from "this
-- OnValueChanged came from an actual drag/click/keyboard step."
local function bindFontSlider(slider, readout)
  local suppress = false

  slider:SetScript("OnValueChanged", function(_, value)
    if suppress then return end
    Theme.SetScale(value)
    readout:SetText(string.format("%.2fx", Theme.Scale()))
  end)

  local function display()
    suppress = true
    slider:SetValue(Theme.Scale())
    suppress = false
    readout:SetText(string.format("%.2fx", Theme.Scale()))
  end

  display()
  return display
end

-- Reset window: clears the persisted geometry and re-applies the built-in default straight to
-- the LIVE frame -- found via its global name (CreateFrame("Frame", "GoldCapSniperFrame", ...)
-- in SniperFrame.lua's createFrame auto-publishes it to _G, real WoW WidgetAPI behavior).
-- Deliberately NOT routed through SniperFrame.lua's persistWindowGeometry/
-- StopMovingOrSizing hook: that function's whole job is to WRITE the current geometry back into
-- settings.sniper.window, which would immediately re-persist the very position/size this button
-- exists to clear. SetSize below still fires the window's own OnSizeChanged script (SniperFrame
-- .lua's createFrame wires that unconditionally, not gated on how the resize happened), so the
-- column grid re-flows to the restored width with no extra plumbing from here.
--
-- Batch 5: the default geometry comes straight from GC.Sniper.DefaultWindowSize() (SniperFrame
-- .lua, next to its other GC.Sniper.* exports) instead of a mirrored local constant here -- this
-- file used to carry its own DEFAULT_WINDOW_WIDTH/HEIGHT, and that copy had already gone stale
-- against SniperFrame.lua's real WIN.FRAME_WIDTH/HEIGHT with nothing to catch the drift. Reading
-- the live values through the function instead of a second copy makes that class of bug
-- impossible -- whatever WIN.FRAME_WIDTH/HEIGHT are today, this always matches.
local function resetWindow()
  local c = cfg()
  if c then c.window = nil end
  local sniperFrame = _G.GoldCapSniperFrame
  if sniperFrame then
    sniperFrame:ClearAllPoints()
    sniperFrame:SetPoint("CENTER")
    local w, h = GC.Sniper.DefaultWindowSize()
    sniperFrame:SetSize(w, h)
  end
end

-- Published for `/goldcap reset` (Core/Init.lua). The button above is inside the window, which
-- is no help at all when the window is the thing that cannot be reached -- and this screen does
-- not have to exist for it to work: the function only clears the saved geometry and re-centres
-- whatever window is live.
GC.SettingsUI.ResetWindow = resetWindow

-- ---------------------------------------------------------------------------
-- Panel construction (lazy -- built on first gear click, same pattern as
-- SniperFrame.lua's purchase-confirm dialog / UI/ImportDialog.lua).
-- ---------------------------------------------------------------------------

local ROW_H = 20
local STEP = 26 -- kit row rhythm (batch 5): 26px between row tops inside a card
local FIELD_W = 64

local function build(sniperFrame)
  local panel = Theme.Panel(sniperFrame)
  -- Layering. This shipped as SetFrameStrata("HIGH"), which drew above the window's own
  -- content for exactly as long as the WINDOW was not also HIGH. Once createFrame started
  -- declaring HIGH + toplevel (SniperFrame.lua, for a window that used to sit under the
  -- auction house), the overlay landed in its parent's own strata -- and SetFrameStrata
  -- reassigns the level within the strata it moves to, so it came out UNDER the scroll rows
  -- it exists to cover: the Sold list read straight through the settings cards.
  --
  -- The strata is not this panel's to pick anyway. Docking adopts the auction house's for the
  -- whole window (GC.Sniper.SetDocked), and an overlay pinned one strata above would paint
  -- over the host's dropdowns exactly the way the window itself must not. So it stays in
  -- whatever strata its parent is in and wins on LEVEL, which is what decides inside one
  -- strata: +50 clears the ScrollFrame, its pooled rows and the resize handle (scroll level
  -- + 10), while the check drawer -- a whole strata above the window -- still draws on top.
  --
  -- Re-derived rather than chosen once: the engine reassigns a child's level whenever the
  -- parent changes strata, which docking does. Called again from panel:OnShow below and from
  -- SetDocked (both directions), the same way the check drawer's raiseStrata is.
  local function raiseLevel()
    local base = (sniperFrame.GetFrameLevel and sniperFrame:GetFrameLevel()) or 0
    panel:SetFrameLevel(base + 50)
  end
  panel.raiseLevel = raiseLevel
  raiseLevel()
  -- Covers everything below the 32px title bar (Theme.TitleBar's own fixed height) and clear
  -- of the rail (Theme.RAIL_W) -- title text/gear/close stay visible and live above this
  -- overlay, and the overlay owns the content area only: the rail stays visible and clickable,
  -- matching the design where Settings is a view beside the rail, not a panel that covers it.
  panel:SetPoint("TOPLEFT", sniperFrame, "TOPLEFT", Theme.RAIL_W, -32)
  panel:SetPoint("BOTTOMRIGHT", sniperFrame, "BOTTOMRIGHT", 0, 0)
  panel:EnableMouse(true) -- blocks clicks from reaching the deal rows/tabs underneath

  -- ESC closes the OVERLAY, never the whole Sniper window: deliberately NOT added to
  -- UISpecialFrames (SniperFrame.lua already registers "GoldCapSniperFrame" there for the
  -- window itself -- adding this panel's own name too would risk Escape closing both on one
  -- press, exactly what the brief rules out). Instead this frame captures the keypress directly
  -- and swallows ONLY Escape so the keybinding-driven "close GoldCapSniperFrame" path never sees
  -- it while the overlay is up. While an editbox inside has focus, ITS OWN OnEscapePressed
  -- (above) fires first and only clears focus -- a second Escape (nothing focused) is what
  -- reaches here.
  --
  -- Fix round 1 (C1): SetPropagateKeyboardInput is evaluated PER KEYSTROKE inside OnKeyDown, not
  -- set once (false) at build time. A static false would eat every key the whole time the panel
  -- is open -- movement keys, action-bar hotkeys, Enter-to-open-chat -- not just Escape, since
  -- EnableKeyboard(true) alone makes this frame receive OnKeyDown for ALL keys, not just the one
  -- being handled. Every non-Escape key must re-arm propagation (true) so it still reaches
  -- whatever would normally receive it.
  panel:EnableKeyboard(true)
  panel:SetScript("OnKeyDown", function(self, key)
    if key == "ESCAPE" then
      self:SetPropagateKeyboardInput(false)
      GC.SettingsUI.Toggle()
    else
      self:SetPropagateKeyboardInput(true)
    end
  end)

  -- Header: title + subtitle + DONE, closed off by a hairline rule at y -40. Everything below
  -- that rule belongs to the two card columns (thresholds/safety on the left, posting/
  -- automation/display on the right).
  local title = Theme.Label(panel, 14)
  title:SetPoint("TOPLEFT", 16, -12)
  title:SetText(GC.L["Settings"])

  local subtitle = Theme.Num(panel, 9)
  subtitle:SetJustifyH("LEFT")
  subtitle:SetWordWrap(false)
  subtitle:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  subtitle:SetText(GC.L["SAVED INSTANTLY · ESC OR DONE TO CLOSE"])
  subtitle:SetPoint("LEFT", title, "RIGHT", 12, 0)

  local done = Theme.Button(panel, "active", "plaque")
  done:SetSize(64, 26)
  done:SetPoint("TOPRIGHT", -16, -7)
  done:SetLabel(GC.L["DONE"])
  done:SetScript("OnClick", function() GC.SettingsUI.Toggle() end)

  do
    local bc = Theme.color.border
    local headerRule = panel:CreateTexture(nil, "ARTWORK")
    headerRule:SetColorTexture(bc[1], bc[2], bc[3], bc[4])
    headerRule:SetPoint("TOPLEFT", 0, -40)
    headerRule:SetPoint("TOPRIGHT", 0, -40)
    headerRule:SetHeight(1)
  end

  -- Under the rule the cards scroll, so a column taller than the drawer still reaches its last
  -- card at the window's smallest height, and a new card no longer raises that height
  -- (WIN.RESIZE_MIN_HEIGHT in UI/SniperFrame.lua). The kit's scroll, as the Sold tab and the Sell
  -- inspector have it: Blizzard's UIPanelScrollFrameTemplate under Theme.QuietScrollBar. Its bar
  -- hangs 6px right of the frame and is 16px wide (Blizzard_SharedXML/SecureScrollTemplates.xml),
  -- so the frame stops 22px short of the panel's right edge and the bar lands in that margin; it
  -- is hidden while everything fits (scrollBarHideable, read by ScrollFrame_OnScrollRangeChanged).
  -- The cards hang off the scroll child: its width is the frame's, its height the taller column's
  -- (fitContent below).
  local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end
  scroll.scrollBarHideable = true
  if scroll.ScrollBar then scroll.ScrollBar:Hide() end
  scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -41)
  scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -22, 0)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(1, 1)
  scroll:SetScrollChild(content)

  -- Each column's cards, top to bottom, stacked 12px apart from 7px under the scroll frame's top
  -- (48px under the panel's, where they always started).
  local columns = { left = {}, right = {} }
  local function fitContent()
    local width = scroll:GetWidth() or 0
    if width > 0 then content:SetWidth(width) end
    local tallest = 0
    for _, cards in pairs(columns) do
      local height = 7
      for i, c in ipairs(cards) do height = height + (i > 1 and 12 or 0) + (c:GetHeight() or 0) end
      tallest = math.max(tallest, height)
    end
    content:SetHeight(tallest + Theme.pad.m)
  end
  scroll:HookScript("OnSizeChanged", fitContent)

  local refreshers = {}

  -- Hover explanation shared by a row's label and its control (edit box / toggle / duration
  -- segment) -- GameTooltip:SetOwner reads whichever widget the cursor is actually over as its
  -- owner, and Theme.TooltipAnchor(self) picks the side of the screen that has room from where
  -- THAT widget sits, so the tooltip lands correctly no matter which half of the row triggered
  -- it (see UI/Theme.lua's own comment on TooltipAnchor). Line 1 repeats the row's own label
  -- (the tooltip is reachable from either widget, so it always names itself); line 2 is one
  -- plain sentence; line 3 is the shipped default, computed once at build time from GC.DEFAULTS
  -- so it can never drift out of sync with Core/Init.lua.
  local function attachExplanation(widgets, labelText, sentence, defaultLineText)
    local function onEnter(self)
      GameTooltip:SetOwner(self, Theme.TooltipAnchor(self))
      local tip = GC.Util.ClientText
      GameTooltip:AddLine(tip(labelText))
      GameTooltip:AddLine(GC.Util.WrapText(tip(sentence)), B.tipWhite[1], B.tipWhite[2], B.tipWhite[3], true)
      GameTooltip:AddLine(tip(defaultLineText), B.text3[1], B.text3[2], B.text3[3])
      GameTooltip:Show()
    end
    local function onLeave() GameTooltip:Hide() end
    for _, w in ipairs(widgets) do
      w:SetScript("OnEnter", onEnter)
      w:SetScript("OnLeave", onLeave)
    end
  end

  -- Line 3 for a numeric field: the shipped default (GC.DEFAULTS.settings.sniper[key]),
  -- converted through the SAME toUI the field itself displays with, then suffixed for the
  -- field's own UI unit -- "g" (gold), "%" (percent) or " h" (hours) -- so the tooltip can
  -- never show a number in a different unit than the box the player is looking at.
  local function defaultLine(key, opts)
    local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
    local stored = d and d[key]
    -- A key kept out of DEFAULTS on purpose says its code default instead (opts.defaultValue).
    if stored == nil and opts.defaultValue then stored = opts.defaultValue() end
    local text = "?"
    if stored ~= nil then
      local ui = opts.toUI and opts.toUI(stored) or stored
      text = string.format("%.0f", ui)
      if opts.unit == "%" then text = text .. "%"
      elseif opts.unit == "g" then text = text .. "g"
      elseif opts.unit == "h" then text = text .. " h" end
    end
    return GC.L["Default: %s"]:format(text)
  end

  -- Line 3 for a toggle: the shipped default rendered as on/off rather than a unit figure.
  local function boolDefaultLine(key, onWhenUnset)
    local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
    local stored = d and d[key]
    if stored == nil then stored = onWhenUnset end
    return GC.L["Default: %s"]:format(stored and GC.L["on"] or GC.L["off"])
  end

  -- One card per settings group. Rows are laid out from the card's own top so the
  -- two columns can stack independently; height = 24 (title band) + n*STEP + 6 while every label
  -- holds one line, more when one wraps (flowCard).
  -- `withDefaultsButton` adds a small kit button (ghost/badge, like the duration segments) to
  -- the title band, right-aligned, that resets every field THIS card built back to
  -- GC.DEFAULTS -- only the two left cards (numeric-only) carry one; fieldRow below is what
  -- actually populates c.resets/c.displays as each row is built.
  local function card(parent, cardTitle, rowCount, withDefaultsButton)
    local c = Theme.Card(parent, Theme.color.panelHi, nil)
    c:SetHeight(24 + rowCount * STEP + 6)
    local t = Theme.Num(c, 9); t:SetJustifyH("LEFT"); t:SetPoint("TOPLEFT", Theme.pad.m, -8)
    t:SetText(cardTitle); t:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    function c.rowY(i) return -(24 + (i - 1) * STEP) end
    c.rows = {}
    if withDefaultsButton then
      c.resets, c.displays = {}, {}
      local resetBtn = Theme.Button(c, "ghost", "badge")
      resetBtn:SetSize(56, 14)
      resetBtn:SetPoint("TOPRIGHT", -Theme.pad.s, -7)
      resetBtn:SetLabel(GC.L["DEFAULTS"])
      -- As wide as its word: "ПО УМОЛЧАНИЮ" in a fixed 56px read "ПО УМОЛЧ..." (2026-11-06).
      if resetBtn.FitLabels then resetBtn:FitLabels({ GC.L["DEFAULTS"] }, 56) end
      resetBtn:SetScript("OnClick", function()
        local cfgTable = cfg()
        local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
        if not (cfgTable and d) then return end
        for _, key in ipairs(c.resets) do cfgTable[key] = d[key] end
        for _, display in ipairs(c.displays) do display() end
        settingsChanged()
      end)
    end
    return c
  end

  -- A row of a card: its label, and the control right of it (`width` px wide, its top `dy` px
  -- off the label's), in the order the rows are added. A row with no control is a note across the
  -- card.
  local function addRow(c, label, control, width, dy)
    c.rows[#c.rows + 1] = { label = label, control = control, width = width or 0, dy = dy or 0 }
  end

  -- A label and a row of buttons, each as wide as its words (flowCard): beside the label at the
  -- card's right edge while they fit there, else on lines of their own under it, as many as the
  -- card's width needs. Default price's four fit beside a label in no language at the narrowest
  -- window.
  local function addButtonsRow(c, label, buttons)
    c.rows[#c.rows + 1] = { label = label, buttons = buttons }
  end

  -- Lays a card's rows out from its width (M11: labels were cut with "..." at the smallest
  -- window, in most languages, and at the largest font scale in English too). Every label wraps
  -- in what its control leaves it, a word wider than that breaks rather than being cut, and a row
  -- is as tall as its label needs, never under the STEP rhythm. The label is bound by the width
  -- alone, never by a RIGHT anchor to its control, which would pin it to the control's height.
  -- The rows under a taller one move down, the card grows, and so does its column (fitContent).
  -- `c.footer` (VENDOR's Forget kept items) spans the card under the last row. Before the card
  -- has a width the labels keep one line, until its first OnSizeChanged.
  local function flowCard(c, width)
    width = width or c:GetWidth() or 0
    local y = 24
    -- A row hidden for now (the Skin row's reload hint) takes no room.
    local rows = {}
    for _, row in ipairs(c.rows) do
      if not row.hidden then rows[#rows + 1] = row end
    end
    for _, row in ipairs(rows) do
      local label = row.label
      if row.buttons then
        local total = 0
        for i, b in ipairs(row.buttons) do
          if b.FitLabels then b:FitLabels({ b.label or "" }, 40) end
          total = total + (b:GetWidth() or 40) + (i > 1 and 2 or 0)
        end
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", Theme.pad.m, -y)
        label:SetWordWrap(true)
        local words = label.GetUnboundedStringWidth and label:GetUnboundedStringWidth() or 0
        -- Beside the label, or under it from the card's left edge (before the card has a width,
        -- beside it until its first OnSizeChanged).
        local beside = width <= 0 or 2 * Theme.pad.m + words + Theme.pad.s + total <= width
        local x, labelTop = Theme.pad.m, y
        if beside then
          if width > 0 then label:SetWidth(width - 2 * Theme.pad.m - total - Theme.pad.s) end
          x = width - Theme.pad.m - total
        else
          if width > 0 then label:SetWidth(width - 2 * Theme.pad.m) end
          y = y + math.max(ROW_H, math.ceil(label:GetStringHeight())) + 4
        end
        for _, b in ipairs(row.buttons) do
          local w = b:GetWidth() or 40
          -- A line further down whenever the next would pass the card's right edge.
          if not beside and x > Theme.pad.m and x + w > width - Theme.pad.m then
            x, y = Theme.pad.m, y + ROW_H + 4
          end
          b:ClearAllPoints()
          b:SetPoint("TOPLEFT", x, -y)
          x = x + w + 2
        end
        -- Beside, the row is as tall as its label needs, as every row is; under it, one line of
        -- buttons more.
        y = beside and (labelTop + math.max(STEP, math.ceil(label:GetStringHeight()) + STEP - ROW_H)) or (y + STEP)
      else
        local room = width - 2 * Theme.pad.m - (row.control and row.width + Theme.pad.s or 0)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", Theme.pad.m, -y)
        if room > 0 then label:SetWidth(room) end
        label:SetWordWrap(true)
        if label.SetNonSpaceWrap then label:SetNonSpaceWrap(true) end
        if row.control then
          row.control:ClearAllPoints()
          row.control:SetPoint("TOPRIGHT", -Theme.pad.m, -y + row.dy)
        end
        y = y + math.max(STEP, math.ceil(label:GetStringHeight()) + STEP - ROW_H)
      end
    end
    if c.footer then
      c.footer:ClearAllPoints()
      c.footer:SetPoint("TOPLEFT", Theme.pad.m, -y + 3)
      c.footer:SetPoint("TOPRIGHT", -Theme.pad.m, -y + 3)
      y = y + STEP
    end
    c:SetHeight(y + 6)
  end

  -- Left column: WHAT COUNTS AS A DEAL above RISK CHECKS, both spanning the scroll child's left
  -- edge to its CENTER-7. Replaces the old DEAL THRESHOLDS/SAFETY split -- HOT/GOOD tier discounts
  -- moved out of the UI entirely (Core/DealMath.lua still reads their keys/defaults for row
  -- ordering; only the settings surface for them is gone) because nobody outside this codebase
  -- could say what "HOT -- min sold/day = 3" meant. What is left is the three numbers that
  -- decide whether a buy happens at all, and the three that decide when the engine stops
  -- trusting the data it is looking at.
  local whatCounts = card(content, GC.L["WHAT COUNTS AS A DEAL"], isForeverClient() and 8 or 7, true)
  whatCounts:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -7)
  whatCounts:SetPoint("RIGHT", content, "CENTER", -7, 0)
  columns.left[#columns.left + 1] = whatCounts

  -- Task S: RISK CHECKS (dumpTrendPct/spikeTrendPct/wallAbsorbHours) never built at all in Forever --
  -- every one of them feeds either SniperDecision.Evaluate's retail exit-price math or
  -- Flips.RecommendPost's queue-at-exit deflation, and both require a `sold`/`trend` figure
  -- (GC.Data.GetItemValue's `s`/`t` fields) that GC.ForeverScan.ValueFor never carries -- no
  -- Forever code path can ever act on them. Nothing anchors off RISK CHECKS' own position, so
  -- skipping it leaves no gap to reflow (whatCounts is simply the whole left column).
  local brakes
  if not isForeverClient() then
    brakes = card(content, GC.L["RISK CHECKS"], 3, true)
    brakes:SetPoint("TOPLEFT", whatCounts, "BOTTOMLEFT", 0, -12)
    brakes:SetPoint("RIGHT", content, "CENTER", -7, 0)
    columns.left[#columns.left + 1] = brakes
  end

  -- VENDOR (whether the Sell to vendor card lists anything, and the items kept for good): retail
  -- only, as the card itself is (UI/VendorSellCard.lua is not in the Forever TOC). It stacks under
  -- RISK CHECKS (under WHAT COUNTS where that is absent), never on the same anchor. VENDOR is 82
  -- while its label holds one line, which spec/button_label_width_spec.lua pins (flowCard).
  local vendor
  if not isForeverClient() then
    vendor = card(content, GC.L["VENDOR"], 2)
    vendor:SetPoint("TOPLEFT", brakes or whatCounts, "BOTTOMLEFT", 0, -12)
    vendor:SetPoint("RIGHT", content, "CENTER", -7, 0)
    columns.left[#columns.left + 1] = vendor
  end

  -- TOOLTIP (WoW: Forever): what GoldCap adds under an item that is no part of Deals, Sell or
  -- Buy: the disenchant value and its materials (Core/ForeverDisenchant.lua), a switch each
  -- (owner, 2026-11-16). Under WHAT COUNTS, the left column's only other card there.
  local tooltipCard
  if isForeverClient() then
    tooltipCard = card(content, GC.L["TOOLTIPS"], 2)
    tooltipCard:SetPoint("TOPLEFT", whatCounts, "BOTTOMLEFT", 0, -12)
    tooltipCard:SetPoint("RIGHT", content, "CENTER", -7, 0)
    columns.left[#columns.left + 1] = tooltipCard
  end

  -- LOOT (WoW: Forever): the card for valuable loot (UI/LootCard_Camelot.lua), from what worth, what
  -- gold an hour counts the farm session's items at (Core/ForeverFarm.lua), and the farm window over
  -- the game (UI/FarmMini_Camelot.lua). Under TOOLTIPS.
  local lootCard
  if isForeverClient() and GC.ForeverFarm then
    lootCard = card(content, GC.L["LOOT"], GC.FarmMini and 4 or 3)
    lootCard:SetPoint("TOPLEFT", tooltipCard, "BOTTOMLEFT", 0, -12)
    lootCard:SetPoint("RIGHT", content, "CENTER", -7, 0)
    columns.left[#columns.left + 1] = lootCard
  end

  -- Right column: POSTING, AUTOMATION & ALERTS, DISPLAY stacked, spanning the scroll child's
  -- CENTER+7 to its right edge.
  -- Three rows on retail: the cancel threshold (row 3, below) is retail only, like the groups
  -- whose floors it sits beside.
  local posting = card(content, GC.L["POSTING"], 3)
  posting:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -7)
  posting:SetPoint("LEFT", content, "CENTER", 7, 0)
  columns.right[#columns.right + 1] = posting

  -- Task S (V2: two rows fewer in Forever, not one -- Post above the cheapest joined
  -- capStopAndOpen, both built below only on retail) -- DISPLAY is anchored off AUTOMATION's own
  -- BOTTOMRIGHT, so a shorter card here reflows it up with no gap. The mouse wheel's row is the
  -- card's last in both games (WHEEL_ROW below).
  local automation = card(content, GC.L["AUTOMATION & ALERTS"], isForeverClient() and 8 or 9)
  automation:SetPoint("TOPRIGHT", posting, "BOTTOMRIGHT", 0, -12)
  automation:SetPoint("LEFT", content, "CENTER", 7, 0)
  columns.right[#columns.right + 1] = automation

  local display = card(content, GC.L["DISPLAY"], 4)
  display:SetPoint("TOPRIGHT", automation, "BOTTOMRIGHT", 0, -12)
  display:SetPoint("LEFT", content, "CENTER", 7, 0)
  columns.right[#columns.right + 1] = display

  local function fieldRow(cardFrame, i, labelText, key, opts, sentence)
    local box = makeEditBox(cardFrame, FIELD_W, ROW_H)
    box:SetPoint("TOPRIGHT", -Theme.pad.m, cardFrame.rowY(i))

    local label = Theme.Label(cardFrame, 12)
    label:SetPoint("TOPLEFT", Theme.pad.m, cardFrame.rowY(i))
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    addRow(cardFrame, label, box, FIELD_W)

    local refreshField = bindNumberField(box, key, opts)
    refreshers[#refreshers + 1] = refreshField
    if cardFrame.resets then
      cardFrame.resets[#cardFrame.resets + 1] = key
      cardFrame.displays[#cardFrame.displays + 1] = refreshField
    end

    attachExplanation({ label, box }, labelText, sentence, defaultLine(key, opts))
  end

  -- A stepper row, laid out as fieldRow's (label at the left, the control at the card's right edge,
  -- the card's DEFAULTS, the three-line tooltip): `opts.nameOf(value)` between a "<" and a ">" that
  -- step the stored whole number through opts.min..opts.max, tinted `opts.colorOf(value)`. For a
  -- setting whose numbers mean nothing to read (an item quality), where a typed box would.
  local function stepperRow(cardFrame, i, labelText, key, opts, sentence)
    local W, ARROW = 124, 18
    local control = CreateFrame("Frame", nil, cardFrame)
    control:SetSize(W, ROW_H)
    control:SetPoint("TOPRIGHT", -Theme.pad.m, cardFrame.rowY(i))
    local down = Theme.Button(control, "ghost", "badge")
    down:SetSize(ARROW, ROW_H)
    down:SetPoint("LEFT", control, "LEFT", 0, 0)
    down:SetLabel("<")
    local up = Theme.Button(control, "ghost", "badge")
    up:SetSize(ARROW, ROW_H)
    up:SetPoint("RIGHT", control, "RIGHT", 0, 0)
    up:SetLabel(">")
    local box = editBoxBg(control)
    box:SetPoint("TOPLEFT", down, "TOPRIGHT", 2, 0)
    box:SetPoint("BOTTOMRIGHT", up, "BOTTOMLEFT", -2, 0)
    local name = Theme.Label(box, 12)
    name:SetAllPoints()
    name:SetJustifyH("CENTER")

    local label = Theme.Label(cardFrame, 12)
    label:SetPoint("TOPLEFT", Theme.pad.m, cardFrame.rowY(i))
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    addRow(cardFrame, label, control, W)

    local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
    local function current()
      local c = cfg()
      local v = c and c[key]
      if type(v) ~= "number" or v ~= math.floor(v) or v < opts.min or v > opts.max then v = d and d[key] or opts.min end
      return v
    end
    local function paint()
      local v = current()
      name:SetText(opts.nameOf(v))
      local color = opts.colorOf(v)
      if color then name:SetTextColor(color.r, color.g, color.b) end
    end
    local function step(by)
      local c = cfg()
      if not c then return end
      local v = math.max(opts.min, math.min(opts.max, current() + by))
      local before = c[key]
      c[key] = v
      paint()
      if v ~= before then settingsChanged() end
    end
    down:SetScript("OnClick", function() step(-1) end)
    up:SetScript("OnClick", function() step(1) end)

    paint()
    refreshers[#refreshers + 1] = paint
    if cardFrame.resets then
      cardFrame.resets[#cardFrame.resets + 1] = key
      cardFrame.displays[#cardFrame.displays + 1] = paint
    end
    attachExplanation({ label, box, down, up }, labelText, sentence,
      GC.L["Default: %s"]:format(opts.nameOf(d and d[key] or opts.min)))
  end

  -- Task S: Forever's own minimum profit, one row a DEALS board (0.43.0): COMMODITIES' per buy
  -- (settings.sniper.foreverCommodityMinimumProfitCopper), ITEMS' per item
  -- (foreverMinimumProfitCopper), each its own key, copper units, never fieldRow. One minimum for
  -- both made 40s for gear empty COMMODITIES (2026-12-01). Three things differ from every other
  -- numeric row here: the unit (copper, not gold/percent/hours), the storage key (never retail's
  -- own minimumProfitCopper -- an edit here must not move retail's 5g), and an UNSET value's
  -- on-screen figure, which is whatever GC.ForeverDeals.MinimumProfit would actually apply to that
  -- board right now (the built-in 20c) rather than a flat GC.DEFAULTS lookup -- see
  -- bindNumberField's opts.defaultValue. Deliberately absent from GC.DEFAULTS (Core/Init.lua):
  -- ApplyDefaults must never stamp either key into an existing save. That also makes the card's
  -- own DEFAULTS button (below) do the right thing for free: it writes
  -- GC.DEFAULTS.settings.sniper[key] straight into the config, which is nil for a key that isn't
  -- there -- "forget my override", back to the built-in 20c.
  -- An amount typed as the game says money ("45s", "1g 50s"); "0" alone is zero. A bare number is
  -- refused with a line saying how to type it (the Forever minimum profit rows and LOOT's).
  local function typedMoney(text)
    local typed = text:gsub("%s+", ""):lower()
    if typed:match("^0+[gsc]?$") then return 0 end
    if typed:match("^[%d%.,]+$") then
      local errors = _G.UIErrorsFrame
      if errors and errors.AddMessage then
        errors:AddMessage(GC.Util.ClientText(GC.L["Type it with a unit: 50c, 5s or 1g"]), 1, 0.1, 0.1)
      end
      return nil
    end
    return GC.Util.ParseMoney(text)
  end

  -- The bounds of the Forever min-profit fields, in copper: here, so the suggested settings card
  -- below keeps to them too.
  local MONEY = { min = 0, max = 999999 }

  local function foreverMinProfitRow(cardFrame, i, board, labelText, sentence)
    -- Wide enough for the longest amount it holds, "99g 99s 99c", at the largest font scale.
    local MONEY_W = FIELD_W + 44
    local box = makeEditBox(cardFrame, MONEY_W, ROW_H)
    box:SetPoint("TOPRIGHT", -Theme.pad.m, cardFrame.rowY(i))

    local label = Theme.Label(cardFrame, 12)
    label:SetPoint("TOPLEFT", Theme.pad.m, cardFrame.rowY(i))
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    addRow(cardFrame, label, box, MONEY_W)

    local KEY = GC.ForeverDeals.MINIMUM_KEYS[board]
    -- Typed as the game says money: "45s", "1g", "1g 50s", and shown back that way. It took copper
    -- alone, "450" for 4s 50c (owner, 2026-12-01). A bare number is refused here, where every other
    -- GoldCap box reads it as gold: "50" made a player's minimum 50g and emptied both tabs (owner,
    -- 2026-12-02). The field keeps what it had and says how to type it. "0" stays a valid
    -- threshold: no minimum at all.
    local refreshField = bindNumberField(box, KEY, {
      min = MONEY.min, max = MONEY.max,
      defaultValue = function() return GC.ForeverDeals.MinimumProfit(cfg(), board) end,
      format = GC.Util.PlainMoney,
      parse = typedMoney,
    })
    refreshers[#refreshers + 1] = refreshField
    if cardFrame.resets then
      cardFrame.resets[#cardFrame.resets + 1] = KEY
      cardFrame.displays[#cardFrame.displays + 1] = refreshField
    end

    -- Line 3 is the shipped BUILT-IN default (20c), like every other field's tooltip.
    local defaultText = GC.L["Default: %s"]:format(GC.Util.CoinText(GC.ForeverDeals.C.MIN_PROFIT_COPPER))
    attachExplanation({ label, box }, labelText, sentence, defaultText)
  end

  -- WALLET_PCT/GOLD keep their long-standing bounds; ROI is new (minimumRoi wasn't exposed in
  -- the UI before). `unit` picks defaultLine's suffix above -- "g" for gold, "%" for percent.
  local ROI = { min = 10, max = 200,
    toUI = function(v) return v * 100 end, toStorage = function(v) return v / 100 end, unit = "%" }
  local WALLET_PCT = { min = 1, max = 20,
    toUI = function(v) return v * 100 end, toStorage = function(v) return v / 100 end, unit = "%" }
  local GOLD = { min = 1, max = 100000,
    toUI = function(v) return v / 10000 end,
    toStorage = function(v) return v * 10000 end, unit = "g" }
  local UNITS = { min = 1, max = GC.SniperDecision and GC.SniperDecision.MAX_QUANTITY_CEILING or 200 }

  -- Task S: WHAT COUNTS AS A DEAL (each row as tall as its text needs, flowCard). Forever fills it
  -- differently, one row more than retail: its own min-profit row a board, Max wallet, a grey note
  -- about the vendor-row wallet carve-out (Core/ForeverDeals.lua's BuyLimits), then Max units. The
  -- right column (POSTING, AUTOMATION & ALERTS, DISPLAY) stays the taller, so the window does not
  -- grow for it. Min return per buy % (minimumRoi) is retail-Evaluate-only --
  -- GC.SniperDecision.EvaluateCeiling/EvaluateCeilingLot (the whole of a Forever Check) never
  -- reference it -- so it is skipped, not merely hidden behind something else.
  if isForeverClient() then
    -- Each named by its DEALS tab, in the tab's own words.
    local commodities, items = GC.L["COMMODITIES"], GC.L["ITEMS"]
    foreverMinProfitRow(whatCounts, 1, "commodities", (GC.L["%s: min profit per buy"]):format(commodities),
      (GC.L["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."]):format(commodities))
    foreverMinProfitRow(whatCounts, 2, "items", (GC.L["%s: min profit per item"]):format(items),
      (GC.L["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."]):format(items))
  else
    fieldRow(whatCounts, 1, GC.L["Min profit per buy (gold)"], "minimumProfitCopper", GOLD,
      GC.L["Skip a buy unless it clears at least this much after the AH cut."])
    -- min 10 (10%) matches Core/SniperDecision.lua's normalizeConfig floor of 0.10 exactly --
    -- the box must not accept anything that floor would just silently re-clamp back up.
    fieldRow(whatCounts, 2, GC.L["Min return per buy %"], "minimumRoi", ROI,
      GC.L["Skip a buy unless the profit is at least this share of what you pay."])
  end
  -- The player's own two filters (GC.SniperDecision.PlayerFilters; Discord 2026-12-11), both games:
  -- the discount with the other "skip unless" rows, the gold cap with the wallet share it joins.
  -- 0 is off for both, and what ships.
  fieldRow(whatCounts, 3, GC.L["Min discount %"], "minDiscountPct", { min = 0, max = 99, unit = "%" },
    GC.L["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."])
  fieldRow(whatCounts, 4, GC.L["Max wallet per buy %"], "maxCapitalShare", WALLET_PCT,
    GC.L["Never spend more than this share of your gold on one purchase."])
  fieldRow(whatCounts, 5, GC.L["Max gold per buy"], "maxBuyCopper", { min = 0, max = 1000000,
    toUI = function(v) return v / 10000 end, toStorage = function(v) return v * 10000 end, unit = "g" },
    GC.L["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."])
  if isForeverClient() then
    -- Core/ForeverDeals.lua's BuyLimits: retail's 5% share left nothing to buy at low level --
    -- at that shipped 5% or above, a vendor row gets half the wallet and a market row a quarter
    -- (the player's own share where that is larger). A player who lowered it gets exactly what
    -- they typed, unclamped by this carve-out.
    -- A row of its own: it runs to three lines across the card, and the row under it moves down
    -- for them rather than being drawn over.
    local note = Theme.Num(whatCounts, 9)
    note:SetPoint("TOPLEFT", Theme.pad.m, whatCounts.rowY(6))
    note:SetJustifyH("LEFT")
    note:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    note:SetText(GC.L["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."])
    addRow(whatCounts, note)
  end
  -- The engine's own bounds (SniperDecision.MAX_QUANTITY_CEILING), for the same reason as the
  -- ROI floor above. A ceiling and not a target: what a buy actually takes is still set by how
  -- fast the item sells, the wallet share above and the profit floors. Untouched by Forever
  -- (Core/ForeverDeals.lua's BuyLimits forwards maxQuantity as-is for both lead kinds).
  fieldRow(whatCounts, isForeverClient() and 7 or 6, GC.L["Max units per buy"], "maxQuantity", UNITS,
    GC.L["The most units one purchase may take. How fast the item sells can still make it fewer."])
  -- The lowest item quality DEALS finds under the market (GC.DealMath.QualityAdmits), both clients:
  -- the quality's name in its own colour, not a number nobody reads as a quality. Not a dropdown:
  -- MenuUtil is not verified on WoW: Forever.
  do
    local NAMES = { [0] = GC.L["Poor"], GC.L["Common"], GC.L["Uncommon"], GC.L["Rare"], GC.L["Epic"] }
    stepperRow(whatCounts, isForeverClient() and 8 or 7, GC.L["Lowest item quality"], "lowestQuality", {
      min = 0, max = GC.DealMath and GC.DealMath.QUALITY_MAX or 4,
      nameOf = function(q) return NAMES[q] or tostring(q) end,
      colorOf = function(q) return Theme.QualityColor and Theme.QualityColor(q, true) or nil end,
    }, GC.L["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."])
  end

  -- Suggested by goldcap.gg (WoW: Forever): the settings goldcap.gg suggests for this character's
  -- market (Core/SuggestedSettings.lua), at the top of the left column, only while there are some.
  -- Each setting says what it is now and what is suggested, kept to the bounds its own field keeps
  -- to, and why. APPLY writes them as a card's DEFAULTS does; NOT NOW puts the card away until the
  -- next /reload. Either way the card goes and WHAT COUNTS moves back up. A suggestion the settings
  -- already hold shows no card.
  local suggestion = isForeverClient() and GC.SuggestedSettings and GC.SuggestedSettings.ForCurrent()
  if suggestion then
    local RANGE = { foreverCommodityMinimumProfitCopper = MONEY, foreverMinimumProfitCopper = MONEY,
      maxCapitalShare = WALLET_PCT, maxQuantity = UNITS, postDuration = { min = 1, max = 3 } }
    local BOARD = { foreverCommodityMinimumProfitCopper = "commodities", foreverMinimumProfitCopper = "items" }
    local LABEL = {
      foreverCommodityMinimumProfitCopper = (GC.L["%s: min profit per buy"]):format(GC.L["COMMODITIES"]),
      foreverMinimumProfitCopper = (GC.L["%s: min profit per item"]):format(GC.L["ITEMS"]),
      maxCapitalShare = GC.L["Max wallet per buy %"], maxQuantity = GC.L["Max units per buy"],
      postDuration = GC.L["Duration"],
    }
    local WHY = {
      raise_floor_losses = GC.L["Raised: buys under this profit lost gold on your market."],
      lower_floor_fast_market = GC.L["Lowered: your market sells fast enough for smaller profits."],
      wallet_band = GC.L["Fitted to the gold you usually carry."],
      duration_24h = GC.L["24-hour listings sell better on your market."],
      duration_8h = GC.L["8-hour listings sell better on your market."],
      quantity_cap = GC.L["Capped at what your market can sell of one item."],
    }
    local hours = durationHours()
    -- As the field would store it: in the field's own units, within its bounds, whole.
    local function clamped(key, value)
      local r = RANGE[key]
      local ui = r.toUI and r.toUI(value) or value
      ui = math.floor(math.min(r.max, math.max(r.min, ui)) + 0.5)
      return r.toStorage and r.toStorage(ui) or ui
    end
    local function current(key)
      local c = cfg() or {}
      if BOARD[key] then return GC.ForeverDeals.MinimumProfit(c, BOARD[key]) end
      if key == "postDuration" then return storedDurationIndex() end
      local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
      return c[key] or d and d[key] or RANGE[key].min
    end
    local function shown(key, value)
      if BOARD[key] then return GC.Util.PlainMoney(value) end
      if key == "maxCapitalShare" then return ("%d%%"):format(math.floor(value * 100 + 0.5)) end
      if key == "postDuration" then return hours[value] .. "H" end
      return tostring(value)
    end

    local values, differs = {}, false
    for key, want in pairs(suggestion.settings) do
      values[key] = clamped(key, want)
      differs = differs or values[key] ~= current(key)
    end
    if differs then
      local box = card(content, GC.L["Suggested by goldcap.gg"], 6)
      box:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -7)
      box:SetPoint("RIGHT", content, "CENTER", -7, 0)
      whatCounts:ClearAllPoints()
      whatCounts:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -12)
      whatCounts:SetPoint("RIGHT", content, "CENTER", -7, 0)
      table.insert(columns.left, 1, box)

      local figures = {}
      for _, key in ipairs(GC.SuggestedSettings.KEYS) do
        if values[key] ~= nil then
          local label = Theme.Label(box, 12)
          label:SetJustifyH("LEFT")
          label:SetText(LABEL[key])
          addRow(box, label)
          local figure = Theme.Num(box, 11)
          figure:SetJustifyH("LEFT")
          addRow(box, figure)
          figures[key] = figure
          local why = WHY[suggestion.why[key]]
          if why then
            local note = Theme.Num(box, 9)
            note:SetJustifyH("LEFT")
            note:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
            note:SetText(why)
            addRow(box, note)
          end
        end
      end
      -- Now against suggested, read again on every show: a field may have changed since.
      local function paint()
        for key, figure in pairs(figures) do
          figure:SetText((GC.L["%s now, %s suggested"]):format(shown(key, current(key)), shown(key, values[key])))
        end
      end
      paint()
      refreshers[#refreshers + 1] = paint

      local shared = Theme.Num(box, 9)
      shared:SetJustifyH("LEFT")
      shared:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
      shared:SetText(GC.L["Settings are shared by all your characters."])
      local apply = Theme.Button(box, "active", "badge")
      apply:SetSize(56, ROW_H)
      apply:SetLabel(GC.L["APPLY"])
      local notNow = Theme.Button(box, "ghost", "badge")
      notNow:SetSize(56, ROW_H)
      notNow:SetLabel(GC.L["NOT NOW"])
      addButtonsRow(box, shared, { apply, notNow })

      local function dismiss()
        box:Hide()
        for i, c in ipairs(columns.left) do
          if c == box then table.remove(columns.left, i) break end
        end
        whatCounts:ClearAllPoints()
        whatCounts:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -7)
        whatCounts:SetPoint("RIGHT", content, "CENTER", -7, 0)
        fitContent()
      end
      apply:SetScript("OnClick", function()
        local c = cfg()
        if not c then return end
        for key, value in pairs(values) do c[key] = value end
        for _, refresh in ipairs(refreshers) do refresh() end
        settingsChanged()
        dismiss()
      end)
      notNow:SetScript("OnClick", dismiss)
    end
  end

  -- Task S: the whole RISK CHECKS card is retail-only (see its own `local brakes` comment above) --
  -- dumpTrendPct, spikeTrendPct and wallAbsorbHours are never built at all in Forever.
  if brakes then
    fieldRow(brakes, 1, GC.L["Dump-trend cap %"], "dumpTrendPct", { min = 1, max = 99, unit = "%" },
      GC.L["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."])
    -- Spike threshold above 99 is legitimate (observed trends run past +200%), so its cap is
    -- 500 rather than dumpTrendPct's 99 -- matching SniperDecision.normalizeConfig's clamp so
    -- the box can never store a value the engine would then silently re-clamp.
    -- Names what actually moves. Nothing deflates the market value: what the threshold deflates
    -- is the price the resale is projected to EXIT at -- SniperDecision's release ceiling on the
    -- buy side, and the stored target a Sell queue posts against on the other -- both of which
    -- come from a 24-hour tape that a spike drags up with it.
    fieldRow(brakes, 2, GC.L["Spike-trend threshold %"], "spikeTrendPct", { min = 1, max = 500, unit = "%" },
      GC.L["Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down."])
    -- 0 disables the velocity release outright; 6 is normalizeConfig's own ceiling.
    fieldRow(brakes, 3, GC.L["Wall absorb window (hours)"], "wallAbsorbHours", { min = 0, max = 6, unit = "h" },
      GC.L["How many hours of normal sales a wall under your exit may hold before the deal is refused."])
  end

  -- Segmented duration, not a fieldRow: three 40x20 kit buttons chained from the card's right
  -- edge, rightmost (longest) placed first so each earlier one anchors off the one already
  -- placed. Labels come from durationHours() -- 12H/24H/48H on retail, 2H/8H/24H in WoW: Forever
  -- -- shortest to longest, matching the wire order bindDurationSegments assumes.
  do
    local hours = durationHours()

    local hLong = Theme.Button(posting, "ghost", "badge")
    hLong:SetSize(40, ROW_H)
    hLong:SetPoint("TOPRIGHT", -Theme.pad.m, posting.rowY(1))
    hLong:SetLabel(hours[3] .. "H")

    local hMid = Theme.Button(posting, "ghost", "badge")
    hMid:SetSize(40, ROW_H)
    hMid:SetPoint("RIGHT", hLong, "LEFT", -2, 0)
    hMid:SetLabel(hours[2] .. "H")

    local hShort = Theme.Button(posting, "ghost", "badge")
    hShort:SetSize(40, ROW_H)
    hShort:SetPoint("RIGHT", hMid, "LEFT", -2, 0)
    hShort:SetLabel(hours[1] .. "H")

    local label = Theme.Label(posting, 12)
    label:SetPoint("TOPLEFT", Theme.pad.m, posting.rowY(1))
    label:SetJustifyH("LEFT")
    -- M11: "Auction duration" truncated to "Auction du..." at the 640 minimum / 1.3x scale --
    -- relabeled to the shorter "Duration" (no spec pins on the string).
    label:SetText(GC.L["Duration"])
    -- The three segments and their two 2px gaps, placed by the rightmost one.
    addRow(posting, label, hLong, 3 * 40 + 2 * 2)

    refreshers[#refreshers + 1] = bindDurationSegments({ hShort, hMid, hLong })

    -- Not a fieldRow, so it gets its own explanation wiring: the "control" side is all three
    -- segment buttons rather than one edit box. Default hours read off GC.DEFAULTS.postDuration
    -- through the same wire index, into the same hours table the segments themselves used.
    local d = GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
    local defaultIndex = d and (d.postDuration == 1 or d.postDuration == 2 or d.postDuration == 3)
      and d.postDuration or 2
    local defaultHours = hours[defaultIndex]
    attachExplanation({ label, hShort, hMid, hLong }, GC.L["Duration"],
      GC.L["Default listing length for the Sell tab."],
      GC.L["Default: %s"]:format(defaultHours .. " h"))
  end

  -- The seller's default price (owner, 2026-10-25): what every item on the Sell tab opens at, the
  -- item panel's chips chosen once -- GOLDCAP, MATCH, UNDERCUT or MARKET, never COST, which is
  -- selling for nothing. GC.Sell.DefaultPrice reads it and Core/SellPositions.lua's
  -- decoratePosition prices by it, a group's floor and GoldCap's own still holding. Retail only,
  -- beside the groups whose floors it keeps to, and not in GC.DEFAULTS: unset is GoldCap's own
  -- price (the precedent cancelUndercutPct set). The rule in words under the buttons, as the
  -- design draws it, and on hover like every row.
  if not isForeverClient() then
    local labelText = GC.L["Default price"]
    local sentence = GC.L["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."]
    local label = Theme.Label(posting, 12)
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    local choices = { { "goldcap", GC.L["GOLDCAP"] }, { "match", GC.L["MATCH"] },
      { "under", GC.L["UNDERCUT"] }, { "market", GC.L["MARKET"] } }
    local buttons = {}
    local function paintChoice()
      local c = cfg()
      local current = c and c.defaultPrice or "goldcap"
      for i, b in ipairs(buttons) do b:SetVariant(choices[i][1] == current and "active" or "ghost") end
    end
    for i, choice in ipairs(choices) do
      local b = Theme.Button(posting, "ghost", "badge")
      b:SetSize(48, ROW_H)
      b:SetLabel(choice[2])
      b:SetScript("OnClick", function()
        local c = cfg()
        if not c then return end
        c.defaultPrice = choice[1] ~= "goldcap" and choice[1] or nil
        paintChoice()
        -- The Sell tab prices by it at once, where it is built: every row, the dock and the queue.
        if GC.SellView and GC.SellView.attached and GC.SellView.attached() and GC.SellCompose
            and GC.SellCompose.Positions then
          GC.SellCompose.Positions()
          GC.SellView.render()
        end
      end)
      buttons[i] = b
    end
    addButtonsRow(posting, label, buttons)
    refreshers[#refreshers + 1] = paintChoice
    local note = Theme.Num(posting, 9)
    note:SetJustifyH("LEFT")
    note:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    note:SetText(sentence)
    addRow(posting, note)
    local widgets = { label }
    for _, b in ipairs(buttons) do widgets[#widgets + 1] = b end
    attachExplanation(widgets, labelText, sentence, GC.L["Default: %s"]:format(GC.L["GOLDCAP"]))
  end

  -- Buy runs (Core/AppRuns.lua / Core/BuyRun.lua): how far over a line's usual price the BUY
  -- tab will still buy. Same settings.sniper table every other numeric field here reads, per
  -- Core/Init.lua's own comment on buyCapPct.
  --
  -- Task S: kept in Forever, unlike capStopAndOpen below -- the BUY tab's rail button carries no
  -- IsForever gate at all (UI/SniperFrame.lua's rail wiring). Its usualUnit() takes the community
  -- price there and refuses the player's own single scan, so a line the Companion's data does not
  -- cover has no usual price and no cap.
  fieldRow(posting, 2, GC.L["Buy cap (% of usual price)"], "buyCapPct", { min = 100, max = 300, unit = "%" },
    GC.L["The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest."])

  -- The cancel queue's threshold (Core/CancelQueue.lua's undercutPct, read by
  -- Services/Sell/Compose.lua). Retail only, beside the followed groups it goes with. Deliberately
  -- not in GC.DEFAULTS, the precedent foreverMinProfitRow set: an unset key is 0 in code, and a
  -- save that never had it stays as it was.
  if not isForeverClient() then
    fieldRow(posting, 3, GC.L["Min. undercut to cancel (%)"], "cancelUndercutPct",
      { min = 0, max = 20, unit = "%", defaultValue = function() return 0 end },
      GC.L["Cancel only when someone undercuts you by more than this percent. At 0 any undercut counts. Lots far below their value are always queued."])
  end

  local function toggleRow(cardFrame, i, labelText, key, sentence, onWhenUnset, onChange)
    local box = makeToggle(cardFrame)
    box:SetPoint("TOPRIGHT", -Theme.pad.m, cardFrame.rowY(i))

    local label = Theme.Label(cardFrame, 12)
    label:SetPoint("TOPLEFT", Theme.pad.m, cardFrame.rowY(i))
    label:SetJustifyH("LEFT")
    label:SetText(labelText)
    addRow(cardFrame, label, box, box:GetWidth())

    refreshers[#refreshers + 1] = bindCheckbox(box, key, onWhenUnset, onChange)
    attachExplanation({ label, box }, labelText, sentence, boolDefaultLine(key, onWhenUnset))
  end

  -- WoW: Forever's row 3 (retail has the cancel threshold): on until the player turns it off.
  if isForeverClient() then
    toggleRow(posting, 3, GC.L["Post slow sellers for 24 h"], "foreverSlowSellers24h",
      GC.L["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."], true)
  end

  if tooltipCard then
    toggleRow(tooltipCard, 1, GC.L["Disenchant value"], "tipDisenchant",
      GC.L["Under gear in the item tooltip: what one disenchant is worth on average at your scan's prices."], true)
    toggleRow(tooltipCard, 2, GC.L["Disenchant materials"], "tipDisenchantMats",
      GC.L["Under the disenchant value: each material with how many, its price and its chance."], true)
  end

  if lootCard then
    local FARM = GC.ForeverFarm
    toggleRow(lootCard, 1, GC.L["Card for valuable loot"], "lootCard",
      GC.L["A small card when you loot an item worth at least the amount below, after the AH cut, or of rare quality or better. It plays your deal sound. Click it to close it."], true)
    local MONEY_W = FIELD_W + 44
    local box = makeEditBox(lootCard, MONEY_W, ROW_H)
    box:SetPoint("TOPRIGHT", -Theme.pad.m, lootCard.rowY(2))
    local minLabel = Theme.Label(lootCard, 12)
    minLabel:SetPoint("TOPLEFT", Theme.pad.m, lootCard.rowY(2))
    minLabel:SetJustifyH("LEFT")
    minLabel:SetText(GC.L["Card for one item worth"])
    addRow(lootCard, minLabel, box, MONEY_W)
    refreshers[#refreshers + 1] = bindNumberField(box, "lootCardMin", { min = 0, max = 99999999,
      defaultValue = function() return FARM.C.CARD_MIN end, format = GC.Util.PlainMoney, parse = typedMoney })
    attachExplanation({ minLabel, box }, GC.L["Card for one item worth"],
      GC.L["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."],
      GC.L["Default: %s"]:format(GC.Util.CoinText(FARM.C.CARD_MIN)))
    local basisText = GC.L["Gold an hour counts items at"]
    local basisLabel = Theme.Label(lootCard, 12)
    basisLabel:SetJustifyH("LEFT")
    basisLabel:SetText(basisText)
    local choices = { { "best", GC.L["BEST"] }, { "vendor", GC.L["VENDOR"] }, { "ah", GC.L["AH"] } }
    local buttons = {}
    local function paintBasis()
      local current = FARM.Basis(cfg())
      for i, b in ipairs(buttons) do b:SetVariant(choices[i][1] == current and "active" or "ghost") end
    end
    for i, choice in ipairs(choices) do
      local b = Theme.Button(lootCard, "ghost", "badge")
      b:SetSize(48, ROW_H)
      b:SetLabel(choice[2])
      b:SetScript("OnClick", function()
        local c = cfg()
        if not c then return end
        c.farmBasis = choice[1] ~= "best" and choice[1] or nil
        paintBasis()
        if GC.Sold and GC.Sold.RefreshIfShown then GC.Sold.RefreshIfShown() end
      end)
      buttons[i] = b
    end
    addButtonsRow(lootCard, basisLabel, buttons)
    refreshers[#refreshers + 1] = paintBasis
    local widgets = { basisLabel }
    for _, b in ipairs(buttons) do widgets[#widgets + 1] = b end
    attachExplanation(widgets, basisText,
      GC.L["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."],
      GC.L["Default: %s"]:format(GC.L["BEST"]))
    -- Off until turned on; the window shows or goes as the box is clicked.
    if GC.FarmMini then
      toggleRow(lootCard, 4, GC.L["Farm window"], "farmMini",
        GC.L["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."],
        false, function(on) GC.FarmMini.SetOn(on) end)
    end
  end

  -- The board no longer has a HOT tier -- it rings on SAFE -- so the toggle follows.
  toggleRow(automation, 1, GC.L["Sound on SAFE deal"], "sound",
    GC.L["Play a sound when a checked deal turns SAFE."])
  -- Which sound, and how loud (UI/DealSound.lua): players asked for a quieter one than the raid's
  -- ready check (owner, 2026-11-23). Same shape as Language and Skin below: a ghost button showing
  -- the pick, a radio menu of the game's own sounds; picking one plays it, so the menu is also how
  -- a player hears them.
  do
    local DS = GC.DealSound
    local soundLabel = Theme.Label(automation, 12)
    soundLabel:SetPoint("TOPLEFT", Theme.pad.m, automation.rowY(2))
    soundLabel:SetJustifyH("LEFT")
    soundLabel:SetText(GC.L["Deal sound"])

    local soundBtn = Theme.Button(automation, "ghost", "plaque")
    soundBtn:SetSize(120, 26)
    soundBtn:SetPoint("TOPRIGHT", -Theme.pad.m, automation.rowY(2) + 3)
    addRow(automation, soundLabel, soundBtn, 120, 3)

    local function displaySound()
      if DS then soundBtn:SetLabel(DS.Name(DS.Chosen(cfg()))) end
    end
    soundBtn:SetScript("OnClick", function(self)
      local menu = _G.MenuUtil
      if not (DS and menu and menu.CreateRadioContextMenu) then return end
      local entries = {}
      for _, choice in ipairs(DS.CHOICES) do
        entries[#entries + 1] = { GC.Util.ClientText(DS.Name(choice.id)), choice.id }
      end
      menu.CreateRadioContextMenu(self,
        function(id) return DS.Chosen(cfg()) == id end,
        function(id)
          local c = cfg()
          if c then c.dealSound = id end
          displaySound()
          DS.Play(c, id)
        end,
        unpack(entries))
    end)
    refreshers[#refreshers + 1] = displaySound
    attachExplanation({ soundLabel, soundBtn }, GC.L["Deal sound"],
      GC.L["The sound a deal makes when it turns SAFE or a new one shows up. Pick one to hear it."],
      GC.L["Default: %s"]:format(DS and DS.Name(DS.DEFAULT) or ""))
  end
  toggleRow(automation, 3, GC.L["Even with sound effects off"], "soundMaster",
    GC.L["On: the deal sound plays at the game's master volume, even with sound effects muted. Off: it follows the sound effects volume."], true)
  -- Final fix wave (item 5): the plain "Auto-scan by default" label read as if toggling it
  -- would also start/stop a session already in progress -- it only decides whether Auto is
  -- armed the NEXT time the Auction House is opened; it deliberately does not touch a live
  -- Auto session (see Core/Init.lua's OnAuctionHouseShow / SniperFrame.lua's Auto wiring).
  toggleRow(automation, 4, GC.L["Auto-scan on next AH visit"], "auto",
    GC.L["Start scanning as soon as the auction house opens."])
  -- settings.sniper.autoOpen (Core/Init.lua, on by default), read when the auction house opens
  -- (UI/SniperFrame.lua's OnAuctionHouseShow). It had no switch: a player who did not want the
  -- window over the auction house could not say so (owner, 2026-11-06). The line under it says
  -- where the window is when it does not open by itself, in plain sight rather than on hover.
  toggleRow(automation, 5, GC.L["Open GoldCap with the auction house"], "autoOpen",
    GC.L["Show the GoldCap window as soon as the auction house opens."])
  do
    local note = Theme.Num(automation, 9)
    note:SetPoint("TOPLEFT", Theme.pad.m, automation.rowY(6))
    note:SetJustifyH("LEFT")
    note:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    note:SetText(GC.L["Off: open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."])
    addRow(automation, note)
  end

  -- Sell tab overcut (Core/Flips.lua, RecommendPost): the highest occupied rung the item's
  -- floor still reaches within a day. Off = post at the cheapest ask.
  --
  -- V2: retail-only, same pattern as capStopAndOpen below. Core/SellPositions.lua's
  -- decoratePosition threads this into OvercutCandidate as quarterUnit/reachUnit, built from
  -- marketStats.p25/reach -- and GC.ForeverScan.ValueFor never forwards a p25 or a reach figure
  -- (Forever's fold is one snapshot, not a 24h trend), so that candidate is always nil for a
  -- pure-Forever item and the toggle has no effect there at all. The CHANGELOG promises Forever's
  -- Settings shows only what applies -- one row fewer in AUTOMATION & ALERTS above reflows
  -- DISPLAY up with no gap, same as the other three hidden rows.
  if not isForeverClient() then
    toggleRow(automation, 7, GC.L["Post above the cheapest"], "overcut",
      GC.L["Sell tab posts one rung above the cheapest ask when the book says it sells just as fast."])
  end

  -- Live price caps (Core/Caps.lua): the same stop-and-open reaction the row's own click
  -- already does, run automatically the first time a cap fires. Off by default -- see
  -- Core/Init.lua's DEFAULTS comment on capStopAndOpen.
  --
  -- Task S: retail-only, never built in Forever. A cap row exists only through Core/Caps.lua --
  -- "the alert-group ceilings the site ships through the companion" (its own header comment) --
  -- and the site never tracks WoW: Forever's economy at all, so GoldCap_AppRuns carries no
  -- Forever caps and drainCapPings (UI/SniperFrame.lua) can never see a Forever row with
  -- `decision.cap` set. GC.ForeverDeals never touches GC.Caps. No Forever code path can ever
  -- act on this key -- one row fewer in AUTOMATION & ALERTS above reflows DISPLAY up with no gap.
  if not isForeverClient() then
    toggleRow(automation, 8, GC.L["Stop and open the buy window on your price"], "capStopAndOpen",
      GC.L["When a listing meets a price you set on the site, stop scanning and open its buy window."])
  end

  -- WoW: Forever's BUY in the DEALS list bidding at once on a lot just checked under the pointer
  -- (UI/SniperFrame.lua's GC.Sniper._OneClick), on until the player turns it off. Retail's BUY opens
  -- the buy window, and has no such row.
  if isForeverClient() then
    toggleRow(automation, 7, GC.L["Buy from the list in one click"], "oneClickBuy",
      GC.L["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row, and the buy window opens to show it. Without the mark, or when off, BUY opens the buy window, and you buy there."], true)
  end

  -- The mouse wheel over the buy window presses its main button (GC.Sniper.WheelStep in
  -- UI/SniperFrame.lua), off by default. In both games, so it is the card's last row: 8 under
  -- Forever's seven, 9 under retail's eight. Its sentence also names the key that does the same,
  -- which nothing else in the addon points to.
  local WHEEL_ROW = isForeverClient() and 8 or 9
  toggleRow(automation, WHEEL_ROW, GC.L["Mouse wheel on the buy window"], "wheelStep",
    GC.L["Each turn of the mouse wheel over the buy window presses its main button: Check, Buy or Confirm, one step per turn. To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."])

  -- VENDOR's label is short in every language, the whole rule in the hover sentence, and
  -- spec/button_label_width_spec.lua holds it to one line of its row at the largest font scale
  -- in the narrowest window. Should it still need more, it wraps like every row (flowCard), and
  -- Forget kept items, the card's footer, moves down with it.
  if vendor then
    toggleRow(vendor, 1, GC.L["Better at vendor"], "vendorWorth",
      GC.L["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."])

    local forget = Theme.Button(vendor, "ghost", "plaque")
    forget:SetHeight(26)
    forget:SetLabel(GC.L["Forget kept items"])
    vendor.footer = forget

    local function paintForget()
      if next(GC.db and GC.db.vendorKeep or {}) ~= nil then forget:Enable() else forget:Disable() end
    end
    forget:SetScript("OnClick", function()
      if GC.db then GC.db.vendorKeep = {} end
      paintForget()
      if GC.VendorSellCard and GC.VendorSellCard.Refresh then GC.VendorSellCard.Refresh() end
    end)
    refreshers[#refreshers + 1] = paintForget
  end

  -- I1: this label once ran straight into the readout at the 640 minimum. Budget there: 12
  -- (pad.m) + label + 8 (pad.s) + 48 (readout) + 8 (pad.s) + 110 (slider track) + 12 (pad.m) =
  -- the card (256) -> the label gets 58px, and wraps in them (flowCard).
  local scaleLabel = Theme.Label(display, 12)
  scaleLabel:SetPoint("TOPLEFT", Theme.pad.m, display.rowY(1))
  scaleLabel:SetText(GC.L["Font scale"])

  local slider, sliderTrack = makeSlider(display, 110, 0.9, 1.3, 0.05)
  sliderTrack:SetPoint("TOPRIGHT", -Theme.pad.m, display.rowY(1) - 8)

  local scaleReadout = Theme.Num(display, 12)
  scaleReadout:SetWidth(48)
  scaleReadout:SetPoint("RIGHT", sliderTrack, "LEFT", -Theme.pad.s, 0)

  -- The track places the row's controls (the readout hangs off it), 8px under the label's top.
  addRow(display, scaleLabel, sliderTrack, 110 + Theme.pad.s + 48, -8)

  refreshers[#refreshers + 1] = bindFontSlider(slider, scaleReadout)

  local windowLabel = Theme.Label(display, 12)
  windowLabel:SetPoint("TOPLEFT", Theme.pad.m, display.rowY(2))
  windowLabel:SetText(GC.L["Window position & size"])

  local resetBtn = Theme.Button(display, "ghost", "plaque")
  resetBtn:SetSize(120, 26)
  resetBtn:SetPoint("TOPRIGHT", -Theme.pad.m, display.rowY(2) + 3)
  resetBtn:SetLabel(GC.L["RESET WINDOW"])
  resetBtn:SetScript("OnClick", resetWindow)

  addRow(display, windowLabel, resetBtn, 120, 3)

  -- Language. A twelve-way choice is not a segment group, and this addon embeds no dropdown
  -- library -- MenuUtil is the engine's own menu framework (Patch 11.0, the replacement for
  -- the deprecated UIDropDownMenu), so the button just opens a radio context menu.
  --
  -- The picker exists because Ukrainian cannot be detected: there is no Ukrainian WoW client
  -- and GetLocale() never returns ukUA. It serves anyone on an English client who would
  -- rather read their own language too, but that is the side effect, not the reason.
  local langLabel = Theme.Label(display, 12)
  langLabel:SetPoint("TOPLEFT", Theme.pad.m, display.rowY(3))
  langLabel:SetText(GC.L["Language"])

  local langBtn = Theme.Button(display, "ghost", "plaque")
  langBtn:SetSize(120, 26)
  langBtn:SetPoint("TOPRIGHT", -Theme.pad.m, display.rowY(3) + 3)

  addRow(display, langLabel, langBtn, 120, 3)

  local function localeSetting()
    return (GC.db and GC.db.settings and GC.db.settings.locale) or "auto"
  end

  -- "Follow the game" is the one choice said in the language in use ("Game language" stood in
  -- English on a Russian screen, 2026-11-06); every language keeps its own name.
  local function choiceLabel(code)
    if code == "auto" then return GC.L["Game language"] end
    return GC.LocaleChoiceLabel(code)
  end

  local function displayLanguage()
    langBtn:SetLabel(choiceLabel(localeSetting()))
    -- This label is the ONE piece of text in the addon rewritten in the newly picked language
    -- on the spot -- every other widget still says what it said in the old one until the
    -- /reload below. So this is the one widget whose FACE has to move with it, and the whole
    -- kit deliberately does not (Theme.RefontWidget's own comment covers why moving the rest
    -- is worse). Without it the control the player had just used came back as "♦♦♦": Hangul
    -- written into a FontString still pinned to the bundled latin mono.
    if Theme.RefontWidget then Theme.RefontWidget(langBtn.text) end
  end

  langBtn:SetScript("OnClick", function(self)
    local menu = _G.MenuUtil
    if not menu or not menu.CreateRadioContextMenu then return end
    local entries = {}
    for _, choice in ipairs(GC.LOCALE_CHOICES) do
      entries[#entries + 1] = { GC.Util.ClientText(choiceLabel(choice.code)), choice.code }
    end
    menu.CreateRadioContextMenu(self,
      function(code) return localeSetting() == code end,
      function(code)
        if not (GC.db and GC.db.settings) then return end
        GC.db.settings.locale = code
        GC.ApplyLocale()
        displayLanguage()
        -- Labels are written when a widget is built, so already-built frames keep the old
        -- language until they are rebuilt. Saying so beats pretending the switch is total.
        if GC.Print then
          GC.Print(GC.L["Language changed. Type /reload to apply it everywhere."])
          -- A language the installed fonts cannot draw renders as empty boxes, and nothing
          -- on our side can change that -- an English client has no Hangul anywhere in it.
          -- Say so here rather than let the player read a wall of squares as a broken addon.
          if GC.Theme and GC.Theme.LocaleIsDrawable and not GC.Theme.LocaleIsDrawable(code) then
            GC.Print(GC.L["your game client has no font for this language, so the text will show as empty boxes"])
          end
        end
      end,
      unpack(entries))
  end)

  refreshers[#refreshers + 1] = displayLanguage

  -- Skin. Same shape as Language: a label, a ghost button showing the stored choice, a radio
  -- context menu. The skin is applied once at ADDON_LOADED, before any frame exists, so a pick is
  -- stored and then waits for a reload: the hint and its button take a row of their own that
  -- appears with a pick other than the skin applied.
  local Skins = GC.Kit and GC.Kit.Skins
  local SWATCH = "|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t"

  local skinLabel = Theme.Label(display, 12)
  skinLabel:SetPoint("TOPLEFT", Theme.pad.m, display.rowY(4))
  skinLabel:SetText(GC.L["Skin"])

  local skinBtn = Theme.Button(display, "ghost", "plaque")
  skinBtn:SetSize(120, 26)
  skinBtn:SetPoint("TOPRIGHT", -Theme.pad.m, display.rowY(4) + 3)

  -- A skin's name is its name in every language (owner, 2026-11-10): never translated, and not the
  -- client's words for the factions either.
  local SKIN_NAMES = { goldcap = "GoldCap", forever = "Forever", pixel = "Pixel", parchment = "Parchment",
    horde = "Horde", alliance = "Alliance", midnight = "Midnight", classic = "Classic", leather = "Leather" }
  local function skinName(id)
    return SKIN_NAMES[id] or SKIN_NAMES.goldcap
  end

  local function skinSetting()
    local id = GC.db and GC.db.settings and GC.db.settings.sniper and GC.db.settings.sniper.skin
    if Skins and Skins.defs[id] then return id end
    return "goldcap"
  end

  -- A swatch in the skin's window colour and one in its gold, from its def (not from the tokens
  -- in force), before the name.
  local function skinChoiceLabel(id)
    local color = Skins.defs[id].color
    local function swatch(c)
      return SWATCH:format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
        math.floor(c[3] * 255 + 0.5))
    end
    return swatch(color.windowTop) .. swatch(color.gold) .. " " .. skinName(id)
  end

  local skinHint = Theme.Label(display, 12)
  skinHint:SetText(GC.L["Applies after a reload"])
  local reloadBtn = Theme.Button(display, "primary", "plaque")
  reloadBtn:SetSize(120, 26)
  reloadBtn:SetLabel(GC.L["Reload now"])
  reloadBtn:SetScript("OnClick", function() ReloadUI() end)
  skinHint:Hide()
  reloadBtn:Hide()

  if Skins then
    -- As wide as the longest name, so no language cuts one.
    local widest = {}
    for _, id in ipairs(Skins.ORDER) do widest[#widest + 1] = skinName(id) end
    if skinBtn.FitLabels then skinBtn:FitLabels(widest, 120) end
    if reloadBtn.FitLabels then reloadBtn:FitLabels({ GC.L["Reload now"] }, 120) end
  end
  addRow(display, skinLabel, skinBtn, skinBtn:GetWidth() or 120, 3)
  addButtonsRow(display, skinHint, { reloadBtn })
  local hintRow = display.rows[#display.rows]
  hintRow.hidden = true

  -- The hint and its button stand while the stored pick is not the skin this session runs:
  -- picking the applied one again takes them away.
  local function displaySkin()
    skinBtn:SetLabel(skinName(skinSetting()))
    if Theme.RefontWidget then Theme.RefontWidget(skinBtn.text) end
    local waiting = Skins ~= nil and skinSetting() ~= Skins.Current().id
    hintRow.hidden = not waiting
    if waiting then
      skinHint:Show()
      reloadBtn:Show()
    else
      skinHint:Hide()
      reloadBtn:Hide()
    end
  end

  skinBtn:SetScript("OnClick", function(self)
    local menu = _G.MenuUtil
    if not (menu and menu.CreateRadioContextMenu and Skins) then return end
    local entries = {}
    for _, id in ipairs(Skins.ORDER) do
      entries[#entries + 1] = { GC.Util.ClientText(skinChoiceLabel(id)), id }
    end
    menu.CreateRadioContextMenu(self,
      function(id) return skinSetting() == id end,
      function(id)
        if not (GC.db and GC.db.settings and GC.db.settings.sniper) then return end
        GC.db.settings.sniper.skin = id
        displaySkin()
        flowCard(display)
        fitContent()
      end,
      unpack(entries))
  end)

  refreshers[#refreshers + 1] = displaySkin

  -- Every card flows its rows again whenever its width changes, and every card on a font scale
  -- change (the kit re-fonts before it calls this, so the labels measure at the new size); the
  -- scroll child follows each time. A frame resized while hidden does not reliably say so, so
  -- all of it runs again on every show.
  local function layout()
    fitContent()
    for _, cards in pairs(columns) do
      for _, c in ipairs(cards) do flowCard(c) end
    end
    fitContent()
  end
  for _, cards in pairs(columns) do
    for _, c in ipairs(cards) do
      c:HookScript("OnSizeChanged", function(_, width)
        flowCard(c, width)
        fitContent()
      end)
    end
  end
  Theme.OnRescale(layout)
  refreshers[#refreshers + 1] = layout
  layout()

  -- Re-syncs every control from GC.db.settings.sniper (and Theme.Scale()) each time the overlay
  -- is shown -- covers external changes made while it was closed, e.g. the toolbar's own Auto
  -- on/off button (SniperFrame.lua's onAutoToggleClick) also writes sniper.auto directly.
  panel:SetScript("OnShow", function()
    -- The window's own strata (and with it every child level the engine reassigned) can have
    -- changed since this panel was built -- docking adopts the auction house's.
    raiseLevel()
    for _, refresh in ipairs(refreshers) do refresh() end
  end)

  -- T6: the rail gear lights up while this overlay is open, so its own state (lit while a view
  -- is active) reads as true parity with T.RailButton:SetActive -- that also tints the icon
  -- (goldHi active / fgDim inactive), not just the plate behind it, so the gear icon is tinted
  -- here too (M8) instead of staying a still-fgDim icon on a gold plate. HookScript, not
  -- SetScript, for OnShow -- the refresh loop above already owns that event and this must not
  -- clobber it. OnShow also Enables the three rail tab buttons (NOT SetActive(false), which
  -- would drop the active tab's tint): a rail click has to dismiss this overlay AND still land
  -- on a clickable button (see SniperFrame.lua's rail OnClick closures), and setTabActive
  -- Disable()s whichever tab is current, so they'd otherwise be unclickable the whole time
  -- Settings is open. OnHide undoes that via GC.Sniper.RefreshRailActive, which re-Disable()s
  -- the active tab. However this overlay closes -- Escape's OnKeyDown, DONE's OnClick, the gear,
  -- a rail click routed through GC.SettingsUI.Hide() below, or the Sniper window itself hiding
  -- (the engine fires OnHide on children too) -- it funnels through this same
  -- panel:Hide(), so one OnShow/OnHide pair here covers all of them without duplicating the
  -- wiring at each call site. Guarded: sniperFrame.rail doesn't exist for a bare Settings-panel
  -- construction (there is none in production, but this file's own specs build
  -- SettingsFrame.lua standalone).
  local rail = sniperFrame.rail
  local gear = rail and rail.gear
  if gear and gear.SetVariant then
    panel:HookScript("OnShow", function()
      gear:SetVariant("active")
      if gear.icon and gear.icon.SetVertexColor and not gear.clientIcon then
        local c = Theme.color.goldHi
        gear.icon:SetVertexColor(c[1], c[2], c[3], 1)
      end
      local buttons = rail and rail.buttons
      if buttons then
        for _, b in pairs(buttons) do
          if b.Enable then b:Enable() end
        end
      end
    end)
    panel:SetScript("OnHide", function()
      gear:SetVariant("ghost")
      if gear.icon and gear.icon.SetVertexColor and not gear.clientIcon then
        local c = Theme.color.fgDim
        gear.icon:SetVertexColor(c[1], c[2], c[3], 1)
      end
      if GC.Sniper and GC.Sniper.RefreshRailActive then GC.Sniper.RefreshRailActive() end
    end)
  end

  -- Fix round 1 (C2): WoW frames are SHOWN by default -- without this, build() hands back an
  -- already-visible panel, and GC.SettingsUI.Toggle()'s very first call (`if panel:IsShown()
  -- then Hide() else Show() end`) immediately hides it again on the first gear click of every
  -- session (100% repro: click gear -> nothing visible; click again -> it opens). Unlike
  -- SniperFrame.lua's purchase-confirm dialog (created and immediately opened unconditionally,
  -- never IsShown()-toggled), THIS panel's own open path branches on IsShown(), so it needs to
  -- start explicitly hidden for that first branch to be correct.
  panel:Hide()

  return panel
end

local panel

function GC.SettingsUI.Toggle()
  local sniperFrame = _G.GoldCapSniperFrame
  if not sniperFrame then return end -- gear can't be clicked before the Sniper window exists
  panel = panel or build(sniperFrame)
  if panel:IsShown() then
    panel:Hide()
  else
    panel:Show()
  end
end

-- Called from SniperFrame.lua's rail OnClick closures so a Deals/Sell/Sold click dismisses
-- Settings first. No-op if the panel was never built (gear never clicked this session) or is
-- already hidden -- unlike Toggle, this never opens it.
function GC.SettingsUI.Hide()
  if panel and panel:IsShown() then panel:Hide() end
end

-- Whether the sheet is up. It lies over the whole content area -- every deal row entire, at
-- every window width, fifty levels above them -- so SniperFrame.lua's GC.Sniper._RowOnScreen
-- asks this before it spends a "your price" ring (or opens a buy window) on a row under it.
-- False before the first gear click, when there is no sheet at all.
function GC.SettingsUI.IsShown()
  return (panel and panel:IsShown()) and true or false
end

-- Called from SniperFrame.lua's GC.Sniper.SetDocked, both directions, beside the check
-- drawer's own raiseStrata: docking changes the window's strata, and the engine reassigns
-- every child's level when it does -- so an overlay ALREADY open when the auction house
-- opens would drop back under the rows it covers. No-op before the first gear click.
function GC.SettingsUI.Raise()
  if panel and panel.raiseLevel then panel.raiseLevel() end
end
