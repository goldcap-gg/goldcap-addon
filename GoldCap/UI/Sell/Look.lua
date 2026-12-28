-- How a row of the Sell list looks: an item in one line or in two (Settings, "SELL list"; owner,
-- 2026-12-27). Both looks draw the same facts from the same widgets, so a choice changes the
-- geometry in UI.ROW and nothing a row says. The columns that only a wide list has room for (what
-- one cost, how often it sells, a lot's time left) are filled here, and so is the edge of the
-- item the dock posts.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local UI = GC.SellUI
local ROW = UI.ROW
local setColor, formatCell = UI.fmt.setColor, UI.fmt.cell
local exact = GC.SellUtil.exact

local Look = {}
UI.Look = Look

local function show(widget, on)
  if on then widget:Show() else widget:Hide() end
end
Look.Show = show

-- The faces the tab is set in, as its design is drawn (owner, 2026-12-27): names and words in Fira Sans,
-- headings and labels in its condensed bold, figures in Fira Mono. A role is one face at one size, so a
-- column is measured in what it is drawn in (UI/Sell/List.lua's FIT.width).
local FACES = {
  name = { "Semibold", 12.5 }, words = { "Label", 11.5 }, head = { "Heading", 11 },
  price = { "Num", 13, true }, figure = { "Num", 12 }, share = { "Num", 11.5 }, total = { "Num", 17, true },
  item = { "Semibold", 13.5 }, -- the bar's own
  action = { "Heading", 11.5 }, tab = { "Num", 12, true },
}
function Look.Text(parent, role)
  local face = FACES[role]
  return (Theme[face[1]] or Theme.Num)(parent, face[2], face[3])
end

-- Between the second and the third tone of the text: a figure or a word that is read, but not first.
function Look.Quiet()
  local a, b = Theme.color.fgMuted, Theme.color.fgDim
  return { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2, 1 }
end

-- An amount as this tab draws it: its coins closer together than the mono face's space leaves them.
function Look.Tight(text)
  if not Theme.GapText then return text end
  return (text:gsub("|t (%d)", "|t" .. Theme.GapText(4) .. "%1"))
end

-- The file of a small rounded shape, or the square one in a skin whose controls are square.
function Look.Round(file)
  local skins = GC.Kit.Skins
  if skins and skins.Current().radius[3] == 0 then file = file:gsub("_r%d+", "_r0") end
  return Theme.MEDIA .. file .. ".png"
end

-- An item's icon in an edge of its quality's colour, the corners of both rounded: `icon` fills all but
-- the edge's 1px. Classic keeps its own frame round a square one.
function Look.EdgeIcon(parent, icon)
  if Theme.IconFrame and Theme.IconFrame(icon, parent) then return end
  icon.edge = parent:CreateTexture(nil, "BORDER", nil, 1)
  icon.edge:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1); icon.edge:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
  icon.mask = parent.CreateMaskTexture and parent:CreateMaskTexture() or nil
  if not icon.mask then return end
  icon.mask:SetAllPoints(icon)
  icon:AddMaskTexture(icon.mask)
end
function Look.PaintIcon(icon, itemID, size)
  icon:SetSize(size - 2, size - 2)
  if not icon.edge then return end
  local file = Look.Round(size < 28 and "plaque_r6" or "plaque_r4")
  icon.edge:SetTexture(file)
  if icon.mask then icon.mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
  local quality = Theme.QualityColor and Theme.QualityColor(itemID)
  local c = quality and { quality.r, quality.g, quality.b } or Theme.color.fgDim
  icon.edge:SetVertexColor(c[1], c[2], c[3], 1)
  show(icon.edge, icon:IsShown())
end

-- H is a row's pitch, GAP of it between two rows; PAD what a wrapped name keeps above and below; LIFT
-- how far a figure and its second line stand from the row's middle, 0 where they stand side by side.
Look.SIZES = {
  dense = { DENSE = true, H = 30, PAD = 4, LIFT = 0, ICON = 22, BUTTON_H = 20 },
  two = { DENSE = false, H = 44, PAD = 5, LIFT = 9, ICON = 34, BUTTON_H = 24 },
}
-- What an item's icon and name keep in one line before the list falls back to two, by the window's width
-- alone: under it most names would wrap, and an open item panel must not change the look of the list.
Look.DENSE_NAME = 221

-- The player's choice. One line for whoever never chose.
function Look.Wanted()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return cfg and cfg.sellRows == "two" and "two" or "dense"
end

-- Puts a look on UI.ROW, which every part of the list reads as it draws (UI/Sell/List.lua's FitLook).
function Look.Wear(name)
  if ROW.look == name then return end
  ROW.look = name
  for key, value in pairs(Look.SIZES[name]) do ROW[key] = value end
end

-- The choice changed in Settings: the list is laid out and drawn again at once.
function GC.Sell.ApplyRowLook()
  local container = UI.container
  if not (container and container.header and container.scroll) then return end
  UI.List.ApplyListGeometry()
  UI.List.RenderRows()
end

function Look.IconOf(itemID)
  if not (itemID and C_Item and C_Item.GetItemIconByID) then return nil end
  local ok, texture = pcall(C_Item.GetItemIconByID, itemID)
  return ok and texture or nil
end

-- How many of the item a row stands for: what the bags hold on TO POST, what is listed on MY LOTS.
local function countOf(position, onListed)
  local count = onListed and position.listedQty or not onListed and position.bagQty or 0
  return type(count) == "number" and count > 1 and count or nil
end

-- What a name and the line under it have between the icon and the figures: `room` as the columns leave it
-- (UI/Sell/List.lua's FitLook), less what stands in it beside them.
local nameRoom
function Look.TakeRoom(room)
  nameRoom = (UI.rowWidth or 0) > 0 and room - ROW.LEFT - ROW.MARK_W - ROW.ICON - ROW.NAME_GAP or nil
end

-- The line under a name, or after it: what the row's columns do not already say. The count is on the
-- icon, as it is in the bags, and in words only where the item has no icon to write it on.
function Look.StockLine(position, onListed, paidUnit, chance)
  local parts, columns = {}, UI.List.columns or {}
  local suffix = ROW.variantSuffix(position):gsub("^%s+", "")
  if suffix ~= "" then parts[#parts + 1] = suffix end
  local bagQty, listedQty = position.bagQty or 0, position.listedQty or 0
  if bagQty > 0 and not (Look.IconOf(position.itemID) and (bagQty == 1 or not onListed)) then
    parts[#parts + 1] = (GC.L["×%d in bags"]):format(bagQty)
  end
  if listedQty > 0 then
    if not onListed then parts[#parts + 1] = (GC.L["×%d listed"]):format(listedQty)
    -- One lot with nothing sold has nothing to add to its row.
    elseif listedQty > 1 or UI.Sold.SoldQty(position) > 0 then
      parts[#parts + 1] = UI.Sold.ListedText(position, listedQty)
    end
  end
  if #parts == 0 and bagQty == 0 and listedQty == 0 then parts[1] = GC.SellViewModel.SourceText(position) end
  -- In one line there is room for neither of these: the margin is beside YOU GET, and the item's panel
  -- and tooltip say both. In two, each is said while the line still fits under the name with it: how often
  -- the item sells before what it cost, which the margin tells too.
  local function fits(...)
    local line = table.concat(parts, " · ")
    for _, more in ipairs({ ... }) do line = line .. (line ~= "" and " · " or "") .. more end
    return not nameRoom or UI.List.TextWidth("words", line) <= nameRoom
  end
  local words = not columns.sells and not ROW.DENSE and GC.Util.SellChanceText(chance, true) or nil
  if words and not fits(words) then words = nil end
  if paidUnit and not columns.cost and not ROW.DENSE then
    -- Escaped around the AMOUNT, not around the whole phrase: a translation is free to put the money
    -- anywhere in its own sentence, and only the money should light up.
    local paid = (GC.L["paid %s each"]):format(UI.fmt.moneyHex() .. formatCell(paidUnit) .. "|r")
    if fits(paid, words) then parts[#parts + 1] = paid end
  end
  if words then parts[#parts + 1] = words end
  return table.concat(parts, " · ")
end

-- When the first of a position's lots runs out, in words, and whether that is soon.
local SOON = 30 * 60
local function timeLeft(position)
  local first
  for _, lot in ipairs(position.ownedLots or {}) do
    if exact(lot.expiresAt) and (not first or lot.expiresAt < first) then first = lot.expiresAt end
  end
  local left = first and first - time()
  if not left or left <= 0 then return "-", false end
  if left < 3600 then return (GC.L["%d min"]):format(math.max(1, math.floor(left / 60 + 0.5))), left < SOON end
  return (GC.L["%d h"]):format(math.floor(left / 3600 + 0.5)), false
end

-- The widgets only these looks need, made as a row first wants them: the count over the icon and the
-- bar beside how often the item sells.
local BAR_W, BAR_H, BAR_GAP = 34, 4, 11
Look.BAR_ROOM = BAR_W + BAR_GAP -- the bar and the gap to its figure
local DOT = 7
local function pill(row, layer, c, alpha)
  local tx = row:CreateTexture(nil, layer)
  tx:SetTexture(Theme.MEDIA .. "bar.png")
  tx:SetTextureSliceMargins(2, 2, 2, 2)
  tx:SetVertexColor(c[1], c[2], c[3], alpha)
  tx:SetSize(BAR_W, BAR_H)
  return tx
end
local function ensure(row)
  if row.sellsBar then return end
  row.sellsTrack = pill(row, "ARTWORK", GC.Kit.Tokens.color.ink, 0.10)
  row.sellsBar = pill(row, "OVERLAY", Look.Quiet(), 1)
  row.sellsBar:SetPoint("LEFT", row.sellsTrack, "LEFT", 0, 0)
  row.lotDot = row:CreateTexture(nil, "ARTWORK")
  row.lotDot:SetTexture(Theme.MEDIA .. "dot.png")
  row.lotDot:SetSize(DOT, DOT)
  row.lotDot:SetPoint("CENTER", row, "LEFT", ROW.LEFT + 7, 0)
  local kit = Theme.Parts
  if kit and kit.CountText then
    row.count = kit.CountText(row, 11)
    row.count:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", -1, 1)
  end
end

--- The figures of the columns a wide list adds, and the count on the icon (Row.PaintPosition). `paidUnit`
--- and `chance` as the stock line takes them: a fact stands in one place or the other.
function Look.PaintFacts(row, position, onListed, paidUnit, chance)
  ensure(row)
  local cells = row.cells
  cells.cost:SetText(paidUnit and Look.Tight(formatCell(paidUnit)) or GC.L["no cost"])
  setColor(cells.cost, paidUnit and Look.Quiet() or Theme.color.fgDim)
  row.sellsPct = type(chance) == "number" and math.max(0, math.min(100, chance)) or nil
  cells.sells:SetText(row.sellsPct and row.sellsPct .. "%" or "-")
  setColor(cells.sells, row.sellsPct and Theme.color.fgMuted or Theme.color.fgDim)
  if onListed then
    local words, soon = timeLeft(position)
    cells.left:SetText(words)
    setColor(cells.left, soon and Theme.color.amber or Look.Quiet())
    -- The cheapest lot that is not the player's; aged, it stands dim until the walk asks again.
    cells.market:SetText(position.displayMarketUnit and Look.Tight(formatCell(position.displayMarketUnit)) or "-")
    setColor(cells.market, position.freshMarketUnit and Theme.color.fgMuted or Theme.color.fgDim)
  end
  row.countOf = countOf(position, onListed)
  -- MY LOTS: amber where a cheaper lot stands in front, green where none does.
  row.dotTone = onListed and (ROW.queuedLot(position) and Theme.color.amber or Theme.color.green) or nil
end

-- Shows those widgets on a position and puts them away on every other kind: rows are pooled. The last
-- word of Row.Style.
function Look.Sync(row, entry)
  if not row.sellsBar then return end
  local position = entry.kind == "position" and not entry.panel
  local bar = position and row.sellsPct and row.cells.sells:IsShown()
  if bar then
    row.sellsTrack:ClearAllPoints()
    row.sellsTrack:SetPoint("RIGHT", row.cells.sells, "RIGHT", -(UI.List.TextWidth("figure", row.sellsPct .. "%") + BAR_GAP), 0)
  end
  show(row.sellsTrack, bar)
  -- Nothing sold is no bar at all: a texture 0 wide is drawn at its own size. Never under its two round ends.
  local width = bar and row.sellsPct > 0 and math.max(4, math.floor(BAR_W * row.sellsPct / 100 + 0.5)) or 0
  if width > 0 then row.sellsBar:SetSize(width, BAR_H) end
  show(row.sellsBar, width > 0)
  local tone = position and row.dotTone or nil
  if tone then row.lotDot:SetVertexColor(tone[1], tone[2], tone[3], 1) end
  show(row.lotDot, tone ~= nil)
  if row.count then
    local count = position and row.icon:IsShown() and row.countOf or nil
    Theme.Parts.FitCount(row.count, count, ROW.ICON)
    show(row.count, count ~= nil)
  end
end

--- Every other item of a section on a faint ground, as DEALS draws its list (owner, 2026-12-28). By its
--- place in the list, not by the pooled row, which a scroll gives to another item.
function Look.Stripe(entries)
  local n = 0
  for _, entry in ipairs(entries) do
    if entry.kind == "position" or entry.kind == "soldOut" then
      n = n + 1
      entry.striped = n % 2 == 1
    else
      n = 0
    end
  end
end

--- A row's ground: its stripe (Look.Stripe), or the gold of the item the dock posts (`chosen`) or of the
--- open one. Under a skin that draws the client's own plate behind a row the plate stays.
function Look.Ground(row, chosen, open)
  local gold, stripe = Theme.color.gold, Theme.color.zebra
  local lit = chosen or open
  if lit then row.zebra:SetVertexColor(gold[1], gold[2], gold[3], 0.09)
  else row.zebra:SetVertexColor(stripe[1], stripe[2], stripe[3], stripe[4] or 0.035) end
  if not row.nameFrame then show(row.zebra, lit or row.striped) end
  -- Full while the wheel posts it: the item is what the player watches then, not the dock.
  if chosen then row.cardRing:SetVertexColor(gold[1], gold[2], gold[3], UI.Dock.WheelPosts() and 1 or 0.55) end
  show(row.cardRing, chosen)
end

-- A name and its line side by side on the row's middle, where they fit between `inset` and the figures;
-- answers false where they do not, and the pair is stacked and wraps as in two lines (UI/Sell/List.lua's
-- placeName). `room` is how far from the row's left edge the figures start.
local NAME_GAP = 8
function Look.NameInLine(row, room)
  local name, stock = row.cells.item, row.itemStock
  if not (name.GetUnboundedStringWidth and stock.GetUnboundedStringWidth) then return false end
  local inset = row.itemInset or 2
  local nameW, stockW = name:GetUnboundedStringWidth() or 0, stock:GetUnboundedStringWidth() or 0
  if room <= 0 or inset + nameW + (stockW > 0 and NAME_GAP + stockW or 0) > room then return false end
  name:ClearAllPoints()
  name:SetPoint("LEFT", row, "LEFT", inset, 0)
  stock:ClearAllPoints()
  stock:SetPoint("LEFT", name, "RIGHT", NAME_GAP, 0)
  return true
end

--- The list's first section, taken out of `entries` to be named in the headings' own row, over the names
--- it stands above, instead of on a line of its own (owner, 2026-12-27). Not under a picked group, whose
--- line says more than its name.
function Look.FoldFirst(entries)
  local first = entries[1]
  if not (first and first.kind == "section") or (S.group and first.section.id == "selling") then return nil end
  return table.remove(entries, 1).section
end

--- A tooltip on `owner`: a title and its lines, each wrapped.
function Look.Tip(owner, title, lines)
  if not GameTooltip then return end
  local head, body = GC.Kit.Tokens.blizzard.tipTitle, GC.Kit.Tokens.blizzard.tipBody
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:AddLine(GC.Util.ClientText(title), head[1], head[2], head[3])
  for _, line in ipairs(lines) do
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(line)), body[1], body[2], body[3], true)
  end
  GameTooltip:Show()
end

-- What SELL asks of the queue about held-back items. One whose price is only on its way is not held
-- back yet: counted, the number ran up and down with every pass of the walk.
local WAITING = { no_fresh_price = true, awaiting_answer = true }
local function walking()
  local phase = S.refresh.phase
  return phase ~= "idle" and phase ~= "done" and phase ~= "error"
end
function Look.Held()
  local held, busy = {}, walking()
  for _, skip in ipairs(S.queueSkipped or {}) do
    if type(skip.positionKey) == "string" and not (busy and WAITING[skip.reason]) then held[#held + 1] = skip end
  end
  return held
end

-- The keys of the HELD BACK section, which stays as it is while prices are coming in and while the
-- cursor is over the list: a price landing must not move a row from under the hand that is about to
-- press it. Settled again on the next draw after that, or when the player changes the list. The dock's
-- item does not go down there until the dock moves on: a price typed under its cost held it back, and the
-- dock, which walks the list in order, went on to another item under the player's hands.
local placed = { keys = {} }
function Look.HeldRows()
  local scroll = UI.container and UI.container.scroll
  local over = scroll and scroll.IsMouseOver and scroll:IsMouseOver() or false
  local anew = placed.places ~= S.rowPlaces
  if not anew and (walking() or over) then return placed.keys end
  local was, dock = placed.keys, UI.PostPanel.position
  placed.places, placed.keys = S.rowPlaces, {}
  for _, skip in ipairs(Look.Held()) do placed.keys[skip.positionKey] = true end
  if dock and dock.positionKey and not anew and not was[dock.positionKey] then placed.keys[dock.positionKey] = nil end
  return placed.keys
end

--- Whether the HELD BACK filter (UI/Sell/Toolbar.lua's button) still has something to show; off by itself
--- once nothing is held back, but not while prices are on their way.
function Look.HeldFilter()
  if UI.chips.held and #Look.Held() == 0 and not walking() then UI.chips.held = false end
  return UI.chips.held == true
end

Look.Wear("dense") -- until the tab is built and the player's choice is read (GC.Sell.Attach)
