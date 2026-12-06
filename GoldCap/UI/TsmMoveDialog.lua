local _, GC = ...

-- The window that moves a player from TradeSkillMaster in one step. Services/TsmMove.lua reads TSM
-- and does the work, Core/TsmMigrate.lua decides what comes across; this file shows it. Opened from
-- the import box's "Move from TSM" (UI/ImportDialog.lua), which is there only while TSM is loaded,
-- and by /gc tsm.
--
-- A preview first: the TSM profile, how many groups, items and operations, what will happen to
-- them, and what cannot come across. Then one button makes the BUY lists; the window says how far
-- it has got while TSM works out the prices, then what it made. Drawn in the kit as the welcome
-- window is (UI/WelcomeFrame.lua): every line wraps and the window grows to hold it, in every
-- language, and no text is ever cut short.
GC.TsmMoveUI = {}
GC.slashHandlers = GC.slashHandlers or {}

local NAME = "GoldCapTsmMove"
-- Width, outer padding, the card's own padding, the figures' size, a stat's column and the buttons.
local G = { W = 440, PAD = 20, IN = 14, NUM = 20, STAT_W = 128, BTN_H = 28, BTN_MIN = 96 }
GC.TsmMoveUI.G = G

local frame
-- What the window shows: `plan` (Services/TsmMove.lua's Preview) or `why` there is none, the
-- `profile` the player picked (nil: TSM's own), `progress` = { done, total } while TSM prices, and
-- `result` (Apply's answer) once the lists are made.
local view = {}

local function parts() return GC.Theme.Parts end

local function label(parent, size, color)
  local fs = parts().wrapping(GC.Theme.Label(parent, size))
  parts().colour(fs, color)
  return fs
end

local function heading(parent, size, color)
  local fs = parts().wrapping(GC.Theme.Heading(parent, size))
  parts().colour(fs, color)
  return fs
end

-- Places a wrapping FontString at (x, y) below the top of `parent`, `width` wide, saying `text`,
-- and answers its height: cleared, sized, then given its text, so it is measured at this width
-- (docs/addon/AGENTS.md "Text").
local function place(fs, parent, x, y, width, text)
  fs:SetText("")
  fs:ClearAllPoints()
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  fs:SetWidth(width)
  fs:SetText(text or "")
  fs:Show()
  return math.ceil(parts().heightOf(fs, 12))
end

local function close()
  if frame then frame:Hide() end
end

-- What a module's operations left in TSM are called: TSM's own name for the module, in a sentence
-- of the player's language. A module TSM adds later is one of the "other" ones.
local function moduleLine(module, count)
  if module == "Crafting" then return GC.L["Crafting operations: %d"]:format(count) end
  if module == "Mailing" then return GC.L["Mailing operations: %d"]:format(count) end
  if module == "Vendoring" then return GC.L["Vendoring operations: %d"]:format(count) end
  if module == "Warehousing" then return GC.L["Warehousing operations: %d"]:format(count) end
  return GC.L["Other TSM operations: %d"]:format(count)
end

--- The lines under "Can't be moved", for `counts` (Core/TsmMigrate.lua's Plan): only those with
--- something in them.
function GC.TsmMoveUI.NotMovedLines(counts)
  local lines = {}
  local function add(n, text)
    if n and n > 0 then lines[#lines + 1] = text:format(n) end
  end
  add(counts.pets, GC.L["Battle pets: %d"])
  add(counts.unreadable, GC.L["Items GoldCap cannot read: %d"])
  for _, entry in ipairs(counts.modules or {}) do
    if entry.count > 0 then lines[#lines + 1] = moduleLine(entry.module, entry.count) end
  end
  add(counts.extraAuctioning, GC.L["Auctioning operations after the first in a group: %d"])
  add(counts.floors, GC.L["Auctioning minimum prices that are formulas: %d"])
  return lines
end

-- What the status line says now, or nil.
local function statusText()
  if view.result then
    local r = view.result
    local lines = {}
    if r.made > 0 then lines[#lines + 1] = GC.L["BUY lists made: %d"]:format(r.made) end
    if r.updated > 0 then lines[#lines + 1] = GC.L["BUY lists updated: %d"]:format(r.updated) end
    if r.noPrice > 0 then
      lines[#lines + 1] = GC.L["Items TSM has no price for: %d. BUY uses its own price limit for them."]:format(r.noPrice)
    end
    return table.concat(lines, "\n")
  end
  if view.progress then
    return GC.L["Asking TSM for prices: %d of %d"]:format(view.progress[1], view.progress[2])
  end
  if view.why == "no_tsm" then return GC.L["TSM is not loaded."] end
  if view.why then return GC.L["TSM has not finished loading. Try again in a moment."] end
  if view.plan and view.plan.counts.groups == 0 then return GC.L["This TSM profile has no groups with items."] end
  return nil
end

local function build()
  if frame then return frame end
  local Theme, K = GC.Theme, GC.Kit.Tokens.color
  local f = CreateFrame("Frame", NAME, UIParent)
  f:SetSize(G.W, 300)
  f:SetPoint("CENTER")
  -- Above the import box, the docked GoldCap window and the auction house, with its own mouse so a
  -- click never falls through ("Layering").
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f.glass = Theme.Window(f)

  f.title = heading(f, 17, K.text1)
  f.profile = label(f, 12, K.text2)
  f.pick = Theme.Button(f, "ghost", "plaque")
  f.pick:SetHeight(22)
  f.pick:SetScript("OnClick", function() GC.TsmMoveUI._PickProfile() end)

  f.closeBtn = Theme.Button(f, "ghost")
  f.closeBtn:SetSize(20, 20)
  f.closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -Theme.pad.s, -Theme.pad.s)
  f.closeBtn.icon = f.closeBtn:CreateTexture(nil, "ARTWORK")
  f.closeBtn.icon:SetSize(12, 12)
  f.closeBtn.icon:SetPoint("CENTER")
  Theme.CloseIcon(f.closeBtn, K.text3)
  f.closeBtn:SetScript("OnClick", close)

  -- Groups, items and operations: a figure over its word.
  f.stats = {}
  for i = 1, 3 do
    local stat = { num = Theme.Num(f, G.NUM, true), word = label(f, 11, K.text3) }
    parts().colour(stat.num, K.goldText)
    stat.num:SetJustifyH("LEFT")
    f.stats[i] = stat
  end

  f.body = label(f, 12, K.text2)
  f.again = label(f, 12, K.text2)

  -- What stays in TSM, in the warning tone.
  f.card = Theme.Card(f, GC.Kit.Tokens.ink(0.03), K.glassBorder)
  f.card:SetTint({ K.warn[1], K.warn[2], K.warn[3], 0.06 }, { K.warn[1], K.warn[2], K.warn[3], 0.5 })
  f.card.head = heading(f.card, 13, K.warn)
  f.card.lines = {}

  f.keep = label(f, 11, K.text3)
  f.status = label(f, 12, K.text1)

  f.go = Theme.Button(f, "primary", "plaque")
  f.go:SetGlow(false)
  f.go:SetHeight(G.BTN_H)
  f.go:SetScript("OnClick", function() GC.TsmMoveUI._Go() end)
  f.done = Theme.Button(f, "ghost", "plaque")
  f.done:SetHeight(G.BTN_H)
  f.done:SetScript("OnClick", close)

  -- Escape shuts this window and nothing else, out of combat (UI/WelcomeFrame.lua has why).
  f:SetScript("OnKeyDown", function(self, key)
    if InCombatLockdown and InCombatLockdown() then return end
    if key ~= "ESCAPE" then
      self:SetPropagateKeyboardInput(true)
      return
    end
    self:SetPropagateKeyboardInput(false)
    close()
    if C_Timer and C_Timer.After then
      C_Timer.After(0, function()
        if not (InCombatLockdown and InCombatLockdown()) then self:SetPropagateKeyboardInput(true) end
      end)
    end
  end)
  f:Hide()
  frame = f
  return f
end

-- Sizes a kit button to its label in the player's language and puts it at (x, y) from the top
-- right; answers its width. `busy`: the label also shows beside the spinner, which takes room.
local function fitButton(btn, text, right, y, busy)
  btn:SetLabel(text)
  btn:SetWidth(G.BTN_MIN)
  btn:FitLabels({ text }, G.BTN_MIN, busy and text or nil)
  btn:ClearAllPoints()
  btn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -right, -y)
  btn:Show()
  return btn:GetWidth() or G.BTN_MIN
end

-- Lays the window out top to bottom for `view`, and sizes it to what it holds.
local function layout()
  local f = frame
  local inner = G.W - 2 * G.PAD
  local y = G.PAD
  local plan = view.plan
  local counts = plan and plan.counts or nil

  y = y + place(f.title, f, G.PAD, y, inner - 24, GC.Util.Upper(GC.L["Move from TSM"])) + 6
  if plan then
    local h = place(f.profile, f, G.PAD, y, inner, GC.L["TSM profile: %s"]:format(plan.profile or ""))
    y = y + h + 6
  else
    f.profile:Hide()
  end
  local running = GC.TsmMove.Running()
  -- Asked of TSM only while a profile can still be picked: not on every frame of a move.
  local profiles = (plan and not running and not view.result) and GC.TsmMove.Profiles() or {}
  if #profiles > 1 then
    f.pick:SetLabel(GC.L["Change profile"])
    f.pick:FitLabels({ GC.L["Change profile"] }, 80)
    f.pick:ClearAllPoints()
    f.pick:SetPoint("TOPLEFT", f, "TOPLEFT", G.PAD, -y)
    f.pick:Show()
    y = y + 22 + 8
  else
    f.pick:Hide()
  end

  local showPlan = counts ~= nil and counts.groups > 0
  local words = { GC.L["Groups"], GC.L["Items"], GC.L["Operations"] }
  local figures = counts and { counts.groups, counts.items, counts.operations } or {}
  local statH = 0
  for i, stat in ipairs(f.stats) do
    if showPlan then
      local x = G.PAD + (i - 1) * G.STAT_W
      local nh = place(stat.num, f, x, y + 4, G.STAT_W - 8, GC.Util.Grouped(figures[i]))
      local wh = place(stat.word, f, x, y + 4 + nh + 2, G.STAT_W - 8, words[i])
      statH = math.max(statH, 4 + nh + 2 + wh)
    else
      stat.num:Hide()
      stat.word:Hide()
    end
  end
  if showPlan then y = y + statH + 14 end

  if showPlan then
    y = y + place(f.body, f, G.PAD, y, inner,
      GC.L["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."]) + 8
    if counts.updates > 0 then
      y = y + place(f.again, f, G.PAD, y, inner,
        GC.L["Lists from your last move: %d. They are updated, not made again."]:format(counts.updates)) + 8
    else
      f.again:Hide()
    end
  else
    f.body:Hide()
    f.again:Hide()
  end

  local lines = (showPlan and counts.notMoved > 0) and GC.TsmMoveUI.NotMovedLines(counts) or {}
  local card = f.card
  if #lines > 0 then
    y = y + 4
    local cw = inner - 2 * G.IN
    local cy = G.IN
    cy = cy + place(card.head, card, G.IN, cy, cw, GC.L["Can't be moved: %d"]:format(counts.notMoved)) + 6
    for i, text in ipairs(lines) do
      card.lines[i] = card.lines[i] or label(card, 12, GC.Kit.Tokens.color.text2)
      cy = cy + place(card.lines[i], card, G.IN, cy, cw, text) + 4
    end
    for i = #lines + 1, #card.lines do card.lines[i]:Hide() end
    cy = cy + G.IN - 4
    card:ClearAllPoints()
    card:SetPoint("TOPLEFT", f, "TOPLEFT", G.PAD, -y)
    card:SetSize(inner, cy)
    card:Show()
    y = y + cy + 12
  else
    card:Hide()
  end

  if showPlan then
    y = y + place(f.keep, f, G.PAD, y, inner,
      GC.L["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."]) + 10
  else
    f.keep:Hide()
  end

  local status = statusText()
  if status then
    y = y + place(f.status, f, G.PAD, y, inner, status) + 12
  else
    f.status:Hide()
  end

  -- The foot: Close always, and the button that moves while there is something to move.
  local closeW = fitButton(f.done, GC.L["Close"], G.PAD, y)
  if showPlan and not view.result then
    fitButton(f.go, GC.L["Make BUY lists"], G.PAD + closeW + GC.Theme.pad.s, y, true)
    if f.go.SetBusy then f.go:SetBusy(running) end
    if running then f.go:Disable() else f.go:Enable() end
  else
    f.go:Hide()
  end
  y = y + G.BTN_H + G.PAD
  f:SetHeight(y)
end

-- Reads TSM again for the profile on screen, and starts over from the preview.
local function refresh()
  view.result, view.progress = nil, nil
  view.plan, view.why = GC.TsmMove.Preview(view.profile)
  layout()
end

-- The lists are made: say so in chat as well, where it stays after the window shuts, and put the
-- first of them on the BUY tab.
local function finished(result)
  view.progress, view.result = nil, result
  -- The window first: the lists exist now, and nothing after this may leave it saying otherwise.
  if frame and frame:IsShown() then layout() end
  local said = statusText()
  for line in (said or ""):gmatch("[^\n]+") do GC.Print(line) end
  if result.first and GC.Buy and GC.Buy.SelectRun then
    GC.Buy.SelectRun(result.first)
    if GC.Buy.RefreshIfShown then GC.Buy.RefreshIfShown() end
  end
end

function GC.TsmMoveUI._Go()
  local plan = view.plan
  if not plan or GC.TsmMove.Running() then return end
  local started = GC.TsmMove.Start(plan, function(done, total)
    view.progress = { done, total }
    if frame and frame:IsShown() then layout() end
  end, finished)
  if started then
    view.progress = { 0, plan.counts.items }
    layout()
  end
end

-- The profiles TSM has, in a menu under the button; picking one previews it.
function GC.TsmMoveUI._PickProfile()
  local menu = _G.MenuUtil
  if not (frame and menu and menu.CreateContextMenu) then return end
  menu.CreateContextMenu(frame.pick, function(_, root)
    for _, name in ipairs(GC.TsmMove.Profiles()) do
      root:CreateButton(GC.Util.ClientText(name), function()
        view.profile = name
        refresh()
      end)
    end
  end)
end

--- Opens the window on a fresh preview of TSM's profile in use. While a move is working out its
--- prices, it opens on that move instead.
function GC.TsmMoveUI.Open()
  local f = build()
  if not GC.TsmMove.Running() then
    view.profile = nil
    refresh()
  else
    layout()
  end
  local calm = not (InCombatLockdown and InCombatLockdown())
  f:EnableKeyboard(calm)
  if calm then f:SetPropagateKeyboardInput(true) end
  f:Show()
  if f.Raise then f:Raise() end
end

function GC.TsmMoveUI.IsShown()
  return frame ~= nil and frame:IsShown() == true
end

GC.slashHandlers.tsm = function() GC.TsmMoveUI.Open() end
