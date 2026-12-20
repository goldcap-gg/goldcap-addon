local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

describe("Sell widget geometry and manual cost", function()
  local made
  -- How wide a FontString's text is, the client's GetUnboundedStringWidth. Zero unless a test
  -- sets it, which leaves every content-sized column at its design width.
  local textWidth

  local function region(kind, parent)
    local value = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = value end
    function value:SetPoint(point, relative, relativePoint, x, y)
      if type(relative) == "table" and not relative.__frame then error("SetPoint relative must be a Region") end
      self.points[#self.points + 1] = { point = point, relative = relative, relativePoint = relativePoint, x = x, y = y }
    end
    function value:ClearAllPoints() self.points = {} end
    -- A position's detail rows move between the list and the side panel by re-parenting.
    function value:SetParent(to) self.parent = to end
    function value:SetSize(w, h) self.width, self.height = w, h end
    function value:SetWidth(w) self.width = w end
    function value:SetHeight(h) self.height = h end
    function value:SetText(text) self.text = text end
    function value:GetText() return self.text or "" end
    function value:SetLabel(text) self.label = text end
    function value:SetVariant(name) self.variant = name end
    function value:SetRing(c) self.ringColor = c or false end
    function value:SetScript(name, fn) self.scripts[name] = fn end
    function value:HookScript(name, fn) self.scripts[name] = fn end
    function value:Show() self.shown = true end
    function value:Hide() self.shown = false end
    function value:IsShown() return self.shown end
    function value:Enable() self.enabled = true end
    function value:Disable() self.enabled = false end
    function value:SetJustifyH() end
    function value:SetWordWrap(enabled) self.wordWrap = enabled end
    function value:SetMaxLines(lines) self.maxLines = lines end
    function value:SetTextColor(...) self.color = { ... } end
    function value:GetUnboundedStringWidth() return textWidth and textWidth(self) or 0 end
    function value:SetAutoFocus() end
    -- The price box commits on Enter and on focus loss, and both clear focus afterwards.
    function value:ClearFocus() self.focused = false end
    function value:SetFocus() self.focused = true end
    function value:HasFocus() return self.focused == true end
    function value:SetScrollChild(child) self.scrollChild = child end
    -- Rows own textures now (zebra banding, hover highlight, the bottom rule, the child spine
    -- and the item icon), so the double has to hand back regions for them like the real API.
    function value:CreateTexture(_, layer) local t = region("Texture", self); t.layer = layer; return t end
    function value:SetAllPoints(relative) self.allPoints = relative or self.parent end
    function value:SetColorTexture(...) self.colorTexture = { ... } end
    function value:SetTexture(path) self.texture = path end
    function value:SetTexCoord(...) self.texCoord = { ... } end
    function value:SetTextureSliceMargins(...) self.sliceMargins = { ... } end
    function value:SetVertexColor(...) self.vertexColor = { ... } end
    function value:SetBlendMode(mode) self.blendMode = mode end
    function value:SetSpacing(n) self.spacing = n end
    function value:SetFrameStrata(strata) self.strata = strata end
    function value:SetFrameLevel(level) self.level = level end
    function value:GetFrameLevel() return self.level or 0 end
    function value:EnableMouse(enabled) self.mouseEnabled = enabled end
    return value
  end

  local function load(width, record)
    made = {}
    record.calls, record.repairs = record.calls or {}, record.repairs or {}
    _G.CreateFrame = function(kind, _, parent)
      local value = region(kind, parent)
      made[#made + 1] = value
      return value
    end
    _G.time = function() return 77 end
    _G.GetCoinTextureString = function(n) return tostring(n) end
    local theme = {
      color = { fg = { 1, 1, 1 }, fgDim = { .5, .5, .5 }, fgMuted = { .72, .71, .69 }, red = { 1, 0, 0 }, green = { 0, 1, 0 },
        zebra = { 1, 1, 1, 0.04 }, hover = { 1, 1, 1, 0.08 }, border = { 1, 1, 1, 0.06 },
        gold = { 0.83, 0.64, 0.22 }, panel = { 0.078, 0.086, 0.110 }, panelHi = { 0.102, 0.114, 0.141 },
        -- `watch` is the book's "this level is already yours" tint: its own colour on
        -- purpose, since gold already means "where your price would land".
        watch = { 0.35, 0.72, 0.90 } },
      pad = { xs = 4, s = 8, m = 12, l = 16 },
      MEDIA = "",
      Label = function(parent) return region("FontString", parent) end,
      Num = function(parent) return region("FontString", parent) end,
      -- M11: records the 3rd (rounded) argument -- Theme.Button(parent, variant, rounded)
      -- silently falls back to square on an unknown key, and this fake used to drop the
      -- argument entirely, so nothing here ever proved a caller actually asked for the
      -- rounded kit.
      Button = function(parent, _, rounded) local b = region("Button", parent); b.rounded = rounded; return b end,
      Card = function(parent) local card = region("Frame", parent); function card:SetTint() end return card end,
      -- Records what the real one does with its arguments: a caller that tints a sliced region
      -- any other way than SetVertexColor loses the art, and only the file name shows that.
      Plate = function() return nil end, -- no skin plates in this fake
      SlicedTexture = function(parent, layer, file, c, margin)
        local t = region("Texture", parent)
        t.layer = layer
        t:SetTexture(file); t:SetTextureSliceMargins(margin, margin, margin, margin)
        t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        return t
      end,
      ShapeTexture = function(parent, layer, role, c, ring)
        local fill, outline, margin = ThemeShape.Shape(role)
        local t = region("Texture", parent)
        t.layer = layer
        t:SetTexture(ring and outline or fill); t:SetTextureSliceMargins(margin, margin, margin, margin)
        t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
        return t
      end,
      Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
      -- The real one reads the owner's place on screen; the double lets a test plant the answer
      -- on the owner and checks the widget passes it through rather than assuming a side.
      TooltipAnchor = function(owner) return owner.tooltipAnchor or "ANCHOR_RIGHT" end,
      -- The real geometry (right of the window, or left when there's no room) is covered by
      -- theme_item_tooltip_outside_spec.lua against the real Theme.lua -- this double only has
      -- to open SOME tooltip so the row's OnEnter can go on to AddLine the rest of its content.
      ItemTooltipOutside = function(owner) GameTooltip:SetOwner(owner, "ANCHOR_RIGHT") end,
    }
    -- A test's own kit calls, laid over the double (`record.theme`).
    for key, fn in pairs(record.theme or {}) do theme[key] = fn end
    -- Loaded into its own table so borrowing Deck below cannot drag the rest of the real view
    -- model (SourceText, CostText) into a double these tests deliberately control.
    local realViewModel = helper.loadModule("UI/SellViewModel.lua")
    local GC = {
      Sell = {}, Theme = theme,
      -- Fresh: the real module's read, which the row's Post button asks of a row being checked.
      QuoteCache = { Clear = function() end, Fresh = function() return nil end },
      SellViewModel = {
        Filter = function(values) return values end,
        -- Borrowed from the REAL module, never hand-written: Deck decides which rows this tab
        -- shows AT ALL, and a stand-in that returned its input would let every test in this
        -- file pass against a deck split that does not exist -- the same reason SellPositions
        -- is loaded for real just below. The rest of the double stays hand-written because
        -- these tests are about the widget, not about the view model's text.
        Deck = realViewModel.SellViewModel.Deck,
        LotSections = realViewModel.SellViewModel.LotSections,
        Order = realViewModel.SellViewModel.Order,
        -- Borrowed for the same reason Deck is: Settle decides whether a row MOVES between
        -- renders, and a stand-in that handed the list straight back would let every test here
        -- pass against an order that still jumps.
        Settle = realViewModel.SellViewModel.Settle,
        -- And for the same reason again: Standing is the arithmetic behind the line under a
        -- row's price, and a stand-in would let that line say anything.
        Standing = realViewModel.SellViewModel.Standing,
        -- ...and the words said for it, and the listed lots' unit THE BOOK's drawer says them of.
        PlaceWords = realViewModel.SellViewModel.PlaceWords,
        ListedUnit = realViewModel.SellViewModel.ListedUnit,
        SourceText = function() return "GC ×1" end,
        CostText = function() return "Set cost" end,
        ProfitText = function() return "Unknown" end,
        Expansion = function() return { batches = {}, ownedLots = {}, note = "FIFO allocations" } end,
      },
      -- Build stays a double (see its own note below), but the rest of this module is
      -- loaded for real just after: the price control reads GC.SellPositions.PriceRisk, and a
      -- hand-written stand-in for that rule would let the warning a seller reads drift away
      -- from the flag BuildPostPlan actually carries -- which is the exact thing PriceRisk
      -- exists to keep in one place.
      SellPositions = {},
      Acquisitions = {
        RecordManual = function(args) record.calls[#record.calls + 1] = args; return {} end,
        RepairPendingManual = function(args) record.repairs[#record.repairs + 1] = args; return {} end,
      },
      Ledger = { Context = function() return { char = "A-R", region = "eu" } end },
    }
    -- Core/Util.lua: the order book formats its unit counts through GC.Util.FormatCount, and
    -- the .toc loads it long before this file, so a double without it is the spec lying about
    -- what the frame runs against.
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    -- Back over the real module: Refresh composes from the bags before it asks the server
    -- anything, so the tab shows what you could sell even away from an auctioneer. Tests that
    -- drive Refresh need a Build; those that assert on rows they injected by hand stub Refresh
    -- out instead, and neither wants the real composition walk here.
    GC.SellPositions.Build = function() return {} end
    helper.loadSell(GC)
    local root = region("Frame")
    root.HookScript = function(_, name, fn) root.scripts[name] = fn end
    root.status = region("FontString", root)
    GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8, rowWidth = width, rowHeight = 24 })
    -- Attach leaves the Sell container hidden (it is only one of several tabs on the real
    -- Sniper window) -- renderRows now defers a rebuild while it is hidden, so every test
    -- below that reads rendered rows needs the container shown, the way GC.Sell.Show() (or
    -- the real tab switch that calls it) would leave it before a player ever sees this tab.
    GC.SellUI.container:Show()
    return GC, root
  end

  -- `deck` is optional and defaults to the tab's own default ("post"). A fixture carrying only
  -- listedQty is a LIVE LOT, and live lots live on the listed deck -- passing "listed" for those
  -- is the test looking where the row actually is, not a workaround. Set through the same
  -- upvalue the deck buttons write, so a test can never select a deck the chrome cannot.
  local function topRows(GC, values, deck)
    local render = GC.SellUI.List.RenderRows
    GC.SellState.positions = values
    if deck then GC.SellState.filterMode = deck end
    render()
    return GC.SellUI.rows, GC.SellUI.container
  end

  after_each(function()
    _G.CreateFrame, _G.time, _G.GetCoinTextureString = nil, os.time, nil
    _G.C_AuctionHouse, _G.ItemLocation, _G.C_Container, _G.C_Item = nil, nil, nil, nil
  end)

  it("tells the Sell services the tab is built and whether it is up, once Attach has run", function()
    local GC = load(900, {})
    local container = GC.SellUI.container
    assert.is_true(GC.SellView.attached())
    container:Show()
    assert.is_true(container:IsShown())
    assert.equal(container:IsShown(), GC.SellView.isShown())
    container:Hide()
    assert.is_false(container:IsShown())
    assert.equal(container:IsShown(), GC.SellView.isShown())
  end)

  -- A tracked position with nothing in the bags AND nothing listed is stock sitting in the
  -- mail, the bank, or on another character. Its status used to talk about cost coverage,
  -- which answered a question nobody asked while the real one -- "where is my ore?" -- went
  -- unanswered.
  it("says where the stock is not, for a position with no bags and no listings", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
        exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
        bagQty = 0, listedQty = 0, sources = {} },
    })
    assert.equal("Not in your bags or listed. Mail or bank?", rows[1].cells.status.text)
  end)

  -- How often one listing sells (GC.Data.SellChance) follows what the line already said, which
  -- for a position with nothing on hand is where its cost came from.
  it("keeps the stock line's own words before the sell chance", function()
    local GC = load(620, { calls = {} })
    GC.Data = GC.Data or {}
    GC.Data.SellChance = function() return 0 end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
        exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
        bagQty = 0, listedQty = 0, sources = {} },
    })
    assert.matches("GC ×1 · Sells from 0% of listings", rows[1].itemStock.text, 1, true)
  end)

  -- Same shape, checking the ITEM cell and the row's own tooltip rather than STATUS: the row is
  -- real cost history, not a broken one, and the item name says so wherever the player is
  -- actually looking, not only in the one column that happened to have room.
  it("appends '· not on hand' to the item cell and its tooltip for a bag 0 / listed 0 position", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
        exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
        bagQty = 0, listedQty = 0, sources = {} },
    })
    assert.matches("· not on hand", rows[1].itemStock.text, 1, true)
    assert.is_true(rows[1].notOnHand)
    local tooltipLines = {}
    _G.GameTooltip = {
      SetOwner = function() end, Show = function() end, Hide = function() end,
      AddLine = function(_, text) tooltipLines[#tooltipLines + 1] = text end,
    }
    rows[1].scripts.OnEnter(rows[1])
    local joined = table.concat(tooltipLines, " ")
    assert.matches("Not on hand", joined, 1, true)
    _G.GameTooltip = nil
  end)

  -- The action button lives in the far-right column, and its help (four paragraphs for Post)
  -- opened ANCHOR_RIGHT -- into space a screen-wide window does not have. The client clamped
  -- the tooltip back over the list, the header and the very button under the cursor. Which
  -- side has room is Theme.TooltipAnchor's call, from where the button sits on screen; the
  -- button's job is to ask it rather than assume.
  it("opens the action button's help on the side Theme.TooltipAnchor picks for it", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    local action = rows[1].action
    action.helpKey = "Post"
    action.tooltipAnchor = "ANCHOR_BOTTOMLEFT"
    local anchor, shown = nil, false
    _G.GameTooltip = {
      SetOwner = function(_, owner, a) assert.equal(action, owner); anchor = a end,
      Show = function() shown = true end, Hide = function() end, AddLine = function() end,
    }
    action.scripts.OnEnter(action)
    assert.equal("ANCHOR_BOTTOMLEFT", anchor)
    assert.is_true(shown)
    _G.GameTooltip = nil
  end)

  -- The row's own OnEnter only reads self.itemID via self.position -- give it one, since the
  -- fixture above never set it, and OnEnter guards on `self.position.itemID` before it does
  -- anything at all.
  it("clears the not-on-hand flag for a position with bag stock", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    assert.not_matches("· not on hand", rows[1].itemStock.text, 1, true)
    assert.is_false(rows[1].notOnHand)
  end)

  -- Item 4 (addon polish batch): row.itemInset used to be set to 26 unconditionally, before the
  -- icon lookup even ran -- a position with no resolvable icon (no _G.C_Item stub, the default
  -- in every fixture in this file) showed the item name indented into a blank gap.
  it("does not indent the item name when no icon resolves", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    assert.equal(0, rows[1].itemInset)
  end)

  it("indents the item name for the icon's width when one resolves", function()
    _G.C_Item = { GetItemIconByID = function() return "Interface\\Icons\\INV_Misc_Ore_01" end }
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    assert.equal(40, rows[1].itemInset) -- a 30px icon and its gap
    -- MINOR-5 (fix round 1): no inline `_G.C_Item = nil` here on purpose -- the file's own
    -- after_each (top of this describe block) already clears it unconditionally, even if an
    -- assertion above this point had failed. A cleanup line living only on this test's last
    -- line ran only when nothing above it failed first.
  end)

  -- I2 (fix wave, sell honesty): an unresolved position (unassigned_acquisition/
  -- pending_purchase/paid_sale/ambiguous_sale, see Core/SellPositions.lua) has no stock to be
  -- "elsewhere" -- there IS no batch/lot backing it yet, so the mail/bank/alt claim above would
  -- be a fabrication about a position that is really "GoldCap doesn't know what this is",
  -- mirroring the STATUS branch's own `not p.unresolved` guard a few lines down.
  it("does not claim 'not on hand' for an unresolved position with bag 0 / listed 0", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "UNKNOWN",
        exposureQty = 5, knownQty = 5, knownCost = 500, listedValue = 0,
        bagQty = 0, listedQty = 0, sources = {}, unresolved = true },
    })
    assert.not_matches("· not on hand", rows[1].itemStock.text, 1, true)
    assert.is_false(rows[1].notOnHand)
    local tooltipLines = {}
    _G.GameTooltip = {
      SetOwner = function() end, Show = function() end, Hide = function() end,
      AddLine = function(_, text) tooltipLines[#tooltipLines + 1] = text end,
    }
    rows[1].scripts.OnEnter(rows[1])
    local joined = table.concat(tooltipLines, " ")
    assert.not_matches("Not on hand", joined, 1, true)
    _G.GameTooltip = nil
  end)

  -- "-" in MARKET is ambiguous: it reads as "not asked yet" even when the auction house
  -- already answered "nothing is listed". The remembered empty answer paints as "none".
  it("shows 'none' in the market cell for an item the AH answered empty about", function()
    local GC = load(620, { calls = {} })
    GC.SellState.emptyAnswers = { [42] = { at = 70, answered = true } }
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        sources = {}, status = "UNLISTED" },
    })
    assert.equal("none", rows[1].cells.market.text)
    assert.equal("Nothing listed on the AH right now", rows[1].cells.status.text)
  end)

  -- Below "none" and "-" sits a third case: no live quote yet at all, but the position carries
  -- the imported goldcap.gg market value (the same number Deals shows). It stands in, dim and
  -- "~"-prefixed so it never impersonates a live number, until a real quote lands.
  it("falls back to the imported market value, dim and '~'-prefixed, with no live quote yet", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED", marketValue = 100000 },
    })
    assert.equal("~" .. helper.money("10g"), rows[1].cells.market.text)
    assert.same({ .5, .5, .5, 1 }, rows[1].cells.market.color)
    assert.is_true(rows[1].marketFallback)
    -- Minor (fix wave, sell honesty): "Unknown" profit beside a dim "~" market used to render
    -- in the row's ordinary fg -- a confident-looking pair next to an admittedly approximate
    -- number. This fixture's ProfitText stub always returns "Unknown" (never overridden in
    -- this test), so the profit cell should read dim here too.
    assert.same({ .5, .5, .5, 1 }, rows[1].cells.profit.color)
    local tooltipLines = {}
    _G.GameTooltip = {
      SetOwner = function() end, Show = function() end, Hide = function() end,
      AddLine = function(_, text) tooltipLines[#tooltipLines + 1] = text end,
    }
    rows[1].scripts.OnEnter(rows[1])
    local joined = table.concat(tooltipLines, " ")
    assert.matches("goldcap.gg market value", joined, 1, true)
    _G.GameTooltip = nil
  end)

  -- An AH answer of "nothing listed" still outranks the imported value: the addon already asked
  -- and got a real answer, so falling back to a guess from the last import would contradict it.
  it("keeps 'none' rather than the market-value fallback when the AH already answered empty", function()
    local GC = load(620, { calls = {} })
    GC.SellState.emptyAnswers = { [42] = { at = 70, answered = true } }
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED", marketValue = 100000 },
    })
    assert.equal("none", rows[1].cells.market.text)
    assert.is_false(rows[1].marketFallback)
  end)

  -- Item 5 (addon polish batch): a one-off empty AH answer used to hide the market-value
  -- fallback forever (only a manual Refresh cleared emptyAnswers), even though nothing else in
  -- the tab treats a one-off empty answer as permanent -- see EMPTY_ANSWER_AGE and
  -- uniqueQuoteItemIDs's own re-query staleness check just above where this lives.
  -- MINOR-1 (fix round 1): STATUS now reads the same age-gated `emptyKnown` MARKET's fallback
  -- decides from, so a stale empty answer can't leave MARKET showing "~…" while STATUS still
  -- insists "Nothing listed on the AH right now".
  it("shows the market-value fallback again once an empty answer goes stale, and STATUS agrees", function()
    local GC = load(620, { calls = {} })
    GC.SellState.emptyAnswers = { [42] = { at = 0, answered = true } } -- load()'s _G.time() returns 77 -- 77s old, past EMPTY_ANSWER_AGE (60)
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED", marketValue = 100000 },
    })
    assert.equal("~" .. helper.money("10g"), rows[1].cells.market.text)
    assert.is_true(rows[1].marketFallback)
    assert.equal("Waiting for a live price", rows[1].cells.status.text)
  end)

  -- A stale empty answer becomes "due" for re-query (uniqueQuoteItemIDs), and the walk only
  -- ever has one request in flight (refresh.pending) -- while THIS item is the one being asked
  -- again, the row must not flicker fallback-in only to flicker back to a real answer moments
  -- later. STATUS must stay consistent with MARKET here too: both still call it "none" known,
  -- not stale-and-unknown, while the re-query is in flight.
  it("keeps 'none' while the walk is actively re-querying a now-stale empty answer, and STATUS agrees", function()
    local GC = load(620, { calls = {} })
    GC.SellState.emptyAnswers = { [42] = { at = 0, answered = true } }
    -- MINOR-4 (fix round 1): sets .pending on the REAL shared `refresh` table (real shape:
    -- generation/phase/queue/index/pending/awaiting/drain) instead of replacing the whole
    -- upvalue with a one-field double -- renderRows only happens to read `.pending` today, but
    -- a double this thin is the "fakes richer than the real widget" trap in reverse.
    GC.SellState.refresh.pending = { itemID = 42 }
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED", marketValue = 100000 },
    })
    assert.equal("none", rows[1].cells.market.text)
    assert.is_false(rows[1].marketFallback)
    assert.equal("Nothing listed on the AH right now", rows[1].cells.status.text)
  end)

  -- The dock's totals (owner, 2026-10-10): PROCEEDS, what the deck brings in after the 5% cut,
  -- and PROFIT only while the cost of all of it is known -- the "COST 0 · ASKING 0 · AT MARKET
  -- Unknown" they replaced said nothing a seller could use.
  describe("the dock's totals", function()
    local function lots(coverage)
      return { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = coverage,
        exposureQty = 4, knownQty = coverage == "COMPLETE" and 4 or 0, knownCost = coverage == "COMPLETE" and 400 or 0,
        listedQty = 2, listedValue = 20000, status = "LISTED", sources = {},
        ownedLots = { { auctionID = 9, quantity = 2, unitPrice = 10000 } } }
    end

    it("adds up MY LOTS at the lots' own prices after the cut, and what that leaves over their cost", function()
      local GC = load(900, { calls = {} })
      local _, container = topRows(GC, { lots("COMPLETE") }, "listed")
      assert.equal(helper.money("1g90s"), container.summary.total:GetText()) -- 2 x 1g = 2g, less 5%
      assert.equal(helper.money("1g88s"), container.summary.profit:GetText()) -- less 2 x 1s paid
      assert.is_true(container.summary.total.shown)
      assert.is_true(container.summary.profit.shown)
      assert.same({ 0, 1, 0, 1 }, container.summary.profit.color)
    end)

    it("shows no PROFIT at all while the cost of any of it is unknown", function()
      local GC = load(900, { calls = {} })
      local _, container = topRows(GC, { lots("UNKNOWN") }, "listed")
      assert.equal(helper.money("1g90s"), container.summary.total:GetText())
      assert.is_false(container.summary.profit.shown)
      assert.is_false(container.summaryLabels.profit.shown)
      assert.equal(container.summaryLabels.total, container.dockStatus.points[2].relative)
    end)

    it("adds up what POST lists on the posting deck, whatever the rows show", function()
      local GC = load(900, { calls = {} })
      local position = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 500, bagQty = 5, postableQty = 3, listedQty = 0, sources = {},
        postRecommendation = { unit = 10000 } }
      GC.SellState.queueEntries = { { positionKey = "commodity:42", postableQty = 3, unitPrice = 10000 } }
      local _, container = topRows(GC, { position })
      assert.equal(helper.money("2g85s"), container.summary.total:GetText()) -- 3 x 1g less 5%
      assert.equal(helper.money("2g82s"), container.summary.profit:GetText()) -- less 3 x 1s paid
    end)

    -- A price or a number being typed moves PROCEEDS with the row's YOU GET, not a compose later.
    it("follows a typed price and a typed number as the row does", function()
      local GC = load(900, { calls = {} })
      local position = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 500, bagQty = 5, listedQty = 0, sources = {},
        postRecommendation = { unit = 10000 } }
      GC.SellState.queueEntries = { { positionKey = "commodity:42", postableQty = 5, unitPrice = 10000 } }
      local _, container = topRows(GC, { position })
      assert.equal(helper.money("4g75s"), container.summary.total:GetText())
      GC.SellState.priceOverrides["commodity:42"] = 20000
      GC.SellState.quantityOverrides["commodity:42"] = 2
      GC.SellUI.List.RenderRows()
      assert.equal(helper.money("3g80s"), container.summary.total:GetText()) -- 2 x 2g less 5%
    end)

    -- The cancel queue's focus narrows the rows to the lots it would cancel; the total is still
    -- every lot the player has, as its tooltip says.
    it("adds up every lot on MY LOTS, whatever the rows are narrowed to", function()
      local GC = load(900, { calls = {} })
      local other = lots("COMPLETE")
      other.itemID, other.positionKey, other.itemName = 43, "commodity:43", "Herb"
      local _, container = topRows(GC, { lots("COMPLETE"), other }, "listed")
      assert.equal(helper.money("3g80s"), container.summary.total:GetText())
      GC.SellUI.chips.ready = true -- a chip that narrows the deck
      GC.SellUI.List.RenderRows()
      assert.equal(helper.money("3g80s"), container.summary.total:GetText())
    end)

    it("takes the mouse only over a total that is shown", function()
      local GC = load(900, { calls = {} })
      local _, container = topRows(GC, { lots("UNKNOWN") }, "listed")
      assert.is_true(container.summaryHits.total.shown)
      assert.is_false(container.summaryHits.profit.shown)
    end)

    -- On the posting deck the totals are the SELLING heading's (Dock.SellingAside), never the
    -- dock's: it is one row there (owner, 2026-10-10).
    it("draws neither total when nothing is queued to post", function()
      local GC = load(900, { calls = {} })
      local _, container = topRows(GC, {})
      assert.is_false(container.summary.total.shown)
      assert.is_false(container.summary.profit.shown)
      assert.equal("", GC.SellUI.Dock.SellingAside())
    end)

    it("says on hover what each total is, in the words of the deck on screen", function()
      local GC = load(900, { calls = {} })
      local _, container = topRows(GC, { lots("COMPLETE") }, "listed")
      local lines = {}
      _G.GameTooltip = { SetOwner = function() end, Show = function() end, Hide = function() end,
        AddLine = function(_, text) lines[#lines + 1] = (text:gsub("\n", " ")) end }
      container.summaryHits.total.scripts.OnEnter(container.summaryHits.total)
      assert.same({ "PROCEEDS", "What your lots bring in if they all sell, after the auction house's 5% cut." }, lines)
      lines = {}
      container.summaryHits.profit.scripts.OnEnter(container.summaryHits.profit)
      assert.equal("PROFIT", lines[1])
      _G.GameTooltip = nil
    end)
  end)

  -- The PROFIT / UNIT cell has never had a numeric assertion of its own -- every existing test
  -- either stubs ProfitText to "Unknown" or checks the row it lives on for something else. Row
  -- 1: a known cost with no hold price renders the plain per-unit figure, untouched -- the
  -- "nothing changes" half of the hold-price fix. Rows 2 and 3 are that fix: `profitAtHold` set
  -- on the position means PostFloor (or the queue-at-exit rule) held postRecommendation.unit
  -- above the live ask, so this number is the recommendation, not today's market, and the cell
  -- says so with a dim ` @ <holdUnit>` suffix and a gold (not green) tone -- unless the held
  -- number is STILL a loss, which stays red regardless.
  describe("PROFIT / UNIT cell", function()
    it("renders the exact per-unit figure for a position with a known cost and no hold price", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.ProfitText = function(p) return p.profit end
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 2, knownQty = 2, knownCost = 100, listedValue = 0, bagQty = 2,
          listedQty = 0, sources = {}, profit = 170000 },
      })
      -- 170000 / 2 = 85000/unit = 8g50s.
      assert.equal(helper.money("8g50s"), rows[1].cells.profit.text)
      assert.same({ 1, 1, 1, 1 }, rows[1].cells.profit.color)
    end)

    -- The regression this cell is most exposed to: rows are pooled and rebound to a new
    -- position on every render, so a row painted gold or red by the hold branch on one pass
    -- must not still be gold or red on the next pass, once the position it now holds is back
    -- to the ordinary case. A row.cells.profit that only ever gets SetColor'd from the hold
    -- branch would leak exactly that tint forward.
    it("clears a held row's gold tint on the next render once the position is ordinary again", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.ProfitText = function(p) return p.profit end
      local held = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {}, profit = 8500, profitAtHold = 15000 },
      })
      assert.same({ 0.83, 0.64, 0.22, 1 }, held[1].cells.profit.color)

      local ordinary = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {}, profit = 8500 },
      })
      assert.equal("8500", ordinary[1].cells.profit.text)
      assert.same({ 1, 1, 1, 1 }, ordinary[1].cells.profit.color)
    end)

    it("renders a positive hold-price profit in gold with the held unit named", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.ProfitText = function(p) return p.profit end
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {}, profit = 8500, profitAtHold = 15000 },
      })
      assert.equal("8500 |cff8f8d88@1g|r", rows[1].cells.profit.text)
      assert.same({ 0.83, 0.64, 0.22, 1 }, rows[1].cells.profit.color)
    end)

    it("keeps a negative hold-price profit red, suffix and all", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.ProfitText = function(p) return p.profit end
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {}, profit = -11500, profitAtHold = 15000 },
      })
      assert.equal("-" .. helper.money("1g15s") .. " |cff8f8d88@1g|r", rows[1].cells.profit.text)
      assert.same({ 1, 0, 0, 1 }, rows[1].cells.profit.color)
    end)
  end)

  -- I3 (fix wave, sell honesty): "no live quote yet -- pricing..." on an expanded position's
  -- detail row promises the pricing walk will reach this row -- but uniqueQuoteItemIDs (the
  -- walk's own queue builder, see the comment above `notOnHand` in renderRows) only picks up a
  -- position with bag or listed stock. A not-on-hand position is never queued, so the old copy
  -- was a promise the addon could not keep. GC.SellViewModel.Expansion is stubbed to an empty
  -- table by this file's own `load()`, so `#facts == 0` on every case below regardless.
  describe("detail row copy for the empty-facts fallback", function()
    it("says 'not priced' for a not-on-hand position's expanded detail row", function()
      local GC = load(620, { calls = {} })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
          exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
          bagQty = 0, listedQty = 0, sources = {} },
      })
      assert.equal("not priced: nothing on hand to sell", rows[2].drawerFacts.text)
      assert.same({ .5, .5, .5, 1 }, rows[2].drawerFacts.color)
    end)

    it("keeps 'no live quote yet -- pricing...' for a bag-stock position awaiting a quote", function()
      local GC = load(620, { calls = {} })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
          exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
          bagQty = 3, listedQty = 0, sources = {} },
      })
      assert.equal("no live quote yet, pricing…", rows[2].drawerFacts.text)
      assert.same({ .5, .5, .5, 1 }, rows[2].drawerFacts.color)
    end)

    -- The auction house HAS answered: nothing is listed. "Has not answered" and "pricing…" both
    -- said the opposite beside a Post that now lists at the seller's price (owner, 2026-10-21).
    it("says nothing is listed for a bag-stock position the auction house answered empty about", function()
      local GC = load(620, { calls = {} })
      GC.SellState.emptyAnswers = { [42] = { at = 70, answered = true } }
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
          exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
          bagQty = 3, listedQty = 0, sources = {} },
      })
      assert.equal("Nothing listed on the AH right now", rows[2].drawerStand.text)
      assert.equal("", rows[2].drawerFacts.text)
    end)
  end)

  -- The one number on this screen that spends real gold was, until now, the one number a
  -- seller could not see the workings of or change: GoldCap picked it and Post sent it. These
  -- cover the control that changed that -- and, just as much, the two warnings that are the
  -- price of allowing it, since the floor those warnings name used to be enforced by refusing.
  -- The price an item posts at, typed in the dock beside POST (UI/Sell/PostPanel.lua) and filled
  -- from the panel's chips; the panel shows it and says whose it is. Covered as the seller meets it:
  -- the panel of the item they clicked, with that item in the dock.
  describe("the price control in an expanded row", function()
    local function priceRow(GC, over)
      local key = over and over.positionKey or "commodity:42"
      GC.SellUI.expanded = { [key] = true }
      -- A click on the row puts the item in the dock as it opens the panel (UI/Sell/Row.lua).
      GC.SellState.dockKey = key
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations",
          book = { rows = {}, levels = 3, totalUnits = 300, widest = 100,
            cheapestCompeting = 420500, yourUnit = 420400, yourRow = nil } }
      end
      local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 2000000, listedValue = 0, -- 400000/unit paid
        bagQty = 5, listedQty = 0, sources = {}, marketValue = 500000,
        postRecommendation = { unit = 430000 } }
      for k, v in pairs(over or {}) do p[k] = v end
      local rows = topRows(GC, { p })
      for _, row in ipairs(rows) do if row.kind == "drawer" then return row, rows, GC end end
      error("no drawer rendered")
    end

    local function dock(GC) return GC.SellUI.container end

    it("prefills the dock's box with the price Post would actually list at, and shows it in the panel", function()
      local GC = load(700, { calls = {} })
      local row = priceRow(GC)
      assert.equal("Ore", dock(GC).queueLabel.text)
      assert.equal("YOUR PRICE", dock(GC).priceHead.text)
      assert.equal("43", dock(GC).priceBox.text) -- 430000 copper, in gold, as the box takes it
      assert.equal("YOUR PRICE", row.drawerPriceHead.text)
      assert.equal(helper.money("43g"), row.priceFigure.text)
      -- With what the price makes over what one cost: the panel covers the row's YOU GET, and a
      -- narrow window's dock has none (owner, 2026-11-02).
      assert.equal("GoldCap's · ×5 · " .. GC.Util.Colored(GC.Theme.color.green, "+2%"), row.priceNote.text)
    end)

    -- How many (owner, 2026-10-10: ten in the bags, five to sell, and one Post listed all ten).
    describe("how many", function()
      local function typeQuantity(GC, text)
        local box = dock(GC).qtyBox
        box.scripts.OnEditFocusGained(box)
        box.focused = true
        box.text = text
        box.scripts.OnTextChanged(box, true)
        box.scripts.OnEnterPressed(box)
      end
      local function chosen(GC) return GC.SellState.quantityOverrides["commodity:42"] end
      local function listRow(GC)
        for _, row in ipairs(GC.SellUI.rows) do if row.shown and row.kind == "position" then return row end end
      end

      -- How many there are is the stock line's: the dock has no "of 5" of its own (owner, 2026-10-10).
      it("asks how many, with MAX lit while it is all of it", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        local d = dock(GC)
        assert.is_true(d.qtyBoxBg.shown)
        assert.equal("HOW MANY", d.qtyHead.text)
        assert.equal("5", d.qtyBox.text)
        assert.is_nil(d.qtyOf)
        assert.equal("MAX", d.qtyMax.label)
        assert.equal("active", d.qtyMax.variant)
        assert.equal(helper.money("204g25s"), listRow(GC).cells.gross.text) -- 43g x 5, less the 5% cut
      end)

      it("counts the seller's number in the dock, the panel and the row once they give one", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        typeQuantity(GC, "2")
        assert.equal(2, chosen(GC))
        local row = priceRow(GC)
        local d = dock(GC)
        assert.equal("2", d.qtyBox.text)
        assert.matches("GoldCap's · ×2 · ", row.priceNote.text, 1, true)
        assert.equal(helper.money("81g70s"), listRow(GC).cells.gross.text) -- 43g x 2, less the cut
        assert.equal("ghost", d.qtyMax.variant)
        assert.equal(GC.Theme.color.gold[1], d.qtyHead.color[1])
      end)

      it("moves with every keystroke, and does not type over the seller", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        local box = dock(GC).qtyBox
        box.scripts.OnEditFocusGained(box)
        box.focused = true
        box.text = "3"
        box.scripts.OnTextChanged(box, true)
        assert.equal(3, chosen(GC))
        assert.equal("3", box.text)
        assert.equal(helper.money("122g55s"), listRow(GC).cells.gross.text)
      end)

      it("builds the queue again once the number is settled, not on every keystroke", function()
        local GC = load(700, { calls = {} })
        local built, real = 0, GC.SellCompose.Queue
        GC.SellCompose.Queue = function(...) built = built + 1; return real(...) end
        priceRow(GC)
        local box = dock(GC).qtyBox
        box.scripts.OnEditFocusGained(box)
        box.focused = true
        box.text = "3"
        box.scripts.OnTextChanged(box, true)
        assert.equal(0, built)
        box.scripts.OnEnterPressed(box)
        assert.equal(1, built)
        assert.equal(3, chosen(GC))
      end)

      it("gives the number back on MAX", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        typeQuantity(GC, "2")
        priceRow(GC)
        local max = dock(GC).qtyMax
        max.scripts.OnClick(max)
        assert.is_nil(chosen(GC))
        priceRow(GC)
        assert.equal("5", dock(GC).qtyBox.text)
      end)

      it("reads all of it, more than there is, nought or nothing as all of it", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        for _, text in ipairs({ "5", "50", "0", "" }) do
          typeQuantity(GC, "2")
          typeQuantity(GC, text)
          assert.is_nil(chosen(GC), text)
        end
      end)

      -- A post that lands mid-typing moves the dock on: the number belongs to the item it was
      -- typed for, never to the next.
      it("gives up a half-typed number rather than moving it to another item", function()
        local GC = load(700, { calls = {} })
        priceRow(GC)
        local box = dock(GC).qtyBox
        box.scripts.OnEditFocusGained(box)
        box.focused = true
        box.text = "2"
        GC.SellState.dockKey = "commodity:99"
        topRows(GC, {
          { itemID = 99, itemName = "Other", positionKey = "commodity:99", coverage = "UNKNOWN",
            exposureQty = 9, knownQty = 0, knownCost = 0, listedValue = 0,
            bagQty = 9, listedQty = 0, sources = {}, postRecommendation = { unit = 700000 } },
        })
        assert.is_false(box:HasFocus())
        assert.equal("9", box.text)
        assert.same({}, GC.SellState.quantityOverrides)
      end)

      it("does not ask about a single unit", function()
        local GC = load(700, { calls = {} })
        local row = priceRow(GC, { bagQty = 1, exposureQty = 1, knownQty = 1, knownCost = 400000 })
        assert.is_false(dock(GC).qtyBoxBg.shown)
        assert.is_false(dock(GC).qtyMax.shown)
        assert.matches("GoldCap's · ×1 · ", row.priceNote.text, 1, true)
      end)
    end)

    -- The owner's own bug report: WoW: Forever's book carries copper remainders, and the
    -- gold-decimal box showed "0.009" for 90c -- correct arithmetic, unreadable. Only where
    -- GC.Flips.PriceStep() == 1 (C_AuctionHouse.SupportsCopperValues); retail's box, tested
    -- above with no such function, is untouched by this branch.
    it("shows a copper price in coin text on WoW: Forever, not a gold fraction", function()
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      local GC = load(700, { calls = {} })
      priceRow(GC, { postRecommendation = { unit = 90 } })
      assert.equal("90c", dock(GC).priceBox.text)
      _G.C_AuctionHouse = nil
    end)

    it("shows gold, silver and copper together on WoW: Forever, no unit at zero", function()
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      local GC = load(700, { calls = {} })
      priceRow(GC, { postRecommendation = { unit = 12290 } }) -- 1g 22s 90c
      assert.equal("1g22s90c", dock(GC).priceBox.text)
      _G.C_AuctionHouse = nil
    end)

    -- A real commit starts in the box: the focus is what tells the box which item the typing
    -- belongs to, and a commit with no focus behind it records nothing.
    local function typePrice(GC, text)
      local box = dock(GC).priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = text
      box.scripts.OnTextChanged(box, true)
      box.scripts.OnEnterPressed(box)
    end

    -- Asserted through the box the seller looks at, not through the table behind it: what
    -- matters is that the number they typed is the number the dock now shows and posts with.
    it("takes a price the seller types and says it is theirs now", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      -- Above the 40g break-even on purpose: a price under it gets the loss warning instead,
      -- which is its own test below.
      typePrice(GC, "45")
      local after = priceRow(GC)
      assert.equal("45", dock(GC).priceBox.text)
      assert.equal(helper.money("45g"), after.priceFigure.text)
      -- The margin follows the typed price: +2% at GoldCap's 43g, +7% at 45g.
      assert.equal("yours · ×5 · " .. GC.Util.Colored(GC.Theme.color.green, "+7%"), after.priceNote.text)
      assert.equal(GC.Theme.color.gold[1], dock(GC).priceHead.color[1])
    end)

    -- The inverse of the two display tests above: what the seller types on Forever is read as
    -- coin text -- an explicit g/s/c suffix keeps its full copper precision, the one thing this
    -- box can do that Set-Cost above cannot (B2: a bare number is gold everywhere on this tab,
    -- tested next).
    it("accepts a copper price typed into the box on WoW: Forever", function()
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      local GC = load(700, { calls = {} })
      -- knownCost = 0: takes the below-cost warning out of the way, so this test is purely
      -- about whether the typed coin text parses and round-trips, not about PriceRisk.
      priceRow(GC, { postRecommendation = { unit = 12290 }, knownCost = 0 })
      typePrice(GC, "90c")
      local after = priceRow(GC, { postRecommendation = { unit = 12290 }, knownCost = 0 })
      assert.equal("90c", dock(GC).priceBox.text)
      assert.matches("yours", after.priceNote.text, 1, true)
      _G.C_AuctionHouse = nil
    end)

    -- An item (non-commodity) on WoW: Forever posts at whole silver only: the client takes
    -- copper, but a green posted at 1s 10c never went up and its deposit was not taken (owner,
    -- 2026-11-06). Its box reads the same coin text and never shows copper: a floor of 2s 25c
    -- reads 3s, and a copper the seller types comes back as the next whole silver, the price Post
    -- sends, as a typed copper does in retail's box.
    it("keeps an item's price on whole silver on WoW: Forever, typed or not", function()
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      local GC = load(700, { calls = {} })
      local item = { positionKey = "item:42:0:0:0", postRecommendation = { unit = 225 }, knownCost = 0 }
      local row = priceRow(GC, item)
      assert.equal("3s", dock(GC).priceBox.text)
      assert.is_nil(row.priceFigure.text:find("Copper", 1, true))
      typePrice(GC, "1s10c")
      priceRow(GC, item)
      assert.equal("2s", dock(GC).priceBox.text)
      _G.C_AuctionHouse = nil
    end)

    -- B2: a bare number used to mean copper here and gold one control up (Set-Cost) and on
    -- retail's own version of this same box -- the one place on the tab where a typed number
    -- meant a different unit than everywhere else. It now means gold everywhere, the same
    -- parser retail's box already used (dialogGoldPositive); only an explicit suffix reaches
    -- sub-gold precision on Forever.
    it("accepts a bare number typed into the box on WoW: Forever as gold, like everywhere else on this tab", function()
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      local GC = load(700, { calls = {} })
      priceRow(GC, { postRecommendation = { unit = 12290 }, knownCost = 0 })
      typePrice(GC, "150")
      priceRow(GC, { postRecommendation = { unit = 12290 }, knownCost = 0 })
      assert.equal("150g", dock(GC).priceBox.text)
      _G.C_AuctionHouse = nil
    end)

    -- Emptying the box is an answer, not a failure to give one.
    it("hands the decision back to GoldCap when the box is cleared", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      typePrice(GC, "45")
      priceRow(GC)
      typePrice(GC, "  ")
      local after = priceRow(GC)
      assert.equal("43", dock(GC).priceBox.text)
      assert.matches("GoldCap's", after.priceNote.text, 1, true)
    end)

    -- ClearFocus raises OnEditFocusLost, which is bound to the same commit -- so a commit
    -- re-enters itself once by construction. A loop inside the client on a path that spends
    -- gold is not something to leave to luck.
    it("does not re-enter itself when committing clears the focus", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      local box = dock(GC).priceBox
      local clears = 0
      local realClear = box.ClearFocus
      box.ClearFocus = function(self)
        clears = clears + 1
        realClear(self)
        if clears < 5 then box.scripts.OnEditFocusLost(box) end
      end
      typePrice(GC, "45")
      assert.equal(1, clears)
      priceRow(GC)
      assert.equal("45", box.text)
    end)

    -- Reported in-game 2026-08-28: "из-за того, что делается постоянно refresh, цена
    -- сбивается до 40.3 хотя вводил другую". This tab re-renders on its own constantly -- the
    -- quote walk finishes an item, an owned-auction scan lands, a refresh ticks -- and a paint
    -- that stamped the box every time wiped a price typed and not yet committed back to the
    -- recommendation before Enter could ever reach it.
    it("does not type over the seller when the list refreshes under them", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      local box = dock(GC).priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = "45"        -- typed, NOT committed
      box.scripts.OnTextChanged(box, true)

      priceRow(GC)           -- the refresh the player did not ask for
      assert.equal("45", box.text)

      -- And the commit that follows records what was actually typed, not what the paint
      -- would have put back.
      box.scripts.OnEnterPressed(box)
      assert.equal("45", box.text)
      assert.matches("yours", priceRow(GC).priceNote.text, 1, true)
    end)

    -- The other half of the same defect: the dock moves on when a post lands, and the box holding
    -- the cursor then belongs to another item. A price typed for one item must never be committed
    -- against another.
    it("gives up a half-typed price rather than moving it to another item", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      local box = dock(GC).priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = "45"

      GC.SellState.dockKey = "commodity:99"
      topRows(GC, {
        { itemID = 99, itemName = "Other", positionKey = "commodity:99", coverage = "UNKNOWN",
          exposureQty = 1, knownQty = 0, knownCost = 0, listedValue = 0,
          bagQty = 1, listedQty = 0, sources = {}, postRecommendation = { unit = 700000 } },
      })
      assert.is_false(box:HasFocus())
      assert.equal("70", box.text)
      box.scripts.OnEditFocusLost(box) -- the focus the paint took raises this in the client

      -- And nothing was recorded for either item.
      assert.same({}, GC.SellState.priceOverrides)
      priceRow(GC)
      assert.equal("43", box.text)
    end)

    -- Nothing is recorded, and the typo is left where the seller can see and fix it: the box
    -- keeps the cursor rather than silently reverting under them. Escape is the way out.
    it("refuses a price it cannot read rather than recording a nonsense one", function()
      local GC, root = load(700, { calls = {} })
      priceRow(GC)
      typePrice(GC, "not a price")
      local box = dock(GC).priceBox
      assert.equal("not a price", box.text)
      assert.is_true(box:HasFocus())
      assert.equal("Type a price in gold, or clear the box to use GoldCap's", root.status.text)
      assert.same({}, GC.SellState.priceOverrides)

      box.scripts.OnEscapePressed(box)
      assert.equal("43", box.text)
    end)

    -- The keystrokes record as they go, so Escape has to put back what was there (review).
    it("puts back the price and the number that were there when Escape is pressed", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      typePrice(GC, "45")
      priceRow(GC)
      local box = dock(GC).priceBox
      box.scripts.OnEditFocusGained(box)
      box.focused = true
      box.text = "1"
      box.scripts.OnTextChanged(box, true)
      assert.equal(10000, GC.SellState.priceOverrides["commodity:42"]) -- live, as typed
      box.scripts.OnEscapePressed(box)
      assert.equal(450000, GC.SellState.priceOverrides["commodity:42"])
      assert.equal("45", box.text)

      local qty = dock(GC).qtyBox
      qty.scripts.OnEditFocusGained(qty)
      qty.focused = true
      qty.text = "1"
      qty.scripts.OnTextChanged(qty, true)
      qty.scripts.OnEscapePressed(qty)
      assert.is_nil(GC.SellState.quantityOverrides["commodity:42"])
      assert.equal("5", qty.text)
    end)

    -- Clicked into and out of with no keystroke: GoldCap's price stays GoldCap's, and goes on
    -- following the market (review).
    it("records nothing for a box clicked into and out of without typing", function()
      local GC = load(700, { calls = {} })
      priceRow(GC)
      for _, name in ipairs({ "priceBox", "qtyBox" }) do
        local box = dock(GC)[name]
        box.scripts.OnEditFocusGained(box)
        box.focused = true
        box.scripts.OnEditFocusLost(box)
      end
      assert.same({}, GC.SellState.priceOverrides)
      assert.same({}, GC.SellState.quantityOverrides)
      assert.matches("GoldCap's", priceRow(GC).priceNote.text, 1, true)
    end)

    -- Every fill comes from a number already on the screen, so none of them can invent a price.
    it("fills from the book, the market and the cost, and disables a chip with nothing behind it", function()
      local function fill(slot)
        local GC = load(700, { calls = {} })
        local row = priceRow(GC)
        row.priceChips[slot].scripts.OnClick(row.priceChips[slot])
        return dock(GC).priceBox.text
      end
      assert.equal("42.05", fill(2)) -- MATCH: the cheapest ask that is not yours
      assert.equal("42.04", fill(3)) -- UNDERCUT: one silver under it
      assert.equal("50", fill(4))    -- MARKET: the imported market value
      -- COST: the break-even, 2000000 over 5 units and over the 5% cut, up to the silver the
      -- auction house takes. 40 even was what it cost, and listing there lost the cut.
      assert.equal("42.11", fill(5))

      -- No cost basis, no COST chip: the alternative is a chip that fills a cost the addon
      -- does not have.
      local bare = load(700, { calls = {} })
      local row2 = priceRow(bare, { coverage = "UNKNOWN", knownQty = 0, knownCost = 0 })
      assert.is_false(row2.priceChips[5].enabled)
      assert.is_true(row2.priceChips[2].enabled)
      -- Stock that cost nothing has no breakeven either: COST would fill a silver.
      local free = load(700, { calls = {} })
      assert.is_false(priceRow(free, { knownCost = 0 }).priceChips[5].enabled)
    end)

    -- Fix round 1: this arithmetic used a hardcoded 1-silver step, not GC.Flips.PriceStep() --
    -- on WoW: Forever's copper grid, undercutting a 150c ask offered 50c instead of 149c. Route
    -- it through the same step SilverUp/SilverDown already use (Core/Flips.lua), so every price
    -- this drawer can hand back agrees.
    it("undercuts by the auction house's own price step, not a hardcoded silver", function()
      local function underSource(competing, key)
        key = key or "commodity:42"
        local GC = load(700, { calls = {} })
        GC.SellViewModel.Expansion = function()
          return { batches = {}, ownedLots = {}, note = "FIFO allocations",
            book = { rows = {}, levels = 1, totalUnits = 10, widest = 10,
              cheapestCompeting = competing, yourUnit = nil, yourRow = nil } }
        end
        local p = { itemID = 42, itemName = "Ore", positionKey = key, coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 2000000, listedValue = 0,
          bagQty = 5, listedQty = 0, sources = {}, marketValue = 500000,
          postRecommendation = { unit = 430000 } }
        GC.SellUI.expanded = { [key] = true }
        local rows = topRows(GC, { p })
        for _, row in ipairs(rows) do
          if row.kind == "drawer" then return row.priceChips[3].priceSource end
        end
        error("no drawer rendered")
      end

      -- WoW: Forever -- SupportsCopperValues true, a 1-copper step: 150c cheapest ask -> 149c.
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      assert.equal(149, underSource(150))

      -- Retail -- no such function, the same 100-copper step as before: byte-identical.
      _G.C_AuctionHouse = nil
      assert.equal(50, underSource(150))

      -- A competing ask at or below one step still yields no UNDERCUT price, on either grid.
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
      assert.is_nil(underSource(1))

      -- An item steps a whole silver on WoW: Forever too (a green posted at 1s 10c never went
      -- up, owner, 2026-11-06): 99c under an item's 1s ask is a post that silently fails, and
      -- there is no whole silver under it, so UNDERCUT has no price there, as on retail.
      assert.is_nil(underSource(100, "item:42:0:0:0"))
      assert.equal(200, underSource(300, "item:42:0:0:0"))
      assert.equal(99, underSource(100))
      _G.C_AuctionHouse = nil
    end)

    -- The first chip is the way back: it carries no price, it clears the seller's own, and it
    -- is the lit one for as long as the price on screen is GoldCap's.
    it("hands the price back to GoldCap from the GOLDCAP chip, and lights the chip in force", function()
      local GC = load(700, { calls = {} })
      local row = priceRow(GC)
      assert.equal("GOLDCAP", row.priceChips[1].label)
      assert.equal("active", row.priceChips[1].variant)
      assert.equal("ghost", row.priceChips[2].variant)
      local theirs = dock(GC).priceBox.text
      row.priceChips[4].scripts.OnClick(row.priceChips[4]) -- MARKET
      row = priceRow(GC)
      assert.equal("50", dock(GC).priceBox.text)
      assert.equal("active", row.priceChips[4].variant)
      assert.equal("ghost", row.priceChips[1].variant)
      row.priceChips[1].scripts.OnClick(row.priceChips[1])
      row = priceRow(GC)
      assert.equal(theirs, dock(GC).priceBox.text)
      assert.equal("active", row.priceChips[1].variant)
    end)

    -- In the dock beside the price, where there is room for it; at the default width the row and
    -- the totals already say it, and the item's name needs the room.
    it("shows what the post fetches beside the price in a wide dock, by the row's own arithmetic", function()
      local GC = load(900, { calls = {} })
      local _, rows = priceRow(GC)
      local position
      for _, row in ipairs(rows) do if row.shown and row.kind == "position" then position = row end end
      assert.equal("YOU GET", dock(GC).netHead.text)
      assert.equal(position.cells.gross.text, dock(GC).netValue.text)
      assert.is_true(dock(GC).netValue.shown)
      -- And what the price makes over what one cost, as the row's line under YOU GET says it.
      assert.equal(helper.money("204g25s"), dock(GC).netValue.text) -- 43g x 5, less the 5% cut
      assert.equal("+2%", dock(GC).netNote.text) -- 43g less the cut, over 40g paid
      assert.equal(position.grossNote.text, dock(GC).netNote.text)
      assert.same(dock(GC).netNote.color, position.grossNote.color)
      local unknown = load(900, { calls = {} })
      priceRow(unknown, { coverage = "PARTIAL" })
      assert.equal("", dock(unknown).netNote.text)

      local narrow = load(700, { calls = {} })
      priceRow(narrow)
      assert.is_false(dock(narrow).netValue.shown)
    end)

    -- The price of letting the price be typed: the addon says what it would otherwise have
    -- quietly prevented, at the moment of the decision rather than after the gold is gone.
    it("says out loud when the chosen price is under GoldCap's own floor", function()
      local GC = load(700, { calls = {} })
      -- No cost basis, so the floor is the only thing this price is under.
      local row = priceRow(GC, { coverage = "UNKNOWN", knownQty = 0, knownCost = 0,
        postFloor = 450000, postRecommendation = { unit = 300000 } })
      assert.matches("under GoldCap's own floor", row.priceNote.text, 1, true)
      assert.same({ 1, 0, 0, 1 }, row.priceNote.color)
    end)

    -- Below what it cost outranks below the floor: one is a loss, the other is a rule.
    it("leads with the loss when the price is under what the stock cost", function()
      local GC = load(700, { calls = {} })
      local row = priceRow(GC, { postFloor = 450000, postRecommendation = { unit = 300000 } })
      assert.matches("below the " .. helper.money("40g") .. " you paid", row.priceNote.text, 1, true)
      assert.same({ 1, 0, 0, 1 }, row.priceNote.color)
    end)

    -- Over what it cost, under what it cost plus the auction house's 5%: still a loss, and the
    -- line says by how much it has to rise, not that it is under what was paid.
    it("names the breakeven when the price covers what was paid but not the cut", function()
      local GC = load(900, { calls = {} })
      local row = priceRow(GC, { postRecommendation = { unit = 410000 } }) -- paid 40g, breakeven 42g10s
      assert.equal("below the " .. helper.money("42g10s") .. " breakeven", row.priceNote.text)
      assert.same({ 1, 0, 0, 1 }, row.priceNote.color)
      assert.equal(row.priceNote.text, dock(GC).dockSub.text)
      assert.equal("-3%", dock(GC).netNote.text) -- 41g less the cut is 38g95s, under the 40g paid
    end)

    it("draws no price control for a position with nothing in the bags", function()
      local GC = load(700, { calls = {} })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations" }
      end
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 10, listedValue = 0,
          bagQty = 0, listedQty = 0, sources = {} },
      })
      for _, row in ipairs(rows) do assert.not_equal("price", row.kind) end
    end)

    -- UNDERCUT is a rung BELOW the cheapest competing ask, and a silver under an ask of a silver
    -- or less is zero or negative. Zero is truthy in Lua, so the chip enabled itself, stored a
    -- price of 0 as the seller's choice, and the box they had just filled came back empty.
    it("[S16] offers no UNDERCUT rung when there is nothing under the cheapest ask", function()
      local GC = load(700, { calls = {} })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations",
          book = { rows = {}, levels = 1, totalUnits = 3, widest = 3, cheapestCompeting = 100 } }
      end
      local rows = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "UNKNOWN",
          exposureQty = 5, knownQty = 0, knownCost = 0, listedValue = 0, bagQty = 5,
          listedQty = 0, sources = {}, postRecommendation = { unit = 100 } },
      })
      local drawer
      for _, row in ipairs(rows) do if row.kind == "drawer" then drawer = row end end
      assert.is_true(drawer.priceChips[2].enabled) -- MATCH: one silver is a price
      assert.is_false(drawer.priceChips[3].enabled) -- UNDERCUT: zero is not
      assert.is_nil(drawer.priceChips[3].priceSource)
    end)
  end)

  -- The Sell tab has priced against the live order book since it existed and never showed it:
  -- the floor, the recommendation and the depth ahead of your own lot all read `levels`, and
  -- the seller got a price with nothing to say what it was standing on. These drive the real
  -- renderRows, so they cover the rows a player actually sees rather than the model behind
  -- them (spec/sell_book_spec.lua covers that).
  describe("the order book in an expanded row", function()
    local function bookRows(GC, book)
      GC.SellUI.expanded = { ["commodity:42"] = true }
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations", book = book }
      end
      return topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 10, listedValue = 0,
          bagQty = 5, listedQty = 0, sources = {} },
      })
    end

    -- By kind, not by index: the expansion gained the price control ahead of the book, and a
    -- test that counts rows breaks every time a section is added rather than when the thing it
    -- is about changes.
    local function nth(rows, kind, n)
      local seen = 0
      for _, row in ipairs(rows) do
        if row.kind == kind then
          seen = seen + 1
          if seen == (n or 1) then return row end
        end
      end
      error(("no %s row #%d"):format(kind, n or 1))
    end

    local BOOK = {
      levels = 4, totalUnits = 1062, truncated = false, widest = 620, ownUnits = 90,
      cheapestCompeting = 418800, yourUnit = 420400, yourRow = 2,
      rows = {
        { unit = 418800, units = 12, ownerUnits = 0, mine = false, cumulative = 12 },
        { unit = 420500, units = 340, ownerUnits = 0, mine = false, cumulative = 352 },
        { unit = 426000, units = 90, ownerUnits = 90, mine = true, cumulative = 442 },
      },
    }

    -- The head's pooled row is rebound to a list row once the position shuts. Its price control,
    -- what that price fetches and its book are put away by two parts now (Inspector.PutAway,
    -- Book.PutAway); none of them may ride along onto the list row.
    it("puts every panel widget away when the head's pooled row becomes a list row", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations", book = BOOK }
      end
      local function ore(id)
        return { itemID = id, itemName = "Ore", positionKey = "commodity:" .. id, coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 10, listedValue = 0, bagQty = 5, listedQty = 0, sources = {} }
      end
      -- Open whichever position the list draws first: its head is then the second pooled row,
      -- and the second position takes that row once the panel shuts.
      local rows = topRows(GC, { ore(42), ore(43) })
      GC.SellUI.expanded = { [rows[1].position.positionKey] = true }
      GC.SellUI.List.RenderRows()
      local head = rows[2]
      assert.equal("drawer", head.kind)
      assert.is_true(head.drawerBookHead.shown)
      -- The cursor rests on a level when the panel shuts, as it does after a price is clicked.
      local level
      for _, line in ipairs(head.bookLines) do
        if line.hit.shown then level = line break end
      end
      level.hit.scripts.OnEnter(level.hit)
      assert.is_true(level.hover.shown)
      GC.SellUI.expanded = {}
      GC.SellUI.List.RenderRows()
      assert.equal("position", head.kind)
      for _, field in ipairs({ "priceFigure", "priceNote", "chipsBg", "drawerPriceHead", "drawerBookHead",
          "drawerHint", "drawerStand", "drawerFacts", "drawerOwn", "drawerDepth", "drawerQuote" }) do
        assert.is_falsy(head[field].shown, field)
      end
      assert.is_falsy(head.headRules[1].shown)
      for _, chip in ipairs(head.priceChips) do assert.is_falsy(chip.shown) end
      for _, line in ipairs(head.bookLines) do assert.is_falsy(line.price.shown or line.bar.shown) end
      -- Seen in the game 2026-11-22/23: the hover stayed as a band across the card the row became,
      -- and its click stayed under it unseen.
      for _, line in ipairs(head.bookLines) do assert.is_falsy(line.hover.shown or line.hit.shown) end
    end)

    -- The heading and its hint are the drawer's own, not a group row: the whole point of the
    -- panel is that the book sits BESIDE the price it justifies instead of eight rows below it.
    it("heads the book with the price to actually beat, not the cheapest row on screen", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      assert.equal("THE BOOK", drawer.drawerBookHead.text)
      assert.matches("cheapest not yours", drawer.drawerHint.text, 1, true)
      -- How deep the book is follows where the price stands in it, under the levels: beside
      -- the heading there is room for the price to beat and nothing else.
      assert.matches("1062 units", drawer.drawerDepth.text, 1, true)
      assert.matches("4 prices", drawer.drawerDepth.text, 1, true)
      -- The colour key is no longer a sentence in the hint: each level that needs one says it
      -- in a word of its own (see the colouring test below).
      assert.is_nil(drawer.drawerHint.text:find("gold is", 1, true))
    end)

    it("prints each level with its own price and depth, and says where you would stand", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      assert.equal("12", drawer.bookLines[1].qty.text)
      assert.equal("340", drawer.bookLines[2].qty.text)
      assert.is_true(drawer.bookLines[1].qty.shown)
      assert.is_true(drawer.bookLines[1].bar.shown)
      -- Per-level cumulative depth is gone with the level rows -- the panel answers the same
      -- question once, for the price the seller is actually about to list at, rather than four
      -- times for prices they are not.
      assert.matches("stands 2 of 4", drawer.drawerStand.text)
      -- A book shorter than the panel leaves its spare lines put away, never blank-but-shown.
      assert.is_false(drawer.bookLines[4].qty.shown)
      assert.is_false(drawer.bookLines[4].bar.shown)
    end)

    -- Owner, 2026-11-22: a price picked by clicking its level in the book.
    it("sets the price a copper under a clicked level, or on it when the level is yours", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      local key = drawer.position.positionKey
      local first = drawer.bookLines[1].hit
      assert.is_true(first.shown)
      first.scripts.OnClick(first)
      assert.equal(418800 - 1, GC.SellState.priceOverrides[key])
      drawer = nth(bookRows(GC, BOOK), "drawer")
      local own
      for _, line in ipairs(drawer.bookLines) do
        if line.hit.shown and line.hit.mine then own = line.hit end
      end
      own.scripts.OnClick(own)
      assert.equal(426000, GC.SellState.priceOverrides[key])
    end)

    -- Colour carries the two things a seller cannot work out from one recommended number.
    -- Deliberately not a diamond/arrow glyph: the bundled face has neither, and they drew as
    -- empty boxes in game.
    it("colours where your price lands and which levels are already yours", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      local GOLD, WATCH = GC.Theme.color.gold, GC.Theme.color.watch
      assert.same({ GOLD[1], GOLD[2], GOLD[3], 1 }, drawer.bookLines[2].price.color)
      assert.same({ WATCH[1], WATCH[2], WATCH[3], 1 }, drawer.bookLines[3].price.color)
      -- A level that is neither is just a price, in the ordinary foreground.
      local FG = GC.Theme.color.fg
      assert.same({ FG[1], FG[2], FG[3], 1 }, drawer.bookLines[1].price.color)
      -- And in a word, with a wash behind the level: colour alone was a key nobody was given.
      -- No word beside a level -- a word needs a column, and the column cost the book its
      -- width. The line under the book is the key: gold like the landing, and naming the blue.
      assert.is_true(drawer.bookLines[2].wash.shown)
      assert.is_true(drawer.bookLines[3].wash.shown)
      assert.is_false(drawer.bookLines[1].wash.shown)
      assert.is_false(drawer.bookLines[2].tag.shown)
      -- The key to the blue: "yours ×N" in a cell of its own at the right of the line, so the
      -- words beside it can never push it off (final review I1).
      assert.equal("yours ×90", drawer.drawerOwn.text)
      assert.is_true(drawer.drawerOwn.shown)
      assert.is_nil(drawer.drawerStand.text:find("yours", 1, true))
    end)

    -- The depth bars are pills, as drawn: a sliced bar.png, track and fill. A sliced region is
    -- tinted through its vertices -- SetColorTexture on it throws the art away and paints the
    -- square block this replaced -- and may not be narrower than its two end caps.
    it("draws each level's depth as a rounded bar, tinted without losing its art", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      local GOLD, WATCH = GC.Theme.color.gold, GC.Theme.color.watch
      for index = 1, 3 do
        local bar = drawer.bookLines[index].bar
        assert.equal("bar.png", bar.track.texture)
        assert.equal("bar.png", bar.fill.texture)
        assert.is_nil(bar.track.colorTexture)
        assert.is_nil(bar.fill.colorTexture)
      end
      assert.same({ 1, 1, 1, 0.22 }, drawer.bookLines[1].bar.fill.vertexColor)
      assert.same({ GOLD[1], GOLD[2], GOLD[3], 0.8 }, drawer.bookLines[2].bar.fill.vertexColor)
      assert.same({ WATCH[1], WATCH[2], WATCH[3], 0.8 }, drawer.bookLines[3].bar.fill.vertexColor)
      -- 12 units against a widest level of 340 is under six pixels of a 160px bar.
      local caps = drawer.bookLines[1].bar.fill.sliceMargins
      assert.is_true(drawer.bookLines[1].bar.fill.width >= caps[1] + caps[3])
    end)

    -- Rows are pooled and rebound to a different kind on every render, so the drawer's own
    -- widgets have to be put away by whichever kind takes the row next -- and it has more of
    -- them to put away than any other kind.
    it("puts every drawer widget away on a row that stops being a drawer", function()
      local GC = load(620, { calls = {} })
      -- The row OBJECT is captured before the second render, not looked up again after it:
      -- rows are pooled, and a pooled row that goes unused keeps the kind it last carried.
      local reused = nth(bookRows(GC, BOOK), "drawer")
      assert.is_true(reused.bookLines[1].qty.shown)
      assert.is_true(reused.drawerBookHead.shown)
      -- Collapse the expansion AND give the list a second position, so this pooled row is
      -- rebound to a "position" instead of merely dropped: a row that leaves the list is hidden
      -- by the engine along with its children, which would prove nothing about the reset.
      local render = GC.SellUI.List.RenderRows
      GC.SellUI.expanded = {}
      GC.SellState.positions = {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 10, bagQty = 5, listedQty = 0, sources = {} },
        { itemID = 43, itemName = "Bar", positionKey = "commodity:43", coverage = "COMPLETE",
          exposureQty = 5, knownQty = 5, knownCost = 10, bagQty = 5, listedQty = 0, sources = {} },
      }
      render()
      assert.equal("position", reused.kind)
      assert.is_false(reused.bookLines[1].qty.shown)
      assert.is_false(reused.bookLines[1].bar.shown)
      assert.is_false(reused.drawerBookHead.shown)
      assert.is_false(reused.drawerPriceHead.shown)
      assert.is_false(reused.drawerHint.shown)
      assert.is_false(reused.drawerStand.shown)
      assert.is_false(reused.drawerFacts.shown)
    end)

    -- A commodity's book, as the view model now hands it over: the ladder around the seller's
    -- price (cheapest, a gap, the levels under it, the marker, the levels above), walls, and
    -- what stands ahead. See spec/sell_book_spec.lua for how the rows are chosen.
    local LADDER = {
      commodity = true, levels = 20, totalUnits = 9000, truncated = true, widest = 420,
      cheapestCompeting = 101000, yourUnit = 115500, yourRow = 6, ahead = 2321,
      hoursToReach = 6, pastRead = false,
      wallBelow = { unit = 115000, units = 420 }, wallAbove = { unit = 117000, units = 400 },
      rows = {
        { kind = "level", unit = 101000, units = 10, ownerUnits = 0, mine = false },
        { kind = "level", unit = 102000, units = 10, ownerUnits = 0, mine = false },
        { kind = "gap", units = 1100, prices = 11 },
        { kind = "level", unit = 114000, units = 10, ownerUnits = 0, mine = false },
        { kind = "level", unit = 115000, units = 420, ownerUnits = 0, mine = false, wall = true },
        { kind = "yours", unit = 115500, ahead = 2321 },
        { kind = "level", unit = 116000, units = 10, ownerUnits = 0, mine = false },
        { kind = "level", unit = 117000, units = 400, ownerUnits = 0, mine = false, wall = true },
      },
    }

    it("marks your own price at its place in the ladder, with what stands ahead of it", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, LADDER), "drawer")
      local marker = drawer.bookLines[6]
      local GOLD = GC.Theme.color.gold
      assert.equal(helper.money("11g55s"), marker.price.text)
      assert.same({ GOLD[1], GOLD[2], GOLD[3], 1 }, marker.price.color)
      -- The gold price and the wash already say "your price": the words lead with the count, so a
      -- narrow panel or a long language cuts words, never the number (review M1).
      assert.equal("2.3k ahead", marker.note.text)
      assert.is_true(marker.note.shown)
      assert.is_false(marker.qty.shown)
      assert.is_false(marker.bar.shown)
      assert.is_true(marker.wash.shown)
      -- The levels around it are levels, with no note.
      assert.equal("10", drawer.bookLines[4].qty.text)
      assert.is_false(drawer.bookLines[4].note.shown)
    end)

    it("folds the skipped middle of the book into one line", function()
      local GC = load(620, { calls = {} })
      local gap = nth(bookRows(GC, LADDER), "drawer").bookLines[3]
      assert.equal("…", gap.price.text)
      assert.equal("1.1k units in 11 prices", gap.note.text)
      assert.is_false(gap.qty.shown)
      assert.is_false(gap.bar.shown)
    end)

    it("marks a wall with its own colour and a word, and names the walls around your price", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, LADDER), "drawer")
      local RED = GC.Theme.color.red
      local wall = drawer.bookLines[5]
      assert.equal("wall", wall.tag.text)
      assert.is_true(wall.tag.shown)
      assert.same({ RED[1], RED[2], RED[3], 0.8 }, wall.bar.fill.vertexColor)
      assert.is_false(drawer.bookLines[4].tag.shown)
      assert.matches("wall 420 at " .. helper.money("11g50s") .. ": match its price to sell first", drawer.drawerFacts.text, 1, true)
      assert.matches("wall 400 at " .. helper.money("11g70s") .. " behind you", drawer.drawerFacts.text, 1, true)

    end)

    -- Cut at two lines the facts ended "97..." and the client drew the cut text's coins in the
    -- wrong places (owner, 2026-10-11): every line is drawn, and the head grows to hold them.
    it("draws every line of the facts under the book, and the head grows to hold them", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, LADDER), "drawer")
      assert.equal(0, drawer.drawerFacts.maxLines)
      local before = drawer.height
      drawer.drawerFacts.GetStringHeight = function() return 400 end
      GC.SellUI.List.RenderRows()
      drawer = nth(GC.SellUI.rows, "drawer")
      assert.is_true(drawer.height > before)
      assert.is_true(drawer.height >= 400)
    end)

    -- Beside the heading the price to beat read "cheapest not yours 2..." in French, Spanish,
    -- German and Italian: when the two do not fit the panel's line, the price takes a line of
    -- its own under the heading, wrapped, and the book moves down to make room.
    it("puts the price to beat under the heading when the two do not fit one line", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, BOOK), "drawer")
      assert.equal("TOPRIGHT", drawer.drawerHint.points[1].point) -- English fits beside it
      assert.is_false(drawer.drawerHint.wordWrap)
      local y = drawer.bookLines[1].price.points[1].y
      drawer.drawerBookHead.GetUnboundedStringWidth = function() return 70 end
      drawer.drawerHint.GetUnboundedStringWidth = function() return 260 end
      drawer.drawerHint.GetStringHeight = function() return 26 end
      GC.SellUI.List.RenderRows()
      drawer = nth(GC.SellUI.rows, "drawer")
      assert.equal("TOPLEFT", drawer.drawerHint.points[1].point)
      assert.equal("TOPRIGHT", drawer.drawerHint.points[2].point)
      assert.equal(drawer.drawerHint.points[1].y, drawer.drawerHint.points[2].y)
      assert.is_true(drawer.drawerHint.wordWrap)
      assert.equal(y - 32, drawer.bookLines[1].price.points[1].y) -- 26 and 6 of air
    end)

    it("says how long the queue ahead of your price takes at today's pace", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, LADDER), "drawer")
      assert.equal("~6h to reach you", drawer.drawerStand.text)
      -- Nothing of the player's in the book: no key to draw, and the words have the line.
      assert.is_false(drawer.drawerOwn.shown)
      assert.equal(drawer.drawerStand.points[2].relative, drawer)
    end)

    -- Two cells, the words first and "yours ×N" at the right edge, the words ending where the key
    -- begins: at 1.3 in German the one run-on line lost the count and the key (final review I1).
    -- The count is every unit of the player's the book read, not only the levels drawn (M6).
    it("keeps yours ×N in its own cell beside the words, counting every level read", function()
      local GC = load(620, { calls = {} })
      local book = {}
      for k, v in pairs(LADDER) do book[k] = v end
      book.ownUnits = 3000
      local drawer = nth(bookRows(GC, book), "drawer")
      assert.equal("~6h to reach you", drawer.drawerStand.text)
      assert.equal("yours ×3.0k", drawer.drawerOwn.text)
      assert.is_true(drawer.drawerOwn.shown)
      assert.equal(1, drawer.drawerOwn.maxLines)
      assert.equal(drawer.drawerOwn, drawer.drawerStand.points[2].relative)
      local WATCH = GC.Theme.color.watch
      assert.same({ WATCH[1], WATCH[2], WATCH[3], 1 }, drawer.drawerOwn.color)
    end)

    -- The word is measured where the client can: its tag, and the bar after it, are as wide as
    -- the word drawn, in any language at any scale (final review I2).
    it("sizes a wall's word to the word itself", function()
      local GC = load(620, { calls = {} })
      local drawer = nth(bookRows(GC, LADDER), "drawer")
      for _, line in ipairs(drawer.bookLines) do
        function line.tag:GetUnboundedStringWidth() return #(self.text or "") * 9.2 end
      end
      GC.SellUI.List.RenderRows()
      drawer = nth(GC.SellUI.rows, "drawer")
      local wall = drawer.bookLines[5]
      assert.equal(40, wall.tag.width) -- ceil(36.8) + 3 of air
      assert.equal(40, wall.bar.fill.points[1].x)
    end)

    -- "clears in" is your own units after the queue ahead, from the book's same pace -- never the
    -- listed-lot outlook, which for bag stock left the queue out and said ~1h beside ~6h (I1).
    it("says clears in from the book's own pace, after the queue ahead of you", function()
      local GC = load(620, { calls = {} })
      local book = {}
      for k, v in pairs(LADDER) do book[k] = v end
      book.clearsHours = 6.4
      GC.SellUI.expanded = { ["commodity:42"] = true }
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations", book = book, sold = 9867, days = 0.03,
          ahead = 2321 }
      end
      local drawer = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "COMPLETE", exposureQty = 5, knownQty = 5, knownCost = 10, listedValue = 0, bagQty = 5,
        listedQty = 0, sources = {} } }), "drawer")
      assert.matches("clears in ~6h", drawer.drawerFacts.text, 1, true)
      assert.is_nil(drawer.drawerFacts.text:find("clears in ~1h", 1, true))
      -- The walls come after the sales figure, never ahead of it: the two lines may cut a wall,
      -- not the pace the time under the book is measured by (review M2).
      local facts = drawer.drawerFacts.text
      assert.is_true(facts:find("sells", 1, true) < facts:find("wall", 1, true), facts)
      -- One count: with THE BOOK's marker drawn, the listed lot's own "N ahead of you" is not
      -- said beside a time that is about the post price (review N2).
      assert.is_nil(facts:find("ahead of you", 1, true), facts)
    end)

    -- Owner's WoW: Forever screen (2026-11-25): Embossed Plate Bracers of the Defender listed at
    -- 2g24s, the cheapest level of THE BOOK and drawn as theirs, none in the bags. The line under
    -- the book said "your price is above every level shown", and the facts "0 ahead of you".
    describe("a listed lot with no price to post", function()
      local KEY = "item:9972:42:14333:0"
      local function drawerFor(GC, levels, over)
        local rows = {}
        for i, level in ipairs(levels) do
          local own = level.ownerItem and level.quantity or 0
          rows[i] = { kind = "level", unit = level.unitPrice, units = level.quantity, ownerUnits = own, mine = own > 0 }
        end
        local book = { levels = #levels, totalUnits = #levels, truncated = false, widest = 1, ownUnits = 1,
          commodity = false, rows = rows }
        for k, v in pairs(over or {}) do book[k] = v end
        GC.SellUI.expanded = { [KEY] = true }
        GC.SellViewModel.Expansion = function()
          return { batches = {}, ownedLots = {}, note = "FIFO allocations", book = book, ahead = 0, sold = 2 }
        end
        local lot = { itemID = 9972, itemName = "Embossed Plate Bracers of the Defender", positionKey = KEY,
          coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 4070, bagQty = 0, listedQty = 1,
          listedValue = 22400, sources = {}, levels = levels }
        return nth(topRows(GC, { lot }, "listed"), "drawer")
      end

      it("says the lot is first in line, once, when nobody else is at its price", function()
        local GC = load(620, { calls = {} })
        local drawer = drawerFor(GC, { { unitPrice = 22400, quantity = 1, ownerItem = true },
          { unitPrice = 23000, quantity = 1 } })
        assert.equal("first in line", drawer.drawerStand.text)
        assert.same({ 0, 1, 0, 1 }, drawer.drawerStand.color)
        assert.is_nil(drawer.drawerFacts.text:find("ahead of you", 1, true), drawer.drawerFacts.text)
      end)

      it("says the lot is tied with a rival's at its price, and how far back it stands past cheaper ones", function()
        local GC = load(620, { calls = {} })
        local drawer = drawerFor(GC, { { unitPrice = 22400, quantity = 1 },
          { unitPrice = 22400, quantity = 1, ownerItem = true } })
        assert.equal("tied with 1", drawer.drawerStand.text)
        local WATCH = GC.Theme.color.watch
        assert.same({ WATCH[1], WATCH[2], WATCH[3], 1 }, drawer.drawerStand.color)
        drawer = drawerFor(GC, { { unitPrice = 21000, quantity = 3 }, { unitPrice = 22400, quantity = 1, ownerItem = true } })
        assert.equal("3 ahead", drawer.drawerStand.text)
      end)

      it("keeps the words for a price above the book to a price that really is", function()
        local GC = load(620, { calls = {} })
        local drawer = drawerFor(GC, { { unitPrice = 22400, quantity = 1, ownerItem = true } }, { yourUnit = 30000 })
        assert.equal("your price is above every level shown", drawer.drawerStand.text)
        -- The listed lot's place goes to the facts then, in the row's own words.
        assert.matches("first in line", drawer.drawerFacts.text, 1, true)
      end)
    end)

    -- "clears in" and a lot's "N ahead of you" go through the string layer like the rest of the
    -- line: a German panel read "~6 Std. bis du dran bist" beside English (review N8).
    it("says clears in in the panel's language", function()
      local GC = load(620, { calls = {} })
      local german = { ["clears in ~%dh"] = "weg in ~%d Std.", ["%d ahead of you"] = "%d vor dir" }
      GC.L = setmetatable({}, { __index = function(_, key) return german[key] or key end })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      GC.SellViewModel.Expansion = function()
        return { batches = {}, ownedLots = {}, note = "FIFO allocations", sold = 9867, days = 0.03, ahead = 12 }
      end
      local drawer = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "COMPLETE", exposureQty = 5, knownQty = 5, knownCost = 10, listedValue = 0, bagQty = 5,
        listedQty = 0, sources = {} } }), "drawer")
      assert.matches("weg in ~1 Std.", drawer.drawerFacts.text, 1, true)
      assert.matches("12 vor dir", drawer.drawerFacts.text, 1, true)
    end)

    -- The rest of the same foot: the market price, the quote's state and age, and the line said
    -- when there are no facts at all (review NM-D: "weg in ~1 Std." beside "fresh · age 12s").
    it("says the whole drawer foot in the panel's language", function()
      local GC = load(620, { calls = {} })
      local german = { ["market %s"] = "Markt %s", ["fresh"] = "aktuell", ["stale"] = "veraltet",
        ["age %ss"] = "vor %ss" }
      GC.L = setmetatable({}, { __index = function(_, key) return german[key] or key end })
      GC.SellViewModel.Expansion = function(position)
        return { note = "FIFO allocations", batches = {}, ownedLots = {},
          displayMarketUnit = position.displayMarketUnit, quoteAge = position.quoteAge,
          marketState = position.marketState, marketFresh = position.marketFresh,
          marketStale = position.marketStale }
      end
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local drawer = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, sources = {},
        displayMarketUnit = 150, freshMarketUnit = 150, quoteAge = 3,
        marketState = "fresh", marketFresh = true, marketStale = false, status = "UNLISTED" } }), "drawer")
      assert.equal("Markt 150", drawer.drawerFacts.text)
      assert.equal("aktuell · vor 3s", drawer.drawerQuote.text)
    end)

    -- Right after a full scan the last live quote is old, and a red "stale" read as an error
    -- (WoW: Forever, 2026-09-26): the label now says its age, dim, like the fresh case.
    it("says how old the last live price is, dim, instead of a red 'stale'", function()
      local GC = load(620, { calls = {} })
      GC.SellViewModel.Expansion = function(position)
        return { note = "FIFO allocations", batches = {}, ownedLots = {},
          displayMarketUnit = position.displayMarketUnit, quoteAge = position.quoteAge,
          marketState = position.marketState, marketFresh = position.marketFresh,
          marketStale = position.marketStale }
      end
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local drawer = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, sources = {},
        displayMarketUnit = 150, freshMarketUnit = nil, quoteAge = 188,
        marketState = "stale", marketFresh = false, marketStale = true, status = "UNLISTED" } }), "drawer")
      assert.equal("last live price 3m ago", drawer.drawerQuote.text)
      assert.same({ .5, .5, .5, 1 }, drawer.drawerQuote.color)
    end)

    -- Final review m10: the age inside that line is the panel's language too, not "3m".
    it("says how old the last live price is in the panel's language, units included", function()
      local GC = load(620, { calls = {} })
      local german = { ["last live price %s ago"] = "letzter Live-Preis vor %s", ["%dm"] = "%d Min." }
      GC.L = setmetatable({}, { __index = function(_, key) return german[key] or key end })
      GC.SellViewModel.Expansion = function(position)
        return { note = "FIFO allocations", batches = {}, ownedLots = {},
          displayMarketUnit = position.displayMarketUnit, quoteAge = position.quoteAge,
          marketState = position.marketState, marketFresh = position.marketFresh,
          marketStale = position.marketStale }
      end
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local drawer = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, sources = {},
        displayMarketUnit = 150, freshMarketUnit = nil, quoteAge = 188,
        marketState = "stale", marketFresh = false, marketStale = true, status = "UNLISTED" } }), "drawer")
      assert.equal("letzter Live-Preis vor 3 Min.", drawer.drawerQuote.text)
    end)

    it("says the empty foot in the panel's language", function()
      local GC = load(620, { calls = {} })
      local german = { ["not priced: nothing on hand to sell"] = "kein Preis — nichts zum Verkaufen vorrätig",
        ["no live quote yet, pricing…"] = "noch kein Live-Kurs — Preis wird ermittelt…" }
      GC.L = setmetatable({}, { __index = function(_, key) return german[key] or key end })
      GC.SellUI.expanded = { ["commodity:42"] = true }
      local empty = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "PARTIAL", exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
        bagQty = 0, listedQty = 0, sources = {} } }), "drawer")
      assert.equal("kein Preis — nichts zum Verkaufen vorrätig", empty.drawerFacts.text)
      local pricing = nth(topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        coverage = "PARTIAL", exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 0,
        bagQty = 3, listedQty = 0, sources = {} } }), "drawer")
      assert.equal("noch kein Live-Kurs — Preis wird ermittelt…", pricing.drawerFacts.text)
    end)

    it("says a price past the levels read has at least that many ahead, and no time", function()
      local GC = load(620, { calls = {} })
      local past = {}
      for k, v in pairs(LADDER) do past[k] = v end
      past.pastRead, past.levels, past.totalUnits, past.hoursToReach, past.ahead = true, 100, 5605, nil, 5100
      past.rows = { { kind = "level", unit = 101000, units = 10, ownerUnits = 0, mine = false },
        { kind = "yours", unit = 999999, ahead = 5100, pastRead = true } }
      past.yourRow = 2
      local drawer = nth(bookRows(GC, past), "drawer")
      assert.equal("5.1k+ ahead", drawer.bookLines[2].note.text)
      -- One number: the marker's, which leaves the player's own units out (review M4).
      assert.equal("5.1k+, 100 prices read", drawer.drawerStand.text)
      assert.is_nil(drawer.drawerStand.text:find("to reach you", 1, true))
    end)

    it("draws no book section at all when the addon has no live book", function()
      local GC = load(620, { calls = {} })
      local rows = bookRows(GC, nil)
      for _, row in ipairs(rows) do
        if row.sectionLabel and row.sectionLabel.text == "THE BOOK" then
          error("a book section was rendered with no book behind it")
        end
      end
    end)
  end)

  -- WoW: Forever's last 7 days on a TO POST row (UI/ForeverWeek_Camelot.lua, its TOC's alone).
  describe("the week's columns", function()
    local ORE = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 5,
      knownQty = 5, knownCost = 10, listedValue = 0, bagQty = 5, listedQty = 0, sources = {},
      postRecommendation = { unit = 100 } }
    local BLADE = { itemID = 43, itemName = "Blade", positionKey = "item:43", coverage = "COMPLETE", exposureQty = 1,
      knownQty = 1, knownCost = 10, listedValue = 0, bagQty = 1, listedQty = 0, sources = {},
      postRecommendation = { unit = 100 } }
    local known

    local function forever(width)
      known = true
      local GC = load(width, { calls = {}, theme = {
        Solid = function(parent, layer, c)
          local t = region("Texture", parent)
          t.layer, t.colorTexture = layer, { c[1], c[2], c[3], c[4] or 1 }
          return t
        end,
      } })
      GC.Data = GC.Data or {}
      GC.Data.ForeverWeekKnown = function() return known end
      GC.Data.ForeverWeek = function(itemID)
        return itemID == 42 and { lastDay = 20806, prices = { 150, 50, nil, 100, 120, 90, 80 } } or nil
      end
      helper.loadModule("UI/Kit/Tokens.lua", GC)
      helper.loadModule("Core/ForeverWeek.lua", GC)
      helper.loadModule("UI/ForeverWeek_Camelot.lua", GC)
      return GC
    end

    local function rowOf(GC, itemID)
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown and row.kind == "position" and row.position.itemID == itemID then return row end
      end
    end

    it("draws them against the price Post would ask, all in one quiet colour", function()
      local GC = forever(900)
      local _, container = topRows(GC, { ORE, BLADE })
      assert.is_true(container.header.cells.week.shown)
      assert.equal("7 DAYS", container.header.cells.week.text)
      local row = rowOf(GC, 42)
      assert.is_true(row.week.shown)
      local quiet = GC.Kit.Tokens.color.text3
      for i = 1, 7 do
        assert.equal(i ~= 3, row.week.bars[i].shown)
        if i ~= 3 then assert.same({ quiet[1], quiet[2], quiet[3], 0.9 }, row.week.bars[i].colorTexture) end
      end
      local ups = row.week.bars[1].points
      assert.equal("BOTTOMLEFT", ups[#ups].point) -- 150 over 100
      local downs = row.week.bars[2].points
      assert.equal("TOPLEFT", downs[#downs].point) -- 50 under it
      -- An item with no week has an empty cell.
      local blade = rowOf(GC, 43)
      assert.is_true(blade.week == nil or not blade.week.shown)
      assert.equal("", blade.cells.week.text)
    end)

    it("leaves none on a pooled row another item takes", function()
      local GC = forever(900)
      topRows(GC, { ORE })
      local row = rowOf(GC, 42)
      topRows(GC, { BLADE })
      assert.equal(row, rowOf(GC, 43))
      assert.is_false(row.week.shown)
    end)

    it("is not on MY LOTS, nor left there by a row TO POST drew it on", function()
      local GC = forever(900)
      topRows(GC, { ORE })
      local lot = {}
      for k, v in pairs(ORE) do lot[k] = v end
      lot.bagQty, lot.listedQty, lot.listedValue, lot.ownedLots = 0, 5, 500, {}
      local rows, container = topRows(GC, { lot }, "listed")
      assert.is_false(container.header.cells.week.shown)
      for _, row in ipairs(rows) do assert.is_true(row.week == nil or not row.week.shown) end
    end)

    -- 600 is the list in a window nobody has resized, 520 in the narrowest there is.
    it("is there in the default window, and gives its place up before it squeezes the item's name", function()
      local GC = forever(600)
      local _, container = topRows(GC, { ORE })
      assert.is_true(container.header.cells.week.shown)
      assert.is_true(rowOf(GC, 42).week.shown)
      GC = forever(520)
      _, container = topRows(GC, { ORE })
      assert.is_false(container.header.cells.week.shown)
      assert.is_false(rowOf(GC, 42).week.shown)
      assert.is_true(container.header.cells.gross.shown)
      assert.is_true(container.header.cells.price.shown)
    end)

    it("takes no place while the payload carries no week", function()
      local GC = forever(900)
      known = false
      local _, container = topRows(GC, { BLADE })
      assert.is_false(container.header.cells.week.shown)
    end)

    it("is not there at all on retail, at any width", function()
      for _, width in ipairs({ 620, 900, 1400 }) do
        local GC = load(width, { calls = {} })
        local _, container = topRows(GC, { ORE })
        assert.is_false(container.header.cells.week.shown)
        assert.is_nil(rowOf(GC, 42).week)
        assert.equal(container.header.cells.price, container.header.cells.item.points[2].relative)
      end
    end)
  end)

  -- The column sets got SHORTER when they got split by deck, and that is what finally bought
  -- the room: four columns whose translated headings ran into one another on the row ("РИНОК /
  -- ШТ ПРИБУТОК / ШТ ЩО РОБИТИ", seen in game) became three whose headings are one word each.
  -- Nothing is shed at any width this addon supports -- the shed lists exist for a window
  -- narrower than the resize floor, not for the ordinary case.
  it("carries its whole deck at every supported width", function()
    local record = { calls = {} }
    -- 520 is the content width at the 640px resize FLOOR, the narrowest a player can get to.
    for _, width in ipairs({ 520, 600, 666, 1100 }) do
      local GC = load(width, record)
      local _, container = topRows(GC, {})
      local header
      header = container.header
      assert.is_true(header.cells.gross.shown, ("gross hidden at %d"):format(width))
      assert.is_true(header.cells.price.shown, ("price hidden at %d"):format(width))
      -- MARGIN is the line under YOU GET now, not a column of its own.
      assert.is_nil(header.cells.margin)
      -- The four the drawer took over are off the row on this deck, at every width.
      assert.is_false(header.cells.cost.shown)
      assert.is_false(header.cells.market.shown)
      assert.is_false(header.cells.profit.shown)
      assert.is_false(header.cells.status.shown)
    end

    local GC = load(600, record)
    local _, container = topRows(GC, {})
    local header
    header = container.header
    assert.is_nil(header.cells.queue)
    -- Right to left: the button, what the stack fetches, the price it fetches it at, the name.
    assert.is_nil(header.cells.expand)
    assert.equal(header, header.cells.action.points[1].relative)
    assert.equal(header.cells.action, header.cells.gross.points[1].relative)
    assert.equal(header.cells.gross, header.cells.price.points[1].relative)
    assert.equal(header.cells.price, header.cells.item.points[2].relative)

    -- The other deck carries a different set AND different words for one of the same columns:
    -- MARKET / UNIT is "the cheapest ask that is not mine" while you are choosing a price, and
    -- "who is standing under my lot" once it is posted.
    local listedDeck = load(600, record)
    local _, listedContainer = topRows(listedDeck, {}, "listed")
    local listedHeader
    listedHeader = listedContainer.header
    -- "Who is under me" is the line under YOUR PRICE on this deck, in units; the column that
    -- carried a bare price under that heading is gone from it.
    assert.is_true(listedHeader.cells.listed.shown)
    assert.is_true(listedHeader.cells.price.shown)
    assert.is_false(listedHeader.cells.market.shown)
    assert.is_false(listedHeader.cells.gross.shown)
    assert.equal("YOUR PRICE", listedHeader.cells.price.text)
    assert.equal("PRICE / UNIT", header.cells.price.text)
    -- What the lots bring in, under the word the post deck uses for the same figure.
    assert.equal("YOU GET", listedHeader.cells.listed.text)
  end)

  -- The complaint this answers, in the owner's words: "список постоянно прыгает, когда
  -- обновляется, трудно работать вначале". The pricing walk answers one item at a time, and
  -- until now every answer re-ranked a row out from under the cursor.
  it("does not move a row when a background render lands a price on it", function()
    local GC = load(700, { calls = {} })
    local render = GC.SellUI.List.RenderRows
    local slow = { itemID = 42, itemName = "Slow", positionKey = "commodity:42",
      coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 10,
      bagQty = 10, listedQty = 0, sources = {} }
    local priced = { itemID = 43, itemName = "Priced", positionKey = "commodity:43",
      coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 10,
      bagQty = 10, listedQty = 0, sources = {}, freshMarketUnit = 500 }
    GC.SellState.positions = { slow, priced }
    render()

    local function order()
      local out = {}
      for _, row in ipairs(GC.SellUI.rows) do
        if row.IsShown and row:IsShown() and row.kind == "position" then
          out[#out + 1] = row.position.itemID
        end
      end
      return out
    end
    -- Priced first: that is the order the list settles on.
    assert.same({ 43, 42 }, order())

    -- The walk answers for the other one, and it is worth more. Order() alone would now put it
    -- first -- which is precisely the jump.
    slow.freshMarketUnit = 9000
    render()
    assert.same({ 43, 42 }, order())

    -- A stack looted mid-session lands at the BOTTOM rather than shouldering in above rows the
    -- player is working down, however valuable it is.
    local looted = { itemID = 44, itemName = "Looted", positionKey = "commodity:44",
      coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 10,
      bagQty = 10, listedQty = 0, sources = {}, freshMarketUnit = 99999 }
    GC.SellState.positions = { slow, priced, looted }
    render()
    assert.same({ 43, 42, 44 }, order())
  end)

  it("keeps every fixed-width Sell cell on one line", function()
    local GC = load(620, { calls = {} })
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 5, listedValue = 168898, sources = {}, status = "LISTED" },
    })
    local header
    header = container.header
    for _, key in ipairs({ "cost", "listed", "market", "profit", "status" }) do
      assert.is_false(header.cells[key].wordWrap, key)
      assert.is_false(rows[1].cells[key].wordWrap, key)
    end
  end)

  -- The action button gets its own column, and `status` keeps saying what is wrong or what to
  -- do. Drawing the button over `status` is what used to erase that sentence.
  it("keeps the row action in its own column beside the advice text", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      -- listedQty is part of the shape Build actually produces for a listed position; the
      -- fixture originally omitted it and silently modelled a stockless ghost instead.
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42",
        coverage = "PARTIAL", exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 20,
        listedQty = 1, sources = {} },
    }, "listed")
    -- MY LOTS opens on a section heading: rows[1] is it, rows[2] the position.
    assert.equal("section", rows[1].kind)
    assert.equal("Set cost", rows[2].action.label)
    assert.equal("Cost unknown for 2 of 5", rows[2].cells.status.text)
    assert.equal("CENTER", rows[2].action.points[1].point)
    assert.equal(rows[2].cells.action, rows[2].action.points[1].relative)
    assert.equal("CENTER", rows[2].action.points[1].relativePoint)
  end)

  -- M11: Theme.Button(parent, variant, rounded) silently falls back to square on an unknown
  -- `rounded` key, and until now every Sell spec fake ignored the 3rd argument entirely -- so
  -- nothing here ever proved a real caller actually asked for the rounded kit.
  it("builds every toolbar control and the row action in the rounded kit", function()
    local GC = load(620, { calls = {} })
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {} },
    })
    assert.equal("plaque", container.queueButton.rounded)
    assert.equal("plaque", container.refreshButton.rounded)
    assert.equal("plaque", container.cancelButton.rounded)
    assert.equal("badge", container.filterButtons.ready.rounded)
    assert.equal("badge", container.filterButtons.nocost.rounded)
    -- The deck switch is a plaque like the other primary controls, not a badge like the chips:
    -- it selects the JOB, the chips only narrow it.
    assert.equal("plaque", container.deckButtons.post.rounded)
    assert.equal("plaque", container.deckButtons.listed.rounded)
    -- One segmented switch (the design's): the deck on screen lit, the other bare in the track.
    assert.equal("active", container.deckButtons.post.variant)
    assert.equal("segment", container.deckButtons.listed.variant)
    assert.is_not_nil(container.deckTrack)
    assert.equal("badge", rows[1].action.rounded)
  end)

  -- The owner's rule: nothing on a row is cut short with "…". A name too long for its box wraps
  -- and the card grows to hold it, the name and its stock line centred together.
  it("grows a position's card to hold a name that wraps, and keeps the rest at 56", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Handwraps of Flowing Thought", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
      { itemID = 43, itemName = "Ore", positionKey = "commodity:43", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    -- What the client measures at the width the anchors give: two lines of name, one of stock.
    rows[1].cells.item.GetStringHeight = function() return 31 end
    rows[1].itemStock.GetStringHeight = function() return 13 end
    rows[2].cells.item.GetStringHeight = function() return 16 end
    rows[2].itemStock.GetStringHeight = function() return 13 end
    GC.SellUI.List.RenderRows()
    assert.equal(66, rows[1].height) -- 31 + 2 + 13, 8 above and below, 4 between cards
    assert.equal(23, rows[1].cells.item.points[1].y) -- the pair's top, half of 46 above the middle
    assert.equal(56, rows[2].height)
    assert.equal(66, rows[2].points[1].y * -1) -- the second card starts where the first one ends
    assert.is_true(rows[1].cardRing.shown)
  end)

  -- A bevel skin frames the item panel and the dock in its bevel (Theme.PanelBevel), the panel's in
  -- place of its ring; a skin without one keeps the ring.
  it("frames the item panel and the dock in the skin's bevel, the panel's in place of its ring", function()
    local asked = {}
    local function bevel(parent, which, over)
      local t = region("Texture", parent)
      t:SetAllPoints(over)
      asked[#asked + 1] = which
      return t
    end
    local GC = load(620, { calls = {}, theme = { PanelBevel = bevel } })
    local container = GC.SellUI.container
    assert.same({ "dock", "panel" }, asked)
    assert.equal(container.inspector, container.inspector.bevel.allPoints)
    assert.equal(container.dockFill, container.dockBevel.allPoints)
    local rings = 0
    for _, t in ipairs(container.inspector.children) do if t.texture == "ring.png" then rings = rings + 1 end end
    assert.equal(0, rings)
    local plain = load(620, { calls = {}, theme = { PanelBevel = function() return nil end } })
    assert.is_nil(plain.SellUI.container.inspector.bevel)
    assert.is_nil(plain.SellUI.container.dockBevel)
    rings = 0
    for _, t in ipairs(plain.SellUI.container.inspector.children) do if t.texture == "ring.png" then rings = rings + 1 end end
    assert.equal(1, rings)
  end)

  -- The panel's head says which item it is: a long name wraps and the head grows to hold it.
  it("grows the panel's head to hold a name that wraps, and the body starts under it", function()
    local GC = load(620, { calls = {} })
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Handwraps of Flowing Thought", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
        listedQty = 0, sources = {}, status = "UNLISTED" },
    })
    local inspector = container.inspector
    inspector.name.GetStringHeight = function() return 39 end -- two lines
    inspector.stock.GetStringHeight = function() return 13 end
    rows[1].scripts.OnClick(rows[1])
    assert.is_true(inspector.shown)
    assert.equal("TOPRIGHT", inspector.name.points[2].point)
    assert.equal(inspector.name, inspector.stock.points[1].relative)
    assert.equal(-78, inspector.detailScroll.points[1].y) -- 12 + 39 + 4 + 13 + 10
  end)

  it("uses the header's ordered cell chain for real rows and sizes expansion scroll content", function()
    local function assertRow(width)
      local GC = load(width, { calls = {} })
      GC.SellViewModel.Expansion = function()
        return { note = "FIFO allocations", batches = { { source = "goldcap", remainingQty = 1 } },
          ownedLots = { { auctionID = 7, quantity = 1, unitPrice = 10 } } }
      end
      local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 1,
        knownQty = 1, knownCost = 5, listedValue = 10, sources = {}, status = "LISTED" }
      local rows, container = topRows(GC, { p })
      local header
      header = container.header
      local row = rows[1]
      -- The posting deck's own three, at every width: what the stack fetches, at what price,
      -- and how that compares with what it cost. What you paid is on the stock line under the
      -- name now -- it used to be a column that got dropped before the window even left its
      -- default size.
      assert.is_true(row.cells.gross.shown)
      assert.is_true(row.cells.price.shown)
      -- The margin rides under YOU GET and the queue standing under the price, each on the
      -- row's second line, so neither costs a column.
      assert.is_nil(row.cells.margin)
      assert.is_true(row.grossNote.shown)
      assert.is_true(row.priceStand.shown)
      assert.is_false(row.cells.cost.shown)
      assert.is_false(row.cells.status.shown)
      assert.is_nil(row.cells.queue)
      assert.equal(row, row.cells.action.points[1].relative)
      -- The button stands clear of the card's right edge, and the header's column with it.
      assert.equal(-10, row.cells.action.points[1].x)
      -- Each shown column anchors to the one on its right, right to left.
      local chain = { "price", "gross", "action" }
      for i = 1, #chain - 1 do
        assert.equal(row.cells[chain[i + 1]], row.cells[chain[i]].points[1].relative,
          chain[i] .. " does not anchor to " .. chain[i + 1])
      end
      assert.equal(row.cells.price, row.cells.item.points[2].relative)
      -- A position's two figures sit in the upper half, their second lines in the lower one.
      -- Offsets are relative to the neighbour a cell hangs off, so a lifted neighbour must not
      -- lift it a second time: YOU GET rises 10 off the button, the price 0 off YOU GET.
      assert.equal(10, row.cells.gross.points[1].y)
      assert.equal(0, row.cells.price.points[1].y)
      -- The name hangs from its top edge and the stock line from the name's bottom, so either
      -- can wrap without running into the other.
      assert.equal("TOPRIGHT", row.cells.item.points[2].point)
      assert.equal(0, row.cells.item.points[2].y)
      assert.equal(row.cells.item, row.itemStock.points[1].relative)
      assert.equal("BOTTOMLEFT", row.itemStock.points[1].relativePoint)
      assert.equal(-2, row.itemStock.points[2].y)
      -- A position is a 56px card pitch whatever the list's slot pitch, with a button to match.
      assert.equal(56, row.height)
      assert.equal(24, row.action.height)
      assert.equal(row.cells.price, row.priceStand.points[1].relative)
      assert.equal(row.cells.gross, row.grossNote.points[1].relative)
      assert.equal(header, header.cells.action.points[1].relative)
      assert.equal(-10, header.cells.action.points[1].x)
      assert.equal(0, header.cells.price.points[1].y)
      rows[1].scripts.OnClick(rows[1])
      local content = GC.SellUI.content
      local detailContent = GC.SellUI.detailContent
      -- An open position's detail is drawn in the side panel. From 880 up the panel has a
      -- column of its own and the list gives up the panel's width and the gap; under that it
      -- lies over the list as a sheet and the list keeps every pixel.
      assert.equal(width >= 880 and width - 340 - 28 or width, content.width)
      assert.is_true(container.inspector.shown)
      -- The list does not grow by a single row when a position opens -- that is the point.
      assert.equal(56, content.height)
      -- Eleven slots in the panel: a seven-slot head (this position has nothing in the bags, so
      -- no price control, and no book, so no room kept for its levels), the auction-house
      -- heading, its lot, the purchase heading and its batch. A scroll child sized by entry
      -- COUNT would clip the head by six rows' worth.
      assert.equal(11 * 24, detailContent.height)
      for index = 2, 6 do assert.equal(detailContent, rows[index].parent, "row " .. index) end
      assert.equal(content, rows[1].parent)
      assert.equal("drawer", rows[2].kind)
      assert.equal("group", rows[3].kind)
      assert.matches("^ON THE AUCTION HOUSE", rows[3].sectionLabel.text)
      assert.equal("lot", rows[4].kind)
      assert.equal("group", rows[5].kind)
      assert.matches("^WHAT YOU PAID", rows[5].sectionLabel.text)
      assert.equal("batch", rows[6].kind)
    end
    -- Same three columns at all three widths: the deck's set is short enough that the window
    -- never has to give one of them up.
    assertRow(1100)
    assertRow(620)
    assertRow(600)
  end)

  it("opens Set cost for listed partial and unknown orphan positions", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42",
        coverage = "PARTIAL", exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 20, sources = {} },
      { itemID = 7, itemName = "Odd", positionKey = "item:7:1:0:0", scopeKey = "eu\1A-R\1item:7:1:0:0",
        coverage = "UNKNOWN", exposureQty = 1, knownQty = 0, knownCost = 0, listedValue = 10, sources = {} },
    })
    assert.equal("Set cost", rows[1].action.label)
    rows[1].action.scripts.OnClick()
    assert.is_true(container.costDialog.shown)
    assert.equal(2, container.costDialog.maximum)
    -- Which item, and the default quantity: both used to be missing/wrong. The dialog was
    -- anonymous (no header said which position it was for) and always defaulted to "1" even
    -- when several units had no cost.
    assert.match("^Ore", container.costDialog.header:GetText())
    assert.match("2 units without a cost$", container.costDialog.header:GetText())
    assert.equal("2", container.costDialog.quantity:GetText())
    assert.equal("Set cost", rows[2].action.label)
  end)

  it("edits exact manual cost and mutates once only from Confirm", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local refreshes = 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1 end
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42",
        coverage = "PARTIAL", exposureQty = 5, knownQty = 3, knownCost = 10, listedValue = 20, sources = {} },
    })
    rows[1].action.scripts.OnClick()
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end
    local labels = {}
    for _, child in ipairs(dialog.children) do if child.text then labels[child.text] = true end end
    assert.is_true(labels.Quantity); assert.is_true(labels["Unit cost (gold)"]); assert.is_true(labels["Total cost (gold)"])
    -- Default quantity is the full uncosted count (2 here), not "1".
    assert.equal("2", dialog.quantity:GetText())
    dialog.quantity:SetText("1.5")
    confirm.scripts.OnClick()
    assert.equal("Enter a whole quantity", dialog.error.text)
    assert.equal(0, #record.calls)
    dialog.quantity:SetText("3")
    confirm.scripts.OnClick()
    assert.equal("Quantity exceeds missing units", dialog.error.text)
    assert.equal(0, #record.calls)
    dialog.quantity:SetText("10"); dialog.quantity.scripts.OnTextChanged()
    assert.equal("2", dialog.quantity:GetText())
    -- "5" is 5 GOLD, not 5 copper: with quantity 2 that is 2.5g/unit, and the live coin
    -- preview under Total shows what will actually be recorded, in copper.
    dialog.total:SetText("5"); dialog.total.scripts.OnTextChanged()
    assert.equal("5", dialog.total:GetText()); assert.equal("2.5", dialog.unit:GetText())
    assert.equal("50000", dialog.totalPreview:GetText())
    dialog.unit:SetText("9007199254740991"); dialog.unit.scripts.OnTextChanged()
    assert.equal("Enter an exact positive cost", dialog.error.text)
    assert.equal(0, #record.calls)
    assert.equal("", dialog.totalPreview:GetText())
    dialog.unit:SetText("3"); dialog.unit.scripts.OnTextChanged()
    assert.equal("6", dialog.total:GetText())
    assert.equal("60000", dialog.totalPreview:GetText())
    confirm.scripts.OnClick(); confirm.scripts.OnClick()
    assert.equal(1, #record.calls)
    -- Downstream (RecordManual) still receives an exact COPPER total: 2 units at 3g each is
    -- 60000 copper, never "6".
    assert.same({ itemID = 42, positionKey = "commodity:42", itemName = "Ore", quantity = 2, total = 60000,
      acquiredAt = 77, character = "A-R", region = "eu" }, record.calls[1])
    assert.equal(1, refreshes)
  end)

  it("invalidates a formerly valid manual total before Confirm", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42",
        coverage = "PARTIAL", exposureQty = 2, knownQty = 0, sources = {} },
    })
    rows[1].action.scripts.OnClick()
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end
    dialog.quantity:SetText("2"); dialog.quantity.scripts.OnTextChanged()
    dialog.unit:SetText("3"); dialog.unit.scripts.OnTextChanged()
    assert.equal("6", dialog.total:GetText())
    -- Unit/Total now accept decimals ("1.5" is a perfectly valid 1g50s), so what invalidates a
    -- formerly-valid total is a negative amount, not a fractional one.
    dialog.unit:SetText("-2"); dialog.unit.scripts.OnTextChanged()
    assert.equal("", dialog.total:GetText())
    assert.equal("Enter an exact positive cost", dialog.error.text)
    assert.equal("", dialog.totalPreview:GetText())
    confirm.scripts.OnClick()
    assert.equal(0, #record.calls)
  end)

  it("[C2] recomputes a unit-derived manual total when quantity changes", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local refreshes = 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1 end
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "PARTIAL",
        scopeKey = "eu\1A-R\1commodity:42", exposureQty = 2, knownQty = 0, sources = {} },
    })
    rows[1].action.scripts.OnClick()
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end

    dialog.quantity:SetText("2"); dialog.quantity.scripts.OnTextChanged()
    dialog.unit:SetText("3"); dialog.unit.scripts.OnTextChanged()
    assert.equal("6", dialog.total:GetText())
    dialog.quantity:SetText("1"); dialog.quantity.scripts.OnTextChanged()
    assert.equal("3", dialog.total:GetText())

    dialog.quantity:SetText("9"); dialog.quantity.scripts.OnTextChanged()
    assert.equal("2", dialog.quantity:GetText())
    assert.equal("6", dialog.total:GetText())

    -- "5" is 5 GOLD; with quantity still 2 that is 2.5g/unit.
    dialog.total:SetText("5"); dialog.total.scripts.OnTextChanged()
    assert.equal("2.5", dialog.unit:GetText())
    dialog.quantity:SetText("1"); dialog.quantity.scripts.OnTextChanged()
    assert.equal("5", dialog.total:GetText())
    assert.equal("5", dialog.unit:GetText())

    confirm.scripts.OnClick(); confirm.scripts.OnClick()
    -- Recorded total is the exact COPPER amount (5g = 50000c), not the typed "5".
    assert.same({ itemID = 42, positionKey = "commodity:42", itemName = "Ore", quantity = 1, total = 50000,
      acquiredAt = 77, character = "A-R", region = "eu" }, record.calls[1])
    assert.equal(1, #record.calls)
    assert.equal(1, refreshes)
  end)

  it("[C2] rejects manual confirmation after its acquisition scope changes", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
        scopeKey = "eu\1A-R\1commodity:42", coverage = "UNKNOWN",
        exposureQty = 1, knownQty = 0, sources = {} },
    })
    rows[1].action.scripts.OnClick()
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end
    dialog.total:SetText("5"); dialog.total.scripts.OnTextChanged()
    GC.Ledger.Context = function() return { char = "B-R", region = "us" } end
    confirm.scripts.OnClick()
    assert.equal(0, #record.calls)
    assert.is_true(dialog.shown)
  end)

  it("completes Set cost from a zero-tracked unknown position", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local refreshed = 0
    GC.Sell.Refresh = function() refreshed = refreshed + 1 end
    local rows, container = topRows(GC, {
      { itemID = 7, itemName = "Odd", positionKey = "item:7:1:0:0",
        scopeKey = "eu\1A-R\1item:7:1:0:0", coverage = "UNKNOWN",
        exposureQty = 1, knownQty = 0, trackedQty = 0, listedQty = 1, sources = {} },
    }, "listed")
    rows[2].action.scripts.OnClick() -- rows[1] is the deck's section heading
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end
    dialog.total:SetText("9"); dialog.total.scripts.OnTextChanged()
    confirm.scripts.OnClick()
    -- "9" is 9 gold; RecordManual still receives an exact copper total (90000), never "9".
    assert.same({ itemID = 7, positionKey = "item:7:1:0:0", itemName = "Odd", quantity = 1, total = 90000,
      acquiredAt = 77, character = "A-R", region = "eu" }, record.calls[1])
    assert.equal(1, refreshed)
  end)

  it("[WAVE2 I1] repairs the one displayed pending evidence by exact ID instead of inferring generic manual cost", function()
    local record = { calls = {}, repairs = {} }
    local GC = load(620, record)
    local rows, container = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42",
        coverage = "UNKNOWN", exposureQty = 2, knownQty = 0, knownCost = 0, listedValue = 0,
        pendingAcquisitions = { { id = "pending:9", itemID = 42, positionKey = "commodity:42",
          quantity = 2, character = "A-R", region = "eu" } }, sources = {} },
    })
    rows[1].action.scripts.OnClick()
    local dialog, confirm = container.costDialog
    for _, child in ipairs(dialog.children) do if child.label == "Confirm" then confirm = child end end
    dialog.total:SetText("9"); dialog.total.scripts.OnTextChanged()
    confirm.scripts.OnClick()

    assert.equal(0, #record.calls)
    assert.equal(1, #record.repairs)
    assert.equal("pending:9", record.repairs[1].pendingID)
    assert.equal("commodity:42", record.repairs[1].positionKey)
    assert.equal("A-R", record.repairs[1].character)
    assert.equal("eu", record.repairs[1].region)
  end)

  -- Was: "disarms a posting row when a rerender cannot prove the pinned position
  -- identity". A render used to answer an armed post by cancelling it, which is
  -- the wrong half of the trade -- the player is one click from confirming, and
  -- the tab now re-prices itself every few seconds, so that cancellation went
  -- from occasional to certain. The render is held instead. Safety is unchanged:
  -- the confirm path re-reads the bag live, re-checks the scope, and re-checks
  -- the quote identity, so a stale position table can only supply keys that are
  -- all verified again before any gold moves. Both arms are timeout-bounded.
  it("holds a rerender while a post is armed, and runs it once the arm clears", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local quote = { unit = 200, at = 77 }
    GC.QuoteCache.Fresh = function() return quote end
    GC.SellPositions.BuildPostPlan = function() return { positionKey = "commodity:42",
      scopeKey = "eu\1A-R\1commodity:42", itemID = 42, quantity = 1, unitPrice = 200 } end
    _G.C_AuctionHouse = { PostCommodity = function() return false end }
    _G.ItemLocation = { CreateFromBagAndSlot = function() return {} end }
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
      scopeKey = "eu\1A-R\1commodity:42", coverage = "COMPLETE", exposureQty = 1,
      knownQty = 1, knownCost = 100, listedValue = 200, sources = {}, status = "LISTED" }
    local rows = topRows(GC, { p })
    local render = GC.SellUI.List.RenderRows
    local post = GC.SellUI.Dock.OnPostClick
    -- onPostClick reads bag state through clickSafeBagState now (never liveBagState directly --
    -- see Services/Sell/Bags.lua's comment on _CacheBagLocation), which for a commodity position still hands
    -- straight to the real liveBagState -- one upvalue hop further than before. Both are reached
    -- from GC.SellPost.PreparePost, the click's pre-call part, as are the stubs below.
    GC.SellBags.LiveState =
      function() return { bag = 0, slot = 1, stackQty = 1, exactQty = 1, itemID = 42, positionKey = "commodity:42" } end
    -- The location itself is never rebuilt in the click (Bags.ResolveLocation only trusts what
    -- cacheBagLocation already cached at a paint this test never ran), so it is stubbed directly.
    GC.SellBags.ResolveLocation = function() return {} end
    GC.SellQuotes.driver = { keyInfo = function() return { isCommodity = true } end }
    post(rows[1])
    assert.equal("posting", rows[1].postStage)
    GC.SellState.positions = { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
      scopeKey = "eu\1A-R\1commodity:42", coverage = "COMPLETE", exposureQty = 1,
      knownQty = 1, knownCost = 100, listedValue = 200, sources = {}, status = "LISTED" } }
    render()
    assert.equal("posting", rows[1].postStage)

    -- The post resolves (here: the auction house reports it failed), which
    -- disarms the row and flushes the render that was held. Refresh is stubbed
    -- out: this is about the disarm, not about recomposing from the bags.
    GC.Sell.Refresh = function() end
    GC.Sell.OnPostError()
    assert.is_nil(rows[1].postStage)
    assert.equal("Post", rows[1].action.label)
    assert.is_true(rows[1].action.enabled)
  end)

  -- An item nobody lists (owner, 2026-10-21, Soothing Spearmint Candy): the auction house answered
  -- that nothing is listed, so there is no live price to undercut and there never will be. Post
  -- waited for one anyway, answering every press with "Pricing…" and the same empty search.
  describe("posting an item nobody lists", function()
    local function armEmpty(answered, override)
      local record, posted, confirmed, planQuotes = { calls = {} }, {}, {}, {}
      local GC, root = load(620, record)
      GC.QuoteCache.Fresh = function() return nil end
      -- load()'s time() is 77: an answer from 70 is 7 seconds old, inside EMPTY_ANSWER_AGE.
      GC.SellState.emptyAnswers = { [42] = { at = 70, answered = answered } }
      GC.SellState.priceOverrides["commodity:42"] = override
      GC.SellPositions.BuildPostPlan = function(_, _, quote)
        planQuotes[#planQuotes + 1] = quote
        return { positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42", itemID = 42,
          quantity = 4, unitPrice = quote.unit }
      end
      _G.C_AuctionHouse = {
        PostCommodity = function(_, _, quantity, unit) posted[#posted + 1] = { quantity, unit }; return true end,
        ConfirmPostCommodity = function(_, _, quantity, unit) confirmed[#confirmed + 1] = { quantity, unit } end,
      }
      GC.SellBags.LiveState =
        function() return { bag = 0, slot = 1, stackQty = 4, exactQty = 4, itemID = 42, positionKey = "commodity:42" } end
      GC.SellBags.ResolveLocation = function() return {} end
      GC.SellQuotes.driver = { keyInfo = function() return { isCommodity = true } end }
      local rows = topRows(GC, { { itemID = 42, itemName = "Candy", positionKey = "commodity:42",
        scopeKey = "eu\1A-R\1commodity:42", coverage = "COMPLETE", exposureQty = 4, bagQty = 4,
        knownQty = 4, knownCost = 40000, listedValue = 0, sources = {}, status = "UNLISTED" } })
      return { GC = GC, root = root, row = rows[1], post = GC.SellUI.Dock.OnPostClick,
        posted = posted, confirmed = confirmed, planQuotes = planQuotes }
    end

    it("posts at the seller's own price once the auction house answered that nothing is listed", function()
      local t = armEmpty(true, 5000000)
      t.post(t.row)
      assert.equal(1, #t.posted)
      assert.same({ 4, 5000000 }, t.posted[1])
      assert.equal(5000000, t.planQuotes[1].unit)
      -- The two-click post confirms against the same empty answer it was armed on.
      assert.equal("confirm", t.row.postStage)
      t.post(t.row)
      assert.equal(1, #t.confirmed)
      assert.same({ 4, 5000000 }, t.confirmed[1])
    end)

    it("still waits for a price when the auction house never answered", function()
      local t = armEmpty(false, 5000000)
      t.post(t.row)
      assert.equal(0, #t.posted)
      assert.equal("Pricing…", t.row.action.label)
    end)

    it("says nothing is listed, and posts nothing, while there is no price of the seller's to post at", function()
      local t = armEmpty(true, nil)
      t.post(t.row)
      assert.equal(0, #t.posted)
      assert.equal("Nothing listed on the AH right now", t.root.status.text)
    end)
  end)

  it("[round5 rerender] disarms an armed Repost when its pooled row shifts to another auction", function()
    local cancels, activity, timers = 0, 0, {}
    _G.C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
    _G.C_AuctionHouse = { CancelAuction = function() cancels = cancels + 1 end }
    local GC = load(620, { calls = {} })
    local quote = { unit = 200, at = 77 }
    GC.QuoteCache.Fresh = function() return quote end
    GC.Acquisitions.RecordPost = function() activity = activity + 1 end
    GC.SellPositions.BuildRepostPlan = function(p, auctionID)
      return { positionKey = p.positionKey, scopeKey = p.scopeKey, itemID = p.itemID,
        auctionID = auctionID, quantity = 1, unitPrice = 200 }
    end
    GC.SellViewModel.Deck = function(values, deck)
      if deck == "listed" then return { values[2] } end
      return values
    end
    GC.SellViewModel.Expansion = function(p)
      return { note = "FIFO allocations", batches = {}, ownedLots = p.ownedLots }
    end
    local first = { itemID = 42, itemName = "First", positionKey = "commodity:42",
      scopeKey = "eu\1A-R\1commodity:42", coverage = "COMPLETE", exposureQty = 1,
      trackedQty = 1, listedQty = 1, knownQty = 1, knownCost = 100, listedValue = 220,
      sources = { goldcap = 1 }, status = "LISTED",
      ownedLots = { { auctionID = 7, quantity = 1, unitPrice = 220 } } }
    local second = { itemID = 43, itemName = "Second", positionKey = "commodity:43",
      scopeKey = "eu\1A-R\1commodity:43", coverage = "COMPLETE", exposureQty = 1,
      trackedQty = 1, listedQty = 1, knownQty = 1, knownCost = 100, listedValue = 230,
      sources = { auction_house = 1 }, status = "LISTED",
      ownedLots = { { auctionID = 8, quantity = 1, unitPrice = 230 } } }
    local rows, container = topRows(GC, { first, second })

    -- Both positions open at once. A click opens one and shuts the rest, so the pair is set
    -- straight on the state a click writes: what this test needs is the SAME pooled row
    -- carrying a lot before the deck change and a different lot after it.
    local render = GC.SellUI.List.RenderRows
    local expanded = GC.SellUI.expanded
    expanded["commodity:42"], expanded["commodity:43"] = true, true
    render()
    -- rows[3] is the "On the Auction House" group heading now; the lot follows it.
    local firstLotRow = rows[4]
    assert.equal(7, firstLotRow.lot.auctionID)
    local staleClick = firstLotRow.action.scripts.OnClick
    firstLotRow.action.scripts.OnClick()
    assert.equal("armed", firstLotRow.repostStage)
    assert.equal(0, cancels)

    -- By id, never by label: the deck button's text carries a live count ("MY LOTS 2"), so
    -- matching on it would break the moment the fixture changes size.
    container.deckButtons.listed.scripts.OnClick()
    -- The deck change cannot repoint this pooled row at auction 8 while the row
    -- is armed on auction 7 -- which is the hazard the old behaviour answered by
    -- cancelling the arm. Holding the render answers it at the source: the row
    -- never moves, so nothing can carry the arm to a different auction.
    assert.equal(7, firstLotRow.lot.auctionID)
    assert.equal("armed", firstLotRow.repostStage)

    GC.Sell.Refresh = function() end -- see above: this is about the disarm
    GC.Sell.OnPostError() -- disarms, and flushes the render the filter asked for
    assert.equal(8, firstLotRow.lot.auctionID)
    assert.is_nil(firstLotRow.repostStage)
    assert.equal("Cancel lot", firstLotRow.action.label)
    assert.is_true(firstLotRow.action.enabled)

    for _, callback in ipairs(timers) do callback() end
    staleClick()
    GC.Sell.OnAuctionCreated()
    assert.equal(0, cancels)
    assert.equal(0, activity)
    assert.equal(8, firstLotRow.lot.auctionID)
    assert.is_nil(firstLotRow.repostStage)
  end)

  it("renders expansion facts", function()
    local record = { calls = {} }
    local GC = load(620, record)
    GC.SellViewModel.Expansion = function()
      return {
        note = "FIFO allocations", quoteAge = 7, ahead = 3, sold = 4, days = 1.25,
        recommendation = { action = "repost", rec = { unit = 149, breakeven = 106 } },
        batches = { { source = "goldcap", acquiredAt = 4, originalQty = 5, remainingQty = 2,
          allocatedQty = 2, unitCost = 50, totalCost = 100, evidence = "Auction 9" } },
        ownedLots = { { auctionID = 9, quantity = 2, unitPrice = 200 } },
      }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 2,
        knownQty = 2, knownCost = 100, listedValue = 400, sources = { goldcap = 2 }, status = "LISTED" },
      -- listedQty makes this one a LIVE LOT, so the post deck under test excludes it and the
      -- summary below is over a single position -- the narrowing the removed "GC" provenance
      -- chip used to do by hand.
      { itemID = 7, itemName = "Other", positionKey = "commodity:7", coverage = "COMPLETE", exposureQty = 1,
        knownQty = 1, knownCost = 30, listedValue = 50, listedQty = 1,
        sources = { auction_house = 1 }, status = "LISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    assert.equal("drawer", rows[2].kind)
    -- Plain-language detail line: market state, competition, velocity and time to clear. It no
    -- longer opens by naming the allocation rule, which told a seller nothing.
    -- Split the way it is read: the queue and the velocity on the left, the quote's age right.
    assert.equal("3 ahead of you · sells 4.0/day · clears in ~1d", rows[2].drawerFacts.text)
    assert.equal("quote 7s ago", rows[2].drawerQuote.text)
    assert.equal("|cffff0000Repost|r @ 149", rows[2].subItem.text) -- the verdict's word in the verdict's colour
    -- rows[3] is the listings heading, rows[4] the lot, rows[5] the purchases heading.
    assert.equal("group", rows[3].kind)
    assert.equal("400", rows[4].cells.listed.text)
    -- "→": the cell is a T.Num, drawn in GoldCap's own face (or the client's Korean/Chinese face),
    -- all of which have U+2192; "»" is missing from the Chinese faces. The arrow that drew as a
    -- box was in a Label, i.e. FRIZQT__.
    assert.equal("→ needs price", rows[4].cells.market.text)
    assert.equal("group", rows[5].kind)
    -- No epoch, no allocator counters: how many, when, at what price, from where. The unit
    -- price no longer repeats -- the COST cell two columns over already carries it.
    -- Four columns in the panel: how many, what each cost, where from and when, on what
    -- evidence. The whole sentence -- with what is left of the run -- is the row's hover.
    assert.equal("×5", rows[6].subItem.text)
    -- This fixture's evidence is not the ordinary kind, so it gets the room and the source
    -- steps back to the hover: the middle column is the date alone.
    assert.is_nil(rows[6].itemStock.text:find("GoldCap", 1, true))
    assert.is_true(rows[6].itemStock.shown)
    assert.equal("Auction 9", rows[6].sectionHint.text)
    assert.is_true(rows[6].sectionHint.shown)
    assert.is_true(rows[6].cells.cost.shown)
    assert.match("^×5 · bought .+ · GoldCap · Auction 9 · 2 still unsold$", rows[6].groupHint)
    assert.equal("50", rows[6].cells.cost.text)
    assert.equal("100", rows[6].cells.listed.text)
    assert.equal("2 still unsold", rows[6].cells.status.text)
    -- The nested "well" replaces the list's own zebra for a sub-row (a batch here), never for
    -- a position -- and exactly one of item/subItem/sectionLabel is visible per row, whichever
    -- widget this row's kind actually writes to.
    assert.is_false(rows[1].well.shown)
    assert.is_true(rows[1].cells.item.shown)
    assert.is_false(rows[1].subItem.shown)
    assert.is_false(rows[1].sectionLabel.shown)
    -- A sub-row sits on the detail panel's own surface now, so it wears neither the list's
    -- zebra nor the nested well that used to bracket it to the row above.
    assert.is_false(rows[6].well.shown)
    assert.is_false(rows[6].zebra.shown)
    assert.is_false(rows[6].cells.item.shown)
    assert.is_true(rows[6].subItem.shown)
    assert.is_false(rows[6].sectionLabel.shown)
    assert.is_false(rows[3].well.shown)
    assert.is_false(rows[3].cells.item.shown)
    assert.is_false(rows[3].subItem.shown)
    assert.is_true(rows[3].sectionLabel.shown)
    assert.matches("^ON THE AUCTION HOUSE", rows[3].sectionLabel.text)
    assert.equal("position", rows[1].kind)
    assert.equal("drawer", rows[2].kind)
  end)

  -- Cut at two lines, a lot's sentence ended "..." in Portuguese, Italian and Spanish, and a
  -- purchase's source and date beside Remove ("Casa de subastas, 28 ago") were cut at one: each
  -- wraps as far as it needs and its line grows to hold it. A heading's hidden line does not.
  it("grows a panel line to hold every line of its words", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations",
        batches = { { source = "goldcap", acquiredAt = 4, originalQty = 5, remainingQty = 2,
          allocatedQty = 2, unitCost = 50, totalCost = 100, evidence = "Auction 9" } },
        ownedLots = { { auctionID = 9, quantity = 2, unitPrice = 200 } } }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 2,
        knownQty = 2, knownCost = 100, listedValue = 400, sources = { goldcap = 2 }, status = "LISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    local lot, heading, batch = rows[4], rows[3], rows[6]
    assert.equal("batch", batch.kind)
    assert.equal(0, lot.subItem.maxLines)
    assert.is_true(batch.itemStock.wordWrap)
    assert.equal(0, batch.itemStock.maxLines)
    local slot = lot.height
    lot.subItem.GetStringHeight = function() return 60 end
    batch.itemStock.GetStringHeight = function() return 50 end
    heading.subItem.GetStringHeight = function() return 90 end
    GC.SellUI.List.RenderRows()
    assert.equal(72, lot.height) -- 60 and 12 of air
    assert.equal(62, batch.height)
    assert.equal(slot, heading.height)
  end)

  -- Post charges postRecommendation.unit, floor/queue/overcut raises included -- not the raw
  -- cheapest ask (see the "Say what Post will charge before it is clicked" comment in
  -- UI/Sell/Inspector.lua). The sub-row cell has to name that same price, or it is the "two different
  -- numbers" defect the queue-at-exit raise comment in Core/SellPositions.lua describes.
  it("shows the overcut-raised unit on a bag-stock sub-row, not the raw cheapest ask", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {} }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 5,
        knownQty = 5, knownCost = 500, listedValue = 0, bagQty = 5, listedQty = 0, sources = { goldcap = 5 },
        status = "UNLISTED", displayMarketUnit = 9900, freshMarketUnit = 9900,
        postRecommendation = { unit = 11500, mode = "overcut", ahead = 12 } },
    })
    GC.SellBags.LiveState =
      function() return { bag = 0, slot = 1, stackQty = 3, exactQty = 3, itemID = 42, positionKey = "commodity:42" } end
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    -- rows[3] is the "ON THE AUCTION HOUSE" heading, rows[4] the bag-stock sub-row -- there
    -- because one click lists three of the five, which the panel's heading does not say.
    assert.equal("→ " .. helper.money("1g15s"), rows[4].cells.market.text)
  end)

  it("falls back to the raw cheapest ask on a bag-stock sub-row when there is no recommendation", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {} }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 5,
        knownQty = 5, knownCost = 500, listedValue = 0, bagQty = 5, listedQty = 0, sources = { goldcap = 5 },
        status = "UNLISTED", displayMarketUnit = 9900, freshMarketUnit = 9900 },
    })
    GC.SellBags.LiveState =
      function() return { bag = 0, slot = 1, stackQty = 3, exactQty = 3, itemID = 42, positionKey = "commodity:42" } end
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    assert.equal("→ 9900", rows[4].cells.market.text)
  end)

  -- Same "two different numbers" defect, the other sub-row. Repost itself only cancels --
  -- BuildRepostPlan prices at exactly the fresh quote and must keep doing so (its confirm guard
  -- compares against that quote). The cell beside the button is a DISPLAY of what BuildPostPlan
  -- will list at once the units are back in bags, so it shows the recommendation's unit, not
  -- the raw fresh quote.
  it("shows the overcut-raised unit on a listed lot's repost sub-row, not the raw quote", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {},
        ownedLots = { { auctionID = 9, quantity = 2, unitPrice = 200 } } }
    end
    -- listedQty makes this a LIVE LOT, so it needs the "listed" deck the same way the earlier
    -- "listedQty makes this one a LIVE LOT" fixture above does.
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 2,
        knownQty = 2, knownCost = 100, listedValue = 400, listedQty = 2, sources = { goldcap = 2 },
        status = "LISTED", displayMarketUnit = 9900, freshMarketUnit = 9900,
        recommendation = { action = "repost", rec = { unit = 11500, mode = "overcut", ahead = 12 } } },
    }, "listed")
    rows[2].scripts.OnClick(rows[2])
    rows = GC.SellUI.rows
    -- rows[1] the deck's section heading, rows[2] the position, rows[3] "YOUR LOTS", rows[4] the lot.
    assert.equal("→ " .. helper.money("1g15s"), rows[4].cells.market.text)
  end)

  it("renders a direct RecommendPost decision with its exact unit and mode", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {},
        recommendation = { unit = 199, mode = "match", belowCost = false } }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 1,
        knownQty = 1, knownCost = 100, listedValue = 200, sources = {}, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    -- No mode words at all: the price IS the advice, and the sentences that
    -- used to wrap it pushed it clean out of the cell in game (2026-08-19).
    assert.equal("Post @ 199", rows[2].subItem.text)
  end)

  -- The two annotations that survive the trim, because both change what the
  -- player should DO: a hold's one-word reason, and the below-cost warning.
  it("keeps a hold's short reason through the trim", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {},
        recommendation = { action = "hold", reason = "loss", rec = { unit = 149 } } }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 1,
        knownQty = 1, knownCost = 100, listedValue = 200, sources = {}, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    -- The verdict is the word the panel is read for, so it wears the verdict's colour -- green
    -- for a hold -- and the figures after it stay in the sentence's own.
    assert.equal("|cff00ff00Hold|r (loss) @ 149", rows[2].subItem.text)
  end)

  it("keeps the below-cost warning through the trim", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {},
        recommendation = { unit = 100, mode = "match", belowCost = true } }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 1,
        knownQty = 1, knownCost = 300, listedValue = 200, sources = {}, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    assert.equal("Post @ 100 · below cost", rows[2].subItem.text)
  end)

  it("[I2] renders semantic evidence, owned unit and total, and breakeven", function()
    local GC = load(620, { calls = {} })
    helper.loadModule("UI/SellViewModel.lua", GC)
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 2, trackedQty = 2, listedQty = 2, knownQty = 2, knownCost = 100,
        listedValue = 400, sources = { goldcap = 1, auction_house = 1 }, status = "LISTED",
        recommendation = { unit = 199, mode = "match", breakeven = 106 },
        batches = {
          { id = "a", source = "goldcap", originalQty = 1, remainingQty = 1, remainingTotal = 50,
            sniperEvidenceKey = "capture:1" },
          { id = "b", source = "auction_house", originalQty = 1, remainingQty = 1, remainingTotal = 50,
            mailEvidenceKey = "mail:2" },
          { id = "c", source = "manual", originalQty = 1, remainingQty = 1, remainingTotal = 50 },
          { id = "d", source = "auction_house", originalQty = 1, remainingQty = 1, remainingTotal = 50 },
        },
        allocations = { { batchID = "a", quantity = 1 }, { batchID = "b", quantity = 1 } },
        ownedLots = { { auctionID = 9, quantity = 2, unitPrice = 200 } },
      },
    }, "listed")
    rows[2].scripts.OnClick(rows[2])
    -- On MY LOTS the lots open the panel and the advice and book follow: rows[1] the deck's
    -- section heading, rows[2] the position, rows[3] "YOUR LOTS", rows[4] the lot, rows[5] the
    -- head, rows[6] "WHAT YOU PAID", rows[7..10] the four batches.
    assert.equal("YOUR LOTS", rows[3].sectionLabel.text)
    assert.match("×2 listed at 200 each", rows[4].subItem.text)
    assert.equal("400", rows[4].cells.listed.text)
    assert.equal("Post @ 199", rows[5].subItem.text)
    -- The evidence word is a purchase's last column in the panel.
    assert.equal("captured", rows[7].sectionHint.text)
    -- The ordinary evidence for a purchase is not drawn: it is on the hover, with the rest.
    assert.equal("", rows[8].sectionHint.text)
    assert.match("mail%-confirmed", rows[8].groupHint)
    assert.match("^Auction House, ", rows[8].itemStock.text) -- ...and the source has its room back
    assert.equal("manual", rows[9].sectionHint.text)
    assert.equal("unknown evidence", rows[10].sectionHint.text)
  end)

  it("renders a collapsed purchase run as one line with its count and date range", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", ownedLots = {}, batches = {
        { source = "goldcap", purchases = 2, acquiredAtFirst = 4, acquiredAtLast = 9,
          originalQty = 400, remainingQty = 350, unitCost = 198, totalCost = 79200, evidence = "captured" },
        -- A run bought inside one date stamp shows that date once, not "12 – 12".
        { source = "goldcap", purchases = 3, acquiredAtFirst = 12, acquiredAtLast = 12,
          originalQty = 30, remainingQty = 0, unitCost = 500, totalCost = 15000, evidence = "captured" },
      } }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 430, knownQty = 430, knownCost = 94200, listedValue = 0,
        sources = { goldcap = 430 }, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    assert.equal("group", rows[3].kind)
    assert.matches("^WHAT YOU PAID", rows[3].sectionLabel.text)
    -- The count sits right after the quantity: the sub-row cell ellipsizes at narrow widths and
    -- the tail is the first thing lost, so trailing the count would hide exactly the fact the
    -- collapse exists to show. Headless there is no date(), so the raw stamps stand in for
    -- the formatted dates; the range separator is ASCII on purpose (the client font has no
    -- U+2192 -- it drew a tofu box in game -- so exotic punctuation is proven-glyphs only). The
    -- unit price no longer repeats here -- the COST/LISTED cells two columns over carry it.
    assert.equal("×400", rows[4].subItem.text)
    assert.equal("4 - 9", rows[4].itemStock.text) -- "captured" is news for a purchase: it gets the room
    assert.equal("captured", rows[4].sectionHint.text)
    assert.equal("×400 · 2 purchases · bought 4 - 9 · GoldCap · captured · 350 still unsold", rows[4].groupHint)
    assert.equal("198", rows[4].cells.cost.text)
    assert.equal(helper.money("7g92s"), rows[4].cells.listed.text)
    assert.equal("350 still unsold", rows[4].cells.status.text)
    assert.equal("×30", rows[5].subItem.text)
    assert.match("^×30 · 3 purchases · bought 12 · GoldCap · captured · all sold$", rows[5].groupHint)
    assert.equal("all sold", rows[5].cells.status.text)
  end)

  it("[I2] renders no recommendation when none is available", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {}, ownedLots = {}, recommendation = nil }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0,
        sources = {}, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    assert.equal("", rows[2].subItem.text)
  end)

  it("[WAVE2 I4] renders a fresh quote price and age in the visible default-width expansion", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function(position)
      return { note = "FIFO allocations", batches = {}, ownedLots = {},
        displayMarketUnit = position.displayMarketUnit, quoteAge = position.quoteAge,
        marketState = position.marketState, marketFresh = position.marketFresh,
        marketStale = position.marketStale }
    end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, sources = {},
        displayMarketUnit = 150, freshMarketUnit = 150, quoteAge = 3,
        marketState = "fresh", marketFresh = true, marketStale = false, status = "UNLISTED" },
    })
    rows[1].scripts.OnClick(rows[1])
    rows = GC.SellUI.rows
    assert.equal("drawer", rows[2].kind)
    -- No book here, so the market price is said in words; the quote's state and age sit at
    -- the right end of the same line, dim while it is fresh.
    assert.equal("market 150", rows[2].drawerFacts.text)
    assert.equal("fresh · age 3s", rows[2].drawerQuote.text)
    assert.same({ .5, .5, .5, 1 }, rows[2].drawerQuote.color)
  end)

  it("[WAVE2 I4] keeps a visible stale quote after timer recomposition and never acts on it", function()
    local now, timers = { value = 100 }, {}
    _G.time = function() return now.value end
    _G.C_Timer = { After = function(seconds, callback)
      timers[#timers + 1] = { seconds = seconds, callback = callback }
    end }
    local GC = load(620, { calls = {} })
    _G.time = function() return now.value end
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    helper.loadModule("UI/SellViewModel.lua", GC)
    GC.Acquisitions.Init({})
    GC.Acquisitions.Record({ source = "goldcap", itemID = 42, positionKey = "commodity:42",
      itemName = "Unlisted", quantity = 1, total = 100, acquiredAt = 1,
      evidenceKey = "buy:42", character = "A-R", region = "eu" })
    GC.Acquisitions.Record({ source = "goldcap", itemID = 43, positionKey = "commodity:43",
      itemName = "Listed", quantity = 1, total = 100, acquiredAt = 1,
      evidenceKey = "buy:43", character = "A-R", region = "eu" })

    local render = GC.SellUI.List.RenderRows
    local compose = GC.SellCompose.Positions
    local owned = GC.SellState.ownedLots
    owned[1] = { itemID = 43, positionKey = "commodity:43", quantity = 1,
      unitPrice = 200, auctionID = 7, firstSeenAt = 1 }
    local quotes = GC.SellState.quotes
    quotes[42], quotes[43] = { unit = 150, at = 100 }, { unit = 150, at = 100 }
    compose()
    render()

    -- Ghost rows (no bags, no listings -- item 42 here) sink below listed ones now, so the
    -- row under test is found by item, not assumed to be first.
    local function positionRow(itemID)
      for _, row in ipairs(GC.SellUI.rows) do
        if row.kind == "position" and row.position.itemID == itemID then return row end
      end
    end
    local unlisted = positionRow(42)
    assert.equal("150", unlisted.cells.market.text)
    assert.equal(1, #timers)
    -- Wakes when the quote actually expires. The Sell tab treats a quote as good
    -- for SELL_QUOTE_ACTION_AGE (two minutes), not the Sniper's 10s: a listing competes
    -- over hours, and a 10s window made Post unclickable because pricing the tab
    -- took longer than the quote lasted.
    local ACTION = GC.Sell.SELL_QUOTE_ACTION_AGE
    assert.equal(ACTION + 1, timers[1].seconds)
    unlisted.scripts.OnClick(unlisted)
    local rows = GC.SellUI.rows
    local freshDetail
    for _, row in ipairs(rows) do
      if row.kind == "drawer" and row.position.itemID == 42 then freshDetail = row end
    end
    assert.equal("market 150", freshDetail.drawerFacts.text)
    assert.equal("fresh · age 0s", freshDetail.drawerQuote.text)
    assert.same({ .5, .5, .5, 1 }, freshDetail.drawerQuote.color)

    local staleAge = ACTION + 6
    now.value = 100 + staleAge
    assert.equal(2, #timers) -- the expansion render fences the older expiry callback
    timers[#timers].callback()
    rows = GC.SellUI.rows
    local byItem = {}
    for _, row in ipairs(rows) do if row.kind == "position" then byItem[row.position.itemID] = row end end
    assert.equal(staleAge, byItem[42].position.quoteAge)
    assert.equal(("150 · stale %ds"):format(staleAge), byItem[42].cells.market.text)
    assert.equal("Unknown", byItem[42].cells.profit.text)
    assert.same({ .5, .5, .5, 1 }, byItem[42].cells.market.color)
    local staleDetail
    for _, row in ipairs(rows) do
      if row.kind == "drawer" and row.position.itemID == 42 then staleDetail = row end
    end
    -- The last live quote's age, dim, not a red "stale" (WoW: Forever, 2026-09-26).
    assert.equal("last live price 2m ago", staleDetail.drawerQuote.text)
    assert.same({ .5, .5, .5, 1 }, staleDetail.drawerQuote.color)

    -- Item 42 is unlisted and item 43 is a live lot, so they sit on opposite decks: everything
    -- above is the post deck's half of this test, everything below is the listed deck's. One
    -- list holding both halves of the job is exactly what the deck split ended.
    GC.SellState.filterMode = "listed"
    render()
    rows = GC.SellUI.rows
    local listedPosition
    for _, row in ipairs(rows) do
      if row.kind == "position" and row.position.itemID == 43 then listedPosition = row end
    end
    assert.equal(190, listedPosition.position.projectedNet)
    listedPosition.scripts.OnClick(listedPosition)
    rows = GC.SellUI.rows
    local listedLot
    for _, row in ipairs(rows) do
      if row.kind == "lot" and row.position.itemID == 43 then listedLot = row end
    end
    local refreshes, protectedCalls = 0, 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1 end
    _G.C_AuctionHouse = {
      CancelAuction = function() protectedCalls = protectedCalls + 1 end,
      PostCommodity = function() protectedCalls = protectedCalls + 1 end,
      PostItem = function() protectedCalls = protectedCalls + 1 end,
    }
    GC.Sniper = { IsAHOpen = function() return true end, IsBusy = function() return false end }
    listedLot.action.scripts.OnClick()
    -- A stale quote re-prices THIS item, not the whole tab. The old behaviour ran
    -- the full Refresh: owned auctions, then every priced row, one throttled round
    -- trip each -- so the "press it again in a moment" the button promised could be
    -- a minute away, by which point this item's quote had aged out again and the
    -- next click started another walk. That loop is why Post could not be pressed.
    assert.equal(0, refreshes)
    -- Asked as a click (refresh.priority), with no tab-wide queue behind it.
    local walk = GC.SellState.refresh
    assert.same({ 43 }, walk.priority)
    assert.same({}, walk.queue)
    assert.equal(0, protectedCalls)

    now.value = 200
    quotes[42] = { unit = 160, at = 200 }
    compose()
    render()
    local resetTimer = timers[#timers]
    GC.Sell.Reset()
    resetTimer.callback()
    -- The close keeps the quote with its age (Reset), and the timer armed before it does nothing.
    assert.same({ unit = 160, at = 200 }, quotes[42])
    assert.equal(0, protectedCalls)
  end)

  -- renderRows used to have no visibility check at all: composePositions()+renderRows() run
  -- from GC.Sell.Refresh() regardless of which tab is active (bag counts and the tab badge
  -- must stay current either way), so a background Refresh() while the Deals tab was showing
  -- rebuilt every Sell row for nothing, and dragging the window's resize grip rebuilt it
  -- again on every pixel.
  it("[perf] defers a render while the Sell container is hidden, and catches up once GC.Sell.Show reveals it", function()
    local record = { calls = {} }
    local GC = load(620, record)
    local render = GC.SellUI.List.RenderRows
    local container = GC.SellUI.container
    container:Hide()
    GC.SellState.positions = {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 5, listedValue = 10, sources = {}, status = "LISTED" },
    }
    render()
    local rows = GC.SellUI.rows
    assert.equal(0, #rows) -- nothing built while hidden

    local refreshes = 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1; render() end
    GC.Sell.Show()
    assert.is_true(container:IsShown())
    assert.equal(1, refreshes) -- Show()'s own Refresh() call is what flushes the deferred render
    rows = GC.SellUI.rows
    assert.is_true(#rows > 0)
    assert.equal("commodity:42", rows[1].position.positionKey)
  end)

  -- OnSizeChanged fires once per pixel while the resize grip is dragged. Layout (the
  -- width-driven column drop) must stay immediate every event; only the row rebuild is
  -- coalesced to a single pass, once the size has settled.
  it("[perf] throttles the resize hook's row rebuild to the settled width, but keeps layout immediate", function()
    local timers = {}
    _G.C_Timer = { After = function(seconds, callback) timers[#timers + 1] = { seconds = seconds, callback = callback } end }
    local GC, root = load(620, { calls = {} })
    local container = GC.SellUI.container
    container:Show()
    GC.SellState.positions = {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 1, knownQty = 1, knownCost = 5, listedValue = 10, sources = {}, status = "LISTED" },
    }
    local rows = GC.SellUI.rows
    assert.equal(0, #rows) -- nothing rendered by Attach itself

    -- Simulate a drag: the grip fires OnSizeChanged once per pixel.
    for _, width in ipairs({ 700, 720, 740, 760 }) do
      root.scripts.OnSizeChanged(root, width)
    end
    local content = GC.SellUI.content
    assert.equal(760 - 16, content.width) -- ROW_WIDTH = width - panelLeft - panelRightInset (8+8); tracked every event, immediately
    assert.equal(0, #rows) -- but no row rebuild has run yet -- it is still deferred
    assert.is_true(#timers >= 2)

    -- Every stale (superseded) resize callback is inert; only the last-scheduled one renders.
    for i = 1, #timers - 1 do timers[i].callback() end
    rows = GC.SellUI.rows
    assert.equal(0, #rows)
    timers[#timers].callback()
    rows = GC.SellUI.rows
    assert.is_true(#rows > 0)
    assert.equal("commodity:42", rows[1].position.positionKey)
  end)

  -- A mistaken "Set cost" entry used to have no way back out short of raw SavedVariables
  -- surgery. "What you paid" rows for a hand-entered batch now get a Remove affordance;
  -- goldcap/auction_house rows are evidence-backed and never do, matching Core/Acquisitions'
  -- own RemoveManual refusal.
  it("shows a remove button only on a manual 'What you paid' row", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {
        { source = "manual", ids = { "acq:1" }, unitCost = 100, totalCost = 100,
          originalQty = 1, remainingQty = 1, evidence = "manual" },
        { source = "goldcap", ids = { "acq:2" }, unitCost = 50, totalCost = 50,
          originalQty = 1, remainingQty = 1, evidence = "captured" },
      }, ownedLots = {} }
    end
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
      exposureQty = 2, knownQty = 2, knownCost = 150, listedValue = 0, sources = {} }
    local rows = topRows(GC, { p })
    rows[1].scripts.OnClick(rows[1])
    -- rows[2] is "detail", rows[3] the "What you paid" group heading, then one row per batch.
    local manualRow, goldcapRow = rows[4], rows[5]
    assert.equal("batch", manualRow.kind)
    assert.equal("manual", manualRow.batch.source)
    assert.is_true(manualRow.action.shown)
    assert.equal("Remove", manualRow.action.label)
    assert.equal("batch", goldcapRow.kind)
    assert.equal("goldcap", goldcapRow.batch.source)
    assert.is_false(goldcapRow.action.shown)
  end)

  -- The armed/disarm two-click shape onRepostClick already uses for a cancel: an explicit
  -- first-click label change, a second click within the window that actually acts.
  it("arms then confirms removal of a single manual batch and refreshes", function()
    local removed = {}
    local GC = load(620, { calls = {} })
    GC.Acquisitions.RemoveManual = function(id) removed[#removed + 1] = id; return true end
    local refreshes = 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1 end
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {
        { source = "manual", ids = { "acq:1" }, unitCost = 100, totalCost = 100,
          originalQty = 1, remainingQty = 1, evidence = "manual" },
      }, ownedLots = {} }
    end
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
      exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, sources = {} }
    local rows = topRows(GC, { p })
    rows[1].scripts.OnClick(rows[1])
    local row = rows[4]
    assert.equal("Remove", row.action.label)
    row.action.scripts.OnClick()
    assert.equal("armed", row.removeStage)
    assert.equal("Remove?", row.action.label)
    assert.equal(0, #removed)
    assert.equal(0, refreshes)
    row.action.scripts.OnClick()
    assert.same({ "acq:1" }, removed)
    assert.equal(1, refreshes)
    assert.is_nil(row.removeStage)
    assert.equal("Remove", row.action.label)
  end)

  -- "What you paid" collapses adjacent identical purchases into one counted line
  -- (SellViewModel.Expansion); a manual run's Remove button has to take every batch behind it
  -- with it, not just the one the collapsed line happens to keep a reference to.
  it("removes every batch in a collapsed manual run on one confirm", function()
    local removed = {}
    local GC = load(620, { calls = {} })
    GC.Acquisitions.RemoveManual = function(id) removed[#removed + 1] = id; return true end
    local refreshes = 0
    GC.Sell.Refresh = function() refreshes = refreshes + 1 end
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {
        { source = "manual", ids = { "acq:1", "acq:2" }, purchases = 2, unitCost = 100,
          totalCost = 200, originalQty = 2, remainingQty = 2, evidence = "manual" },
      }, ownedLots = {} }
    end
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
      exposureQty = 2, knownQty = 2, knownCost = 200, listedValue = 0, sources = {} }
    local rows = topRows(GC, { p })
    rows[1].scripts.OnClick(rows[1])
    local row = rows[4]
    row.action.scripts.OnClick()
    row.action.scripts.OnClick()
    assert.same({ "acq:1", "acq:2" }, removed)
    assert.equal(1, refreshes)
  end)

  -- Expansion's collapse key guarantees every id in one run shares a source, so a mixed run
  -- cannot occur through the real collapse -- this stands in for that invariant breaking, to
  -- prove the button check itself (source == "manual"), not just today's caller.
  it("gives no button when a run's source is not manual", function()
    local GC = load(620, { calls = {} })
    GC.SellViewModel.Expansion = function()
      return { note = "FIFO allocations", batches = {
        { source = "mixed", ids = { "acq:1", "acq:2" }, purchases = 2, unitCost = 100,
          totalCost = 200, originalQty = 2, remainingQty = 2, evidence = "unknown evidence" },
      }, ownedLots = {} }
    end
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
      exposureQty = 2, knownQty = 2, knownCost = 200, listedValue = 0, sources = {} }
    local rows = topRows(GC, { p })
    rows[1].scripts.OnClick(rows[1])
    assert.is_false(rows[4].action.shown)
  end)

  -- The empty-state panel is the only thing standing between "nothing rendered" and "the tab is
  -- broken" -- a swapped copy string, a dropped Hide(), or a flipped `#entries == 0` branch would
  -- all leave the row list silently blank, and nothing above this describe block would notice.
  describe("empty state", function()
    it("says nothing is in bags or listed when the default filter has no positions at all", function()
      local GC = load(620, { calls = {} })
      local _, container = topRows(GC, {})
      assert.is_true(container.empty:IsShown())
      assert.equal("NOTHING TO SELL", container.empty.title:GetText())
      assert.equal("Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you"
        .. " can sell shows up here with a price ready.", container.empty.line:GetText())
    end)

    -- Three emptinesses, three different next moves. The copy this replaced said "No items
    -- match this filter" for all of them, which told a player nothing about what to do.
    it("names the CHIP that emptied the deck, not just that it is empty", function()
      local GC = load(620, { calls = {} })
      -- Bag stock the Auction House has not answered on yet: on the deck, but not READY.
      GC.SellState.positions = {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {} },
      }
      local container = GC.SellUI.container
      container.filterButtons.ready.scripts.OnClick()
      assert.is_true(container.empty:IsShown())
      assert.equal("STILL PRICING", container.empty.title:GetText())
      assert.equal("The auction house is still answering. Items show up here as their prices arrive.",
        container.empty.line:GetText())

      -- Same deck, same stock, the other chip: this one is about the cost basis, and saying so
      -- is what stops a player hunting for stock that is right there.
      container.filterButtons.ready.scripts.OnClick()
      container.filterButtons.nocost.scripts.OnClick()
      assert.equal("EVERY COST IS KNOWN", container.empty.title:GetText())
      assert.equal("Every item in your bags already has what you paid on record. Turn off NO COST to see"
        .. " them all.", container.empty.line:GetText())
    end)

    it("says the OTHER deck holds everything rather than claiming nothing exists", function()
      local GC = load(620, { calls = {} })
      GC.SellState.positions = {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {} },
      }
      local container = GC.SellUI.container
      container.deckButtons.listed.scripts.OnClick()
      assert.is_true(container.empty:IsShown())
      assert.equal("NO AUCTIONS UP", container.empty.title:GetText())
      assert.equal("No live auctions on this character. What you post shows up here, with what to cancel"
        .. " and what to leave.", container.empty.line:GetText())
    end)

    it("hides once a render produces at least one row", function()
      local GC = load(620, { calls = {} })
      local _, container = topRows(GC, {
        { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
          exposureQty = 1, knownQty = 1, knownCost = 100, listedValue = 0, bagQty = 1,
          listedQty = 0, sources = {} },
      })
      assert.is_false(container.empty:IsShown())
    end)
  end)

  -- YOU GET answers "what does this row fetch if I click Post". A normal item posts ONE stack
  -- (PostItem pins a single ItemLocation), so counting the bag SUM quoted a figure four fifths
  -- of which would still be sitting in the bags after the click.
  it("[S11] counts YOU GET over what one click lists, not over the whole bag total", function()
    local GC = load(620, { calls = {} })
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Blade", positionKey = "item:42:100:0:0", coverage = "UNKNOWN",
        exposureQty = 0, knownQty = 0, knownCost = 0, listedValue = 0, bagQty = 100,
        postableQty = 20, listedQty = 0, sources = {}, status = "UNLISTED",
        postRecommendation = { unit = 10000 } },
    })
    assert.equal(helper.money("1g"), rows[1].cells.price.text)
    assert.equal(helper.money("19g"), rows[1].cells.gross.text) -- 20 at 1g, less the 5% cut
  end)

  -- "cancelqueue" is a transient FOCUS state, not a deck, and nothing ever cleared it: one press
  -- of the CANCEL control left the tab rendering the queue's own order for the rest of the
  -- session, with these chips lighting up over a list they could not narrow.
  it("[S14] a filter chip takes the tab back to the deck it belongs to", function()
    local GC = load(620, { calls = {} })
    local container = GC.SellUI.container
    local chip = container.filterButtons.ready
    GC.SellState.filterMode = "cancelqueue"
    -- The chips are disabled on the listed deck, so this is the cancel queue's own restore.
    chip.scripts.OnClick(chip)
    assert.equal("listed", GC.SellState.filterMode)
  end)

  -- The row after the redesign: two figures, each with a second line that answers before the
  -- position is opened, and a tag on the stock line only when something is off.
  describe("the row's second lines and tag", function()
    local BOOK = {
      { unitPrice = 179000, quantity = 35 }, { unitPrice = 179500, quantity = 85 },
      { unitPrice = 181500, quantity = 240 }, { unitPrice = 184000, quantity = 410 },
    }
    local function stock(over)
      local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 40, knownQty = 40, knownCost = 4000000, bagQty = 40, listedQty = 0, sources = {},
        freshMarketUnit = 179000, displayMarketUnit = 179000, levels = BOOK,
        postRecommendation = { unit = 181500 } }
      for key, value in pairs(over or {}) do p[key] = value end
      return p
    end

    -- A price about to be posted is the newest listing at its price, and the auction house sells
    -- the newest first: the 240 already at it are behind, the 120 under it ahead -- the count THE
    -- BOOK's marker shows (SellViewModel.UnitsAhead).
    it("says how much stock is queued under the price and lights the level it lands on", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock() })
      assert.equal("120 ahead", rows[1].priceStand.text)
      assert.is_true(rows[1].priceStand.shown)
      local GOLD = GC.Theme.color.gold
      assert.same({ GOLD[1], GOLD[2], GOLD[3], 1 }, rows[1].standMarks[3].colorTexture)
      assert.same({ 1, 1, 1, 0.32 }, rows[1].standMarks[1].colorTexture)
      assert.same({ 1, 1, 1, 0.10 }, rows[1].standMarks[4].colorTexture)
    end)

    it("says first in line, in green, when nothing at or under the price is not the player's own", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ postRecommendation = { unit = 178900 } }) })
      assert.equal("first in line", rows[1].priceStand.text)
      assert.same({ 0, 1, 0, 1 }, rows[1].priceStand.color)
      -- Matching the cheapest is first in line too: the newest listing at a price sells first.
      rows = topRows(GC, { stock({ postRecommendation = { unit = 179000 } }) })
      assert.equal("first in line", rows[1].priceStand.text)
    end)

    -- goldcap-addon#59: the auction window listed a rival's 1g70s above the player's own 1g70s and
    -- GoldCap said "first in line". A lot level with a rival is tied; a commodity about to be
    -- posted is still first at its price (above), an item about to be posted is tied.
    it("says a lot level with a rival's listing is tied with it, never first in line", function()
      local GC = load(620, { calls = {} })
      local lot = stock({ bagQty = 0, listedQty = 20, listedValue = 20 * 179000 })
      local rows = topRows(GC, { lot }, "listed")
      assert.equal("tied with 35", rows[2].priceStand.text)
      local DIM = GC.Theme.color.fgDim
      assert.same({ DIM[1], DIM[2], DIM[3], 1 }, rows[2].priceStand.color)
      -- The player's own 20 at that price are no rival: the rival's 35 alone are counted.
      lot.levels = { { unitPrice = 179000, quantity = 55, ownerQty = 20 }, { unitPrice = 181500, quantity = 240 } }
      rows = topRows(GC, { lot }, "listed")
      assert.equal("tied with 35", rows[2].priceStand.text)
      lot.levels = { { unitPrice = 179000, quantity = 20, ownerQty = 20 }, { unitPrice = 181500, quantity = 240 } }
      rows = topRows(GC, { lot }, "listed")
      assert.equal("first in line", rows[2].priceStand.text)
    end)

    it("says an item about to be posted at a rival's price is tied with it", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ positionKey = "item:42:0:0:0", postRecommendation = { unit = 179000 } }) })
      assert.equal("tied with 35", rows[1].priceStand.text)
      rows = topRows(GC, { stock({ positionKey = "item:42:0:0:0", postRecommendation = { unit = 178900 } }) })
      assert.equal("first in line", rows[1].priceStand.text)
    end)

    it("leaves the standing empty rather than claiming an empty queue when there is no book", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ levels = false }) })
      assert.equal("", rows[1].priceStand.text)
      assert.same({ 1, 1, 1, 0 }, rows[1].standMarks[1].colorTexture)
    end)

    it("counts a live lot's standing in the watch blue, as stock under it", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ bagQty = 0, listedQty = 20, listedValue = 3680000 }) }, "listed")
      -- rows[1] is the deck's section heading. The words sit under the marks, as on DEALS.
      assert.equal("360 ahead", rows[2].priceStand.text)
      assert.is_nil(rows[2].itemStock.text:find("ahead", 1, true))
      local WATCH = GC.Theme.color.watch
      assert.same({ WATCH[1], WATCH[2], WATCH[3], 1 }, rows[2].standMarks[4].colorTexture)
    end)

    -- Owner's MY LOTS (2026-11-21): a lot behind more price levels than there are marks showed five
    -- grey ticks and no words. The last mark lights.
    it("lights the last mark for a lot standing past every mark", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ bagQty = 0, listedQty = 20, listedValue = 20 * 999999 }) }, "listed")
      local marks = rows[2].standMarks
      local WATCH = GC.Theme.color.watch
      assert.same({ WATCH[1], WATCH[2], WATCH[3], 1 }, marks[#marks].colorTexture)
      assert.same({ 1, 1, 1, 0.32 }, marks[1].colorTexture)
      assert.truthy(rows[2].priceStand.text:find("ahead", 1, true))
    end)

    -- The count under a lot says that cheaper units sell first, in amber on MY LOTS (owner's
    -- design, 2026-11-21: "92 cheaper ahead of you"), with the row's Cancel lot there when the
    -- cancel queue holds it. A lot priced far under the market wears its price in red -- that
    -- figure is the problem.
    it("golds the units ahead of a lot worth cancelling, and reddens a price that is far too low", function()
      local GC = load(620, { calls = {} })
      local lot = stock({ bagQty = 0, listedQty = 20, listedValue = 3680000 })
      GC.Theme.color.amber = { 0.96, 0.77, 0.41 }
      GC.SellState.cancelEntries = { { positionKey = lot.positionKey, auctionID = 1 } }
      local rows = topRows(GC, { lot }, "listed")
      assert.equal("360 ahead", rows[2].priceStand.text)
      local GOLDHI = GC.Theme.color.goldHi or GC.Theme.color.gold
      assert.same({ GOLDHI[1], GOLDHI[2], GOLDHI[3], 1 }, rows[2].priceStand.color)
      assert.equal("Cancel lot", rows[2].action.label)
      local FG = GC.Theme.color.fg
      assert.same({ FG[1], FG[2], FG[3], 1 }, rows[2].cells.price.color)

      GC.SellState.cancelEntries = { { positionKey = lot.positionKey, auctionID = 1, urgent = true } }
      rows = topRows(GC, { lot }, "listed")
      local RED = GC.Theme.color.red
      assert.same({ RED[1], RED[2], RED[3], 1 }, rows[2].cells.price.color)
    end)

    -- Owner, 2026-10-15/16: two Frozen Spellthread bought at 600g, listed at 978g 99s, read 1,957 on
    -- MY LOTS with the margin under it, and the 5% the mail never brings was in the 1,957.
    it("says on MY LOTS what the lots bring in after the 5% cut, the figure the margin is of", function()
      local GC = load(620, { calls = {} })
      local lot = stock({ bagQty = 0, listedQty = 2, listedValue = 19579800, exposureQty = 2,
        knownQty = 2, knownCost = 12000000,
        ownedLots = { { auctionID = 1, quantity = 2, unitPrice = 9789900 } } })
      local rows = topRows(GC, { lot }, "listed")
      assert.equal(helper.money("1860g"), rows[2].cells.listed.text) -- 1,860g 08s, not 1,957g 98s
      assert.equal("+55%", rows[2].grossNote.text)
    end)

    -- Owner, 2026-10-16: Arcanoweave Lining at 278g on 269g 99s paid read -3%, and is -2.2%.
    it("rounds the margin to the nearest percent, and a loss under one percent still reads as one", function()
      local GC = load(620, { calls = {} })
      local function margin(unit, paid)
        local rows = topRows(GC, { stock({ knownQty = 1, knownCost = paid, exposureQty = 1,
          postRecommendation = { unit = unit } }) })
        return rows[1].grossNote.text, rows[1].grossNote.color
      end
      assert.equal("-2%", (margin(2780000, 2699900)))
      local text, color = margin(630000, 600000) -- 598500 back on 600000 paid: -0.25%
      assert.equal("-0%", text)
      assert.same({ 1, 0, 0, 1 }, color)
    end)

    it("puts the margin under YOU GET, and names a missing receipt instead of a number", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock() })
      assert.equal("+72%", rows[1].grossNote.text) -- 18g15s less the 5% cut, over 10g paid
      assert.same({ 0, 1, 0, 1 }, rows[1].grossNote.color)
      rows = topRows(GC, { stock({ coverage = "UNKNOWN", knownQty = 0 }) })
      assert.equal("no cost", rows[1].grossNote.text)
    end)

    -- Owner, ruRU, Forever beta 2026-10-01: "нет себестоимости" under YOU GET ran across the
    -- price column's queue line, and the fix may not be an ellipsis either -- text is read in
    -- full. So a column is at least as wide as its longest heading and second line.
    it("widens a figure column to fit its longest translation instead of cutting it", function()
      textWidth = function(fs) return #(fs.text or "") * 7 end
      local GC = load(620, { calls = {} })
      GC.Locales.longtest = { ["no cost"] = string.rep("n", 30), ["YOU GET"] = string.rep("y", 20) }
      GC.ActivateLocale("longtest")
      local rows = topRows(GC, { stock({ coverage = "UNKNOWN", knownQty = 0 }) })
      local row = rows[1]
      textWidth = nil
      GC.ActivateLocale(nil)
      assert.equal(string.rep("n", 30), row.grossNote.text)
      assert.is_true(row.cells.gross.width >= 30 * 7, "the column must hold its second line whole")
      -- Held by both edges of its own column: it can neither spill left nor be cut short.
      local anchors = {}
      for _, p in ipairs(row.grossNote.points) do anchors[p.point] = p.relative end
      assert.equal(row.cells.gross, anchors.LEFT)
      assert.equal(row.cells.gross, anchors.RIGHT)
    end)

    it("puts the second lines away on a pooled row that stops being a position", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock() })
      rows[1].scripts.OnClick(rows[1])
      assert.equal("drawer", rows[2].kind)
      assert.is_false(rows[2].priceStand.shown)
      assert.is_false(rows[2].grossNote.shown)
      assert.is_false(rows[2].standMarks[1].shown)
    end)

    it("tags a row the post queue left out with the reason, and a ready row with nothing", function()
      local GC = load(620, { calls = {} })
      GC.SellState.queueSkipped = { { positionKey = "commodity:42", reason = "no_fresh_price" },
        { positionKey = "commodity:43", reason = "below_breakeven" } }
      local rows = topRows(GC, { stock(), stock({ positionKey = "commodity:43", itemID = 43 }),
        stock({ positionKey = "commodity:44", itemID = 44 }) })
      local WATCH = "|cff59b8e6no live price|r"
      assert.matches(WATCH, rows[1].itemStock.text, 1, true)
      -- A loss is the red margin under YOU GET, not a second set of words beside the stock.
      assert.is_nil(rows[2].itemStock.text:find("below", 1, true))
      assert.is_nil(rows[2].itemStock.text:find("no live price", 1, true))
      assert.is_nil(rows[3].itemStock.text:find("no live price", 1, true))
    end)

    it("tags uncosted stock with how many units have no receipt", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ coverage = "PARTIAL", knownQty = 10 }) })
      assert.matches("no cost for 30", rows[1].itemStock.text, 1, true)
    end)

    -- Owner's client, 2026-11-10: a position with a cost on 2 of its 6 units, and a queue reason
    -- in the tag's place, read a bare "no cost" under YOU GET, as if nothing were known of it.
    it("says under YOU GET how many units have no cost when only some do, whatever the tag says", function()
      local GC = load(620, { calls = {} })
      GC.SellState.queueSkipped = { { positionKey = "commodity:42", reason = "below_deposit" } }
      local rows = topRows(GC, { stock({ coverage = "PARTIAL", knownQty = 10 }) })
      assert.equal("no cost for 30", rows[1].grossNote.text)
      local none = topRows(GC, { stock({ coverage = "UNKNOWN", knownQty = 0 }) })
      assert.equal("no cost", none[1].grossNote.text)
      -- Counted over the bags and the listed units together: 1 and 5, a cost on 2.
      local held = topRows(GC, { stock({ coverage = "PARTIAL", knownQty = 2, heldQty = 6, exposureQty = 5 }) })
      assert.equal("no cost for 4", held[1].grossNote.text)
      GC.SellState.queueSkipped = {}
      held = topRows(GC, { stock({ coverage = "PARTIAL", knownQty = 2, heldQty = 6, exposureQty = 5 }) })
      assert.matches("no cost for 4", held[1].itemStock.text, 1, true) -- the tag counts the same units
    end)

    it("leads with a lot standing far below market, over every other tag", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { stock({ bagQty = 0, listedQty = 20, listedValue = 3680000,
        coverage = "PARTIAL", knownQty = 10, facts = { underpriced = true } }) }, "listed")
      assert.matches("|cffff0000far below market|r", rows[2].itemStock.text, 1, true)
    end)
  end)

  -- "TO POST 17" over a list of three rows that could be posted (seen in game): the number
  -- counted everything the deck HOLDS -- stock in the mail or the bank folded away under NOT ON
  -- HAND, purchases not yet identified -- where a seller reads it as what there is to post.
  it("counts what can be posted on the deck switch, not everything the deck holds", function()
    local GC = load(620, { calls = {} })
    local function position(id, fields)
      local entry = { itemID = id, itemName = "Item " .. id, positionKey = "commodity:" .. id,
        coverage = "COMPLETE", exposureQty = 5, knownQty = 5, knownCost = 50, sources = {} }
      for key, value in pairs(fields) do entry[key] = value end
      return entry
    end
    local _, container = topRows(GC, {
      position(1, { bagQty = 5, listedQty = 0 }),
      position(2, { bagQty = 3, listedQty = 7 }),          -- on both decks: counted on both
      position(3, { bagQty = 0, listedQty = 0 }),          -- in the mail or the bank
      position(4, { bagQty = 0, listedQty = 0 }),
      position(5, { bagQty = 0, listedQty = 0, unresolved = true }), -- bought, not yet identified
      position(6, { bagQty = 0, listedQty = 4 }),
    })
    GC.SellView.paintDeck()
    -- The count lit in gold, through the translation's own "%d" (owner, 2026-10-09).
    local gold = GC.Theme.color.goldHi or GC.Theme.color.gold
    assert.equal("TO POST " .. GC.Sell._InlineColor(gold, "2"), container.deckButtons.post.label)
    assert.equal("MY LOTS 2", helper.plain(container.deckButtons.listed.label))
  end)

  describe("the not-on-hand fold", function()
    local function onHand()
      return { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 50, bagQty = 5, listedQty = 0, sources = {} }
    end
    local function ghost(id)
      return { itemID = id, itemName = "Gone", positionKey = "commodity:" .. id, coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 50, bagQty = 0, listedQty = 0, sources = {} }
    end
    local function kinds(rows)
      local out = {}
      for _, row in ipairs(rows) do if row.shown then out[#out + 1] = row.kind end end
      return out
    end

    it("folds a tail of not-on-hand positions under one counted heading", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { onHand(), ghost(43), ghost(44) })
      assert.same({ "position", "fold" }, kinds(rows))
      assert.matches("^%+ NOT ON HAND 2", rows[2].sectionLabel.text)
    end)

    it("opens and shuts on a click, and stays as the player left it across renders", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { onHand(), ghost(43), ghost(44) })
      rows[2].scripts.OnClick(rows[2])
      assert.same({ "position", "fold", "position", "position" }, kinds(rows))
      assert.matches("^%- NOT ON HAND 2", rows[2].sectionLabel.text)
      GC.SellUI.List.RenderRows()
      assert.same({ "position", "fold", "position", "position" }, kinds(rows))
      rows[2].scripts.OnClick(rows[2])
      assert.same({ "position", "fold" }, kinds(rows))
    end)

    -- The fold and the open position are GC.SellUI's fields, and a row's click reads them when it
    -- runs. A row that kept the table or the flag it was built with would open nothing, or fold
    -- the wrong way, once anything else put a new value there.
    it("reads the fold and the open position from GC.SellUI when clicked, not from what it was built with", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { onHand(), ghost(43), ghost(44) })
      GC.SellUI.showNotOnHand = true
      GC.SellUI.List.RenderRows()
      assert.same({ "position", "fold", "position", "position" }, kinds(rows))
      rows[2].scripts.OnClick(rows[2])
      assert.is_false(GC.SellUI.showNotOnHand)
      assert.same({ "position", "fold" }, kinds(rows))
      local key = rows[1].position.positionKey
      GC.SellUI.expanded = {}
      rows[1].scripts.OnClick(rows[1])
      assert.is_true(GC.SellUI.expanded[key])
    end)

    it("does not fold when nothing on the deck is on hand", function()
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { ghost(43), ghost(44) })
      assert.same({ "position", "position" }, kinds(rows))
    end)

    it("opens by itself under NO COST, where Set cost for those positions lives", function()
      local GC = load(620, { calls = {} })
      local noCost = ghost(43); noCost.coverage = "UNKNOWN"
      local partial = onHand(); partial.coverage = "PARTIAL"
      GC.SellUI.chips.nocost = true
      local rows = topRows(GC, { partial, noCost })
      assert.same({ "position", "fold", "position" }, kinds(rows))
    end)
  end)

  it("keeps one position open at a time", function()
    local GC = load(620, { calls = {} })
    local function p(id)
      return { itemID = id, itemName = "Ore", positionKey = "commodity:" .. id, coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 50, bagQty = 5, listedQty = 0, sources = {} }
    end
    local rows = topRows(GC, { p(42), p(43) })
    rows[1].scripts.OnClick(rows[1])
    assert.equal("drawer", rows[2].kind)
    local second
    for _, row in ipairs(rows) do
      if row.shown and row.kind == "position" and row.position.itemID == 43 then second = row end
    end
    second.scripts.OnClick(second)
    local drawers = 0
    for _, row in ipairs(rows) do
      if row.shown and row.kind == "drawer" then
        drawers = drawers + 1
        assert.equal(43, row.position.itemID)
      end
    end
    assert.equal(1, drawers)
    -- And a click on the open one shuts it.
    for _, row in ipairs(rows) do
      if row.shown and row.kind == "position" and row.position.itemID == 43 then row.scripts.OnClick(row) break end
    end
    for _, row in ipairs(rows) do assert.is_false(row.shown and row.kind == "drawer") end
  end)

  it("says the status in the dock, beside the bulk action, as well as in the toolbar", function()
    local GC, root = load(620, { calls = {} })
    local _, container = topRows(GC, {})
    GC.Sell.OnPostError()
    assert.is_truthy(root.status.text)
    assert.equal(root.status.text, container.dockStatus.text)
  end)

  it("keeps only PROCEEDS in the dock's ledger when the window is narrow", function()
    local GC, root = load(600, { calls = {} })
    local _, container = topRows(GC, { { itemID = 42, itemName = "Ore", positionKey = "commodity:42",
      coverage = "COMPLETE", exposureQty = 1, knownQty = 1, knownCost = 100, listedQty = 1, listedValue = 10000,
      status = "LISTED", sources = {}, ownedLots = { { auctionID = 9, quantity = 1, unitPrice = 10000 } } } }, "listed")
    assert.is_true(container.summary.total.shown)
    assert.is_false(container.summary.profit.shown)
    assert.equal(container.summaryLabels.total, container.dockStatus.points[2].relative)
    root.scripts.OnSizeChanged(root, 900)
    assert.is_true(container.summary.profit.shown)
    assert.equal(container.summaryLabels.profit, container.dockStatus.points[2].relative)
  end)
  -- What a position opens into: a panel beside the list, not ten rows inside it.
  describe("the detail panel", function()
    local function p(id, over)
      local value = { itemID = id, itemName = "Ore " .. id, positionKey = "commodity:" .. id,
        coverage = "COMPLETE", exposureQty = 5, knownQty = 5, knownCost = 50, bagQty = 5,
        listedQty = 0, sources = {} }
      for key, field in pairs(over or {}) do value[key] = field end
      return value
    end

    it("opens beside the list, names the item, and leaves the list where it was", function()
      local GC = load(1100, { calls = {} })
      local rows, container = topRows(GC, { p(42), p(43) })
      assert.is_false(container.inspector.shown)
      rows[1].scripts.OnClick(rows[1])
      assert.is_true(container.inspector.shown)
      assert.equal("Ore 42", container.inspector.name.text)
      assert.equal("×5 in bags", container.inspector.stock.text)
      -- The second position is still the second thing in the list: nothing was pushed under it.
      local listed = {}
      for _, row in ipairs(rows) do
        if row.shown and not row.inPanel then listed[#listed + 1] = row.position.itemID end
      end
      assert.same({ 42, 43 }, listed)
    end)

    it("has a column of its own on a wide window and lies over the list on a narrow one", function()
      local wide = load(1100, { calls = {} })
      local rows, container = topRows(wide, { p(42) })
      local header
      header = container.header
      rows[1].scripts.OnClick(rows[1])
      -- The short SetPoint form: (point, x, y), which the double files under `relative`.
      assert.equal(-(340 + 28), header.points[2].relative)

      local narrow = load(620, { calls = {} })
      rows, container = topRows(narrow, { p(42) })
      header = container.header
      rows[1].scripts.OnClick(rows[1])
      assert.is_true(container.inspector.shown)
      assert.equal(0, header.points[2].relative)
      assert.is_true(container.inspector.mouseEnabled)
    end)

    it("gives the list its width back when it shuts, from its own close button", function()
      local GC = load(1100, { calls = {} })
      local rows, container = topRows(GC, { p(42) })
      rows[1].scripts.OnClick(rows[1])
      assert.equal(1100 - 340 - 28, GC.SellUI.content.width)
      container.inspector.close.scripts.OnClick()
      assert.is_false(container.inspector.shown)
      assert.equal(1100, GC.SellUI.content.width)
      for _, row in ipairs(rows) do assert.is_false(row.shown and row.inPanel) end
    end)

    -- The 3C design (2026-10-10): Escape shuts the panel and goes no further, so the window's own
    -- Escape is the next press's; every other key goes on; in combat the panel stands down.
    it("shuts on Escape and keeps it, passes every other key on, and stands down in combat", function()
      local GC = load(1100, { calls = {} })
      local rows, container = topRows(GC, { p(42) })
      local inspector = container.inspector
      local passed
      inspector.SetPropagateKeyboardInput = function(_, on) passed = on end
      local later = {}
      local savedTimer, savedCombat = _G.C_Timer, _G.InCombatLockdown
      _G.C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
      rows[1].scripts.OnClick(rows[1])
      inspector.scripts.OnKeyDown(inspector, "W")
      assert.is_true(passed)
      assert.is_true(inspector.shown)
      inspector.scripts.OnKeyDown(inspector, "ESCAPE")
      assert.is_false(passed)
      assert.is_false(inspector.shown)
      later[1]()
      assert.is_true(passed) -- the keys go on again once the panel is gone
      rows[1].scripts.OnClick(rows[1])
      _G.InCombatLockdown = function() return true end
      passed = nil
      inspector.scripts.OnKeyDown(inspector, "ESCAPE")
      assert.is_nil(passed)
      assert.is_true(inspector.shown)
      _G.C_Timer, _G.InCombatLockdown = savedTimer, savedCombat
    end)

    -- It came out smoothly and then just vanished (owner, 2026-10-11): the kit's slider takes it in
    -- and out (spec/kit_surface_spec.lua drives one frame by frame). This suite's theme has none, so
    -- a stand-in says what the panel asked of it.
    it("asks the slider to bring it in and take it out, and lets Escape go while it leaves", function()
      local GC = load(1100, { calls = {} })
      local rows, container = topRows(GC, { p(42), p(43) })
      local inspector = container.inspector
      local asked, leaving = {}, false
      inspector.slider = {
        Open = function() asked[#asked + 1] = "open"; leaving = false; inspector:Show() end,
        Shut = function() asked[#asked + 1] = "shut"; leaving = true end,
        Leaving = function() return leaving end,
      }
      local passed
      inspector.SetPropagateKeyboardInput = function(_, on) passed = on end
      rows[1].scripts.OnClick(rows[1])
      assert.same({ "open" }, asked)
      inspector.close.scripts.OnClick()
      assert.same({ "open", "shut" }, asked)
      assert.equal(1100, GC.SellUI.content.width) -- the list has its width back already
      inspector.scripts.OnKeyDown(inspector, "ESCAPE")
      assert.is_true(passed) -- shut already: this Escape is the window's
      rows[2].scripts.OnClick(rows[2])
      assert.equal("open", asked[#asked])
      assert.equal("Ore 43", inspector.name.text)
    end)

    it("shuts when the open position is no longer on the deck", function()
      local GC = load(620, { calls = {} })
      local rows, container = topRows(GC, { p(42) })
      rows[1].scripts.OnClick(rows[1])
      assert.is_true(container.inspector.shown)
      container.deckButtons.listed.scripts.OnClick()
      assert.is_false(container.inspector.shown)
    end)

    -- The dock's next is the marked item below its own, then round from the top, and moving on
    -- takes an open panel along (owner, 2026-10-11: posting the third item shut its panel and
    -- put the first in the dock).
    it("goes on to the item below the dock's, round from the top, with its panel", function()
      local GC = load(1100, { calls = {} })
      local values = { p(41), p(42), p(43), p(44) }
      GC.SellState.queueEntries = {}
      for _, value in ipairs(values) do
        local queue = GC.SellState.queueEntries
        queue[#queue + 1] = { positionKey = value.positionKey, postableQty = 5, unitPrice = 100 }
      end
      local rows, container = topRows(GC, values)
      local function listed()
        local out = {}
        for _, row in ipairs(rows) do
          if row.shown and row.kind == "position" and not row.inPanel then out[#out + 1] = row end
        end
        return out
      end
      local names = {}
      for _, row in ipairs(listed()) do names[#names + 1] = row.position.itemName end
      local third = listed()[3]
      third.scripts.OnClick(third)
      assert.equal(names[3], container.queueLabel.text)
      assert.matches("then " .. names[4], container.dockSub.text, 1, true)
      GC.SellView.moveOn(third.position.positionKey)
      GC.SellUI.List.RenderRows()
      assert.equal(names[4], container.queueLabel.text)
      assert.equal(names[4], container.inspector.name.text)
      assert.is_true(container.inspector.shown)
      assert.matches("then " .. names[1], container.dockSub.text, 1, true)
    end)

    -- One place to post from (owner, 2026-10-10): opening an item with stock puts it in the dock,
    -- and the panel carries no Post of its own.
    it("puts the item in the dock for stock in the bags, and carries no button of its own", function()
      local GC = load(620, { calls = {} })
      local rows, container = topRows(GC, { p(42) })
      rows[1].scripts.OnClick(rows[1])
      assert.equal("drawer", rows[2].kind)
      assert.is_false(rows[2].action.shown)
      assert.equal("commodity:42", GC.SellState.dockKey)
      assert.equal("Ore 42", container.queueLabel.text)

      local listedOnly = load(620, { calls = {} })
      rows = topRows(listedOnly, { p(42, { bagQty = 0, listedQty = 5, listedValue = 500 }) }, "listed")
      rows[2].scripts.OnClick(rows[2]) -- rows[1] is the deck's section heading
      local head
      for _, row in ipairs(rows) do if row.shown and row.kind == "drawer" then head = row end end
      assert.is_table(head)
      assert.is_false(head.action.shown)
    end)

    it("washes a hovered list row and nothing inside the panel", function()
      _G.GameTooltip = nil
      local GC = load(620, { calls = {} })
      local rows = topRows(GC, { p(42) })
      rows[1].scripts.OnClick(rows[1])
      rows[1].scripts.OnEnter(rows[1])
      assert.is_true(rows[1].highlight.shown)
      rows[2].scripts.OnEnter(rows[2])
      assert.is_false(rows[2].highlight.shown)
    end)
  end)
  describe("the search box", function()
    local function p(id, name)
      return { itemID = id, itemName = name, positionKey = "commodity:" .. id, coverage = "COMPLETE",
        exposureQty = 5, knownQty = 5, knownCost = 50, bagQty = 5, listedQty = 0, sources = {} }
    end
    local function names(rows)
      local out = {}
      for _, row in ipairs(rows) do
        if row.shown and row.kind == "position" then out[#out + 1] = row.position.itemName end
      end
      return out
    end
    local function type_(container, text)
      container.search:SetText(text)
      container.search.scripts.OnTextChanged(container.search, true)
    end

    it("narrows the list to the names that contain what was typed, whatever its case", function()
      local GC = load(800, { calls = {} })
      local rows, container = topRows(GC, { p(1, "Arcanoweave"), p(2, "Arcanoweave Lining"), p(3, "Pygmy Oil") })
      type_(container, "  LINING ")
      assert.same({ "Arcanoweave Lining" }, names(rows))
      type_(container, "")
      assert.same({ "Arcanoweave", "Arcanoweave Lining", "Pygmy Oil" }, names(rows))
    end)

    it("says so when nothing matches, and gives the list back on Escape", function()
      local GC = load(800, { calls = {} })
      local rows, container = topRows(GC, { p(1, "Arcanoweave") })
      type_(container, "zzz")
      assert.same({}, names(rows))
      assert.is_true(container.empty.shown)
      assert.equal("NO MATCH", container.empty.title.text)
      assert.equal("Nothing on this deck matches that search. Clear the box to see everything.",
        container.empty.line.text)
      container.search.scripts.OnEscapePressed(container.search)
      assert.equal("", container.search.text)
      assert.same({ "Arcanoweave" }, names(rows))
    end)

    it("leaves the dock's totals the deck's own while it narrows the rows", function()
      local GC = load(800, { calls = {} })
      GC.SellState.queueEntries = { { positionKey = "commodity:1", postableQty = 5, unitPrice = 100 },
        { positionKey = "commodity:2", postableQty = 5, unitPrice = 100 } }
      local _, container = topRows(GC, { p(1, "Arcanoweave"), p(2, "Pygmy Oil") })
      local before = container.summary.total.text
      assert.truthy(before ~= "")
      type_(container, "pygmy")
      assert.equal(before, container.summary.total.text)
    end)

    it("is not drawn where row 1 has no room for it, and cannot filter from there", function()
      local GC, root = load(800, { calls = {} })
      local rows, container = topRows(GC, { p(1, "Arcanoweave"), p(2, "Pygmy Oil") })
      assert.is_true(container.search.shown)
      type_(container, "pygmy")
      assert.same({ "Pygmy Oil" }, names(rows))
      -- 640 is the window's resize floor; this harness insets the content by 16.
      root.scripts.OnSizeChanged(root, 640)
      assert.is_false(container.search.shown)
      GC.SellUI.List.RenderRows()
      assert.same({ "Arcanoweave", "Pygmy Oil" }, names(rows))
    end)

    -- The Sold receipt's "N MORE IN BAGS · SELL": the post deck on that item, and no post made.
    it("opens on one item for the Sold tab: the post deck, the chips off, the search holding its name", function()
      local env = { calls = {} }
      local GC = load(800, env)
      local rows, container = topRows(GC, { p(1, "Arcanoweave"), p(2, "Pygmy Oil") })
      GC.SellState.filterMode = "listed"
      GC.SellUI.chips.nocost = true
      -- Any auction house call from here is a post nobody clicked for.
      _G.C_AuctionHouse = setmetatable({}, { __index = function(_, k) error("auction house call: " .. k) end })
      GC.Sell.FocusItem("Pygmy Oil")
      _G.C_AuctionHouse = nil
      assert.equal("post", GC.SellState.filterMode)
      assert.is_nil(GC.SellUI.chips.nocost)
      assert.equal("Pygmy Oil", container.search.text)
      assert.same({ "Pygmy Oil" }, names(rows))
      assert.same({}, env.calls)                    -- and no cost recorded either
    end)
  end)
  it("drops the bag line from the panel when it would only repeat the panel's own heading", function()
    local GC = load(620, { calls = {} })
    GC.SellBags.LiveState =
      function() return { bag = 0, slot = 1, stackQty = 5, exactQty = 5, itemID = 42, positionKey = "commodity:42" } end
    local rows = topRows(GC, {
      { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE", exposureQty = 5,
        knownQty = 5, knownCost = 500, listedValue = 0, bagQty = 5, listedQty = 0, sources = { goldcap = 5 } },
    })
    rows[1].scripts.OnClick(rows[1])
    for _, row in ipairs(rows) do
      assert.is_false(row.shown and (row.kind == "listing" or row.kind == "group"), row.kind)
    end
  end)
  -- Under the price chips: only what the box, the red note and the button do not already say.
  it("states the reason for the price alone on a postable head, and nothing when there is none", function()
    local GC = load(620, { calls = {} })
    local p = { itemID = 42, itemName = "Ore", positionKey = "commodity:42", coverage = "COMPLETE",
      exposureQty = 5, knownQty = 5, knownCost = 500, bagQty = 5, listedQty = 0, sources = {},
      recommendation = { action = "post", unit = 28500, belowCost = true } }
    GC.SellViewModel.Expansion = function()
      return { batches = {}, ownedLots = {}, recommendation = p.recommendation,
        factsText = "above the cheapest, within the day's reach · 12 units queued below" }
    end
    local rows = topRows(GC, { p })
    rows[1].scripts.OnClick(rows[1])
    assert.equal("above the cheapest, within the day's reach · 12 units queued below", rows[2].subItem.text)
    local withReason = rows[2].height

    GC.SellViewModel.Expansion = function()
      return { batches = {}, ownedLots = {}, recommendation = p.recommendation }
    end
    GC.SellUI.List.RenderRows()
    assert.equal("", rows[2].subItem.text)
    -- ...and the head gives the paragraph's slot back rather than keeping a gap for it.
    assert.equal(withReason - 24, rows[2].height)
  end)
end)
