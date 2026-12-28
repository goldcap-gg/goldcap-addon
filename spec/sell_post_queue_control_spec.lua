local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- End to end through the real modules: bags -> positions -> GC.PostQueue.Build -> the rows ->
-- the dock (UI/Sell/PostPanel.lua) -> onPostClick. This is the seam that proves the queue, the
-- rows and the dock's POST are wired to each other, not just that each one works alone. The dock
-- names the item POST posts (owner, 2026-10-10): the one a row click put there, or the first item
-- of the queue in the list's own order.
describe("Sell tab, the posting queue control", function()
  local GC, root, render, container

  local function region(kind, parent)
    local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = v end
    function v:SetPoint(point, relative, relativePoint, x, y)
      self.points[#self.points + 1] = { point = point, relative = relative, relativePoint = relativePoint, x = x, y = y }
    end
    function v:ClearAllPoints() self.points = {} end
    function v:SetSize() end function v:SetWidth() end function v:SetHeight() end
    function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
    function v:SetLabel(t) self.label = t end
    function v:SetVariant(name) self.variant = name end
    function v:SetScript(n, f) self.scripts[n] = f end
    function v:HookScript(n, f) self.scripts[n] = f end
    function v:Show() self.shown = true end function v:Hide() self.shown = false end
    function v:IsShown() return self.shown end
    function v:Enable() self.enabled = true end function v:Disable() self.enabled = false end
    function v:IsEnabled() return self.enabled ~= false end
    -- Not laid out in a fake: the client answers nil until a frame has been placed on screen.
    function v:GetTop() return nil end function v:GetBottom() return nil end
    -- An EditBox's focus, as the dock's boxes read it.
    function v:ClearFocus() self.focused = false end function v:HasFocus() return self.focused == true end
    function v:SetJustifyH() end function v:SetWordWrap() end function v:SetTextColor(...) self.color = { ... } end
    function v:SetMaxLines(n) self.maxLines = n end
    function v:SetSpacing() end
    function v:SetAutoFocus() end function v:SetScrollChild() end
    function v:CreateTexture() return region("Texture", self) end
    function v:SetAllPoints(target) self.allPoints = target or true end function v:SetColorTexture() end
    function v:EnableMouseWheel(on) self.wheel = on end
    function v:SetTexture() end function v:SetTexCoord() end
    function v:SetTextureSliceMargins() end
    function v:SetVertexColor(r, g, b, a) self.vertexColor = { r, g, b, a } end
    function v:SetFrameStrata() end function v:SetFrameLevel() end
    function v:GetFrameLevel() return 0 end function v:EnableMouse() end
    return v
  end

  -- Two commodities in the bags:
  --   23427 Eternium Ore, x246 -- priced, the queue's only postable entry.
  --   99001 Widget, x5 -- in the bags but never quoted, so PostQueue.Build holds it back with
  --   reason "no_fresh_price". This is what exercises the held-back surface.
  local BAGS = {
    [0] = {
      { itemID = 23427, stackCount = 200, itemName = "Eternium Ore" },
      { itemID = 23427, stackCount = 46, itemName = "Eternium Ore" },
      { itemID = 99001, stackCount = 5, itemName = "Widget" },
    },
  }

  local ITEM_NAMES = { [23427] = "Eternium Ore", [99001] = "Widget" }

  before_each(function()
    _G.time = function() return 1000 end
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    _G.GetCoinTextureString = function(n) return tostring(n) end
    _G.C_Container = {
      GetContainerNumSlots = function(bag) return #(BAGS[bag] or {}) end,
      GetContainerItemInfo = function(bag, slot) return (BAGS[bag] or {})[slot] end,
      GetContainerItemLink = function() return nil end,
    }
    _G.C_AuctionHouse = {
      MakeItemKey = function(itemID) return { itemID = itemID } end,
      GetItemKeyInfo = function() return { isCommodity = true } end,
      PostCommodity = function() return false end,
    }
    _G.C_Item = { GetItemNameByID = function(id) return ITEM_NAMES[id] end }
    _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }

    GC = {
      Sell = {},
      Theme = {
        color = { fg = { 1, 1, 1 }, fgDim = { .5, .5, .5 }, fgMuted = { .72, .71, .69 }, red = { 1, 0, 0 }, green = { 0, 1, 0 },
          zebra = { 1, 1, 1, 0.04 }, hover = { 1, 1, 1, 0.08 }, border = { 1, 1, 1, 0.06 },
          gold = { 1, 1, 0 }, panel = { 0, 0, 0 }, panelHi = { 0.102, 0.114, 0.141 } },
        pad = { xs = 4, s = 8, m = 12, l = 16 },
        MEDIA = "",
        Label = function(p) return region("FontString", p) end,
        Num = function(p) return region("FontString", p) end,
        Button = function(p) return region("Button", p) end,
        Card = function(p) local card = region("Frame", p); function card:SetTint() end return card end,
        Plate = function() return nil end, -- no skin plates in this fake
        SlicedTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        ShapeTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
      },
      Ledger = { Context = function() return { char = "Owner-Dentarg", region = "eu" } end,
        GetEntries = function() return {} end },
      Data = { GetItemValue = function() return { sold = 7447 } end },
    }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadModule("Core/BagStock.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    helper.loadModule("Core/PostQueue.lua", GC)
    helper.loadModule("UI/SellViewModel.lua", GC)
    helper.loadSell(GC)
    GC.Acquisitions.Init({})

    root = region("Frame")
    root.HookScript = function(_, n, f) root.scripts[n] = f end
    root.status = region("FontString", root)
    GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8,
      rowWidth = 1100, rowHeight = 24 })
    render = GC.SellUI.List.RenderRows
    container = GC.SellUI.container
    container:Show()
  end)

  after_each(function()
    _G.time, _G.CreateFrame, _G.GetCoinTextureString = os.time, nil, nil
    _G.C_Container, _G.C_AuctionHouse, _G.C_Item, _G.ItemLocation = nil, nil, nil, nil
    _G.GetBuildInfo = nil
  end)

  local function compose()
    GC.SellCompose.Positions()
  end

  local function quotes()
    return GC.SellState.quotes
  end

  -- Composed and drawn, as GC.Sell.Refresh does it: the dock reads the rows it walks.
  local function ready()
    compose()
    render()
  end

  -- Owner, 2026-11-06: on DEALS the shared line read "Auction House did not answer. Press Refresh",
  -- Sell's pricing watchdog speaking over a board with no such button.
  it("keeps what Sell says off the window's shared line while another tab is up, and in its dock", function()
    root.status:SetText("deals 3 · items 1")
    container:Hide()
    GC.SellView.status("The auction house did not answer. GoldCap asks again on its own.")
    assert.equal("deals 3 · items 1", root.status.text)
    assert.equal("The auction house did not answer. GoldCap asks again on its own.", GC.Sell._lastStatus)
    container:Show()
    GC.SellView.status("Post confirmation expired")
    assert.equal("Post confirmation expired", root.status.text)
  end)

  it("names the item POST posts, with what is in the bags", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local button = container.queueButton
    assert.equal("POST", button.label)
    assert.is_true(button.enabled)
    assert.equal("Eternium Ore", container.queueLabel.text)
    -- Widget, held back for want of a price, is next: the walk stops at it too.
    assert.equal("×246 in bags · then Widget", container.dockSub.text)
    assert.is_true(container.skipButton.shown)
  end)

  -- The owner, 2026-10-10: the gold spine beside the dock's item stood out of its card. The row's own
  -- edge is gold instead, and of the others every second one stands on a stripe, as on DEALS.
  it("lights the dock's item by its row's edge, not a bar beside it", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local lit, plain = 0, 0
    local stripe = GC.Theme.color.zebra
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" then
        assert.is_false(row.spine.shown)
        if row.position.positionKey == "commodity:23427" then
          assert.is_true(row.cardRing.shown)
          assert.same({ 1, 1, 0, 0.55 }, row.cardRing.vertexColor)
          lit = lit + 1
        else
          assert.is_false(row.cardRing.shown)
          assert.equal(row.striped, row.zebra.shown)
          if row.striped then assert.same({ stripe[1], stripe[2], stripe[3], stripe[4] or 0.035 }, row.zebra.vertexColor) end
          plain = plain + 1
        end
      end
    end
    assert.equal(1, lit)
    assert.is_true(plain > 0)
  end)

  it("stripes every other item, starting again in each section", function()
    local function item() return { kind = "position" } end
    local entries = { item(), item(), item(), { kind = "section" }, item(), item(), { kind = "soldOut" } }
    GC.SellUI.Look.Stripe(entries)
    local striped = {}
    for i, entry in ipairs(entries) do striped[i] = entry.striped == true end
    assert.same({ true, false, true, false, true, false, true }, striped)
  end)

  -- The owner, 2026-10-10: a tier for the item over the controls was crooked and took the list's
  -- room. One row: the item left of the controls, its words stopping short of them, and the row
  -- growing only when the name wraps past it.
  it("keeps the item left of the controls in one row, which grows when its name wraps", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local DOCK = GC.SellUI.DOCK
    local label = container.queueLabel
    assert.equal(container, label.points[2].relative)
    assert.equal("TOPRIGHT", label.points[2].point)
    -- POST, SKIP, the price, MAX and how many, right to left, then the gap.
    local right = DOCK.PAD + DOCK.POST_W + DOCK.BUTTON_GAP + DOCK.SKIP_W + DOCK.GAP + DOCK.PRICE_W
      + 14 + DOCK.MAX_W + 4 + DOCK.QTY_W + DOCK.GAP
    if container.netValue.shown then right = right + DOCK.GAP + 4 + DOCK.NET_W end -- and the margin beside it
    assert.equal(-right, label.points[2].x)
    assert.equal(DOCK.H, GC.SellUI.Dock.Height())
    label.GetStringHeight = function() return 30 end -- two lines of name
    container.dockSub.GetStringHeight = function() return 12 end
    render()
    local height = 30 + 2 + 12 + 2 * DOCK.PAD_Y
    assert.equal(height, GC.SellUI.Dock.Height())
    assert.equal(math.floor(height / 2 + 22), label.points[1].y) -- the words centred on the row
    assert.equal(height + 8, container.scroll.points[2].y) -- the list stops at the dock's top edge
    assert.equal(height + 8, container.inspector.points[2].y)
  end)

  -- A refused press is answered beside the button, in the stock line's place, for a few seconds.
  it("says what a refused press is told under the item, then gives the stock line back", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local timers = {}
    local saved = _G.C_Timer
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    local box = container.priceBox
    box.scripts.OnEditFocusGained(box)
    box:SetText("abc")
    box.scripts.OnTextChanged(box, true)
    box.scripts.OnEnterPressed(box)
    assert.equal("Type a price in gold, or clear the box to use GoldCap's", container.dockStatus.text)
    assert.is_true(container.dockStatus.shown)
    assert.is_false(container.dockSub.shown)
    timers[#timers]()
    assert.is_false(container.dockStatus.shown)
    assert.is_true(container.dockSub.shown)
    _G.C_Timer = saved
  end)

  -- The owner, 2026-10-10: two items marked, both held back below what they cost; SKIP on the
  -- first left the dock saying "Nothing queued to post" with the second still on the list.
  it("walks to the items the queue held back, says why in red, and SKIP goes from one to the next", function()
    ready() -- no quote at all: BOTH bag items are held back, nothing enters the queue
    local button = container.queueButton
    assert.equal(0, #GC.SellState.queueEntries)
    local first = container.queueLabel.text
    assert.is_true(first == "Eternium Ore" or first == "Widget")
    assert.equal("needs a fresh price. Press REFRESH", container.dockSub.text)
    assert.same({ 1, 0, 0, 1 }, container.dockSub.color)
    -- POST asks for the price, as the row's Post does.
    assert.is_true(button.enabled)
    container.skipButton.scripts.OnClick(container.skipButton)
    local second = container.queueLabel.text
    assert.is_true(second == "Eternium Ore" or second == "Widget")
    assert.is_not.equal(first, second)
    assert.equal("needs a fresh price. Press REFRESH", container.dockSub.text)
    container.skipButton.scripts.OnClick(container.skipButton)
    assert.is_false(button.enabled)
    assert.equal("POST", button.label)
    assert.equal("Nothing queued to post", container.queueLabel.text)
    assert.is_false(container.skipButton.shown)
    assert.is_false(container.priceBoxBg.shown)
    -- Passed over, they are not held back any more: the rows say "skipped".
    assert.equal(0, #GC.SellState.queueSkipped)
    assert.equal(0, #GC.SellUI.Look.Held())
    assert.is_false(container.heldButton.shown)
  end)

  -- Not one whose last post may still go up: that one waits for its answer.
  it("does not walk to an item waiting for its last post's answer", function()
    ready()
    GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore",
      reason = "awaiting_answer" } }
    GC.SellUI.Dock.PaintQueueButton()
    assert.equal("Nothing queued to post", container.queueLabel.text)
  end)

  -- The owner, 2026-10-10: the skipped item's row stayed lit, its panel open, under a dock that
  -- had moved on. The panel goes on with the dock now (2026-10-11).
  it("takes the skipped item's panel on to the next item with the dock", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local ore
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then ore = row end
    end
    ore.scripts.OnClick(ore)
    assert.is_true(GC.SellUI.expanded["commodity:23427"])
    container.skipButton.scripts.OnClick(container.skipButton)
    assert.is_nil(GC.SellUI.expanded["commodity:23427"])
    assert.is_true(GC.SellUI.expanded["commodity:99001"])
    assert.equal("Widget", container.queueLabel.text)
    assert.equal("Widget", container.inspector.name.text)
  end)

  -- A button over the list carries the count, and its hover the reasons (UI/Sell/Toolbar.lua,
  -- Dock.HeldBackLines), as the HELD BACK heading's does.
  it("surfaces the held-back count in plain words, not the raw skip token", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    compose()
    assert.equal(1, #GC.SellState.queueSkipped)
    GC.SellUI.List.RenderRows()
    assert.is_true(container.heldButton.shown)
    assert.equal("1 held back", container.heldButton.label)
    local hint = GC.SellUI.Dock.HeldBackHint()
    assert.matches("Widget", hint, 1, true)
    assert.is_nil(hint:find("no_fresh_price", 1, true))
  end)

  it("posts the dock's item when clicked, through onPostClick's own pin and validation", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local button = container.queueButton
    button.scripts.OnClick(button)
    local pin = GC.SellState.postingPin
    assert.equal("commodity:23427", pin.positionKey)
    assert.equal(pin.row, GC.SellState.postingRow)
    assert.equal("posting", pin.row.postStage)
  end)

  it("reads Confirm on the control and routes the second click to the same row", function()
    _G.C_AuctionHouse.PostCommodity = function() return true end -- needs a second click to confirm
    local confirmCalls = 0
    _G.C_AuctionHouse.ConfirmPostCommodity = function() confirmCalls = confirmCalls + 1 end
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local button = container.queueButton
    button.scripts.OnClick(button)
    assert.equal("CONFIRM", button.label)
    assert.is_true(button.enabled)
    button.scripts.OnClick(button)
    assert.equal(1, confirmCalls)
  end)

  it("disables while its post is genuinely in flight (posting/confirming)", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local button = container.queueButton
    button.scripts.OnClick(button) -- PostCommodity returns false above: lands on postStage "posting"
    assert.is_false(button.enabled)
    assert.equal("POSTING…", button.label)
  end)

  -- The owner's run (2026-10-10): by value, a part-posted water stood in front of the linen
  -- marked beside it. The list's order is the one the player reads, and it settles: a quote that
  -- lands later moves a figure, never a row (GC.SellViewModel.Settle).
  it("names the first item in the list's own order, not the queue's value order", function()
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready() -- Widget is priced first, so it settles above the ore
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    assert.equal("commodity:23427", GC.SellState.queueEntries[1].positionKey) -- worth more
    assert.equal("Widget", container.queueLabel.text)
    assert.equal("×5 in bags · then Eternium Ore", container.dockSub.text)
  end)

  -- A player and the owner, 2026-11-17: the list went by the last quote times everything in the
  -- bags, a figure no row shows. One Post asked to list a single ore fetches less than the five
  -- widgets, so the widgets' row comes first, and the dock, which walks the list, names them.
  it("orders the list by what each row says a click fetches", function()
    GC.SellState.quantityOverrides["commodity:23427"] = 1
    GC.QuoteCache.Set(quotes(), 23427, 1000, 1000)
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready()
    -- By the old key the ore led the list: 246 of it at its quote against five widgets at theirs.
    assert.equal("Widget", container.queueLabel.text)
  end)

  it("puts the item whose row is clicked in the dock, whatever the queue's order", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready()
    local widget
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.itemID == 99001 then widget = row end
    end
    widget.scripts.OnClick(widget)
    assert.equal("Widget", container.queueLabel.text)
    container.queueButton.scripts.OnClick(container.queueButton)
    assert.equal("commodity:99001", GC.SellState.postingPin.positionKey)
  end)

  it("passes the dock's item over with SKIP, for this visit, and names the next", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready()
    local first = container.queueLabel.text
    container.skipButton.scripts.OnClick(container.skipButton)
    assert.is_not.equal(first, container.queueLabel.text)
    local skipped
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.itemName == first then skipped = row end
    end
    assert.matches("skipped", skipped.itemStock.text, 1, true)
    -- Not held back: the footer's count is for what the queue refused.
    assert.equal(0, #GC.SellState.queueSkipped)
    container.skipButton.scripts.OnClick(container.skipButton)
    assert.equal("Nothing queued to post", container.queueLabel.text)
    -- The next visit walks the list again.
    GC.Sell.Reset()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready()
    assert.equal(first, container.queueLabel.text)
  end)

  -- Review, 2026-10-10: a Confirm sends what it was armed with, so a price or a number changed
  -- while it waits has to let it go, or CONFIRM lists at a price no longer on screen.
  describe("a Confirm waiting while the price changes", function()
    local sent, confirms
    before_each(function()
      sent, confirms = {}, {}
      _G.C_AuctionHouse.PostCommodity = function(_, _, _, unit) sent[#sent + 1] = unit; return true end
      _G.C_AuctionHouse.ConfirmPostCommodity = function(_, _, _, unit) confirms[#confirms + 1] = unit end
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.equal("CONFIRM", container.queueButton.label)
    end)

    local function typePrice(text)
      local box = container.priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = text
      box.scripts.OnTextChanged(box, true)
      box.scripts.OnEnterPressed(box)
    end

    it("lets it go when the dock's price is typed over, and posts at the new price", function()
      typePrice("20")
      assert.is_nil(GC.SellState.postingRow)
      assert.equal("POST", container.queueButton.label)
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.equal(200000, sent[2])
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.same({ 200000 }, confirms)
    end)

    -- The box keeps its focus through a click on POST: Escape after it puts back the price the
    -- post was not armed with, and the Confirm goes with it.
    it("lets it go when Escape puts back the price it was armed with", function()
      local box = container.priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = "20"
      box.scripts.OnTextChanged(box, true) -- lets the first Confirm go
      container.queueButton.scripts.OnClick(container.queueButton) -- POST at 20g, asks to confirm
      assert.equal(200000, sent[2])
      assert.equal("CONFIRM", container.queueButton.label)
      box.scripts.OnEscapePressed(box)
      assert.is_nil(GC.SellState.priceOverrides["commodity:23427"])
      assert.is_nil(GC.SellState.postingRow)
      assert.equal("POST", container.queueButton.label)
    end)

    it("refuses the Confirm if the price changed some other way", function()
      GC.SellState.priceOverrides["commodity:23427"] = 200000
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.same({}, confirms)
      assert.equal("Post confirmation expired", root.status.text)
    end)

    -- The queue can move while a Confirm waits (the walk prices, a mark changes): the dock stays
    -- on the item that is waiting, and CONFIRM stays reachable.
    it("keeps the item it is waiting on in the dock however the queue moves", function()
      GC.db = { sellMarks = { ["commodity:23427"] = false } }
      GC.SellCompose.Queue()
      assert.equal(0, #GC.SellState.queueEntries)
      assert.equal("Eternium Ore", container.queueLabel.text)
      assert.equal("CONFIRM", container.queueButton.label)
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.equal(1, #confirms)
    end)
  end)

  -- The keys that choose what the dock posts (2026-11-29, owner: "next sell, previous sell", as the
  -- DEALS keys go through the deals).
  describe("the SELL keys", function()
    local tips
    local function rowOf(itemID)
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and not row.inPanel and row.position.itemID == itemID then return row end
      end
    end
    before_each(function()
      tips = {}
      -- The client's tooltip as the keys read it: whose it is and whether it is up.
      _G.GameTooltip = { GetOwner = function(self) return self.owner end,
        IsShown = function(self) return self.owner ~= nil end, Hide = function(self) self.owner = nil end }
      GC.SellUI.ROW.itemTooltip = function(row)
        tips[#tips + 1] = row.position.itemID
        _G.GameTooltip.owner = row
      end
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
    end)
    after_each(function()
      GC.SellUI.Dock.ClearKeyed()
      _G.GameTooltip = nil
    end)

    it("frames the dock's item on the first press, then moves the dock down and up the list", function()
      assert.equal("Eternium Ore", container.queueLabel.text)
      assert.equal("commodity:23427", root.GoldCapSellNext())
      assert.equal("Eternium Ore", container.queueLabel.text) -- moved nothing
      assert.is_true(rowOf(23427).highlight.shown)
      assert.same({ 23427 }, tips)
      assert.equal("commodity:99001", root.GoldCapSellNext())
      assert.equal("Widget", container.queueLabel.text)
      assert.is_true(rowOf(99001).highlight.shown)
      assert.is_false(rowOf(23427).highlight.shown)
      assert.same({ 23427, 99001 }, tips)
      assert.equal("commodity:99001", root.GoldCapSellNext()) -- the last item stays the last
      assert.equal("commodity:23427", root.GoldCapSellPrev())
      assert.equal("Eternium Ore", container.queueLabel.text)
    end)

    it("posts the item the keys chose, through the post key", function()
      root.GoldCapSellNext()
      root.GoldCapSellNext()
      root.GoldCapPostNext()
      assert.equal("commodity:99001", GC.SellState.postingPin.positionKey)
    end)

    it("does not move the dock off a post on the wire", function()
      root.GoldCapSellNext()
      root.GoldCapPostNext()
      GC.SellState.postingRow.postStage = "posting"
      assert.is_nil(root.GoldCapSellNext())
      assert.equal("Eternium Ore", container.queueLabel.text)
    end)

    it("skips the dock's item and frames the one the dock moves on to", function()
      root.GoldCapSellNext()
      assert.is_true(root.GoldCapSellSkip())
      assert.equal("Widget", container.queueLabel.text)
      assert.is_true(rowOf(99001).highlight.shown)
      assert.equal(99001, tips[#tips])
      container.skipButton:Disable()
      assert.is_nil(root.GoldCapSellSkip())
    end)

    it("does nothing while the Sell tab is not on screen, and the cursor takes the frame back", function()
      container:Hide()
      assert.is_nil(root.GoldCapSellNext())
      assert.is_nil(root.GoldCapSellSkip())
      container:Show()
      root.GoldCapSellNext()
      local ore = rowOf(23427)
      ore.scripts.OnEnter(ore)
      assert.is_false(GC.SellUI.Dock.keyed)
      local n = #tips
      render()
      assert.equal(n, #tips) -- a render draws no tooltip for keys that are not in charge
    end)

    it("keeps the frame and its tooltip while the list slides under a cursor at rest", function()
      local x = 300
      _G.GetCursorPosition = function() return x, 200 end
      root.GoldCapSellNext()
      root.GoldCapSellNext() -- on Widget
      local ore, widget = rowOf(23427), rowOf(99001)
      widget.scripts.OnLeave(widget)
      ore.scripts.OnEnter(ore)
      assert.is_true(GC.SellUI.Dock.keyed)
      assert.is_true(widget.highlight.shown)
      assert.equal(widget, _G.GameTooltip.owner)
      x = 310 -- the player moves the mouse: the next row entered is theirs
      ore.scripts.OnEnter(ore)
      assert.is_false(GC.SellUI.Dock.keyed)
      _G.GetCursorPosition = nil
    end)

    -- A post's late answer repaints the dock off the tab (UI/Sell/Dock.lua's off-tab branches).
    it("lets the keys go when a repaint finds the window or the tab closed", function()
      root.GoldCapSellNext()
      container:Hide()
      GC.SellView.paintQueue()
      assert.is_false(GC.SellUI.Dock.keyed)
      assert.is_nil(_G.GameTooltip.owner)
    end)

    it("leaves a tooltip another frame owns alone on a render", function()
      root.GoldCapSellNext()
      local n = #tips
      _G.GameTooltip.owner = container.queueButton -- the player points at POST
      render()
      assert.equal(n, #tips)
      assert.equal(container.queueButton, _G.GameTooltip.owner)
    end)
  end)

  it("posts nothing from the key while the Sell tab is not on screen", function()
    local posts = 0
    _G.C_AuctionHouse.PostCommodity = function() posts = posts + 1; return false end
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    container:Hide()
    root.GoldCapPostNext()
    assert.equal(0, posts)
    container:Show()
    root.GoldCapPostNext()
    assert.equal(1, posts)
  end)

  -- Discord 2026-12-26: "can you mouse wheel bind posting sells too?" A wheel bound to SELL: post next
  -- never reaches the binding over the window (the dock under it takes the wheel), so the tab takes it
  -- itself, while its WHEEL button is lit (owner, 2026-12-27: as on DEALS).
  describe("the mouse wheel, with the WHEEL button", function()
    local posts, clock

    local function turn()
      local zone = container.wheelZone
      if zone and zone.shown and container.shown then zone.scripts.OnMouseWheel(zone, -1) end
    end

    before_each(function()
      posts, clock = {}, 100
      _G.GetTime = function() return clock end
      _G.C_AuctionHouse.PostCommodity = function(_, _, quantity) posts[#posts + 1] = quantity; return false end
      GC.db = { settings = { sniper = { wheelPost = true } } }
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      GC.SellState.wheelLit = true
    end)

    after_each(function() _G.GetTime = nil end)

    it("has its button only when Settings says so, dark at first, and takes no wheel until it is pressed", function()
      GC.db.settings.sniper.wheelPost, GC.SellState.wheelLit = false, nil
      ready()
      local button = container.wheelButton
      assert.is_false(button.shown)
      assert.is_nil(container.wheelZone)
      GC.db.settings.sniper.wheelPost = true
      GC.SellView.paintQueue()
      assert.is_true(button.shown)
      assert.equal("ghost", button.variant)
      assert.is_nil(container.wheelZone)
      clock = 200
      button.scripts.OnClick(button)
      assert.equal("active", button.variant)
      assert.equal("The wheel posts. Press the button to scroll again", container.dockStatus.text)
      assert.is_true(container.wheelZone.shown)
      assert.is_true(container.wheelZone.wheel)
      assert.equal(container, container.wheelZone.allPoints) -- the whole tab
      -- The press of the button is no notch: the item has to stand first.
      turn()
      assert.same({}, posts)
      button.scripts.OnClick(button)
      assert.equal("ghost", button.variant)
      assert.is_false(container.wheelZone.shown)
      clock = 210
      assert.is_nil(GC.SellUI.Dock.WheelPost())
      -- Taken off in Settings while lit, and put back: dark.
      button.scripts.OnClick(button)
      GC.db.settings.sniper.wheelPost = false
      GC.SellView.paintQueue()
      assert.is_false(button.shown)
      assert.is_false(container.wheelZone.shown)
      GC.db.settings.sniper.wheelPost = true
      GC.SellView.paintQueue()
      assert.equal("ghost", button.variant)
      assert.same({}, posts)
    end)

    it("is dark again once the auction house has closed", function()
      ready()
      assert.is_true(container.wheelZone.shown)
      GC.Sell.Reset()
      assert.is_false(container.wheelZone.shown)
      assert.equal("ghost", container.wheelButton.variant)
      clock = 200
      turn()
      assert.same({}, posts)
    end)

    it("cannot be lit away from the auction house", function()
      GC.Sniper = { IsAHOpen = function() return false end }
      GC.SellState.wheelLit = nil
      ready()
      assert.is_true(container.wheelButton.shown)
      assert.is_false(container.wheelButton.enabled)
      GC.SellUI.Dock.ToggleWheel()
      assert.is_nil(GC.SellState.wheelLit)
      GC.Sniper = nil
    end)

    it("posts the dock's item once it has been shown for half a second", function()
      ready()
      clock = 100.4
      turn()
      assert.same({}, posts)
      clock = 100.5
      turn()
      assert.same({ 246 }, posts)
      -- One flick is many notches: none of them posts again, nor while the post is on its way.
      turn()
      clock = 102
      turn()
      assert.same({ 246 }, posts)
    end)

    it("waits again when the dock shows another item, another price, or comes back on screen", function()
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
      clock = 101
      container.skipButton.scripts.OnClick(container.skipButton)
      assert.equal("Widget", container.queueLabel.text)
      turn()
      assert.same({}, posts)
      clock = 101.5
      GC.SellState.priceOverrides[GC.SellUI.PostPanel.key] = 900
      GC.SellView.paintQueue()
      turn()
      assert.same({}, posts)
      clock = 103
      container.wheelZone.scripts.OnShow(container.wheelZone)
      turn()
      assert.same({}, posts)
      clock = 103.5
      turn()
      assert.same({ 5 }, posts)
    end)

    it("posts nothing while Settings lies over the tab", function()
      local open = true
      GC.SettingsUI = { IsShown = function() return open end }
      ready()
      clock = 110
      turn()
      assert.same({}, posts)
      open = false
      turn()
      assert.same({ 246 }, posts)
    end)

    it("posts nothing while the Set cost dialog is up", function()
      ready()
      container.costDialog:Show()
      clock = 110
      turn()
      assert.same({}, posts)
      container.costDialog:Hide()
      turn()
      assert.same({ 246 }, posts)
    end)

    it("scrolls MY LOTS, where the dock's button cancels, and its button is gone there", function()
      ready()
      GC.SellState.filterMode = "listed"
      GC.SellView.paintQueue()
      assert.is_false(container.wheelZone.shown)
      assert.is_false(container.wheelButton.shown)
      GC.SellState.filterMode = "all"
      GC.SellView.paintQueue()
      assert.is_true(container.wheelZone.shown)
      assert.is_true(container.wheelButton.shown)
      assert.equal("active", container.wheelButton.variant) -- lit as the player left it
      assert.is_true(container.wheelButton.enabled)
    end)

    local function warned()
      GC.ForeverScan = { Enabled = function() return true end }
      GC.ForeverValue = { VendorUnit = function(id) return id == 23427 and 10 ^ 9 or nil end }
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then
          row.scripts.OnClick(row)
          break
        end
      end
      assert.equal("Eternium Ore", container.queueLabel.text)
    end

    it("passes over an item the game asks to confirm, and never confirms it", function()
      local confirms = 0
      _G.C_AuctionHouse.PostCommodity = function(_, _, quantity) posts[#posts + 1] = quantity; return quantity == 246 end
      _G.C_AuctionHouse.ConfirmPostCommodity = function() confirms = confirms + 1 end
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
      clock = 101
      turn()
      assert.equal("CONFIRM", container.queueButton.label)
      clock = 101.2
      turn()
      assert.equal("CONFIRM", container.queueButton.label) -- seen for half a second first
      clock = 102
      assert.equal("pass", GC.SellUI.Dock.WheelPost())
      assert.is_nil(GC.SellState.postingRow)
      assert.equal("Widget", container.queueLabel.text)
      assert.equal("Passed over Eternium Ore: the game asks you to confirm it", container.dockStatus.text)
      clock = 103
      turn()
      assert.same({ 246, 5 }, posts)
      assert.equal(0, confirms)
    end)

    it("passes over an item the dock warns about, says why, and posts the next", function()
      warned()
      clock = 110
      assert.equal("pass", GC.SellUI.Dock.WheelPost())
      assert.same({}, posts)
      assert.equal("Widget", container.queueLabel.text)
      assert.equal("Passed over Eternium Ore: a vendor pays more: sell it there", container.dockStatus.text)
      -- The same flick does nothing to the item that came up.
      turn()
      assert.same({}, posts)
      clock = 110.5
      turn()
      assert.same({ 5 }, posts)
    end)

    it("still lets a click post what it would pass over", function()
      warned()
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.equal(1, #posts)
    end)

    it("passes over an item three presses did not post", function()
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
      local tried = 0
      GC.SellUI.Dock.PostNext = function() tried = tried + 1; GC.SellUI.Dock.Answer("No exact bag stack") end
      for i = 1, 3 do
        clock = 100 + i
        assert.equal("post", GC.SellUI.Dock.WheelPost())
      end
      assert.equal("Eternium Ore", container.queueLabel.text)
      clock = 104
      assert.equal("pass", GC.SellUI.Dock.WheelPost())
      assert.equal(3, tried)
      assert.equal("Widget", container.queueLabel.text)
      assert.equal("Passed over Eternium Ore: No exact bag stack", container.dockStatus.text)
    end)

    -- It shares its row with the two decks and REFRESH: in a narrow window it is its icon alone.
    -- The owner, 2026-12-28: as on DEALS, the wheel is for the item the mouse is pointed at.
    describe("with the cursor on the list", function()
      local at

      local function rowOf(itemID)
        for _, row in ipairs(GC.SellUI.rows) do
          if row:IsShown() and row.kind == "position" and row.position.itemID == itemID then return row end
        end
      end

      local function point(row, x, y)
        at = { x, y }
        for _, other in ipairs(GC.SellUI.rows) do other.IsMouseOver = function(self) return self == row end end
        row.scripts.OnEnter(row)
      end

      local function tick(now)
        clock = now
        container.wheelZone.scripts.OnUpdate(container.wheelZone, 0.05)
      end

      before_each(function()
        at = { 0, 0 }
        _G.GetCursorPosition = function() return at[1], at[2] end
        GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
        ready()
        assert.equal("Eternium Ore", container.queueLabel.text)
      end)

      after_each(function() _G.GetCursorPosition = nil end)

      it("posts the item it rests on, once that has stood half a second", function()
        point(rowOf(99001), 300, 400)
        tick(101)
        assert.equal("Eternium Ore", container.queueLabel.text)
        tick(101.2)
        assert.equal("Widget", container.queueLabel.text)
        clock = 101.4
        turn()
        assert.same({}, posts)
        clock = 101.7
        turn()
        assert.same({ 5 }, posts)
      end)

      it("takes no row it is only swept across, nor any while the wheel scrolls", function()
        point(rowOf(99001), 300, 400)
        for i = 1, 10 do
          at = { 300, 400 - i }
          tick(101 + i / 20)
        end
        assert.equal("Eternium Ore", container.queueLabel.text)
        GC.SellUI.Dock.ToggleWheel()
        tick(103)
        tick(104)
        assert.equal("Eternium Ore", container.queueLabel.text)
      end)

      it("lets the dock go on from an item passed over under it", function()
        point(rowOf(99001), 300, 400)
        tick(101)
        tick(101.2)
        GC.SellUI.PostPanel.Skip()
        assert.equal("Eternium Ore", container.queueLabel.text)
        tick(102)
        tick(103)
        assert.equal("Eternium Ore", container.queueLabel.text)
      end)

      -- A post takes its row away and the list moves up: what slides under a cursor at rest may be an
      -- item the player keeps, and a hand on the wheel moves the mouse a little at every turn.
      it("does not take what slides under it, until the cursor is moved on purpose", function()
        point(rowOf(23427), 300, 400)
        tick(101)
        tick(101.2)
        local widget = rowOf(99001)
        GC.SellUI.Dock.KeyRows = function() return { { position = widget.position } } end
        point(widget, 300, 400)
        tick(102)
        tick(103)
        at = { 310, 396 }
        tick(104)
        tick(105)
        assert.equal("Eternium Ore", container.queueLabel.text)
        at = { 330, 396 }
        tick(106)
        tick(106.2)
        assert.equal("Widget", container.queueLabel.text)
      end)

      it("leaves the item whose price is being typed in the dock", function()
        container.priceBox.focused = true
        point(rowOf(99001), 300, 400)
        tick(101)
        tick(102)
        assert.equal("Eternium Ore", container.queueLabel.text)
        container.priceBox.focused = false
        tick(103)
        assert.equal("Widget", container.queueLabel.text)
      end)
    end)

    it("stands beside REFRESH, as its icon alone where the row has no room for its word", function()
      local UI = GC.SellUI
      local wheel, refresh = container.wheelButton, container.refreshButton
      local decks = container.deckButtons
      for _, button in ipairs({ wheel, refresh, decks.post, decks.listed }) do
        function button:SetWidth(w) self.width = w end
        function button:GetWidth() return self.width end
        function button:FitLabels(labels, least)
          local widest = 0
          for _, label in ipairs(labels) do widest = math.max(widest, 5 * #label) end
          self.width = math.max(least, widest + 24)
        end
      end
      ready()
      -- Measured before these buttons could be.
      UI.Toolbar.words, decks.post.fitted, decks.listed.fitted = nil, nil, nil
      UI.Toolbar.PaintDeckSwitch()
      local function row(width)
        UI.rowWidth = width
        UI.Toolbar.LayoutTop()
        return { refresh.width, wheel.shown and wheel.width, wheel.label }
      end
      local words, own = 88, 24 + 5 * #"WHEEL" -- REFRESH is never narrower than 88
      assert.same({ words, own, "WHEEL" }, row(1100))
      local full = decks.post.width + decks.listed.width + words + own + 6 + GC.Theme.pad.s
      assert.same({ words, own, "WHEEL" }, row(full))
      assert.same({ words, 30, "" }, row(full - 1))
      GC.db.settings.sniper.wheelPost = false
      GC.SellView.paintQueue()
      assert.is_false(row(full - 1)[2])
    end)

    it("frames its item in full gold, and scrolls the list to it once", function()
      local scrolled = {}
      GC.SellUI.Dock.ScrollTo = function(row) scrolled[#scrolled + 1] = row.position.itemID end
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      ready()
      GC.SellView.paintQueue()
      assert.same({ 23427 }, scrolled)
      local function ring()
        for _, row in ipairs(GC.SellUI.rows) do
          if row:IsShown() and row.position and row.position.itemID == scrolled[#scrolled] then return row.cardRing.vertexColor[4] end
        end
      end
      assert.equal(1, ring())
      container.skipButton.scripts.OnClick(container.skipButton)
      assert.same({ 23427, 99001 }, scrolled)
      GC.SellUI.Dock.ToggleWheel()
      GC.SellView.paintQueue()
      assert.equal(0.55, ring())
      assert.same({ 23427, 99001 }, scrolled)
    end)

    -- Owner, 2026-12-27: marked gloves at +505% that keep coming back, and the wheel stood still on them.
    it("posts a marked item that only sells slowly or earns little, but not one that would lose money", function()
      GC.ForeverDeals = { MinimumProfit = function() return 100 end } -- what low_profit's words name
      ready()
      for _, reason in ipairs({ "keeps_returning", "low_profit", "enough_listed" }) do
        GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore", reason = reason } }
        GC.SellView.paintQueue()
        assert.is_nil(GC.SellUI.PostPanel.warning, reason)
      end
      for _, reason in ipairs({ "below_breakeven", "below_vendor", "below_deposit", "below_rule_floor" }) do
        GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore", reason = reason } }
        GC.SellView.paintQueue()
        assert.is_truthy(GC.SellUI.PostPanel.warning, reason)
      end
      -- One that keeps coming back and loses money besides says only the first, and is passed over too.
      GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore",
        reason = "keeps_returning", also = "below_deposit" } }
      GC.SellView.paintQueue()
      assert.equal("The deposit outweighs the gain and is lost if unsold", GC.SellUI.PostPanel.warning)
      GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore", reason = "keeps_returning" } }
      GC.SellView.paintQueue()
      clock = 120
      turn()
      assert.same({ 246 }, posts)
    end)

    it("asks for a price that is missing, as a click does, and waits quietly while it is out", function()
      local asked, pricing = 0, false
      GC.SellWalk.RefreshFor = function() asked = asked + 1 end
      GC.SellWalk.Pricing = function() return pricing end
      GC.SellState.quotes[23427] = nil
      ready()
      assert.equal("needs a fresh price. Press REFRESH", container.dockSub.text)
      clock = 110
      turn()
      assert.equal(1, asked)
      pricing = true
      clock = 120
      turn()
      assert.equal(1, asked)
      assert.same({}, posts)
    end)
  end)

  it("takes SKIP away while the dock's post is on the wire", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    assert.is_true(container.skipButton.enabled)
    container.queueButton.scripts.OnClick(container.queueButton) -- lands on postStage "posting"
    assert.is_false(container.skipButton.enabled)
  end)

  -- Opening an item to read its book must not take POST over for good (review): shut again, the
  -- dock goes back to the list.
  it("gives the dock back to the list when the clicked item's panel is shut", function()
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
    ready()
    assert.equal("Eternium Ore", container.queueLabel.text)
    local function widget()
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.itemID == 99001 then return row end
      end
    end
    widget().scripts.OnClick(widget())
    assert.equal("Widget", container.queueLabel.text)
    widget().scripts.OnClick(widget())
    assert.equal("Eternium Ore", container.queueLabel.text)
  end)

  it("says in red why the queue held back an item a click put in the dock", function()
    GC.ForeverScan = { Enabled = function() return true end }
    GC.ForeverValue = { VendorUnit = function(id) return id == 23427 and 10 ^ 9 or nil end }
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local ore
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then ore = row end
    end
    ore.scripts.OnClick(ore)
    assert.equal("Eternium Ore", container.queueLabel.text)
    assert.equal("a vendor pays more: sell it there", container.dockSub.text)
    assert.same({ 1, 0, 0, 1 }, container.dockSub.color)
  end)

  -- The owner, 2026-10-10: keep the row's own Post, "it is handy". The same click as the dock's.
  it("keeps a Post on a row with stock, which posts that row", function()
    local posted = 0
    _G.C_AuctionHouse.PostCommodity = function() posted = posted + 1; return false end
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    ready()
    local ore
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and (row.position.bagQty or 0) > 0 then
        assert.is_true(row.action.shown)
        assert.equal("Post", row.action.label)
        assert.equal("Post", row.action.helpKey)
      end
      if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then ore = row end
    end
    ore.action.scripts.OnClick(ore.action)
    assert.equal(1, posted)
    assert.equal(ore, GC.SellState.postingRow)
  end)

  it("holds Eternium Ore back in WoW: Forever when a vendor pays more for it", function()
    GC.ForeverScan = { Enabled = function() return true end }
    GC.ForeverValue = { VendorUnit = function(id) return id == 23427 and 10 ^ 9 or nil end }
    GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
    compose()
    local entries = GC.SellState.queueEntries
    local skipped = GC.SellState.queueSkipped
    for _, entry in ipairs(entries) do
      assert.is_not.equal("commodity:23427", entry.positionKey)
    end
    local sawEternium = false
    for _, skip in ipairs(skipped) do
      if skip.positionKey == "commodity:23427" then sawEternium = true end
    end
    assert.is_true(sawEternium)
    render()
    -- The dock stops at it all the same, and says why in red.
    assert.same({ 1, 0, 0, 1 }, container.dockSub.color)
    assert.matches("a vendor pays more: sell it there", GC.SellUI.Dock.HeldBackHint(), 1, true)
  end)

  -- Retail reads the vendor's price from the client itself (C_Item.GetItemInfo's 11th answer), and
  -- holds an item back on it exactly as WoW: Forever does, and on nothing else of Forever's.
  describe("in retail WoW, against what a vendor pays", function()
    local function vendorPays(prices)
      _G.C_Item.GetItemInfo = function(id)
        return ITEM_NAMES[id], nil, 1, nil, nil, nil, nil, 1000, "", nil, prices[id]
      end
    end

    local function reasonOf(positionKey)
      for _, skip in ipairs(GC.SellState.queueSkipped) do
        if skip.positionKey == positionKey then return skip.reason end
      end
    end

    local function queued(positionKey)
      for _, entry in ipairs(GC.SellState.queueEntries) do
        if entry.positionKey == positionKey then return true end
      end
      return false
    end

    it("holds Eternium Ore back when a vendor pays as much as the post brings after the cut", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      local unit = GC.SellState.queueEntries[1].unitPrice
      vendorPays({ [23427] = math.floor(unit * 0.95) })
      ready()
      assert.is_false(queued("commodity:23427"))
      assert.equal("below_vendor", reasonOf("commodity:23427"))
      assert.matches("a vendor pays more: sell it there", GC.SellUI.Dock.HeldBackHint(), 1, true)
    end)

    it("still queues an item a vendor pays less for, or that the client has not loaded", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      local unit = GC.SellState.queueEntries[1].unitPrice
      vendorPays({ [23427] = math.floor(unit * 0.95) - 1 })
      compose()
      assert.is_true(queued("commodity:23427"))
      vendorPays({})
      compose()
      assert.is_true(queued("commodity:23427"))
    end)

    -- As on WoW: Forever, the dock still stops at it and says in red why GoldCap would not list it.
    it("says in the dock, in red, that a vendor pays more", function()
      vendorPays({ [23427] = 10 ^ 9 })
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.equal("below_vendor", reasonOf("commodity:23427"))
      assert.equal("Eternium Ore", container.queueLabel.text)
      assert.equal("a vendor pays more: sell it there", container.dockSub.text)
      assert.same({ 1, 0, 0, 1 }, container.dockSub.color)
      -- ...and its row says so too.
      local ore
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then ore = row end
      end
      assert.is_truthy(ore.itemStock.text:find("vendor pays more", 1, true))
    end)

    it("turns on none of WoW: Forever's other holds", function()
      local opts = GC.Sell._QueueOpts()
      assert.is_function(opts.vendorUnit)
      assert.is_nil(opts.depositFor)
      assert.is_nil(opts.durationFor)
      assert.is_nil(opts.unitFor)
      assert.is_nil(opts.minimumProfit)
      assert.is_nil(opts.returnHold)
    end)
  end)

  -- WoW: Forever (2026-11-06): the deposit a post puts up, which the client quotes for the item,
  -- the duration and the quantity, and which nothing on the tab named (99c on seven Stringy Wolf
  -- Meat at 35c on the owner's save).
  describe("the deposit a post puts up", function()
    local asked
    before_each(function()
      asked = {}
      GC.db = { settings = { sniper = { postDuration = 3 } } }
    end)

    local function depositOf(amount)
      _G.C_AuctionHouse.CalculateCommodityDeposit = function(itemID, duration, quantity)
        asked[#asked + 1] = { itemID, duration, quantity }
        return itemID == 23427 and amount or nil
      end
    end

    local function oreRow()
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.itemID == 23427 then return row end
      end
    end

    it("is named in the dock in WoW: Forever, for what POST lists", function()
      GC.ForeverScan = { Enabled = function() return true end }
      depositOf(5000)
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.equal("×246 in bags · deposit " .. GC.Util.Money(5000) .. " · then Widget", container.dockSub.text)
      assert.same({ 23427, 3, 246 }, asked[#asked])
    end)

    it("holds a post back that it is not worth, and the dock and its row say so", function()
      GC.ForeverScan = { Enabled = function() return true end }
      depositOf(10 ^ 9)
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      local held
      for _, skip in ipairs(GC.SellState.queueSkipped) do
        if skip.positionKey == "commodity:23427" then held = skip.reason end
      end
      assert.equal("below_deposit", held)
      render()
      local ore = oreRow()
      assert.is_truthy(ore.itemStock.text:find("deposit outweighs the gain", 1, true), ore.itemStock.text)
      ore.scripts.OnClick(ore)
      assert.equal("The deposit outweighs the gain and is lost if unsold · deposit " .. GC.Util.Money(10 ^ 9), container.dockSub.text)
      assert.same({ 1, 0, 0, 1 }, container.dockSub.color)
    end)

    it("is neither named nor weighed on retail", function()
      depositOf(10 ^ 9)
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.equal("×246 in bags · then Widget", container.dockSub.text)
      for _, skip in ipairs(GC.SellState.queueSkipped) do
        assert.is_not.equal("commodity:23427", skip.positionKey)
      end
      assert.same({}, asked)
    end)
  end)

  -- The tests above run with no GC.Game at all, which is retail: one press posts, exactly as
  -- addon-v0.15.3 did (retail drift audit F1). These pin the retail passport explicitly, and the
  -- WoW: Forever split -- where the press that has to render first renders only, and the next
  -- press posts (final review C1).
  -- The selling list (owner, 2026-10-09): POST and the post-next key list only what the player
  -- marked; a row's mark is the choice, kept in the saved data; TO POST reads in two sections.
  describe("the selling list", function()
    before_each(function() GC.db = { sellMarks = {} } end)

    local function rowOf(positionKey)
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown and row.kind == "position" and row.position.positionKey == positionKey then return row end
      end
    end

    -- What the list draws, top to bottom: a heading's words, or a position's key.
    local function drawn()
      -- The first section is named in the headings' row, over the names.
      local out = { container.header.fold and container.header.fold.title }
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown and row.kind == "section" then
          local aside = row.sectionHint.shown and row.sectionHint.text or ""
          out[#out + 1] = row.sectionLabel.text .. (aside ~= "" and "  " .. aside or "")
        elseif row.shown and row.kind == "position" then out[#out + 1] = row.position.positionKey end
      end
      return out
    end

    it("posts nothing the player has not marked, and says how to mark it", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.is_false(container.queueButton.enabled)
      assert.equal("Mark what to sell with the circle", container.queueLabel.text)
    end)

    it("puts an item on the list from its row's mark, keeps the choice, and takes it off again", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      local row = rowOf("commodity:23427")
      assert.is_true(row.mark.shown)
      assert.is_false(row.mark.coin.shown)

      row.mark.scripts.OnClick(row.mark)
      assert.is_true(GC.db.sellMarks["commodity:23427"])
      assert.is_true(container.queueButton.enabled)
      assert.equal("Eternium Ore", container.queueLabel.text)
      assert.is_true(rowOf("commodity:23427").mark.coin.shown)

      row = rowOf("commodity:23427")
      row.mark.scripts.OnClick(row.mark)
      assert.is_false(GC.db.sellMarks["commodity:23427"])
      assert.is_false(container.queueButton.enabled)
    end)

    -- YOU GET is what POST lists, so a mark moves it; ore nobody has a receipt for has no PROFIT to show.
    it("adds up only what is marked, over the list", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      assert.is_false(container.summary.total.shown)
      local row = rowOf("commodity:23427")
      row.mark.scripts.OnClick(row.mark)
      local entry = GC.SellState.queueEntries[1]
      local amount = GC.Sell._FormatAmount(math.floor(entry.value * 95 / 100))
      assert.matches("^SELLING 1", helper.plain(drawn()[1]))
      assert.is_true(container.summary.total.shown)
      assert.equal(amount, container.summary.total.text)
      assert.is_false(container.summary.profit.shown)
    end)

    it("reads in two sections: what POST lists, then what only its own Post does", function()
      GC.db.sellMarks["commodity:99001"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
      compose()
      render()
      local list = drawn()
      assert.equal(4, #list)
      assert.matches("^SELLING 1", helper.plain(list[1]))
      assert.equal("commodity:99001", list[2])
      assert.matches("^NOT SELLING 1", helper.plain(list[3]))
      assert.equal("commodity:23427", list[4])
      -- The pricing walk reads the books in this drawn order (Walk.Queue), not the settled one.
      local drawnAt = GC.SellState.drawnPlaces
      assert.is_true(drawnAt["commodity:99001"] < drawnAt["commodity:23427"])
    end)

    -- HELD BACK (owner, 2026-12-27): what POST passes by stands apart, each row saying why, and only the
    -- rows named there are on screen while the button over the list is lit.
    describe("with an item held back", function()
      local function twoMarked(ore, widget)
        GC.db.sellMarks["commodity:23427"], GC.db.sellMarks["commodity:99001"] = true, true
        if ore then GC.QuoteCache.Set(quotes(), 23427, ore, 1000) end
        if widget then GC.QuoteCache.Set(quotes(), 99001, widget, 1000) end
        compose()
        render()
      end
      local function plain()
        local out = drawn()
        for i, text in ipairs(out) do out[i] = helper.plain(text) end
        return out
      end

      it("puts it in a section of its own, after what POST lists", function()
        twoMarked(nil, 700)
        assert.same({ "SELLING 1", "commodity:99001", "HELD BACK 1  POST passes these by. Click one to post it yourself.", "commodity:23427" }, plain())
        assert.matches("no live price", rowOf("commodity:23427").itemStock.text, 1, true)
      end)

      it("shows only what is held back while its button is lit, and all of it again after", function()
        twoMarked(nil, 700)
        local button = container.heldButton
        assert.equal("1 held back", button.label)
        button.scripts.OnClick(button)
        assert.same({ "HELD BACK 1", "commodity:23427" }, plain())
        button.scripts.OnClick(button)
        assert.equal(4, #drawn())
        -- Nothing held back any more: the list is whole again by itself.
        button.scripts.OnClick(button)
        twoMarked(184719, 700)
        assert.is_false(button.shown)
        assert.same({ "SELLING 2", "commodity:99001", "commodity:23427" }, plain()) -- each where it settled
      end)

      -- A price on its way is not a reason, and a row does not change places while prices come in.
      it("moves nothing while prices are coming in", function()
        GC.SellState.refresh.phase = "pricing"
        twoMarked(nil, 700)
        assert.same({ "SELLING 2", "commodity:99001", "commodity:23427" }, plain())
        assert.is_false(container.heldButton.shown)
        GC.SellState.refresh.phase = "idle"
        render()
        assert.equal("HELD BACK 1  POST passes these by. Click one to post it yourself.", plain()[3])
      end)

      it("moves nothing from under the cursor", function()
        twoMarked(184719, 700)
        container.scroll.IsMouseOver = function() return true end
        GC.SellState.queueSkipped = { { positionKey = "commodity:99001", itemName = "Widget", reason = "below_breakeven" } }
        render()
        assert.same({ "SELLING 2", "commodity:23427", "commodity:99001" }, plain())
        container.scroll.IsMouseOver = function() return false end
        render()
        assert.same({ "SELLING 1", "commodity:23427", "HELD BACK 1  POST passes these by. Click one to post it yourself.", "commodity:99001" }, plain())
      end)

      -- The dock walks the list in order: its item moved down there under the player's hands and the
      -- dock went on to another, and one whose price came in stayed down there.
      it("keeps the dock's item among what POST lists, and brings it back up once it can be posted", function()
        twoMarked(184719, 700)
        assert.equal("Eternium Ore", container.queueLabel.text)
        GC.SellState.queueSkipped = { { positionKey = "commodity:23427", itemName = "Eternium Ore", reason = "below_breakeven" } }
        render()
        assert.same({ "SELLING 2", "commodity:23427", "commodity:99001" }, plain())
        assert.equal("Eternium Ore", container.queueLabel.text)
        GC.QuoteCache.Clear(quotes())
        GC.SellState.rowPlaces = {}
        twoMarked()
        assert.equal("HELD BACK 2", plain()[1])
        twoMarked(184719, 700)
        assert.same({ "SELLING 2", "commodity:23427", "commodity:99001" }, plain())
        assert.equal("Eternium Ore", container.queueLabel.text)
      end)
    end)

    it("counts what Deals bought as marked without a click, and says why", function()
      GC.Acquisitions.Record({ source = "goldcap", itemID = 23427, positionKey = "commodity:23427",
        itemName = "Eternium Ore", quantity = 246, total = 246 * 1000, acquiredAt = 900,
        character = "Owner-Dentarg", region = "eu" })
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      assert.equal("Eternium Ore", container.queueLabel.text)
      local lines = {}
      _G.GameTooltip = { SetOwner = function() end, Show = function() end,
        AddLine = function(_, text) lines[#lines + 1] = text end }
      GC.Theme.TooltipAnchor = function() return "ANCHOR_RIGHT" end
      local row = rowOf("commodity:23427")
      assert.is_true(row.mark.coin.shown)
      row.mark.scripts.OnEnter(row.mark)
      assert.equal("Selling", lines[1])
      assert.is_truthy(table.concat(lines, "\n"):find("you bought it on DEALS", 1, true))
      _G.GameTooltip = nil
    end)

    -- Review of 523fdec, finding 1: an unmarked row lost the tag that says why its own Post would
    -- not go up.
    it("still tags an unmarked row with what is wrong with it", function()
      GC.ForeverScan = { Enabled = function() return true end }
      GC.ForeverValue = { VendorUnit = function(id) return id == 23427 and 10 ^ 9 or nil end }
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      assert.is_truthy(rowOf("commodity:23427").itemStock.text:find("vendor pays more", 1, true))
    end)

    -- Finding 2: with the SELLING heading on row 1, the dock's CONFIRM found no row to confirm.
    it("confirms from the dock a post it armed under the SELLING heading", function()
      _G.C_AuctionHouse.PostCommodity = function() return true end -- needs a second click to confirm
      local confirmCalls = 0
      _G.C_AuctionHouse.ConfirmPostCommodity = function() confirmCalls = confirmCalls + 1 end
      GC.db.sellMarks["commodity:23427"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      local button = container.queueButton
      button.scripts.OnClick(button)
      assert.equal("CONFIRM", button.label)
      button.scripts.OnClick(button)
      assert.equal(1, confirmCalls)
    end)

    -- Finding 3: an armed post held the render back, so the mark never changed and a second click
    -- could not undo the first.
    it("answers an armed post no, as a row click does, and toggles from what is saved", function()
      _G.C_AuctionHouse.PostCommodity = function() return true end
      GC.db.sellMarks["commodity:23427"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      container.queueButton.scripts.OnClick(container.queueButton)
      assert.is_not_nil(GC.SellState.postingRow)

      local widget = rowOf("commodity:99001")
      widget.mark.scripts.OnClick(widget.mark)
      assert.is_nil(GC.SellState.postingRow)
      assert.is_true(GC.db.sellMarks["commodity:99001"])
      widget = rowOf("commodity:99001")
      assert.is_true(widget.mark.coin.shown)
      widget.mark.scripts.OnClick(widget.mark)
      assert.is_false(GC.db.sellMarks["commodity:99001"])
    end)

    -- Finding 5: the hint is for a deck with nothing marked, not one whose marked items wait.
    it("does not ask for a mark while a marked item is only held back: it shows that item", function()
      GC.db.sellMarks["commodity:99001"] = true -- Widget has no price: held back
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.equal("Widget", container.queueLabel.text)
      assert.equal("needs a fresh price. Press REFRESH", container.dockSub.text)
    end)

    -- ...nor once the walk has been down the list.
    it("does not ask for a mark once every marked item was passed over", function()
      GC.db.sellMarks["commodity:99001"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      container.skipButton.scripts.OnClick(container.skipButton)
      assert.is_false(container.queueButton.enabled)
      assert.equal("Nothing queued to post", container.queueLabel.text)
    end)

    local function positionsDrawn()
      local out = {}
      for _, text in ipairs(drawn()) do
        if text:find("commodity:", 1, true) == 1 then out[#out + 1] = text end
      end
      return out
    end

    -- The owner, 2026-10-10: two items marked, the first taken off the list, and the second one's
    -- coin went out until the list was drawn again. The rows are pooled: the click painted the
    -- row it came from after the render had already put the second item on it.
    it("leaves the next item's coin lit when the item above it comes off the list", function()
      GC.db.sellMarks["commodity:23427"] = true
      GC.db.sellMarks["commodity:99001"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      local order = positionsDrawn()
      local first = rowOf(order[1])
      first.mark.scripts.OnClick(first.mark)
      assert.is_false(GC.db.sellMarks[order[1]])
      assert.equal(first, rowOf(order[2])) -- the same pooled row, the second item on it now
      assert.is_true(first.mark.coin.shown)
      assert.is_true(first.markSelling)
    end)

    -- The owner, 2026-10-10: after SKIP the mark stayed lit and nothing on the row looked changed.
    it("puts out a skipped item's coin for this visit, and a click on it puts it back on the walk", function()
      GC.db.sellMarks["commodity:23427"] = true
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.equal("Eternium Ore", container.queueLabel.text)
      container.skipButton.scripts.OnClick(container.skipButton)
      local ore = rowOf("commodity:23427")
      assert.is_false(ore.mark.coin.shown)
      assert.is_true(ore.markDone)
      assert.is_true(GC.db.sellMarks["commodity:23427"]) -- the saved mark is as it was
      assert.equal("Nothing queued to post", container.queueLabel.text)
      local lines = {}
      _G.GameTooltip = { SetOwner = function() end, Show = function() end, GetOwner = function() end,
        AddLine = function(_, text) lines[#lines + 1] = text end }
      GC.Theme.TooltipAnchor = function() return "ANCHOR_RIGHT" end
      ore.mark.scripts.OnEnter(ore.mark)
      assert.equal("Done for this visit", lines[1])
      ore.mark.scripts.OnClick(ore.mark)
      _G.GameTooltip = nil
      ore = rowOf("commodity:23427")
      assert.is_true(ore.mark.coin.shown)
      assert.is_nil(ore.markDone)
      assert.is_true(GC.db.sellMarks["commodity:23427"])
      assert.equal("Eternium Ore", container.queueLabel.text)
    end)

    it("puts an item on the walk when it is marked, whatever this visit did with it before", function()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      GC.SellState.passedThisVisit["commodity:23427"] = true
      local ore = rowOf("commodity:23427")
      ore.mark.scripts.OnClick(ore.mark)
      assert.is_true(GC.db.sellMarks["commodity:23427"])
      assert.is_true(rowOf("commodity:23427").mark.coin.shown)
      assert.equal("Eternium Ore", container.queueLabel.text)
    end)

    -- Finding 6: a row whose identity is not settled is never POST's to list.
    it("keeps a row whose identity is not settled out of SELLING, whatever Deals bought", function()
      local repair = { unresolved = true, sources = { goldcap = 3 }, bagQty = 3 }
      local ordered, sectionOf = GC.SellUI.ROW.bySelling({ repair })
      assert.equal(repair, ordered[1])
      assert.equal("notSelling", sectionOf[repair].id)
    end)

    it("draws no marks and no sections before the saved data is loaded, and lists everything as before", function()
      GC.db = nil
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      compose()
      render()
      assert.equal("Eternium Ore", container.queueLabel.text)
      assert.is_false(rowOf("commodity:23427").mark.shown)
      for _, text in ipairs(drawn()) do assert.is_nil(text:find("SELLING", 1, true)) end
    end)

    -- The GROUPS row (owner, 2026-10-25: post one group, the way TSM posts a group). Eternium Ore
    -- is in the followed group Ores, Widget in none and marked: a pick of Ores leaves it out.
    describe("with a group to post", function()
      local groups
      before_each(function()
        groups = { [23427] = { "ores", "Ores" } }
        GC.GroupRules = { GroupOf = function(itemID)
          local group = groups[itemID]
          if group then return group[1], group[2] end
        end }
        GC.db.sellMarks["commodity:99001"] = true
        GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      end)

      local function chips()
        local out = {}
        for _, button in ipairs(container.groupChips) do
          if button.shown then out[#out + 1] = helper.plain(button.label) end
        end
        return out
      end

      local function chip(words)
        for _, button in ipairs(container.groupChips) do
          if button.shown and helper.plain(button.label) == words then return button end
        end
        error("no chip reads " .. words)
      end

      local function pick(words)
        local button = chip(words)
        button.scripts.OnClick(button)
      end

      it("has no GROUPS row without a followed group to post from", function()
        groups = {}
        ready()
        assert.is_false(container.groupsLabel.shown)
        assert.same({}, chips())
        assert.equal(79, GC.SellUI.ListTop())
        groups = { [23427] = { "ores", "Ores" } }
        GC.GroupRules = nil -- WoW: Forever, where GroupRules does not load
        render()
        assert.same({}, chips())
      end)

      it("lists ALL, MY GROUPS and each group by what it has to post, and moves the list under them", function()
        ready()
        assert.is_true(container.groupsLabel.shown)
        assert.same({ "ALL 2", "MY GROUPS 1", "ORES 1" }, chips())
        assert.equal("active", chip("ALL 2").variant) -- nothing picked is ALL
        assert.equal("ghost", chip("ORES 1").variant)
        assert.equal(79 + 20 + 4 + 4, GC.SellUI.ListTop()) -- one line of chips
      end)

      it("narrows the deck and POST's walk to the picked group, which sells without a mark", function()
        GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
        ready()
        assert.matches("^SELLING 1", helper.plain(drawn()[1])) -- sanity: Widget is what is marked
        pick("ORES 1")
        assert.equal("ores", GC.SellState.group)
        local list = drawn()
        assert.equal(2, #list)
        local heading = helper.plain(list[1])
        assert.matches("^ORES 1", heading)
        assert.is_truthy(heading:find("Post goes through Ores only", 1, true))
        assert.equal("commodity:23427", list[2])
        assert.is_true(container.queueButton.enabled)
        assert.equal("Eternium Ore", container.queueLabel.text)
        assert.is_nil(container.dockSub.text:find("Widget", 1, true))
        assert.is_nil(GC.db.sellMarks["commodity:23427"]) -- the pick is the choice; no mark is written
        assert.equal("active", chip("ORES 1").variant)
        assert.equal("ghost", chip("ALL 2").variant)
      end)

      it("says how far POST has got through the group under the posting row", function()
        GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
        ready()
        assert.is_false(container.groupProgress.shown)
        pick("ORES 1")
        assert.is_true(container.groupProgress.shown)
        assert.equal("Posting Ores: 0 of 1 done", container.groupProgress.text)
        assert.is_false(container.groupBarFill.shown)
        container.skipButton.scripts.OnClick(container.skipButton)
        assert.equal("Posting Ores: 1 of 1 done", container.groupProgress.text)
        assert.is_true(container.groupBarFill.shown)
        pick("ALL 2")
        assert.is_nil(GC.SellState.group)
        assert.is_false(container.groupProgress.shown)
        assert.matches("^SELLING 1", helper.plain(drawn()[1]))
      end)

      it("posts every followed group's items under MY GROUPS", function()
        ready()
        pick("MY GROUPS 1")
        local heading = helper.plain(drawn()[1])
        assert.matches("^MY GROUPS 1", heading)
        assert.is_truthy(heading:find("Post goes through your groups only", 1, true))
        assert.equal("Posting your groups: 0 of 1 done", container.groupProgress.text)
      end)

      it("keeps a picked group's chip at 0 and says the group has nothing left", function()
        ready()
        pick("ORES 1")
        groups = {} -- the group unfollowed on goldcap.gg while the auction house is open
        ready()
        assert.same({ "ALL 2", "MY GROUPS 0", "ORES 0" }, chips())
        assert.equal("active", chip("ORES 0").variant)
        assert.equal("NOTHING LEFT IN THIS GROUP", container.empty.title.text)
        assert.is_false(container.queueButton.enabled)
      end)

      -- On MY LOTS a group narrows the lots and what CANCEL cancels (owner, 2026-11-02: cancel
      -- only one group's lots). They used to dim there, as READY and NO COST do.
      it("narrows MY LOTS to a picked group, counted by the items with a live lot", function()
        ready()
        for _, position in ipairs(GC.SellState.positions) do
          if position.positionKey == "commodity:23427" then position.listedQty = 3 end
        end
        container.deckButtons.listed.scripts.OnClick(container.deckButtons.listed)
        assert.same({ "ALL 1", "MY GROUPS 1", "ORES 1" }, chips())
        assert.is_true(chip("ORES 1").enabled)
        pick("ORES 1")
        assert.equal("ores", GC.SellState.group)
        assert.equal("active", chip("ORES 1").variant)
      end)

      it("cancels only the picked group's lots", function()
        GC.CancelQueue = { Build = function()
          return { { positionKey = "commodity:23427" }, { positionKey = "commodity:99001" } },
            { { positionKey = "commodity:99001" } }
        end }
        GC.SellCompose.CancelQueue()
        assert.equal(2, #GC.SellState.cancelEntries)
        GC.SellState.group = "ores"
        GC.SellCompose.CancelQueue()
        assert.same({ { positionKey = "commodity:23427" } }, GC.SellState.cancelEntries)
        assert.same({}, GC.SellState.cancelSkipped)
      end)

      it("forgets the pick when the auction house is closed", function()
        ready()
        pick("ORES 1")
        GC.Sell.Reset()
        assert.is_nil(GC.SellState.group)
        assert.is_nil(GC.SellState.groupName)
      end)
    end)
  end)

  describe("per game", function()
    local function passport(interface)
      helper.loadModule("Core/Game.lua", GC)
      _G.GetBuildInfo = function() return "x", "1", "Sep 27 2026", interface end
    end

    -- Which bag slot each post took: the ore is slots 1-2, the Widget slot 3.
    local function postCounter()
      local posts, slots = 0, {}
      _G.C_AuctionHouse.PostCommodity = function(location)
        posts = posts + 1
        slots[#slots + 1] = location.slot
        return false
      end
      return function() return posts end, slots
    end

    for _, game in ipairs({ { "retail", 120100 }, { "WoW: Forever", 16001 } }) do
      it(("on %s the dock's POST posts its item on the first press"):format(game[1]), function()
        passport(game[2])
        local posts = postCounter()
        GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
        ready()
        container.queueButton.scripts.OnClick(container.queueButton)
        assert.equal(1, posts())
      end)

      it(("on %s the POST keybinding posts on the first press too"):format(game[1]), function()
        passport(game[2])
        local posts = postCounter()
        GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
        ready()
        root.GoldCapPostNext()
        assert.equal(1, posts())
      end)

      -- WoW: Forever refuses a protected call once the click that makes it has run a render or the
      -- dock's own paint (final review C1, C3): the press reads the rows already drawn, and paints
      -- after the call.
      it(("on %s the press renders and paints nothing before the call"):format(game[1]), function()
        passport(game[2])
        GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
        ready()
        local renders, paints, before = 0, 0, nil
        local List, PostPanel = GC.SellUI.List, GC.SellUI.PostPanel
        local realRender, realPaint = List.RenderRows, PostPanel.Paint
        List.RenderRows = function(...) renders = renders + 1; return realRender(...) end
        PostPanel.Paint = function(...) paints = paints + 1; return realPaint(...) end
        _G.C_AuctionHouse.PostCommodity = function() before = { renders, paints }; return false end
        container.queueButton.scripts.OnClick(container.queueButton)
        List.RenderRows, PostPanel.Paint = realRender, realPaint
        assert.same({ 0, 0 }, before)
      end)
    end

    -- P1: a Cancel lot or a Remove armed on another row holds renderRows() to a no-op (its own
    -- guard), so the rows can still be whatever was drawn before the click. The dock walks those
    -- rows and paints from the same answer the press reads, so what it names is what goes up --
    -- never an item it did not name.
    describe("with a Remove armed elsewhere while the rows are stale", function()
      -- Widget (99001) is quoted and fully evidenced first, so it alone is postable and settles
      -- on row 1. A Remove is armed on ITS OWN manual cost entry -- any armed row would hold the
      -- render, this one just happens to be real -- and only THEN is Eternium Ore quoted too: its
      -- far larger value (246 units against Widget's 5) makes it the queue's new head, but
      -- nothing re-renders.
      local function armRemoveWithStaleRows()
        GC.QuoteCache.Set(quotes(), 99001, 700, 1000)
        GC.Acquisitions.RecordManual({ itemID = 99001, positionKey = "commodity:99001",
          quantity = 5, total = 2500, acquiredAt = 1000, character = "Owner-Dentarg", region = "eu" })
        compose()
        GC.SellUI.expanded["commodity:99001"] = true
        render()
        local rows = GC.SellUI.rows
        assert.equal("commodity:99001", rows[1].position.positionKey) -- sanity: Widget is row 1
        local removeRow
        for _, r in ipairs(rows) do
          if r.kind == "batch" and r.batch and r.batch.source == "manual" then removeRow = r end
        end
        assert.truthy(removeRow)
        removeRow.action.scripts.OnClick(removeRow.action) -- the row's own Remove button, for real
        assert.equal("armed", removeRow.removeStage)
        GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
        compose()
        local qe = GC.SellState.queueEntries
        assert.equal("commodity:23427", qe[1].positionKey) -- sanity: the head moved to Eternium Ore
      end

      for _, game in ipairs({ { "retail", 120100 }, { "WoW: Forever", 16001 } }) do
        it(("on %s the dock's POST posts the item the dock names"):format(game[1]), function()
          passport(game[2])
          armRemoveWithStaleRows()
          local posts, slots = postCounter()
          assert.equal("Widget", container.queueLabel.text)
          container.queueButton.scripts.OnClick(container.queueButton)
          assert.equal(1, posts())
          assert.equal(3, slots[1])
        end)
      end
    end)
  end)

  -- Stock in no bag and on no auction (the owner's, WoW: Forever, 2026-11-09; a player's 1,221 rows
  -- of purchases he had disenchanted, 2026-12-21) draws no row on POST: there is nothing of it to post,
  -- and its units leave the books on their own (Core/GoneStock.lua). Moss Agate was bought on DEALS.
  describe("a purchase with nothing on hand", function()
    before_each(function()
      GC.db = { sellMarks = {} }
      GC.Sell.OnOwnedAuctions() -- this session's read of the player's auctions: none listed
    end)

    local function shownRow(positionKey)
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown and row.kind == "position" and row.position.positionKey == positionKey then return row end
      end
    end

    local function bought()
      return (GC.Acquisitions.Record({ source = "goldcap", itemID = 1206, positionKey = "commodity:1206",
        itemName = "Moss Agate", quantity = 4, total = 1440, acquiredAt = 900, evidenceKey = "deal:1206",
        character = "Owner-Dentarg", region = "eu" }))
    end

    it("draws no row and no heading for it, and leaves what is in the bags", function()
      bought()
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      assert.is_nil(shownRow("commodity:1206"))
      assert.truthy(shownRow("commodity:23427"))
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown then assert.is_not.equal("fold", row.kind) end
      end
    end)

    it("draws it again, with Set cost or Post, once it is back in the bags", function()
      bought()
      local slots = BAGS[0]
      slots[#slots + 1] = { itemID = 1206, stackCount = 4, itemName = "Moss Agate" }
      GC.QuoteCache.Set(quotes(), 23427, 184719, 1000)
      ready()
      slots[#slots] = nil
      assert.truthy(shownRow("commodity:1206"))
    end)
  end)
end)
