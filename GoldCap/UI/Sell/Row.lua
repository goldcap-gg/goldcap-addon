-- A row of the Sell list: one pooled frame that can be a position, a heading (a section, the NOT ON
-- HAND fold, the stock waiting for the auction house) or, re-parented into the inspector, one of the
-- panel's lines. Row.CreateRow builds every widget any kind needs (the book by UI.Book.Decorate, the
-- price control by UI.Inspector.Decorate); Row.PaintPosition, Row.PaintHeading and Row.Style paint it
-- for the entry it holds this render. Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local Walk, Post = GC.SellWalk, GC.SellPost
local exact, effectivePostUnit, postQuantity = GC.SellUtil.exact, GC.SellUtil.effectivePostUnit,
  GC.SellUtil.postQuantity
local UI = GC.SellUI
local Row = UI.Row
local COLUMNS, ROW = UI.COLUMNS, UI.ROW
local setColor, formatCell, dimHex, moneyHex = UI.fmt.setColor, UI.fmt.cell, UI.fmt.dimHex, UI.fmt.moneyHex

-- The one-word state a row wears at the end of its stock line, and only when something is off:
-- a row that is ready says nothing. It replaces the WHAT TO DO column, which no deck had room
-- for at any width, so the reason a row was left out of the queue was one hover away on a
-- counter in the footer and nowhere on the row it was about. Keyed by GC.PostQueue's and
-- GC.CancelQueue's own reason tokens; `alarm` paints red, `wait` the watch blue, the rest dim.
-- @localised-keys
local ROW_TAG_TEXT = {
  no_fresh_price = "no live price",
  unresolved_identity = "stack not identified",
  advised_hold = "hold",
  below_vendor = "vendor pays more",
  below_deposit = "deposit outweighs the gain",
  posted_this_visit = "posted",
  skipped_this_visit = "skipped",
  below_rule_floor = "under group floor",
  below_floor = "under group floor",
  small_undercut = "small undercut",
  deposit = "hold",
  enough_listed = "Enough listed",
  keeps_returning = "Keeps coming back",
  low_profit = "Earns under %s",
}

local rowTag
do
-- No tag for below_breakeven: the red margin under YOU GET is that fact, on the same row, and
-- the words were the first thing a narrow list cut to "be...".
local ROW_TAG_TONE = { no_fresh_price = "wait" }

-- The tag itself, already coloured, or "" for a row with nothing to say. `reason` is the skip
-- token the deck's queue gave this position, if it skipped it. Money leaving silently outranks
-- everything: a lot standing far below market is the one thing on the row that has to be read
-- first, and it used to be written into a column no deck shows.
--
-- A function of its own rather than lines inside renderRows for a reason the client enforces
-- and busted does not: WoW runs Lua 5.1, which caps a function at 60 upvalues, and renderRows
-- sat close enough to that cap, when it lived in UI/SellFrame.lua, that three more tables put
-- the whole file out of action.
rowTag = function(position, reason, notOnHand)
  local tag, tone
  if position.facts and position.facts.underpriced then
    tag, tone = GC.L["far below market"], "alarm"
  elseif reason then
    tag, tone = ROW_TAG_TEXT[reason] and GC.L[ROW_TAG_TEXT[reason]] or nil, ROW_TAG_TONE[reason]
    if tag and reason == "low_profit" then tag = tag:format(formatCell(GC.Sell.MinimumProfit(position.positionKey))) end
  end
  -- Of the units held, in the bags and listed together: the quantity the coverage itself is
  -- measured against (Core/SellPositions.lua's heldQty). Against the listed units alone, 1 in the
  -- bags and 5 listed with a cost on 2 read "no cost for 3" (owner's client, 2026-11-10).
  local uncosted = math.max(0, (position.heldQty or position.exposureQty or 0) - (position.knownQty or 0))
  if not tag and position.coverage ~= "COMPLETE" and not notOnHand and uncosted > 0 then
    tag = (GC.L["no cost for %d"]):format(uncosted)
  end
  if not tag then return "" end
  local color = tone == "alarm" and Theme.color.red or tone == "wait" and Theme.color.watch
    or Theme.color.fgDim
  return "  " .. GC.Sell._InlineColor(color, tag)
end
end -- do: keeps the helpers above out of the file's own local count (Lua 5.1 allows 200)

-- The selling mark's look: a gold coin in a gold ring when POST lists the row, an empty dim ring
-- when POST passes it by. `done`: an item of the list that SKIP or a post took off POST's walk
-- for this visit (GC.Sell.DoneThisVisit) wears the empty ring too, until the auction house is
-- closed (owner, 2026-10-10: after SKIP the mark stayed lit and nothing looked changed).
function ROW.paintMark(row, selling, done)
  row.markSelling, row.markDone = selling, (selling and done) or nil
  local lit = selling and not done
  if row.mark.client then
    -- Classic's check box and check mark keep the client's own colours; a mark passed by is dimmer.
    row.mark.ring:SetVertexColor(1, 1, 1, lit and 1 or 0.55) -- untinted
    row.mark.coin:SetVertexColor(1, 1, 1, 1) -- untinted
    if lit then row.mark.coin:Show() else row.mark.coin:Hide() end
    return
  end
  local ring = lit and Theme.color.gold or Theme.color.fgDim
  row.mark.ring:SetVertexColor(ring[1], ring[2], ring[3], lit and 0.9 or 0.6)
  local coin = Theme.color.gold
  row.mark.coin:SetVertexColor(coin[1], coin[2], coin[3], 1)
  if lit then row.mark.coin:Show() else row.mark.coin:Hide() end
end

-- Whether any of a position is in the bags or listed. One with neither (NOT ON HAND) wears no
-- selling mark: POST has nothing of it to list, whatever Deals bought (UI.List.RenderRows).
function ROW.onHand(position)
  return (position.bagQty or 0) > 0 or (position.listedQty or 0) > 0
end

-- What a row of the post deck shows under YOU GET: what one click of its Post fetches after the
-- auction house's 5%, at the price it posts at and over what that click lists (the largest stack
-- of a normal item, a commodity's whole pool, fewer when the seller asked for fewer). nil with no
-- price to post at. The cell reads it (Row.PaintPosition) and the deck is ordered by it
-- (UI/Sell/List.lua, GC.SellViewModel.Order), so the figure on a row and the row's place agree.
function ROW.postNet(position)
  local unit = effectivePostUnit(position)
  if not unit then return nil end
  return GC.SellPositions.Net((postQuantity(position)), unit)
end

-- Two copies of one piece at two item levels were two identical rows (review M9): a variant's
-- row names its level -- a pet's, its pet level -- from its own key.
function ROW.variantSuffix(position)
  -- No variant, no level to name: WoW: Forever keys an item by its one level, which tells it from
  -- nothing (Core/SellPositions.lua). Elsewhere such a key has no level to name anyway.
  if not position.variantKind then return "" end
  -- A level that is the item's only one (a schematic) says nothing about the stack.
  if position.variantKind == "level" and not GC.SellViewModel.LevelVariant(position) then return "" end
  local level = type(position.quoteKey) == "string" and tonumber(position.quoteKey:match("^item:%d+:(%d+):"))
  if position.variantKind == "pet" then
    -- A pet's level is the one its battle-pet link states. What the client's ItemKey carries in
    -- its level field for a caged pet is not confirmed off the client (final review M5).
    local stack = position.bagStacks and position.bagStacks[1]
    local lot = position.ownedLots and position.ownedLots[1]
    local link = stack and stack.link or lot and lot.itemLink
    level = type(link) == "string" and tonumber(link:match("battlepet:%d+:(%d+)")) or nil
  end
  if not level or level <= 0 then return "" end
  local words = position.variantKind == "pet" and (GC.L["level %d"]):format(level) or (GC.L["ilvl %d"]):format(level)
  return "  " .. dimHex() .. words .. "|r"
end

-- The first of this position's lots the cancel queue holds, or nil: the queue is the one
-- judge of what is worth cancelling, for the row's button as for the dock's.
function ROW.queuedLot(position)
  for _, entry in ipairs(S.cancelEntries) do
    if entry.positionKey == position.positionKey then return entry end
  end
  return nil
end

local function createRow(parent)
  local row = CreateFrame("Button", nil, parent)
  row:SetHeight(UI.rowHeight)

  -- Sell rows carried no banding, no hover feedback and no rule between them, so a screenful
  -- of positions read as one undifferentiated block -- and an expanded position's children were
  -- distinguishable only by two leading spaces in their text. Same treatment as the Deals list:
  -- BACKGROUND zebra, a highlight above it, a hairline at the bottom edge, and an item icon so
  -- rows are scannable by shape rather than by reading every name.
  -- Sliced rounded fills (batch-2 pattern). Insets: half of ROW.GAP top and bottom, so two
  -- positions' cards stand ROW.GAP apart (margin 12 <= 14, half of the 28px fill of the list's
  -- shortest row); right inset is 2, NOT Deals' 26 -- this container is already inset by
  -- CONTENT_RIGHT_GUTTER (see GC.Sell.Attach in UI/Sell/Frame.lua) and the scrollbar hangs outside
  -- in that gutter. On a position the fill is its glass card (Row.Style), every row alike: the
  -- cards are what separates one item from the next now, not alternate shading.
  local inset = ROW.GAP / 2
  local zc = Theme.color.zebra
  row.zebra = row:CreateTexture(nil, "BACKGROUND")
  Theme.SetShape(row.zebra, "control")
  row.zebra:SetPoint("TOPLEFT", 2, -inset); row.zebra:SetPoint("BOTTOMRIGHT", -2, inset)
  row.zebra:SetVertexColor(zc[1], zc[2], zc[3], 0)
  -- Classic: the client's auction name frame under the zebra's place, shown with it (Row.Style).
  row.nameFrame = Theme.RowPlate and Theme.RowPlate(row)
  if row.nameFrame then
    row.nameFrame:SetPoint("TOPLEFT", 2, -inset); row.nameFrame:SetPoint("BOTTOMRIGHT", -2, inset)
  end
  -- The card's edge: the glass border (Theme.color.border) every panel in the kit wears.
  local gb = Theme.color.border
  row.cardRing = Theme.ShapeTexture(row, "BORDER", "control",
    { gb[1], gb[2], gb[3], gb[4] or 0.075 }, true)
  row.cardRing:SetPoint("TOPLEFT", 2, -inset); row.cardRing:SetPoint("BOTTOMRIGHT", -2, inset)
  row.cardRing:Hide()
  -- The open position's outline, over the same rect as its fill: gold at the design's 38%.
  -- Built through the kit's own sliced texture so a spec's Theme double serves it too.
  row.selectRing = Theme.ShapeTexture(row, "BORDER", "control",
    { Theme.color.gold[1], Theme.color.gold[2], Theme.color.gold[3], 0.38 }, true)
  row.selectRing:SetPoint("TOPLEFT", 2, -inset); row.selectRing:SetPoint("BOTTOMRIGHT", -2, inset)
  row.selectRing:Hide()
  if row.nameFrame then
    -- Classic: square rings, so a selected row still reads as selected on the square frame.
    for _, ring in ipairs({ row.cardRing, row.selectRing }) do
      ring:SetTexture(Theme.Art("ring", 0))
      ring:SetTextureSliceMargins(Theme.ArtSlice("ring", 0), Theme.ArtSlice("ring", 0),
        Theme.ArtSlice("ring", 0), Theme.ArtSlice("ring", 0))
    end
  end
  -- The "well": a sunken fill an expanded position's children sit in instead of the list's
  -- alternating zebra, so a sub-row reads as nested inside its position rather than as one more
  -- row in the same flat list (row.spine, below, is the other half of that cue). Same sliced
  -- plaque and insets as the zebra it replaces -- only shown for sub-rows (the kind branch in
  -- Row.Style), never alongside it.
  row.well = row:CreateTexture(nil, "BACKGROUND")
  Theme.SetShape(row.well, "control")
  row.well:SetPoint("TOPLEFT", 2, -1); row.well:SetPoint("BOTTOMRIGHT", -2, 1)
  local phc = Theme.color.panelHi
  row.well:SetVertexColor(phc[1], phc[2], phc[3], 0.5)
  row.well:Hide()
  -- The hover: the open card's own gold, fainter, over the whole card, on the BORDER layer under
  -- the rings, as the open position's gold does. (The band across half a card the owner saw on
  -- 2026-11-22 was not this wash but THE BOOK's level hover left lit on a pooled row: Book.lua's
  -- putLineAway.)
  row.highlight = row:CreateTexture(nil, "BORDER", nil, -1)
  Theme.SetShape(row.highlight, "control")
  row.highlight:SetPoint("TOPLEFT", 2, -inset); row.highlight:SetPoint("BOTTOMRIGHT", -2, inset)
  local hc = Theme.color.gold
  row.highlight:SetVertexColor(hc[1], hc[2], hc[3], 0.07)
  row.highlight:Hide()
  row.divider = row:CreateTexture(nil, "ARTWORK")
  row.divider:SetHeight(1)
  row.divider:SetPoint("BOTTOMLEFT", 0, 0)
  row.divider:SetPoint("BOTTOMRIGHT", 0, 0)
  local bc = Theme.color.border
  row.divider:SetColorTexture(bc[1], bc[2], bc[3], bc[4] or 0.06)
  -- Child rows (batch/detail/lot) get a gold spine at the left edge instead of a bottom rule,
  -- so an expanded group reads as one bracketed unit rather than as more top-level rows.
  row.spine = row:CreateTexture(nil, "ARTWORK")
  row.spine:SetWidth(2)
  row.spine:SetPoint("TOPLEFT", 0, 0)
  row.spine:SetPoint("BOTTOMLEFT", 0, 0)
  local gc = Theme.color.gold
  row.spine:SetColorTexture(gc[1], gc[2], gc[3], 0.45)
  row.spine:Hide()
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ROW.ICON, ROW.ICON)
  row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- trim the stock icon border
  row.icon:Hide()
  row.iconFrame = Theme.IconFrame and Theme.IconFrame(row.icon, row) -- Classic: the quickslot frame
  if row.iconFrame then row.iconFrame:Hide() end
  -- The selling mark, before the icon on the posting deck (Row.Style shows it): a gold coin in a
  -- ring when POST and the post-next key list this item, an empty ring when only the row's own
  -- Post does. A click is the player's choice for the position, kept across sessions
  -- (GC.Sell.SetSelling) -- a click of its own, never on the way to a post. A button of its own,
  -- so the row's item tooltip stays the row's.
  row.mark = CreateFrame("Button", nil, row)
  row.mark:SetSize(ROW.MARK, ROW.MARK)
  row.mark:SetPoint("LEFT", row, "LEFT", 4, 0)
  row.mark.ring = row.mark:CreateTexture(nil, "ARTWORK")
  row.mark.ring:SetTexture(Theme.MEDIA .. "badge_ring.png")
  row.mark.ring:SetSize(12, 12)
  row.mark.ring:SetPoint("CENTER")
  row.mark.coin = row.mark:CreateTexture(nil, "OVERLAY")
  row.mark.coin:SetTexture(Theme.MEDIA .. "badge.png")
  row.mark.coin:SetSize(8, 8)
  row.mark.coin:SetPoint("CENTER")
  local framed = Theme.Plate and Theme.Plate()
  if framed and framed.client then
    -- Classic: the client's check box (20px) with its check mark (26px) in it.
    row.mark.client = true
    row.mark.ring:SetTexture(Theme.CLASSIC.checkBox)
    row.mark.ring:SetSize(20, 20)
    row.mark.coin:SetTexture(Theme.CLASSIC.checkMark)
    row.mark.coin:SetSize(26, 26)
  end
  row.mark:SetScript("OnClick", function(self)
    local position = row.position
    if not (position and type(position.positionKey) == "string") then return end
    Post.WalkAway() -- an armed post or cancel is a question; this click answers it "no", as a row's does
    local key = position.positionKey
    local selling = GC.Sell.IsSelling(position)
    if selling and GC.Sell.DoneThisVisit(key) then
      -- The empty ring of an item done for this visit: back on POST's walk, the saved mark as it was.
      GC.Sell.BackOnWalk(key)
    else
      selling = not selling
      GC.Sell.SetSelling(key, selling)
    end
    -- Painted here too: a post already on the wire holds every render back until it is answered.
    -- Only while this pooled row still shows the item clicked: a render that ran has put the next
    -- item on it, painted from the saved marks (owner, 2026-10-10: the item below the one taken
    -- off the list lost its coin until the list was drawn again).
    if row.position and row.position.positionKey == key then ROW.paintMark(row, selling, false) end
    -- The tooltip still up is about the row under the pointer, which may be another item now.
    if GameTooltip and GameTooltip:GetOwner() == self then ROW.markTooltip(self, row) end
  end)
  row.mark:SetScript("OnEnter", function(self) ROW.markTooltip(self, row) end)
  row.mark:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  row.mark:Hide()
  row:SetScript("OnEnter", function(self)
    -- The list sliding under a cursor at rest is the keys' doing, not the player pointing
    -- (UI/Sell/Keys.lua's Dock.HoldsCursor); otherwise the cursor takes over from the keys.
    if UI.Dock.HoldsCursor() then return end
    UI.Dock.ClearKeyed()
    self.goldcapVariant = nil
    -- The list's rows are what a hover picks between; a wash over the panel's twelve-slot
    -- head, or over a heading inside it, points at nothing.
    if not self.inPanel then self.highlight:Show() end
    ROW.itemTooltip(self)
  end)
  -- Belt and braces: a row hidden under a stationary cursor (Escape, the auction house closing,
  -- a re-render) never gets its OnLeave.
  row:SetScript("OnHide", function(self) self.goldcapVariant = nil; self.highlight:Hide() end)
  row:SetScript("OnLeave", function(self)
    if UI.Dock.HoldsCursor() then return end -- the keys' frame and tooltip stay (OnEnter above)
    self.highlight:Hide()
    self.goldcapVariant = nil
    -- GameTooltip_Hide closes Blizzard's battle-pet card too, which a caged pet's bag slot or
    -- link may open beside GameTooltip (review N5).
    if _G.GameTooltip_Hide then _G.GameTooltip_Hide()
    elseif GameTooltip then GameTooltip:Hide() end
  end)

  row.cells = {}
  for _, column in ipairs(COLUMNS) do
    -- Figures in the mono face, names and prose in the client's own -- the kit's rule (see
    -- Theme.Label). Every cell here used to be a Label, so the two columns a seller compares
    -- down the list were set in a face whose digits do not line up.
    local cell = column.num and Theme.Num(row, 11, column.bold) or Theme.Label(row, column.key == "item" and 12 or 11)
    cell:SetJustifyH(column.num and "RIGHT" or "LEFT")
    cell:SetWordWrap(false)
    row.cells[column.key] = cell
  end
  row.cells.item:SetJustifyH("LEFT")
  -- A name too long for its box wraps and the card grows to hold it (UI.List.LayoutCells measures
  -- the pair): cut with "…" it was the one cell a seller could not read in full (owner's rule).
  row.cells.item:SetWordWrap(true)
  -- The stock line ("×246 in bags · ×11 listed") used to ride in cells.item as a second line
  -- behind a "\n", and was never drawn. Its own FontString now, hung under the name, and it wraps
  -- the same way: a held-back tag at its end is the line's most important word.
  row.itemStock = Theme.Num(row, 10)
  -- Said out loud rather than inherited from the font template: this line is deliberately one
  -- step back from the item name above it, so that the money coloured into it (moneyHex) is
  -- the thing that steps forward. Leaving it on the template's own colour made the whole line
  -- compete with the name and the cost compete with nothing.
  row.itemStock:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3])
  row.itemStock:SetJustifyH("LEFT")
  row.itemStock:SetWordWrap(true)
  row.itemStock:Hide()

  -- The second line of the two figures, the same split the name and its stock line already
  -- make. Under the price: where that price stands in the live book -- five marks, one per
  -- price level from the cheapest, the one this price lands on lit -- and the stock queued
  -- under it in words. Under YOU GET: the margin, which used to be a column of its own a row's
  -- width away from the figure it qualifies. Both answer before anything is opened.
  row.priceStand = Theme.Num(row, 10)
  row.priceStand:SetJustifyH("RIGHT")
  row.priceStand:SetWordWrap(false)
  row.priceStand:Hide()
  row.standMarks = {}
  for i = 1, ROW.MARKS do
    local mark = row:CreateTexture(nil, "ARTWORK")
    mark:SetSize(3, 8)
    mark:Hide()
    row.standMarks[i] = mark
  end
  -- 11, the size of the figure above it: at 9 the one number that says whether the row makes
  -- or loses money was the smallest thing on it.
  row.grossNote = Theme.Num(row, 11)
  row.grossNote:SetJustifyH("RIGHT")
  row.grossNote:SetWordWrap(false)
  row.grossNote:Hide()

  UI.Book.Decorate(row)

  UI.Inspector.Decorate(row)
  -- Sub-rows (detail/batch/lot/listing) write into their own widget, one size down from a
  -- position's name (11, not 12) -- the flex column's box is shared by three mutually
  -- exclusive widgets (this, row.cells.item, row.sectionLabel below), and UI.List.LayoutCells anchors
  -- all three to the same LEFT/RIGHT points every render since exactly one is shown per row
  -- (the kind branch in Row.Style).
  row.subItem = Theme.Num(row, 10)
  row.subItem:SetJustifyH("LEFT")
  row.subItem:SetWordWrap(false)
  row.subItem:Hide()
  -- Group headings (Sold's own pattern, UI/SoldFrame.lua's row.sectionLabel/row.sectionRule):
  -- a mono micro-label plus a hairline rule running to the row's right edge, instead of a
  -- gold line sharing the item cell's own font -- gold and uppercase are the group's whole
  -- visual language, so nothing about the flex column's shared styling has to bend for it.
  row.sectionLabel = Theme.Num(row, 9, true)
  row.sectionLabel:SetJustifyH("LEFT")
  setColor(row.sectionLabel, Theme.color.gold)
  row.sectionLabel:Hide()
  -- A heading's aside, at the right end of its row ("oldest units sell first").
  row.sectionHint = Theme.Num(row, 9)
  row.sectionHint:SetJustifyH("RIGHT")
  row.sectionHint:SetWordWrap(false)
  setColor(row.sectionHint, Theme.color.fgDim)
  row.sectionHint:Hide()
  local gc2 = Theme.color.gold
  row.sectionRule = row:CreateTexture(nil, "ARTWORK")
  row.sectionRule:SetColorTexture(gc2[1], gc2[2], gc2[3], 0.25)
  row.sectionRule:SetHeight(1)
  row.sectionRule:SetPoint("LEFT", row.sectionLabel, "RIGHT", Theme.pad.s, 0)
  row.sectionRule:SetPoint("RIGHT", row, "RIGHT", -Theme.pad.s, 0)
  row.sectionRule:Hide()
  row.action = Theme.Button(row, "ghost", "badge")
  -- 86, not 84: "Cancel lot?" is 85.8px at mono-10 and Theme.Scale() 1.3 (JetBrains Mono
  -- ~0.6em/char -> 7.8px/char); 86 is the largest width that still leaves >=2px clearance
  -- from the neighbouring cells inside the 88px `action` column (UI.List.LayoutCells packs cells with
  -- an explicit 2px gap between them, so an inset button never touches the gap).
  row.action:SetSize(86, 18)
  -- Its own column. Anchored over `status` it covered the recommendation text, which is where
  -- the price and the breakeven are written.
  row.action:SetPoint("CENTER", row.cells.action, "CENTER", 0, 0)
  row.action:Hide()
  -- Wired once on the pooled button; the text is chosen at hover time from the label it
  -- currently carries, so it always describes the action actually on offer.
  if row.action.HookScript then
    row.action:HookScript("OnEnter", function(self)
      ROW.actionTooltip(self, row)
      -- On its way to a press of Post: the row's price is asked for now (GC.SellWalk.Hover).
      if self.helpKey == "Post" and row.kind == "position" then GC.SellWalk.Hover(row.position) end
      if self.helpKey == "Cancel lot" then Post.CancelHover() end -- the slot is kept for the press
    end)
    row.action:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  row:SetScript("OnClick", function(self)
    if self.kind == "fold" then
      UI.showNotOnHand = not UI.showNotOnHand
      UI.List.RenderRows()
    elseif self.kind == "position" and type(self.position.positionKey) == "string" then
      Post.WalkAway() -- an armed post or cancel is a question; this click answers it "no"
      local key = self.position.positionKey
      -- One open position at a time. Two open panels are two hundred pixels of detail each,
      -- and the second one pushed the first -- the one being compared against -- off screen.
      local wasOpen = UI.expanded[key]
      -- On the posting deck the item a click opens goes in the dock, the one place it posts from,
      -- whether or not it is on the selling list (UI/Sell/PostPanel.lua). Shut again, the dock
      -- goes back to the list: a look at an item's book does not take POST over (review).
      if S.filterMode ~= "listed" and S.filterMode ~= "cancelqueue" and (self.position.bagQty or 0) > 0 then
        if not wasOpen then S.dockKey = key elseif S.dockKey == key then S.dockKey = nil end
      end
      for other in pairs(UI.expanded) do UI.expanded[other] = nil end
      UI.expanded[key] = not wasOpen or nil
      UI.List.RenderRows()
    end
  end)
  return row
end
Row.CreateRow = createRow

-- `key` is the ENGLISH action name, not display text. ACTION_HELP is keyed by it, so once the
-- interface is translated a lookup by the visible label would miss every time and silently
-- drop the help from exactly the buttons that spend gold. The key is remembered on the button;
-- the label is only what the player reads.
local function showRowAction(row, key, onClick)
  -- Deliberately does NOT clear `status` any more: that cell holds the recommendation -- what
  -- to do, at what unit price, and the breakeven under it -- and blanking it was the reason a
  -- player could never tell what a Post or Repost was about to charge.
  row.action.helpKey = key
  row.action:SetLabel(GC.L[key])
  if onClick then row.action:SetScript("OnClick", onClick) end
  row.action:Show()
end
Row.ShowRowAction = showRowAction

-- A position in the list: its name and stock line, the deck's figures and their second lines, and
-- the row's own button. `ctx` carries what the render works out once for all rows: `onListed`
-- (the deck on screen is MY LOTS) and `heldBackReason` (why a position is not in the bulk action,
-- by position key).
function Row.PaintPosition(row, entry, ctx)
  local p = entry.position
  local onListed, heldBackReason = ctx.onListed, ctx.heldBackReason
  -- Second line answers "how many of these do I have, and where are they" -- the question
  -- a seller actually asks. Where each unit came from stays available on the tooltip.
  -- The bag count is now measured, not inferred. It used to be tracked
  -- minus listed -- an accounting leftover that announced stock as "in
  -- your bags" whenever GoldCap had not seen one of the player's own
  -- auctions, and that showed nothing at all for anything GoldCap never
  -- bought, which was most of what a seller actually has to sell.
  local listedQty, bagQty = p.listedQty or 0, p.bagQty or 0
  local stockParts = {}
  if bagQty > 0 then stockParts[#stockParts + 1] = (GC.L["×%d in bags"]):format(bagQty) end
  -- On MY LOTS, how much of it has sold: "28 of 48 sold · 20 left" (UI/Sell/Sold.lua).
  if listedQty > 0 then
    stockParts[#stockParts + 1] = onListed and UI.Sold.ListedText(p, listedQty) or (GC.L["×%d listed"]):format(listedQty)
  end
  -- What one of these cost, on the line under the name. COST / UNIT was its own column
  -- until this deck's column set replaced it; the fact is too load-bearing to lose with
  -- the column, and it reads better beside the quantity it applies to anyway.
  local paidUnit = nil
  if p.coverage == "COMPLETE" and exact(p.knownCost) and exact(p.knownQty) and p.knownQty > 0 then
    paidUnit = math.floor(p.knownCost / p.knownQty)
    -- Escaped around the AMOUNT, not around the whole phrase: a translation is free to
    -- put the money anywhere in its own sentence, and only the money should light up.
    stockParts[#stockParts + 1] =
      (GC.L["paid %s each"]):format(moneyHex() .. formatCell(paidUnit) .. "|r")
  end
  -- The quality pip goes in the label rather than beside it: this row and
  -- the Sniper's deal row anchor their cells completely differently, and an
  -- inline atlas escape needs no layout in either. Empty for the vast
  -- majority of items, which have no quality tier at all.
  local named = Theme.WithQuality and Theme.WithQuality(p.itemName or "Item", p.itemID)
    or (p.itemName or "Item")
  -- Nothing in the bags and nothing listed means the stock this row tracks is real cost
  -- history sitting somewhere else -- the mail, the bank, another character -- not a
  -- position that vanished. The dim "· not on hand" suffix goes AFTER the qty suffix (or
  -- its SourceText fallback, when there is no qty to show), same idiom as SniperFrame's
  -- "· watching" suffix in setRowDeal, and its own color code so it never inherits
  -- whatever color the line before it painted.
  --
  -- Deliberately not queued into the pricing walk: Walk.Queue (Services/Sell/Walk.lua) only picks
  -- up a position with `inBags or listed`, so this row keeps whatever quote it already
  -- has (or none) and stays ranked last -- there is nothing actionable to price a quote
  -- for, and spending one of the walk's throttled requests on it would starve a row a
  -- player can actually act on right now.
  -- I2 (fix wave, sell honesty): an unresolved position (unassigned_acquisition/
  -- pending_purchase/paid_sale/ambiguous_sale, see Core/SellPositions.lua ~:579-616) has
  -- no batch or lot backing it at all -- there is no stock to be "elsewhere", so the
  -- mail/bank/alt claim below would be a fabrication about a position that is really
  -- "GoldCap doesn't know what this is yet". Mirrors the STATUS branch's own
  -- `not p.unresolved` guard further down.
  -- An unassigned purchase with none of its item on hand is the one unresolved row that is
  -- stock, and it says so like the rest of NOT ON HAND (ROW.notOnHand).
  local notOnHand = ROW.notOnHand(p)
  row.notOnHand = notOnHand
  row.cells.item:SetText(named .. ROW.variantSuffix(p))
  -- What is off about this row, if anything -- see rowTag.
  -- How often one listing of it sells follows, when goldcap.gg has a figure; the line wraps to hold it.
  local chance = GC.Util.SellChanceText(GC.Data and GC.Data.SellChance and GC.Data.SellChance(p.itemID))
  row.itemStock:SetText((#stockParts > 0 and table.concat(stockParts, " · ")
    or GC.SellViewModel.SourceText(p))
    .. (chance and (" · " .. chance) or "")
    .. (notOnHand and (dimHex() .. " · not on hand|r") or "")
    .. rowTag(p, heldBackReason[p.positionKey], notOnHand)
    .. (ROW.foreverMark and ROW.foreverMark(p) or "") -- then a followed group's name, in gold:
    .. (p.rule and p.rule.name and ("  " .. GC.Sell._InlineColor(Theme.color.gold, p.rule.name)) or ""))
  -- Cost per unit, not the position total: it is the number that compares against the
  -- market price in the very next column. An incomplete basis says so in words below.
  local unitCost = nil
  if p.coverage == "COMPLETE" and exact(p.knownCost) and exact(p.knownQty) and p.knownQty > 0 then
    unitCost = math.floor(p.knownCost / p.knownQty)
  end
  row.cells.cost:SetText(unitCost and formatCell(unitCost) or "-")
  -- What the lots bring in once they sell, after the auction house's 5%, lot by lot as PROCEEDS
  -- under the list adds them up: MY LOTS' YOU GET. What they ask is the price beside it.
  local lots = {}
  for _, lot in ipairs(p.ownedLots or {}) do
    lots[#lots + 1] = { qty = lot.quantity, unit = lot.unitPrice, position = p }
  end
  local proceeds = GC.SellPositions.Proceeds(lots)
  row.cells.listed:SetText(proceeds and formatCell(proceeds) or "-")
  -- "none" ~= "-": the first is an answer ("the AH has zero listings right now",
  -- remembered in emptyAnswers), the second is the absence of one. Conflating them made
  -- honestly-unlisted items read as the pricing walk being slow or stuck.
  --
  -- Below both of those sits a third case: no live quote yet AT ALL (not even a stale
  -- one), but the item was imported from goldcap.gg with a market value -- the same
  -- number Deals shows. That value is not live, so it never overrides an actual AH
  -- answer (an empty one included -- the AH answered "none", which outranks a guess from
  -- the last import), but showing it beats a "-" that reads as "the addon hasn't checked
  -- yet" for as long as the pricing walk takes to reach this row.
  -- Item 5 (addon polish batch): a bare `emptyAnswers[p.itemID]` presence check made a
  -- ONE-OFF empty AH answer hide the fallback forever -- only a manual Refresh (which
  -- wipes emptyAnswers outright) brought it back. Age-gate it the same way
  -- Walk.Queue already does for re-query eligibility, so a stale empty answer
  -- lets the fallback show again instead of only a fresh one suppressing it. While the
  -- walk is actively re-querying THIS exact item (refresh.pending, the walk's one
  -- in-flight slot), keep "none" rather than flicker the fallback in for the few seconds
  -- until the real (still probably empty) answer lands.
  --
  -- Fix wave: a request that never came back was recorded in emptyAnswers exactly like a
  -- reply that carried no listings, so an item the auction house had said nothing about
  -- at all rendered as "none" here and "Nothing listed on the AH right now" in STATUS.
  -- Only an ANSWER may drive that text now (emptyAnswers' own comment); silence falls
  -- back to the dash and "Waiting for a live price", which is what it is. The re-query
  -- guard keeps its job -- holding the last KNOWN-EMPTY answer on screen while the walk
  -- re-asks -- but it cannot invent one for an item that has never answered.
  -- By quote id: an item-level variant's answers are its own (GC.Sell._QuoteItemKey).
  local quoteID = p.quoteKey or p.itemID
  local answeredEmpty = Walk.RestedEmptyFresh(quoteID, time())
  local requeryingThis = S.refresh.pending and S.refresh.pending.itemID == quoteID
  local rest = S.emptyAnswers[quoteID]
  local emptyKnown = answeredEmpty
    or (requeryingThis and type(rest) == "table" and rest.answered == true) or false
  local marketFallback = p.displayMarketUnit == nil and type(p.marketValue) == "number"
    and p.marketValue > 0 and not emptyKnown
  row.marketFallback = marketFallback
  local marketText
  if p.displayMarketUnit then
    marketText = formatCell(p.displayMarketUnit)
  elseif marketFallback then
    -- "~", not "≈": on Korean this cell draws in the client's 2002.TTF, which has no U+2248.
    marketText = "~" .. formatCell(p.marketValue)
  else
    marketText = emptyKnown and "none" or "-"
  end
  if p.displayMarketUnit and not p.freshMarketUnit and type(p.quoteAge) == "number" then
    marketText = marketText .. (GC.L[" · stale %ds"]):format(p.quoteAge)
  end
  row.cells.market:SetText(marketText)
  setColor(row.cells.market, (marketFallback or (p.displayMarketUnit and not p.freshMarketUnit))
    and Theme.color.fgDim or Theme.color.fg)
  -- Per unit, to match the two columns it is compared against. The view model reports the
  -- position total; showing that under a "/ UNIT" heading turned a loss of under a gold
  -- per unit into a headline "-128g".
  local profit = GC.SellViewModel.ProfitText(p)
  if type(profit) == "number" and exact(p.knownQty) and p.knownQty > 0 then
    local perUnit = profit / p.knownQty
    profit = perUnit >= 0 and math.floor(perUnit) or -math.floor(-perUnit)
  end
  -- position.profitAtHold names the case where this number was computed at
  -- postRecommendation.unit and that unit sat ABOVE the fresh live quote (PostFloor, or
  -- the queue-at-exit rule, holding the recommendation above what a seller could actually
  -- get selling into today's book right now). The number itself stays the recommendation
  -- -- it IS the price GoldCap would post at -- but green would claim it as ordinary
  -- market profit when it is really a bet on the hold, so it renders in the same gold the
  -- MARKET/UNIT column already uses for a computed forward price (see the "→ <price>"
  -- cells, painted by Inspector.PaintPanelRow), with the price it assumes named in the cell
  -- rather than left implicit.
  -- A hold that is STILL a loss is not softened by the gold tone -- red outranks it.
  --
  -- setColor runs in BOTH branches, never just the hold one: rows are pooled and rebound
  -- to a new position on every render (renderRows reuses `rows[i]` rather than creating a
  -- fresh cell each time -- see createRow's own call site), so a row painted gold or red
  -- here on one render and left uncolored on the next would carry that tint into whatever
  -- unrelated number lands in the same slot afterward. Same failure class the addon's engineering notes
  -- already documents for hover fills painted in OnEnter and never cleared in OnLeave.
  if type(profit) == "number" and exact(p.profitAtHold) then
    -- Whole gold only: "@ 18g15s" was precisely the tail the column cut
    -- off in game. The exact figure is the Post price, one column over.
    -- GC.Util.IntText, not %d: WoW's own string.format raises "integer overflow
    -- attempting to store N" past +-2^31 copper (about 214,748g).
    local hold = p.profitAtHold >= 10000
      and GC.Util.IntText(math.floor(p.profitAtHold / 10000)) .. "g"
      or formatCell(p.profitAtHold)
    row.cells.profit:SetText(("%s %s@%s|r"):format(
      formatCell(profit), dimHex(), hold))
    setColor(row.cells.profit, profit < 0 and Theme.color.red or Theme.color.gold)
  else
    row.cells.profit:SetText(formatCell(profit))
    -- Minor (fix wave, sell honesty): "Unknown" beside a dim "~" market used to render in
    -- the row's ordinary fg -- a confident-looking pair next to an admittedly approximate
    -- number. Dim whenever there is no real number here; the gold/red hold-price branch
    -- above (a real number either way) is untouched.
    setColor(row.cells.profit, type(profit) == "number" and Theme.color.fg or Theme.color.fgDim)
  end
  -- "Unknown" (profit) sitting beside "UNLISTED" (status) read as one meaningless phrase.
  -- This column now says what to do about it, in a sentence, or names what is missing.
  local knownQty, exposureQty = p.knownQty or 0, p.exposureQty or 0
  if p.facts and p.facts.underpriced then
    -- Money leaving, silently. A listing posted against a thin cheap lot
    -- looks ordinary until that lot clears and the book springs back --
    -- which is how five Arcane Crystals bought at 70g ended up on sale at
    -- 18g against a 92g market. This is the one thing on the row that has
    -- to be read before anything else, so it takes the column and the
    -- alarm colour, and the advice moves aside for it.
    row.cells.status:SetText((GC.L["Listed at %s, far below market. Repost."]):format(
      formatCell(p.underpricedUnit)))
    setColor(row.cells.status, Theme.color.red)
  elseif p.recommendation then
    row.cells.status:SetText(GC.Sell._RecommendationText(p.recommendation))
    setColor(row.cells.status, Theme.color.fg)
  elseif bagQty > 0 then
    -- The advice column is not the place to report bookkeeping when the
    -- player is holding sellable stock: say what is missing to price it.
    -- "Waiting" when the answer already arrived and was "nothing on sale"
    -- is a lie that reads as the addon being slow -- name the real state.
    -- MINOR-1 (fix round 1): reuses the same age-gated `emptyKnown` the MARKET column
    -- decides its fallback from, above -- a bare `emptyAnswers[p.itemID]` here disagreed
    -- with MARKET once the answer went stale (MARKET said "~…", STATUS still said
    -- "Nothing listed").
    if p.displayMarketUnit == nil and emptyKnown then
      row.cells.status:SetText(GC.L["Nothing listed on the AH right now"])
    else
      row.cells.status:SetText(GC.L["Waiting for a live price"])
    end
    setColor(row.cells.status, Theme.color.fgDim)
  elseif not p.unresolved and (p.listedQty or 0) == 0 then
    -- Nothing in the bags AND nothing listed: the stock this row tracks is in the
    -- mail, the bank, or on another character. Cost coverage is a real question too,
    -- but "where is my ore?" is the one the player is actually asking here.
    row.cells.status:SetText(GC.L["Not in your bags or listed. Mail or bank?"])
    setColor(row.cells.status, Theme.color.fgDim)
  elseif p.coverage ~= "COMPLETE" then
    row.cells.status:SetText((GC.L["Cost unknown for %d of %d"]):format(
      math.max(0, exposureQty - knownQty), exposureQty))
    setColor(row.cells.status, Theme.color.fgDim)
  else
    row.cells.status:SetText("")
    setColor(row.cells.status, Theme.color.fg)
  end
  -- The deck's own three figures. Written for BOTH decks and shown per DECK_COLUMNS, so
  -- a cell never carries a number belonging to the deck the player is not looking at.
  local onListedDeck = S.filterMode == "listed" or S.filterMode == "cancelqueue"
  local rowUnit
  if onListedDeck and listedQty > 0 and exact(p.listedValue) then
    -- The average a live lot is actually standing at, which is what "your price" means
    -- once it is posted -- not what Post would choose for the stock still in the bags.
    rowUnit = math.floor(p.listedValue / listedQty)
  else
    rowUnit = effectivePostUnit(p)
  end
  -- YOU GET answers "what does this row fetch if I click Post", so on the post deck it is
  -- counted over what one click LISTS -- the largest stack for a normal item, the whole
  -- pool for a commodity (position.postableQty, see Core/SellPositions). Counting the bag
  -- sum quoted a figure four fifths of which stayed in the bags. Fewer, when the seller asked
  -- one Post for fewer (the panel's "how many").
  -- After the auction house's 5%, as the totals under the list add it up: what the mail brings.
  local net
  if onListedDeck then net = rowUnit and GC.SellPositions.Net(listedQty, rowUnit) or nil
  else net = ROW.postNet(p) end
  row.cells.gross:SetText(net and formatCell(net) or "-")
  setColor(row.cells.gross, net and Theme.color.fg or Theme.color.fgDim)
  row.cells.price:SetText(rowUnit and formatCell(rowUnit) or "-")
  -- A lot the cancel queue calls urgent is priced far under the market: that figure is
  -- the problem, and it is the one on this row that goes red.
  local queuedLot = onListed and ROW.queuedLot(p) or nil
  setColor(row.cells.price, (queuedLot and queuedLot.urgent and Theme.color.red)
    or (rowUnit and Theme.color.fg) or Theme.color.fgDim)
  local margin, marginTone = UI.fmt.margin(rowUnit, paidUnit)
  if margin then
    row.grossNote:SetText(margin)
    setColor(row.grossNote, marginTone)
  else
    -- Nothing is "no price yet"; the words are "no receipt, so the margin is not a number
    -- anybody can know". Conflating them is what made Unknown read as broken.
    -- Some units with a cost and some without says so, with the count: a bare "no cost" there
    -- read as nothing known, on a position whose inspector listed what two of its six had cost
    -- (owner's client, 2026-11-10). The words are the row tag's, which a queue reason displaces.
    local uncosted = p.coverage == "PARTIAL" and math.max(0, (p.heldQty or p.exposureQty or 0) - (p.knownQty or 0)) or 0
    row.grossNote:SetText(rowUnit and not paidUnit
      and (uncosted > 0 and (GC.L["no cost for %d"]):format(uncosted) or GC.L["no cost"]) or "")
    setColor(row.grossNote, Theme.color.fgDim)
  end
  -- Where rowUnit stands in the live book. The marks count price levels from the
  -- cheapest; the lit one is where this price lands -- gold for a price about to be
  -- posted, the watch blue for a lot already standing there, the same two colours the
  -- book itself uses for the same two facts.
  -- Units under the price, what THE BOOK's marker says (SellViewModel.UnitsAhead), and the words
  -- for them, PlaceWords': a lot level with others is "tied with N", a commodity about to be
  -- posted is first at its price (goldcap-addon#59).
  local standing = rowUnit and GC.SellViewModel.Standing
    and GC.SellViewModel.Standing(p, rowUnit) or nil
  local standWords, place
  if standing and GC.SellViewModel.PlaceWords then
    standWords, place = GC.SellViewModel.PlaceWords(p, standing, onListedDeck)
  end
  local lit = onListedDeck and Theme.color.watch or Theme.color.gold
  -- Past the last mark the last one lights: a lot behind more levels than there are marks read
  -- as five grey ticks and nothing (owner's MY LOTS, 2026-11-21).
  local litSlot = standing and math.min(standing.slot, #row.standMarks) or nil
  for slot, mark in ipairs(row.standMarks) do
    if not standing then
      -- No book, no marks: five grey ticks beside nothing read as a broken widget.
      mark:SetColorTexture(1, 1, 1, 0) -- untinted
    elseif slot == litSlot then
      mark:SetColorTexture(lit[1], lit[2], lit[3], 1)
    else
      local ink = GC.Kit.Tokens.color.ink
      mark:SetColorTexture(ink[1], ink[2], ink[3], slot < litSlot and 0.32 or 0.10)
    end
  end
  -- The words under the marks, on both decks, as DEALS has them (owner, 2026-11-21: MY LOTS showed
  -- only the marks, its count up on the stock line).
  if not standWords then
    row.priceStand:SetText("")
  elseif place == "first" then
    row.priceStand:SetText(standWords)
    setColor(row.priceStand, Theme.color.green)
  else
    row.priceStand:SetText(standWords)
    -- Gold where those units are why the lot is worth cancelling; quiet on one being held.
    setColor(row.priceStand, (queuedLot and not queuedLot.urgent)
      and (Theme.color.goldHi or Theme.color.gold) or Theme.color.fgDim)
  end
  if onListed and listedQty > 0 and UI.Sold.summary then UI.Sold.PaintLive(row, p) end
  -- Stock in the bags posts from the row's own Post or from the dock's POST, the same click
  -- (UI.Dock.OnPostClick) at the same price and number (owner, 2026-10-10: keep the row's, "it is
  -- handy"). Set cost is bookkeeping and stays available whenever there is no stock to act on;
  -- the expansion carries it in either case.
  if onListed and (ROW.cancelLot(p) or ROW.cancelBusy(p)) and (queuedLot or not UI.chips.nocost or not UI.CostDialog.CanSetCost(p)) then
    -- MY LOTS' own control, on every row with a lot up, HOLDING's too (owner, 2026-12-11): the press
    -- is the decision, and cancels at once (ROW.cancelNow, UI/Sell/Sold.lua). Under NO COST a row
    -- not worth cancelling keeps Set cost, which is what that chip is for.
    showRowAction(row, "Cancel lot", function() ROW.cancelNow(row) end)
  elseif bagQty > 0 and not onListed then
    showRowAction(row, "Post", function() UI.Dock.OnPostClick(row) end)
    -- Its price is being checked: the press would only wait for it (Post.PreparePost).
    if GC.SellWalk.Pricing(p) then row.action:SetLabel(GC.L["Pricing…"]) end
  elseif UI.CostDialog.CanSetCost(p) then
    showRowAction(row, GC.L["Set cost"], function() UI.CostDialog.OpenCostDialog(p) end)
  elseif UI.CostDialog.CanRetire(p) then
    -- NOT ON HAND: the player says where the units went, with a second click (UI/Sell/CostDialog.lua).
    showRowAction(row, UI.CostDialog.RetireAsked(p) and "Sold/used?" or "Sold/used",
      function() UI.CostDialog.Retire(row) end)
  else
    row.action:Hide()
  end
end

-- A heading in the list's own column: the NOT ON HAND fold, a MY LOTS section, the waiting stock.
function Row.PaintHeading(row, entry)
  if entry.kind == "fold" then
    -- "+" and "-" rather than an arrow: only in-game-proven punctuation goes on screen (the
    -- bundled face drew tofu for the arrows the design used).
    row.sectionLabel:SetText((entry.open and "- " or "+ ")
      .. (GC.L["NOT ON HAND %d"]):format(entry.count)
      .. "  " .. dimHex() .. GC.L["in the mail, the bank or on another character"] .. "|r")
    UI.CostDialog.PaintFoldAction(row, entry) -- Sold/used all
  elseif entry.kind == "section" then
    row.sectionLabel:SetText(ROW.sectionText(entry.section))
    row.groupHint = entry.section.id == "selling" and UI.Dock.HeldBackHint() or nil -- the hover's facts
    row.action:Hide()
  else
    local title, aside = ROW.waitText(entry)
    row.sectionLabel:SetText(title)
    row.sectionHint:SetText(aside or "")
    row.action:Hide()
  end
end

-- How a row looks for its kind this render, after its cells are filled: a position's card, the open
-- position's ring, the surface's fill, what it puts away of the last kind's widgets, which of the
-- three name widgets shows, the icon, and the layout (the list's columns, or the panel's).
function Row.Style(row, entry)
  local p = entry.position
  -- The card, hierarchy and the icon are decided here, after the cells are filled, because
  -- only `entry.kind` distinguishes a position from one of its expanded children. Exactly
  -- one of row.cells.item / row.subItem / row.sectionLabel is shown per row -- the other
  -- two are hidden here rather than merely left un-set, since rows are pooled and rebound
  -- to a different kind on every render (a "batch" this pass can be a "position" the next).
  local zc2 = Theme.color.zebra
  -- An OPEN position and the panel beside it are one block, so its card wears the gold the
  -- panel's own rail does in place of the glass. Without it the pair read as two unrelated things.
  local open = entry.kind == "position" and UI.expanded[p.positionKey]
  -- A render rebinds pooled rows under a cursor that has not moved, and no OnLeave comes: the
  -- hover stayed lit on whatever row the slot now holds, a band over the wrong card after a
  -- refresh moved the list (owner, 2026-11-22). Lit only where the cursor is.
  local hovered = not row.inPanel and row.IsMouseOver ~= nil and row:IsMouseOver() or false
  if hovered then row.highlight:Show() else row.highlight:Hide() end
  if open then
    local gc3 = Theme.color.gold
    row.zebra:SetVertexColor(gc3[1], gc3[2], gc3[3], 0.10)
    row.selectRing:Show()
  else
    row.zebra:SetVertexColor(zc2[1], zc2[2], zc2[3], zc2[4] or 0.035)
    row.selectRing:Hide()
  end
  if entry.kind == "position" and not open and not entry.panel then row.cardRing:Show() else row.cardRing:Hide() end
  -- The drawer is a SURFACE, not a shaded row: at the well's usual half alpha the window
  -- behind it (and, docked, the auction house's own art at the edges) mixed straight
  -- through and left the panel looking washed out rather than the flat panel colour the
  -- design is drawn in. Every other sub-row keeps the translucent well, so this is set on
  -- both branches -- rows are pooled and one would otherwise inherit the other's fill.
  local pnc = Theme.color.panel
  local phc2 = Theme.color.panelHi
  if entry.kind == "drawer" then
    row.well:SetVertexColor(pnc[1], pnc[2], pnc[3], 1)
  else
    row.well:SetVertexColor(phc2[1], phc2[2], phc2[3], 0.5)
  end
  -- Pooled rows are rebound to a different kind on every render, so a book row's own
  -- widgets have to be put away by whatever kind takes the row next.
  if entry.kind ~= "price" and entry.kind ~= "drawer" then
    UI.Inspector.PutAway(row)
    -- Every kind but the head gets the row button back.
    -- ...at the row's own height for a position, where it is the control the row exists for.
    row.action:SetSize(86, entry.kind == "position" and ROW.BUTTON_H or 18)
    if row.action.SetVariant then row.action:SetVariant("ghost") end
    -- A position's button and a cancel's: capitals in gold (red for the one that cancels) on the
    -- ghost's glass, with no outline, the lettering of the dock's SKIP and the deck switch (owner,
    -- 2026-10-10: the outlined "Post" read as a box of its own beside every price). The fill stays
    -- the quiet ghost, so a list of ten does not become ten gold bars.
    local cancels = row.action.helpKey == "Cancel lot"
    local lettered = entry.kind == "position" or cancels
    if row.action.SetUppercase then row.action:SetUppercase(lettered) end
    if lettered and row.action.text and row.action.text.SetTextColor then
      local lettering = cancels and ROW.cancelInk(entry.kind == "position" and entry.position or nil)
        or Theme.color.goldHi or Theme.color.gold
      row.action.text:SetTextColor(lettering[1], lettering[2], lettering[3], 1)
    end
    if row.action.SetRing then row.action:SetRing(nil) end
  end
  if entry.kind ~= "group" and entry.kind ~= "batch" then row.sectionHint:Hide() end
  -- Same rule, and the drawer has the most to put away: five book lines and four headings.
  -- A pooled row that painted a panel last render would otherwise keep every one of them
  -- on top of whatever line it becomes next.
  if entry.kind ~= "drawer" then
    UI.Book.PutAway(row)
  end
  -- The selling mark is a position's on the posting deck alone (renderRows sets entry.selling).
  if entry.kind ~= "position" or entry.selling == nil then
    row.markSelling = nil
    row.mark:Hide()
  end
  -- The second lines belong to a position alone; a pooled row that was one last render
  -- must not keep its queue marks under a lot or a batch.
  local twoLine = entry.kind == "position"
  if twoLine then row.priceStand:Show(); row.grossNote:Show()
  else row.priceStand:Hide(); row.grossNote:Hide() end
  for _, mark in ipairs(row.standMarks) do
    if twoLine then mark:Show() else mark:Hide() end
  end
  if entry.kind == "position" then
    row.spine:Hide()
    row.divider:Hide() -- a card has its own edge
    row.zebra:Show()
    row.well:Hide()
    row.cells.item:Show()
    row.itemStock:Show()
    row.subItem:Hide()
    row.sectionLabel:Hide()
    row.sectionRule:Hide()
    local icon = nil
    if p.itemID and C_Item and C_Item.GetItemIconByID then
      local ok, texture = pcall(C_Item.GetItemIconByID, p.itemID)
      icon = ok and texture or nil
    end
    -- Item 4 (addon polish batch): no icon means nothing to indent past -- the old
    -- unconditional 26 left the name floating in a blank gap for a row with no
    -- resolvable icon.
    -- The selling mark, where the deck has marks: every row's icon and name make room for one,
    -- so the names line up under ITEM whether this row has a mark to draw or not.
    local markW = entry.markRoom and ROW.MARK_W or entry.ringRoom and UI.Sold.RING_PAD or 0
    if entry.selling ~= nil then
      ROW.paintMark(row, entry.selling, entry.done)
      row.mark:Show()
    end
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", row, "LEFT", 4 + markW, 0)
    row.itemInset = (icon and (ROW.ICON + 10) or 0) + markW
    if icon then row.icon:SetTexture(icon); row.icon:Show() else row.icon:Hide() end
  elseif UI.Sold.KINDS[entry.kind] then
    UI.Sold.Style(row, entry)
  elseif entry.kind == "fold" or entry.kind == "section" or entry.kind == "waitHead"
      or entry.kind == "waitItem" then
    -- A heading in the list's own column, not a child of the row above it: no spine, no
    -- well, and the label starts where the item names do.
    row.itemInset = 2
    row.icon:Hide(); row.spine:Hide(); row.divider:Hide()
    row.zebra:Hide(); row.well:Hide()
    row.cells.item:Hide(); row.itemStock:Hide(); row.subItem:Hide()
    row.sectionLabel:Show(); row.sectionRule:Show()
    row.sectionRule:ClearAllPoints()
    row.sectionRule:SetPoint("LEFT", row.sectionLabel, "RIGHT", Theme.pad.s, 0)
    row.sectionRule:SetPoint("RIGHT", row, "RIGHT", -Theme.pad.s, 0)
    -- The fold's rule stops short of its Sold/used all.
    if entry.kind == "fold" and row.action:IsShown() then
      row.sectionRule:ClearAllPoints()
      row.sectionRule:SetPoint("LEFT", row.sectionLabel, "RIGHT", Theme.pad.s, 0)
      row.sectionRule:SetPoint("RIGHT", row.action, "LEFT", -Theme.pad.s, 0)
    end
    -- The fold is a control and wears gold; a section is a caption and stays quiet.
    local fgc = entry.kind == "fold" and Theme.color.gold or Theme.color.fgMuted
    row.sectionRule:SetColorTexture(fgc[1], fgc[2], fgc[3], entry.kind == "fold" and 0.25 or 0.12)
    setColor(row.sectionLabel, fgc)
    -- An item waiting for its key is a line under that heading, not a heading of its own.
    if entry.kind == "waitItem" then row.sectionRule:Hide() end
    -- The waiting heading's aside, from its title to the list's edge, where the rule would run.
    -- It wraps, and the heading grows to hold it (row.fitHeight, read by List.RenderRows): "open
    -- the auction house once so GoldCap can tell how these sell" is wider than that in English.
    if entry.kind == "waitHead" then
      row.sectionRule:Hide()
      row.sectionHint:ClearAllPoints()
      row.sectionHint:SetPoint("LEFT", row.sectionLabel, "RIGHT", Theme.pad.m, 0)
      row.sectionHint:SetPoint("RIGHT", row, "RIGHT", -Theme.pad.s, 0)
      row.sectionHint:SetWordWrap(true) -- and no line limit: nothing else on a row sets one on it
      row.sectionHint:Show()
      row.sectionHint:SetText(row.sectionHint:GetText() or "") -- laid out at this width (Book.Layout)
      local h = row.sectionHint.GetStringHeight and row.sectionHint:GetStringHeight()
      if h then row.fitHeight = math.ceil(h + 2 * ROW.PAD) end
    end
  else
    row.itemInset = 34
    row.icon:Hide()
    row.spine:Show()
    row.divider:Hide() -- a group's children are bracketed by the spine, not sliced by rules
    -- The well, not the zebra: a sub-row sits on a nested fill instead of the list's own
    -- banding, so an expanded group reads as one bracketed unit (the spine is the other
    -- half of that cue) rather than as more top-level rows in the same alternating list.
    row.zebra:Hide()
    row.well:Show()
    row.cells.item:Hide()
    row.itemStock:Hide()
    if entry.kind == "group" then
      row.subItem:Hide()
      row.sectionLabel:Show()
      row.sectionRule:Show()
    else
      row.subItem:Show()
      row.sectionLabel:Hide()
      row.sectionRule:Hide()
    end
  end
  if entry.panel then
    -- The panel is the surface these sit on: no well, no spine bracketing them to a row
    -- that is a column away.
    row.spine:Hide(); row.well:Hide(); row.zebra:Hide()
    UI.Inspector.LayoutDetailRow(row)
  else
    UI.List.LayoutCells(row)
  end
  if row.iconFrame then row.iconFrame:SetShown(row.icon:IsShown()) end
  UI.Sold.Sync(row, entry)
  if row.nameFrame then
    -- Classic's rows are the square name frame: the glass wash is not drawn over it.
    row.nameFrame:SetShown(row.zebra:IsShown())
    row.zebra:Hide()
  end
end
