-- Theme.Button: one control per button, variants switched in place, hover in the engine's
-- HIGHLIGHT layer, pressed in its pushed state. Moved out of UI/Theme.lua and restyled for the
-- dark-glass look: condensed labels, a glow under the primary action, a darker face while held.
local _, GC = ...
GC.Theme = GC.Theme or {}
local T = GC.Theme
local K = GC.Kit.Tokens.color

local HOVER_WASH = K.hoverWash
-- A square button's edge, and the shade the engine lays over any button while it is held.
local SQUARE_EDGE = GC.Kit.Tokens.alpha("ink", 0.11)
local PRESSED = { 0, 0, 0, 0.28 } -- untinted
local CLEAR = { 0, 0, 0, 0 } -- untinted
-- A disabled button draws its fill and ring at this share of their own alpha.
local DIM = 0.45
-- A game icon before a label (b:SetLeadIcon): its size, how far in it sits, the gap to the label.
local LEAD_ICON, LEAD_INSET, LEAD_GAP = 16, 7, 5
local PRIMARY_GLOW = GC.Kit.Tokens.alpha("gold", 0.35)
local DANGER_GLOW = GC.Kit.Tokens.alpha("loss", 0.35)

-- A trailing ▼ or ▲ on a label ("SHOW DETAILS ▼", a picker's "All ▼"): drawn as the atlas caret at
-- the right edge, because the condensed face has neither triangle (docs/addon/tools/fonts.py).
local CARETS = { ["\226\150\188"] = "caretDown", ["\226\150\178"] = "caretUp" } -- U+25BC ▼, U+25B2 ▲
local function splitCaret(text)
  local body, glyph = tostring(text):match("^(.-)%s*(\226\150[\178\188])$")
  if body then return body, CARETS[glyph] end
  return text, nil
end

-- `primary` is dark-on-gold, which is only legible while the gold fill is actually painted.
-- That is fine for a button built primary and left that way (the dialog's Buy/Confirm), but it
-- is a trap for a control that toggles: the Auto button was showing near-black text on a fill
-- that had not gone gold, leaving the label all but invisible. `active` states the same "this
-- is on" with gold TEXT over a faint gold tint, so the label survives no matter what the fill
-- is doing -- there is no state in which it becomes unreadable.
local BUTTON_VARIANTS = {
  primary = { bg = K.gold, text = K.primaryText },
  active  = { bg = GC.Kit.Tokens.alpha("gold", 0.14), text = K.goldText },
  ghost   = { bg = nil, text = K.text1 },
  danger  = { bg = K.lossFill, text = K.onLoss },
  -- Attention without alarm: a purchase that is real but not the whole line (the BUY tab's
  -- capped fill). Red is what CANCEL and losses wear and reads as "do not".
  warn    = { bg = GC.Kit.Tokens.alpha("warn", 0.16), text = K.warn },
  -- The Stop a button turns into while the run it started goes (the GoldCap Hoard's): the loss
  -- colour as warn wears its own, a faint tint and its words, not danger's fill.
  stop    = { bg = GC.Kit.Tokens.alpha("loss", 0.10), text = K.loss },
  -- What goes to another of the player's characters (the GoldCap Hoard's carry cards' Put in and
  -- Take out): the "yours" blue as stop wears the loss colour, a faint tint and its words.
  yours   = { bg = GC.Kit.Tokens.alpha("yours", 0.14), text = K.yours },
  -- What the visit's buys come to on DEALS (UI/SessionStats.lua): the profit's green, as faint.
  gain    = { bg = GC.Kit.Tokens.alpha("profit", 0.08), text = K.profit },
  -- The half of a segmented switch that is not on: bare text in the track the switch draws, no
  -- fill and no ring of its own (the Sell tab's TO POST / MY LOTS). Its other half is `active`.
  segment = { bg = { 1, 1, 1, 0 }, text = K.text3, bare = true }, -- untinted
  -- The one that is on of two tabs marked by a line under it (the Sell tab's decks): its words alone.
  tab     = { bg = { 1, 1, 1, 0 }, text = K.text1, bare = true }, -- untinted
}

-- rounded T.Button: file + margin per size class, keyed the same way T.Card's `small`
-- picks plaque over card -- badge is one size class down again (T.SLICE.badge, no ring: see
-- T.SLICE.badge's own comment, the same 16px art is too small for a second nine-slice ring
-- on top of its fill without the two notching each other). Cut at the applied skin's radii when
-- the button is built: the plaque class at its control radius (radius[3]; goldcap's 8 is
-- plaque.png), the badge class at its small radius, at most 6 (goldcap's 6 is badge.png).
-- `size` is the art's side in px, which a gradient fill cuts its corners from.
-- `askedRing`: the 1px outline on badge.png's own radius. Not drawn unless the caller asks
-- (b:SetRing below) -- a badge button is a row control, and a list of outlined ones is a grid of
-- boxes.
local function roundedButton(kind)
  local radius = GC.Kit.Skins.Current().radius
  if kind == "plaque" then
    return { bg = T.Art("plaque", radius[3]), ring = T.Art("plaqueRing", radius[3]),
      margin = T.ArtSlice("plaque", radius[3]), size = 32 }
  end
  local r = math.min(radius[4], 6)
  local fill, ring, margin = T.SmallArt(r, 6)
  return { bg = fill, ring = nil, askedRing = ring, margin = margin, size = r == 6 and 16 or 32 }
end

local function sameColour(a, b)
  return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and (a[4] or 1) == (b[4] or 1)
end

-- Square mode's ghost has no fill by design -- T.EdgeBorder (below) draws its outline instead.
-- Rounded mode drops T.EdgeBorder entirely, and "badge" rounded buttons get no ring either (too
-- small for the ring art -- ROUNDED_BUTTON's own comment), so a rounded ghost painted with the
-- same alpha-0 fill has zero at-rest boundary: the row Buy button's "Check" state was bare
-- text. A faint white fill gives rounded ghost the affordance square ghost got from its border.
local ROUNDED_GHOST_FILL = GC.Kit.Tokens.alpha("ink", 0.05)

-- Button: variant "primary" (gold bg, dark text) | "ghost" (border only) | "danger" (red bg).
-- `rounded` (nil | "plaque" | "badge"): nil keeps the original square look (solid bg,
-- T.EdgeBorder) unchanged. "plaque"/"badge" swap the bg and hover wash for sliced textures of
-- that art (roundedButton above) and drop the square T.EdgeBorder -- "plaque" gets a sliced
-- plaque_ring.png ring in its place, or, under a skin that frames its controls (T.Plate), the
-- skin's baked plate ring over a gradient fill; "badge" gets none (too small for the ring art,
-- same as T.RailButton's own badge).
-- `size`: the label's, where the shape's own will not do.
function T.Button(parent, variant, rounded, size)
  local spec = BUTTON_VARIANTS[variant] or BUTTON_VARIANTS.ghost
  local roundedSpec = (rounded == "plaque" or rounded == "badge") and roundedButton(rounded) or nil
  -- Art is chosen here, as the button is built; the skin is applied before any window exists.
  local skin = GC.Kit.Skins.Current()
  local framed = T.Plate()
  -- Classic: every button, whatever its shape, is the client's own panel button in its own colours.
  local client = framed and framed.client or nil
  -- The label keeps the size its shape always had (10 on a rounded button, 12 on a square one).
  local labelSize = size or roundedSpec and 10 or 12
  if client then roundedSpec = roundedSpec or roundedButton("plaque") end
  -- Classic's tabs (a segmented switch's halves) are dark gradient tabs, not the red panel button.
  local tab = client and variant == "segment"
  -- A skin that frames its controls (nil in the plain look): tabs and plaque-class buttons wear the
  -- baked ring over a gradient fill.
  local plate = not client and roundedSpec and rounded == "plaque" and framed or nil
  -- The label's colour: the variant's own, or in Classic the gold of the client's button text
  -- (white on the one that is on).
  -- A tab is selected as "active" or, in the Hoard's and the crafting panel's switches, "primary".
  local function selected()
    return spec == BUTTON_VARIANTS.active or (tab and spec == BUTTON_VARIANTS.primary)
  end
  local function ink()
    if client then return selected() and K.text1 or K.goldText end
    return spec.text
  end
  -- Points a texture of this button at the client's panel button art.
  local function clientArt(tx)
    local art = T.CLASSIC.panelButton
    tx:SetTexture(art.file)
    tx:SetTexCoord(art.coords[1], art.coords[2], art.coords[3], art.coords[4])
    tx:SetTextureSliceMargins(art.slice[1], art.slice[2], art.slice[3], art.slice[4])
  end
  -- Held on the button, not captured as upvalues, so SetVariant below can genuinely change how
  -- a live button looks. Capturing them made a repaint impossible: the next OnEnter/OnLeave
  -- would stomp it back, which is why the Auto control used to be two overlaid buttons swapped
  -- by Show/Hide -- and that swap is what made it flicker, miss hovers, and reappear painted in
  -- a stale state under a stationary cursor.
  local b = CreateFrame("Button", nil, parent)
  local base
  -- I2: LEFT-click only. This reverses an earlier "AnyUp" choice -- a purchase-flow button
  -- (row Buy, dialog primary/Confirm) must never let a right- or middle-click reach
  -- PlaceBid/StartCommoditiesPurchase/ConfirmCommoditiesPurchase; only a left-click OnClick
  -- may fire.
  b:RegisterForClicks("LeftButtonUp")
  -- Required, not decorative: the HIGHLIGHT layer below is shown and hidden by the engine only
  -- on a mouse-enabled frame ("Setting Frame:EnableMouse() causes HIGHLIGHT to show/hide as the
  -- cursor hovers the Frame" -- warcraft.wiki.gg/wiki/Layer). Without it the hover silently
  -- never appears.
  b:EnableMouse(true)
  -- `b.roundedMargin` records which mode built this button so SetVariant/OnEnable below can
  -- branch on it later -- a rounded bg is a textured region (SetVertexColor tints it),
  -- SetColorTexture on that same region would strip the texture file and leave a flat fill.
  b.roundedMargin = roundedSpec and roundedSpec.margin or nil
  if roundedSpec then
    b.bg = T.SlicedTexture(b, "BACKGROUND", roundedSpec.bg, spec.bg or ROUNDED_GHOST_FILL, roundedSpec.margin)
    b.bg:SetAllPoints()
    if client then clientArt(b.bg) end
  else
    b.bg = T.Solid(b, "BACKGROUND", spec.bg or { 0, 0, 0, 0 }) -- untinted
    b.bg:SetAllPoints()
  end

  -- Hover is a HIGHLIGHT-layer texture, not an OnEnter/OnLeave repaint. The engine draws that
  -- layer for exactly as long as the cursor is over the button and stops on its own, the same
  -- way UIPanelButtonTemplate works -- so a hover cannot be missed, cannot stick, and cannot
  -- survive the frame being hidden under a stationary cursor. Painting it by hand is what made
  -- these buttons feel broken: OnLeave is not delivered reliably when a frame is hidden or
  -- swapped, leaving a button stuck in the hovered fill or repainted for a state it had left.
  --
  -- One additive gold wash for every variant, rather than a per-variant colour: additive keeps
  -- it readable over a gold fill and over bare panel alike, and "the cursor is here" should
  -- look like one thing everywhere in this UI.
  b.highlightTexture = b:CreateTexture(nil, "HIGHLIGHT")
  b.highlightTexture:SetAllPoints()
  b.highlightTexture:SetBlendMode("ADD")
  if roundedSpec then
    -- A sliced ADD texture reads fine here -- the wash never needs a flat edge, only the
    -- rounded corners not to draw square outside the art.
    b.highlightTexture:SetTexture(roundedSpec.bg)
    b.highlightTexture:SetTextureSliceMargins(roundedSpec.margin, roundedSpec.margin, roundedSpec.margin, roundedSpec.margin)
    b.highlightTexture:SetVertexColor(HOVER_WASH[1], HOVER_WASH[2], HOVER_WASH[3], HOVER_WASH[4])
    if client then clientArt(b.highlightTexture) end
  else
    b.highlightTexture:SetColorTexture(HOVER_WASH[1], HOVER_WASH[2], HOVER_WASH[3], HOVER_WASH[4])
  end

  -- Pressed: the engine shows the pushed texture for exactly as long as the button is held, the
  -- way it shows HIGHLIGHT under the cursor -- nothing to get stuck if the button hides mid-press.
  if roundedSpec then
    b.pressedTexture = T.SlicedTexture(b, "ARTWORK", roundedSpec.bg, PRESSED, roundedSpec.margin)
    if client then clientArt(b.pressedTexture) end
  else
    b.pressedTexture = T.Solid(b, "ARTWORK", PRESSED)
  end
  b.pressedTexture:SetAllPoints()
  b:SetPushedTexture(b.pressedTexture)
  -- The client takes the held shade off by swapping it for the next state's own texture. With none for
  -- it, a button that disables itself in its click kept the shade for good: BUY's, from the first
  -- purchase on (owner's recording, 2026-12-22). Clear ones: the face is `b.bg`'s.
  b:SetNormalTexture(T.Solid(b, "ARTWORK", CLEAR))
  b:SetDisabledTexture(T.Solid(b, "ARTWORK", CLEAR))
  if tab then
    -- A flat gradient with a 1px edge, its bottom darker; the hover and the held shade are flat too.
    b.bg:SetTexture(nil)
    b.bg:SetTextureSliceMargins(0, 0, 0, 0)
    b.bg:SetTexCoord(0, 1, 0, 1)
    -- White, which the gradient colours.
    b.bg:SetColorTexture(1, 1, 1, 1) -- untinted
    b.highlightTexture:SetColorTexture(HOVER_WASH[1], HOVER_WASH[2], HOVER_WASH[3], HOVER_WASH[4])
    b.pressedTexture:SetColorTexture(PRESSED[1], PRESSED[2], PRESSED[3], PRESSED[4])
    for _, side in ipairs({ "TOP", "LEFT", "RIGHT", "BOTTOM" }) do
      local edge = T.Solid(b, "BORDER", side == "BOTTOM" and K.frameInner or K.frameTint)
      if side == "TOP" or side == "BOTTOM" then
        edge:SetPoint(side .. "LEFT"); edge:SetPoint(side .. "RIGHT"); edge:SetHeight(1)
      else
        edge:SetPoint("TOP" .. side); edge:SetPoint("BOTTOM" .. side); edge:SetWidth(1)
      end
    end
  end

  -- A soft halo under the main action, only while it is live: a dim button with a bright glow
  -- reads as clickable. A primary button wears it in gold unless told not to; a danger one, in
  -- red, only when asked: b:SetGlow(true) or (false), nil for the variant's own say (the Sell
  -- dock's POST wears none, the owner's call of 2026-12-28).
  -- Built on first need.
  local glowAsked
  local function paintGlow()
    local danger = spec == BUTTON_VARIANTS.danger
    local glows = spec == BUTTON_VARIANTS.primary or (danger and glowAsked == true)
    local want = glows and glowAsked ~= false and not b.dimmed
    -- A skin without a glow (Pixel, Parchment, Classic) never creates one.
    want = want and skin.glow
    if want and not b.glow then b.glow = T.Glow(b, PRIMARY_GLOW, 12) end
    if b.glow then
      local c = danger and DANGER_GLOW or PRIMARY_GLOW
      b.glow:SetVertexColor(c[1], c[2], c[3], c[4])
      if want then b.glow:Show() else b.glow:Hide() end
    end
  end
  function b:SetGlow(on)
    glowAsked = on
    paintGlow()
  end

  if roundedSpec then
    if client then
      b.plate = framed -- the client's art, drawn above; no ring of ours
    elseif plate then
      b.plate = plate
      b.ring = T.SlicedTexture(b, "BORDER", plate.ring, { 1, 1, 1, 1 }, plate.ringSlice) -- untinted
      b.ring:SetAllPoints()
    elseif roundedSpec.ring then
      b.ring = T.SlicedTexture(b, "BORDER", roundedSpec.ring, K.glassBorder, roundedSpec.margin)
      b.ring:SetAllPoints()
    end
  else
    -- The border is drawn for every variant, at the variant's own strength: a ghost button
    -- needs it to have an edge at all, and a filled one keeps its shape while the fill is
    -- dimmed by OnDisable. Drawing it only for ghost meant a button that changed variant lost
    -- its outline.
    T.EdgeBorder(b, SQUARE_EDGE)
  end

  -- The condensed face (T.Heading), 10 on a rounded button and 12 on a square one. Fira Sans
  -- Condensed Bold averages 0.47 em a lower-case Latin letter, 0.54 em a Latin capital and 0.61 em
  -- a Cyrillic capital (measured from the font file): at 10 that is within 2% of the mono-10 the
  -- rounded buttons drew before. spec/button_label_width_spec.lua measures the fixed-width row
  -- buttons' labels in the shipped faces.
  b.text = T.Heading(b, labelSize)
  b.text:SetJustifyH("CENTER")
  b.text:ClearAllPoints()
  -- Bounded LEFT-to-RIGHT rather than pinned at CENTER. A CENTER-anchored FontString has no
  -- width of its own: it grows in both directions until the whole label fits, straight over
  -- whatever sits beside the button. English never showed it -- every label here is short --
  -- but the longer translations do, most visibly the Sell tab's "Set cost" in its 88px action
  -- column, which painted across the price column to its left. Word wrap off and one line mean
  -- the engine truncates within these bounds instead, so an over-long translation degrades to a
  -- clipped label inside its own button rather than damaging the row around it. SetMaxLines is
  -- not redundant with SetWordWrap: a label that still wraps in a ~22px button draws NOTHING at
  -- all, which is the worse of the two failures.
  -- Zero inset, deliberately. Callers already size these buttons to their longest ENGLISH
  -- label down to the pixel -- row.action's 86 is "the largest width that still leaves >=2px
  -- clearance" for "Cancel lot?" at 85.8px -- so any inset here would clip a label that fits
  -- today. Bounding at exactly the button's own edges takes nothing away from what already
  -- fits and only bites on the labels that are painting outside the button anyway.
  b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
  b.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
  b.text:SetWordWrap(false)
  b.text:SetMaxLines(1)

  -- A skin's heading face runs wider than Fira's, and a display face never under 11px: a label that
  -- fits a fixed-width button in goldcap can be cut in another skin. Such a label is drawn in
  -- goldcap's face and size instead (Theme.FitHeading), asked again whenever the label, its room or
  -- the font scale (the kit asks on its own) changes. Its room: the button less the check box, the
  -- spinner or the caret beside it. Goldcap's look has no second face, so asks nothing.
  local fits = T.CanFitHeading(b.text)
  local function fit()
    if not fits then return end
    local left = (b.checkBox and 24) or ((b.busy and b.spinner) and 15)
      or (b.leadIcon and LEAD_INSET + LEAD_ICON + LEAD_GAP) or 0
    local right = (b.caret and b.caret:IsShown()) and 16 or 0
    T.FitHeading(b.text, (b:GetWidth() or 0) - left - right)
  end
  if fits then b:HookScript("OnSizeChanged", fit) end

  -- `b.label` is the contract every caller and every spec test double already assumed --
  -- ACTION_HELP's tooltip lookup in UI/Sell/Row.lua reads `self.label`, and every fake
  -- button in the test suite implements SetLabel by writing exactly this field. The real
  -- widget never did, so anything reading `.label` off a REAL button got nil forever; the
  -- fakes just made every test that depended on it look green. Set both: the FontString for
  -- what is drawn, `.label` for what callers read back.
  function b:SetLabel(text)
    b.label = text
    local shown, caret = splitCaret(text)
    if caret then
      if not b.caret then
        b.caret = b:CreateTexture(nil, "OVERLAY")
        b.caret:SetSize(10, 10)
        b.caret:SetPoint("RIGHT", b, "RIGHT", -6, 0)
      end
      T.SetIcon(b.caret, caret, b.dimmed and K.text3 or ink())
      b.caret:Show()
    elseif b.caret then
      b.caret:Hide()
    end
    b.text:SetPoint("RIGHT", b, "RIGHT", caret and -16 or 0, 0)
    -- In capitals in every cased language (GC.Util.Upper: Lua's own upper stops at ASCII, and a
    -- Russian label stayed as written). b.label above stays the caller's exact SOURCE string
    -- either way; only the drawn FontString text is transformed.
    b.text:SetText(b.uppercase and GC.Util.Upper(shown) or shown)
    fit()
  end

  -- Draws the label upper-case without touching `.label` -- theme_button_contract_spec pins
  -- `btn.label == "Post"` even with uppercase on, since ACTION_HELP-style lookups and pooled-row
  -- rebinding both read `.label` as the exact string the caller passed. Re-invokes SetLabel so
  -- toggling this AFTER a label is already drawn re-renders it immediately, and calling it
  -- before any label exists is a harmless no-op that only takes effect on the next SetLabel.
  function b:SetUppercase(on)
    b.uppercase = on and true or nil
    if b.label then b:SetLabel(b.label) end
  end

  -- As wide as the widest of `labels` (display text) in the player's language, and never under
  -- `minW`: a button whose words change (POST, POSTING…, CONFIRM) keeps one width through them.
  -- `busy` is the label drawn beside the spinner (SetBusy below), whose ring takes 15px of the
  -- face. Measured by the client; where the face cannot be measured the width stays as it was.
  function b:FitLabels(labels, minW, busy)
    local fs = b.text
    if not (fs and fs.GetUnboundedStringWidth) then return end
    -- Measured in the label's own face: the button is made wide enough for it.
    if fits then T.FitHeading(fs, nil) end
    local widest = 0
    for _, label in ipairs(labels) do
      fs:SetText(b.uppercase and GC.Util.Upper(label) or label)
      widest = math.max(widest, (fs:GetUnboundedStringWidth() or 0) + (label == busy and 15 or 0))
    end
    fs:SetText("")
    if b.label then b:SetLabel(b.label) end
    b:SetWidth(math.max(minW or 0, math.ceil(widest) + 2 * T.pad.m + b:LeadWidth()))
    fit()
  end

  -- The fill in its variant's colour, dimmed to 0.45 of its own alpha while disabled. Dimmed by
  -- re-tinting, never by Texture:SetAlpha: in the client SetAlpha REPLACES the alpha
  -- SetVertexColor set (see T.RailButton), so SetAlpha(0.45) turned a 5% ghost wash into a light
  -- plate and SetAlpha(1) turned it solid on enable.
  -- The two stops of a gradient fill, top first, or nil for a flat one: the primary button in a
  -- skin whose primary colours differ, and, under a plate, an idle button (a ghost or a tab) and a
  -- selected one (`active`). Only a rounded button has one: it is cut from the same art.
  local function gradientStops()
    if client or not b.roundedMargin then return nil end
    if spec == BUTTON_VARIANTS.primary and not sameColour(K.primaryTop, K.primaryBottom) then
      return K.primaryTop, K.primaryBottom
    end
    if plate then
      if spec == BUTTON_VARIANTS.active then return K.plateOnTop, K.plateOnBottom end
      if spec == BUTTON_VARIANTS.ghost or spec == BUTTON_VARIANTS.segment then return K.plateTop, K.plateBottom end
    end
    return nil
  end

  local function paintFill()
    if tab then
      local top, bottom = K.plateTop, K.plateBottom
      if selected() then top, bottom = K.plateOnTop, K.plateOnBottom end
      local k = b.dimmed and DIM or 1
      b.bg:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], (bottom[4] or 1) * k),
        CreateColor(top[1], top[2], top[3], (top[4] or 1) * k))
      return
    end
    if client then
      -- The client's button keeps its own colours; only a disabled one is dimmed.
      b.bg:SetVertexColor(1, 1, 1, b.dimmed and DIM or 1) -- untinted
      return
    end
    local a = (base[4] or 1) * (b.dimmed and DIM or 1)
    local top, bottom = gradientStops()
    if top then
      -- Nine plain pieces, not one sliced texture (T.GradientFill): built on first need, and the
      -- flat fill steps aside while they draw.
      local k = b.dimmed and DIM or 1
      local lo = { bottom[1], bottom[2], bottom[3], (bottom[4] or 1) * k }
      local hi = { top[1], top[2], top[3], (top[4] or 1) * k }
      if not b.plateFill then
        b.plateFill = T.GradientFill(b, hi, lo, roundedSpec.bg, roundedSpec.margin, roundedSpec.size)
      else
        T.PaintGradientFill(b.plateFill, hi, lo)
      end
      for _, piece in ipairs(b.plateFill) do piece:Show() end
      b.bg:Hide()
      return
    end
    if b.plateFill then
      for _, piece in ipairs(b.plateFill) do piece:Hide() end
      b.bg:Show()
    end
    -- `b.bg` in rounded mode is a textured region (see roundedMargin above): SetColorTexture
    -- there would erase the texture file and leave a flat fill, so recolor via SetVertexColor
    -- instead, the same way T.Card:SetTint does.
    if b.roundedMargin then
      b.bg:SetVertexColor(base[1], base[2], base[3], a)
    else
      b.bg:SetColorTexture(base[1], base[2], base[3], a)
    end
  end

  -- Switches a live button between variants. One control with two looks, rather than two
  -- controls taking turns being hidden.
  function b:SetVariant(name)
    spec = BUTTON_VARIANTS[name] or BUTTON_VARIANTS.ghost
    -- Rounded ghost (spec.bg == nil) falls back to ROUNDED_GHOST_FILL, not alpha-0 -- see that
    -- constant's own comment. `base` feeds OnEnable's restore below too, so that path inherits
    -- this fix for free -- it just repaints whatever `base` SetVariant last computed.
    base = spec.bg or (b.roundedMargin and ROUNDED_GHOST_FILL or { 0, 0, 0, 0 }) -- untinted
    paintFill()
    -- A disabled button keeps its dim words, as in RepaintLabel: repainted while it stayed disabled, it
    -- read as one that can be pressed (MY LOTS' NOTHING TO CANCEL). Enable gives them their colour back.
    if not b.dimmed then
      local c = ink()
      b.text:SetTextColor(c[1], c[2], c[3], c[4] or 1)
      if b.caret then b.caret:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
    end
    if b.checkMark then b.checkMark:SetShown(spec == BUTTON_VARIANTS.active) end
    if b.ring and not b.ringAsked then
      if spec.bare and not plate then b.ring:Hide() else b.ring:Show() end
    end
    paintGlow()
  end
  b:SetVariant(variant)

  -- The label back in the button's own colour (its variant's, Classic's gold), for a caller that
  -- coloured it for a moment: the Deals dialog's red Confirm. A disabled button keeps its dim.
  function b:RepaintLabel()
    if b.dimmed then return end
    local c = ink()
    b.text:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  end

  -- An outline for the one badge button that should stand out of its list (the Sell row's
  -- Post). nil takes it off again: rows are pooled, and the next kind to take the row must not
  -- inherit it. Built on first use and kept, so a render does not mint a texture per call.
  function b:SetRing(c)
    -- A plate has its frame: the ring it wears is baked in colour, and a tint would spoil it.
    if plate or client then return end
    if not c then
      if b.ring then b.ring:Hide() end
      return
    end
    if not b.ring then
      local file = roundedSpec and (roundedSpec.ring or roundedSpec.askedRing)
      if not file then return end
      b.ring = T.SlicedTexture(b, "BORDER", file, c, roundedSpec.margin)
      b.ring:SetAllPoints()
      b.ringAsked = true
    end
    b.ringColor = c
    b.ring:SetVertexColor(c[1], c[2], c[3], (c[4] or 1) * (b.dimmed and DIM or 1))
    b.ring:Show()
  end

  -- "A request of yours is out": the client's own spinner turning inside the button, left of
  -- the label. The owner pressed the Sell tab's Post and could not tell a post on its way from a
  -- dead button -- a dimmed label says "not now", not "working". The ring is Blizzard_SharedXML's
  -- SpinnerTemplate, the one its dialogs turn while a request is out (SpinnerMixin plays it on
  -- show and stops it on hide), so nothing here draws or drives an animation. A child frame, so
  -- OnDisable's dimming does not touch it: the one thing still moving on a disabled button is
  -- the thing saying why it is disabled. Built on first use -- a list of pooled rows would
  -- otherwise mint one per row -- and a client without the template keeps the label alone.
  -- The label is re-bounded to start after the ring: 2px in, 12px wide, 1px gap (the budgets in
  -- spec/button_label_width_spec.lua are that width less), and gets the whole button back after.
  -- A no-op when nothing changes: the Sell dock repaints its POST on every status line.
  function b:SetBusy(on)
    on = on and true or false
    if b.busy == on then return end
    b.busy = on
    if on and b.spinner == nil then
      local ok, spinner = pcall(CreateFrame, "Frame", nil, b, "SpinnerTemplate")
      b.spinner = ok and spinner or false -- false: asked once, and the client had none
      if b.spinner then
        b.spinner:SetSize(12, 12)
        b.spinner:SetPoint("LEFT", b, "LEFT", 2, 0)
        -- A frame made from Lua starts SHOWN, and SpinnerMixin plays the ring only from OnShow,
        -- which fires on a hidden-to-shown change. Hidden here, so the Show below is one: left
        -- shown, every button's first post sat beside a ring that did not turn (review I1).
        -- Blizzard never makes this template from Lua; its XML uses start hidden.
        b.spinner:Hide()
      end
    end
    if not b.spinner then return end
    -- An icon-only button turns its ring round the icon, and has no label to move.
    if b.faceIcon then
      b.spinner:ClearAllPoints()
      b.spinner:SetSize(b.faceIcon:GetWidth() + 8, b.faceIcon:GetHeight() + 8)
      b.spinner:SetPoint("CENTER", b.faceIcon, "CENTER", 0, 0)
      b.spinner:SetShown(on)
      return
    end
    b.text:ClearAllPoints()
    if on then
      b.spinner:Show()
      b.text:SetPoint("LEFT", b.spinner, "RIGHT", 1, 0)
    else
      b.spinner:Hide()
      if b.leadIcon then b.text:SetPoint("LEFT", b.leadIcon, "RIGHT", LEAD_GAP, 0)
      else b.text:SetPoint("LEFT", b, "LEFT", 0, 0) end
    end
    b.text:SetPoint("RIGHT", b, "RIGHT", (b.caret and b.caret:IsShown()) and -16 or 0, 0)
    fit()
  end

  -- Classic's filters: a check box and the label, with no button plate. Returns the width the box
  -- takes, which the caller adds to the button's; 0 where the skin has no check boxes.
  function b:SetCheckStyle()
    if not client then return 0 end
    b.bg:Hide()
    -- Hovered, the client's check box lights as its own does.
    b.highlightTexture:Hide()
    b.highlightTexture = b:CreateTexture(nil, "HIGHLIGHT")
    b.highlightTexture:SetTexture(T.CLASSIC.checkHover)
    b.highlightTexture:SetBlendMode("ADD")
    b.highlightTexture:SetSize(24, 24)
    b.highlightTexture:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.pressedTexture:SetVertexColor(0, 0, 0, 0) -- untinted
    b.checkBox = b:CreateTexture(nil, "ARTWORK")
    b.checkBox:SetTexture(T.CLASSIC.checkBox)
    b.checkBox:SetSize(24, 24)
    b.checkBox:SetPoint("LEFT", b, "LEFT", 0, 0)
    b.checkMark = b:CreateTexture(nil, "OVERLAY")
    b.checkMark:SetTexture(T.CLASSIC.checkMark)
    b.checkMark:SetSize(24, 24)
    b.checkMark:SetPoint("CENTER", b.checkBox, "CENTER", 0, 0)
    b.checkMark:SetShown(spec == BUTTON_VARIANTS.active)
    b.text:ClearAllPoints()
    b.text:SetJustifyH("LEFT")
    b.text:SetPoint("LEFT", b.checkBox, "RIGHT", 0, 0)
    b.text:SetPoint("RIGHT", b, "RIGHT", 0, 0)
    fit()
    return 22
  end

  -- I3: Theme.Button has no template-driven disabled look (unlike UIPanelButtonTemplate) --
  -- without this, Disable() (loud-requote arm window, buy/requery timeouts, ...) left a
  -- button looking exactly as live/clickable as ever. Dims the background and switches text
  -- to fgDim; Enable() restores the variant's own colors. Purely visual -- every call site's
  -- Enable()/Disable() logic is unchanged, and a caller that sets a custom text color right
  -- after Enable() (e.g. the red "Buy anyway" requote state) still wins, since that call
  -- happens synchronously afterward in the same Lua step, before the next render.
  local function dimLook()
    b.dimmed = true
    paintFill()
    if plate then b.ring:SetVertexColor(1, 1, 1, DIM) end -- untinted
    -- Only a ring SetRing drew: a plaque's own border keeps the button's shape while it is dim.
    if b.ringAsked then
      local c = b.ringColor
      b.ring:SetVertexColor(c[1], c[2], c[3], (c[4] or 1) * DIM)
    end
    b.text:SetTextColor(K.text3[1], K.text3[2], K.text3[3], 1)
    -- The engine keeps drawing HIGHLIGHT over a disabled button (that is how a dimmed control
    -- can still raise a tooltip), so the wash is hidden here instead of guarded in a script --
    -- hidden, not SetAlpha(0): see T.RailButton for how SetAlpha(1) turned the wash solid.
    b.highlightTexture:Hide()
    if b.caret then b.caret:SetVertexColor(K.text3[1], K.text3[2], K.text3[3], 1) end
    paintGlow()
  end
  local function liveLook()
    b.dimmed = nil
    paintFill()
    if plate then b.ring:SetVertexColor(1, 1, 1, 1) end -- untinted
    if b.ringAsked then
      local c = b.ringColor
      b.ring:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    end
    local c = ink()
    b.text:SetTextColor(c[1], c[2], c[3], c[4] or 1)
    b.highlightTexture:Show()
    if b.caret then b.caret:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
    paintGlow()
  end
  -- Painted as the button is put in the state, on a change alone, and not from OnEnable and OnDisable:
  -- a button enabled and disabled again in one frame was left in the live look for as long as it stayed
  -- disabled (BUY's "..." after every purchase, the same recording). SetEnabled is not used here.
  local enable, disable = b.Enable, b.Disable
  function b:Enable()
    enable(self)
    if b.dimmed then liveLook() end
  end
  function b:Disable()
    disable(self)
    if not b.dimmed then dimLook() end
  end

  -- Opt-in, nil on every button that never asks (owner, 2026-11-23: DEALS' toolbar, variant B).
  -- A game icon before the label: the label starts after it, and FitLabels counts it.
  function b:SetLeadIcon(file, glyph)
    if not b.leadIcon then
      b.leadIcon = b:CreateTexture(nil, "ARTWORK")
      b.leadIcon:SetSize(LEAD_ICON, LEAD_ICON)
      b.leadIcon:SetPoint("LEFT", b, "LEFT", LEAD_INSET, 0)
    end
    T.GameIcon(b.leadIcon, file, glyph)
    if not b.busy then
      b.text:ClearAllPoints()
      b.text:SetPoint("LEFT", b.leadIcon, "RIGHT", LEAD_GAP, 0)
      b.text:SetPoint("RIGHT", b, "RIGHT", (b.caret and b.caret:IsShown()) and -16 or 0, 0)
    end
  end
  -- What a lead icon takes of the face, for a caller sizing the button itself.
  function b:LeadWidth()
    return b.leadIcon and (LEAD_INSET + LEAD_ICON + LEAD_GAP - T.pad.m) or 0
  end
  -- The face a game icon alone: the label is kept (`.label`, the tooltip's first line) and not
  -- drawn; SetCount puts a number on the icon, SetBusy a turning ring round it. `.faceFile` is the
  -- icon's file when the client has it (nil while the glyph stands in), for a sentence that shows
  -- the button as it looks.
  function b:SetIconOnly(file, glyph, iconSize)
    if not b.faceIcon then
      b.faceIcon = b:CreateTexture(nil, "ARTWORK")
      b.faceIcon:SetPoint("CENTER", b, "CENTER", 0, 0)
      b.faceCount = T.Parts.CountText(b, 8)
      b.faceCount:SetPoint("BOTTOMRIGHT", b.faceIcon, "BOTTOMRIGHT", 1, 0)
      b.faceCount:Hide()
      function b:SetCount(n)
        b.countValue = type(n) == "number" and n > 0 and n or nil
        if b.countValue then
          T.Parts.FitCount(b.faceCount, b.countValue, b.faceIcon:GetWidth())
          b.faceCount:Show()
        else
          b.faceCount:SetText("")
          b.faceCount:Hide()
        end
      end
    end
    b.faceIcon:SetSize(iconSize, iconSize)
    b.faceFile = T.GameIcon(b.faceIcon, file, glyph) and file or nil
    b.text:Hide()
  end

  return b
end

-- A game icon (Interface\Icons) on `tx`, trimmed of its own border. Where the client has no such
-- file the kit's glyph `glyph` stands in: SetTexture answers true for a file the client lacks too,
-- and GetTextureFileID says nil for it (measured in WoW: Forever 1.60.1, the skin probe 2026-11-10).
-- Answers whether the file was there (false: the glyph stands in).
function T.GameIcon(tx, file, glyph)
  tx:SetTexture(file)
  tx:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  if tx.GetTextureFileID and not tx:GetTextureFileID() then
    if glyph then T.SetIcon(tx, glyph, K.text1) end
    return false
  end
  return true
end

-- DEALS' boards (COMMODITIES, ITEMS, WoW: Forever's BLACKWATER) as tabs: the game's icon for the
-- board, its name, a line under it saying what is on it, and how many rows it holds on the icon's
-- corner, the way a stack count reads in the bags (owner, 2026-11-23: variant B of the toolbar
-- board on the Blackwater canvas). A plaque button underneath, so the skin, the hover and the active
-- look are the kit's own and only the face is laid out here.
--   SetLabel(name)  the name; `.label` stays exactly what was passed, as on every kit button
--   SetSub(text)    the line under it
--   SetCount(n)     the number on the icon (nil or 0: none), kept as `.countValue`
--   ShowSub(on)     false drops the line where the row is short of room (never cut: no "...")
--   Fit()           as wide as its words in the player's language
T.BOARD_TAB = { H = 36, ICON = 24, PAD = 6, GAP = 8 }
function T.BoardTab(parent, iconFile, glyph)
  local L = T.BOARD_TAB
  local b = T.Button(parent, "ghost", "plaque")
  b:SetHeight(L.H)
  b:SetUppercase(true)
  b.iconEdge = b:CreateTexture(nil, "BORDER")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(L.ICON, L.ICON)
  b.icon:SetPoint("LEFT", b, "LEFT", L.PAD, 0)
  b.iconEdge:SetPoint("TOPLEFT", b.icon, "TOPLEFT", -1, 1)
  b.iconEdge:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 1, -1)
  T.GameIcon(b.icon, iconFile, glyph)
  -- The kit's count over an icon (Theme.Parts), as the game writes a stack's count over its slot.
  b.count = T.Parts.CountText(b, 8)
  b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 1, 0)
  b.count:Hide()
  b.sub = T.Label(b, 9)
  b.sub:SetJustifyH("LEFT")
  b.sub:SetWordWrap(false)
  b.sub:SetMaxLines(1)
  local subShown = true

  -- The name over its line, or alone in the middle when there is no line.
  local function place()
    local x = L.PAD + L.ICON + L.GAP
    b.text:ClearAllPoints()
    b.text:SetJustifyH("LEFT")
    b.sub:ClearAllPoints()
    if subShown and (b.sub:GetText() or "") ~= "" then
      b.text:SetPoint("TOPLEFT", b, "TOPLEFT", x, -6)
      b.text:SetPoint("TOPRIGHT", b, "TOPRIGHT", -L.PAD, -6)
      b.sub:SetPoint("TOPLEFT", b.text, "BOTTOMLEFT", 0, -2)
      b.sub:SetPoint("TOPRIGHT", b.text, "BOTTOMRIGHT", 0, -2)
      b.sub:Show()
    else
      b.text:SetPoint("LEFT", b, "LEFT", x, 0)
      b.text:SetPoint("RIGHT", b, "RIGHT", -L.PAD, 0)
      b.sub:Hide()
    end
  end

  -- The kit's label sits across the whole plaque: the tab's goes beside the icon.
  local setLabel = b.SetLabel
  function b:SetLabel(text)
    setLabel(self, text)
    place()
  end
  function b:SetSub(text)
    b.sub:SetText(text or "")
    place()
  end
  function b:ShowSub(on)
    subShown = on and true or false
    place()
  end
  function b:SetCount(n)
    b.countValue = type(n) == "number" and n > 0 and n or nil
    if b.countValue then
      T.Parts.FitCount(b.count, b.countValue, L.ICON)
      b.count:Show()
    else
      b.count:SetText("")
      b.count:Hide()
    end
  end

  -- The face follows the plaque: the line dim, gold on the board that is up; the icon in colour
  -- with a gold edge on that board, greyed on the others.
  local setVariant = b.SetVariant
  function b:SetVariant(name)
    setVariant(self, name)
    local on = name == "active"
    local line = on and T.color.gold or T.color.fgDim
    b.sub:SetTextColor(line[1], line[2], line[3], on and 0.85 or 1)
    b.icon:SetDesaturated(not on)
    local shade = on and 1 or 0.78
    b.icon:SetVertexColor(shade, shade, shade, 1)
    -- An icon's dark rim, the same in every skin.
    local edge = on and K.gold or { 0, 0, 0 } -- untinted
    b.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], on and 0.9 or 0.7)
  end
  b:SetVariant("ghost")

  -- As wide as the name or the line, whichever is longer, measured by the client.
  function b:Fit()
    local function width(fs)
      if not (fs:IsShown() and fs.GetUnboundedStringWidth) then return 0 end
      return fs:GetUnboundedStringWidth() or 0
    end
    local words = math.max(width(b.text), width(b.sub))
    if words <= 0 then return end
    b:SetWidth(math.ceil(L.PAD + L.ICON + L.GAP + words + L.PAD + 4))
  end

  place()
  return b
end
