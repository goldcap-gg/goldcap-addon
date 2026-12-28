local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- The SELL list draws the rows near the view and no more (UI/Sell/Window.lua). With every
-- entry drawn at once, 498 lots on MY LOTS left the list black in WoW: Forever (owner,
-- 2026-12-02): the client stops drawing once too many textures and strings are shown, and a
-- row is some fifty of them. The scroll area stays as tall as the whole list and every entry
-- keeps its place; only the rows bound change as the list scrolls.
describe("SELL list window", function()
  local GC, OWNED, BAGS
  local VIEW = 400

  -- A frame double that keeps what the window reads: heights, the TOPLEFT offset, the scroll
  -- frame's view and offset (moving it runs OnVerticalScroll, as the client's does), and a
  -- string's height: 60 for a name with "Tall" in it, which wraps, 13 for any other line. Such a name
  -- is wider than any list, so its row is stacked; every other stands on one line.
  local function region(kind, parent)
    local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = v end
    function v:SetPoint(point, _, _, _, y) self.points[point] = y end
    function v:ClearAllPoints() self.points = {} end
    function v:SetSize() end function v:SetWidth() end
    function v:SetHeight(h) self.height = h end
    function v:GetHeight() return kind == "ScrollFrame" and VIEW or self.height or 0 end
    function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
    function v:GetStringHeight() return tostring(self.text or ""):find("Tall", 1, true) and 60 or 13 end
    function v:GetUnboundedStringWidth()
      local text = tostring(self.text or "")
      return text:find("Tall", 1, true) and 5000 or 6 * #helper.plain(text:gsub("|T.-|t", "g"))
    end
    function v:SetLabel(t) self.label = t end
    function v:SetVariant(name) self.variant = name end
    function v:SetScript(n, f) self.scripts[n] = f end
    function v:HookScript(n, f) self.scripts[n] = f end
    function v:Show() self.shown = true end function v:Hide() self.shown = false end
    function v:IsShown() return self.shown end
    function v:Enable() self.enabled = true end function v:Disable() self.enabled = false end
    function v:SetJustifyH() end function v:SetWordWrap() end function v:SetTextColor(...) self.color = { ... } end
    function v:SetMaxLines(n) self.maxLines = n end
    function v:SetSpacing() end
    function v:SetAutoFocus() end function v:SetScrollChild() end
    function v:CreateTexture() return region("Texture", self) end
    function v:SetAllPoints() end function v:SetColorTexture(...) self.colorTexture = { ... } end
    function v:SetTexture() end function v:SetTexCoord() end
    function v:SetTextureSliceMargins() end function v:SetVertexColor() end
    function v:SetFrameStrata() end function v:SetFrameLevel() end
    function v:GetFrameLevel() return 0 end function v:EnableMouse() end
    if kind == "ScrollFrame" then
      v.offset = 0
      function v:GetVerticalScroll() return self.offset end
      function v:SetVerticalScroll(y)
        self.offset = y
        if self.scripts.OnVerticalScroll then self.scripts.OnVerticalScroll(self, y) end
      end
    end
    return v
  end

  local function name(id) return (id % 10 == 3 and "Tall Item " or "Item ") .. id end

  before_each(function()
    _G.time = function() return 100000 end
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    _G.GetCoinTextureString = function(n) return tostring(n) end
    OWNED, BAGS = {}, { [0] = {} }
    _G.C_Container = {
      GetContainerNumSlots = function(bag) return #(BAGS[bag] or {}) end,
      GetContainerItemInfo = function(bag, slot) return (BAGS[bag] or {})[slot] end,
      GetContainerItemLink = function() return nil end,
    }
    _G.C_AuctionHouse = {
      MakeItemKey = function(itemID) return { itemID = itemID } end,
      GetItemKeyInfo = function() return { isCommodity = true } end,
      GetOwnedAuctions = function() return OWNED end,
    }
    _G.C_Item = { GetItemNameByID = function(id) return name(id) end,
      GetItemIconByID = function(id) return 100 + id end }

    GC = {
      Sell = {},
      Theme = {
        color = { fg = { 1, 1, 1 }, fgDim = { .5, .5, .5 }, fgMuted = { .72, .71, .69 }, red = { 1, 0, 0 },
          green = { 0, 1, 0 }, zebra = { 1, 1, 1, 0.04 }, hover = { 1, 1, 1, 0.08 }, border = { 1, 1, 1, 0.06 },
          gold = { 1, 1, 0 }, panel = { 0, 0, 0 }, panelHi = { 0.102, 0.114, 0.141 } },
        pad = { xs = 4, s = 8, m = 12, l = 16 },
        MEDIA = "",
        Label = function(p) return region("FontString", p) end,
        Num = function(p) return region("FontString", p) end,
        Button = function(p) return region("Button", p) end,
        Card = function(p) local card = region("Frame", p); function card:SetTint() end return card end,
        Plate = function() return nil end,
        SlicedTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        ShapeTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
      },
      Ledger = { Context = function() return { char = "Owner-Dentarg", region = "eu" } end,
        GetEntries = function() return {} end },
      Data = { GetItemValue = function() return nil end },
    }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadModule("Core/BagStock.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    helper.loadModule("Core/SoldLots.lua", GC)
    helper.loadModule("UI/SellViewModel.lua", GC)
    helper.loadSell(GC)
    GC.Acquisitions.Init({})

    local root = region("Frame")
    root.status = region("FontString", root)
    GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8,
      rowWidth = 1100, rowHeight = 24 })
    GC.SellUI.container:Show()
  end)

  after_each(function()
    _G.time, _G.CreateFrame, _G.GetCoinTextureString = os.time, nil, nil
    _G.C_Container, _G.C_AuctionHouse, _G.C_Item = nil, nil, nil
  end)

  local function lots(count)
    for i = 1, count do
      OWNED[i] = { auctionID = 5000 + i, itemKey = { itemID = 10000 + i }, quantity = 5, status = 0,
        buyoutAmount = 100 + i, timeLeftSeconds = 40000 }
    end
    GC.Sell.OnOwnedAuctions(true)
    GC.SellState.filterMode = "listed"
    GC.SellUI.List.RenderRows()
  end

  local function stock(count)
    for i = 1, count do
      BAGS[0][i] = { itemID = 20000 + i, stackCount = 10, itemName = name(20000 + i) }
    end
    GC.SellState.filterMode = "post"
    GC.SellCompose.Positions()
    GC.SellUI.List.RenderRows()
  end

  local function scroll() return GC.SellUI.container.scroll end
  local function entries() return GC.SellUI.List.entries end

  local function shown()
    local out = {}
    for _, row in ipairs(GC.SellUI.rows) do if row.shown then out[#out + 1] = row end end
    return out
  end

  -- What each entry is tall once drawn, worked out here from its kind and its name, not read off
  -- the window: a heading is one 24px line, a row 30px, a row whose name wraps 85px (60 + 2 + 13 for
  -- the name over its stock line, 4 above and below, 2 between rows). On TO POST such a row has no line
  -- under its name: its count stands on its icon.
  local function expectedHeight(entry)
    if entry.kind == "section" or entry.kind == "fold" then return 24 end
    if entry.kind == "position" then
      return tostring(entry.position.itemName):find("Tall", 1, true) and (GC.SellState.filterMode == "post" and 68 or 83) or 30
    end
    error("no height for " .. entry.kind)
  end

  local function expectedPlaces()
    local y, places = 0, {}
    for i, entry in ipairs(entries()) do
      places[i] = y
      y = y + expectedHeight(entry)
    end
    return places, y
  end

  -- Every row on screen is the entry it says, painted as that entry, where the list puts it; and
  -- nothing in the view is left undrawn.
  local function assertPlaced(places)
    local top = scroll():GetVerticalScroll()
    local spans = {}
    for _, row in ipairs(shown()) do
      local i = row.entryIndex
      local entry = entries()[i]
      assert.equal(entry.kind, row.kind)
      assert.equal(entry.position, row.position)
      if entry.kind == "position" then
        assert.matches(entry.position.itemName, row.cells.item.text, 1, true)
      end
      if places then
        assert.equal(places[i], row.placedY)
        assert.equal(-places[i], row.points.TOPLEFT)
        assert.equal(expectedHeight(entry), row.height)
      end
      spans[#spans + 1] = { row.placedY, row.placedY + row.height }
    end
    table.sort(spans, function(a, b) return a[1] < b[1] end)
    local covered = top
    for _, span in ipairs(spans) do
      if span[1] <= covered and span[2] > covered then covered = span[2] end
    end
    local total = GC.SellUI.content.height
    assert.is_true(covered >= math.min(top + VIEW, total),
      ("the view %d..%d is drawn only to %d"):format(top, top + VIEW, covered))
  end

  -- Down the whole list, a screen at a time: every entry is drawn somewhere on the way.
  local function scrollThrough()
    local y = 0
    while y < GC.SellUI.content.height do
      scroll():SetVerticalScroll(y)
      assertPlaced()
      y = y + VIEW
    end
  end

  describe("MY LOTS with 800 lots", function()
    it("draws no more rows than a screen and its margins, and the pool stays that small", function()
      lots(800)
      assert.equal(800, #GC.SellState.ownedLots)
      assert.is_true(#entries() >= 800)
      assert.is_true(#shown() <= 60, #shown() .. " rows shown")
      assert.is_true(#GC.SellUI.rows <= 60, #GC.SellUI.rows .. " rows in the pool")
      scrollThrough()
      assert.is_true(#GC.SellUI.rows <= 60, #GC.SellUI.rows .. " rows in the pool after a scroll")
    end)

    it("keeps the scroll area as tall as every entry together", function()
      lots(800)
      scrollThrough()
      local _, total = expectedPlaces()
      assert.equal(total, GC.SellUI.content.height)
      -- A render after the scroll keeps it: the measured heights are remembered.
      GC.SellUI.List.RenderRows()
      assert.equal(total, GC.SellUI.content.height)
    end)

    it("shows the right lots in the right places in the middle and at the end", function()
      lots(800)
      scrollThrough()
      local places, total = expectedPlaces()
      for _, y in ipairs({ math.floor(total / 2), total - VIEW }) do
        scroll():SetVerticalScroll(y)
        assertPlaced(places)
      end
      -- At the end, the last lot is drawn, at the bottom of the scroll area.
      local last = #entries()
      local found
      for _, row in ipairs(shown()) do if row.entryIndex == last then found = row end end
      assert.is_not_nil(found)
      assert.equal(total, found.placedY + found.height)
      -- And a render there binds the same lots at the same places.
      GC.SellUI.List.RenderRows()
      assertPlaced(places)
    end)

    it("holds the lot at the top of the view still when the rows above it measure taller", function()
      lots(800)
      local T = 20000
      local before
      for i, entry in ipairs(entries()) do
        if entry.y + entry.h > T then before = { i = i, at = T - entry.y } break end
      end
      scroll():SetVerticalScroll(T)
      local entry = entries()[before.i]
      assert.equal(before.at, scroll():GetVerticalScroll() - entry.y)
      assertPlaced()
    end)

    it("keeps the same lot at the top of the view when the list narrows, as opening a position does", function()
      lots(800)
      scrollThrough()
      scroll():SetVerticalScroll(20000)
      local top = scroll():GetVerticalScroll()
      local at
      for _, entry in ipairs(entries()) do
        if entry.y + entry.h > top then at = { key = entry.position.positionKey, off = top - entry.y } break end
      end
      GC.SellUI.rowWidth = 900
      GC.SellUI.List.RenderRows()
      local entry
      for _, e in ipairs(entries()) do
        if e.kind == "position" and e.position.positionKey == at.key then entry = e end
      end
      assert.equal(at.off, scroll():GetVerticalScroll() - entry.y)
      assertPlaced()
    end)

    it("keeps an open position's row and its panel drawn wherever the list is scrolled", function()
      lots(800)
      local open = entries()[400].position
      GC.SellUI.expanded[open.positionKey] = true
      GC.SellUI.List.RenderRows()
      local function panel()
        local out, card = {}, nil
        for _, row in ipairs(shown()) do
          if row.inPanel then out[#out + 1] = { row = row, id = row.renderEntryID }
          elseif row.kind == "position" and row.position == open then card = row end
        end
        return out, card
      end
      local before, card = panel()
      assert.is_true(#before > 0)
      assert.is_not_nil(card)
      for _, y in ipairs({ 0, 30000, 0 }) do
        scroll():SetVerticalScroll(y)
        local now, still = panel()
        assert.equal(card, still)
        assert.equal(#before, #now)
        for n, was in ipairs(before) do
          assert.equal(was.row, now[n].row)
          assert.equal(was.id, now[n].row.renderEntryID)
        end
      end
      assert.is_true(#shown() <= 60 + #before)
    end)

    it("rebinds only the rows that leave the view as it scrolls, not the ones still in it", function()
      lots(800)
      scroll():SetVerticalScroll(3000)
      local kept = {}
      for _, row in ipairs(shown()) do kept[row.entryIndex] = { row = row, id = row.renderEntryID } end
      scroll():SetVerticalScroll(3000 + VIEW)
      local still = 0
      for _, row in ipairs(shown()) do
        local was = kept[row.entryIndex]
        if was and was.row == row then
          still = still + 1
          assert.equal(was.id, row.renderEntryID)
        end
      end
      assert.is_true(still > 0)
      assertPlaced()
    end)
  end)

  it("draws 20 lots as it always did: every one, in the list's order, one row each", function()
    lots(20)
    local list = entries()
    assert.equal(#list, #shown())
    for i, entry in ipairs(list) do
      local row = GC.SellUI.rows[i]
      assert.is_true(row.shown)
      assert.equal(i, row.entryIndex)
      assert.equal(entry.kind, row.kind)
      assert.equal(entry.position, row.position)
    end
    local places, total = expectedPlaces()
    assertPlaced(places)
    assert.equal(total, GC.SellUI.content.height)
  end)

  describe("TO POST with 500 items", function()
    it("draws a screen of them, and the right ones wherever it is scrolled", function()
      stock(500)
      assert.equal(500, #GC.SellState.positions)
      assert.is_true(#shown() <= 60, #shown() .. " rows shown")
      scrollThrough()
      assert.is_true(#GC.SellUI.rows <= 60, #GC.SellUI.rows .. " rows in the pool")
      local places, total = expectedPlaces()
      assert.equal(total, GC.SellUI.content.height)
      for _, y in ipairs({ 0, math.floor(total / 2), total - VIEW }) do
        scroll():SetVerticalScroll(y)
        assertPlaced(places)
      end
    end)

    it("keeps the dock's item drawn however far away the list is scrolled, and finds it without a render", function()
      stock(500)
      local far = entries()[450].position.positionKey
      GC.SellState.dockKey = far
      GC.SellUI.List.RenderRows()
      scroll():SetVerticalScroll(0)
      local real, renders = GC.SellUI.List.RenderRows, 0
      GC.SellUI.List.RenderRows = function(...) renders = renders + 1; return real(...) end
      local current = GC.SellUI.Dock.Current()
      GC.SellUI.List.RenderRows = real
      assert.equal(0, renders)
      assert.is_not_nil(current)
      assert.equal(far, current.position.positionKey)
      assert.is_true(current.shown)
      assert.equal(entries()[450].y, current.placedY)
      -- The keys go through every item on the deck, not only the rows drawn.
      assert.equal(500, #GC.SellUI.Dock.KeyRows())
    end)

    -- POST's walk: the dock's item, the item after it, and after a SKIP the next ones, found among
    -- the rows without a render, however the scroll has shuffled the pool.
    it("finds the dock's item and the next one off screen, through a scroll and a move on, without a render", function()
      stock(500)
      local S = GC.SellState
      local key = function(i) return entries()[i].position.positionKey end
      local k100, k300, k450 = key(100), key(300), key(450)
      S.queueEntries = { { positionKey = k450 }, { positionKey = k100 }, { positionKey = k300 } }
      S.queueSkipped = {}
      GC.SellUI.List.RenderRows()
      local real, renders = GC.SellUI.List.RenderRows, 0
      GC.SellUI.List.RenderRows = function(...) renders = renders + 1; return real(...) end
      local function current()
        local row, nextRow = GC.SellUI.Dock.Current()
        return row and row.position.positionKey, nextRow and nextRow.position.positionKey
      end
      local a, b = current()
      assert.equal(k100, a); assert.equal(k300, b)
      scroll():SetVerticalScroll(entries()[250].y)
      scroll():SetVerticalScroll(0)
      a, b = current()
      assert.equal(k100, a); assert.equal(k300, b)
      -- The dock goes on from the item the player put there.
      S.dockKey = k100
      a, b = current()
      assert.equal(k100, a); assert.equal(k300, b)
      GC.SellUI.Dock.MoveOn(k100)
      assert.equal(k300, S.dockKey)
      a, b = current()
      assert.equal(k300, a); assert.equal(k450, b)
      assert.equal(0, renders)
      GC.SellUI.List.RenderRows = real
      -- The queue moving without a render (a price typed in the dock, SKIP) pins its rows again.
      local k200, k350 = key(200), key(350)
      S.dockKey = nil
      S.queueEntries = { { positionKey = k350 }, { positionKey = k200 } }
      GC.SellView.pin()
      a, b = current()
      assert.equal(k200, a); assert.equal(k350, b)
    end)

    it("keeps an armed post's row and pin through a scroll, and binds the rest once it is let go", function()
      stock(500)
      local S = GC.SellState
      local row = shown()[2]
      assert.equal("position", row.kind)
      S.postingRow = row
      S.postingPin = { row = row, action = row.action, position = row.position, renderEntryID = row.renderEntryID }
      scroll():SetVerticalScroll(8000)
      -- Held, as a render is: the pinned row is the one the confirming click must find.
      assert.is_true(S.deferredRender)
      assert.is_true(row.shown)
      assert.equal(S.postingPin.renderEntryID, row.renderEntryID)
      assert.equal(S.postingPin.position, row.position)
      GC.SellPost.DisarmPost()
      assert.is_nil(S.postingRow)
      assert.is_false(S.deferredRender)
      assertPlaced()
      assert.is_true(#shown() <= 60)
    end)
  end)
end)
