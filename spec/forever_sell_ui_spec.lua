local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- What SELL shows of the sale pace on WoW: Forever (plan 2026-11-09, Task 9), through the real Sell
-- services and view: the dock's duration buttons and pace lines, MAX meaning "all", the "24 h" mark
-- on a slow seller's stock line and the pace on its row's tooltip. The harness is
-- spec/forever_sell_pace_wiring_spec.lua's: item 10, a commodity, twenty in the bags, the player's
-- duration 8 h (index 2); the tape says three a day sold over a week.
describe("SELL's pace view on WoW: Forever", function()
  local FOREVER = { interface = 16001 }
  local RETAIL = { interface = 120100 }
  local GC, root, container, posted, timers, sales, BAGS, tooltip, brokenTwice, deposits, week

  local function region(kind, parent)
    local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = v end
    function v:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function v:ClearAllPoints() self.points = {} end
    function v:SetSize(w, h) self.width, self.height = w, h end
    function v:EnableMouseWheel(on) self.wheel = on end
    -- Not laid out in a fake: the client answers nil until a frame has been placed on screen.
    function v:GetTop() return nil end function v:GetBottom() return nil end
    function v:SetWidth(w) self.width = w end function v:SetHeight(h) self.height = h end
    function v:GetWidth() return self.width end function v:GetHeight() return self.height end
    function v:SetShown(on) self.shown = on and true or false end
    function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
    function v:SetLabel(t) self.label = t end
    function v:SetVariant(name) self.variant = name end
    function v:SetScript(n, f) self.scripts[n] = f end
    function v:HookScript(n, f) self.scripts[n] = f end
    function v:Show() self.shown = true end function v:Hide() self.shown = false end
    function v:IsShown() return self.shown end
    function v:Enable() self.enabled = true end function v:Disable() self.enabled = false end
    function v:ClearFocus() self.focused = false end function v:HasFocus() return self.focused == true end
    function v:SetJustifyH() end function v:SetWordWrap(w) self.wordWrap = w end
    function v:SetTextColor(...) self.color = { ... } end
    function v:SetMaxLines(n) self.maxLines = n end
    function v:SetSpacing() end
    function v:SetAutoFocus() end function v:SetScrollChild() end
    function v:CreateTexture() return region("Texture", self) end
    -- Frame:CreateLine and the Line's own methods (SimpleLineAPIDocumentation.lua).
    function v:CreateLine()
      local line = region("Line", self)
      function line:SetThickness(px) self.thickness = px end
      function line:SetStartPoint(_, _, x, y) self.from = { x, y } end
      function line:SetEndPoint(_, _, x, y) self.to = { x, y } end
      return line
    end
    function v:SetMask(file) self.mask = file end
    function v:SetAllPoints() end function v:SetColorTexture() end
    function v:SetTexture() end function v:SetTexCoord() end
    function v:SetTextureSliceMargins() end
    function v:SetVertexColor() end
    function v:SetFrameStrata() end function v:SetFrameLevel() end
    function v:GetFrameLevel() return 0 end function v:EnableMouse() end
    return v
  end

  local function setup(passport)
    BAGS = { [0] = { { itemID = 10, stackCount = 20, itemName = "Herb" } } }
    posted, timers, tooltip, deposits = {}, {}, {}, {}
    sales = { units = 21, sales = 9, median = 12000, perDay = 3, hours = 168 }
    -- What the herb sold for, 13 to 19 December, none on the 15th.
    week = { lastDay = 20806, prices = { 12500, 13000, nil, 11000, 12000, 12800, 12600 }, off = {} }
    _G.time = function() return 1000 end
    _G.C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { seconds = seconds, fn = fn } end }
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
      CalculateCommodityDeposit = function(_, duration) return deposits[duration] end,
      PostCommodity = function(_, duration, quantity, unit)
        posted[#posted + 1] = { duration = duration, quantity = quantity, unit = unit }
        return false
      end,
    }
    _G.C_Item = { GetItemNameByID = function() return "Herb" end }
    _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
    _G.GameTooltip = {
      SetOwner = function(self) self.owner = true end, GetOwner = function() return nil end,
      AddLine = function(_, text, _, _, _, wrap)
        tooltip[#tooltip + 1] = text
        if wrap and tostring(text):find("\n", 1, true) then brokenTwice[#brokenTwice + 1] = text end
      end,
      Show = function() end, Hide = function() end, SetItemByID = function() end,
    }
    local forever = passport.interface >= 16000 and passport.interface <= 16999
    GC = {
      Sell = {},
      Theme = {
        color = { fg = { 1, 1, 1 }, fgDim = { .5, .5, .5 }, fgMuted = { .72, .71, .69 }, red = { 1, 0, 0 }, green = { 0, 1, 0 },
          zebra = { 1, 1, 1, 0.04 }, hover = { 1, 1, 1, 0.08 }, border = { 1, 1, 1, 0.06 },
          gold = { 1, 1, 0 }, panel = { 0, 0, 0 }, panelHi = { 0.102, 0.114, 0.141 }, lowered = { .8, .6, .3 } },
        pad = { xs = 4, s = 8, m = 12, l = 16 },
        MEDIA = "",
        Scale = function() return 1 end,
        Label = function(p) return region("FontString", p) end,
        Num = function(p) return region("FontString", p) end,
        Heading = function(p) return region("FontString", p) end,
        Solid = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        Button = function(p) return region("Button", p) end,
        Card = function(p) local card = region("Frame", p); function card:SetTint() end return card end,
        SlicedTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        Plate = function() return nil end, -- no skin plates in this fake
        ShapeTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
        Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
        ItemTooltipOutside = function() end,
        IconText = function(name) return "<" .. name .. ">" end,
        TooltipAnchor = function() return "ANCHOR_RIGHT" end,
      },
      Game = { Passport = function() return passport end,
        IsForever = function(p) return p.interface >= 16000 and p.interface <= 16999 end },
      ForeverScan = { Enabled = function() return forever end },
      Ledger = { Context = function() return { char = "Owner-Dentarg", region = "eu" } end,
        GetEntries = function() return {} end },
      -- The same tape on either game: only Forever's compose may read it.
      Data = { GetItemValue = function() return nil end,
        ForeverSales = function(itemID) return itemID == 10 and sales or nil end,
        ForeverWeek = function(itemID) return itemID == 10 and week or nil end },
      db = { settings = { sniper = { postDuration = 2 } }, sellMarks = { ["commodity:10"] = true } },
    }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadModule("Core/BagStock.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    helper.loadModule("Core/PostQueue.lua", GC)
    helper.loadModule("Core/GroupRules.lua", GC)
    -- As each TOC loads it: GoldCap_Camelot.toc alone.
    if forever then helper.loadModule("Core/ForeverPace.lua", GC) end
    helper.loadModule("UI/SellViewModel.lua", GC)
    helper.loadSell(GC)
    -- GoldCap_Camelot.toc alone loads the Sell pace view, after the Sell view, and the week's chart.
    if forever then
      helper.loadModule("UI/Kit/Tokens.lua", GC)
      helper.loadModule("UI/SellPace_Camelot.lua", GC)
      helper.loadModule("Core/ForeverWeek.lua", GC)
      helper.loadModule("UI/ForeverWeek_Camelot.lua", GC)
    end
    GC.Acquisitions.Init({})

    root = region("Frame")
    root.HookScript = function(_, n, f) root.scripts[n] = f end
    root.status = region("FontString", root)
    GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8,
      rowWidth = 1100, rowHeight = 24 })
    container = GC.SellUI.container
    container.width = 1000 -- the owner's window, 1098 wide, less SELL's side rail
    container:Show()
  end

  after_each(function()
    _G.time = os.time
    _G.C_Timer, _G.C_Container, _G.C_AuctionHouse, _G.C_Item = nil, nil, nil, nil
    _G.CreateFrame, _G.GetCoinTextureString, _G.ItemLocation, _G.GameTooltip = nil, nil, nil, nil
  end)

  local function ready(ask)
    GC.QuoteCache.Set(GC.SellState.quotes, 10, ask, time())
    GC.SellCompose.Positions()
    GC.SellUI.List.RenderRows()
  end

  local function position() return GC.SellState.positions[1] end

  local function herbRow()
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.itemID == 10 then return row end
    end
  end

  local function post()
    container.queueButton.scripts.OnClick(container.queueButton)
  end

  local function owned(lots)
    _G.C_AuctionHouse.GetOwnedAuctions = function() return lots end
    GC.Sell.OnOwnedAuctions()
  end

  local function lot(id) return { auctionID = id, itemKey = { itemID = 10 }, quantity = 1, unitPrice = 12000, isCommodity = true } end

  local function type_(text)
    local box = container.qtyBox
    box.scripts.OnEditFocusGained(box)
    box:SetText(text)
    box.scripts.OnTextChanged(box, true)
    box.scripts.OnEnterPressed(box)
  end

  -- Words without their colour codes: the pace lines and the tooltip light their figures.
  local function unlit(text)
    return text and (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or text
  end

  local function hover()
    tooltip, brokenTwice = {}, {}
    local row = herbRow()
    row.scripts.OnEnter(row)
    return unlit(table.concat(tooltip, "\n"))
  end

  describe("on WoW: Forever", function()
    before_each(function() setup(FOREVER) end)

    it("the panel says how many sell", function()
      ready(12000)
      assert.is_not_nil(GC.SellUI.PostPanel.Forever)
      assert.equal("About 1 sell in 8 h on this auction house.", unlit(container.paceLines.text))
      -- Its figures in the bright text colour, the words as dim as the line (owner, 2026-12-28).
      assert.is_truthy(container.paceLines.text:find(GC.Util.Colored(GC.Theme.color.fg, "8"), 1, true))
      assert.equal("1", container.qtyBox.text)
      assert.is_truthy(container.dockSub.text:find("×20 in bags", 1, true))
      assert.equal("2 h", container.durationButtons[1].label)
      assert.equal("8 h", container.durationButtons[2].label)
      assert.equal("24 h", container.durationButtons[3].label)
      assert.equal("active", container.durationButtons[2].variant)
      assert.equal("ghost", container.durationButtons[3].variant)
    end)

    it("the duration buttons change the post", function()
      ready(12000)
      container.durationButtons[3].scripts.OnClick(container.durationButtons[3])
      assert.equal(3, GC.SellState.durationOverrides["commodity:10"])
      assert.equal("About 3 sell in 24 h on this auction house.", unlit(container.paceLines.text))
      assert.equal("active", container.durationButtons[3].variant)
      assert.equal("ghost", container.durationButtons[2].variant)
      assert.equal(0, #posted) -- a button never posts
      assert.equal(3, GC.SellState.queueEntries[1].postableQty)
      post()
      assert.equal(3, posted[1].duration)
      assert.equal(3, posted[1].quantity)
    end)

    it("a held item says why and how to post more", function()
      owned({ lot(1), lot(2) })
      -- The walk passes a held item over: the player's click on its row brings it to the dock.
      GC.SellState.dockKey = "commodity:10"
      ready(12000)
      assert.equal("Your 2 already up cover about 8 h of sales. POST lists 20 more.",
        unlit(container.paceLines.text))
      container.qtyMax.scripts.OnClick(container.qtyMax)
      assert.equal(GC.SellPositions.ALL, GC.SellState.quantityOverrides["commodity:10"])
      assert.equal("20", container.qtyBox.text)
      assert.equal("active", container.qtyMax.variant)
      post()
      assert.equal(20, posted[1].quantity)
    end)

    it("typing a number posts it, and a number over the stock means all", function()
      ready(12000)
      type_("5")
      assert.equal(5, GC.SellState.quantityOverrides["commodity:10"])
      assert.equal("ghost", container.qtyMax.variant)
      type_("50")
      assert.equal(GC.SellPositions.ALL, GC.SellState.quantityOverrides["commodity:10"])
      assert.equal("active", container.qtyMax.variant)
      type_("5")
      post()
      assert.equal(5, posted[1].quantity)
    end)

    it("says when nobody buys it", function()
      sales.perDay, sales.hours = 0, 168
      ready(12000)
      assert.equal("Nobody bought this here in the last 7 days. Posting 1 to test the price.",
        unlit(container.paceLines.text))
      sales.hours = 30
      ready(12000)
      assert.equal("Nobody bought this here in the last day. Posting 1 to test the price.",
        unlit(container.paceLines.text))
    end)

    it("marks a slow seller 24 h and says why and what the deposit does", function()
      sales.perDay = 0.5
      deposits[2], deposits[3] = 10, 30
      ready(12000)
      assert.is_nil(herbRow().itemStock.text:find("24 h", 1, true)) -- one line leaves it to the dock
      GC.SellUI.Look.Wanted = function() return "two" end
      GC.Sell.ApplyRowLook()
      assert.is_truthy(herbRow().itemStock.text:find("24 h", 1, true))
      local shown = unlit(container.paceLines.text)
      assert.is_truthy(shown:find("24 h: about 0.5 sell a day here · ", 1, true)) -- one line that runs on
      assert.is_nil(shown:find("\n", 1, true))
      assert.is_nil(container.dockSub.text:find("deposit", 1, true)) -- said once
      assert.is_truthy(shown:find(("Deposit %s instead of %s, returned when it sells."):format(
        GC.SellUI.fmt.cell(30), GC.SellUI.fmt.cell(10)), 1, true))
      assert.equal("active", container.durationButtons[3].variant)
    end)

    it("a slow seller with a returns history says how often it came back", function()
      ready(12000)
      local p = position()
      p.slowDurationIndex, p.slowWhy, p.returnShort, p.returnShortIndex, p.returnRounds = 3, "history", 2, 2, 2
      GC.SellUI.List.RenderRows()
      local shown = unlit(container.paceLines.text)
      assert.is_truthy(shown:find("24 h: came back unsold 2 times at 8 h · ", 1, true))
      assert.is_truthy(shown:find("Came back unsold 2 times since its last sale.", 1, true))
    end)

    -- A gear flip (Core/SellPositions.lua's position.gearFlip, Core/ForeverGearFlips.lua): the days
    -- it has been held, and past its hold that it goes at market. Nothing when SELL does not know
    -- when it was bought.
    it("says how long a gear flip has been held, and past its hold to sell it at market", function()
      ready(12000)
      local p = position()
      p.gearFlip = { post = 1900000, holdDays = 5, at = 0, days = 2, pastHold = false, durationIndex = 3 }
      GC.SellUI.List.RenderRows()
      assert.is_truthy(herbRow().itemStock.text:find("held 2 of 5 days", 1, true))
      assert.is_nil(herbRow().itemStock.text:find("market", 1, true))
      p.gearFlip.days, p.gearFlip.pastHold = 6, true
      GC.SellUI.List.RenderRows()
      assert.is_truthy(herbRow().itemStock.text:find("held 6 days: sell it at market", 1, true))
      p.gearFlip.days, p.gearFlip.pastHold = nil, false
      GC.SellUI.List.RenderRows()
      assert.is_nil(herbRow().itemStock.text:find("held", 1, true))
    end)

    it("hands each position to the gear flips, and posts what they say for 24 h", function()
      GC.ForeverGearFlips = { ForPosition = function(p)
        return p.itemID == 10 and { post = 13000, holdDays = 5, days = 1, pastHold = false, durationIndex = 3 } or nil
      end }
      ready(12000)
      assert.same({ 13000, "gearflip", 3 }, { position().postRecommendation.unit, position().postRecommendation.mode,
        position().flipDurationIndex })
      assert.equal("active", container.durationButtons[3].variant)
      assert.is_truthy(herbRow().itemStock.text:find("held 1 of 5 days", 1, true))
    end)

    it("an ordinary item has no 24 h on its stock line", function()
      ready(12000)
      assert.is_nil(herbRow().itemStock.text:find("24 h", 1, true))
    end)

    it("the row tooltip says the pace and the returns", function()
      ready(12000)
      assert.is_truthy(hover():find("Sells about 3.0 a day here", 1, true))
      local p = position()
      p.pacePerDay, p.paceHours = 0, 168
      assert.is_truthy(hover():find("No sales here in 7 days", 1, true))
      p.returnRounds = 2
      assert.is_truthy(hover():find("Came back unsold 2 times since its last sale.", 1, true))
      p.returnRounds = 1
      assert.is_truthy(hover():find("Came back unsold once since its last sale.", 1, true))
      p.paceHours = 30
      assert.is_truthy(hover():find("No sales here in the last day", 1, true))
    end)

    -- Core/ForeverListings.lua's count (a player on Discord, 2026-12-18): each ending only when there was one.
    it("the panel and the row tooltip say how often the item was listed and how it ended", function()
      local n
      GC.ForeverListings = { Of = function(p) return p.itemID == 10 and n or nil end }
      ready(12000)
      assert.is_nil((unlit(container.paceLines.text) or ""):find("Listed", 1, true))
      n = { listed = 6, sold = 2, unsold = 3, up = 1 }
      GC.SellUI.List.RenderRows()
      assert.is_truthy(unlit(container.paceLines.text):find("Listed 6 times: 2 sold, 3 unsold, 1 up now.", 1, true))
      assert.is_truthy(hover():find("Listed 6 times: 2 sold, 3 unsold, 1 up now.", 1, true))
      n = { listed = 1, sold = 0, unsold = 1, up = 0 }
      assert.is_truthy(hover():find("Listed once: 1 unsold.", 1, true))
    end)

    -- A player on Discord, 2026-12-20: items nobody else had up stayed held back, "needs a fresh
    -- price", however often REFRESH asked.
    it("an item the auction house says nobody has up joins the queue, and the dock says so", function()
      GC.Data.GetItemValue = function(itemID) return itemID == 10 and { mv = 12000 } or nil end
      GC.SellCompose.Positions()
      GC.SellCompose.Queue()
      local function queued()
        for _, entry in ipairs(GC.SellState.queueEntries) do
          if entry.positionKey == "commodity:10" then return true end
        end
        return false
      end
      assert.is_false(queued())
      GC.SellState.emptyAnswers[10] = { at = time(), answered = true }
      GC.SellCompose.NobodyUp(10)
      assert.is_true(queued())
      GC.SellUI.List.RenderRows()
      assert.is_truthy(container.dockSub.text:find("nothing listed: posts at your price", 1, true))
    end)

    it("the dock grows by the measured height of the wrapped pace lines", function()
      ready(12000)
      local Forever = GC.SellUI.PostPanel.Forever
      local lines = 1
      local c = {
        durationButtons = { { IsShown = function() return true end } },
        paceLines = { IsShown = function() return true end, SetText = function() end,
          GetText = function() return "pace" end, GetStringHeight = function() return lines * 14 end },
      }
      local one = Forever.Height(c)
      lines = 2
      local two = Forever.Height(c)
      assert.equal(14, two - one)
      assert.is_true(two > one)
      -- An unmeasurable face falls back to one eleven-point line.
      c.paceLines.GetStringHeight = nil
      assert.equal(one, Forever.Height(c))
      -- With no line at all, the dock still holds the buttons over POST.
      c.paceLines.IsShown = function() return false end
      local none, least = Forever.Height(c)
      assert.equal(0, none)
      assert.is_true(least > GC.SellUI.DOCK.H)
    end)

    -- Owner, 2026-12-27: they had a row of their own under the words, and the dock's right half stood empty.
    it("the duration buttons stand over SKIP and POST, sharing their width", function()
      container.queueButton.width, container.skipButton.width = 88, 60
      ready(12000)
      local first, last = container.durationButtons[1], container.durationButtons[3]
      assert.equal(math.floor((88 + 5 + 60 - 2 * 5) / 3), last.width)
      assert.equal(first.width, last.width)
      local point = last.points[#last.points]
      assert.same({ "BOTTOMRIGHT", container.queueButton, "TOPRIGHT", 0 }, { point[1], point[2], point[3], point[4] })
      assert.equal(-2 * (last.width + 5), first.points[#first.points][4])
    end)

    -- Same day: the dock stood 70 and 75 high by turns over one item, its stock line cut to "...". In the client
    -- SetText with the text a FontString holds does nothing, and its height is that of its last layout.
    describe("in a client that lays a text out only when it changes", function()
      local wide
      before_each(function()
        week = nil -- no chart between them
        for _, name in ipairs({ "queueLabel", "dockSub", "dockStatus", "paceLines" }) do
          local fs, lines = container[name], 1
          fs.SetText = function(self, t)
            if t == self.text then return end
            self.text = t
            -- One line over the controls, `wide` beside them.
            local edge = -(container.queueLabel.points[2] or { 0, 0, 0, 0 })[4]
            lines = edge < 200 and 1 or wide[name] or 1
          end
          fs.GetStringHeight = function() return lines * 11 end
        end
      end)

      it("stands alike at every paint of one item", function()
        wide = { dockSub = 9 }
        ready(12000)
        local first = GC.SellUI.Dock.Height()
        GC.SellUI.Dock.PaintQueueButton()
        assert.equal(first, GC.SellUI.Dock.Height())
        wide = { dockSub = 5 } -- shorter beside the controls than over them
        container.dockSub.text = nil
        GC.SellUI.Dock.PaintQueueButton()
        first = GC.SellUI.Dock.Height()
        assert.equal(11 + 2 + 5 * 11 + 2 + 11 + 2 * GC.SellUI.DOCK.PAD_Y, first)
        GC.SellUI.Dock.PaintQueueButton()
        assert.equal(first, GC.SellUI.Dock.Height())
      end)

      it("stands alike from an item of three lines to one of five", function()
        wide = {}
        ready(12000)
        local short = GC.SellUI.Dock.Height()
        wide = { dockSub = 2, paceLines = 2 }
        container.dockSub.text, container.paceLines.text = nil, nil
        GC.SellUI.Dock.PaintQueueButton()
        assert.equal(short, GC.SellUI.Dock.Height())
      end)

      it("only grows while the wheel posts, and stands to its item again after", function()
        GC.db.settings.sniper.wheelPost = true
        wide = { dockSub = 5 }
        ready(12000)
        GC.SellUI.Dock.ToggleWheel()
        GC.Sell._EndPostNote()
        local tall = GC.SellUI.Dock.Height()
        wide = {}
        container.dockSub.text = nil
        GC.SellUI.Dock.PaintQueueButton()
        assert.equal(tall, GC.SellUI.Dock.Height())
        GC.SellUI.Dock.ToggleWheel()
        assert.is_true(GC.SellUI.Dock.Height() < tall)
      end)
    end)

    -- Same day: with HOW MANY up in a narrow window the words had 70 to 100 pixels, eleven lines of them.
    it("the item's words stand over the controls where that is the lower of the two", function()
      local DOCK = GC.SellUI.DOCK
      local label, wide = container.queueLabel, 40
      -- As a face would measure them: `wide` tall over the controls, 140 beside them.
      label.GetStringHeight = function(self)
        local edge = -self.points[2][4]
        return edge < 200 and wide or 140
      end
      container.dockSub.GetStringHeight = function() return 11 end
      container.paceLines.GetStringHeight = function() return 14 end
      week = nil -- no chart between them
      ready(12000)
      local first = container.durationButtons[1]
      assert.equal(-(DOCK.PAD + 3 * first.width + 2 * 5 + DOCK.GAP), label.points[2][4])
      assert.is_true(GC.SellUI.Dock.Height() < 140)
      -- Their foot clears the heads over the boxes.
      local words = GC.SellUI.Dock.Height() - DOCK.OVER_Y - DOCK.PAD_Y
      assert.equal(math.floor(DOCK.OVER_Y + words), label.points[1][5])
      -- No gain over the controls: beside them, as they were.
      wide = 140
      ready(12000)
      assert.is_true(-label.points[2][4] > 200)
    end)
  end)

  -- The item's last 7 days in the dock, against YOUR PRICE (UI/ForeverWeek_Camelot.lua).
  describe("the week's chart in the dock", function()
    before_each(function() setup(FOREVER) end)

    local function chart() return container.weekChart end

    it("draws the dock's item against the price POST lists at, between its words and the controls", function()
      ready(12000)
      local unit = GC.SellUtil.effectivePostUnit(position())
      assert.is_true(chart():IsShown())
      assert.equal(GC.ForeverWeek.Short(unit), chart().price.text)
      assert.equal("your price: above 1 of 6 days", chart().side.text)
      assert.is_false(chart().dots[3].shown) -- no sale on the 15th
      -- Right of the item's words, which stop where it starts.
      local point = chart().points[#chart().points]
      assert.equal("RIGHT", point[1])
      local words = container.queueLabel.points[2]
      assert.is_true(-words[4] >= -point[4] + chart().width)
    end)

    it("moves its line with the price typed into YOUR PRICE", function()
      ready(12000)
      local box = container.priceBox
      box.scripts.OnEditFocusGained(box)
      box:SetText("1.4") -- gold, as this harness's price step reads the box
      box.scripts.OnTextChanged(box, true)
      assert.equal("1g40s", chart().price.text)
      assert.equal("your price: above every day", chart().side.text)
    end)

    it("is not drawn where the item's words would lose their room, nor for an item with no week", function()
      container.width = 560
      ready(12000)
      assert.is_false(chart():IsShown())
      container.width = 1000
      week = nil
      ready(12000)
      assert.is_false(chart():IsShown())
    end)

    it("is not drawn for one version of a piece", function()
      ready(12000)
      position().variantKind = "suffix"
      GC.SellUI.List.RenderRows()
      assert.is_false(chart():IsShown())
    end)
  end)

  -- Owner's save, 2026-12-06: a lot that lapsed and came back by mail stayed in the list till the
  -- next read of the player's auctions, and its row counted the piece twice ("no cost for 1").
  describe("a lot past its end", function()
    before_each(function() setup(FOREVER) end)

    it("keeps the lots still up: one past its end is gone, one with no end known stays", function()
      local running = { auctionID = 1, expiresAt = 1060 }
      local ended = { auctionID = 2, expiresAt = 940 }
      local endsNow = { auctionID = 3, expiresAt = 1000 }
      local unknown = { auctionID = 4 }
      assert.same({ running, unknown }, GC.SellCompose.LiveLots({ running, ended, endsNow, unknown }, 1000))
      local none = { running, unknown }
      assert.equal(none, GC.SellCompose.LiveLots(none, 1000))         -- nothing ended: the same table
      assert.is_nil(GC.SellCompose.LiveLots(nil, 1000))
    end)

    it("leaves the list when SELL is drawn, a running lot stays", function()
      local now = time()
      GC.SellState.ownedLots = {
        { positionKey = "commodity:10", itemID = 10, quantity = 1, unitPrice = 100, auctionID = 7,
          firstSeenAt = now - 3600, isCommodity = true, expiresAt = now - 60 },
        { positionKey = "commodity:10", itemID = 10, quantity = 2, unitPrice = 100, auctionID = 8,
          firstSeenAt = now - 3600, isCommodity = true, expiresAt = now + 600 },
      }
      GC.SellCompose.Positions()
      assert.equal(1, #GC.SellState.ownedLots)
      assert.equal(8, GC.SellState.ownedLots[1].auctionID)
    end)
  end)

  -- Core/ForeverLowered.lua: a suffixed piece that keeps coming back goes up cheaper, and SELL says so
  -- where the price stands: a mark a player finds, not an alarm.
  describe("gear that keeps coming back", function()
    local LINK = "|cff1eff00|Hitem:10::::::::60::::1:12744:::::|h[Pants of Shadow Protection]|h|r"
    local KEY = "item:10:20:14299:0"
    local real, returned

    local function pants()
      BAGS = { [0] = { { itemID = 10, stackCount = 1, itemName = "Pants of Shadow Protection", hyperlink = LINK } } }
      _G.C_Container.GetContainerItemLink = function(bag, slot)
        local stack = (BAGS[bag] or {})[slot]
        return stack and stack.hyperlink
      end
      _G.C_AuctionHouse.GetItemKeyInfo = function() return { isCommodity = false } end
      _G.C_AuctionHouse.GetItemKeyFromItem = function()
        return { itemID = 10, itemLevel = 20, itemSuffix = 14299, battlePetSpeciesID = 0 }
      end
      _G.C_AuctionHouse.PostItem = function(_, duration, quantity, _, buyout)
        posted[#posted + 1] = { duration = duration, quantity = quantity, buyout = buyout }
        return false
      end
      GC.db.sellMarks = { [KEY] = true }
    end

    local function show(ask)
      GC.QuoteCache.Set(GC.SellState.quotes, KEY, ask or 30000, time())
      GC.SellCompose.Positions()
      GC.SellUI.List.RenderRows()
    end

    local function hoverPrice()
      tooltip, brokenTwice = {}, {}
      local row = herbRow()
      row.priceHover.scripts.OnEnter(row.priceHover)
      return (table.concat(tooltip, "\n"):gsub("%s+", " ")) -- the client's tooltip is wrapped by hand
    end

    before_each(function()
      setup(FOREVER)
      real, returned = 400, 3
      GC.Data.ForeverHasVersions = function() return false end
      GC.Data.ForeverRealSale = function(itemID, version) return itemID == 10 and version == "12744" and real or nil end
      GC.Ledger.GetEntries = function()
        local rows = {}
        for i = 1, returned do
          rows[i] = { key = "r" .. i, kind = "expired", itemID = 10, itemName = "Pants of Shadow Protection", qty = 1,
            char = "Owner-Dentarg", region = "eu", at = i * 100000 }
        end
        return rows
      end
      for _, m in ipairs({ "Core/ForeverGear.lua", "Core/ForeverItemMarket.lua", "Core/ForeverListings.lua",
        "Core/ForeverLowered.lua" }) do
        helper.loadModule(m, GC)
      end
      pants()
    end)

    it("goes up at the lowered price, marked by its colour and an arrow", function()
      show()
      local cell = herbRow().cells.price
      assert.same({ 0.8, 0.6, 0.3 }, { cell.color[1], cell.color[2], cell.color[3] })
      assert.equal("<arrowDown> " .. GC.SellUI.fmt.cell(15000), cell.text)
      post()
      assert.equal(15000, posted[1].buyout)
    end)

    it("says why on the price itself, and leaves the item's own tooltip to the rest of the row", function()
      show()
      assert.is_true(herbRow().priceHover:IsShown())
      local said = hoverPrice()
      assert.is_truthy(said:find("Price lowered", 1, true))
      assert.is_truthy(said:find(("It came back 3 times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s.")
        :format(GC.SellUI.fmt.cell(400), GC.SellUI.fmt.cell(15000), GC.SellUI.fmt.cell(30000)), 1, true))
      assert.is_truthy(said:find("Type your own price to change it.", 1, true))
      assert.same({}, brokenTwice) -- by us and then by the client, which left "about 30s for / it this week"
      assert.is_nil(hover():find("Price lowered", 1, true))
    end)

    it("opens the row on a click there, as anywhere else on it", function()
      show()
      local row = herbRow()
      row.priceHover.scripts.OnClick(row.priceHover)
      assert.is_true(GC.SellUI.expanded[KEY])
    end)

    it("says it in the bottom panel too", function()
      GC.SellState.dockKey = KEY
      show()
      assert.is_truthy(unlit(container.paceLines.text):find("It came back 3 times in a row.", 1, true))
    end)

    it("drops the mark at once when the seller types a price", function()
      GC.SellState.dockKey = KEY
      show()
      GC.SellState.priceOverrides[KEY] = 28000
      GC.SellUI.List.RenderRows()
      local row = herbRow()
      assert.equal(GC.SellUI.fmt.cell(28000), row.cells.price.text)
      assert.is_false(row.priceHover:IsShown())
      assert.is_nil((unlit(container.paceLines.text) or ""):find("in a row", 1, true))
    end)

    -- Core/Acquisitions.lua ReturnWrittenOff: the pants were written off while they lay in the mailbox.
    it("is never lowered under the cost of a piece that was written off as gone", function()
      local scope = GC.Ledger.Context()
      GC.Acquisitions.Record({ source = "goldcap", itemID = 10, positionKey = KEY, quantity = 1, total = 18000,
        acquiredAt = 100, evidenceKey = "deal:1", character = scope.char, region = scope.region })
      GC.Acquisitions.RecordPost(KEY, 10, "Pants of Shadow Protection", scope.char, scope.region, 1, 200, 30000)
      assert.equal(1, GC.Acquisitions.WriteOff(10, 1, 500, scope))
      show()
      assert.equal(15000, position().lowered.unit)
      _G.C_AuctionHouse.GetOwnedAuctions = function() return {} end
      GC.Sell.OnOwnedAuctions(true)
      show()
      assert.equal(18000, GC.Acquisitions.UnitCostFor(10, KEY))
      assert.equal(19000, position().lowered.unit) -- 18000 and the auction house's 5%, up to a whole silver
    end)

    -- A lot of the visit before may have sold: until the auction house answers again it is in no hand.
    it("gives a cost back only by lots answered on this visit", function()
      local scope = GC.Ledger.Context()
      GC.Acquisitions.Record({ source = "goldcap", itemID = 10, positionKey = KEY, quantity = 1, total = 18000,
        acquiredAt = 100, evidenceKey = "deal:1", character = scope.char, region = scope.region })
      GC.Acquisitions.RecordPost(KEY, 10, "Pants of Shadow Protection", scope.char, scope.region, 1, 200, 30000)
      _G.C_AuctionHouse.GetOwnedAuctions = function() return {} end
      GC.Sell.OnOwnedAuctions(true)
      assert.equal(1, GC.Acquisitions.WriteOff(10, 1, 500, scope))
      GC.Sell.Reset()
      show()
      assert.is_nil(GC.Acquisitions.UnitCostFor(10, KEY))
      GC.Sell.OnOwnedAuctions()
      show()
      assert.is_nil(GC.Acquisitions.UnitCostFor(10, KEY)) -- a read of the client's cache answers nothing
      GC.Sell.OnOwnedAuctions(true)
      show()
      assert.equal(18000, GC.Acquisitions.UnitCostFor(10, KEY))
    end)

    it("marks nothing where no price was lowered", function()
      returned = 2
      show()
      local row = herbRow()
      assert.equal(GC.SellUI.fmt.cell(30000), row.cells.price.text)
      assert.is_false(row.priceHover:IsShown())
    end)

    it("is off with its switch", function()
      GC.db.settings.sniper.foreverLowerReturned = false
      show()
      assert.equal(GC.SellUI.fmt.cell(30000), herbRow().cells.price.text)
      assert.is_nil(position().lowered)
      GC.db.settings.sniper.foreverLowerReturned = true
      show()
      assert.equal(15000, position().lowered.unit)
    end)
  end)

  describe("a held item", function()
    local LINK = "|cffffffff|Hitem:10:0:0:0:0:0:0:0:60:0:0:0:0:0|h[Belt]|h|r"
    local KEY = "item:10:5:0:0"

    -- One belt in the bags, one of the same up: the pace holds it as "enough".
    local function oneBelt()
      BAGS = { [0] = { { itemID = 10, stackCount = 1, itemName = "Belt", hyperlink = LINK } } }
      _G.C_Container.GetContainerItemLink = function(bag, slot)
        local stack = (BAGS[bag] or {})[slot]
        return stack and stack.hyperlink
      end
      _G.C_AuctionHouse.GetItemKeyInfo = function() return { isCommodity = false } end
      _G.C_AuctionHouse.PostItem = function(_, duration, quantity)
        posted[#posted + 1] = { duration = duration, quantity = quantity }
        return false
      end
      _G.C_Item.GetDetailedItemLevelInfo = function() return 5 end
      GC.db.sellMarks = { [KEY] = true }
      owned({ { auctionID = 9, itemKey = { itemID = 10, itemLevel = 5, itemSuffix = 0 }, quantity = 1,
        buyoutAmount = 12000 } })
    end

    before_each(function() setup(FOREVER) end)

    it("a one-stack item shows HOW MANY and MAX, and MAX posts it", function()
      oneBelt()
      GC.SellState.dockKey = KEY
      GC.QuoteCache.Set(GC.SellState.quotes, KEY, 12000, time())
      ready(12000)
      assert.equal(KEY, GC.SellUI.PostPanel.key)
      assert.is_truthy(unlit(container.paceLines.text):find("Your 1 already up cover", 1, true))
      assert.is_true(container.qtyMax.shown)
      assert.is_true(container.qtyBoxBg.shown)
      assert.equal("active", container.qtyMax.variant)
      container.qtyMax.scripts.OnClick(container.qtyMax)
      assert.equal(GC.SellPositions.ALL, GC.SellState.quantityOverrides[KEY])
      assert.equal("active", container.qtyMax.variant)
      post()
      assert.equal(1, #posted)
      assert.equal(1, posted[1].quantity)
    end)

    -- Owner, 2026-12-27: a second Ring of Precision in the bags, one already up: HOW MANY 0 and YOU GET 0
    -- under a lit POST.
    it("shows what POST lists of it, never 0, and one press in the dock lists it", function()
      oneBelt()
      GC.SellState.dockKey = KEY
      GC.QuoteCache.Set(GC.SellState.quotes, KEY, 12000, time())
      ready(12000)
      local position = GC.SellUI.PostPanel.position
      assert.same({ 1, 1, false, "enough" }, { GC.SellUtil.postQuantity(position) })
      assert.equal("1", container.qtyBox.text)
      assert.is_true(GC.SellPositions.Net(1, (GC.SellUtil.effectivePostUnit(position))) > 0)
      assert.equal(GC.SellPositions.Net(1, (GC.SellUtil.effectivePostUnit(position))), GC.SellUI.ROW.postNet(position))
      assert.is_truthy(unlit(container.paceLines.text):find("POST lists 1 more.", 1, true))
      assert.equal(0, #GC.SellState.queueEntries)          -- the queue still leaves it alone
      post()
      assert.equal(1, #posted)
      assert.equal(1, posted[1].quantity)
    end)

    it("is passed over by the walk when it keeps coming back besides", function()
      oneBelt()
      GC.QuoteCache.Set(GC.SellState.quotes, KEY, 12000, time())
      ready(12000)
      local skip = GC.SellState.queueSkipped[1]
      assert.equal("enough_listed", skip.reason)
      skip.reason, skip.also = "keeps_returning", "enough_listed"
      assert.same({}, GC.SellUI.Dock.Queued())
      skip.also = nil
      assert.same({ [KEY] = true }, GC.SellUI.Dock.Queued())
    end)

    it("the POST walk passes over it to the item that should go up", function()
      BAGS = { [0] = { { itemID = 10, stackCount = 20, itemName = "Herb" },
        { itemID = 11, stackCount = 5, itemName = "Moss" } } }
      GC.db.sellMarks = { ["commodity:10"] = true, ["commodity:11"] = true }
      owned({ lot(1), lot(2) })
      GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
      ready(12000)
      assert.equal("enough_listed", (function()
        for _, e in ipairs(GC.SellState.queueSkipped) do
          if e.positionKey == "commodity:10" then return e.reason end
        end
      end)())
      local current = GC.SellUI.Dock.Current()
      assert.equal("commodity:11", current.position.positionKey)
      -- The row still says why: clicking it brings the held item to the dock.
      GC.SellState.dockKey = "commodity:10"
      assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
    end)

    -- The owner's recording of 22.12: POST on Large Flat Tooth's row, again and again, did nothing but
    -- write "What you already have up (2) covers..." under the schematic the dock was on.
    describe("whose own row's POST is pressed", function()
      local HELD = "Enough of these are up already. Press POST again to list yours anyway"
      local clock
      -- Two seconds after the last press unless said otherwise: a double click is one press.
      local function pressRow(key, seconds)
        clock = clock + (seconds or 2)
        for _, row in ipairs(GC.SellUI.rows) do
          if row:IsShown() and row.kind == "position" and row.position.positionKey == key then
            GC.SellUI.Dock.OnPostClick(row)
            return
          end
        end
        error("no row of " .. key)
      end

      before_each(function()
        BAGS = { [0] = { { itemID = 10, stackCount = 20, itemName = "Herb" },
          { itemID = 11, stackCount = 5, itemName = "Moss" } } }
        _G.C_Item.GetItemNameByID = function(id) return id == 11 and "Moss" or "Herb" end
        GC.db.sellMarks = { ["commodity:10"] = true, ["commodity:11"] = true }
        deposits[2] = 90
        owned({ lot(1), lot(2) })
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
        ready(12000)
        assert.equal("commodity:11", GC.SellUI.Dock.Current().position.positionKey)
        clock = 50
        _G.GetTime = function() return clock end
      end)

      after_each(function() _G.GetTime = nil end)

      it("takes a double click as one press", function()
        pressRow("commodity:10")
        pressRow("commodity:10", 0.2)
        pressRow("commodity:10", 0.3)
        assert.equal(0, #posted)
        assert.equal(HELD, container.dockStatus.text)
        pressRow("commodity:10", 0.6) -- a second and more after the first
        assert.equal(20, posted[1].quantity)
      end)

      it("comes to the dock with the answer, and the next press lists it all", function()
        pressRow("commodity:10")
        assert.equal(0, #posted)
        assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
        assert.equal("Herb", container.queueLabel.text)
        assert.equal(HELD, container.dockStatus.text)
        assert.equal("Your 2 already up cover about 8 h of sales. POST lists 20 more.",
          unlit(container.paceLines.text))
        pressRow("commodity:10")
        assert.equal(1, #posted)
        assert.equal(20, posted[1].quantity)
        assert.equal(90, GC.SellState.postingPin.deposit)
      end)

      it("has the rows beside it priced meanwhile, as any other press does", function()
        local asked
        GC.SellWalk.Ahead = function(from) asked = from.positionKey end
        pressRow("commodity:10")
        assert.equal(0, #posted)
        assert.equal("commodity:10", asked)
      end)

      it("lists it from the dock's POST as well", function()
        pressRow("commodity:10")
        clock = clock + 2
        post()
        assert.equal(20, posted[1].quantity)
      end)

      it("asks again once the player has been to another item", function()
        pressRow("commodity:10")
        GC.SellUI.Dock.Take("commodity:11")
        pressRow("commodity:10")
        assert.equal(0, #posted)
        assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
        pressRow("commodity:10")
        assert.equal(20, posted[1].quantity)
      end)

      it("never lists more on one press than the sale pace wants once some have sold", function()
        pressRow("commodity:10")
        owned({})
        ready(12000)
        pressRow("commodity:10")
        assert.equal(1, #posted)
        assert.is_true(posted[1].quantity < 20)
      end)

      it("names the item in any other answer that is not about the dock's", function()
        GC.SellQuotes.driver.keyInfo = function() return nil end
        owned({})
        ready(12000)
        GC.SellUI.Dock.Take("commodity:11")
        pressRow("commodity:10")
        assert.equal("Herb: No exact auction key", container.dockStatus.text)
        assert.equal("commodity:11", GC.SellUI.Dock.Current().position.positionKey)
        pressRow("commodity:11")
        assert.equal("No exact auction key", container.dockStatus.text)
      end)
    end)

    it("retail has no enough_listed reason, so its walk is as it was", function()
      setup(RETAIL)
      owned({ lot(1), lot(2) })
      ready(12000)
      for _, e in ipairs(GC.SellState.queueSkipped) do assert.not_equal("enough_listed", e.reason) end
      assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
    end)
  end)

  describe("on retail", function()
    before_each(function() setup(RETAIL) end)

    -- The conveyor (owner, 2026-12-04, ClickUp 1an60e00rj6): POST and the post-next key post at
    -- once. An item whose price is not in yet gives way to the next one that has a price; one the
    -- player put in the dock themselves waits for its own.
    describe("the dock's conveyor", function()
      local function two()
        BAGS = { [0] = { { itemID = 10, stackCount = 20, itemName = "Herb" },
          { itemID = 11, stackCount = 5, itemName = "Moss" } } }
        GC.db.sellMarks = { ["commodity:10"] = true, ["commodity:11"] = true }
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
      end

      it("passes over an item with no price yet to the next one that has one, and comes back for it", function()
        two()
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
        assert.equal("commodity:11", GC.SellUI.Dock.Current().position.positionKey)
        assert.equal("POST", container.queueButton.label)
        ready(12000)
        assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
      end)

      it("posts the item it passed on to, at that item's price, on the first press", function()
        two()
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
        post()
        assert.equal(1, #posted)
        assert.equal(5000, posted[1].unit)
      end)

      it("waits on the price of an item the player put in the dock by key", function()
        two()
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
        GC.SellState.dockKey, GC.SellState.dockPicked = "commodity:10", "commodity:10"
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
        assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
      end)

      -- A price runs out with the clock and nothing is drawn: the dock would now post another item.
      it("posts nothing but redraws when the item the panel shows is no longer the one it would post", function()
        two()
        GC.QuoteCache.Set(GC.SellState.quotes, 10, 12000, time() - 110)
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time())
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
        assert.equal("commodity:10", GC.SellUI.PostPanel.position.positionKey)
        _G.time = function() return 1015 end -- Herb's price is now 125 s old
        post()
        assert.equal(0, #posted)
        assert.equal("commodity:11", GC.SellUI.PostPanel.position.positionKey)
        post()
        assert.equal(1, #posted)
        assert.equal(5000, posted[1].unit)
      end)

      it("posts on a price up to two minutes old", function()
        two()
        GC.QuoteCache.Set(GC.SellState.quotes, 10, 12000, time() - 110)
        GC.QuoteCache.Set(GC.SellState.quotes, 11, 5000, time() - 130)
        GC.SellCompose.Positions()
        GC.SellUI.List.RenderRows()
        assert.equal("commodity:10", GC.SellUI.Dock.Current().position.positionKey)
        assert.is_true(GC.SellPost.Ready(GC.SellUI.Dock.Current().position))
        local moss
        for _, p in ipairs(GC.SellState.positions) do if p.itemID == 11 then moss = p end end
        assert.is_false(GC.SellPost.Ready(moss))
      end)
    end)

    it("retail still holds back an item nobody else has up", function()
      GC.Data.GetItemValue = function(itemID) return itemID == 10 and { mv = 12000 } or nil end
      GC.SellCompose.Positions()
      GC.SellState.emptyAnswers[10] = { at = time(), answered = true }
      GC.SellCompose.NobodyUp(10)
      GC.SellCompose.Queue()
      for _, entry in ipairs(GC.SellState.queueEntries) do assert.are_not.equal("commodity:10", entry.positionKey) end
      GC.SellUI.List.RenderRows()
      assert.is_nil((container.dockSub.text or ""):find("nothing listed", 1, true))
    end)

    it("retail SELL is unchanged", function()
      ready(12000)
      assert.is_nil(GC.SellUI.PostPanel.Forever)
      assert.is_nil(GC.SellUI.ROW.foreverMark)
      assert.is_nil(GC.SellUI.fmt.paceTooltip)
      assert.is_nil(container.durationButtons)
      assert.is_nil(container.durationHead)
      assert.is_nil(container.paceLines)
      assert.is_nil(GC.SellUI.PostPanel.Week)
      assert.is_nil(container.weekChart)
      GC.SellState.quantityOverrides["commodity:10"] = 5
      container.qtyMax.scripts.OnClick(container.qtyMax)
      assert.is_nil(GC.SellState.quantityOverrides["commodity:10"]) -- MAX clears the typed number
      sales.perDay = 0.5
      ready(12000)
      assert.is_nil(herbRow().itemStock.text:find("24 h", 1, true))
      assert.is_not_nil(hover())
    end)
  end)
end)
