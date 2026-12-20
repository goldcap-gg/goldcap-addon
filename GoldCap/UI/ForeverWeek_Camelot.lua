local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not. Draws the last 7
-- days' sale prices as columns (Core/ForeverWeek.lua works them out): in the buy window's receipt
-- (UI/SniperInspector.lua) and on a SELL row (UI/Sell/Row.lua, List.lua). Each of those looks for what
-- this file sets and draws nothing when it is nil, which it always is on retail.
--
-- Plain colour textures and text, as CHEAPEST LISTINGS is drawn. Nothing here buys, posts or asks the
-- auction house anything.
GC.ForeverWeekUI = {}
local WU = GC.ForeverWeekUI
local FW = GC.ForeverWeek

-- The window's chart, top down: its title, room for a label over the highest column, the columns, the
-- days. The columns take what height the panel has left, between these two.
local TITLE_H, LABEL_H, DAYS_H = 14, 10, 11
WU.MIN_H, WU.MAX_H = TITLE_H + LABEL_H + 24 + DAYS_H, TITLE_H + LABEL_H + 60 + DAYS_H
-- Right of the columns: the price they start at.
local GUTTER, BAR_MAX, DASHES = 46, 24, 24
-- A SELL row's.
local ROW_W, ROW_H, ROW_BAR, ROW_DASHES = 70, 28, 7, 10

local function colour(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

local function tone(name)
  local K = GC.Kit.Tokens.color
  return name == "profit" and K.profit or name == "loss" and K.loss or K.text3
end

local function dashes(parent, count)
  local out = {}
  for i = 1, count do
    out[i] = GC.Theme.Solid(parent, "OVERLAY", GC.Kit.Tokens.color.gold)
    out[i]:SetHeight(1)
  end
  return out
end

-- The columns and the dashed line they start at, inside `frame`: `x` and `y` the plot's top left.
local function plot(frame, model, x, y, width, height, barMax)
  local step = width / FW.DAYS
  local barW = math.max(2, math.min(barMax, math.floor(step) - 3))
  local base = y - math.floor(model.baseAt * height + 0.5)
  for i = 1, FW.DAYS do
    local bar, texture = model.bars[i], frame.bars[i]
    texture:ClearAllPoints()
    if bar then
      local c = tone(bar.tone)
      texture:SetColorTexture(c[1], c[2], c[3], 0.9)
      texture:SetSize(barW, math.max(1, math.floor(bar.share * height + 0.5)))
      texture:SetPoint(bar.up and "BOTTOMLEFT" or "TOPLEFT", frame, "TOPLEFT",
        math.floor(x + step * (i - 0.5) - barW / 2), base)
      texture:Show()
    else
      texture:Hide()
    end
  end
  local gap = width / #frame.dashes
  for i, dash in ipairs(frame.dashes) do
    dash:ClearAllPoints()
    dash:SetWidth(math.max(1, math.floor(gap) - 3))
    dash:SetPoint("TOPLEFT", frame, "TOPLEFT", math.floor(x + (i - 1) * gap), base)
  end
  return step, base
end

-- A day's tooltip: its date, what the item sold for, and what the colours mean.
local function dayTooltip(self)
  if not (GameTooltip and self.text) then return end
  local soft = GC.Kit.Tokens.blizzard.tipSoft
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(GC.Util.ClientText(self.text), 1, 1, 1, 1, true)
  GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(
    GC.L["Green: that day's price covers this lot and the auction house's 5%."])), soft[1], soft[2], soft[3], true)
  GameTooltip:Show()
end

--- The window's chart, hidden, inside the receipt's block.
function WU.Build(parent)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local f = CreateFrame("Frame", nil, parent)
  f:Hide()
  f.title = T.Heading(f, 10)
  f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -2)
  colour(f.title, K.text3)
  f.change = T.Label(f, 10)
  f.change:SetJustifyH("RIGHT")
  f.change:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
  f.bars, f.days, f.hits, f.labels = {}, {}, {}, {}
  for i = 1, FW.DAYS do
    f.bars[i] = T.Solid(f, "ARTWORK", K.text3)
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
  f.dashes = dashes(f, DASHES)
  f.price = T.Num(f, 9, true)
  f.price:SetJustifyH("LEFT")
  f.price:SetWordWrap(false)
  colour(f.price, K.goldText)
  return f
end

--- Draws `shown` ({ week, base, breakEven }, UI/SniperInspector.lua's SI._Week) `width` wide and
-- `height` high, MIN_H to MAX_H. Answers whether there was anything to draw.
function WU.Paint(f, shown, width, height)
  local model = shown and FW.Bars(shown.week, shown.base, shown.breakEven)
  if not model then
    f:Hide()
    return false
  end
  local K = GC.Kit.Tokens.color
  local plotH = height - TITLE_H - LABEL_H - DAYS_H
  f:SetSize(width, height)
  f.title:SetText(GC.L["LAST 7 DAYS"])
  local text, warn = FW.ChangeText(FW.Change(shown.week))
  f.change:SetText(text or "")
  colour(f.change, warn and K.loss or K.text2)
  local top = -(TITLE_H + LABEL_H)
  local step, base = plot(f, model, 0, top, width - GUTTER, plotH, BAR_MAX)
  for i = 1, FW.DAYS do
    local day, bar, hit = FW.DayOfMonth(shown.week.lastDay, i), model.bars[i], f.hits[i]
    local x = math.floor(step * (i - 1))
    f.days[i]:ClearAllPoints()
    f.days[i]:SetWidth(math.floor(step))
    f.days[i]:SetPoint("TOPLEFT", f, "TOPLEFT", x, top - plotH - 2)
    f.days[i]:SetText(tostring(day))
    hit:ClearAllPoints()
    hit:SetPoint("TOPLEFT", f, "TOPLEFT", x, -TITLE_H)
    hit:SetSize(math.floor(step), LABEL_H + plotH + DAYS_H)
    hit.text = ("%d · %s"):format(day, bar and (GC.L["sold for %s"]):format(FW.Short(bar.price)) or GC.L["no sales"])
  end
  -- What the dearest day and the newest one were over or under the price.
  for n, i in ipairs({ model.last, model.top }) do
    local label, bar = f.labels[n], model.bars[i]
    if n == 2 and i == model.last then
      label:Hide()
    else
      label:ClearAllPoints()
      label:SetPoint("BOTTOM", f, "TOPLEFT", math.floor(step * (i - 0.5)),
        base + (bar.up and math.floor(bar.share * plotH + 0.5) or 0) + 1)
      label:SetText((bar.gap >= 0 and "+" or "-") .. FW.Short(bar.gap))
      label:Show()
    end
  end
  f.price:ClearAllPoints()
  f.price:SetPoint("LEFT", f, "TOPLEFT", width - GUTTER + 5, base)
  f.price:SetText(FW.Short(shown.base))
  f:Show()
  return true
end

-- SELL. The column is there only while the payload carries the week.
local UI = GC.SellUI
if UI then
  function UI.WeekOn()
    return GC.Data.ForeverWeekKnown ~= nil and GC.Data.ForeverWeekKnown()
  end

  --- A TO POST row's columns against the price it would post at, in one quiet colour: over or under
  -- that price is neither good nor bad to a seller.
  function UI.PaintWeek(row, position, unit)
    local week = GC.Data.ForeverWeek and GC.Data.ForeverWeek(position.itemID) or nil
    local model = week and FW.Bars(week, unit) or nil
    if not model then return end -- List.ClearCells hid the last row's
    local f = row.week
    if not f then
      f = CreateFrame("Frame", nil, row)
      f:SetSize(ROW_W, ROW_H)
      f:SetPoint("LEFT", row.cells.week, "LEFT", 0, 0)
      f.bars = {}
      for i = 1, FW.DAYS do f.bars[i] = GC.Theme.Solid(f, "ARTWORK", GC.Kit.Tokens.color.text3) end
      f.dashes = dashes(f, ROW_DASHES)
      row.week = f
    end
    -- The cell is what the frame hangs off: a space keeps its line's height.
    row.cells.week:SetText(" ")
    plot(f, model, 0, 0, ROW_W, ROW_H, ROW_BAR)
    f:Show()
  end
end
