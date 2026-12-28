-- The Sell tab's toolbar. Row 1, in the window's title strip: the decks (TO POST / MY LOTS) as tabs, WHEEL
-- and REFRESH, whose label and the line under the row carry the pricing walk's progress. Row 2: what the
-- deck brings in, what POST holds back, and one well with the search box and the two filter chips. Under
-- them the GROUPS row. Moved from UI/SellFrame.lua as it was; laid out so since 2026-12-27.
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
  "To post", "My lots",
}
local DECK_IDS = { "post", "listed" }
-- @localised-keys
local CHIP_LABELS = {
  "READY", "NO COST",
}
local CHIP_IDS = { "ready", "nocost" }
-- As wide as its words once the client can measure them (wordWidths), and these until then.
local CHIP_WIDTHS = { 92, 76 }
local TICK = 15 -- what the check before a lit chip's word takes
local REFRESH_W = 88
-- WHEEL (UI/Sell/Keys.lua): its width until its word can be measured, and as an icon alone.
local WHEEL_W, WHEEL_ICON_W = 76, 30
-- Between two buttons of row 1, and what the window's cross takes at its end.
local TOP_GAP, CLOSE_W = 6, 32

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
    -- "3 / 24" beside the turning arrows: how far this pass has got, of the deck on screen, not of the
    -- queue: the walk prices both decks. While it is on the other deck's rows the count stands at this
    -- deck's full figure. Not a count of anything the player owns. With nothing to count yet the
    -- button keeps its name, the arrows turning beside it: a lone "…" read as a cut label (owner, 2026-12-28).
    local done, total = S.refresh.deckProgress()
    if total > 0 then label = ("%d / %d"):format(done, total) end
  end
  if button.lastLabel ~= label then
    button.lastLabel = label
    button:SetLabel(label)
  end
  -- How far, as a line along the foot of row 1 too: the button itself stays quiet (owner, 2026-12-27).
  local line = UI.container.progress
  if not line then return end
  local width = 0
  if busy then
    local done, total = S.refresh.deckProgress()
    if total > 0 then width = math.floor((UI.rowWidth or 0) * math.min(1, done / total)) end
  end
  if width > 0 then line:SetWidth(width); line:Show() else line:Hide() end
end
Toolbar.PaintRefreshButton = paintRefreshButton

-- State on the chip itself: SetVariant, never a second overlaid button (one control, two
-- variants -- see the addon's engineering notes on buttons).
-- Deliberately reads the deck the cancel queue's focus state belongs to: "cancelqueue" is a
-- focus inside listed, so pressing CANCEL must not leave the switch painting neither half active.
local function activeDeck()
  return (S.filterMode == "listed" or S.filterMode == "cancelqueue") and "listed" or "post"
end

function Toolbar.PaintFilterChips()
  local container = UI.container
  for _, id in ipairs(CHIP_IDS) do
    local chip = container.filterButtons[id]
    if chip then
      -- Both chips ask POST-deck questions: MY LOTS has the search box alone, as its design draws it.
      local onPostDeck = activeDeck() == "post"
      local on = UI.chips[id] and onPostDeck
      chip:SetVariant(on and "active" or "segment")
      UI.Look.Show(chip, onPostDeck)
      if chip.rule then UI.Look.Show(chip.rule, onPostDeck) end
      if not on and chip.text and chip.text.SetTextColor then setColor(chip.text, UI.Look.Quiet()) end
      if chip.tick then
        UI.Look.Show(chip.tick, on)
        chip.text:SetPoint("LEFT", chip, "LEFT", on and TICK or 0, 0)
      end
    end
  end
  Toolbar.LayoutSearch()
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

-- A deck's tab: its name, how many in a smaller mono figure, and on MY LOTS what has sold, a green chip.
local DECK_W, TAB_PAD, TAB_GAP = 127, 12, 7 -- its width until the client can measure it
local TAB_H = 36 -- row 1, down to its hairline

local function wide(fs) return math.ceil(fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or 0) end

local function buildDeck(button)
  button.count = UI.Look.Text(button, "tab")
  button.chip = CreateFrame("Frame", nil, button)
  button.chip:SetHeight(17)
  local g = Theme.color.green
  Theme.ShapeTexture(button.chip, "BACKGROUND", "chip", { g[1], g[2], g[3], 0.13 }):SetAllPoints(button.chip)
  button.chip.text = UI.Look.Text(button.chip, "head")
  button.chip.text:SetPoint("CENTER")
  setColor(button.chip.text, g)
  button.chip:Hide()
end

-- As wide as its words with a count of nines, so that posting the tenth item does not move MY LOTS.
local function fitDeck(button, count, sold)
  button.count:SetText(("9"):rep(math.max(2, #tostring(count))))
  local figure = wide(button.count)
  button.count:SetText(tostring(count))
  if sold then button.chip.text:SetText(sold) end
  UI.Look.Show(button.chip, sold ~= nil)
  local name = button.text and wide(button.text) or 0
  if name == 0 then return button:SetWidth(DECK_W) end
  local x = TAB_PAD + name + TAB_GAP
  button.text:ClearAllPoints()
  button.text:SetPoint("LEFT", button, "LEFT", TAB_PAD, 1)
  button.count:ClearAllPoints()
  button.count:SetPoint("LEFT", button, "LEFT", x, 1)
  x = x + (sold and wide(button.count) or figure)
  if sold then
    button.chip:SetWidth(wide(button.chip.text) + 12)
    button.chip:ClearAllPoints()
    button.chip:SetPoint("LEFT", button, "LEFT", x + TAB_GAP, 1)
    x = x + TAB_GAP + wide(button.chip.text) + 12
  end
  button:SetWidth(x + TAB_PAD)
end

-- The tab that is on: white words, its count in gold and a gold line under it. A skin that frames its
-- tabs (Theme.Plate) lights the plate instead. MY LOTS wears a small green "3 sold" while the owned list
-- holds sold rows, the gold of which waits in the mailbox (UI/Sell/Sold.lua).
function Toolbar.PaintDeckSwitch()
  local container = UI.container
  local post, listed = deckCounts()
  local counts = { post = post, listed = listed }
  for slot, id in ipairs(DECK_IDS) do
    local button = container.deckButtons[id]
    if button then
      local on = activeDeck() == id
      local sold = id == "listed" and UI.Sold.Count() or 0
      button:SetLabel(GC.L[DECK_LABELS[slot]])
      button:SetVariant(not on and "segment" or Theme.Plate() and "active" or "tab")
      if not on and button.text then setColor(button.text, UI.Look.Quiet()) end
      setColor(button.count, on and (Theme.color.goldHi or Theme.color.gold) or Theme.color.fgDim)
      fitDeck(button, counts[id] or 0, sold > 0 and (GC.L["%d sold"]):format(sold) or nil)
      if button.line then
        if on then button.line:Show() else button.line:Hide() end
      end
    end
  end
  Toolbar.LayoutTop()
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
      button = Theme.Button(container, "ghost", "badge", 11)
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

-- How wide the buttons stand for their words in the player's language, measured once a font scale. A
-- width the client cannot measure is left out.
local function wordWidths(container)
  if Toolbar.words then return Toolbar.words end
  local words = {}
  local function measure(id, button, labels)
    if not (button.FitLabels and button.GetWidth) then return end
    button:FitLabels(labels, 0)
    words[id] = button:GetWidth()
  end
  measure("wheel", container.wheelButton, { GC.L["WHEEL"] })
  measure("refresh", container.refreshButton, { GC.L["REFRESH"], "99 / 99" })
  for slot, id in ipairs(CHIP_IDS) do measure(id, container.filterButtons[id], { GC.L[CHIP_LABELS[slot]] }) end
  Toolbar.words = words
  return words
end

local function widthOf(button, least)
  return button.GetWidth and button:GetWidth() or least
end

-- Row 1: the decks from the left, REFRESH and WHEEL, while it is offered, from the right, each as wide as
-- its words. Where they do not all fit WHEEL is its icon alone, its hover saying what it is.
function Toolbar.LayoutTop()
  local container = UI.container
  local wheel, refresh = container.wheelButton, container.refreshButton
  if not (wheel and refresh and container.filterButtons and container.deckButtons.listed) then return end
  local words = wordWidths(container)
  local own = math.max(REFRESH_W, words.refresh or 0)
  refresh:SetWidth(own)
  -- The window's cross stands at the row's end; docked, the auction house has its own.
  local close = UI.window and UI.window.closeBtn
  local cross = container.lifted and close and close:IsShown() == true and CLOSE_W or 0
  refresh:ClearAllPoints()
  refresh:SetPoint("TOPRIGHT", -cross, -2)
  local room = (UI.rowWidth or 0) - widthOf(container.deckButtons.post, DECK_W)
    - widthOf(container.deckButtons.listed, DECK_W) - own - cross - Theme.pad.s
  if wheel:IsShown() == true then
    own = words.wheel or WHEEL_W
    local alone = own + TOP_GAP > room
    wheel:SetWidth(alone and WHEEL_ICON_W or own)
    wheel:SetLabel(alone and "" or GC.L["WHEEL"])
    room = room - (alone and WHEEL_ICON_W or own) - TOP_GAP
  end
  Toolbar.PlaceStale(room)
end

-- The window's word on how old the imported prices are stands at the right end of the title strip
-- (UI/SniperFrame.lua's staleText), where this tab has its buttons: here it moves left of them, and is not
-- drawn where row 1 has no room for it.
function Toolbar.PlaceStale(room)
  local container, window = UI.container, UI.window
  local stale = window and window.staleText
  if not (container and container.lifted and stale and stale.SetAlpha and window.closeBtn) then return end
  Toolbar.staleRoom = room or Toolbar.staleRoom
  stale:ClearAllPoints()
  if not Toolbar.StripTaken() then
    stale:SetPoint("RIGHT", window.closeBtn, "LEFT", -Theme.pad.m, 0)
    stale:SetAlpha(1)
    return
  end
  local wheel = container.wheelButton
  stale:SetPoint("RIGHT", wheel:IsShown() and wheel or container.refreshButton, "LEFT", -Theme.pad.m, 0)
  local width = stale.GetUnboundedStringWidth and stale:GetUnboundedStringWidth() or 0
  stale:SetAlpha(width + 2 * Theme.pad.m <= (Toolbar.staleRoom or 0) and 1 or 0)
end

-- Whether row 1 has the window's title strip: the tab is up and Settings, which lies under the strip, not.
function Toolbar.StripTaken()
  local container = UI.container
  if not (container and container.lifted and container:IsShown()) then return false end
  return not (GC.SettingsUI and GC.SettingsUI.IsShown and GC.SettingsUI.IsShown())
end

-- Hands the strip over as the tab comes up and goes (GC.Sell.Show, GC.Sell.Hide) and as Settings opens and
-- shuts over it (UI/SettingsFrame.lua): row 1 in the window's title's place, or the title back.
function Toolbar.PaintStrip()
  local container, window = UI.container, UI.window
  if not (container and container.lifted and container.topRow) then return end
  local taken = Toolbar.StripTaken()
  if taken then container.topRow:Show() else container.topRow:Hide() end
  local title = window and window.titleBar and window.titleBar.title
  if title and title.SetAlpha then title:SetAlpha(taken and 0 or 1) end
  -- The cross stands in the row, in line with its buttons, and goes back to the window's corner with the title.
  local close = window and window.closeBtn
  if close and close.ClearAllPoints then
    if taken then
      close:ClearAllPoints()
      close:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -2)
      Toolbar.closeMoved = true
    elseif Toolbar.closeMoved then
      close:ClearAllPoints()
      close:SetPoint("TOPRIGHT", window.titleBar.bar, "TOPRIGHT", -5, -1)
      Toolbar.closeMoved = nil
    end
  end
  Toolbar.PlaceStale()
  if not taken then return end
  -- A one-line text hidden and shown again can come back undrawn, and setting the text it holds does
  -- nothing: cleared and set, as UI/Sell/Frame.lua's GC.Sell.Show does for the dock.
  for _, button in ipairs({ container.deckButtons.post, container.deckButtons.listed, container.wheelButton,
      container.refreshButton }) do
    local label = button.label
    if label then button:SetLabel(""); button:SetLabel(label) end
    for _, fs in ipairs({ button.count or false, button.chip and button.chip.text or false }) do
      if fs then local text = fs:GetText() or ""; fs:SetText(""); fs:SetText(text) end
    end
  end
end

-- The deck's two totals (owner, 2026-10-10). Three figures before them were COST, ASKING and AT MARKET
-- over every row on the deck, and read "0", "0" and "Unknown" on a deck whose every price was known: the
-- tab had moved on to a selling list and a price per row, and the totals had not. YOU GET is what the deck
-- brings in at the prices on it, after the 5% cut; PROFIT is what that leaves once the stock is paid for,
-- and is not shown at all while the cost of any of it is unknown -- a figure with a hole in it is worse
-- than none. Same label/id split as PRICE_CHIP_LABELS/PRICE_CHIP_IDS in UI/Sell/Inspector.lua.
-- @localised-keys
local STAT_LABELS = {
  "YOU GET", "PROFIT",
}
local STAT_IDS = { "total", "profit" }
-- What each total's tooltip says under its name; YOU GET's, by deck.
-- @localised-keys
local STAT_TIPS = {
  total = {
    post = "What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut.",
    listed = "What your lots bring in if they all sell, after the auction house's 5% cut.",
  },
  profit = "YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it.",
}
local STAT_GAP = 22
local ROW2_Y = -58 -- the middle of row 2

local function buildStats(container)
  container.summary, container.summaryLabels, container.summaryHits = {}, {}, {}
  for i, id in ipairs(STAT_IDS) do
    local label = UI.Look.Text(container, "head")
    label:SetJustifyH("LEFT"); label:SetWordWrap(false)
    label:SetText(GC.L[STAT_LABELS[i]]); setColor(label, Theme.color.fgDim)
    local value = UI.Look.Text(container, "total")
    value:SetJustifyH("LEFT"); value:SetWordWrap(false)
    container.summary[id], container.summaryLabels[id] = value, label
    -- What the figure is, on hover: a FontString cannot take mouse scripts, so an invisible
    -- frame over the label and the figure, which read as one control. The deck is read at
    -- hover time, so the words cannot go stale between renders.
    local hit = CreateFrame("Frame", nil, container)
    hit:SetPoint("TOPLEFT", value, "TOPLEFT", 0, 4)
    hit:SetPoint("BOTTOMRIGHT", value, "BOTTOMRIGHT", 0, -4)
    hit:EnableMouse(true)
    hit:SetScript("OnEnter", function(self)
      if not value:IsShown() then return end
      local tip = STAT_TIPS[id]
      if type(tip) == "table" then tip = tip[container.summaryDeck or "post"] end
      UI.Look.Tip(self, GC.L[STAT_LABELS[i]], { GC.L[tip] })
    end)
    hit:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    container.summaryHits[id] = hit
  end
end

-- "3 held back": what POST passes over until everything else is up (UI.Look.Held), in amber beside the
-- totals. A press shows only those rows, another all of them again; the hover says why each is held.
local function buildHeld(container)
  local held = Theme.Button(container, "warn", "badge", 11)
  held:SetSize(90, 22)
  held:SetScript("OnClick", function()
    UI.chips.held = not UI.chips.held
    S.rowPlaces = {} -- other rows on screen: settled fresh, as for a chip
    UI.List.RenderRows()
  end)
  local hook = held.HookScript and "HookScript" or "SetScript"
  held[hook](held, "OnEnter", function(self)
    local lines = UI.Dock.HeldBackLines()
    if #lines > 0 then UI.Look.Tip(self, GC.L["Held back from the queue"], lines) end
  end)
  held[hook](held, "OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  held:Hide()
  container.heldButton = held
end

local function paintHeld(container)
  local held, on = container.heldButton, UI.chips.held == true
  local count = activeDeck() == "post" and #UI.Look.Held() or 0
  if count == 0 and not (on and activeDeck() == "post") then
    held:Hide()
    return 0
  end
  local label = (GC.L["%d held back"]):format(count)
  if held.fitted ~= label .. "|" .. tostring(Theme.Scale and Theme.Scale() or 1) then
    held.fitted = label .. "|" .. tostring(Theme.Scale and Theme.Scale() or 1)
    held:SetLabel(label)
    held:SetWidth(90)
    if held.FitLabels then held:FitLabels({ label }, 40); held:SetWidth(widthOf(held, 90) - 6) end
  end
  held:SetVariant(on and Theme.Plate() and "active" or "warn")
  if held.bg and held.bg.SetVertexColor and not Theme.Plate() then
    local c = Theme.color.amber
    held.bg:SetVertexColor(c[1], c[2], c[3], 0.10)
  end
  if held.SetRing then held:SetRing(on and Theme.color.amber or nil) end
  held:Show()
  return widthOf(held, 90)
end

-- Row 2: the totals from the left with what POST holds back after them, the well with the search box and
-- the chips at the right. Short of room it lets go, in turn, of PROFIT's word (its figure wears a "+"), of
-- PROFIT, and of the search box, which takes its filter with it: a list narrowed by a box nobody can see
-- is a list that looks broken.
local SEARCH_MIN, WELL_MAX = 104, 340
function Toolbar.LayoutSearch()
  local container = UI.container
  if not container.searchWell then return end
  Toolbar.LayoutTop()
  local words, chips = wordWidths(container), 0
  for slot, id in ipairs(activeDeck() == "post" and CHIP_IDS or {}) do
    local chip = container.filterButtons[id]
    local width = (words[id] and words[id] - 6 or CHIP_WIDTHS[slot]) + (container.chipBox or 0)
    if chip.tick and chip.tick:IsShown() then width = width + TICK end
    chip:SetWidth(width)
    chips = chips + width + 1
  end
  local shown = container.summaryShown or {}
  local function stat(id, named)
    if not shown[id] then return 0 end
    return (named and wide(container.summaryLabels[id]) + 6 or 0) + wide(container.summary[id]) + STAT_GAP
  end
  local held = paintHeld(container)
  if held > 0 then held = held + STAT_GAP end
  local room = (UI.rowWidth or 0) - chips - stat("total", true) - held
  local named, profit = true, shown.profit == true
  if room - stat("profit", true) < SEARCH_MIN then named = false end
  if profit and not named and room - stat("profit", false) < SEARCH_MIN then profit = false end
  local box = room - (profit and stat("profit", named) or 0)

  local at = container
  for _, id in ipairs(STAT_IDS) do
    local value, label, hit = container.summary[id], container.summaryLabels[id], container.summaryHits[id]
    local up = shown[id] and (id == "total" or profit)
    local worded = up and (id == "total" or named)
    label:ClearAllPoints(); value:ClearAllPoints()
    if up then
      local first = worded and label or value
      -- The word stands on the figure's own foot: 2px under its middle.
      local drop = worded and -2 or 0
      if at == container then first:SetPoint("LEFT", container, "TOPLEFT", 0, ROW2_Y + drop)
      else first:SetPoint("LEFT", at, "RIGHT", STAT_GAP, drop) end
      if worded then value:SetPoint("LEFT", label, "RIGHT", 6, 2) end
      at = value
    end
    UI.Look.Show(value, up); UI.Look.Show(label, worded)
    -- The hover frame goes with its figure: left up over a hidden one it took the mouse (review).
    UI.Look.Show(hit, up)
  end
  container.heldButton:ClearAllPoints()
  if at == container then container.heldButton:SetPoint("LEFT", container, "TOPLEFT", 0, ROW2_Y)
  else container.heldButton:SetPoint("LEFT", at, "RIGHT", STAT_GAP, 0) end

  local fits = box >= SEARCH_MIN
  container.searchWell:SetWidth(fits and math.min(WELL_MAX, chips + box) or chips)
  UI.Look.Show(container.search, fits)
  UI.Look.Show(container.searchIcon, fits)
  local rule = container.searchRule
  UI.Look.Show(rule, fits and activeDeck() == "post")
  -- Up to the chips, or to the well's own end where it has none.
  container.search:SetPoint("RIGHT", rule:IsShown() and rule or container.searchWell, rule:IsShown() and "LEFT" or "RIGHT", -4, 0)
  applySearch()
  if not fits then container.searchHint:Hide() end
end

function Toolbar.Build()
  local container = UI.container
  -- Row 1 on a frame of its own, so that it can leave the title strip to Settings (Toolbar.PaintStrip).
  local topRow = CreateFrame("Frame", nil, container)
  topRow:SetPoint("TOPLEFT", 0, 0); topRow:SetPoint("TOPRIGHT", 0, 0); topRow:SetHeight(TAB_H + 1)
  container.topRow = topRow
  local hair, gold = Theme.color.border, Theme.color.gold
  local rule = container:CreateTexture(nil, "ARTWORK")
  rule:SetColorTexture(hair[1], hair[2], hair[3], 0.09)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", 0, -TAB_H); rule:SetPoint("TOPRIGHT", 0, -TAB_H)
  local progress = container:CreateTexture(nil, "OVERLAY")
  -- Thinner and quieter than the line under the open deck's name, which it runs along.
  progress:SetColorTexture(gold[1], gold[2], gold[3], 0.6)
  progress:SetHeight(1)
  progress:SetPoint("TOPLEFT", 0, -TAB_H)
  progress:Hide()
  container.progress = progress
  local refreshButton = Theme.Button(topRow, "ghost", "plaque", 12)
  refreshButton:SetSize(REFRESH_W, 26); refreshButton:SetPoint("TOPRIGHT", 0, -2)
  if refreshButton.SetLeadIcon then refreshButton:SetLeadIcon(nil, "refresh") end
  refreshButton:SetLabel(GC.L["REFRESH"])
  container.refreshButton = refreshButton
  -- WHEEL, beside it as DEALS' own is beside SCAN: painted by UI/Sell/Keys.lua's Dock.PaintWheel, placed by
  -- Toolbar.LayoutTop.
  local wheelButton = Theme.Button(topRow, "ghost", "plaque", 12)
  wheelButton:SetSize(WHEEL_W, 26)
  wheelButton:SetPoint("RIGHT", refreshButton, "LEFT", -TOP_GAP, 0)
  if wheelButton.SetLeadIcon then wheelButton:SetLeadIcon(nil, "wheel") end
  -- A word starts right after its icon, and the icon stays put while REFRESH counts.
  for _, button in ipairs({ refreshButton, wheelButton }) do
    if button.leadIcon and button.text then button.text:SetJustifyH("LEFT") end
    if button.SetRing then button:SetRing(GC.Kit.Tokens.ink(0.10)) end
  end
  if refreshButton.leadIcon and refreshButton.leadIcon.SetPoint then
    refreshButton.leadIcon:SetSize(14, 14)
    refreshButton.leadIcon:SetPoint("LEFT", refreshButton, "LEFT", 10, 0)
  end
  wheelButton:SetLabel(GC.L["WHEEL"])
  wheelButton:SetScript("OnClick", function() UI.Dock.ToggleWheel() end)
  UI.List.Explain(wheelButton, GC.L["WHEEL"], { GC.L["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] })
  wheelButton:Hide()
  container.wheelButton = wheelButton
  -- Wrapped, not passed directly: OnClick hands the handler (self, button, down),
  -- so GC.Sell.Refresh would receive the button as its `automatic` flag -- truthy
  -- -- and every press would take the stand-aside path that exists for the timer.
  -- The button would have gone on doing nothing, which is the bug this argument
  -- was added to fix.
  refreshButton:SetScript("OnClick", function() GC.Sell.Refresh() end)
  -- Row 2's well, at its right end: the search box, then the two chips.
  local searchWell = CreateFrame("Frame", nil, container)
  searchWell:SetSize(200, 26)
  searchWell:SetPoint("RIGHT", container, "TOPRIGHT", 0, ROW2_Y)
  local swc = Theme.color.bg or Theme.color.panel
  Theme.ShapeTexture(searchWell, "BACKGROUND", "control",
    { swc[1], swc[2], swc[3], 1 }):SetAllPoints(searchWell)
  Theme.ShapeTexture(searchWell, "BORDER", "control",
    GC.Kit.Tokens.ink(0.10), true):SetAllPoints(searchWell)
  -- Two chips, where there were five. Not a cut: three of the old five became the DECK switch
  -- below ("in bags" and "listed" are the decks themselves) and "GC" was a provenance cut
  -- sitting where a player expected "my auctions" -- provenance stays on the tooltip. What is
  -- left are the two questions that NARROW a deck instead of replacing it, which is why they
  -- are booleans and can both be on at once. The old five could not express that at all.
  container.filterButtons = {}
  local previous
  for slot = #CHIP_IDS, 1, -1 do
    local id = CHIP_IDS[slot]
    local button = Theme.Button(searchWell, "ghost", "badge", 11)
    -- Classic draws a filter as a check box and its words; the box takes 22px more.
    container.chipBox = button.SetCheckStyle and button:SetCheckStyle() or 0
    button:SetSize(CHIP_WIDTHS[slot] + container.chipBox, 24)
    if previous then button:SetPoint("RIGHT", previous, "LEFT", -1, 0)
    else button:SetPoint("RIGHT", searchWell, "RIGHT", -1, 0) end
    -- A cell of the well: a hairline before it, and a check before its word while it is on.
    button.rule = searchWell:CreateTexture(nil, "ARTWORK")
    button.rule:SetColorTexture(hair[1], hair[2], hair[3], 0.09)
    button.rule:SetSize(1, 24)
    button.rule:SetPoint("RIGHT", button, "LEFT", 0, 0)
    if container.chipBox == 0 and Theme.SetIcon then
      button.tick = button:CreateTexture(nil, "ARTWORK")
      button.tick:SetSize(11, 11)
      button.tick:SetPoint("LEFT", button, "LEFT", 9, 0)
      Theme.SetIcon(button.tick, "check", Theme.color.goldHi or Theme.color.gold)
      button.tick:Hide()
    end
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
  container.searchRule = previous.rule

  -- The decks: the one control this tab turns on. "What can I list" and "what is
  -- already listed" are two jobs, and serving both from one table is what forced the action
  -- column to change its verb from row to row -- Post here, Repost there, Set cost on the next
  -- -- so no player could ever read ahead. One deck, one verb.
  -- They stand where the window's title does and name the screen as it did (owner, 2026-12-27).
  container.deckButtons = {}
  local deckPrevious
  for _, id in ipairs(DECK_IDS) do
    local button = Theme.Button(topRow, "segment", "plaque", 15)
    button:SetSize(DECK_W, Theme.Plate() and 26 or TAB_H + 1)
    if deckPrevious then button:SetPoint("LEFT", deckPrevious, "RIGHT", 4, 0)
    else button:SetPoint("TOPLEFT", 0, Theme.Plate() and -4 or 0) end
    buildDeck(button)
    if not Theme.Plate() then
      button.line = button:CreateTexture(nil, "OVERLAY")
      button.line:SetColorTexture(gold[1], gold[2], gold[3], 1)
      button.line:SetHeight(2)
      button.line:SetPoint("BOTTOMLEFT", 0, 0); button.line:SetPoint("BOTTOMRIGHT", 0, 0)
      button.line:Hide()
    end
    button:SetScript("OnClick", function()
      S.filterMode = id
      S.rowPlaces = {} -- a different deck is a different list; settle it fresh
      UI.chips.held = false
      -- A deck change invalidates whatever the other deck's chips were narrowing to, and an
      -- expansion opened on a row that is not on this deck would render against nothing.
      Toolbar.PaintDeckSwitch(); Toolbar.PaintFilterChips(); UI.List.RenderRows()
    end)
    container.deckButtons[id] = button
    deckPrevious = button
  end
  Toolbar.PaintDeckSwitch()
  Toolbar.PaintFilterChips()
  buildStats(container)
  buildHeld(container)

  -- The GROUPS row's label; its chips are made as the row first needs them (Toolbar.PaintGroups).
  local groupsLabel = UI.Look.Text(container, "head")
  groupsLabel:SetJustifyH("LEFT")
  groupsLabel:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(UI.GROUPS.TOP + 4))
  groupsLabel:SetText(GC.L["GROUPS"])
  setColor(groupsLabel, Theme.color.fgDim)
  groupsLabel:Hide()
  container.groupsLabel, container.groupChips = groupsLabel, {}

  -- Forty positions is an ordinary posting deck, and finding one of them was a matter of reading down
  -- the list. The box is the well's, which is the kit's own (InputBoxTemplate is a fixed 20px strip of
  -- Blizzard's stone border, a third shorter than everything on the row).
  local searchIcon = searchWell:CreateTexture(nil, "ARTWORK")
  searchIcon:SetSize(13, 13)
  searchIcon:SetPoint("LEFT", searchWell, "LEFT", 9, 0)
  if Theme.SetIcon then Theme.SetIcon(searchIcon, "search", Theme.color.fgDim) end
  container.searchIcon = searchIcon
  local search = CreateFrame("EditBox", nil, searchWell)
  search:SetAutoFocus(false)
  search:SetPoint("TOPLEFT", 30, -2)
  search:SetPoint("BOTTOMLEFT", 30, 2)
  search:SetPoint("RIGHT", container.searchRule, "LEFT", -4, 0)
  -- Guarded for busted; in the client a bare EditBox with no font draws no text at all.
  if search.SetFont then
    local function face(scale) search:SetFont(Theme.FONT_LABEL or Theme.FONT_UI, 12 * scale, "") end
    face(Theme.Scale())
    search:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    Theme.OnRescale(face)
  end
  container.search = search
  local searchHint = Theme.Label(searchWell, 12)
  searchHint:SetJustifyH("LEFT")
  searchHint:SetPoint("LEFT", searchWell, "LEFT", 30, 0)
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
  container.searchWell = searchWell
  Toolbar.LayoutSearch()
  if Theme.OnRescale then
    Theme.OnRescale(function()
      Toolbar.words = nil
      Toolbar.PaintDeckSwitch()
      Toolbar.LayoutSearch()
    end)
  end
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
  UI.chips.held = false
  container.search:SetText(name)
  applySearch()
  Toolbar.PaintDeckSwitch(); Toolbar.PaintFilterChips(); UI.List.RenderRows()
end

GC.SellView.paintDeck = function()
  if UI.container and UI.container.deckButtons then UI.Toolbar.PaintDeckSwitch() end
end
