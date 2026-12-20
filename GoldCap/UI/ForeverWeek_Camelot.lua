local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not. Draws the last 7
-- days' sale prices as a line (Core/ForeverWeek.lua works it out): in the buy window's receipt
-- (UI/SniperInspector.lua) and in SELL's dock, beside YOUR PRICE (UI/Sell/PostPanel.lua). Each of
-- those looks for what this file sets and draws nothing when it is nil, which it always is on retail.
--
-- An ordinary chart, as the owner asked for one (2026-12-21): from zero at the bottom, the grid's
-- prices at the left, a point a day on a line, and a dashed gold line at the price. Plain colour
-- textures, lines and text. Nothing here buys, posts or asks the auction house anything.
GC.ForeverWeekUI = {}
local WU = GC.ForeverWeekUI
local FW = GC.ForeverWeek

-- The chart, top down: its title line, room for a label over the highest point, the plot, the days.
-- The plot takes what height the panel gives, between these two.
local TITLE_H, LABEL_H, DAYS_H = 14, 12, 11
WU.MIN_H, WU.MAX_H = TITLE_H + LABEL_H + 30 + DAYS_H, TITLE_H + LABEL_H + 64 + DAYS_H
-- Left of the plot, the grid's prices; right of it, the price line's. Under MIN_W there is no plot.
local AXIS_W, GUTTER = 30, 44
WU.MIN_W = 200
-- The line, a day's point (round, through the portrait mask the craft panel's chips use), the dashes.
local LINE_W, DOT, DASHES = 2, 7, 24
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- How far the grid and the zero line show.
local GRID_A, ZERO_A = 0.06, 0.16

local function colour(region, c, a) region:SetTextColor(c[1], c[2], c[3], a or c[4] or 1) end

-- A day's tooltip: its date and price, then what the colours mean (or what an off-scale day is).
local function dayTooltip(self)
  if not (GameTooltip and self.text) then return end
  local soft = GC.Kit.Tokens.blizzard.tipSoft
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(GC.Util.ClientText(self.text), 1, 1, 1, 1, true)
  if self.note then
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(self.note)), soft[1], soft[2], soft[3], true)
  end
  GameTooltip:Show()
end

--- The chart, hidden, inside `parent`.
function WU.Build(parent)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local f = CreateFrame("Frame", nil, parent)
  f:Hide()
  f.title = T.Heading(f, 10)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -2)
  colour(f.title, K.text3)
  f.side = T.Label(f, 10)
  f.side:SetJustifyH("RIGHT")
  f.side:SetWordWrap(false)
  f.side:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
  -- The zero line and the grid over it, each with its price at the left.
  f.grid, f.ticks = {}, {}
  for i = 0, 3 do
    f.grid[i] = T.Solid(f, "BACKGROUND", K.ink or K.text3)
    f.grid[i]:SetHeight(1)
    f.ticks[i] = T.Num(f, 9)
    f.ticks[i]:SetJustifyH("RIGHT")
    f.ticks[i]:SetWordWrap(false)
    colour(f.ticks[i], K.text3)
  end
  f.lines, f.dots, f.days, f.hits, f.labels = {}, {}, {}, {}, {}
  for i = 1, FW.DAYS do
    if i < FW.DAYS then
      local line = f:CreateLine(nil, "ARTWORK")
      line:SetThickness(LINE_W)
      line:SetColorTexture(K.text2[1], K.text2[2], K.text2[3], 0.85)
      f.lines[i] = line
    end
    local dot = f:CreateTexture(nil, "OVERLAY")
    dot:SetSize(DOT, DOT)
    dot:SetMask(ROUND)
    f.dots[i] = dot
    f.days[i] = T.Num(f, 9)
    f.days[i]:SetJustifyH("CENTER")
    f.days[i]:SetWordWrap(false)
    colour(f.days[i], K.text3)
    local hit = CreateFrame("Frame", nil, f)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", dayTooltip)
    hit:SetScript("OnLeave", function(self)
      if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    f.hits[i] = hit
  end
  for i = 1, 2 do
    f.labels[i] = T.Num(f, 9)
    f.labels[i]:SetJustifyH("CENTER")
    f.labels[i]:SetWordWrap(false)
    colour(f.labels[i], K.text1)
  end
  f.dashes = {}
  for i = 1, DASHES do
    f.dashes[i] = T.Solid(f, "ARTWORK", K.gold)
    f.dashes[i]:SetHeight(1)
  end
  f.price = T.Num(f, 9, true)
  f.price:SetJustifyH("LEFT")
  f.price:SetWordWrap(false)
  colour(f.price, K.goldText)
  return f
end

-- The side text: the week's change in the buy window, where the price stands in SELL. Where the two
-- would run into each other (a narrow dock, a long language) the title goes: the days under the plot
-- already say it is a week, and nothing on the chart is cut short.
local function side(f, shown, width)
  local K = GC.Kit.Tokens.color
  if shown.verdict then
    local text, tone = FW.Verdict(shown.week, shown.base)
    f.side:SetText(text or "")
    colour(f.side, tone == "warn" and K.loss or tone == "good" and K.profit or K.text2)
  else
    local text, warn = FW.ChangeText(FW.Change(shown.week))
    f.side:SetText(text or "")
    colour(f.side, warn and K.loss or K.text2)
  end
  local function wide(fs) return fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or 0 end
  f.title:SetShown(wide(f.title) + 8 + wide(f.side) <= width)
end

--- Draws `shown` `width` wide and `height` high (MIN_H to MAX_H): { week, base (the dashed line's
-- price), goodFrom (a point at it or over is green), soft (the colour of the other points), verdict
-- (true: say where `base` stands, as SELL does; else the week's change), note (the tooltip's line on
-- the colours) }. Answers whether there was anything to draw.
function WU.Paint(f, shown, width, height)
  local model = shown and width >= WU.MIN_W and FW.Line(shown.week, shown.base, shown.goodFrom) or nil
  if not model then
    f:Hide()
    return false
  end
  local K = GC.Kit.Tokens.color
  f:SetSize(width, height)
  f.title:SetText(GC.L["LAST 7 DAYS"])
  side(f, shown, width)
  local plotW = width - AXIS_W - GUTTER
  local plotH = height - TITLE_H - LABEL_H - DAYS_H
  local step = plotW / FW.DAYS
  local zero = -(TITLE_H + LABEL_H + plotH)
  local function x(i) return math.floor(AXIS_W + step * (i - 0.5) + 0.5) end
  local function y(at) return math.floor(zero + at * plotH + 0.5) end

  local ink = K.ink or K.text3
  for i = 0, 3 do
    local tick = i == 0 and { copper = 0, at = 0 } or model.ticks[i]
    local line, label = f.grid[i], f.ticks[i]
    if tick then
      line:SetColorTexture(ink[1], ink[2], ink[3], i == 0 and ZERO_A or GRID_A)
      line:ClearAllPoints()
      line:SetWidth(plotW)
      line:SetPoint("LEFT", f, "TOPLEFT", AXIS_W, y(tick.at))
      label:ClearAllPoints()
      label:SetPoint("RIGHT", f, "TOPLEFT", AXIS_W - 4, y(tick.at))
      label:SetText(i == 0 and "0" or FW.Short(tick.copper))
      line:Show(); label:Show()
    else
      line:Hide(); label:Hide()
    end
  end

  -- The line joins two days next to each other that both have a price; a day without one breaks it.
  for i = 1, FW.DAYS - 1 do
    local a, b, line = model.points[i], model.points[i + 1], f.lines[i]
    if a and b then
      line:SetStartPoint("TOPLEFT", f, x(i), y(a.at))
      line:SetEndPoint("TOPLEFT", f, x(i + 1), y(b.at))
      line:Show()
    else
      line:Hide()
    end
  end

  local soft = shown.soft or K.text3
  for i = 1, FW.DAYS do
    local point, dot = model.points[i], f.dots[i]
    dot:ClearAllPoints()
    if point then
      local c = point.good and K.profit or soft
      dot:SetColorTexture(c[1], c[2], c[3], 1)
      dot:SetPoint("CENTER", f, "TOPLEFT", x(i), y(point.at))
      dot:Show()
    elseif model.off[i] then
      -- Off the scale: at the top, faint, and joined to nothing.
      dot:SetColorTexture(K.text3[1], K.text3[2], K.text3[3], 0.6)
      dot:SetPoint("CENTER", f, "TOPLEFT", x(i), y(1))
      dot:Show()
    else
      dot:Hide()
    end
  end

  -- What the newest day and the dearest one sold for, over their points: the dearest only when it is
  -- another day and dearer.
  local last, high = model.points[model.last], model.points[model.high]
  for n, i in ipairs({ model.last, model.high }) do
    local label, point = f.labels[n], model.points[i]
    if n == 2 and (i == model.last or high.price <= last.price) then
      label:Hide()
    else
      label:ClearAllPoints()
      label:SetPoint("BOTTOM", f, "TOPLEFT", x(i), y(point.at) + DOT / 2 + 2)
      label:SetText(FW.Short(point.price))
      label:Show()
    end
  end

  local at, gap = y(model.priceAt), plotW / DASHES
  for i, dash in ipairs(f.dashes) do
    dash:ClearAllPoints()
    dash:SetWidth(math.max(1, math.floor(gap) - 3))
    dash:SetPoint("TOPLEFT", f, "TOPLEFT", math.floor(AXIS_W + (i - 1) * gap), at)
  end
  f.price:ClearAllPoints()
  f.price:SetPoint("LEFT", f, "TOPLEFT", AXIS_W + plotW + 5, at)
  f.price:SetText(FW.Short(shown.base))

  for i = 1, FW.DAYS do
    local day, point, hit = FW.DayOfMonth(shown.week.lastDay, i), model.points[i], f.hits[i]
    local left = math.floor(AXIS_W + step * (i - 1))
    f.days[i]:ClearAllPoints()
    f.days[i]:SetWidth(math.floor(step))
    f.days[i]:SetPoint("TOPLEFT", f, "TOPLEFT", left, zero - 2)
    f.days[i]:SetText(tostring(day))
    hit:ClearAllPoints()
    hit:SetPoint("TOPLEFT", f, "TOPLEFT", left, -TITLE_H)
    hit:SetSize(math.floor(step), LABEL_H + plotH + DAYS_H)
    if point then
      hit.text = ("%d · %s"):format(day, (GC.L["sold for %s"]):format(FW.Short(point.price)))
      hit.note = shown.note
    elseif model.off[i] then
      hit.text = ("%d · %s"):format(day, GC.L["off the scale"])
      hit.note = GC.L["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."]
    else
      hit.text = ("%d · %s"):format(day, GC.L["no sales"])
      hit.note = nil
    end
  end
  f:Show()
  return true
end

-- SELL's dock: the chart of the item POST lists next, against YOUR PRICE, right of the item's words
-- and left of the controls (UI/Sell/PostPanel.lua's fitItem asks for its room). The item's words
-- keep ITEM_MIN: in a narrow window the chart is the one that goes.
local UI = GC.SellUI
if UI and UI.PostPanel then
  local Week = {}
  UI.PostPanel.Week = Week
  -- The chart's widest, its height, the gap left of it, and what the words keep.
  local CHART_W, CHART_H, GAP, ITEM_MIN = 300, 82, 16, 230
  Week.CHART_H, Week.ITEM_MIN = CHART_H, ITEM_MIN

  function Week.Build(c) c.weekChart = WU.Build(c) end

  function Week.Hide(c)
    c.weekDrawn = nil
    if c.weekChart then c.weekChart:Hide() end
  end

  --- What the dock's item `p` would be drawn with at `unit`, the price POST lists at: nil for a
  -- version with a suffix, which has no week of its own, or with no week or no price.
  function Week.Paint(c, p, unit)
    local week = p and not p.variantKind and type(unit) == "number" and unit > 0 and GC.Data.ForeverWeek
      and GC.Data.ForeverWeek(p.itemID) or nil
    c.weekDrawn = week and { week = week, base = unit, goodFrom = unit, soft = GC.Kit.Tokens.color.text3,
      verdict = true, note = GC.L["Green: that day it sold for your price or more."] } or nil
  end

  --- The room the chart takes left of the controls, which stop `right` from the dock's right edge,
  -- with its gap; `left`, where the item's words start. 0 when there is nothing to draw or not the
  -- room for it beside them.
  function Week.Room(c, right, left)
    if not (c.weekDrawn and c.weekChart) then
      if c.weekChart then c.weekChart:Hide() end
      return 0
    end
    local width = math.min(CHART_W, (c:GetWidth() or 0) - right - left - ITEM_MIN - GAP)
    if not WU.Paint(c.weekChart, c.weekDrawn, width, CHART_H) then return 0 end
    return width + GAP
  end

  --- Sets the chart's right edge `right` from the dock's and its middle `mid` up from its bottom.
  function Week.Place(c, right, mid)
    if not (c.weekChart and c.weekChart:IsShown()) then return end
    c.weekChart:ClearAllPoints()
    c.weekChart:SetPoint("RIGHT", c, "BOTTOMRIGHT", -right, mid)
  end
end
