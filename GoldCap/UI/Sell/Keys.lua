-- The SELL keys that choose what the posting dock (UI/Sell/Dock.lua) posts. Nothing here posts:
-- the post key is Dock.lua's onQueueClick, through onPostClick, as POST's click is.
local _, GC = ...

local S = GC.SellState
local Post = GC.SellPost
local UI = GC.SellUI
local Dock = UI.Dock
local ROW = UI.ROW

-- SELL: next item, previous item and skip item (Bindings.xml's GOLDCAP_SELL_NEXT/_PREV/_SKIP), so
-- the posting deck can be gone through from the keyboard as DEALS can: the keys choose the dock's
-- item, SELL: post next posts it. The item the keys put in the dock is framed in the list the way a
-- row under the cursor is (its wash) and shows the tooltip pointing at it shows, so the player sees
-- what it is before posting it. The frame follows the dock: once the item is posted or skipped the
-- dock moves on (Dock.MoveOn) and the next item takes the frame and the tooltip. The cursor coming
-- onto a row hands control back to the mouse (Dock.ClearKeyed, from the row's OnEnter). None of
-- the three posts anything.
Dock.keyed = false     -- whether the keys are in charge of the frame
Dock.keyedRow = nil    -- the row the frame is drawn on
Dock.keyedTip = nil    -- the positionKey whose tooltip the frame last drew
Dock.keyedCursor = nil -- where the cursor was at the last key press (GC.Util.CursorMark)

-- Whether the keys still have the list: in charge, and the cursor where it was at the last key
-- press. A row's OnEnter and OnLeave then come from the list sliding under a cursor at rest
-- (Dock.ScrollTo), and the row leaves the frame and its tooltip alone (UI/Sell/Row.lua).
function Dock.HoldsCursor()
  return Dock.keyed and GC.Util.CursorStill(Dock.keyedCursor)
end

-- The keys taking the list from the cursor: the row under it lets go of its wash, as if the cursor
-- had left it.
local function takeFromCursor()
  if Dock.keyed then return end
  for _, row in ipairs(UI.rows or {}) do
    if row.highlight and row.IsMouseOver and row:IsMouseOver() then row.highlight:Hide() end
  end
end

local function mouseOn(row)
  return row and row.IsMouseOver and row:IsMouseOver()
end

-- Draws the frame on `row` (the dock's item, from every render through paintQueueButton), and its
-- tooltip when the item changed, or when the item moved to another row and the tooltip still
-- stands on the old one. A tooltip another frame owns (a dock button's, a bag item's) is left to
-- it. A render while the tab or the window is not on screen lets the keys go instead.
function Dock.PaintKeyed(row)
  if not Dock.keyed then return end
  if not GC.SellWalk.Shown() then
    Dock.ClearKeyed()
    return
  end
  local previous = Dock.keyedRow
  if previous and previous ~= row and not mouseOn(previous) then previous.highlight:Hide() end
  if not (row and row.position) then
    Dock.ClearKeyed()
    return
  end
  Dock.keyedRow = row
  row.highlight:Show()
  local key = row.position.positionKey
  local tip = GameTooltip
  local stale = previous and previous ~= row and tip and tip.GetOwner and tip:IsShown() and tip:GetOwner() == previous
  if key ~= Dock.keyedTip or stale then
    Dock.keyedTip = key
    ROW.itemTooltip(row)
  end
end

function Dock.ClearKeyed()
  if not Dock.keyed then return end
  local row = Dock.keyedRow
  if row and not mouseOn(row) then row.highlight:Hide() end
  local tip = GameTooltip
  if row and tip and tip.GetOwner and tip:GetOwner() == row then tip:Hide() end
  Dock.keyed, Dock.keyedRow, Dock.keyedTip, Dock.keyedCursor = false, nil, nil, nil
end

-- The window hiding (UI/SniperFrame.lua's OnHide): the frame and its tooltip go with it.
function GC.Sell.ReleaseKeys() Dock.ClearKeyed() end

-- The items the dock can hold, in the list's order: a position the player has some of in the bags,
-- on the list itself (not a line inside an open panel). The list's entries, not its rows: the
-- list draws only the rows near the view (UI.List.Place), and the item after the dock's may be a
-- screen away.
function Dock.KeyRows()
  local list = {}
  for _, entry in ipairs(UI.List.entries or {}) do
    if entry.kind == "position" and not entry.panel and entry.position
        and type(entry.position.positionKey) == "string" and (entry.position.bagQty or 0) > 0 then
      list[#list + 1] = entry
    end
  end
  return list
end

-- Scrolls the list just enough to show `row` whole.
function Dock.ScrollTo(row)
  local scroll = UI.container and UI.container.scroll
  if not (scroll and UI.content and row) then return end
  local top, rowTop, rowBottom = UI.content:GetTop(), row:GetTop(), row:GetBottom()
  if not (top and rowTop and rowBottom) then return end
  local offset, height = top - rowTop, rowTop - rowBottom
  local current, shown = scroll:GetVerticalScroll(), scroll:GetHeight()
  local target = current
  if offset < current then target = offset elseif offset + height > current + shown then target = offset + height - shown end
  target = math.max(0, math.min(target, scroll:GetVerticalScrollRange()))
  if target ~= current then scroll:SetVerticalScroll(target) end
end

-- Puts an item in the dock, by positionKey, its price waited for; an open item panel goes along. For the
-- keys below, and for a POST held because enough are up (Dock.lua's onPostClick). Draws the list, so
-- never on the way to a protected call.
function Dock.Take(key)
  Post.WalkAway()
  S.dockKey, S.dockPicked = key, key
  if next(UI.expanded) then
    for other in pairs(UI.expanded) do UI.expanded[other] = nil end
    UI.expanded[key] = true
  end
  UI.List.RenderRows()
end

-- SELL: next item (delta 1) and previous item (-1): the dock goes one item down or up the list, as
-- a click on that row's line puts it there (UI/Sell/Row.lua), and an open item panel goes along
-- with it, as SKIP takes it (Dock.MoveOn). The first press, while the keys are not yet in charge,
-- frames the item the dock already holds and moves nothing: the player sees what POST would post
-- before choosing another. From an empty dock it starts at the top (next) or the bottom
-- (previous). A post of ours on the wire holds the dock (Dock.Current), so the keys wait for its
-- answer; an armed post is a question, and moving on answers it "no", as a row's click does.
-- Answers the positionKey now in the dock, or nil.
function Dock.MoveKey(delta)
  if not GC.SellWalk.Shown() then return nil end
  if S.filterMode == "listed" or S.filterMode == "cancelqueue" then return nil end
  local out = S.postingRow
  if out and (out.postStage == "posting" or out.postStage == "confirming") then
    Dock.Answer(GC.L["Finish the pending post first"])
    return nil
  end
  local list = Dock.KeyRows()
  if #list == 0 then return nil end
  local current = Dock.Current()
  local currentKey = current and current.position and current.position.positionKey
  local at
  for i, row in ipairs(list) do
    if row.position.positionKey == currentKey then at = i end
  end
  local i
  if at and not Dock.keyed then i = at
  elseif at then i = math.max(1, math.min(#list, at + delta))
  else i = delta > 0 and 1 or #list end
  local key = list[i].position.positionKey
  takeFromCursor()
  Dock.keyed, Dock.keyedCursor = true, GC.Util.CursorMark()
  if key ~= currentKey then Dock.Take(key) end -- paints the frame on the dock's new item (paintQueueButton)
  -- The render bound the rows anew; the dock's item is wherever its key landed.
  local row = Dock.Current()
  Dock.ScrollTo(row)
  Dock.PaintKeyed(row)
  return key
end

-- SELL: skip item: the dock's SKIP, while it is up and lit (UI/Sell/PostPanel.lua's PostPanel.Skip),
-- and the frame then stands on the item the dock moves on to.
function Dock.SkipKey()
  if not GC.SellWalk.Shown() then return nil end
  local skip = UI.container and UI.container.skipButton
  if not (skip and skip:IsShown() and skip:IsEnabled()) then return nil end
  takeFromCursor()
  Dock.keyed, Dock.keyedCursor = true, GC.Util.CursorMark()
  UI.PostPanel.Skip()
  return true
end
