local _, GC = ...
local Theme = GC.Theme

-- The controls of the Settings sheet (UI/SettingsFrame.lua), as the owner's design draws them (2026-12-28): a
-- number box with its unit inside, a switch, a row of choices in one track, a menu button, the "Set back to ..."
-- link a changed row shows, and the binders that tie each to its saved value. Each is built from the kit's
-- shapes and colours, so every skin draws them in its own.
local SC = {}
GC.SettingsControls = SC

SC.BOX_W, SC.CONTROL_H, SC.SWITCH_W, SC.SWITCH_H = 112, 28, 42, 24
SC.CHOICE_SIZE = 12 -- a choice's words, as the rows' sentences

function SC.cfg()
  return GC.db and GC.db.settings and GC.db.settings.sniper
end
local cfg = SC.cfg

function SC.defaults()
  return GC.DEFAULTS and GC.DEFAULTS.settings and GC.DEFAULTS.settings.sniper
end

-- A saved change tells the sniper: the verdicts it holds were reached under the value there before.
function SC.changed()
  if GC.Sniper and GC.Sniper.OnSettingsChanged then GC.Sniper.OnSettingsChanged() end
end

local function tint(region, c, a)
  region:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
end

-- A control's sunken face and its 1px edge, in the control shape: the number box's, the menu button's.
local function face(frame, fill)
  frame.fill = Theme.ShapeTexture(frame, "BACKGROUND", "control", fill or Theme.color.bg)
  frame.fill:SetAllPoints()
  frame.edge = Theme.ShapeTexture(frame, "BORDER", "control", Theme.color.border, true)
  frame.edge:SetAllPoints()
end

---------------------------------------------------------------------------
-- Number box
---------------------------------------------------------------------------

-- The box the player types a number into: the figure right-aligned in the mono face, its unit ("%", "g",
-- "h") after it in the label face. `hint` shows while the box is empty and has no focus ("no limit").
-- Escape forgets what was typed, Enter keeps it (SC.BindNumber).
function SC.NumberBox(parent, unit, hint)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(SC.BOX_W, SC.CONTROL_H)
  face(box)
  function box:SetFocusTint(on)
    if on then
      tint(self.edge, Theme.color.gold, 0.7)
    else
      tint(self.edge, Theme.color.border)
    end
  end
  box.unit = Theme.Label(box, 12)
  box.unit:SetJustifyH("RIGHT")
  box.unit:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3], 1)
  box.unit:SetPoint("RIGHT", box, "RIGHT", -10, 0)
  box.unit:SetText(unit or "")
  local eb = CreateFrame("EditBox", nil, box)
  eb:SetPoint("TOPLEFT", box, "TOPLEFT", 8, -1)
  eb:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", unit and unit ~= "" and -24 or -10, 1)
  eb:SetAutoFocus(false)
  eb:SetJustifyH("RIGHT")
  eb:SetMaxLetters(12)
  eb:SetFont(Theme.FONT_MONO, 13 * Theme.Scale(), "")
  eb:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
  eb:SetScript("OnEscapePressed", eb.ClearFocus)
  eb:SetScript("OnEnterPressed", eb.ClearFocus) -- commits via OnEditFocusLost (SC.BindNumber)
  eb:SetScript("OnEditFocusGained", function() box:SetFocusTint(true) box:PaintHint() end)
  eb:SetScript("OnEditFocusLost", function() box:SetFocusTint(false) box:PaintHint() end)
  Theme.OnRescale(function(scale) eb:SetFont(Theme.FONT_MONO, 13 * scale, "") end)
  box.hint = Theme.Label(box, 12)
  box.hint:SetJustifyH("RIGHT")
  box.hint:SetPoint("RIGHT", eb, "RIGHT", 0, 0)
  box.hint:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3], 1)
  box.hint:SetText(hint or "")
  function box:PaintHint()
    local empty = (eb:GetText() or "") == "" and not (eb.HasFocus and eb:HasFocus())
    self.hint:SetShown(hint ~= nil and empty)
  end
  box:PaintHint()
  box.editBox = eb
  return box
end

-- Ties a number box to settings.sniper[key]. `opts`: min and max in what the player types; toUI and
-- toStorage between that and what is saved (a share typed as 15 is kept as 0.15); format and parse for a
-- box that reads money ("1g 50s"); defaultValue for a key kept out of GC.DEFAULTS; onDisplay(stored),
-- after every painting. Text that is no number, or a number past the bounds, is clamped or put back, and
-- the box always shows what is saved. Returns its painter.
function SC.BindNumber(box, key, opts)
  local eb = box.editBox
  local toUI = opts.toUI or function(v) return v end
  local toStorage = opts.toStorage or function(v) return v end

  local function display()
    local c = cfg()
    local stored = c and c[key]
    if stored == nil then
      if opts.defaultValue then
        stored = opts.defaultValue()
      else
        local d = SC.defaults()
        stored = d and d[key] or 0
      end
    end
    eb:SetText(opts.format and opts.format(stored) or string.format("%.0f", toUI(stored)))
    box:PaintHint()
    if opts.onDisplay then opts.onDisplay(stored) end
  end

  -- Escape means "forget what I typed": the saved value is painted back before the focus goes, so the
  -- focus-lost commit below finds nothing new.
  local abandoning = false
  eb:SetScript("OnEscapePressed", function(self)
    abandoning = true
    display()
    self:ClearFocus()
    abandoning = false
  end)

  eb:SetScript("OnEditFocusLost", function(self)
    box:SetFocusTint(false)
    box:PaintHint()
    if abandoning then return end
    local text = self:GetText() or ""
    local num
    if opts.parse then num = opts.parse(text) else num = tonumber(text) end
    if num == nil and opts.empty ~= nil and text:gsub("%s+", "") == "" then num = opts.empty end
    local c = cfg()
    if not num or not c then
      display()
      return
    end
    num = math.max(opts.min, math.min(opts.max, num))
    num = math.floor(num + 0.5)
    local before = c[key]
    c[key] = toStorage(num)
    display()
    if c[key] ~= before then
      SC.changed()
      if opts.onChange then opts.onChange(c[key]) end
    end
  end)

  display()
  return display
end

-- An amount typed as the game says money ("45s", "1g 50s"); "0" alone is zero. A bare number is refused
-- with a line saying how to type it: "50" read as gold emptied a player's DEALS (owner, 2026-12-02).
function SC.TypedMoney(text)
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

---------------------------------------------------------------------------
-- Switch
---------------------------------------------------------------------------

-- A switch: the CheckButton under it takes the click and holds the state, :Paint() moves the knob and
-- lights the track gold while it is on.
function SC.Switch(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(SC.SWITCH_W, SC.SWITCH_H)
  box.track = Theme.ShapeTexture(box, "BACKGROUND", "control", Theme.color.bg)
  box.track:SetAllPoints()
  box.edge = Theme.ShapeTexture(box, "BORDER", "control", Theme.color.border, true)
  box.edge:SetAllPoints()
  box.knob = Theme.ShapeTexture(box, "OVERLAY", "chip", Theme.color.fgDim)
  box.knob:SetSize(16, 16)

  local cb = CreateFrame("CheckButton", nil, box)
  cb:SetAllPoints()
  cb:EnableMouse(true)
  box.checkButton = cb
  local hover = cb:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(hover, "control")
  hover:SetAllPoints()
  hover:SetBlendMode("ADD")
  tint(hover, Theme.color.gold, 0.18)

  function box:Paint()
    local on = cb:GetChecked()
    self.knob:ClearAllPoints()
    if on then
      tint(self.track, Theme.color.gold, 0.32)
      tint(self.edge, Theme.color.gold, 0.6)
      tint(self.knob, Theme.color.goldHi, 1)
      self.knob:SetPoint("RIGHT", -4, 0)
    else
      tint(self.track, Theme.color.bg)
      tint(self.edge, Theme.color.border)
      tint(self.knob, Theme.color.fgDim, 1)
      self.knob:SetPoint("LEFT", 4, 0)
    end
  end
  return box
end

-- Ties a switch to a true/false settings.sniper[key]; `onWhenUnset` is what a save without the key reads
-- as, `onChange(value)` runs after a click. Returns its painter.
function SC.BindSwitch(box, key, onWhenUnset, onChange)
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
    if c then
      SC.changed()
      if onChange then onChange(c[key]) end
    end
  end)
  display()
  return display
end

---------------------------------------------------------------------------
-- Choices in one track
---------------------------------------------------------------------------

-- A row of choices in one sunken track, the one in force lit gold: `choices` is { { id, words }, ... },
-- `onPick(id)` runs on a click. :Paint(id) lights one; each choice is as wide as its words.
function SC.Choices(parent, choices, onPick)
  local track = CreateFrame("Frame", nil, parent)
  Theme.Parts.sunkenTrack(track) -- the sunken track of the kit's switches
  track.buttons = {}
  for i, choice in ipairs(choices) do
    local b = Theme.Button(track, "segment", "badge", SC.CHOICE_SIZE)
    if b.SetGlow then b:SetGlow(false) end
    b:SetLabel(choice[2])
    b.id = choice[1]
    b:SetScript("OnClick", function() onPick(choice[1]) end)
    track.buttons[i] = b
  end
  function track:Paint(current)
    for _, b in ipairs(self.buttons) do b:SetVariant(b.id == current and "active" or "segment") end
  end
  -- Each choice its words and 12 either side, 2 inside the track's edge; the track as wide as them all.
  function track:Fit()
    local x = 2
    for _, b in ipairs(self.buttons) do
      local words = b.text and b.text.GetUnboundedStringWidth and b.text:GetUnboundedStringWidth() or 40
      local w = math.ceil(words) + 24
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", self, "TOPLEFT", x, -2)
      b:SetSize(w, SC.CONTROL_H - 4)
      x = x + w
    end
    self:SetSize(x + 2, SC.CONTROL_H)
  end
  track:Fit()
  return track
end

---------------------------------------------------------------------------
-- Menu button
---------------------------------------------------------------------------

-- A button that shows the value in force and opens a menu of the others: its words at the left, a caret
-- at the right (none with `plain`, for a button that does one thing: "Put it back"). :Show(words, color)
-- writes it; :Fit(all) makes it as wide as the widest of `all`, never under SC.BOX_W.
function SC.MenuButton(parent, plain)
  local b = Theme.Button(parent, "ghost", "plaque", 13)
  if b.SetGlow then b:SetGlow(false) end
  b:SetHeight(SC.CONTROL_H)
  if b.text then
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT", b, "LEFT", 12, 0)
    b.text:SetJustifyH("LEFT")
  end
  -- Its own field: the kit button's `caret` is the one its SetLabel shows and hides by the label's last glyph.
  if not plain then
    b.menuCaret = b:CreateTexture(nil, "OVERLAY")
    b.menuCaret:SetSize(13, 13)
    b.menuCaret:SetPoint("RIGHT", b, "RIGHT", -8, 0)
    Theme.SetIcon(b.menuCaret, "caretDown", Theme.color.fgMuted)
  end
  function b:Write(words, color)
    self:SetLabel(words)
    if self.text and Theme.RefontWidget then Theme.RefontWidget(self.text) end
    if self.text then
      local c = color or Theme.color.fg
      self.text:SetTextColor(c[1] or c.r, c[2] or c.g, c[3] or c.b, 1)
    end
  end
  function b:Fit(all)
    local widest = 0
    for _, words in ipairs(all or {}) do
      if self.text then
        self.text:SetText(words)
        widest = math.max(widest, self.text:GetUnboundedStringWidth() or 0)
      end
    end
    self:SetWidth(math.max(SC.BOX_W, math.ceil(widest) + 12 + (plain and 12 or 8 + 13 + 8)))
  end
  return b
end

---------------------------------------------------------------------------
-- Set back to ...
---------------------------------------------------------------------------

-- The link a changed row shows left of its control: "Set back to 20c", its words underlined by a dotted
-- hairline, as the design draws it. A click puts the default back.
function SC.BackLink(parent, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp")
  b:EnableMouse(true)
  b:SetHeight(24)
  b.text = Theme.Label(b, 12)
  b.text:SetPoint("LEFT", b, "LEFT", 2, 0)
  b.text:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3], 1)
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetHeight(1)
  b.line:SetPoint("BOTTOMLEFT", b.text, "BOTTOMLEFT", 0, -3)
  b.line:SetPoint("BOTTOMRIGHT", b.text, "BOTTOMRIGHT", 0, -3)
  local d = Theme.color.fgDim
  b.line:SetColorTexture(d[1], d[2], d[3], 0.8)
  b:SetScript("OnEnter", function(self) self.text:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1) end)
  b:SetScript("OnLeave", function(self)
    self.text:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3], 1)
  end)
  b:SetScript("OnClick", function() onClick() end)
  function b:Write(words)
    self.text:SetText(GC.L["Set back to %s"]:format(words))
    self:SetWidth(math.ceil(self.text:GetUnboundedStringWidth() or 0) + 4)
  end
  return b
end

---------------------------------------------------------------------------
-- Post duration
---------------------------------------------------------------------------

-- settings.sniper.postDuration is the wire's 1, 2 or 3, which the client posts at; what it means in hours
-- is the game's: 12, 24 and 48 on retail, 2, 8 and 24 on WoW: Forever. Read fresh, like every other
-- GC.Game.IsForever gate.
function SC.IsForever()
  return (GC.Game and GC.Game.IsForever and GC.Game.IsForever(GC.Game.Passport and GC.Game.Passport())) and true or false
end

function SC.DurationHours()
  return SC.IsForever() and { 2, 8, 24 } or { 12, 24, 48 }
end

-- What a save holds, or the default, or 2: the same rule Services/Sell/Post.lua posts by.
function SC.DurationIndex()
  local c = cfg()
  local value = c and c.postDuration
  if value == 1 or value == 2 or value == 3 then return value end
  local d = SC.defaults()
  local default = d and d.postDuration
  return (default == 1 or default == 2 or default == 3) and default or 2
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

-- Puts the window back in the middle at its first size and forgets where it stood. Not through
-- UI/SniperFrame.lua's geometry saver, whose whole job is to write the place back. Published for
-- `/goldcap reset` too, which works with no Settings built.
function SC.ResetWindow()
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
