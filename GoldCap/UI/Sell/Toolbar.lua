-- The Sell tab's toolbar: the deck switch (TO POST / MY LOTS), the search box, the two filter chips
-- and REFRESH, whose label carries the pricing walk's progress, and under them the GROUPS row.
-- Moved from UI/SellFrame.lua as it was.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local UI = GC.SellUI
local Toolbar = UI.Toolbar
local setColor = UI.fmt.setColor

-- Labels for the deck switch and the two chips. Parallel tables, exactly like
-- PRICE_CHIP_LABELS/PRICE_CHIP_IDS in UI/Sell/Inspector.lua and for both of the same reasons: the contract
-- scanner reads EVERY literal inside an @localised-keys table as a key, so an id sitting in the
-- same table would be collected as a translatable string nobody ever shows; and the id is what
-- the code switches on, never the label, which a translation changes out from under it.
-- @localised-keys
local DECK_LABELS = {
  "TO POST %d", "MY LOTS %d",
}
local DECK_IDS = { "post", "listed" }
-- @localised-keys
local CHIP_LABELS = {
  "READY", "NO COST",
}
local CHIP_IDS = { "ready", "nocost" }
-- "READY" is 5 chars and "NO COST" 7, but both carry the rounded badge's own inset: 92/76 match
-- what the five chips they replaced used for labels of the same length.
local CHIP_WIDTHS = { 92, 76 }

-- The status line lives in the Sniper's toolbar, at the far left of a different
-- row from the Refresh button -- a window's width away from what was just
-- pressed. That is the same distance that made Scan look dead. So the button
-- carries the state too, and the progress with it: "PRICING 3/24" answers "is it
-- running" without the player having to hunt for a line of text.
local function paintRefreshButton()
  local button = UI.container and UI.container.refreshButton
  if not button then return end
  local phase = S.refresh.phase
  local busy = phase ~= "idle" and phase ~= "done" and phase ~= "error"
  local label = GC.L["REFRESH"] -- the name the messages tell the player to press, in their language
  if busy then
    -- "PRICING 10/24", not a bare "10/24". This button sits at the end of a row of filter
    -- chips, so a naked ratio reads as one more filter -- and the owner reasonably asked why
    -- the tab only had 24 items in it. It is not a count of anything the player owns: it is
    -- how far this pass has got through the pricing queue, capped on the posting deck
    -- (QUOTE_WALK_CAP), as every entry is a round trip on the slot the Sniper's scans use.
    -- Once the bulk fill has priced the tab, what the walk is still fetching is each row's
    -- book -- and a button that went on saying PRICING for twelve seconds over a list whose
    -- prices were all there read as the refresh itself being that slow.
    -- Of the deck on screen, not of the queue: the walk prices both decks, and "BOOKS 4/27"
    -- over ten rows was the same puzzle again. While it is on the other deck's rows the count
    -- stands at this deck's full figure and the button stays lit.
    local counting = S.refresh.bulkLanded and GC.L["BOOKS %d/%d"] or GC.L["PRICING %d/%d"]
    local done, total = S.refresh.deckProgress()
    label = done > 0 and counting:format(done, total) or GC.L["PRICING…"]
  end
  if button.lastLabel ~= label then
    button.lastLabel = label
    button:SetLabel(label)
  end
  if button.lastBusy ~= busy then
    button.lastBusy = busy
    if button.SetVariant then button:SetVariant(busy and "active" or "ghost") end
  end
end
Toolbar.PaintRefreshButton = paintRefreshButton

-- State on the chip itself: SetVariant, never a second overlaid button (one control, two
-- variants -- see the addon's engineering notes on buttons).
function Toolbar.PaintFilterChips()
  local container = UI.container
  for _, id in ipairs(CHIP_IDS) do
    local chip = container.filterButtons[id]
    if chip then
      -- Both chips ask POST-deck questions, so on LISTED they are disabled rather than
      -- hidden: a control that vanishes reads as a bug, one that dims reads as "not here".
      local onPostDeck = S.filterMode ~= "listed" and S.filterMode ~= "cancelqueue"
      chip:SetVariant(UI.chips[id] and onPostDeck and "active" or "ghost")
      if onPostDeck then chip:Enable() else chip:Disable() end
    end
  end
end

-- What can be POSTED, not everything the deck holds. The deck also lists a purchase still being
-- settled (one not yet identified, one waiting for its mail), and counting those (and, once, the
-- stock neither in the bags nor listed) read "TO POST 17" over three rows with a Post button (seen
-- in game). The rows
-- stay where they were; only the number says what it names. Nor what went up whole a moment ago
-- while the bags still count it (UI/Sell/List.lua's List.DropPostedOut): its row has gone, and the
-- number goes with it. TO POST and the GROUPS row's chips count by this.
local function toPost(position)
  local bags = type(position.bagQty) == "number" and position.bagQty or 0
  return bags > 0 and S.postedOut[position.positionKey] ~= bags
end

local function deckCounts()
  local post, listed = 0, 0
  for _, position in ipairs(S.positions) do
    local live = type(position.listedQty) == "number" and position.listedQty or 0
    if toPost(position) then post = post + 1 end
    if live > 0 then listed = listed + 1 end
  end
  return post, listed
end
-- Why the deck is empty, in the five ways the owner approved (3C mockup, 2026-10-10): the icon
-- for its tile, a title, and a line saying what to do about it. Each reason needs a different next
-- move: a deck that is genuinely empty, a chip or a search that emptied it, the other deck holding
-- everything. Read live from the deck and chip state rather than passed in, so it can never
-- disagree with what the switch is painting.
-- A GC.Sell field, not a top-level local: paint-only, same reason as _FormatAmount
-- (UI/Sell/Frame.lua) (final review "Headroom"). Read by UI/Sell/List.lua's RenderRows.
function GC.Sell._EmptyDeck()
  if UI.chips.search then
    return "search", GC.L["No match"],
      GC.L["Nothing on this deck matches that search. Clear the box to see everything."]
  end
  if S.filterMode == "listed" or S.filterMode == "cancelqueue" then
    if S.group then return "sell", GC.L["Nothing of this group is listed"], GC.L["None of this group's items has a live lot. Pick ALL to see every lot."] end
    return "sell", GC.L["No auctions up"],
      GC.L["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."]
  end
  -- The GROUPS row picked a group with nothing left in the bags (UI/Sell/Toolbar.lua).
  if S.group then
    return "bag", GC.L["Nothing left in this group"],
      GC.L["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."]
  end
  if UI.chips.ready then
    return "clock", GC.L["Still pricing"],
      GC.L["The auction house is still answering. Items show up here as their prices arrive."]
  end
  if UI.chips.nocost then
    return "check", GC.L["Every cost is known"],
      GC.L["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."]
  end
  return "bag", GC.L["Nothing to sell"],
    GC.L["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."]
end

-- Deliberately reads the deck the cancel queue's focus state belongs to: "cancelqueue" is a
-- focus inside listed, so pressing CANCEL must not leave the switch painting neither half active.
local function activeDeck()
  return (S.filterMode == "listed" or S.filterMode == "cancelqueue") and "listed" or "post"
end
-- The deck switch's two halves and the track's inset around and between them.
local DECK_W, DECK_PAD = 127, 2
-- How much wider MY LOTS stands than DECK_W while it wears its sold badge (PaintDeckSwitch): the
-- track and the search box beside the switch make room for it.
local deckExtra = 0

-- MY LOTS' half wears a small green "3 SOLD" while the owned list holds sold rows, the gold of
-- which waits in the mailbox (UI/Sell/Sold.lua). Without any its label is as it always was.
local function fitDeck(container, button, label, sold)
  local extra = 0
  if sold > 0 and button.FitLabels then
    button:FitLabels({ label }, DECK_W)
    extra = math.max(0, (button.GetWidth and button:GetWidth() or DECK_W) - DECK_W)
  else
    button:SetWidth(DECK_W)
  end
  if extra ~= deckExtra then
    deckExtra = extra
    local trackW = 2 * DECK_W + 3 * DECK_PAD + extra
    if container.deckTrack then container.deckTrack:SetSize(trackW, 26) end
    if container.deckTrackRing then container.deckTrackRing:SetSize(trackW, 26) end
    if container.searchWell then Toolbar.LayoutSearch() end
  end
end

function Toolbar.PaintDeckSwitch()
  local container = UI.container
  local post, listed = deckCounts()
  local counts = { post = post, listed = listed }
  for slot, id in ipairs(DECK_IDS) do
    local button = container.deckButtons[id]
    if button then
      local label = UI.fmt.count(GC.L[DECK_LABELS[slot]], counts[id] or 0)
      local sold = id == "listed" and UI.Sold.Count() or 0
      if sold > 0 then
        label = label .. "  " .. GC.Sell._InlineColor(Theme.color.green, (GC.L["%d SOLD"]):format(sold))
      end
      button:SetLabel(label)
      if id == "listed" then fitDeck(container, button, label, sold) end
      button:SetVariant(activeDeck() == id and "active" or "segment")
    end
  end
end

-- @localised-keys
local GROUP_CHIP_LABELS = {
  "ALL %d", "MY GROUPS %d",
}
local GROUP_CHIP_IDS = { "all", "mine" }

-- The GROUPS row's chips, in order: ALL, MY GROUPS, then every followed group with an item on the
-- posting deck, by name, each { id, label }, and whether the row is up at all. A picked group
-- keeps its chip at 0, so what is picked is always on screen. No row without a followed group to
-- post from: WoW: Forever (no GroupRules), no Companion, or nothing of any group in the bags.
local function groupChips()
  local counts, names, order = {}, {}, {}
  local total = { all = 0, mine = 0 }
  -- Counted on the deck on screen: MY LOTS counts the items with a live lot.
  local onDeck = activeDeck() == "listed"
    and function(position) return (type(position.listedQty) == "number" and position.listedQty or 0) > 0 end
    or toPost
  for _, position in ipairs(S.positions) do
    if onDeck(position) then
      total.all = total.all + 1
      local key, name = GC.Sell.GroupKeyOf(position.positionKey)
      if key then
        total.mine = total.mine + 1
        if not counts[key] then counts[key], names[key], order[#order + 1] = 0, name or key, key end
        counts[key] = counts[key] + 1
      end
    end
  end
  local picked = S.group
  if picked and picked ~= "mine" and not counts[picked] then
    counts[picked], names[picked], order[#order + 1] = 0, S.groupName or picked, picked
  end
  if not GC.GroupRules or (#order == 0 and picked == nil) then return {}, false end
  table.sort(order, function(a, b)
    local x, y = names[a]:lower(), names[b]:lower()
    if x ~= y then return x < y end
    return a < b
  end)
  local chips = {}
  for slot, id in ipairs(GROUP_CHIP_IDS) do
    chips[#chips + 1] = { id = id, label = UI.fmt.count(GC.L[GROUP_CHIP_LABELS[slot]], total[id]) }
  end
  local gold = Theme.color.goldHi or Theme.color.gold
  for _, key in ipairs(order) do
    chips[#chips + 1] = { id = key, name = names[key],
      label = GC.Util.Upper(names[key]) .. " " .. GC.Sell._InlineColor(gold, tostring(counts[key])) }
  end
  return chips, true
end

-- The GROUPS row (owner, 2026-10-25: post one group, the way TSM posts a group), under row 1. A
-- picked chip narrows the posting deck and POST's walk to it (GC.Sell.InPickedGroup,
-- Core/PostQueue.lua) until the auction house is closed, and on MY LOTS the lots and what CANCEL
-- cancels (owner, 2026-11-02). The chips wrap onto as many lines as the width needs, each as wide
-- as its words, and the headings, the list and the item panel move down under them (UI.ListTop).
-- Painted with every render: an item posted, or a group followed on goldcap.gg, changes them.
function Toolbar.PaintGroups()
  local container = UI.container
  if not (container and container.groupChips) then return end
  local G = UI.GROUPS
  local chips, shown = groupChips()
  local label = container.groupsLabel
  local width = UI.rowWidth or 0
  local x0 = 0
  if shown then
    label:Show()
    x0 = math.ceil(label.GetUnboundedStringWidth and label:GetUnboundedStringWidth() or 60) + G.LABEL_GAP
  else
    label:Hide()
  end
  local x, line = x0, 0
  for i, chip in ipairs(chips) do
    local button = container.groupChips[i]
    if not button then
      button = Theme.Button(container, "ghost", "badge")
      button:SetHeight(G.CHIP_H)
      button:SetScript("OnClick", function(self)
        GC.SellPost.WalkAway() -- an armed post is a question; picking a group answers it "no"
        local id = self.groupId
        S.group = id ~= "all" and id or nil
        S.groupName = self.groupName
        -- A different group is a different list, as a deck change is: settled fresh, both queues
        -- built again for it, an item put in the dock from another group let go, and a CANCEL run
        -- armed on the lots of another let go too.
        S.rowPlaces, S.dockKey, S.cancelRun = {}, nil, nil
        GC.SellCompose.Queue()
        GC.SellCompose.CancelQueue()
        Toolbar.PaintDeckSwitch()
        UI.List.RenderRows()
      end)
      container.groupChips[i] = button
    end
    button.groupId, button.groupName = chip.id, chip.name
    button:SetLabel(chip.label)
    -- As wide as its words in the player's language, measured by the client (FitLabels); where the
    -- face cannot be measured, a width a short name fits.
    button:SetWidth(72)
    if button.FitLabels then button:FitLabels({ chip.label }, 40) end
    local w = button.GetWidth and button:GetWidth() or 72
    if x > x0 and x + w > width then x, line = x0, line + 1 end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", container, "TOPLEFT", x, -(G.TOP + line * (G.CHIP_H + G.GAP)))
    x = x + w + G.GAP
    local picked = (S.group or "all") == chip.id
    -- SetVariant before Enable/Disable, as everywhere in the kit.
    button:SetVariant(picked and "active" or "ghost")
    button:Enable()
    button:Show()
  end
  for i = #chips + 1, #container.groupChips do container.groupChips[i]:Hide() end
  local height = shown and ((line + 1) * (G.CHIP_H + G.GAP) + G.GAP) or 0
  if UI.groupsHeight ~= height then
    UI.groupsHeight = height
    if container.header and container.scroll then UI.List.ApplyListGeometry() end
    UI.Inspector.Place()
  end
end

local function applySearch()
  local search, searchHint = UI.container.search, UI.container.searchHint
  local text = (search:GetText() or ""):lower():match("^%s*(.-)%s*$")
  UI.chips.search = search:IsShown() and text ~= "" and text or nil
  if text ~= "" or (search.HasFocus and search:HasFocus()) then searchHint:Hide() else searchHint:Show() end
end

-- Row 1's fixed occupants: the deck switch, REFRESH, the two chips and their gaps.
local SEARCH_MIN, SEARCH_MAX, ROW1_FIXED = 120, 220, 2 * DECK_W + 3 * DECK_PAD + 104 + 92 + 76 + 4
function Toolbar.LayoutSearch()
  local container = UI.container
  local room = (UI.rowWidth or 0) - ROW1_FIXED - deckExtra - 36
  if room >= SEARCH_MIN then
    container.searchWell:SetWidth(math.min(SEARCH_MAX, room)); container.searchWell:Show(); container.search:Show()
  else
    container.searchWell:Hide(); container.search:Hide()
  end
  applySearch()
  if not container.search:IsShown() then container.searchHint:Hide() end
end

function Toolbar.Build()
  local container = UI.container
  local refreshButton = Theme.Button(container, "ghost", "plaque")
  -- 104, not 72: the busy label is "PRICING 10/24" (see paintRefreshButton), which is 101.4px
  -- at mono-10 and Theme.Scale() 1.3 (JetBrains Mono ~0.6em/char -> 7.8px/char) -- a button
  -- sized for "REFRESH" alone would have let that overflow its own edges into the filter chip
  -- beside it.
  refreshButton:SetSize(104, 26); refreshButton:SetPoint("TOPRIGHT", 0, 0); refreshButton:SetLabel(GC.L["REFRESH"])
  container.refreshButton = refreshButton
  -- Wrapped, not passed directly: OnClick hands the handler (self, button, down),
  -- so GC.Sell.Refresh would receive the button as its `automatic` flag -- truthy
  -- -- and every press would take the stand-aside path that exists for the timer.
  -- The button would have gone on doing nothing, which is the bug this argument
  -- was added to fix.
  refreshButton:SetScript("OnClick", function() GC.Sell.Refresh() end)
  -- Two chips, where there were five. Not a cut: three of the old five became the DECK switch
  -- below ("in bags" and "listed" are the decks themselves) and "GC" was a provenance cut
  -- sitting where a player expected "my auctions" -- provenance stays on the tooltip. What is
  -- left are the two questions that NARROW a deck instead of replacing it, which is why they
  -- are booleans and can both be on at once. The old five could not express that at all.
  container.filterButtons = {}
  local previous = refreshButton
  for slot, id in ipairs(CHIP_IDS) do
    local button = Theme.Button(container, "ghost", "badge")
    -- Classic draws a filter as a check box and its words; the box takes 22px more.
    button:SetSize(CHIP_WIDTHS[slot] + (button.SetCheckStyle and button:SetCheckStyle() or 0), 20)
    button:SetPoint("RIGHT", previous, "LEFT", -2, 0)
    button:SetLabel(GC.L[CHIP_LABELS[slot]])
    button:SetScript("OnClick", function()
      UI.chips[id] = not UI.chips[id]
      -- "cancelqueue" is a transient FOCUS state, not a deck, and nothing else clears it: press
      -- CANCEL once and the tab rendered the cancel queue's own order for the rest of the
      -- session, with these chips lighting up over a list they could not narrow. Pressing a
      -- chip is a request to filter a deck, so give the chip its deck back.
      if S.filterMode == "cancelqueue" then S.filterMode = "listed" end
      -- A chip changes which rows are on screen, so the order is the player's to have again.
      S.rowPlaces = {}
      Toolbar.PaintDeckSwitch()
      Toolbar.PaintFilterChips()
      UI.List.RenderRows()
    end)
    container.filterButtons[id] = button
    previous = button
  end

  -- The deck switch: the one control this redesign turns on. "What can I list" and "what is
  -- already listed" are two jobs, and serving both from one table is what forced the action
  -- column to change its verb from row to row -- Post here, Repost there, Set cost on the next
  -- -- so no player could ever read ahead. One deck, one verb.
  -- One control, as the design draws it: a sunken track the two decks sit in, the one that is on
  -- lit and the other bare text. The track is the tab's own regions, not a frame of its own: a
  -- frame at the buttons' level would draw its fill over theirs, layer by layer (the window
  -- glass did that to the Sniper's buttons, 691786b).
  local trackW = 2 * DECK_W + 3 * DECK_PAD
  -- A skin that frames its tabs (Theme.Plate) draws no track: each tab wears its own plate.
  if not Theme.Plate() then
    local trackFill = Theme.ShapeTexture(container, "BACKGROUND", "control", { 0, 0, 0, 0.3 }) -- untinted
    trackFill:SetPoint("TOPLEFT"); trackFill:SetSize(trackW, 26)
    local tb = Theme.color.border
    local trackRing = Theme.ShapeTexture(container, "BORDER", "control",
      { tb[1], tb[2], tb[3], tb[4] or 0.075 }, true)
    trackRing:SetPoint("TOPLEFT"); trackRing:SetSize(trackW, 26)
    container.deckTrack, container.deckTrackRing = trackFill, trackRing
  end
  container.deckButtons = {}
  local deckPrevious
  for _, id in ipairs(DECK_IDS) do
    local button = Theme.Button(container, "segment", "plaque")
    -- DECK_W, sized for "TO POST 88" at mono-10 and Theme.Scale() 1.3 (~7.8px/char = 78px) with
    -- room for the rounded plaque's own inset, the same way REFRESH is sized for "PRICING 10/24".
    button:SetSize(DECK_W, 26 - 2 * DECK_PAD)
    if deckPrevious then button:SetPoint("LEFT", deckPrevious, "RIGHT", DECK_PAD, 0)
    else button:SetPoint("TOPLEFT", DECK_PAD, -DECK_PAD) end
    button:SetScript("OnClick", function()
      S.filterMode = id
      S.rowPlaces = {} -- a different deck is a different list; settle it fresh
      -- A deck change invalidates whatever the other deck's chips were narrowing to, and an
      -- expansion opened on a row that is not on this deck would render against nothing.
      Toolbar.PaintDeckSwitch(); Toolbar.PaintFilterChips(); UI.List.RenderRows()
    end)
    container.deckButtons[id] = button
    deckPrevious = button
  end
  Toolbar.PaintDeckSwitch()
  Toolbar.PaintFilterChips()

  -- The GROUPS row's label; its chips are made as the row first needs them (Toolbar.PaintGroups).
  local groupsLabel = Theme.Num(container, 9)
  groupsLabel:SetJustifyH("LEFT")
  groupsLabel:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(UI.GROUPS.TOP + 4))
  groupsLabel:SetText(GC.L["GROUPS"])
  setColor(groupsLabel, Theme.color.fgDim)
  groupsLabel:Hide()
  container.groupsLabel, container.groupChips = groupsLabel, {}

  -- Search, between the deck switch and the chips. Forty positions is an ordinary posting deck
  -- and finding one of them was a matter of reading down the list. It lives in whatever room
  -- row 1 has left, so under SEARCH_MIN of it the box is not drawn at all -- and takes its
  -- filter with it, because a list narrowed by a box nobody can see is a list that looks broken.
  -- The kit's own well at the height of the deck buttons it sits beside (InputBoxTemplate is a
  -- fixed 20px strip of Blizzard's stone border, a third shorter than everything on the row).
  local searchWell = CreateFrame("Frame", nil, container)
  container.searchWell = searchWell
  searchWell:SetHeight(26)
  searchWell:SetPoint("LEFT", deckPrevious, "RIGHT", 12 + DECK_PAD, 0)
  local swc = Theme.color.bg or Theme.color.panel
  Theme.ShapeTexture(searchWell, "BACKGROUND", "control",
    { swc[1], swc[2], swc[3], 1 }):SetAllPoints(searchWell)
  Theme.ShapeTexture(searchWell, "BORDER", "control",
    GC.Kit.Tokens.ink(0.12), true):SetAllPoints(searchWell)
  local search = CreateFrame("EditBox", nil, searchWell)
  search:SetAutoFocus(false)
  search:SetPoint("TOPLEFT", 10, -2)
  search:SetPoint("BOTTOMRIGHT", -8, 2)
  -- Guarded for busted; in the client a bare EditBox with no font draws no text at all.
  if search.SetFont then
    search:SetFont(Theme.FONT_UI, 11 * Theme.Scale(), "")
    search:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    Theme.OnRescale(function(scale) search:SetFont(Theme.FONT_UI, 11 * scale, "") end)
  end
  container.search = search
  local searchHint = Theme.Num(searchWell, 10)
  searchHint:SetJustifyH("LEFT")
  searchHint:SetPoint("LEFT", searchWell, "LEFT", 10, 0)
  searchHint:SetText(GC.L["Search"])
  setColor(searchHint, Theme.color.fgDim)
  container.searchHint = searchHint
  search:SetScript("OnTextChanged", function(_, byUser)
    applySearch()
    if byUser then UI.List.RenderRows() end
  end)
  search:SetScript("OnEditFocusGained", applySearch)
  search:SetScript("OnEditFocusLost", applySearch)
  search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
  search:SetScript("OnEscapePressed", function(box)
    box:SetText(""); box:ClearFocus()
    applySearch(); UI.List.RenderRows()
  end)
  Toolbar.LayoutSearch()
end

-- The Sold tab's "14 MORE IN BAGS · SELL" (UI/SoldReceipt.lua): the post deck, the two chips
-- off, the search holding the item's name. A view and a filter and nothing more: no post is made
-- from here, the player posts from the row as always. Where the window is too narrow for the
-- search box the filter goes with it (Toolbar.LayoutSearch), and the deck shows whole.
function GC.Sell.FocusItem(name)
  local container = UI.container
  if not (container and container.search) or type(name) ~= "string" or name == "" then return end
  S.filterMode, S.rowPlaces = "post", {}
  for _, id in ipairs(CHIP_IDS) do UI.chips[id] = nil end
  container.search:SetText(name)
  applySearch()
  Toolbar.PaintDeckSwitch(); Toolbar.PaintFilterChips(); UI.List.RenderRows()
end

GC.SellView.paintDeck = function()
  if UI.container and UI.container.deckButtons then UI.Toolbar.PaintDeckSwitch() end
end
