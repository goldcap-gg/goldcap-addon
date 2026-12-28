-- The Sell list: the deck on screen, row by row. List.RenderRows builds the entries for the deck --
-- its MY LOTS sections, the stock waiting for the auction house, and for the
-- open position the inspector's lines -- binds each to a pooled row (UI/Sell/Row.lua) and places it
-- in the list or in the inspector. Also the columns and their headings, each sized to fit its
-- words in every language. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local Bags, Walk = GC.SellBags, GC.SellWalk
local exact, itemName = GC.SellUtil.exact, GC.SellUtil.itemName
local UI = GC.SellUI
local List = UI.List
local COLUMNS, ROW, DR, INSP = UI.COLUMNS, UI.ROW, UI.DR, UI.INSP
local setColor, dimHex = UI.fmt.setColor, UI.fmt.dimHex
local renderGeneration = 0

local function currentPosition(positionKey)
  for _, position in ipairs(S.positions) do
    if position.positionKey == positionKey then return position end
  end
  return nil
end

-- A row posted whole goes (owner, 2026-10-11: it stayed on as "posted" until the bags caught up,
-- unmarked, moving, and then went with a jump). It fades where it stands, then the rows under it
-- close up over its gap, in a third of a second, by their anchors (UI.List.Leave starts it), and
-- it stays off the posting deck for as long as the bags still count what went up.
do
  local FADE, CLOSE = 0.15, 0.18
  local leaving -- { key, t, gone, gapY, gapH }
  local function rowOf(key)
    for _, row in ipairs(UI.rows or {}) do
      if row:IsShown() and row.kind == "position" and not row.inPanel and row.position
          and row.position.positionKey == key then return row end
    end
  end
  -- A list row `extra` px below the place renderRows gave it.
  local function anchor(row, extra)
    local y = -(row.placedY + extra)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", row.surface, "TOPLEFT", 0, y)
    row:SetPoint("TOPRIGHT", row.surface, "TOPRIGHT", 0, y)
  end
  local function shift(extra)
    for _, row in ipairs(UI.rows or {}) do
      if row:IsShown() and not row.inPanel and row.placedY and row.surface and row.placedY >= leaving.gapY then
        anchor(row, extra)
      end
    end
  end
  local function finish()
    List.leaveDriver:SetScript("OnUpdate", nil)
    local was = leaving
    if was.gone and was.gapY then shift(0) end
    leaving = nil
    if not was.gone then List.RenderRows() end
  end
  local function step(_, elapsed)
    leaving.t = leaving.t + (elapsed or 0)
    if not leaving.gone then
      local row = rowOf(leaving.key)
      if row and leaving.t < FADE then
        if row.SetAlpha then row:SetAlpha(1 - leaving.t / FADE) end
        return
      end
      -- Faded: out of the list, and the rows under it start where they stood.
      leaving.gone, leaving.t = true, 0
      leaving.gapY, leaving.gapH = row and row.placedY, row and row:GetHeight()
      List.RenderRows()
      if not (leaving.gapY and leaving.gapH) then finish() return end
    end
    local p = math.min(1, leaving.t / CLOSE)
    shift(leaving.gapH * (1 - p) * (1 - p)) -- quick at first, settling at the end
    if p >= 1 then finish() end
  end

  -- Starts the row's going. Nothing to watch -- the tab not on screen, the row not drawn -- and it
  -- simply goes with the next render.
  function List.Leave(key)
    if leaving then finish() end
    local container = UI.container
    if not (List.leaveDriver and container and container.IsVisible and container:IsVisible()
        and rowOf(key)) then return end
    leaving = { key = key, t = 0 }
    List.leaveDriver:SetScript("OnUpdate", step)
  end

  -- Whether a posted row is going: the scroll leaves the rows where they are until it has.
  function List.Leaving() return leaving ~= nil end

  -- The posting deck less what went up whole, the row still fading kept on until it has.
  function List.DropPostedOut(filtered)
    for key, qty in pairs(S.postedOut) do
      local position = currentPosition(key)
      if not position or (position.bagQty or 0) ~= qty then S.postedOut[key] = nil end
    end
    if next(S.postedOut) == nil then return filtered end
    local kept = {}
    for _, position in ipairs(filtered) do
      local key = position.positionKey
      if not (key and S.postedOut[key]) or (leaving and leaving.key == key and not leaving.gone) then
        kept[#kept + 1] = position
      end
    end
    return kept
  end
end

-- The item name is the one column that must stay readable: every other cell is a number that also
-- lives in the tooltip or the expansion. This much is kept for it, and the columns DECK_SHED names
-- give way first.
local ITEM_MIN = 176
-- What the name keeps before a column its own stock line can say instead is drawn at all, by look: in
-- one line the stock line stands beside the name.
local ROOMY = { dense = 296, two = 228 }
local columnWidth = {}
-- Between two columns, and as little as they stand apart in a narrow list.
local GAP, GAP_LEAST = 14, 10
local columnGap = GAP

-- Which columns each deck lays out. Not cosmetics: one column set had to serve both jobs at
-- once, which is what made it eight columns wide, which is what made the shedding order reach
-- load-bearing numbers at the DEFAULT window. At 720x600 the old set dropped LISTED and then
-- COST / UNIT by arithmetic, not by bad luck -- the column this whole tab exists to answer was
-- off screen for every player who never resized. Splitting by deck is what buys the room back.
local DECK_COLUMNS = {
  post = { item = true, cost = true, sells = true, price = true, gross = true, action = true },
  -- No cost/profit on a live lot: what a listed row is asked is "what did I list at, and who
  -- is under me". Its cost basis has not changed since it was posted and is one click away in
  -- the expansion. "Who is under me" is the line beside the price, in units; the cheapest of them
  -- and how long the lot has left have columns where the list is wide enough.
  listed = { item = true, left = true, market = true, price = true, listed = true, sold = true, action = true },
}
-- What a deck gives up once squeezing every minimum still does not fit, in order: first what a wide
-- list adds (ROOMY), whose facts the stock line under a name says on TO POST and the open item's panel
-- on MY LOTS; then SOLD SO FAR, which the banner over the deck still adds up. The price, what it
-- fetches and the button never go: at the narrowest window the name still clears ITEM_MIN beside them.
local DECK_SHED = {
  post = { "sells", "cost" },
  listed = { "left", "market", "sold" },
}

-- Content-sized figure columns. FIT.need (below) answers how wide a
-- column must be to print its longest heading and second line in full in the active language
-- and font scale; shownColumns never makes a column narrower than that.
local FIT = {}

-- `width`, when the question is about another width than the list's now (List.FitLook). Answers the
-- columns shown, the ones left out, and what is left for the name.
local function shownColumns(width)
  width = width or INSP.listWidth()
  local deck = (S.filterMode == "listed" or S.filterMode == "cancelqueue") and "listed" or "post"
  local inDeck = DECK_COLUMNS[deck]
  local dropped = {}
  columnWidth = {}
  -- A column this deck does not carry is DROPPED, not merely absent from `shown`: layoutCells
  -- hides exactly what `dropped` names, and a pooled row that drew the column on the other deck
  -- last render would otherwise keep painting it here forever.
  for _, column in ipairs(COLUMNS) do
    if not inDeck[column.key] then dropped[column.key] = true end
  end
  -- SOLD SO FAR is there once a lot still up has sold a part of itself: over gear, one to a lot, it would
  -- say "nothing yet" down the whole list.
  if deck == "listed" and not UI.Sold.InParts() then dropped.sold = true end

  -- Each column at its design width, or squeezed to the least it reads at; never narrower than its longest
  -- words in the player's language, for which the name gives up the difference.
  local function fit(squeezed)
    columnGap = squeezed and GAP_LEAST or GAP
    for _, column in ipairs(COLUMNS) do
      if not column.flex then
        local own = ROW.DENSE and not (column.key == "action" and deck == "listed") and column.dense or column.w
        columnWidth[column.key] = math.max(squeezed and column.min or own, FIT.need(column.key, deck))
      end
    end
  end
  local function remaining()
    local total = ROW.RIGHT
    for _, column in ipairs(COLUMNS) do
      if not column.flex and not dropped[column.key] then total = total + columnWidth[column.key] + columnGap end
    end
    return width - total
  end

  fit(false)
  if width > 0 then
    -- Squeeze before giving anything up, then let go of the next of DECK_SHED, the rest at their own widths
    -- again where that leaves the name its room.
    local shed, least = DECK_SHED[deck], ROW.DENSE and UI.Look.DENSE_NAME or ITEM_MIN
    for n = 0, #shed do
      if n > 0 then dropped[shed[n]] = true end
      local optional = shed[n + 1] and shed[n + 1] ~= "sold"
      local enough = optional and ROOMY[ROW.look] or least
      fit(false)
      if remaining() >= enough then break end
      fit(true)
      if remaining() >= enough then break end
    end
  end

  local shown = {}
  for _, column in ipairs(COLUMNS) do
    if not dropped[column.key] then shown[#shown + 1] = column end
  end
  return shown, dropped, remaining()
end

-- The look this list wears: the player's (UI.Look.Wanted), but two lines to an item in a window too
-- narrow for one. By the window's width, not the list's: opening an item's panel must not re-draw every
-- row in another shape. And which columns it has now, which decides what the stock line still says.
function List.FitLook()
  local look = UI.Look.Wanted()
  UI.Look.Wear(look)
  if look == "dense" and (UI.rowWidth or 0) > 0 then
    local _, _, left = shownColumns(UI.rowWidth)
    if left < UI.Look.DENSE_NAME then UI.Look.Wear("two") end
  end
  local shown, _, room = shownColumns()
  List.columns = {}
  for _, column in ipairs(shown) do List.columns[column.key] = true end
  UI.Look.TakeRoom(room)
end

-- One hidden probe per role of UI.Look.Text: a width is measured in the face the text is drawn in.
function FIT.width(role, text)
  if not UI.container or not Theme or type(text) ~= "string" or text == "" then return 0 end
  FIT.probes = FIT.probes or {}
  local probe = FIT.probes[role]
  if not probe then
    probe = UI.Look.Text(UI.container, role)
    probe:Hide()
    FIT.probes[role] = probe
  end
  probe:SetText(text)
  return probe.GetUnboundedStringWidth and probe:GetUnboundedStringWidth() or 0
end
List.TextWidth = FIT.width
-- How wide the row's own button stands: its column, or `beside` the spinner what that word needs.
function List.ActionWidth(beside)
  local own = columnWidth.action or 66
  return beside and math.max(own, math.ceil(FIT.width("action", GC.Util.Upper(beside)) + 18)) or own
end

-- The widest figure each column has drawn, by deck: a column is never narrower than what stands in it,
-- and in one line to an item the words beside a figure start clear of the widest one, so they line up
-- down the list. It only grows while the tab is up; a row that finds a wider one (`grew`) has the list
-- laid out once more (List.Settle).
FIT.figures = { post = {}, listed = {} }
function FIT.figure(key, deck)
  FIT.least = FIT.least or FIT.width("price", UI.Look.Tight(UI.fmt.cell(999900)))
  return math.max(FIT.figures[deck][key] or 0, FIT.least)
end
function FIT.see(key, deck, cell)
  local width = math.ceil(cell.GetUnboundedStringWidth and cell:GetUnboundedStringWidth() or 0)
  if width > FIT.figure(key, deck) then
    FIT.figures[deck][key], FIT.stamp, FIT.grew = width, nil, true
  end
end
FIT.SEEN = { cost = true, market = true, price = true, gross = true, listed = true }

-- MY LOTS, as the redesign drew it. Functions on ROW rather than file locals: written when this
-- code lived in UI/SellFrame.lua, whose chunk sat at Lua 5.1's limit of 200 locals and whose renderRows
-- sat at its limit of 60 upvalues.
-- (The two key tables stand at file scope, closing brace in column 0: that is how the locale
-- contract's scanner finds where an @localised-keys table ends.)
-- @localised-keys
ROW.SECTION_TITLES = {
  undercut = "UNDERCUT %d", low = "PRICED TOO LOW %d", hold = "HOLDING %d",
  selling = "SELLING %d", held = "HELD BACK %d", notSelling = "NOT SELLING %d", soldOut = "SOLD OUT %d",
}
-- @localised-keys
ROW.SECTION_HINTS = {
  undercut = "worth cancelling", hold = "leave these alone",
  selling = "POST lists these", held = "POST passes these by. Click one to post it yourself.",
  notSelling = "Tick one to have POST list it.",
}
-- The deck in section order, and which section each position fell into.
function ROW.bySection(filtered)
  local ordered, sectionOf = {}, {}
  for _, section in ipairs(GC.SellViewModel.LotSections(filtered, S.cancelJudged or S.cancelEntries, S.lotSections)) do
    for _, position in ipairs(section.positions) do
      ordered[#ordered + 1] = position
      sectionOf[position] = section
    end
  end
  return ordered, sectionOf
end

-- TO POST, once the player keeps a selling list (GC.Sell.IsSelling): what POST lists, what of it the
-- queue holds back and comes to last (UI.Look.HeldRows), then what only its own row's Post does, each
-- in the order it came.
function ROW.bySelling(filtered)
  local selling, held = { id = "selling", positions = {} }, { id = "held", positions = {} }
  local notSelling = { id = "notSelling", positions = {} }
  local heldRows = UI.Look.HeldRows()
  for _, position in ipairs(filtered) do
    -- A row whose identity is not settled is never POST's to list, whatever was bought.
    local listable = not position.unresolved and type(position.positionKey) == "string"
    local section = not (listable and GC.Sell.IsSelling(position)) and notSelling
      or heldRows[position.positionKey] and held or selling
    section.positions[#section.positions + 1] = position
  end
  local ordered, sectionOf = {}, {}
  for _, section in ipairs({ selling, held, notSelling }) do
    for _, position in ipairs(section.positions) do
      ordered[#ordered + 1] = position
      sectionOf[position] = section
    end
  end
  return ordered, sectionOf
end

function ROW.sectionText(section)
  local hint = ROW.SECTION_HINTS[section.id]
  local text = GC.L[ROW.SECTION_TITLES[section.id]]:format(#section.positions) -- in the heading's own colour
  -- With a group picked (UI/Sell/Toolbar.lua's GROUPS row), SELLING is that group: its name over
  -- its items, and POST's walk said to stay in it.
  if section.id == "selling" and S.group then
    local gold = GC.Theme.color.goldHi or GC.Theme.color.gold
    local name = S.group == "mine" and GC.L["MY GROUPS"] or GC.Util.Upper(S.groupName or S.group)
    local walk = S.group == "mine" and GC.L["Post goes through your groups only"]
      or (GC.L["Post goes through %s only"]):format(S.groupName or S.group)
    return name .. " " .. GC.Sell._InlineColor(gold, tostring(#section.positions)), walk
  end
  return text, hint and GC.L[hint]
end

-- One column can mean two things depending on the deck, and a heading that lies is worse than
-- no heading: MARKET / UNIT is "the cheapest ask that is not mine" while you are choosing a
-- price to post at, and "who is standing under my lot" once it is posted. Same number, two
-- questions, two words for it.
-- @localised-keys
local HEADINGS_POST = {
  item = "ITEM", gross = "YOU GET", price = "PRICE",
  cost = "PAID", sells = "SELLS", listed = "LISTED", market = "MARKET / UNIT",
  profit = "PROFIT / UNIT", status = "WHAT TO DO",
}
-- @localised-keys
local HEADINGS_LISTED = {
  item = "LISTED AS", gross = "IN THE LOT", price = "PRICE",
  cost = "PAID", left = "TIME LEFT", listed = "YOU GET", market = "CHEAPEST",
  profit = "PROFIT / UNIT", status = "WHAT TO DO", sold = "SOLD SO FAR",
}

-- The widest thing a column prints besides its figure: its heading on either deck and, for the
-- two figures that carry one, the second line. The count in the stand line is FormatCount's
-- widest shape ("99.9k" -- five characters). Cached per language and font scale, the only two
-- things that change the answer.
function FIT.need(key, deck)
  local scale = Theme and Theme.Scale and Theme.Scale() or 1
  local ground = tostring(GC.L["YOU GET"]) .. "|" .. tostring(scale)
  local stamp = ground .. "|" .. tostring(deck) .. "|" .. tostring(ROW.look)
  if FIT.ground ~= ground then FIT.ground, FIT.least, FIT.figures = ground, nil, { post = {}, listed = {} } end
  if FIT.stamp ~= stamp then
    FIT.stamp, FIT.cache = stamp, {}
    local words = deck == "listed" and HEADINGS_LISTED or HEADINGS_POST
    for columnKey, word in pairs(words) do
      FIT.cache[columnKey] = FIT.width("head", GC.L[word])
    end
    local function atLeast(columnKey, width) FIT.cache[columnKey] = math.max(FIT.cache[columnKey] or 0, width) end
    -- A figure and its second line: one over the other, or side by side in one line to an item.
    local function pair(columnKey, second)
      local figure = FIT.figure(columnKey, deck)
      atLeast(columnKey, ROW.DENSE and second > 0 and figure + ROW.PAIR_GAP + second or math.max(figure, second))
    end
    -- The words by the price, on both decks.
    local count = "99.9k"
    pair("price", math.max(FIT.width("words", GC.L["first in line"]),
      FIT.width("words", (GC.L["%s ahead"]):format(count)),
      FIT.width("words", (GC.L["%s+ ahead"]):format(count)),
      FIT.width("words", (GC.L["tied with %s"]):format(count))))
    -- The margin; in two lines the words for a cost not known, too (UI/Sell/Row.lua's PaintPosition).
    local margin = FIT.width("share", "+9999%")
    if not ROW.DENSE then
      margin = math.max(margin, FIT.width("share", GC.L["no cost"]), FIT.width("share", (GC.L["no cost for %d"]):format(999)))
    end
    pair(deck == "listed" and "listed" or "gross", margin)
    atLeast("cost", math.max(FIT.figure("cost", deck), FIT.width("figure", GC.L["no cost"])))
    atLeast("market", FIT.figure("market", deck))
    local percent = FIT.width("figure", "100%")
    if percent > 0 then atLeast("sells", percent + UI.Look.BAR_ROOM) end
    atLeast("left", math.max(FIT.width("figure", (GC.L["%d min"]):format(59)), FIT.width("figure", (GC.L["%d h"]):format(48))))
    atLeast("sold", UI.Sold.Need(FIT.width)) -- its line and its chip
    for _, word in ipairs(deck == "listed" and { "Cancel", "Set cost" } or { "Post", "Confirm", "Pricing…", "Set cost" }) do
      atLeast("action", FIT.width("action", GC.Util.Upper(GC.L[word])) + 5)
    end
    -- A few pixels of air: an exactly-fitting string sits flush against its neighbour.
    for columnKey, width in pairs(FIT.cache) do
      FIT.cache[columnKey] = width > 0 and math.ceil(width + 6) or 0
    end
  end
  return FIT.cache[key] or 0
end

local function paintHeaderText(header, deck)
  local words = deck == "listed" and HEADINGS_LISTED or HEADINGS_POST
  for key, cell in pairs(header.cells) do
    local word = words[key]
    cell:SetText(word and GC.L[word] or "")
  end
  if header.fold then
    header.cells.item:SetText(header.fold.title)
    setColor(header.cells.item, header.fold.held and Theme.color.amber or Theme.color.fgDim)
  else
    setColor(header.cells.item, Theme.color.fgDim)
  end
end
List.PaintHeaderText = paintHeaderText

-- Which figure carries a second line, and the row field that line lives in.
ROW.SECOND_LINE = { price = "priceStand", gross = "grossNote", listed = "grossNote", sold = "soldNote" }
ROW.PAIR_GAP = 10 -- between a figure and its second line where they stand side by side

-- How tall a position's name and stock line stand together at the width their anchors give them,
-- both wrapped (Row.CreateRow): what the card has to hold. nil where the client cannot say.
local function blockHeight(row)
  local name, stock = row.cells.item, row.itemStock
  if not (name.GetStringHeight and stock.GetStringHeight) then return nil end
  -- Laid out again at the width just anchored, or a pooled row measures its last item's lines.
  local h, line = UI.PostPanel.Lay(name), UI.PostPanel.Lay(stock)
  if (stock:GetText() or "") ~= "" then h = h + 2 + line end
  return h > 0 and h or nil
end

-- A position's name over its stock line, the pair centred on the row with `top` the name's top
-- edge above the row's middle. Top points only: a LEFT or RIGHT point pins a FontString's middle,
-- and with it the height of one line, so a wrapped name would spill over its stock line.
local function placeName(row, right, rightLift, top)
  local cell, inset = row.cells.item, row.itemInset or 2
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", row, "LEFT", inset, top)
  cell:SetPoint("TOPRIGHT", right, "LEFT", -columnGap, top - rightLift)
  row.itemStock:ClearAllPoints()
  row.itemStock:SetWordWrap(true) -- a pooled row that was a purchase in the panel held it to one line
  row.itemStock:SetPoint("TOPLEFT", cell, "BOTTOMLEFT", 0, -2)
  row.itemStock:SetPoint("TOPRIGHT", cell, "BOTTOMRIGHT", 0, -2)
end

local function layoutCells(row)
  local right = row
  -- How far `right` itself sits above the row's centre. Every cell anchors to its neighbour,
  -- so a lifted neighbour lifts whatever hangs off it: offsets are written relative to this,
  -- or the second lifted cell in a chain lands a full row-half too high (seen in game -- the
  -- price rode up into the row above it).
  local rightLift = 0
  local cols, dropped = shownColumns()
  local deck = (S.filterMode == "listed" or S.filterMode == "cancelqueue") and "listed" or "post"
  local taken = 0 -- of the row's width, from its right edge, by the cells laid out so far
  for i = #cols, 1, -1 do
    local column, cell = cols[i], row.cells[cols[i].key]
    cell:ClearAllPoints()
    if column.flex then
      -- row.itemInset leaves room for the icon on a position row, and indents a child row so
      -- the hierarchy is carried by layout instead of by leading spaces in the string. The box
      -- this defines is shared by three mutually exclusive widgets -- this cell (a position),
      -- row.subItem (a detail/batch/lot/listing sub-row) and row.sectionLabel (a group heading)
      -- -- exactly one of which is shown per row (the kind branch in Row.Style), so all three
      -- get the same anchors rather than fighting over layout.
      -- The name sits in the upper half of the row and its stock line in the lower half; the
      -- header row and every sub-row keep the whole box, centred, because they carry one line.
      -- 8, not 7: at Theme.Scale 1.3 a 12px name is ~15.6 tall and a 10px stock line ~13, so
      -- the two boxes touch at ±7 and clear each other at ±8 inside the 32px row.
      if UI.Sold.CARDED[row.kind] and row.itemStock then
        -- In one line where both fit; else laid out once to be measured at its real width, then again
        -- centred on what it measured; the row grows to hold it (row.fitHeight, read by List.Bind).
        row.fitHeight = nil
        if not (ROW.DENSE and UI.Look.NameInLine(row, INSP.listWidth() - taken - columnGap)) then
          placeName(row, right, rightLift, math.max(ROW.LIFT, 8))
          local block = blockHeight(row)
          if block then placeName(row, right, rightLift, block / 2) end
          row.fitHeight = block and math.ceil(block + 2 * ROW.PAD + ROW.GAP) or nil
        end
      else
        local nameY = row.itemStock and ROW.LIFT or 0
        cell:SetPoint("LEFT", row, "LEFT", row.itemInset or 2, nameY)
        cell:SetPoint("RIGHT", right, "LEFT", -4, nameY - rightLift)
        if row.itemStock then
          row.itemStock:ClearAllPoints()
          row.itemStock:SetPoint("LEFT", row, "LEFT", row.itemInset or 2, -ROW.LIFT)
          row.itemStock:SetPoint("RIGHT", right, "LEFT", -4, -ROW.LIFT - rightLift)
        end
      end
      -- The column header row (below) shares this function but carries neither widget -- it is
      -- a single fixed heading, never a position/sub-row/group in the pooled row sense.
      if row.subItem then
        row.subItem:ClearAllPoints()
        -- Clears the fixed width layoutBookRow gives it. Rows are pooled: a row that drew a
        -- book level last render would otherwise keep an 84px price column forever, fighting
        -- the LEFT/RIGHT pair below for the rest of its life.
        row.subItem:SetWidth(0)
        row.subItem:SetPoint("LEFT", row, "LEFT", row.itemInset or 2, 0)
        row.subItem:SetPoint("RIGHT", right, "LEFT", -4, -rightLift)
      end
      if row.sectionLabel then
        row.sectionLabel:ClearAllPoints()
        -- A section's name stands nearer the line under it than the row over it.
        row.sectionLabel:SetPoint("LEFT", row, "LEFT", row.itemInset or 2, row.kind == "section" and -3 or 0)
      end
      -- Deliberately no cell:Show() here: which of item/subItem/sectionLabel is visible is the
      -- kind branch's call (Row.Style), not this function's -- forcing the flex column shown
      -- unconditionally would undo a "position" row's own cells.item:Hide() on every layout.
      -- The header row (below) sets its own item cell's text once and never hides it.
    elseif UI.Sold.Skips(row, column.key) then cell:Hide()
    else
      cell:SetWidth(columnWidth[column.key])
      -- A position's figures share the row with a second line, exactly as its name does with the
      -- stock line (same +-8 split, same reason). Every other kind keeps the cell centred.
      local carded = UI.Sold.CARDED[row.kind]
      local second = carded and ROW.SECOND_LINE[column.key] and row[ROW.SECOND_LINE[column.key]] or nil
      local lift = second and ROW.LIFT or 0
      if carded and FIT.SEEN[column.key] then FIT.see(column.key, deck, cell) end
      local gap = right == row and -ROW.RIGHT or -columnGap
      cell:SetPoint("RIGHT", right, right == row and "RIGHT" or "LEFT", gap, lift - rightLift)
      taken = taken + columnWidth[column.key] - gap
      if second and ROW.DENSE then
        -- Beside the figure it belongs to, however wide that is (owner, 2026-12-28).
        local figure = cell.GetUnboundedStringWidth and cell:GetUnboundedStringWidth() or FIT.figure(column.key, deck)
        second:ClearAllPoints()
        second:SetPoint("RIGHT", cell, "RIGHT", -(figure + ROW.PAIR_GAP), 0)
      elseif second then
        second:ClearAllPoints()
        second:SetPoint("RIGHT", cell, "RIGHT", 0, -2 * ROW.LIFT)
        -- Held inside its own column: "нет себестоимости" under YOU GET grew leftwards straight
        -- across "24 впереди" under the price (owner, ruRU, Forever beta 2026-10-01). The column
        -- itself is sized to fit its longest second line (FIT.need), so nothing here is ever cut
        -- short -- the owner's rule is that text is read in full, never ended with "…".
        second:SetPoint("LEFT", cell, "LEFT", 0, -2 * ROW.LIFT)
      end
      right, rightLift = cell, lift
      cell:Show()
    end
  end
  for _, column in ipairs(COLUMNS) do
    if dropped[column.key] then row.cells[column.key]:Hide() end
  end
end
List.LayoutCells = layoutCells

-- Every cell starts empty, whatever kind takes this pooled row next (List.Bind), so a branch only
-- has to write what it actually shows. Enumerating the clears per branch is what leaked
-- YOU GET / PRICE / MARGIN onto lot and batch sub-rows: those lists were written before
-- the columns existed, and nothing made anybody update them.
function List.ClearCells(row)
  for _, column in ipairs(COLUMNS) do row.cells[column.key]:SetText("") end
end

-- Explanatory tooltip on any frame. Guarded for busted, where no WoW globals exist.
local function explain(frame, title, body)
  if not frame or not frame.SetScript then return end
  -- HookScript, never SetScript: Theme.Button owns OnEnter/OnLeave for its hover fill, and
  -- replacing those would leave buttons stuck in whichever state they were painted in.
  local hook = frame.HookScript and "HookScript" or "SetScript"
  frame[hook](frame, "OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(GC.Util.ClientText(title), GC.Kit.Tokens.blizzard.tipTitle[1], GC.Kit.Tokens.blizzard.tipTitle[2], GC.Kit.Tokens.blizzard.tipTitle[3])
    for _, line in ipairs(body) do GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(line)), GC.Kit.Tokens.blizzard.tipBody[1], GC.Kit.Tokens.blizzard.tipBody[2], GC.Kit.Tokens.blizzard.tipBody[3], true) end
    GameTooltip:Show()
  end)
  frame[hook](frame, "OnLeave", function()
    if GameTooltip then GameTooltip:Hide() end
  end)
end
List.Explain = explain -- the toolbar's WHEEL (UI/Sell/Toolbar.lua)

-- @localised-keys: literals in this table ARE GC.L keys, looked up where the table is
-- READ, not here. This is file scope, and GC.L only resolves once ApplyLocale has run
-- at ADDON_LOADED -- a lookup here captures the English fallback and keeps it in every
-- language. The table has to close with a `}` on its own line: that is where the
-- contract spec's scanner stops.
local HEADER_HELP = {
  sells = { "How often it sells", { "Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say." } },
  left = { "Time left", { "How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost." } },
  cost = { "Cost per unit", { "What one of these actually cost you, averaged over the purchases still on hand.", "A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price." } },
  listed = { "You get", { "What your lots bring in if they all sell, after the auction house's 5% cut." } },
  market = { "Market per unit", {
    "The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards.",
    "It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at.",
    "Greyed out means the quote has aged; Post and Repost refresh it before they act." } },
  profit = { "Profit per unit", { "What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost.", "Unknown means the cost side is incomplete. Fill it in with Set cost." } },
  status = { "What to do", { "GoldCap's suggestion for this item, and the price it would use.", "Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money." } },
}
List.HEADER_HELP = HEADER_HELP

local function renderRows()
  if not UI.container then return end
  -- The Sell CONTENT may be attached but not the tab currently on screen -- Compose.Positions()
  -- and GC.Sell.Refresh() run regardless of which tab is active (bag counts and the tab badge
  -- must stay current either way), and that used to rebuild every visible row along with them:
  -- dragging the window's resize grip alone re-ran this at up to 60fps, and every quote landing
  -- during a background pricing walk re-ran it again, whether or not anyone could see the
  -- result. Defer instead, the same way an armed post/repost already defers below --
  -- GC.Sell.Show() reveals the container and then unconditionally calls Refresh(), which is
  -- what actually flushes this: the very next render it triggers runs for real once
  -- Walk.Shown() is true again, so nothing needs a second explicit flush call here.
  if not Walk.Shown() then
    S.deferredRender = true
    return
  end
  -- A post or repost that is armed is waiting on the player's confirming click,
  -- and the pin proving that click belongs to it is bound to a pooled row. A
  -- render rebinds those rows, so this used to answer by CANCELLING the
  -- confirmation the player was one click away from giving. That was already
  -- wrong; the tab now re-prices itself every few seconds, which made it certain.
  -- Hold the render instead. Every arm is timeout-bounded, so it cannot be held
  -- indefinitely, and Post.DisarmPost/Post.DisarmRepost/Post.DisarmRemove flush whatever was
  -- deferred.
  if S.postingRow or S.repostingRow or S.removingRow then
    S.deferredRender = true
    return
  end
  S.deferredRender = false
  renderGeneration = renderGeneration + 1
  -- One read of the bags for this whole pass (see GC.Sell._BagSnapshot); a local, so it dies with it.
  local bagSnapshot = GC.Sell._BagSnapshot()
  -- Read from the filter mode, which also moves underneath us: onCancelQueueClick (UI/Sell/Dock.lua)
  -- sets "cancelqueue", which is the listed deck.
  local headerDeck = (S.filterMode == "listed" or S.filterMode == "cancelqueue") and "listed" or "post"
  -- The player's selling list (GC.Sell._QueueOpts): nil until the saved data is loaded, and then
  -- the posting deck marks every row and splits in two.
  local sellingList = headerDeck == "post" and GC.Sell._QueueOpts().marks ~= nil
  -- The GROUPS row first: its chips count what this render shows, and its height decides where
  -- the headings and the list start.
  UI.Toolbar.PaintGroups()
  local filtered
  if S.filterMode == "cancelqueue" then
    -- The cancel queue's own order, head first -- one row per position however many of its
    -- lots are queued; the queued lots themselves render through the position's expansion,
    -- which is where the Repost/Cancel action a click needs actually lives.
    ROW.followRun()
    filtered = {}
    local seen = {}
    for _, entry in ipairs(S.cancelJudged or S.cancelEntries) do
      if not seen[entry.positionKey] then
        seen[entry.positionKey] = true
        local position = currentPosition(entry.positionKey)
        if position then filtered[#filtered + 1] = position end
      end
    end
  else
    -- Deck ends in SellViewModel.Order itself, so there is no second ordering pass here the
    -- way the old single-filter path needed one.
    -- ...and the group the GROUPS row picked (UI/Sell/Toolbar.lua), as POST's queue is narrowed.
    filtered = GC.SellViewModel.Deck(S.positions, S.filterMode, { ready = UI.chips.ready, noCost = UI.chips.nocost,
      inGroup = S.group and GC.Sell.InPickedGroup or nil, shownOf = ROW.postNet })
    -- Deck ends in Order, which is the right answer for a list being BUILT and the wrong one
    -- for a list already on screen: the pricing walk answers one item at a time, and every
    -- answer re-ranked a row out from under the cursor.
    filtered = GC.SellViewModel.Settle(filtered, S.rowPlaces)
    if S.filterMode == "post" then filtered = List.DropPostedOut(filtered) end
    if S.filterMode == "post" and UI.Look.HeldFilter() then
      local held, heldRows = {}, UI.Look.HeldRows()
      for _, position in ipairs(filtered) do
        if heldRows[position.positionKey or ""] then held[#held + 1] = position end
      end
      filtered = held
    end
  end
  -- MY LOTS reads in three sections (SellViewModel.LotSections); the queue's own focus state
  -- keeps the queue's order, which is the point of it.
  local sectionOf
  if S.filterMode == "listed" then filtered, sectionOf = ROW.bySection(filtered)
  elseif S.filterMode == "post" and sellingList then filtered, sectionOf = ROW.bySelling(filtered) end
  Walk.Follow(filtered) -- the pricing walk asks about the rest of its pass in the drawn order
  UI.Dock.UpdateSummary(headerDeck)
  -- Why a row is not in the bulk action, by position, for the tag on its stock line. Read off
  -- the same two skip lists the footer's held-back counter reads, so the row and the counter
  -- can never disagree about what was left out.
  local heldBackReason = {}
  local onListed = S.filterMode == "listed" or S.filterMode == "cancelqueue"
  for _, skip in ipairs(onListed and S.cancelSkipped or S.queueSkipped) do
    if type(skip.positionKey) == "string" then heldBackReason[skip.positionKey] = skip.reason end
  end
  -- An unmarked row is not held back, but a click still puts it in the dock, so it still says why
  -- it would not go up (Core/PostQueue.lua's Build keeps the reason).
  if not onListed then
    for _, rest in ipairs(S.notSelling or {}) do
      if type(rest.positionKey) == "string" and rest.reason then heldBackReason[rest.positionKey] = rest.reason end
    end
  end
  -- Posted or passed over this visit (GC.Sell._HoldDoneInQueue): the row says which.
  if not onListed then
    for _, done in ipairs(S.queueDone or {}) do heldBackReason[done.positionKey] = done.reason end
  end
  -- What every position row reads for this render (Row.PaintPosition), and MY LOTS' sold side.
  local ctx = { onListed = onListed, heldBackReason = heldBackReason, heldRows = sellingList and UI.Look.HeldRows() }
  UI.Sold.Summarize(onListed)
  local entries = {}
  -- The position whose detail panel is open, if it is on this deck at all: a deck change or a
  -- chip can take the row away, and a panel describing a row that is not there shuts.
  local openPosition
  local function pushPosition(position)
    -- `selling` is the row's selling mark, true or false; nil where there is none to draw, as on a
    -- row with nothing in the bags or listed. `markRoom`: every name starts after a mark, drawn or not.
    local selling, done
    if sellingList and not position.unresolved and type(position.positionKey) == "string" and ROW.onHand(position) then
      selling = GC.Sell.IsSelling(position)
      done = selling and GC.Sell.DoneThisVisit(position.positionKey)
    end
    entries[#entries + 1] = { kind = "position", position = position, selling = selling, done = done,
      markRoom = sellingList, ringRoom = onListed }
    -- Cached here for every position this render pushes, not only an expanded one: the row's own
    -- Post button (Row.PaintPosition in UI/Sell/Row.lua, "bagQty > 0 and not onListed") is live
    -- whether or not the drawer is open, and onPostClick never builds an ItemLocation itself --
    -- see cacheBagLocation's own comment above Bags.LiveState.
    if (position.bagQty or 0) > 0 then
      GC.Sell._CacheBagLocation(position, Bags.LiveState(position, nil, bagSnapshot))
    end
    if UI.expanded[position.positionKey] and not openPosition then
      openPosition = position
      local first = #entries + 1
      local detail = GC.SellViewModel.Expansion(position, (GC.SellUtil.postQuantity(position)))
      -- ONE panel where this used to spend eleven separate 32px rows: the facts line, the
      -- price control, the book heading and eight levels. Opening a position buried the list
      -- it was opened from -- 25 rows of expansion inside a 430px scroll area -- which is the
      -- single complaint this redesign started from.
      entries[#entries + 1] = { kind = "drawer", position = position, detail = detail,
        -- Without a book the eight levels are not drawn, and neither is the room for them: the
        -- head used to keep 160px of nothing between its heading and "has not answered yet".
        slots = ((position.bagQty or 0) > 0 and DR.SLOTS or DR.SLOTS_BARE) - (detail.book and 0 or DR.NO_BOOK_SLOTS)
          - (((position.bagQty or 0) > 0 and not detail.factsText) and DR.NO_REASON_SLOTS or 0) }
      local head = table.remove(entries)
      -- What you are selling comes before what you paid: the listings are the thing a player
      -- acts on, the purchase history is only there to justify the cost number.
      local inBags = position.bagQty or 0
      -- The bag line earns its row when it says something the panel's heading ("x37 in bags")
      -- does not: that one click lists only part of the stock, that no stack can be pinned
      -- down, or that some of it has no cost and can be given one here.
      local bagState = inBags > 0 and Bags.LiveState(position, nil, bagSnapshot) or nil
      GC.Sell._CacheBagLocation(position, bagState)
      local postableNow = bagState and bagState.bag and exact(bagState.exactQty) and bagState.exactQty or 0
      local bagLine = inBags > 0 and (postableNow ~= inBags or UI.CostDialog.CanSetCost(position))
      -- On MY LOTS the lots ARE the subject, so they open the panel -- each with its own
      -- Cancel lot -- and the book follows as the evidence. On the posting deck the price
      -- control is the subject and the lots come after it, as before.
      if not onListed then entries[#entries + 1] = head end
      if #detail.ownedLots > 0 or bagLine then
        entries[#entries + 1] = { kind = "group", position = position,
          title = onListed and GC.L["YOUR LOTS"] or GC.L["ON THE AUCTION HOUSE"],
          aside = onListed and ROW.lotsAside(position) or nil }
      end
      for _, lot in ipairs(detail.ownedLots) do entries[#entries + 1] = { kind = "lot", position = position, lot = lot } end
      if bagLine then
        entries[#entries + 1] = { kind = "listing", position = position }
      end
      if onListed then entries[#entries + 1] = head end
      if #detail.batches > 0 then
        entries[#entries + 1] = { kind = "group", position = position, title = GC.L["WHAT YOU PAID"],
          hint = GC.L["Sales are costed from your oldest units first"],
          aside = GC.L["oldest units sell first"] }
      end
      for _, batch in ipairs(detail.batches) do entries[#entries + 1] = { kind = "batch", position = position, batch = batch } end
      -- Everything a position opens into is drawn in the side panel, not under the row. The
      -- entries keep their place in this one list -- and so their pooled rows and every pin a
      -- post or a cancel holds on one -- and only say where they are to be laid out.
      for index = first, #entries do entries[index].panel = true end
    end
  end
  for _, position in ipairs(filtered) do
    -- The search narrows what is DRAWN, after the ledger has been summed: the dock's totals
    -- are the deck's, and would otherwise jump about under every keystroke. Plain substring,
    -- lower-cased -- which folds ASCII only, so a Cyrillic name matches in the case it is
    -- written in; the client's Lua has no way to fold the rest.
    local name = type(position.itemName) == "string" and position.itemName:lower() or ""
    local matches = not UI.chips.search or name:find(UI.chips.search, 1, true) ~= nil
    if matches then
      -- A heading goes in ahead of the first of its positions that is actually drawn, so a
      -- search that empties a section takes its heading with it.
      local section = sectionOf and sectionOf[position]
      if section and not section.headed then
        section.headed = true
        entries[#entries + 1] = { kind = "section", position = position, section = section }
      end
      pushPosition(position)
    end
  end
  if S.filterMode == "post" and not UI.chips.held then ROW.pushWaiting(entries) end
  -- MY LOTS: what sold, round the live lots -- the banner, SOLD OUT and the line under them.
  if S.filterMode == "listed" then entries = UI.Sold.PushEntries(entries) end
  local fold = UI.Look.FoldFirst(entries)
  UI.Look.Stripe(entries)
  local empty = UI.container.empty
  if #entries == 0 then
    local icon, title, line = GC.Sell._EmptyDeck()
    if Theme.SetIcon then Theme.SetIcon(empty.icon, icon, Theme.color.gold) end
    -- The line no wider than a comfortable read, and never wider than the list leaves it.
    local width = math.min(340, math.max(160, (UI.rowWidth or 340) - 72))
    empty.title:SetWidth(width); empty.line:SetWidth(width)
    empty.title:SetText(GC.Util.Upper(title))
    empty.line:SetText(line)
    empty:Show()
  else
    empty:Hide()
  end
  -- Known before any row is laid out: a docked panel takes its width out of the list's, and
  -- shownColumns reads that. The heading row and the scroll area follow whenever it changes.
  INSP.sync(openPosition ~= nil)
  List.PaintHeader(headerDeck, sellingList, fold)
  -- Every entry has its place and height; only those on screen, a screen either side and the
  -- few the dock and the open position need get a row (List.Place).
  List.entries, List.ctx, List.bagSnapshot = entries, ctx, bagSnapshot
  List.generation = renderGeneration
  List.Pin(entries, onListed)
  List.Layout()
  List.Place(true)
  -- A row drew a figure wider than its column: the columns take it, and the rows stand again.
  if FIT.grew then
    FIT.grew = nil
    List.PaintHeader(headerDeck, sellingList, fold)
    List.Layout()
    List.Place(true)
    FIT.grew = nil
  end
  List.bagSnapshot = nil -- one read of the bags per render, not kept for the scrolls after it
  UI.Inspector.PaintInspector(openPosition)
  Walk.ScheduleExpiry()
  if GC.Sniper and GC.Sniper.UpdateSellTabLabel then GC.Sniper.UpdateSellTabLabel() end
  -- The dock's item is read off the rows just placed (UI.Dock.Current), so the dock is painted
  -- after every render that placed them.
  UI.Dock.PaintQueueButton()
  UI.Dock.PaintCancelButton() -- and MY LOTS' own, or a switch to it left the dock without its button
end
List.RenderRows = renderRows

-- The headings for the deck on screen: its columns' words, the first of them the name of the section the
-- list opens with (UI.Look.FoldFirst), and laid out again whenever the deck, the look or what they stand over
-- has changed. Rows are laid out on every render; the headings are built once.
function List.PaintHeader(deck, sellingList, fold)
  local container = UI.container
  local header = container and container.header
  List.FitLook()
  if not header then return end
  -- ITEM stands over the names, which the selling mark moves right on the posting deck and the ring on
  -- MY LOTS (UI/Sell/Sold.lua); a section's name starts the row, as its own line does.
  local inset = ROW.LEFT + (fold and 0 or ROW.ICON + ROW.NAME_GAP + ((sellingList or deck == "listed") and ROW.MARK_W or 0))
  container.headerDeck, header.itemInset = deck, inset
  header.fold = fold and { title = UI.fmt.count(GC.L[ROW.SECTION_TITLES[fold.id]], #fold.positions),
    hint = ROW.SECTION_HINTS[fold.id], held = fold.id == "held" } or nil
  paintHeaderText(header, deck)
  layoutCells(header)
end

-- After a scroll bound rows with a figure wider than its column: drawn again with room for it.
function List.Settle()
  if not FIT.grew then return end
  FIT.grew = nil
  renderRows()
end

GC.SellView.render = function(...) return UI.List.RenderRows(...) end
GC.SellView.pin = function(...) return UI.List.Repin(...) end

function List.Build()
  local container = UI.container
  List.leaveDriver = CreateFrame("Frame", nil, container) -- runs a posted row's going (List.Leave)
  local header = CreateFrame("Frame", nil, container)
  -- Kept on the container so renderRows can re-lay it out when the deck changes; see its own
  -- comment for why that cannot live in the deck buttons' click handler.
  container.header = header
  container.headerDeck = "post"
  header:SetPoint("TOPLEFT", 0, -UI.ListTop()); header:SetPoint("TOPRIGHT", 0, -UI.ListTop())
  header:SetHeight(UI.HEAD.H); header.cells = {}
  header.itemInset = ROW.LEFT + ROW.ICON + ROW.NAME_GAP
  -- The section the headings name, on hover: what the line it had said beside its name.
  local foldHit = CreateFrame("Frame", nil, header)
  foldHit:SetPoint("TOPLEFT"); foldHit:SetPoint("BOTTOMLEFT"); foldHit:SetWidth(120)
  foldHit:EnableMouse(true)
  foldHit:SetScript("OnEnter", function(self)
    local fold = header.fold
    if fold and fold.hint then UI.Look.Tip(self, fold.title, { GC.L[fold.hint] }) end
  end)
  foldHit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  for _, column in ipairs(COLUMNS) do
    local cell = UI.Look.Text(header, "head"); cell:SetWordWrap(false); cell:SetText(""); header.cells[column.key] = cell
    -- One line, hard capped -- the pair every other single-line cell in the kit carries
    -- (UI/SniperFrame.lua's buildHeaderCell): this row is 16px tall, and a line that does
    -- not fit the height it is given is not drawn at all.
    cell:SetMaxLines(1)
    setColor(cell, Theme.color.fgDim)
    -- Headings must sit over their own numbers. Row.CreateRow right-aligns every numeric cell, but
    -- these were left at the default left alignment, so each heading floated to the left edge
    -- of a right-aligned column and every value looked like it belonged to the column after it.
    cell:SetJustifyH(column.num and "RIGHT" or "LEFT")
    -- A FontString cannot take mouse scripts, so each heading gets an invisible hit frame over
    -- it. Every column here is a number a seller has to trust, so each one explains itself
    -- instead of expecting a one-word heading to carry the meaning.
    local help = HEADER_HELP[column.key]
    if help then
      local hit = CreateFrame("Frame", nil, header)
      hit:SetAllPoints(cell)
      hit:EnableMouse(true)
      -- Translated at READ time -- see HEADER_HELP's own comment for why the table
      -- itself cannot hold GC.L lookups.
      local body = {}
      for i = 1, #help[2] do body[i] = GC.L[help[2][i]] end
      explain(hit, GC.L[help[1]], body)
    end
  end
  -- Separates the column headings from the first row now that both read in the same mono
  -- font -- without it the header row visually fused with row 1.
  local rule = header:CreateTexture(nil, "ARTWORK")
  local bc = Theme.color.border
  rule:SetColorTexture(bc[1], bc[2], bc[3], 0.09)
  rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
  paintHeaderText(header, "post")
  layoutCells(header)
  local scroll = CreateFrame("ScrollFrame", nil, container, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -(UI.ListTop() + UI.HEAD.H + UI.HEAD.GAP))
  container.scroll = scroll
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end -- no Blizzard arrows beside a kit panel
  local bar = scroll.ScrollBar -- 16px wide, its thumb the middle 4: between the list and the window's edge
  if bar and bar.ClearAllPoints then
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 0, -2); bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 0, 2)
  end
  -- Stops above the footer instead of running to the container's own bottom edge: the bulk
  -- action and the ledger line live there now, and a list that scrolled under them would put
  -- rows behind a control that can spend gold.
  scroll:SetPoint("BOTTOMRIGHT", 0, UI.Dock.Height() + 8)
  -- The empty deck (GC.Sell._EmptyDeck): a gold tile with the reason's icon, the reason in
  -- capitals under it, and the line saying what to do, in the middle of where the rows would be.
  -- Parented to `scroll` (not `content`), so it never scrolls.
  local empty = CreateFrame("Frame", nil, scroll)
  empty:SetSize(64, 64)
  empty:SetPoint("BOTTOM", scroll, "CENTER", 0, 10)
  local gc = Theme.color.gold
  Theme.ShapeTexture(empty, "BACKGROUND", "control", { gc[1], gc[2], gc[3], 0.08 })
    :SetAllPoints(empty)
  Theme.ShapeTexture(empty, "BORDER", "control", { gc[1], gc[2], gc[3], 0.3 }, true)
    :SetAllPoints(empty)
  if Theme.Glow then Theme.Glow(empty, { gc[1], gc[2], gc[3], 0.12 }, 16) end
  empty.icon = empty:CreateTexture(nil, "ARTWORK")
  empty.icon:SetSize(30, 30)
  empty.icon:SetPoint("CENTER", empty, "CENTER", 0, 0)
  empty.title = (Theme.Heading or Theme.Label)(empty, 15)
  empty.title:SetPoint("TOP", empty, "BOTTOM", 0, -14)
  empty.title:SetJustifyH("CENTER"); empty.title:SetWordWrap(true)
  setColor(empty.title, Theme.color.fg)
  empty.line = Theme.Label(empty, 12)
  empty.line:SetPoint("TOP", empty.title, "BOTTOM", 0, -8)
  empty.line:SetJustifyH("CENTER"); empty.line:SetWordWrap(true)
  empty.line:SetSpacing(3)
  setColor(empty.line, Theme.color.fgDim)
  empty:Hide()
  container.empty = empty
  UI.content = CreateFrame("Frame", nil, scroll); UI.content:SetSize(UI.rowWidth, UI.rowHeight); scroll:SetScrollChild(UI.content)
  -- The wheel, the bar and a resize all move the view; the rows coming into it are bound then.
  if scroll.HookScript then
    scroll:HookScript("OnVerticalScroll", function() List.OnScroll() end)
    scroll:HookScript("OnSizeChanged", function() List.OnScroll() end)
  end
end

-- The list's own width follows the panel: docked, it ends where the panel's column begins
-- (the gap is where the list's scroll bar hangs); as a sheet, it keeps the whole width and
-- the panel covers its right side. Called by renderRows when that changes, by the resize hook and
-- by the GROUPS row when it changes height (UI.ListTop), never per render.
function List.ApplyListGeometry()
  local container = UI.container
  List.FitLook()
  local header, scroll = container.header, container.scroll
  local inset = INSP.docked() and (INSP.W + INSP.GAP) or 0
  local top = UI.ListTop()
  header:ClearAllPoints()
  header:SetPoint("TOPLEFT", 0, -top); header:SetPoint("TOPRIGHT", -inset, -top)
  scroll:ClearAllPoints()
  scroll:SetPoint("TOPLEFT", 0, -(top + UI.HEAD.H + UI.HEAD.GAP))
  scroll:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -inset, UI.Dock.Height() + 8)
  UI.content:SetWidth(INSP.listWidth())
  layoutCells(header)
end
