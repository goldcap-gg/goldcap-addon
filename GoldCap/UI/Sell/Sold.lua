-- MY LOTS' sold side (Core/SoldLots.lua says what): the ring round a lot's icon with the share of it
-- sold, the SOLD SO FAR chip and its line, the SOLD OUT rows of lots sold out until their mail is
-- taken, the banner over the deck adding up what waits in the mailbox, and the quiet line under
-- it. Kept out of Row.lua and List.lua, which sit near Lua 5.1's limits: they call in here. A sold
-- row is never a position, so nothing here posts, cancels or opens anything.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local UI = GC.SellUI
local ROW = UI.ROW
local setColor, formatCell, dimHex = UI.fmt.setColor, UI.fmt.cell, UI.fmt.dimHex
local itemName, exact = GC.SellUtil.itemName, GC.SellUtil.exact
local Post = GC.SellPost

local Sold = {}
UI.Sold = Sold

-- The list entry kinds this file paints and styles (UI.List.RenderRows, Row.Style), and the ones
-- laid out as an item, a name and its stock line: a position, and a sold-out lot.
Sold.KINDS = { soldBanner = true, soldOut = true, soldFoot = true }
Sold.CARDED = { position = true, soldOut = true }

-- The ring: SEGMENTS short strokes round the icon, lit green clockwise from the top for the share
-- sold and dim for the rest, the track. Plain colour, no art: it is the same in every skin. Not drawn in
-- one line to an item, whose icon is too small for one: its line says how many have sold.
local SEGMENTS, RING_PAD = 32, 4
-- What a MY LOTS row keeps before its icon: the dot's room, which the ring's strokes reach into.
function Sold.RingPad() return ROW.MARK_W end
local BANNER_H, FOOT_H = 84, 30
-- How tall the banner and the line under the list stand, for the list's layout before they are drawn.
Sold.HEIGHT = { soldBanner = BANNER_H, soldFoot = FOOT_H }

local function green() return Theme.color.green end

local function money(amount) return "+" .. formatCell(amount) end

-- A profit as the SOLD tab writes one: "+80s" in green, "-20s" (GC.Util.Money's own hyphen-minus)
-- in the loss colour; 0 counts as no loss.
local function signed(amount) return (amount < 0 and "" or "+") .. formatCell(amount) end
local function gainColor(amount) return amount < 0 and Theme.color.red or green() end
-- A profit as a percent of what the units cost, signed as SELL's margin is ("+282%", "-15%", and
-- "-0%" for a loss under half a percent), and whether it is a loss: GC.SoldLots.Percent's
-- arithmetic. Nil when the units cost nothing.
local function percent(net, cost)
  local pct, loss = GC.SoldLots.Percent(net, cost)
  if not pct then return nil end
  return (loss and "-" or "+") .. math.abs(pct) .. "%", loss
end

-- What a chip says and how wide it is: the kit's pill where there is one, else plain words.
local function setChip(chip, text, color)
  chip:SetLabel(text, color)
  chip.goldcapText = text
  if chip.text and chip.SetWidth then
    local w = chip.text.GetUnboundedStringWidth and chip.text:GetUnboundedStringWidth() or 0
    chip:SetWidth(math.max(40, math.ceil(w) + 2 * (Theme.pad and Theme.pad.s or 8)))
  end
end

local function makeChip(parent)
  if Theme.Chip then return Theme.Chip(parent) end
  local chip = Theme.Num(parent, 11)
  function chip.SetLabel(self, text, color) self:SetText(text); setColor(self, color) end
  return chip
end

-- The widgets a row needs for its sold part, made the first time it has one (a pooled row that is
-- only ever a TO POST row or a heading makes none): the ring, the chip and the line under it. The
-- line wraps onto a second line inside its column rather than widen it: at the default window a
-- column wide enough for "one sale · 51 min ago" on one line left no room for the item's name.
local function ensure(row)
  if row.soldNote then return end
  row.soldNote = UI.Look.Text(row, "words")
  row.soldNote:SetJustifyH("RIGHT")
  row.soldNote:SetWordWrap(true)
  row.soldNote:Hide()
  row.soldChip = makeChip(row)
  row.soldChip:Hide()
  local ring = { segments = {} }
  for i = 1, SEGMENTS do
    local seg = row:CreateTexture(nil, "OVERLAY")
    seg:SetSize(2, 4)
    if seg.SetRotation then seg:SetRotation(-(i - 0.5) / SEGMENTS * 2 * math.pi) end
    seg:Hide()
    ring.segments[i] = seg
  end
  ring.check = row:CreateTexture(nil, "OVERLAY")
  ring.check:SetSize(14, 14)
  ring.check:SetPoint("CENTER", row.icon, "BOTTOMRIGHT", -1, 1)
  ring.check:Hide()
  row.soldRing = ring
end

-- The strokes round the icon at the size the look gives it.
local function placeRing(row, ring)
  if ring.around == ROW.ICON then return end
  ring.around = ROW.ICON
  local radius = ROW.ICON / 2 + RING_PAD - 1.5
  for i, seg in ipairs(ring.segments) do
    local angle = (i - 0.5) / SEGMENTS * 2 * math.pi
    seg:ClearAllPoints()
    seg:SetPoint("CENTER", row.icon, "CENTER", radius * math.sin(angle), radius * math.cos(angle))
  end
end

-- `share` 0..1 lit, or nil for no ring; `done` puts the check mark on (sold out).
local function paintRing(row, share, done)
  local ring = row.soldRing
  if not ring then return end
  row.soldShare, row.soldDone = share, done or nil
  if share == nil then return end
  placeRing(row, ring)
  local lit = math.floor(share * SEGMENTS + 0.5)
  if share > 0 and lit == 0 then lit = 1 end
  local g, track = green(), Theme.color.fgDim
  for i, seg in ipairs(ring.segments) do
    if i <= lit then seg:SetColorTexture(g[1], g[2], g[3], 1)
    else seg:SetColorTexture(track[1], track[2], track[3], 0.35) end
  end
  if done and Theme.SetIcon then Theme.SetIcon(ring.check, "check", g) end
end

-- "one sale · 51 min ago", "3 sales", "nothing yet".
local function salesLine(sales, soldAt)
  if (sales or 0) == 0 then return GC.L["nothing yet"] end
  local words = sales == 1 and GC.L["one sale"] or (GC.L["%d sales"]):format(sales)
  local ago = GC.SoldLots.Ago(soldAt, time())
  return ago and (words .. " · " .. ago) or words
end

--- The sold side of MY LOTS this render (GC.SoldLots.Summary over S.soldLots), narrowed to the
-- group the GROUPS row picked, with what the sold units cost from this character's open purchase
-- batches, the ones GC.Acquisitions.ReconcileSale will book the sales against, and after them what
-- it bought on another computer (GC.SiteLots.Costing). Kept for the rows to read; nil off MY LOTS.
function Sold.Summarize(onLots)
  if not (onLots and GC.SoldLots) then
    Sold.summary = nil
    return nil
  end
  local costing
  if #(S.soldLots or {}) > 0 and GC.Acquisitions and GC.Acquisitions.GetActive then
    local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
    local batches = context and (GC.SiteLots and GC.SiteLots.Costing(context, { S.soldLots or {}, S.ownedLots or {}, S.bagStock or {} })
      or GC.Acquisitions.GetActive(context)) or {}
    costing = { batches = batches, now = time() }
  end
  Sold.summary = GC.SoldLots.Summary(S.soldLots or {}, S.ownedLots or {},
    S.group and GC.Sell.InPickedGroup or nil, costing)
  return Sold.summary
end

--- How many sold rows the owned list holds: the badge on the MY LOTS deck button.
function Sold.Count()
  return GC.SoldLots and GC.SoldLots.Summary(S.soldLots or {}, S.ownedLots or {}).sales or 0
end

--- MY LOTS' line about a lot under its name: "28 of 48 sold · 20 left", or "48 listed · none sold yet".
-- The units of a still-listed position sold under its earlier auctions (SoldLots' byPosition).
local function earlierPart(position)
  local byPosition = Sold.summary and Sold.summary.byPosition or {}
  return type(position) == "table" and byPosition[position.positionKey] or nil
end

--- What a still-listed position has sold: its live lots' sold parts and its earlier lots'.
function Sold.SoldQty(position)
  local earlier = earlierPart(position)
  return (position.soldQty or 0) + (earlier and earlier.soldQty or 0)
end

--- Whether a lot still up has sold a part of itself (UI/Sell/List.lua's SOLD SO FAR).
function Sold.InParts()
  for _, position in ipairs(S.positions) do
    if (position.listedQty or 0) > 0 and Sold.SoldQty(position) > 0 then return true end
  end
  return false
end

function Sold.ListedText(position, listedQty)
  local sold = Sold.SoldQty(position)
  if sold > 0 then return (GC.L["%d of %d sold · %d left"]):format(sold, listedQty + sold, listedQty) end
  return (GC.L["%d listed · none sold yet"]):format(listedQty)
end

--- A live position's sold part on MY LOTS (Row.PaintPosition): its ring, SOLD SO FAR's chip and
-- the line under it, from the summary's sold rows of the position's lots.
function Sold.PaintLive(row, position)
  ensure(row)
  local net, sales, soldAt = nil, 0, nil
  local byAuction = Sold.summary and Sold.summary.byAuction or {}
  for _, lot in ipairs(position.ownedLots or {}) do
    local part = byAuction[lot.auctionID]
    if part then
      sales = sales + part.sales
      if part.net then net = (net or 0) + part.net end
      if part.soldAt and (not soldAt or part.soldAt > soldAt) then soldAt = part.soldAt end
    end
  end
  local earlier = earlierPart(position)
  if earlier then
    sales = sales + earlier.sales
    if earlier.net then net = (net or 0) + earlier.net end
    if earlier.soldAt and (not soldAt or earlier.soldAt > soldAt) then soldAt = earlier.soldAt end
  end
  local listed, sold = position.listedQty or 0, Sold.SoldQty(position)
  paintRing(row, listed + sold > 0 and sold / (listed + sold) or 0, false)
  row.soldChipShown = net ~= nil
  if net then
    setChip(row.soldChip, money(net), green())
    -- A list too narrow for SOLD SO FAR says it first on the row's line.
    if not (UI.List.columns or {}).sold then
      row.itemStock:SetText(GC.Util.Colored(green(), money(net)) .. " · " .. (row.itemStock:GetText() or ""))
    end
  end
  row.soldNote:SetText(salesLine(sales, soldAt))
  setColor(row.soldNote, Theme.color.fgDim)
end

local function bannerBits(row)
  if row.soldBanner then return row.soldBanner end
  local bits = { chips = {} }
  bits.title = UI.Look.Text(row, "head")
  bits.title:SetJustifyH("LEFT")
  bits.title:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -12)
  bits.big = (Theme.Heading or Theme.Label)(row, 16)
  bits.big:SetJustifyH("LEFT")
  bits.big:SetPoint("TOPLEFT", bits.title, "BOTTOMLEFT", 0, -6)
  -- The profit, under the money: as wide as the card and wrapping inside it, so a narrow window or a
  -- long language takes a second line and the card grows (Sold.Style), never a cut.
  bits.profit = Theme.Num(row, 12, true)
  bits.profit:SetJustifyH("LEFT")
  bits.profit:SetWordWrap(true)
  if bits.profit.SetMaxLines then bits.profit:SetMaxLines(0) end
  bits.profit:Hide()
  for i = 1, 2 do
    local chip = makeChip(row)
    if i == 2 then chip:SetPoint("LEFT", bits.chips[1], "RIGHT", 6, 0) end
    bits.chips[i] = chip
  end
  bits.more = UI.Look.Text(row, "words")
  bits.more:SetJustifyH("LEFT")
  bits.more:SetPoint("LEFT", bits.chips[2], "RIGHT", 8, 0)
  row.soldBanner = bits
  return bits
end

-- The banner's profit line, when it has one, from the card's own edges under the money (top points
-- only: a LEFT or RIGHT point pins one line's middle, and a wrapped line would spill), and the
-- chips under it or under the money. Answers how tall the card stands (Sold.Style).
local PROFIT_GAP, CHIP_GAP = 4, 8
local function layoutBanner(row, bits)
  local function height(fs) return fs.GetStringHeight and fs:GetStringHeight() or 0 end
  local over, extra = bits.big, 0
  if bits.profitShown then
    -- Shown before they are measured: a pooled row that was another kind had them hidden (Sold.Sync).
    bits.title:Show(); bits.big:Show(); bits.profit:Show()
    local y = 12 + height(bits.title) + 6 + height(bits.big) + PROFIT_GAP
    bits.profit:ClearAllPoints()
    bits.profit:SetPoint("TOPLEFT", row, "TOPLEFT", 14, -y)
    bits.profit:SetPoint("TOPRIGHT", row, "TOPRIGHT", -14, -y)
    -- Set again at the width just anchored: a FontString lays its lines out when its text is set.
    bits.profit:SetText(bits.profit:GetText() or "")
    over, extra = bits.profit, PROFIT_GAP + math.ceil(height(bits.profit))
  end
  bits.chips[1]:ClearAllPoints()
  bits.chips[1]:SetPoint("TOPLEFT", over, "BOTTOMLEFT", 0, -CHIP_GAP)
  return BANNER_H + extra
end

-- What the banner says of the profit: "+3g 20s profit" when every sale's cost is known, "+3g 20s
-- profit on 2 of 3 sales" when only some are, nil when none is.
local function bannerProfit(summary)
  if summary.profit == nil then return nil end
  local words = summary.profitSales >= summary.sales and (GC.L["%s profit"]):format(signed(summary.profit))
    or (GC.L["%s profit on %d of %d sales"]):format(signed(summary.profit), summary.profitSales, summary.sales)
  local pct = summary.profitCost and percent(summary.profit + summary.profitCost, summary.profitCost)
  return pct and (words .. " · " .. pct) or words
end

local function footBits(row)
  if row.soldFoot then return row.soldFoot end
  local bits = {}
  bits.left = UI.Look.Text(row, "words")
  bits.left:SetJustifyH("LEFT")
  bits.left:SetPoint("LEFT", row, "LEFT", 14, 0)
  bits.right = UI.Look.Text(row, "words")
  bits.right:SetJustifyH("RIGHT")
  bits.right:SetPoint("RIGHT", row, "RIGHT", -14, 0)
  row.soldFoot = bits
  return bits
end

-- How wide SOLD SO FAR must be, by `width(role, text)` (UI/Sell/List.lua's FIT.width): for a chip of up
-- to 999g, and in two lines to an item for the line under it, the sales and the time side by side (in one
-- line the chip stands alone). A window without the room sheds the column (DECK_SHED).
function Sold.Need(width)
  local most = math.max(width("words", GC.L["nothing yet"]), width("head", "+" .. formatCell(9999999)) + 16)
  if ROW.DENSE then return most end
  for _, sales in ipairs({ GC.L["one sale"], (GC.L["%d sales"]):format(99) }) do
    for _, ago in ipairs({ (GC.L["%d min ago"]):format(59), (GC.L["%d h ago"]):format(99) }) do
      most = math.max(most, width("words", sales .. " · " .. ago))
    end
  end
  return most
end

-- The search box, as it narrows every row: a plain substring of the lower-cased name.
local function matches(name)
  return not UI.chips.search or tostring(name or ""):lower():find(UI.chips.search, 1, true) ~= nil
end

-- A sold item's name: the sold row's own (a suffixed piece's), else the one its position was shown
-- under this session, else the item's.
local function soldName(item)
  return item.itemName or S.knownNames[item.positionKey] or itemName(item.itemID)
end

--- The MY LOTS entries for the sold side, around `entries` (the live rows, already built):
-- the banner first, then the SOLD OUT heading and its rows, then the quiet line.
function Sold.PushEntries(entries)
  local summary = Sold.summary
  if not summary or summary.sales == 0 then return entries end
  local out = { { kind = "soldBanner", position = { itemID = 0 }, summary = summary } }
  for _, entry in ipairs(entries) do out[#out + 1] = entry end
  local shown = {}
  for _, sold in ipairs(summary.soldOut) do
    local name = soldName(sold)
    if matches(name) then
      shown[#shown + 1] = { kind = "soldOut", sold = sold,
        position = { itemID = sold.itemID, itemName = name, positionKey = sold.positionKey } }
    end
  end
  if #shown > 0 then
    out[#out + 1] = { kind = "section", position = shown[1].position,
      section = { id = "soldOut", positions = shown } }
    for _, entry in ipairs(shown) do out[#out + 1] = entry end
  end
  local lines = {}
  for _, position in ipairs(S.positions) do
    for _, lot in ipairs(position.ownedLots or {}) do
      lines[#lines + 1] = { qty = lot.quantity, unit = lot.unitPrice, position = position }
    end
  end
  out[#out + 1] = { kind = "soldFoot", position = { itemID = 0 }, listedNet = (GC.SellPositions.Proceeds(lines)) }
  return out
end

--- Fills one of this file's entries (UI.List.RenderRows), before Row.Style lays it out.
function Sold.Paint(row, entry)
  row.action:Hide()
  if entry.kind == "soldOut" then
    ensure(row)
    local sold = entry.sold
    local named = Theme.WithQuality and Theme.WithQuality(entry.position.itemName, sold.itemID)
      or entry.position.itemName
    row.cells.item:SetText(named)
    -- With what the units cost known, the profit leads on the chip and the line keeps what the sale
    -- brought, what the units cost and the profit as a percent of that, in the chip's colour (the
    -- player again: "it would be nice to see the paid 4g 3s on these"); without it the row is as it
    -- always was, the money after the cut on the chip.
    -- The gold is an hour on its way (a sold row's countdown): until then the line says when it lands.
    local profit, arrives = sold.profit, GC.SoldLots.Arrives(sold.deliverAt, time())
    if profit then
      local pct, loss = percent(sold.net, sold.cost)
      local paid = formatCell(sold.cost)
        .. (pct and (" (" .. GC.Util.Colored(loss and Theme.color.red or green(), pct) .. ")") or "")
      row.itemStock:SetText(arrives
        and (GC.L["all %d sold for %s · paid %s · money arrives in %d min"]):format(sold.soldQty, formatCell(sold.net),
          paid, arrives)
        or (GC.L["all %d sold for %s · paid %s · money in your mailbox"]):format(sold.soldQty, formatCell(sold.net), paid))
    else
      row.itemStock:SetText(arrives and (GC.L["all %d sold · money arrives in %d min"]):format(sold.soldQty, arrives)
        or (GC.L["all %d sold · money in your mailbox"]):format(sold.soldQty))
    end
    paintRing(row, 1, true)
    row.soldChipShown = profit ~= nil or sold.net ~= nil
    if profit then setChip(row.soldChip, signed(profit), gainColor(profit))
    elseif sold.net then setChip(row.soldChip, money(sold.net), green()) end
    row.soldNote:SetText(salesLine(sold.sales, sold.soldAt))
    setColor(row.soldNote, Theme.color.fgDim)
  elseif entry.kind == "soldBanner" then
    local summary, bits = entry.summary, bannerBits(row)
    bits.title:SetText(summary.sales == 1 and GC.L["SINCE YOU LAST LOOKED · 1 SALE"]
      or (GC.L["SINCE YOU LAST LOOKED · %d SALES"]):format(summary.sales))
    setColor(bits.title, Theme.color.fgDim)
    if GC.SoldLots.Arrives(summary.deliverAt, time()) then
      bits.big:SetText(summary.net and (GC.L["%s on its way to your mailbox"]):format(money(summary.net))
        or GC.L["On its way to your mailbox"])
    else
      bits.big:SetText(summary.net and (GC.L["%s waiting in your mailbox"]):format(money(summary.net))
        or GC.L["Waiting in your mailbox"])
    end
    setColor(bits.big, green())
    local profit = bannerProfit(summary)
    bits.profitShown = profit ~= nil
    bits.profit:SetText(profit or "")
    if profit then setColor(bits.profit, gainColor(summary.profit)) end
    for i, chip in ipairs(bits.chips) do
      local item = summary.chips[i]
      bits.chips[i].goldcapShown = item ~= nil
      if item then setChip(chip, soldName(item) .. "  " .. money(item.net), green()) end
    end
    bits.more:SetText(summary.more > 0 and (GC.L["+%d more"]):format(summary.more) or "")
    setColor(bits.more, Theme.color.fgDim)
    bits.height = layoutBanner(row, bits)
  else
    local bits = footBits(row)
    bits.left:SetText(entry.listedNet and (GC.L["STILL ON THE AH %s after the 5%% cut"]):format(
      formatCell(entry.listedNet)) or "")
    setColor(bits.left, Theme.color.fgDim)
    bits.right:SetText(dimHex() .. GC.L["Sold-out lots leave once you open the mail"] .. "|r")
  end
end

--- The look of this file's kinds (Row.Style's branch for them): a sold-out lot is a row like a
-- position's, dimmed, with no button; the banner a green-washed card; the footer bare.
function Sold.Style(row, entry)
  row.spine:Hide(); row.well:Hide()
  row.subItem:Hide(); row.sectionLabel:Hide(); row.sectionRule:Hide()
  row.action:Hide()
  if entry.kind == "soldOut" then
    row.zebra:Show()
    row.striped = entry.striped
    UI.Look.Ground(row, false, false)
    row.cells.item:Show(); row.itemStock:Show()
    local icon = UI.Look.IconOf(entry.position.itemID)
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", row, "LEFT", ROW.LEFT + Sold.RingPad() + 1, 0)
    row.itemInset = ROW.LEFT + Sold.RingPad() + (icon and ROW.ICON + ROW.NAME_GAP or 0)
    if icon then row.icon:SetTexture(icon); row.icon:Show() else row.icon:Hide() end
    UI.Look.PaintIcon(row.icon, entry.position.itemID, ROW.ICON)
    if row.SetAlpha then row:SetAlpha(0.6) end
    return
  end
  row.icon:Hide(); row.cells.item:Hide(); row.itemStock:Hide()
  row.itemInset = 2
  if entry.kind == "soldBanner" then
    local g = green()
    row.zebra:SetVertexColor(g[1], g[2], g[3], 0.08)
    -- The glass edge again: a pooled row may have been the dock's item, whose edge is gold.
    local edge = Theme.color.border
    row.cardRing:SetVertexColor(edge[1], edge[2], edge[3], edge[4] or 0.075)
    row.zebra:Show(); row.cardRing:Show()
    -- Taller by the profit line when it has one (layoutBanner, run as it was painted).
    row.fitHeight = row.soldBanner and row.soldBanner.height or BANNER_H
  else
    row.zebra:Hide(); row.cardRing:Hide()
    row.fitHeight = FOOT_H
  end
end

--- Whether a row leaves a figure's column out (UI/Sell/List.lua's LayoutCells): a lot sold out has no
-- price and no time left, and its line takes their room, up to the chip.
function Sold.Skips(row, key)
  if row.kind ~= "soldOut" or key == "action" or key == "sold" then return false end
  return key ~= "listed" or (UI.List.columns or {}).sold == true
end

local function shown(widget, on)
  if not widget then return end
  if on then widget:Show() else widget:Hide() end
end

--- Shows this file's widgets on the rows they belong to and puts them away on every other: rows
-- are pooled, and a row that was a sold-out lot last render may be a heading now. The last word of
-- Row.Style, for every kind.
function Sold.Sync(row, entry)
  local kind = entry.kind
  local live = kind == "position" and not entry.panel and Sold.summary ~= nil
    and (entry.position.listedQty or 0) > 0
  local soldSide = live or kind == "soldOut"
  -- The column a narrow window sheds (UI/Sell/List.lua's DECK_SHED) takes its chip and line with it.
  local column = soldSide and row.cells.sold:IsShown()
  -- In one line to an item, the chip or, with nothing sold, the line alone.
  shown(row.soldNote, column and not (ROW.DENSE and row.soldChipShown))
  -- The chip stands where SOLD SO FAR's figure would, its line under it (List.lua's SECOND_LINE). A lot
  -- sold out has no price and no button: without the column its chip stands where they would.
  local at = column and row.cells.sold or kind == "soldOut" and row.cells.listed or nil
  shown(row.soldChip, at ~= nil and row.soldChipShown)
  if at and row.soldChip then
    row.soldChip:ClearAllPoints()
    row.soldChip:SetPoint("RIGHT", at, "RIGHT", 0, not column and -ROW.LIFT or ROW.DENSE and 0 or 3)
  end
  if column then
    row.soldNote:ClearAllPoints()
    if ROW.DENSE then
      row.soldNote:SetPoint("LEFT", row.cells.sold, "LEFT", 0, 0)
      row.soldNote:SetPoint("RIGHT", row.cells.sold, "RIGHT", 0, 0)
    else
      -- Hung from the middle of the row down, so a second line grows down the row, clear of the chip and
      -- of the row's hairline.
      row.soldNote:SetPoint("TOPLEFT", row.cells.sold, "LEFT", 0, 1 - ROW.LIFT)
      row.soldNote:SetPoint("TOPRIGHT", row.cells.sold, "RIGHT", 0, 1 - ROW.LIFT)
    end
  end
  local ring = row.soldRing
  if ring then
    local share = soldSide and not ROW.DENSE and row.soldShare or nil
    for _, seg in ipairs(ring.segments) do shown(seg, share ~= nil and row.icon:IsShown()) end
    shown(ring.check, kind == "soldOut" and row.soldDone and row.icon:IsShown() and Theme.SetIcon ~= nil)
  end
  local banner = row.soldBanner
  if banner then
    shown(banner.title, kind == "soldBanner"); shown(banner.big, kind == "soldBanner")
    shown(banner.profit, kind == "soldBanner" and banner.profitShown)
    shown(banner.more, kind == "soldBanner")
    for _, chip in ipairs(banner.chips) do shown(chip, kind == "soldBanner" and chip.goldcapShown) end
  end
  if row.soldFoot then shown(row.soldFoot.left, kind == "soldFoot"); shown(row.soldFoot.right, kind == "soldFoot") end
end

-- MY LOTS' Cancel lot, on every row with a lot up (owner, 2026-12-11). The press is the decision: it
-- cancels one lot at once, with no panel and no second press. The row stays where it is, its button
-- turning, until the auction house answers: gone at the press, it left the next press refused with
-- nothing on screen to say why.

-- Whether a cancel of one of the position's lots is on its way.
function ROW.cancelBusy(position)
  for _, lot in ipairs(position.ownedLots or {}) do
    if GC.Sell.CancelPending(lot.auctionID) then return true end
  end
  return false
end

-- The lot the press takes: the one the cancel queue would, else the dearest the player has up, the
-- last of them to sell. nil with nothing up, or where the cancel's own checks would refuse
-- (Post.PrepareCancel's BuildRepostPlan).
function ROW.cancelLot(position)
  local best = ROW.queuedLot(position)
  if best or position.unresolved or position.invalid or position.protectedAction == false then return best end
  for _, lot in ipairs(position.ownedLots or {}) do
    if exact(lot.auctionID) and exact(lot.unitPrice) and not GC.Sell.CancelPending(lot.auctionID)
        and (not best or lot.unitPrice > best.unitPrice) then best = lot end
  end
  return best
end

function ROW.cancelNow(row)
  local entry = ROW.cancelLot(row.position)
  if not entry or ROW.cancelBusy(row.position) then return end
  if Post.CancelTooSoon() then
    GC.SellJournal.Note("cancel-press", entry.auctionID, "too-soon")
    return
  end
  Post.DropArm()
  UI.Dock.OnRepostClick(row, entry.auctionID, "row")
  local sent = Post.CancelSent(true)
  -- A question still open elsewhere (a post's Confirm, a cost's removal) holds every render.
  Post.WalkAway()
  if not sent then
    GC.SellJournal.Note("cancel-press", entry.auctionID, "refused")
    Post.FlushDeferredRender()
  end
  UI.Dock.PaintCancelButton()
end

-- The button's lettering: light where GoldCap says the cancel is worth it, quiet on a HOLDING row,
-- which only allows it (owner, 2026-12-28); red on a lot in the item's panel.
function ROW.cancelInk(position)
  if not position then return Theme.color.red end
  return ROW.queuedLot(position) and Theme.color.fg or UI.Look.Quiet()
end

-- A row's Cancel lot over the cancels on their way: turning while its own is, dim while the client
-- holds one back (the next would throw it out), else lit. Painted with the row (List.Bind) and
-- whenever a cancel moves on (Dock's paintCancelButton), never ahead of a press's protected call.
function ROW.paintCancel(row)
  local action = row.action
  local ours = row.kind == "position" and action.helpKey == "Cancel lot"
  local state = ours and (ROW.cancelBusy(row.position) and "busy" or Post.CancelHeld() and "held") or nil
  if row.cancelState == state then return end
  row.cancelState = state
  if action.SetBusy then action:SetBusy(state == "busy") end
  if state then action:Disable() else action:Enable() end
  if not ours then return end
  action:SetLabel(state == "busy" and "…" or GC.L["Cancel"])
  if not state and action.text and action.text.SetTextColor then
    local ink = ROW.cancelInk(row.position)
    action.text:SetTextColor(ink[1], ink[2], ink[3], 1)
  end
end

function ROW.paintCancels()
  for _, row in ipairs(UI.rows) do
    if row.action and row.IsShown and row:IsShown() then ROW.paintCancel(row) end
  end
end
