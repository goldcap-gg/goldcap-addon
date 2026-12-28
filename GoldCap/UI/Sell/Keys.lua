-- The SELL keys that choose what the posting dock (UI/Sell/Dock.lua) posts, and the mouse wheel, which
-- presses its POST. No protected call is made here: the post key and the wheel are Dock.lua's
-- onQueueClick, through onPostClick, as POST's click is.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local Post = GC.SellPost
local UI = GC.SellUI
local Dock = UI.Dock
local ROW = UI.ROW
local effectivePostUnit = GC.SellUtil.effectivePostUnit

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

-- The WHEEL button beside REFRESH (UI/Sell/Toolbar.lua builds it), there unless "Post with the mouse wheel"
-- is off in Settings (settings.sniper.wheelPost). Lit, a turn of the wheel anywhere on the
-- tab presses POST for the dock's item; dark, the wheel scrolls the list (owner, 2026-12-27: as on
-- DEALS, GC.Sniper._BoardWheel). Discord 2026-12-26: a player asked to post with the wheel as the buy window
-- buys with it. A wheel bound to SELL: post next cannot do it over the docked window, whose dock takes the
-- wheel (UI/AuctionHouseTab.lua) before any binding sees it.
-- S.wheelLit is this visit's alone (GC.Sell.Reset), never saved.
--
-- One flick sends a notch every 15 to 40 ms, so a notch acts only on what the dock has shown for
-- WHEEL_SETTLE_SECONDS: the item, its price and the post's stage. An item that would lose money, and one
-- the game asks to confirm, is passed over as SKIP passes it, and the dock says why: a wheel that stops
-- sends the player to the buttons with the mouse, which is what it is there to spare.
local WHEEL_SETTLE_SECONDS = 0.5 -- the buy window's own wait (LIM.STEP_SETTLE_SECONDS, UI/SniperFrame.lua)
-- Presses in a row that send nothing (no exact stack, a price that cannot be posted) before the item is
-- passed over: more than one, the bags may only be behind the post before it.
local WHEEL_PRESSES = 3
-- The queue's reasons (UI.SKIP_TEXT, UI/Sell/Frame.lua) the wheel posts through. A price that is only
-- missing: a press asks for it and posts nothing. And marked items that earn, if slowly or little: the
-- player put them on the list, and stopping at one read as the wheel being broken (owner, 2026-12-27:
-- gloves at +505% that keep coming back, a 4c deposit). And one with enough up already, which only the
-- player brings to the dock (Dock.Queued).
Dock.WHEEL_POSTS = { no_fresh_price = true, keeps_returning = true, low_profit = true, enough_listed = true }
Dock.wheelSaid = nil   -- what the dock said at its last paint under a lit WHEEL
Dock.wheelSince = nil  -- since when it has said it
Dock.wheelPresses = 0  -- the wheel's presses of POST since then
Dock.wheelKey = nil    -- the item the list was last scrolled to

local function clock()
  return (GetTime or time)()
end

function Dock.WheelOn()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return cfg ~= nil and cfg.wheelPost ~= false
end

-- Whether WHEEL is there: on the deck whose button posts. And whether it can be lit: at the auction house.
local function wheelOffered()
  return Dock.WheelOn() and S.filterMode ~= "listed" and S.filterMode ~= "cancelqueue"
end
local function wheelLive()
  if not wheelOffered() then return false end
  return not (GC.Sniper and GC.Sniper.IsAHOpen) or GC.Sniper.IsAHOpen() == true
end

function Dock.WheelPosts()
  return S.wheelLit == true and wheelLive()
end

function Dock.ToggleWheel()
  S.wheelLit = not S.wheelLit and wheelLive() or nil
  Dock.wheelSince, Dock.wheelKey = clock(), nil
  if S.wheelLit then Dock.Answer(GC.L["The wheel posts. Press the button to scroll again"]) end
  Dock.PaintQueueButton()
end

-- With WHEEL lit, the item the cursor rests on goes in the dock, on the selling list or not, and the next
-- turn posts it (owner, 2026-12-28: as DEALS buys the deal under the cursor). Rests: a row swept across on
-- the way to the bar's price box is not taken. And pointed at: a post takes its row out of the list, and the
-- one that slides under a cursor at rest may be an item the player keeps. That one is taken only once the
-- cursor has moved HAND pixels since the last turn, more than a hand on the wheel moves it.
local REST_SECONDS, HAND = 0.1, 24
local FOLLOW_EVERY = 0.05
Dock.pointed = nil -- the row the cursor is on (UI/Sell/Row.lua's OnEnter and OnLeave, its buttons' too)
local over = {}    -- the item under it: `key`; `x`, `y` its place then or at the last turn; `slid`, `taken`

function Dock.Point(row) Dock.pointed = row end

local function away(x, y)
  return not over.x or math.abs(x - over.x) > HAND or math.abs(y - over.y) > HAND
end

local function onList(key)
  for _, entry in ipairs(Dock.KeyRows()) do
    if entry.position.positionKey == key then return true end
  end
  return false
end

local function typing(c)
  for _, box in ipairs({ c.priceBox, c.qtyBox }) do
    if box.HasFocus and box:HasFocus() then return true end
  end
  return c.costDialog ~= nil and c.costDialog:IsShown() == true
end

function Dock.FollowCursor()
  if not (_G.GetCursorPosition and Dock.WheelPosts()) then return end
  local x, y = _G.GetCursorPosition()
  local row, now = Dock.pointed, clock()
  local position = row and row.kind == "position" and not row.inPanel and mouseOn(row) and row.position or nil
  if not position or (position.bagQty or 0) <= 0 then
    if away(x, y) then over = {} end
    return
  end
  local key = position.positionKey
  if key ~= over.key then
    over = { key = key, x = x, y = y, slid = over.key ~= nil and not onList(over.key) }
  end
  if x ~= over.atX or y ~= over.atY then over.atX, over.atY, over.since = x, y, now end
  if over.slid and away(x, y) then over.slid = false end
  if over.slid or over.taken or now - over.since < REST_SECONDS then return end
  if S.postingRow or typing(UI.container) then return end -- once the post is answered, the box left
  over.taken = true
  if UI.PostPanel.position and UI.PostPanel.position.positionKey == key then return end
  Dock.wheelKey = key -- under the cursor already: the list does not scroll to it
  Dock.Take(key)
end

-- From every paint of the dock (paintQueueButton, UI/Sell/Dock.lua): `row` its item, nil on MY LOTS. The
-- button, gone there as the filter chips are; and the frame that takes the wheel, made the first time it is
-- wanted. That lies over the whole tab, the item panel too, and takes the wheel alone: everything under it
-- is clicked and hovered through it.
function Dock.PaintWheel(row)
  local c = UI.container
  local button, zone = c.wheelButton, c.wheelZone
  local offered = wheelOffered()
  if not Dock.WheelOn() then S.wheelLit = nil end
  local live, posts = wheelLive(), Dock.WheelPosts()
  if offered ~= (button:IsShown() == true) then
    if offered then button:Show() else button:Hide() end
    UI.Toolbar.LayoutSearch()
  end
  local look = posts and "lit" or live and "dark" or "off"
  if look ~= button.look then
    button.look = look
    -- SetVariant before Enable/Disable, as everywhere in the kit.
    button:SetVariant(posts and "active" or "ghost")
    if live then button:Enable() else button:Disable() end
    local tint = posts and Theme.color.gold or live and Theme.color.fg or Theme.color.fgDim -- the glyph as its label
    if button.leadIcon then button.leadIcon:SetVertexColor(tint[1], tint[2], tint[3], 1) end
    if button.SetRing then button:SetRing(posts and Theme.color.gold or GC.Kit.Tokens.ink(0.10)) end
  end
  if not posts then
    if zone then zone:Hide() end
    Dock.wheelKey = nil
    return
  end
  if not zone then
    zone = CreateFrame("Frame", nil, c)
    zone:SetAllPoints(c)
    zone:SetFrameLevel((c:GetFrameLevel() or 0) + 40) -- over the item panel (UI/Sell/Inspector.lua) and its rows
    zone:EnableMouse(false)
    zone:EnableMouseWheel(true)
    zone:SetScript("OnMouseWheel", function() Dock.WheelPost() end)
    -- Back on screen, from another tab or MY LOTS: the player has only now seen what it says.
    zone:SetScript("OnShow", function() Dock.wheelSince = clock() end)
    zone:SetScript("OnUpdate", function(self, elapsed)
      self.wait = (self.wait or 0) + elapsed
      if self.wait < FOLLOW_EVERY then return end
      self.wait = 0
      Dock.FollowCursor()
    end)
    c.wheelZone = zone
  end
  zone:Show()
  local position, out = row and row.position, S.postingRow
  local said = table.concat({ position and tostring(position.positionKey) or "",
    position and tostring(effectivePostUnit(position)) or "", out and tostring(out.postStage) or "" }, "\1")
  if said ~= Dock.wheelSaid then Dock.wheelSaid, Dock.wheelSince, Dock.wheelPresses = said, clock(), 0 end
  -- The list goes along with the dock: the wheel does not scroll it now. Last, as a scroll may paint the
  -- dock again (UI.List.OnScroll).
  local key = position and position.positionKey
  if key ~= Dock.wheelKey then
    Dock.wheelKey = key
    if key then Dock.ScrollTo(row) end
  end
end

-- One notch. Answers "post" when it pressed POST, "pass" when it passed the item over, nil when it did
-- nothing. Reads and plain field writes only ahead of the press, which makes the protected call.
function Dock.WheelPost()
  if not (Dock.WheelPosts() and GC.SellWalk.Shown()) then return nil end
  if _G.GetCursorPosition then over.x, over.y = _G.GetCursorPosition() end
  -- Settings lies over the tab, which stays shown under it, and its margins let the wheel through; and in the
  -- Set cost dialog the player is typing.
  if GC.SettingsUI and GC.SettingsUI.IsShown and GC.SettingsUI.IsShown() then return nil end
  local c, position, out = UI.container, UI.PostPanel.position, S.postingRow
  if c.costDialog and c.costDialog:IsShown() then return nil end
  if not position or (out and out.postStage ~= "confirm") then return nil end
  if not (c.queueButton:IsShown() and c.queueButton:IsEnabled()) then return nil end
  local now = clock()
  if now - (Dock.wheelSince or now) < WHEEL_SETTLE_SECONDS then return nil end
  -- Its price is on the way: a press would only say so again.
  if not out and GC.SellWalk.Pricing(position) then return nil end
  Dock.wheelSince = now
  local refused = Dock.wheelPresses >= WHEEL_PRESSES and GC.Sell._postNote or nil
  local why = out and GC.L["the game asks you to confirm it"] or UI.PostPanel.warning or refused and refused.text
  if why then
    local name = position.itemName or GC.L["Item"]
    UI.PostPanel.Skip()
    Dock.Answer((GC.L["Passed over %s: %s"]):format(name, why))
    return "pass"
  end
  Dock.wheelPresses = Dock.wheelPresses + 1
  Dock.PostNext()
  return "post"
end
