-- The dock's posting panel (owner, 2026-10-10). It used to take three places to post one item --
-- the circle to mark it, the item's panel for its price and how many, the dock's POST to send it
-- -- so the bulk action was more work than the row it was meant to save. Now the dock holds the
-- item POST posts next, with its price and how many, beside SKIP and POST: Blizzard's own sell
-- pane, and Auctionator's. Each row keeps a Post of its own beside its price (owner, same day:
-- "it is handy"). The dock's item is the one the player clicked (S.dockKey), or the next one on
-- the selling list in the list's own order (UI.Dock.Current). After a post or a SKIP the dock
-- moves on; the walk goes over the list once a visit (GC.Sell._HoldDoneInQueue).
--
-- What a post spends is still decided where it always was: the price and the number typed here
-- are the same priceOverrides and quantityOverrides BuildPostPlan reads, and POST is onQueueClick
-- (UI/Sell/Dock.lua) -- this file makes no auction-house call.
local _, GC = ...

local Theme = GC.Theme
local S = GC.SellState
local Post = GC.SellPost
local overrideKey = GC.SellUtil.overrideKey
local effectivePostUnit, postQuantity = GC.SellUtil.effectivePostUnit, GC.SellUtil.postQuantity
local UI = GC.SellUI
local PostPanel, DOCK = UI.PostPanel, UI.DOCK
local setColor, formatCell = UI.fmt.setColor, UI.fmt.cell
local priceText, priceBoxCopper = UI.fmt.priceText, UI.fmt.priceBoxCopper

-- A sunken well with a bare EditBox in it: the look the item panel's price box had.
local function well(container, width)
  local bg = CreateFrame("Frame", nil, container)
  bg:SetSize(width, DOCK.BOX_H)
  -- The window's own ground colour; several of this suite's theme doubles carry no `bg`.
  local wellc = Theme.color.bg or Theme.color.panel
  local fill = Theme.ShapeTexture(bg, "BACKGROUND", "control",
    { wellc[1], wellc[2], wellc[3], 1 })
  fill:SetAllPoints(bg)
  bg.ring = Theme.ShapeTexture(bg, "BORDER", "control", GC.Kit.Tokens.ink(0.14), true)
  bg.ring:SetAllPoints(bg)
  local box = CreateFrame("EditBox", nil, bg)
  box:SetAutoFocus(false)
  box:SetPoint("TOPLEFT", bg, "TOPLEFT", 8, -2)
  box:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -6, 2)
  -- Guarded for busted, whose EditBox doubles stop at the text API. In the client a bare
  -- EditBox with no font does not draw its text at all, so this is not optional.
  if box.SetFont then
    box:SetFont(Theme.FONT_UI_BOLD, 13 * Theme.Scale(), "")
    box:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    Theme.OnRescale(function(scale) box:SetFont(Theme.FONT_UI_BOLD, 13 * scale, "") end)
  end
  return bg, box
end

-- What a box typed into belongs to: the item that was in the dock when the box was clicked into.
-- A post landing mid-typing moves the dock on, and a number typed for one item must never land
-- on the next. `apply(box, key, settled)` records it -- live on every keystroke, settled on
-- Enter or focus loss -- into S[`store`]; Escape puts back what was there before the box was
-- clicked into, since the keystrokes recorded as they went (review). A box clicked into and out
-- of without a keystroke records nothing: GoldCap's own price must not turn into the seller's
-- and stop following the market (review). `refuse(box)`, when given, turns away text that
-- cannot be recorded at all: nothing is, and the typing and the cursor stay for the seller to
-- fix rather than reverting under them.
local function bind(box, store, apply, refuse)
  box:SetScript("OnEditFocusGained", function(self)
    self.editingKey, self.edited = PostPanel.key, false
    self.before = self.editingKey and S[store][self.editingKey]
  end)
  box:SetScript("OnTextChanged", function(self, byUser)
    -- Only the player's own typing: a SetText from a paint fires this too.
    if not byUser or self.committing then return end
    if not self.editingKey or self.editingKey ~= PostPanel.key then return end
    self.edited = true
    apply(self, self.editingKey, false)
  end)
  local function commit(self)
    if self.committing then return end
    local key = self.editingKey
    local mine = key ~= nil and key == PostPanel.key and self.edited
    if mine and refuse and refuse(self) then return end
    self.editingKey, self.edited = nil, false
    -- ClearFocus raises OnEditFocusLost, which is this same function.
    self.committing = true
    self:ClearFocus()
    self.committing = false
    if mine then apply(self, key, true) else UI.List.RenderRows() end
  end
  box:SetScript("OnEnterPressed", commit)
  box:SetScript("OnEditFocusLost", commit)
  box:SetScript("OnEscapePressed", function(self)
    local key = self.editingKey
    if key ~= nil and key == PostPanel.key and self.edited then
      -- A Confirm armed with what was typed is let go, as any other change does.
      if S[store][key] ~= self.before then Post.WalkAway() end
      S[store][key] = self.before
    end
    self.editingKey, self.edited = nil, false
    self.committing = true
    self:ClearFocus()
    self.committing = false
    UI.List.RenderRows()
  end)
end

-- Takes the focus from a box without recording anything: the dock moved on under it.
local function letGo(box)
  if not (box.HasFocus and box:HasFocus()) then return end
  box.editingKey = nil
  box.committing = true
  box:ClearFocus()
  box.committing = false
end

-- The price: empty hands the decision back to GoldCap, which is a real answer. Half-typed text
-- ("39." between two keystrokes) keeps the last price that read as one. A Confirm waiting on the
-- old price is let go: it would send the price it was armed with, not the one now on screen. The
-- queue is built again once the price is settled, as for how many (setQuantity): on WoW: Forever
-- how many a post lists depends on the price, the units already up at or under it counting
-- against the sale pace, and the queue reads the price live (GC.Sell._QueueOpts).
local function applyPrice(box, key, settled)
  local copper
  if not (box:GetText() or ""):match("^%s*$") then
    copper = priceBoxCopper(box)
    if not copper then return end
  end
  if S.priceOverrides[key] ~= copper then Post.WalkAway() end
  S.priceOverrides[key] = copper
  if settled and not S.postingRow then GC.SellCompose.Queue() end
  UI.List.RenderRows()
end

local function unreadablePrice(box)
  local text = box:GetText() or ""
  if text:match("^%s*$") or priceBoxCopper(box) then return false end
  UI.Dock.Answer(GC.L["Type a price in gold, or clear the box to use GoldCap's"])
  return true
end

-- How many: empty, nought or the most there is all mean "all of it", which is no entry. The
-- queue is built again only once the number is settled, and not while a post is out: that post
-- carries the number it was pinned with, and the dock's CONFIRM follows the item it pinned.
-- On WoW: Forever "all of it" is an entry of its own (GC.SellPositions.ALL): without one the sale
-- pace picks the number, so MAX has to say "all" and clearing the box says "the pace's".
local function setQuantity(key, n, settled)
  local _, most = postQuantity(PostPanel.position)
  local chosen
  if n == GC.SellPositions.ALL then
    chosen = n
  elseif n and n > 0 and n < most then
    chosen = n
  elseif n and n >= most and most > 0 and GC.Sell.OnForever() then
    chosen = GC.SellPositions.ALL
  end
  -- As the price's: a Confirm armed with another number is let go.
  if S.quantityOverrides[key] ~= chosen then Post.WalkAway() end
  S.quantityOverrides[key] = chosen
  if settled and not S.postingRow then GC.SellCompose.Queue() end
  UI.List.RenderRows()
end

local function applyQuantity(box, key, settled)
  local n = tonumber((box:GetText() or ""):match("^%s*(%d+)%s*$") or "")
  -- Between two keystrokes the box can be empty; that is not yet an answer.
  if not settled and not (n and n > 0) then return end
  setQuantity(key, n, settled)
end

-- How far from the dock's right edge the item's words stop: the controls right to left from POST,
-- as Build and Layout chain them, and DOCK.GAP. Read off the widths the client measured (POST and
-- SKIP fit their words), so the name keeps whatever the player's language leaves it.
local function controlsWidth(c)
  -- Off the client (busted) a button double may not answer GetWidth: its narrowest, then.
  local function width(button, least) return button.GetWidth and button:GetWidth() or least end
  local w = DOCK.PAD + width(c.queueButton, DOCK.POST_W)
  if c.skipButton:IsShown() then
    w = w + DOCK.BUTTON_GAP + width(c.skipButton, DOCK.SKIP_W)
    if c.netValue:IsShown() then
      local note = c.netNote.GetUnboundedStringWidth and c.netNote:GetUnboundedStringWidth() or 0
      w = w + DOCK.GAP + math.ceil(note) + 4 + DOCK.NET_W
    end
    w = w + DOCK.GAP + DOCK.PRICE_W
    if c.qtyBoxBg:IsShown() then w = w + 14 + DOCK.MAX_W + 4 + DOCK.QTY_W end
  end
  return w + DOCK.GAP
end

-- How tall `fs` stands at the width its anchors give it now. Cleared first: SetText with the text a
-- FontString already holds is a no-op in the client, which then answers for the width it was last laid
-- out at. The dock stood 70 and 75 high by turns over one item, its stock line cut to "...", once the words
-- were tried at a second width (owner, 2026-12-27).
function PostPanel.Lay(fs)
  local text = fs:GetText() or ""
  fs:SetText("")
  fs:SetText(text)
  return fs:GetStringHeight() or 0
end

-- The item's icon, its name and the line under it -- the stock line, or the player's own post's
-- news in its place -- left of the controls and centred on the dock, which grows when they wrap
-- past its height (UI.Dock.SetHeight). Top points only, so a wrapped name pushes the line under
-- it down rather than over it. Run after the controls are shown or hidden: they set the width.
local function fitItem(c)
  local right = controlsWidth(c)
  local x = DOCK.PAD + (c.dockIcon:IsShown() and DOCK.ICON + DOCK.GAP or 0)
  -- WoW: Forever: the item's last 7 days, between its words and the controls, when the words keep
  -- their room beside it (UI/ForeverWeek_Camelot.lua). 0 on retail.
  local chart = PostPanel.Week and PostPanel.Week.Room(c, right, x) or 0
  -- The group's line, when there is one (paintProgress), runs under the posting row, which stands
  -- that much higher.
  local strip = c.groupProgress:IsShown() and DOCK.STRIP_H or 0
  local function place(top, edge)
    c.queueLabel:ClearAllPoints()
    c.queueLabel:SetPoint("TOPLEFT", c, "BOTTOMLEFT", x, top)
    c.queueLabel:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", -edge, top)
  end
  for _, line in ipairs({ c.dockSub, c.dockStatus }) do
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", c.queueLabel, "BOTTOMLEFT", 0, -2)
    line:SetPoint("TOPRIGHT", c.queueLabel, "BOTTOMRIGHT", 0, -2)
  end
  local under = c.dockStatus:IsShown() and c.dockStatus or c.dockSub:IsShown() and c.dockSub or nil
  -- How tall the words stand when they stop `edge` from the dock's right edge, and the least the dock
  -- does beside them.
  local function measure(edge)
    place(DOCK.H + strip, edge)
    local h = 26 -- a name and a line under it, where the face cannot be measured
    if c.queueLabel.GetStringHeight then
      h = PostPanel.Lay(c.queueLabel)
      if under then h = h + 2 + PostPanel.Lay(under) end
    end
    -- WoW: Forever's pace lines, under the stock line, and its duration buttons over POST.
    local least = 0
    if PostPanel.Forever then
      local lines, buttons = PostPanel.Forever.Height(c)
      h, least = h + lines, buttons
    end
    return math.ceil(h), least
  end
  local edge = right + chart
  local h, least = measure(edge)
  local height = math.max(DOCK.H, least, h + 2 * DOCK.PAD_Y, chart > 0 and PostPanel.Week.CHART_H + 2 * DOCK.PAD_Y or 0)
  -- WoW: Forever, a stack in a narrow window: HOW MANY leaves the words 70 to 100 pixels beside it, and
  -- they stood eleven lines tall. Over the controls they have most of the dock's width: whichever of
  -- the two stands lower. Not tried where it cannot: over the controls the dock is never under OVER_Y and
  -- the icon.
  local over = PostPanel.Forever and chart == 0 and DOCK.OVER_Y + DOCK.ICON + DOCK.PAD_Y < height
    and PostPanel.Forever.WordsOver(c)
  local top
  if over then
    local overH = math.max(measure(over), DOCK.ICON)
    if DOCK.OVER_Y + overH + DOCK.PAD_Y < height then
      edge, h, height = over, overH, DOCK.OVER_Y + overH + DOCK.PAD_Y
      top = DOCK.OVER_Y + h / 2 + strip
    else
      measure(edge)
    end
  end
  -- The wheel posts one item after another: the dock grows for one that needs it and stays so while the
  -- button is lit, or the list over it would jump at every turn.
  if UI.Dock.WheelPosts() then height = math.max(height, UI.Dock.Height() - strip) end
  local mid = top or height / 2 + strip
  place(math.floor(mid + h / 2), edge)
  if chart > 0 then PostPanel.Week.Place(c, right, mid) end
  c.dockIcon:ClearAllPoints()
  c.dockIcon:SetPoint("LEFT", c, "BOTTOMLEFT", DOCK.PAD + 1, mid)
  c.queueButton:ClearAllPoints()
  c.queueButton:SetPoint("RIGHT", c, "BOTTOMRIGHT", -DOCK.PAD, DOCK.CTRL_Y + strip)
  UI.Dock.SetHeight(height + strip)
end

-- How far POST's walk has got through the group the GROUPS row picked, this visit: the items of
-- it posted or passed over, and the items of it still on the walk (queued, or held back and still
-- stopped at), as "Posting Herbs: 1 of 4 done" and a bar under the posting row (the 2026-10-25
-- design). Nothing picked, or nothing of the group to walk, and the line is not there.
local function paintProgress(c)
  local done, total = 0, 0
  if S.group then
    local seen = {}
    for _, visit in ipairs({ S.postedThisVisit, S.passedThisVisit }) do
      for key in pairs(visit) do
        if not seen[key] and GC.Sell.InPickedGroup(key) then seen[key], done = true, done + 1 end
      end
    end
    total = done
    for _, list in ipairs({ S.queueEntries or {}, S.queueSkipped or {} }) do
      for _, entry in ipairs(list) do
        if not seen[entry.positionKey] then total = total + 1 end
      end
    end
  end
  if total == 0 then
    c.groupProgress:Hide(); c.groupBar:Hide(); c.groupBarFill:Hide(); c.groupRule:Hide()
    return
  end
  c.groupProgress:SetText(S.group == "mine" and (GC.L["Posting your groups: %d of %d done"]):format(done, total)
    or (GC.L["Posting %s: %d of %d done"]):format(S.groupName or S.group, done, total))
  local y = DOCK.STRIP_H / 2 + 2
  c.groupProgress:ClearAllPoints()
  c.groupProgress:SetPoint("LEFT", c, "BOTTOMLEFT", DOCK.PAD, y)
  c.groupBar:ClearAllPoints()
  c.groupBar:SetPoint("LEFT", c.groupProgress, "RIGHT", 10, 0)
  c.groupRule:ClearAllPoints()
  c.groupRule:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", DOCK.PAD, DOCK.STRIP_H + 2)
  c.groupRule:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -DOCK.PAD, DOCK.STRIP_H + 2)
  c.groupProgress:Show(); c.groupBar:Show(); c.groupRule:Show()
  -- A bar's fill is as long as the share done, and not there at none: a texture 0 wide is drawn
  -- at its own size by the client.
  if done > 0 then
    c.groupBarFill:SetWidth(math.max(2, math.floor(DOCK.BAR_W * done / total)))
    c.groupBarFill:Show()
  else
    c.groupBarFill:Hide()
  end
end

-- The player's own post's news under the item's name, in the stock line's place, for as long as
-- there is any (GC.Sell._PaintDock wrote it); the walk's words stay in the toolbar's line.
local function placeNews(c, item)
  if GC.Sell._postNote then
    c.dockStatus:Show(); c.dockSub:Hide()
  else
    c.dockStatus:Hide()
    if item then c.dockSub:Show() end
  end
end

-- SKIP: the dock's item is passed over for this visit. Its button's click, and the SELL: skip item
-- key (UI/Sell/Dock.lua's Dock.SkipKey), which presses it only while the button is up and lit.
function PostPanel.Skip()
  local key = PostPanel.key
  if not key then return end
  -- Its post on the wire decides where the dock goes (Paint disables SKIP meanwhile; a click
  -- before that paint lands here).
  local out = S.postingRow
  if out and out.position and out.position.positionKey == key
      and (out.postStage == "posting" or out.postStage == "confirming") then return end
  Post.WalkAway() -- an armed post is a question; moving on answers it "no"
  -- The dock goes on to the next item, and the item's panel, if open, goes with it: its row
  -- does not stay lit under a dock that has moved on (owner, 2026-10-10 and 2026-10-11).
  GC.Sell.PassDockItem(key)
  UI.List.RenderRows()
end

-- The posting row, right to left from POST (built by UI/Sell/Dock.lua): SKIP, what the post
-- fetches, the price and how many; the item itself left of them (fitItem).
function PostPanel.Build()
  local c = UI.container

  local skip = Theme.Button(c, "ghost", "plaque", 12)
  skip:SetSize(DOCK.SKIP_W, DOCK.BUTTON_H)
  skip:SetPoint("RIGHT", c.queueButton, "LEFT", -DOCK.BUTTON_GAP, 0)
  skip:SetLabel(GC.L["SKIP"])
  if skip.SetRing then skip:SetRing(GC.Kit.Tokens.ink(0.12)) end
  local function fitSkip() skip:FitLabels({ GC.L["SKIP"] }, DOCK.SKIP_W) end
  if skip.FitLabels and Theme.OnRescale then fitSkip(); Theme.OnRescale(fitSkip) end
  skip:SetScript("OnClick", function() PostPanel.Skip() end)
  c.skipButton = skip

  -- What this post fetches: the row's YOU GET, for what the dock is about to send, and beside it
  -- what the price makes over what one cost (the 3C design). The margin is as wide as its words.
  c.netValue = UI.Look.Text(c, "price")
  c.netValue:SetWidth(DOCK.NET_W)
  c.netValue:SetJustifyH("RIGHT"); c.netValue:SetWordWrap(false)
  c.netNote = UI.Look.Text(c, "share")
  c.netNote:SetJustifyH("LEFT"); c.netNote:SetWordWrap(false)
  c.netHead = UI.Look.Text(c, "head")
  c.netHead:SetJustifyH("RIGHT")
  c.netHead:SetPoint("BOTTOMRIGHT", c.netValue, "RIGHT", 0, DOCK.BOX_H / 2 + 4)
  setColor(c.netHead, Theme.color.fgDim)

  c.priceBoxBg, c.priceBox = well(c, DOCK.PRICE_W)
  bind(c.priceBox, "priceOverrides", applyPrice, unreadablePrice)
  c.priceHead = UI.Look.Text(c, "head")
  c.priceHead:SetPoint("BOTTOMLEFT", c.priceBoxBg, "TOPLEFT", 0, 4)

  c.qtyMax = Theme.Button(c, "ghost", "badge", 11)
  c.qtyMax:SetSize(DOCK.MAX_W, 22)
  c.qtyMax:SetPoint("RIGHT", c.priceBoxBg, "LEFT", -14, 0)
  c.qtyMax:SetScript("OnClick", function()
    local key = PostPanel.key
    if not key then return end
    letGo(c.qtyBox)
    setQuantity(key, GC.Sell.OnForever() and GC.SellPositions.ALL or nil, true)
  end)
  -- How many there are is the stock line's "×246 in bags"; MAX sets all of them.
  c.qtyBoxBg, c.qtyBox = well(c, DOCK.QTY_W)
  if c.qtyBox.SetNumeric then c.qtyBox:SetNumeric(true) end
  if c.qtyBox.SetMaxLetters then c.qtyBox:SetMaxLetters(6) end
  c.qtyBoxBg:SetPoint("RIGHT", c.qtyMax, "LEFT", -4, 0)
  bind(c.qtyBox, "quantityOverrides", applyQuantity)
  c.qtyHead = UI.Look.Text(c, "head")
  c.qtyHead:SetPoint("BOTTOMLEFT", c.qtyBoxBg, "TOPLEFT", 0, 4)

  -- The item, left of the controls: its icon, its name, and under it how many are in the bags and
  -- what comes after it -- or, when the price is under what it cost, that, in red. Both wrap, and
  -- the dock grows to hold them (fitItem): nothing here ends in "…".
  c.dockIcon = c:CreateTexture(nil, "ARTWORK")
  c.dockIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- trim the stock icon border
  UI.Look.EdgeIcon(c, c.dockIcon)
  UI.Look.PaintIcon(c.dockIcon, nil, DOCK.ICON)
  c.queueLabel = UI.Look.Text(c, "item")
  c.queueLabel:SetJustifyH("LEFT"); c.queueLabel:SetWordWrap(true)
  c.dockSub = UI.Look.Text(c, "words")
  c.dockSub:SetJustifyH("LEFT"); c.dockSub:SetWordWrap(true)

  -- Under the posting row while a group is picked (paintProgress): how far the walk has got, a bar
  -- of it in the tab's gold, and a rule between it and the row.
  c.groupProgress = UI.Look.Text(c, "words")
  c.groupProgress:SetJustifyH("LEFT")
  setColor(c.groupProgress, Theme.color.fgMuted)
  c.groupBar = c:CreateTexture(nil, "ARTWORK")
  c.groupBar:SetColorTexture(GC.Kit.Tokens.color.ink[1], GC.Kit.Tokens.color.ink[2], GC.Kit.Tokens.color.ink[3], 0.08)
  c.groupBar:SetSize(DOCK.BAR_W, 4)
  c.groupBarFill = c:CreateTexture(nil, "OVERLAY")
  local gc = Theme.color.gold
  c.groupBarFill:SetColorTexture(gc[1], gc[2], gc[3], 1)
  c.groupBarFill:SetHeight(4)
  c.groupBarFill:SetPoint("LEFT", c.groupBar, "LEFT", 0, 0)
  c.groupRule = c:CreateTexture(nil, "ARTWORK")
  c.groupRule:SetColorTexture(GC.Kit.Tokens.color.hairline[1], GC.Kit.Tokens.color.hairline[2], GC.Kit.Tokens.color.hairline[3], GC.Kit.Tokens.color.hairline[4])
  c.groupRule:SetHeight(1)
  c.groupProgress:Hide(); c.groupBar:Hide(); c.groupBarFill:Hide(); c.groupRule:Hide()
  PostPanel.Layout()
  if PostPanel.Forever then PostPanel.Forever.Build(c) end
  if PostPanel.Week then PostPanel.Week.Build(c) end
end

-- Re-run on every resize: under DOCK.WIDE the row drops YOU GET and the price moves up against
-- SKIP.
function PostPanel.Layout()
  local c = UI.container
  if not (c and c.priceBoxBg) then return end
  PostPanel.wide = (UI.rowWidth or 0) >= DOCK.WIDE
  c.netNote:ClearAllPoints()
  c.netNote:SetPoint("RIGHT", c.skipButton, "LEFT", -DOCK.GAP, DOCK.BOX_LIFT)
  c.netValue:ClearAllPoints()
  c.netValue:SetPoint("RIGHT", c.netNote, "LEFT", -4, 0)
  c.priceBoxBg:ClearAllPoints()
  c.priceBoxBg:SetPoint("RIGHT", PostPanel.wide and c.netValue or c.skipButton, "LEFT", -DOCK.GAP, PostPanel.wide and 0 or DOCK.BOX_LIFT)
end

local ITEM_WIDGETS = { "dockIcon", "dockSub", "qtyHead", "qtyBoxBg", "qtyMax", "priceHead",
  "priceBoxBg", "netHead", "netValue", "netNote", "skipButton" }

local function hideItem(c)
  for _, name in ipairs(ITEM_WIDGETS) do c[name]:Hide() end
  if c.dockIcon.edge then c.dockIcon.edge:Hide() end
  if PostPanel.Forever then PostPanel.Forever.Hide(c) end
  if PostPanel.Week then PostPanel.Week.Hide(c) end
end

-- The icon the row shows for the item.
local function iconOf(itemID)
  if not (itemID and C_Item and C_Item.GetItemIconByID) then return nil end
  local ok, texture = pcall(C_Item.GetItemIconByID, itemID)
  return ok and texture or nil
end

-- A box's text, unless the player is typing into it for this same item.
local function stamp(box, key, text)
  if box.HasFocus and box:HasFocus() then
    if box.editingKey == key then return end
    letGo(box)
  end
  box:SetText(text)
end

-- Off the posting deck the row is the cancel queue's, and the status line is its own again
-- (UI.Dock.LayoutLedger places it).
function PostPanel.Hide()
  local c = UI.container
  if not (c and c.dockIcon) then return end
  hideItem(c)
  letGo(c.priceBox); letGo(c.qtyBox)
  c.queueLabel:Hide()
  c.dockStatus:Show()
  c.groupProgress:Hide(); c.groupBar:Hide(); c.groupBarFill:Hide(); c.groupRule:Hide()
  PostPanel.position, PostPanel.key = nil, nil
  UI.Dock.SetHeight(DOCK.H)
end

--- Paints the posting row for `row`, the dock's item (UI.Dock.Current), with `nextRow` the one
-- after it; `hint` is what to say when there is no item. Also lights the item's row: its edge in gold
-- says this is what POST posts (UI.Look.Ground).
function PostPanel.Paint(row, nextRow, hint)
  local c = UI.container
  if not (c and c.dockIcon) then return end
  for _, r in ipairs(UI.rows or {}) do
    if r.kind == "position" and r.cardRing and not r.inPanel then
      UI.Look.Ground(r, r == row, UI.expanded[r.position.positionKey or false])
    end
  end
  local p = row and row.position or nil
  PostPanel.position, PostPanel.key = p, p and overrideKey(p) or nil
  paintProgress(c)
  if not p then
    hideItem(c)
    letGo(c.priceBox); letGo(c.qtyBox)
    c.queueLabel:SetText(hint or "")
    setColor(c.queueLabel, Theme.color.fgDim)
    c.queueLabel:Show()
    placeNews(c, false)
    fitItem(c)
    return
  end
  local key = PostPanel.key

  local icon = iconOf(p.itemID)
  if icon then c.dockIcon:SetTexture(icon); c.dockIcon:Show() else c.dockIcon:Hide() end
  UI.Look.PaintIcon(c.dockIcon, p.itemID, DOCK.ICON)
  local name = p.itemName or GC.L["Item"]
  c.queueLabel:SetText(Theme.WithQuality and Theme.WithQuality(name, p.itemID) or name)
  setColor(c.queueLabel, Theme.color.fg)
  c.queueLabel:Show()

  local unit, chosen = effectivePostUnit(p)
  local risk = GC.SellPositions.PriceRisk(p, unit)
  -- The walk and a row click both bring an item the queue held back to the dock (a vendor pays
  -- more, it would sell at a loss): POST will list it, so the dock says why the queue would not.
  local heldBack, heldReason, heldAlso = UI.Dock.HeldBackText(p.positionKey)
  -- Under what it cost, under GoldCap's floor or held back is what the line says first, in red;
  -- otherwise what is in the bags and what POST goes to after this.
  local loss = UI.fmt.lossNote(risk, unit)
  -- How many POST lists, and in WoW: Forever the deposit that puts up (2026-11-06): on cheap
  -- stock it is a large share of the sale (99c on seven Stringy Wolf Meat posted at 35c, the
  -- owner's save), and nothing on the tab named it. Retail's line is left as it was.
  local qty, most, typed, why = postQuantity(p)
  local deposit = GC.Sell.OnForever() and GC.SellBags
    and not (PostPanel.Forever and PostPanel.Forever.NamesDeposit(p, qty)) and GC.SellBags.Deposit(p, qty) or nil
  local depositNote = deposit and (GC.L["deposit %s"]):format(formatCell(deposit)) or nil
  local warning = loss or risk.belowFloor and (GC.L["under GoldCap's own floor of %s"]):format(formatCell(risk.floor))
    or heldBack and (depositNote and heldBack .. " · " .. depositNote or heldBack) or nil
  -- What the mouse wheel passes over (Dock.WheelPost, UI/Sell/Keys.lua): all of these but the
  -- reasons that lose nobody money (Dock.WHEEL_POSTS), unless one that does stands behind it.
  local posts = UI.Dock.WHEEL_POSTS
  if heldAlso and not posts[heldAlso] and not loss and not risk.belowFloor then
    PostPanel.warning = UI.fmt.skipText({ reason = heldAlso, positionKey = p.positionKey })
  else
    PostPanel.warning = (loss or risk.belowFloor or not posts[heldReason]) and warning or nil
  end
  if warning then
    c.dockSub:SetText(warning)
    setColor(c.dockSub, Theme.color.red)
  else
    local line = (GC.L["×%d in bags"]):format(p.bagQty or 0)
    -- WoW: Forever: the auction house answered that nobody has one up, so POST lists at YOUR PRICE,
    -- GoldCap's or the player's, with nobody's lot to go under (GC.Sell._QueueOpts' nobodyElse).
    if GC.Sell.OnForever() and GC.SellWalk.RestedEmptyPostable(p.quoteKey or p.itemID, time()) then
      line = line .. " · " .. GC.L["nothing listed: posts at your price"]
    end
    if depositNote then line = line .. " · " .. depositNote end
    local nextItem = nextRow and nextRow.position and nextRow.position.itemName
    if nextItem then line = line .. " · " .. (GC.L["then %s"]):format(nextItem) end
    c.dockSub:SetText(line)
    setColor(c.dockSub, UI.Look.Quiet())
  end
  placeNews(c, true)

  -- How many, only when there is more than one to choose from.
  -- A one-stack item held "enough" needs them too (MAX is the only way to post a second copy),
  -- and keeps them once MAX is pressed.
  if most > 1 or (GC.Sell.OnForever() and (why == "enough" or why == "all")) then
    stamp(c.qtyBox, key, tostring(qty))
    c.qtyHead:SetText(GC.L["HOW MANY"])
    setColor(c.qtyHead, typed and Theme.color.gold or Theme.color.fgDim)
    local gc, ringEdge = Theme.color.gold, GC.Kit.Tokens.color.windowBorder
    if typed then c.qtyBoxBg.ring:SetVertexColor(gc[1], gc[2], gc[3], 0.7)
    else c.qtyBoxBg.ring:SetVertexColor(ringEdge[1], ringEdge[2], ringEdge[3], ringEdge[4]) end
    c.qtyMax:SetLabel(GC.L["MAX"])
    -- Lit while it is all of it: a switch with a position. SetVariant before Show, as the kit asks.
    local lit = not typed
    if GC.Sell.OnForever() then lit = qty >= most end -- not "no entry": the pace may post fewer
    if c.qtyMax.SetVariant then c.qtyMax:SetVariant(lit and "active" or "ghost") end
    c.qtyHead:Show(); c.qtyBoxBg:Show(); c.qtyMax:Show()
  else
    letGo(c.qtyBox)
    c.qtyHead:Hide(); c.qtyBoxBg:Hide(); c.qtyMax:Hide()
  end

  -- The price: full gold once it is the seller's own, red under cost or the floor, a dim gold while it is
  -- GoldCap's -- the ring says whose it is before a word is read. Amber while SELL lowered it by itself
  -- (WoW: Forever), with the reason in the lines beside it.
  stamp(c.priceBox, key, unit and priceText(unit) or "")
  c.priceHead:SetText(GC.L["YOUR PRICE"])
  setColor(c.priceHead, chosen and Theme.color.gold or Theme.color.fgDim)
  local ring = (risk.belowCost or risk.belowFloor) and Theme.color.red or chosen and Theme.color.gold
    or GC.SellUtil.loweredPrice(p) and Theme.color.lowered or nil
  local edge = ring or Theme.color.gold
  c.priceBoxBg.ring:SetVertexColor(edge[1], edge[2], edge[3], ring and 0.9 or 0.5)
  c.priceHead:Show(); c.priceBoxBg:Show()

  if PostPanel.wide then
    local net = unit and GC.SellPositions.Net(qty, unit) or nil
    c.netHead:SetText(GC.L["YOU GET"])
    c.netValue:SetText(net and UI.Look.Tight(formatCell(net)) or "")
    setColor(c.netValue, Theme.color.fg)
    local margin, tone = UI.fmt.margin(unit, risk.paidUnit)
    c.netNote:SetText(margin or "")
    if margin then setColor(c.netNote, tone) end
    c.netHead:Show(); c.netValue:Show(); c.netNote:Show()
  else
    c.netHead:Hide(); c.netValue:Hide(); c.netNote:Hide()
  end
  -- Nothing to pass over while its post is on the wire: the answer decides where the dock goes.
  local out = S.postingRow
  local sending = out and out.position and out.position.positionKey == p.positionKey
    and (out.postStage == "posting" or out.postStage == "confirming")
  c.skipButton:Show()
  if sending then c.skipButton:Disable() else c.skipButton:Enable() end
  if PostPanel.Forever then PostPanel.Forever.Paint(c, p, key, qty, most, why) end
  if PostPanel.Week then PostPanel.Week.Paint(c, p, unit) end
  fitItem(c)
end
