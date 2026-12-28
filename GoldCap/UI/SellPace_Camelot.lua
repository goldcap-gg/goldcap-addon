local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not. What SELL shows
-- of the sale pace (Core/ForeverPace.lua): the duration buttons and the pace lines in the dock's
-- post panel, a "24 h" mark on a slow seller's stock line, and the pace and the returns on its
-- row's tooltip, with how often the item was listed and how it ended (Core/ForeverListings.lua). And on a gear flip's stock line (Core/ForeverGearFlips.lua), the days it has been
-- held, and past its hold that it goes at market. UI/Sell/PostPanel.lua, Row.lua and Tooltips.lua each look for the hook below
-- and skip it when it is nil, which is every hook on retail.
--
-- Nothing here posts. A duration button only changes what the next post will be and builds the
-- queue again, as the how-many box does; the post itself is POST's click (UI/Sell/Dock.lua).
local Theme = GC.Theme
local UI = GC.SellUI

local Forever = {}
UI.PostPanel.Forever = Forever

-- The duration buttons stand over SKIP and POST, as wide as the two together, and the pace lines run on
-- under the item's stock line. They had a row of their own there, under it the lines one below another,
-- and the dock stood twice as high with its right half empty (owner, 2026-12-27).
local ROW_GAP, BUTTON_H, BUTTON_W, BUTTON_GAP, LINES_GAP = 5, 20, 45, 5, 2
-- With them over it POST stands lower in the dock, and the two boxes a little over its middle, their heads
-- up to OVER_Y.
UI.DOCK.CTRL_Y, UI.DOCK.BOX_LIFT, UI.DOCK.OVER_Y = 26, 3, 59
-- An item's name, its stock line and two lines of its pace, at font scale 1.
local WORDS_H = 62

local function hoursOf(index)
  return GC.GroupRules and GC.GroupRules.HoursOf and GC.GroupRules.HoursOf(index) or nil
end

local function durationLabel(index)
  return (GC.L["%d h"]):format(hoursOf(index) or 24)
end

-- A figure of the pace lines in the bright text colour, among words as dim as the line: grey on grey,
-- the counts read no sooner than the words round them (owner, 2026-12-28).
local function fig(value) return GC.Util.Colored(Theme.color.fg, tostring(value)) end

-- `format` with each of its %d and %s taking its argument as fig. No locale reorders them (Lua 5.1
-- has no %1$s), so the order holds.
local function lit(format, ...)
  local n = select("#", ...)
  local args = { ... }
  for i = 1, n do args[i] = fig(args[i]) end
  return (format:gsub("%%d", "%%s")):format(unpack(args, 1, n))
end

-- Days the tape covers, whole and at least 1: "in the last day" below two days' worth.
local function tapeDays(position)
  return math.max(1, math.floor((position.paceHours or 24) / 24))
end

-- What the tape says of the item: sales a day here, or none in the days it covers. nil without a
-- tape (a variant, a repair row, an item the tape does not know).
local function paceSentence(position)
  if type(position.pacePerDay) ~= "number" then return nil end
  if position.pacePerDay > 0 then
    return lit(GC.L["Sells about %s a day here"], GC.Util.PerDay(position.pacePerDay))
  end
  local days = tapeDays(position)
  if days == 1 then return GC.L["No sales here in the last day"] end
  return lit(GC.L["No sales here in %d days"], days)
end

-- How often it came back unsold since its last sale, or nil when it has not.
local function returnsSentence(position)
  local rounds = position.returnRounds
  if type(rounds) ~= "number" or rounds < 1 then return nil end
  if rounds == 1 then return GC.L["Came back unsold once since its last sale."] end
  return lit(GC.L["Came back unsold %d times since its last sale."], rounds)
end

-- How often the item was put up and how each time ended (Core/ForeverListings.lua), each ending only
-- when there was one; nil without a lot that ended.
local function listingsSentence(position)
  local n = GC.ForeverListings and GC.ForeverListings.Of(position)
  if not n then return nil end
  local parts = {}
  local function add(count, text) if count > 0 then parts[#parts + 1] = lit(text, count) end end
  add(n.sold, GC.L["%d sold"])
  add(n.unsold, GC.L["%d unsold"])
  add(n.up, GC.L["%d up now"])
  local endings = table.concat(parts, ", ")
  if n.listed == 1 then return (GC.L["Listed once: %s."]):format(endings) end
  -- The endings carry their own lit counts: only the times are lit here.
  return (GC.L["Listed %d times: %s."]:gsub("%%d", "%%s")):format(fig(n.listed), endings)
end

-- The duration a Settings choice stands for: the one the 24 h mark replaced.
local function settingIndex()
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper
  return GC.SellUtil.validIndex(type(settings) == "table" and settings.postDuration) or 2
end

-- A duration button: only state, then the queue built again. No auction-house call, so it is
-- safe anywhere; the post is the dock's own click.
local function pick(index)
  local S, key = GC.SellState, UI.PostPanel.key
  if not key then return end
  if S.durationOverrides[key] ~= index then GC.SellPost.WalkAway() end
  S.durationOverrides[key] = index
  if not S.postingRow then GC.SellCompose.Queue() end
  UI.List.RenderRows()
end

local function durationTip(button)
  if not GameTooltip then return end
  GameTooltip:SetOwner(button, "ANCHOR_TOP")
  GameTooltip:SetText(GC.Util.ClientText(GC.L["Duration"]), 1, 1, 1)
  GameTooltip:Show()
end

--- The three duration buttons and the pace lines.
function Forever.Build(c)
  c.durationButtons = {}
  for index = 1, 3 do
    local button = Theme.Button(c, "ghost", "badge", 11)
    button:SetSize(BUTTON_W, BUTTON_H)
    button:SetLabel(durationLabel(index))
    button:SetScript("OnClick", function() pick(index) end)
    if button.HookScript then
      button:HookScript("OnEnter", durationTip)
      button:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    c.durationButtons[index] = button
  end
  -- As wide as the longest hour label in the player's language ("24 Std."), the three alike;
  -- measured by the client, so where the face cannot be measured they stay BUTTON_W.
  local labels = { durationLabel(1), durationLabel(2), durationLabel(3) }
  local function fit()
    for _, button in ipairs(c.durationButtons) do
      if button.FitLabels then button:FitLabels(labels, BUTTON_W) end
    end
    local first = c.durationButtons[1]
    Forever.least = first.GetWidth and first:GetWidth() or BUTTON_W
  end
  fit()
  if Theme.OnRescale then Theme.OnRescale(fit) end
  -- Wraps, and is never cut: the dock grows to hold it (Forever.Height).
  c.paceLines = UI.Look.Text(c, "words")
  c.paceLines:SetJustifyH("LEFT"); c.paceLines:SetWordWrap(true)
  UI.fmt.setColor(c.paceLines, Theme.color.fgDim)
  Forever.Hide(c)
end

function Forever.Hide(c)
  if not c.durationButtons then return end
  c.paceLines:Hide()
  for _, button in ipairs(c.durationButtons) do button:Hide() end
end

-- What the longer post puts up instead of the setting's, when SELL chose 24 h for a slow seller; nil
-- where the two are the same, or the client quotes none.
local function depositSentence(p, qty, durationWhy)
  if durationWhy ~= "slow" then return nil end
  local slowQuote = GC.SellBags.Deposit(p, qty, 3)
  local settingQuote = GC.SellBags.Deposit(p, qty, settingIndex())
  if not (slowQuote and settingQuote) or slowQuote == settingQuote then return nil end
  return lit(GC.L["Deposit %s instead of %s, returned when it sells."], UI.fmt.cell(slowQuote), UI.fmt.cell(settingQuote))
end

--- Whether the pace lines name the deposit, for the stock line over them not to say it again.
function Forever.NamesDeposit(p, qty)
  return depositSentence(p, qty, (select(2, GC.Sell.PostDurationFor(p)))) ~= nil
end

-- The pace lines for the dock's item, in order, each only when it applies.
local function lines(p, qty, why, duration, durationWhy)
  local out = {}
  local function add(text) if text then out[#out + 1] = text end end
  local lowered = GC.SellUtil.loweredPrice(p)
  if lowered then add(UI.fmt.loweredWords(lowered)) end
  if why == "enough" then
    local unit = GC.SellUtil.effectivePostUnit(p)
    add(GC.Sell.EnoughListedText(GC.SellPositions.ListedAtOrBelow(p, unit), duration, qty))
  elseif p.pacePerDay == 0 and why == "pace" then
    local days = tapeDays(p)
    add(days == 1 and GC.L["Nobody bought this here in the last day. Posting 1 to test the price."]
      or lit(GC.L["Nobody bought this here in the last %d days. Posting 1 to test the price."], days))
  elseif why == "pace" then
    local target = type(p.paceTargets) == "table" and p.paceTargets[duration] or nil
    if target then
      add(lit(GC.L["About %d sell in %d h on this auction house."], target, hoursOf(duration) or 24))
    end
  else
    add(paceSentence(p))
  end
  if durationWhy == "slow" then
    if p.slowWhy == "pace" and (p.pacePerDay or 0) > 0 then
      add(lit(GC.L["24 h: about %s sell a day here."], GC.Util.PerDay(p.pacePerDay)))
    elseif p.slowWhy == "gear" and type(p.tape) == "table" and (p.tape.perDay or 0) > 0 then
      add(lit(GC.L["24 h: about %s sell a day here."], GC.Util.PerDay(p.tape.perDay)))
    elseif p.slowWhy == "history" and p.returnShort then
      add(lit(GC.L["24 h: came back unsold %d times at %d h."], p.returnShort, hoursOf(p.returnShortIndex) or 24))
    end
    add(depositSentence(p, qty, durationWhy))
  end
  add(listingsSentence(p))
  add(returnsSentence(p))
  return out
end

-- The lines as one that runs on, each a clause of it as the stock line over them has its own: the
-- sentences' full stops go, but for the last one's.
local CJK_STOP = string.char(227, 128, 130) .. "$" -- U+3002, the Chinese full stop: looked for, never drawn
local function runOn(list)
  for i = 1, #list - 1 do list[i] = list[i]:gsub("%.$", ""):gsub(CJK_STOP, "") end
  return table.concat(list, " · ")
end

--- Paints the buttons for the dock's item `p`, the lit duration, and the lines. `why` is
--- GC.SellPositions.PostQuantity's word for the number POST lists.
function Forever.Paint(c, p, _, qty, _, why)
  if not c.durationButtons then return end
  local duration, durationWhy = GC.Sell.PostDurationFor(p)
  -- Right to left from POST's edge, sharing out what SKIP and POST take together.
  local post, skip = c.queueButton, c.skipButton
  local span = post.GetWidth and skip.GetWidth and post:GetWidth() + UI.DOCK.BUTTON_GAP + skip:GetWidth() or 0
  local width = math.max(Forever.least or BUTTON_W, math.floor((span - 2 * BUTTON_GAP) / 3))
  for index, button in ipairs(c.durationButtons) do
    button:SetWidth(width)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMRIGHT", post, "TOPRIGHT", -(3 - index) * (width + BUTTON_GAP), ROW_GAP)
    -- SetVariant before Show, as the kit asks.
    if button.SetVariant then button:SetVariant(index == duration and "active" or "ghost") end
    if index ~= duration and button.text and button.text.SetTextColor then UI.fmt.setColor(button.text, Theme.color.fgMuted) end
    button:Show()
  end
  -- Under whichever line the item's name has under it (PostPanel's placeNews).
  local under = c.dockStatus:IsShown() and c.dockStatus or c.dockSub
  local text = runOn(lines(p, qty, why, duration, durationWhy))
  c.paceLines:ClearAllPoints()
  c.paceLines:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -LINES_GAP)
  c.paceLines:SetPoint("TOPRIGHT", under, "BOTTOMRIGHT", 0, -LINES_GAP)
  c.paceLines:SetText(text)
  if text == "" then c.paceLines:Hide() else c.paceLines:Show() end
end

--- The pixels the lines add under the stock line, and the least the dock stands: to hold the buttons over
--- POST, and the words of nearly every item in a wide window, so that it stands alike from one to the
--- next (PostPanel's fitItem).
function Forever.Height(c)
  if not (c.durationButtons and c.durationButtons[1]:IsShown()) then return 0, 0 end
  local least = math.max(UI.DOCK.CTRL_Y + UI.DOCK.BUTTON_H / 2 + ROW_GAP + BUTTON_H + UI.DOCK.PAD_Y,
    math.ceil(WORDS_H * Theme.Scale()) + 2 * UI.DOCK.PAD_Y)
  if not c.paceLines:IsShown() then return 0, least end
  local h = 14 -- an eleven-point line, where the face cannot be measured
  if c.paceLines.GetStringHeight then
    h = UI.PostPanel.Lay(c.paceLines)
  end
  return LINES_GAP + math.ceil(h), least
end

--- Where the item's words stop, from the dock's right edge, when they stand over the controls: left of
--- the duration buttons, which are the one thing up there. nil while the buttons are down.
function Forever.WordsOver(c)
  local first = c.durationButtons and c.durationButtons[1]
  if not (first and first:IsShown() and first.GetWidth) then return nil end
  return UI.DOCK.PAD + 3 * first:GetWidth() + 2 * BUTTON_GAP + UI.DOCK.GAP
end

-- How long a gear flip has been held (Core/SellPositions.lua's position.gearFlip), when SELL knows
-- when it was bought: within its hold, of how many days; past it, that it goes at market, in gold.
local function heldMark(position)
  local flip = type(position) == "table" and position.gearFlip or nil
  if type(flip) ~= "table" or type(flip.days) ~= "number" then return "" end
  if flip.pastHold then
    return "  " .. GC.Sell._InlineColor(Theme.color.gold, (GC.L["held %d days: sell it at market"]):format(flip.days))
  end
  return "  " .. GC.Sell._InlineColor(Theme.color.fgDim, (GC.L["held %d of %d days"]):format(flip.days, flip.holdDays))
end

-- The "24 h" a slow seller's stock line ends with, after its tag, and a gear flip's days held. In one
-- line the row leaves the hours to the dock, whose lit duration says them.
function UI.ROW.foreverMark(position)
  local held = heldMark(position)
  if UI.ROW.DENSE or select(2, GC.Sell.PostDurationFor(position)) ~= "slow" then return held end
  return "  " .. GC.Sell._InlineColor(Theme.color.fgDim, (GC.L["%d h"]):format(24)) .. held
end

-- The pace and the returns, after the rule lines of the row's tooltip.
function UI.fmt.paceTooltip(position)
  if not GameTooltip then return end
  local body = GC.Kit.Tokens.blizzard.tipBody -- the game's tooltip, so the game's colours in every skin
  for _, text in ipairs({ paceSentence(position) or "", listingsSentence(position) or "", returnsSentence(position) or "" }) do
    if text ~= "" then GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(text)), body[1], body[2], body[3], true) end
  end
end
