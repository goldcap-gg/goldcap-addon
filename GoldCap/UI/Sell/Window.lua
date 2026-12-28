-- The Sell list's window: which of the list's entries (UI.List.RenderRows builds them all) get a
-- pooled row, where each entry stands, and the rows bound again as the list scrolls. Its own file
-- because UI/Sell/List.lua sits at the folder's size limit.
local _, GC = ...

local S = GC.SellState
local Walk = GC.SellWalk
local UI = GC.SellUI
local List = UI.List
local ROW, INSP = UI.ROW, UI.INSP
local Dock, Post = UI.Dock, GC.SellPost
local itemName = GC.SellUtil.itemName

-- The TO POST deck's last section: stock in the bags the tab cannot key yet (the client has
-- not said whether it is a commodity, or cannot give its ItemKey -- GC.Sell._waitingStock).
-- It used to be left out without a word. A heading and a line per item; nothing to post from
-- until the client answers, and then the rescan files it (GC.Sell.OnItemKeyInfo). The search
-- narrows it like every other row.
function ROW.pushWaiting(entries)
  local shown = {}
  for _, waiting in ipairs(GC.Sell._waitingStock or {}) do
    local name = type(waiting.itemName) == "string" and waiting.itemName ~= "" and waiting.itemName
      or itemName(waiting.itemID)
    -- ...and the group the GROUPS row picked, by the item's own ID: such stock has no key yet.
    local inGroup = GC.Sell.InPickedGroup("item:" .. tostring(waiting.itemID))
    if inGroup and (not UI.chips.search or name:lower():find(UI.chips.search, 1, true)) then
      shown[#shown + 1] = { kind = "waitItem", name = name, quantity = waiting.quantity,
        position = { itemID = waiting.itemID, itemName = name } }
    end
  end
  if #shown == 0 then return end
  entries[#entries + 1] = { kind = "waitHead", count = #shown, position = { itemID = 0 } }
  for _, entry in ipairs(shown) do entries[#entries + 1] = entry end
end

-- The heading's title, and its aside for the heading's own hint cell (Row.PaintHeading): run on in
-- the label, the aside went past the list's edge and was cut mid-word (final review M1).
function ROW.waitText(entry)
  if entry.kind == "waitHead" then
    local open = GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()
    return UI.fmt.count(GC.L["WAITING FOR THE AUCTION HOUSE %d"], entry.count),
      open and GC.L["the auction house has not sent details for these yet"]
        or GC.L["open the auction house once so GoldCap can tell how these sell"]
  end
  return ("%s ×%d"):format(entry.name, entry.quantity or 0)
end

-- The list draws the rows on screen and no more. A row of MY LOTS is some fifty textures and
-- strings, and with hundreds of lots shown at once the client stopped drawing the list at all:
-- black, with no error, the tooltips and the scroll still working (owner's 498 lots, WoW: Forever,
-- 2026-12-02). Every entry keeps its place and height in the list (List.Layout), so the scroll
-- area is as tall as before; a pooled row is bound only to the entries within a screen of the one
-- in view (List.Place), and the scroll binds the rest as they come near (List.OnScroll).
-- Functions on List, as the rest of the list is (UI/Sell/List.lua sits near Lua 5.1's limits).
List.OVERSCAN = 1      -- screens drawn above and below the one in view
List.REPLACE = 0.5     -- of a screen scrolled before the rows are bound again
List.VIEW_FALLBACK = 600 -- px, while the scroll frame cannot say how tall it is
List.ALL_UP_TO = 40    -- entries: a list no longer is drawn whole, as it always was

-- Which entry a measured height belongs to, across renders. By deck and by look too: a position's stock
-- line says other things on MY LOTS than on TO POST, and may wrap on one and not the other.
function List.EntryKey(entry)
  local p = entry.position or {}
  return table.concat({ List.ctx and List.ctx.onListed and "lots" or "post", ROW.look, entry.kind, tostring(p.positionKey or p.itemID or ""),
    entry.section and entry.section.id or "", entry.lot and entry.lot.auctionID or "",
    entry.sold and entry.sold.positionKey or "" }, ":")
end

-- An entry's height before its row has measured it: what a row of its kind is at least.
function List.Estimate(entry)
  local fixed = UI.Sold.HEIGHT[entry.kind]
  if fixed then return math.max(UI.rowHeight, fixed) end
  if UI.Sold.CARDED[entry.kind] then return ROW.H end
  return (entry.slots or 1) * UI.rowHeight
end

-- The heights rows measured, by entry. Kept across a change of width or font scale: a height
-- measured at another width is nearer the truth than the estimate, and the row measures it again
-- once it is drawn (List.Place), holding the view still. Wiped with a width, the view would land
-- on other lots every time a position is opened and its panel narrows the list.
function List.Heights()
  List.heights = List.heights or {}
  return List.heights
end

-- Where every list entry stands (entry.y) and how tall it is (entry.h): measured, else estimated.
-- The panel's entries are all drawn and placed as they are bound.
function List.Layout()
  local heights, y = List.Heights(), 0
  for _, entry in ipairs(List.entries) do
    if not entry.panel then
      entry.y, entry.h = y, heights[List.EntryKey(entry)] or List.Estimate(entry)
      y = y + entry.h
    end
  end
  List.total = y
end

-- The entries drawn wherever the list is scrolled: the open position's row, and on the posting
-- deck the dock's item, the first two of the walk and the four after the dock's item, so that
-- UI.Dock.Current and Dock.MoveOn find their rows without a render (a render in the click that
-- posts is what WoW: Forever's taint engine refuses).
function List.Pin(entries, onListed)
  local walk, chosen = {}, nil
  local queued = not onListed and UI.Dock.Queued() or {}
  for i, entry in ipairs(entries) do
    local p = entry.position
    if entry.kind == "position" and not entry.panel and type(p.positionKey) == "string" then
      if UI.expanded[p.positionKey] then entry.pinned = true end
      if (p.bagQty or 0) > 0 then
        if p.positionKey == S.dockKey then chosen = i end
        if queued[p.positionKey] then walk[#walk + 1] = i end
      end
    end
  end
  if onListed then return end
  local current = chosen or walk[1]
  if current then entries[current].pinned = true end
  local after = 0
  for n, i in ipairs(walk) do
    if n <= 2 then entries[i].pinned = true end
    -- Four: the dock passes over items whose price is not in yet (UI.Dock.Current), and the rows
    -- it may land on have to be drawn for it to find them.
    if current and i > current and after < 4 then entries[i].pinned, after = true, after + 1 end
  end
end

-- The queue moved without a render (GC.SellCompose.Queue: a price typed in the dock, SKIP, a
-- level picked in the book): the dock's item and the walk's next ones are pinned again, and a row
-- bound for any not drawn yet. Never in the click that posts, which reads the rows only.
function List.Repin()
  local entries = List.entries
  if not (entries and List.ctx and List.placedTop) then return end
  for _, entry in ipairs(entries) do entry.pinned = nil end
  List.Pin(entries, List.ctx.onListed)
  local bound = {}
  for _, row in ipairs(UI.rows) do
    if row.entryIndex then bound[row.entryIndex] = true end
  end
  local missing = false
  for i, entry in ipairs(entries) do
    if entry.pinned and not bound[i] then missing = true break end
  end
  if not missing or not Walk.Shown() or List.Leaving() then return end
  if S.postingRow or S.repostingRow or S.removingRow then
    S.deferredRender = true
    return
  end
  List.Place(false)
end

-- How tall the view is and how far it is scrolled, the offset held inside this render's list.
function List.View()
  local scroll = UI.container and UI.container.scroll
  local view = scroll and scroll.GetHeight and scroll:GetHeight() or 0
  if not view or view <= 0 then view = List.VIEW_FALLBACK end
  local top = scroll and scroll.GetVerticalScroll and scroll:GetVerticalScroll() or 0
  return view, math.max(0, math.min(top or 0, (List.total or 0) - view))
end

-- A row at `y` on its surface.
function List.Anchor(row, y)
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", row.surface, "TOPLEFT", 0, -y); row:SetPoint("TOPRIGHT", row.surface, "TOPRIGHT", 0, -y)
  -- Where it was placed, for a closing gap to move it from (List.Leave).
  row.placedY = y
end

-- Binds entry `i` to a pooled row at `y` on its surface and paints it. Answers the row's height.
function List.Bind(row, entry, i, y)
  -- One pool, two surfaces. A row is re-parented only when its entry moves between them,
  -- which a position being opened or shut does and a re-price never does -- so the price
  -- box a seller is typing into is not touched by the renders their typing causes.
  local surface = entry.panel and UI.detailContent or UI.content
  row.inPanel = entry.panel == true
  if surface and row.surface ~= surface then
    row.surface = surface
    if row.SetParent then row:SetParent(surface) end
  end
  -- The entry's place in the list: pooled rows are not in the list's order once the scroll has
  -- bound some of them (UI.Dock.Current reads this).
  row.entryIndex = i
  -- Slot-based placement: an entry may claim several ROW_HEIGHT slots (entry.slots) so that one
  -- row can be a PANEL instead of a line. A position in the list is at least ROW.H tall.
  local card = UI.Sold.CARDED[entry.kind] and not entry.panel
  local base = card and ROW.H or (entry.slots or 1) * UI.rowHeight
  row:Show()
  List.Anchor(row, y)
  -- Opaque: a pooled row may have been the one fading.
  if row.SetAlpha then row:SetAlpha(1) end
  row:SetHeight(base)
  row.kind, row.position, row.batch, row.lot = entry.kind, entry.position, entry.batch, entry.lot
  -- Read by this row's own OnEnter (Row.CreateRow) to decide whether to add a tooltip line about the
  -- number this row is showing. Reset for every kind, not just "position": rows are pooled
  -- and rebound, so a flag left set from an earlier position would otherwise ride along onto
  -- an unrelated expansion sub-row.
  row.marketFallback, row.groupHint = false, nil
  local p = entry.position
  local lotID = entry.lot and entry.lot.auctionID or 0
  row.renderEntryID = table.concat({ List.generation, i, entry.kind, p.scopeKey or "", p.positionKey or "", lotID }, ":")
  List.ClearCells(row)
  if entry.kind == "position" then
    UI.Row.PaintPosition(row, entry, List.ctx)
  elseif entry.kind == "drawer" then
    INSP.paintHead(row, p, entry.detail)
  elseif entry.kind == "section" or entry.kind == "waitHead" or entry.kind == "waitItem" then
    UI.Row.PaintHeading(row, entry)
  elseif UI.Sold.KINDS[entry.kind] then
    UI.Sold.Paint(row, entry)
  elseif entry.kind == "batch" then
    UI.CostDialog.PaintBatch(row, entry)
  else
    UI.Inspector.PaintPanelRow(row, entry, List.bagSnapshot)
  end
  row.fitHeight = nil
  -- A pooled row takes nothing of the cancel it last stood for, and shows its own.
  if row.cancelState then
    row.cancelState = nil
    if row.action.SetBusy then row.action:SetBusy(false) end
    row.action:Enable()
  end
  UI.Row.Style(row, entry)
  if row.action then ROW.paintCancel(row) end
  -- Taller when its words wrap: Row.Style measured them (a card's name and stock line, the
  -- waiting heading's aside).
  local height = math.max(base, row.fitHeight or 0)
  row:SetHeight(height)
  return height
end

-- Binds the entries to draw (List.Pin's, every panel entry, and those within List.OVERSCAN
-- screens of the view) to pooled rows and puts the rest of the pool away. `full`, from a render:
-- every row is bound afresh, in the list's order. From the scroll: a row whose entry is still
-- drawn keeps it untouched, so the row under a still cursor and the panel's rows stay as they are.
-- A row's measured height differing from the one the layout assumed moves the entries under it,
-- and the view is held on the entry at its top so the list does not jump.
function List.Place(full)
  local entries, rows, heights = List.entries, UI.rows, List.Heights()
  local view, top = List.View()
  local from, to = top - view * List.OVERSCAN, top + view * (1 + List.OVERSCAN)
  local keep, free, order = {}, {}, {}
  local all = #entries <= List.ALL_UP_TO
  for i, entry in ipairs(entries) do
    if all or entry.panel or entry.pinned or (entry.y + entry.h > from and entry.y < to) then order[#order + 1] = i end
  end
  local wanted = {}
  for _, i in ipairs(order) do wanted[i] = true end
  for _, row in ipairs(rows) do
    local i = row.entryIndex
    if not full and i and wanted[i] and not keep[i] and row.renderEntryID then keep[i] = row
    else free[#free + 1] = row end
  end
  local nextFree, detailHeight, moved = 1, 0, false
  for _, i in ipairs(order) do
    local entry = entries[i]
    if not keep[i] then
      local row = free[nextFree]
      if row then nextFree = nextFree + 1
      else
        row = UI.Row.CreateRow(UI.content)
        rows[#rows + 1] = row
      end
      local height = List.Bind(row, entry, i, entry.panel and detailHeight or entry.y)
      if entry.panel then detailHeight = detailHeight + height
      else
        heights[List.EntryKey(entry)] = height
        moved = moved or height ~= entry.h
      end
    end
  end
  for n = nextFree, #free do
    local row = free[n]
    row.entryIndex, row.renderEntryID = nil, nil
    row:Hide()
  end
  if moved then
    local first
    for i, entry in ipairs(entries) do
      if not entry.panel and entry.y + entry.h > top then first = i break end
    end
    local was = first and entries[first].y
    List.Layout()
    for _, row in ipairs(rows) do
      if row.entryIndex and not row.inPanel then List.Anchor(row, entries[row.entryIndex].y) end
    end
    -- Measured from what was actually placed, not from #entries: a multi-slot entry occupies
    -- more than one row's worth, and a scroll child sized by entry COUNT would clip the drawer.
    UI.content:SetHeight(math.max(UI.rowHeight, List.total))
    local scroll = UI.container.scroll
    if was and top > 0 and entries[first].y ~= was and scroll.SetVerticalScroll then
      List.placing = true
      -- The scroll range follows the new height first, or the offset is held to the old one.
      if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
      scroll:SetVerticalScroll(math.max(0, top + entries[first].y - was))
      List.placing = false
    end
  else
    UI.content:SetHeight(math.max(UI.rowHeight, List.total))
  end
  if full and UI.detailContent then UI.detailContent:SetHeight(math.max(UI.rowHeight, detailHeight)) end
  List.placedView, List.placedTop = List.View()
end

-- The scroll moved or the view changed size: once it has gone half a screen from where the rows
-- were bound, binds them again around it. Held, as a render is, while a post, a repost or a cancel
-- is armed (its pin is a pooled row) or a posted row is fading out; the render after it binds them.
function List.OnScroll()
  if List.placing or not (List.entries and UI.content and List.placedTop) then return end
  if not Walk.Shown() then return end
  local view, top = List.View()
  if view == List.placedView and math.abs(top - List.placedTop) < view * List.REPLACE then return end
  if S.postingRow or S.repostingRow or S.removingRow then
    S.deferredRender = true
    return
  end
  if List.Leaving() then return end
  List.Place(false)
  List.Settle()
  -- The dock's gold edge and the keys' frame are painted on the rows (UI/Sell/PostPanel.lua).
  UI.Dock.PaintQueueButton()
end

-- The dock's item, moved here from UI/Sell/Dock.lua, which sits at the folder's size limit: the
-- rows it reads are the ones List.Pin above keeps drawn.
-- The positions POST walks, by key (UI.List.Pin draws their rows from the same set).
function Dock.Queued()
  local queued = {}
  for _, entry in ipairs(S.queueEntries) do queued[entry.positionKey] = true end
  -- ...and what the queue held back but the player marked: the walk stops at it too, and the dock
  -- says in red why GoldCap would not list it (owner, 2026-10-10: two items held back below what
  -- they cost, and SKIP on the first left the second unoffered). Not one whose last post may
  -- still go up: that one waits. Nor one with enough up already, whatever else holds it (`also`).
  for _, skip in ipairs(S.queueSkipped) do
    if skip.reason ~= "awaiting_answer" and skip.reason ~= "enough_listed" and skip.also ~= "enough_listed" then
      queued[skip.positionKey] = true
    end
  end
  return queued
end

-- The item the dock posts: the one a post of ours is out for while it is (its CONFIRM must stay
-- reachable however the queue moves meanwhile -- review), else the one the player put there by
-- clicking its row (S.dockKey), else the first item of the queue in the list's own order, top to
-- bottom -- not the queue's value order: by value a part-posted water stood in front of the linen
-- marked beside it (owner, 2026-10-10).
-- Returns that item's rendered position row, which is what the Post machinery pins (Services/
-- Sell/Post.lua), and the row of the item after it. The list draws only the rows near the view,
-- but always these (UI.List.Pin), so the dock never renders to find one: a render in the click
-- that posts is what WoW: Forever's taint engine refuses (final review C1). `row:IsShown()`,
-- never `row.shown`: a real Frame has no such field (spec/ui_widget_field_spec.lua).
function Dock.Current()
  if S.filterMode == "listed" or S.filterMode == "cancelqueue" then return nil, nil end
  local queued = Dock.Queued()
  local chosen
  local walk, at = {}, {}
  for index, row in ipairs(UI.rows or {}) do
    -- The list's order: the scroll binds pooled rows out of it (UI.List.Place).
    at[row] = row.entryIndex or index
    if row.IsShown and row:IsShown() and row.kind == "position" and row.position
        and type(row.position.positionKey) == "string" and (row.position.bagQty or 0) > 0 then
      local key = row.position.positionKey
      if key == S.dockKey then chosen = row end
      if queued[key] then walk[#walk + 1] = row end
    end
  end
  table.sort(walk, function(a, b) return at[a] < at[b] end)
  local out = S.postingRow
  if not (out and out.kind == "position" and out.IsShown and out:IsShown()) then out = nil end
  local current = out or chosen or walk[1]
  -- The conveyor (owner, 2026-12-04): an item whose price is not in yet gives way to the next one
  -- that has one, so POST and the post-next key post at once instead of waiting on a check. Not the
  -- one a post is out for, nor one the player put here by key or by opening its row: it waits.
  local picked = chosen and (S.dockPicked == chosen.position.positionKey or UI.expanded[chosen.position.positionKey])
  if current and current ~= out and not picked and not Post.Ready(current.position) then
    for _, row in ipairs(walk) do
      if at[row] > at[current] and Post.Ready(row.position) then current = row break end
    end
  end
  -- After it, the next marked item down the list, then round from the top (owner, 2026-10-11:
  -- the third item in the dock named the first as its next).
  local from, wrap = current and at[current] or 0, nil
  for _, row in ipairs(walk) do
    if row ~= current then
      if at[row] > from then return current, row end
      wrap = wrap or row
    end
  end
  return current, wrap
end

-- What the pricing walk keeps fresh between its passes (Services/Sell/Walk.lua).
GC.SellView.dockPosition = function()
  local current = Dock.Current()
  return current and current.position or nil
end
