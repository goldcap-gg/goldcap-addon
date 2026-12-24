local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- Playing on two computers with the Companion paired on both: what a character bought on the other
-- computer comes down from goldcap.gg as open lots (GoldCap_AppData.openLots, the site's FIFO lots
-- still open), and SELL, MY LOTS and its SOLD OUT rows cost the units held from them where this
-- computer's own purchase batches run out. Display only: nothing of it reaches the save.
-- Through the real modules: bags and owned auctions -> SellCompose.Positions -> SellPositions.Build,
-- and the MY LOTS rows UI/Sell/Sold.lua paints.
describe("cost of what another computer bought (GoldCap_AppData.openLots)", function()
  local GC, SV, bags, kinds, slotKeys, OWNED
  local NOW = 1796661574
  local ME, REGION = "Owner-Dentarg", "eu"
  local ORE, GEAR = 23427, 222
  local PLAIN = "item:%d:0::0:0:0:7:0:0:0:0:0:0"
  local BONUSED = "item:%d:0::0:0:0:0:0:0:0:0:0:2:6652:1520"

  local function region(kind, parent)
    local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = v end
    function v:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function v:ClearAllPoints() self.points = {} end
    function v:SetSize() end function v:SetWidth() end function v:SetHeight() end
    function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
    function v:GetStringHeight() return (self.text or "") ~= "" and 14 or 0 end
    function v:SetLabel(t) self.label = t end
    function v:SetVariant(name) self.variant = name end
    function v:SetBusy(on) self.busy = on and true or false end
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
    return v
  end

  local function itemKey(itemID, level) return { itemID = itemID, itemLevel = level or 0, itemSuffix = 0, battlePetSpeciesID = 0 } end

  -- A fresh client: the save `SV`, the bags, the owned auctions and this install's GoldCap_AppData.
  local function setup(appData)
    bags, kinds, slotKeys, OWNED = { [0] = {} }, { [ORE] = true }, {}, {}
    _G.time = function() return NOW end
    _G.C_Timer = { After = function() end }
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    _G.GetCoinTextureString = function(n) return tostring(n) end
    _G.Enum = { AuctionHouseSortOrder = { Buyout = 4 } }
    _G.C_Container = {
      GetContainerNumSlots = function(bag) return bag == 0 and 8 or 0 end,
      GetContainerItemInfo = function(bag, slot) return (bags[bag] or {})[slot] end,
      GetContainerItemLink = function(bag, slot) return ((bags[bag] or {})[slot] or {}).hyperlink end,
    }
    _G.C_Item = { GetItemNameByID = function(id) return "Item " .. id end,
      GetDetailedItemLevelInfo = function() return 100 end, GetItemIconByID = function(id) return id end }
    _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
    _G.C_AuctionHouse = {
      MakeItemKey = function(itemID, level) return itemKey(itemID, level) end,
      GetItemKeyInfo = function(k)
        if kinds[k.itemID] == nil then return nil end
        return { isCommodity = kinds[k.itemID], itemName = "Item " .. k.itemID }
      end,
      GetItemKeyFromItem = function(location) return slotKeys[location.bag .. ":" .. location.slot] end,
      GetOwnedAuctions = function() return OWNED end,
    }
    _G.GoldCap_AppData = appData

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
      Data = { GetItemValue = function() return nil end },
    }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/Game.lua", GC)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Ledger.lua", GC)
    helper.loadModule("Core/SiteLots.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadModule("Core/BagStock.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
    helper.loadModule("Core/SoldLots.lua", GC)
    helper.loadModule("UI/SellViewModel.lua", GC)
    helper.loadSell(GC)
    SV = {}
    GC.Acquisitions.Init(SV)
    GC.Ledger.Init(SV)
    GC.Ledger.Context = function() return { char = ME, region = REGION } end
    GC.SiteLots.Adopt(_G.GoldCap_AppData)

    local root = region("Frame")
    root.HookScript = function(_, n, f) root.scripts[n] = f end
    root.status = region("FontString", root)
    GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8,
      rowWidth = 1100, rowHeight = 24 })
    GC.SellUI.container:Show()
  end

  after_each(function()
    _G.time, _G.CreateFrame, _G.GetCoinTextureString, _G.Enum, _G.C_Timer = os.time, nil, nil, nil, nil
    _G.C_Container, _G.C_AuctionHouse, _G.C_Item, _G.ItemLocation, _G.GoldCap_AppData = nil, nil, nil, nil, nil
  end)

  -- A lot as the Companion writes it (contract section 2): the purchase made on the other computer.
  local function lot(over)
    local out = { k = { "sniper\1" .. ME .. "\1ore" }, c = ME, r = REGION, i = ORE, o = 20, t = 20 * 150,
      at = NOW - 86400, s = "goldcap_sniper" }
    for key, value in pairs(over or {}) do out[key] = value end
    return out
  end

  local function stack(slot, itemID, count, link)
    bags[0][slot] = { itemID = itemID, stackCount = count, itemName = "Item " .. itemID,
      hyperlink = link and link:format(itemID) or nil }
  end

  -- A purchase on this computer's own books.
  local function bought(itemID, qty, total, at, evidenceKey)
    return assert(GC.Acquisitions.Record({ source = "auction_house", itemID = itemID,
      positionKey = "commodity:" .. itemID, itemName = "Item " .. itemID, quantity = qty, total = total,
      acquiredAt = at or (NOW - 3600), evidenceKey = evidenceKey, character = ME, region = REGION }))
  end

  local function compose()
    GC.SellCompose.Positions()
    GC.SellUI.List.RenderRows()
  end

  local function positionOf(key)
    for _, p in ipairs(GC.SellState.positions) do if p.positionKey == key then return p end end
    return nil
  end

  local function ore() return positionOf("commodity:" .. ORE) end

  local function deep(value)
    if type(value) ~= "table" then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = deep(v) end
    return out
  end

  describe("SELL", function()
    it("costs the units back in the bags from the other computer's purchase (the player's report)", function()
      setup({ openLots = { lot() } })
      stack(1, ORE, 20)
      compose()
      local p = ore()
      assert.equal("COMPLETE", p.coverage)
      assert.equal(20, p.knownQty)
      assert.equal(3000, p.knownCost)
      assert.not_equal("NO_COST", p.status)
      -- The purchase is the site's: this computer's books are not touched.
      assert.same({}, p.batches)
      assert.same({}, SV.acquisitions)
    end)

    it("is UNKNOWN without the lot, as 0.51.1 was", function()
      setup({})
      stack(1, ORE, 20)
      compose()
      assert.equal("UNKNOWN", ore().coverage)
      assert.equal("NO_COST", ore().status)
    end)

    it("costs from its own batch first and from the lot only what that does not cover", function()
      setup({ openLots = { lot({ o = 15, t = 15 * 300 }) } })
      bought(ORE, 5, 5 * 100)
      stack(1, ORE, 20)
      compose()
      assert.equal("COMPLETE", ore().coverage)
      assert.equal(5 * 100 + 15 * 300, ore().knownCost)
    end)

    -- Own first even when the site's purchase is older: the own batch is what this computer knows.
    it("draws its own newer batch before an older lot from the site", function()
      setup({ openLots = { lot({ o = 30, t = 30 * 300, at = NOW - 10 * 86400 }) } })
      bought(ORE, 5, 5 * 100, NOW - 3600)
      stack(1, ORE, 20)
      compose()
      assert.equal("COMPLETE", ore().coverage)
      assert.equal(5 * 100 + 15 * 300, ore().knownCost)
      -- And the own batch keeps its stock: nothing was drawn from it.
      assert.equal(5, GC.Acquisitions.GetActive({ char = ME, region = REGION })[1].remainingQty)
    end)

    it("takes the site's lots oldest first, at their own price each", function()
      setup({ openLots = {
        lot({ k = { "b" }, o = 10, t = 10 * 500, at = NOW - 2 * 86400 }),
        lot({ k = { "a" }, o = 10, t = 10 * 100, at = NOW - 5 * 86400 }),
      } })
      stack(1, ORE, 15)
      compose()
      assert.equal(10 * 100 + 5 * 500, ore().knownCost)
    end)

    it("leaves units beyond the lots uncosted", function()
      setup({ openLots = { lot({ o = 10, t = 10 * 150 }) } })
      stack(1, ORE, 20)
      compose()
      assert.equal("PARTIAL", ore().coverage)
      assert.equal(10, ore().knownQty)
    end)

    it("makes no row of a lot with nothing held", function()
      setup({ openLots = { lot() } })
      compose()
      assert.is_nil(ore())
    end)

    describe("never costs a purchase twice", function()
      it("refuses a lot whose key is a row of this computer's ledger", function()
        setup({ openLots = { lot({ k = { "other", "mail\1row" } }) } })
        GC.Ledger.Append({ key = "mail\1row", kind = "buy", source = "mail", itemID = ORE, qty = 20, total = 3000,
          at = NOW - 86400, char = ME, region = REGION })
        stack(1, ORE, 20)
        compose()
        assert.equal("UNKNOWN", ore().coverage)
      end)

      it("refuses a lot whose key is a Sniper key of a batch here, even one sold down to nothing", function()
        setup({ openLots = { lot() } })
        local batch = bought(ORE, 20, 20 * 150, NOW - 86400, "sniper\1" .. ME .. "\1ore")
        batch.remainingQty, batch.remainingTotal = 0, 0
        stack(1, ORE, 20)
        compose()
        assert.equal("UNKNOWN", ore().coverage)
      end)

      it("names the items another computer's lots are of, held here or not, never this one's own", function()
        setup({ openLots = { lot(), lot({ i = 77, k = { "other\1computer" } }), lot({ i = 78, c = "Somebody-Else", k = { "other\1two" } }) } })
        local context = GC.Ledger.Context()
        local wanted = { [ORE] = true, [77] = true, [78] = true, [79] = true }
        assert.same({ [ORE] = true, [77] = true }, GC.SiteLots.Items(context, wanted))
        assert.same({ [77] = true }, GC.SiteLots.Items(context, { [77] = true }))
        bought(ORE, 20, 20 * 150, NOW - 86400, "sniper\1" .. ME .. "\1ore")
        assert.same({ [77] = true }, GC.SiteLots.Items(context, wanted))
        assert.same({}, GC.SiteLots.Items({}, wanted))
      end)

      it("refuses a lot whose key is the buyer mail's key of a batch here", function()
        setup({ openLots = { lot({ k = { "buyrun\1x", "mail\1buyer" } }) } })
        local batch = bought(ORE, 5, 500, NOW - 3600, "goldcap-buy:1")
        batch.mailEvidenceKey = "mail\1buyer"
        stack(1, ORE, 20)
        compose()
        assert.equal("PARTIAL", ore().coverage)
        assert.equal(500, ore().knownCost)
      end)

      it("refuses a lot whose key is a purchase still pending here", function()
        setup({ openLots = { lot({ k = { "pend\1key" } }) } })
        assert.is_table(GC.Acquisitions.RecordPending({ itemID = ORE, quantity = 20, evidenceKey = "pend\1key",
          character = ME, region = REGION, completedAt = NOW - 100, positionKey = "commodity:" .. ORE, reason = "test" }))
        stack(1, ORE, 20)
        compose()
        assert.equal(0, ore().knownQty)
      end)
    end)

    describe("a full ledger", function()
      local function fill(n, firstAt)
        for index = 1, n do
          SV.ledger[index] = { key = "row" .. index, kind = "sale", at = firstAt + index }
        end
      end

      it("does not use a lot older than its oldest row: that lot may be one whose row it dropped", function()
        setup({ openLots = { lot({ at = NOW - 86400 }) } })
        fill(GC.Ledger.MAX_ENTRIES, NOW - 86400)
        stack(1, ORE, 20)
        compose()
        assert.equal("UNKNOWN", ore().coverage)
      end)

      it("uses a lot newer than its oldest row", function()
        setup({ openLots = { lot({ at = NOW - 100 }) } })
        fill(GC.Ledger.MAX_ENTRIES, NOW - 86400)
        stack(1, ORE, 20)
        compose()
        assert.equal("COMPLETE", ore().coverage)
      end)

      it("uses an old lot while the ledger has room", function()
        setup({ openLots = { lot({ at = NOW - 86400 }) } })
        fill(GC.Ledger.MAX_ENTRIES - 1, NOW - 86400)
        stack(1, ORE, 20)
        compose()
        assert.equal("COMPLETE", ore().coverage)
      end)
    end)

    describe("the character, the region and the item", function()
      local CASES = {
        { name = "the key as the addon writes it", over = { c = ME }, costs = true },
        { name = "the realm spelled with a space", over = { c = "owner-dentarg" }, costs = true },
        { name = "a bare name, from before the realm was known", over = { c = "Owner" }, costs = true },
        { name = "another character", over = { c = "Other-Dentarg" }, costs = false },
        { name = "the same name on another realm", over = { c = "Owner-Silvermoon" }, costs = false },
        { name = "another region", over = { r = "us" }, costs = false },
        { name = "another item", over = { i = 2589 }, costs = false },
      }
      for _, case in ipairs(CASES) do
        it((case.costs and "costs " or "does not cost ") .. "from " .. case.name, function()
          setup({ openLots = { lot(case.over) } })
          stack(1, ORE, 20)
          compose()
          assert.equal(case.costs and "COMPLETE" or "UNKNOWN", ore().coverage)
        end)
      end

      it("drops a malformed entry alone", function()
        local broken = {
          "not a table", lot({ k = {} }), lot({ k = { "" } }), lot({ k = "flat" }), lot({ c = "" }),
          lot({ r = 4 }), lot({ i = 0 }), lot({ i = 1.5 }), lot({ o = 0 }), lot({ o = -2 }), lot({ t = -1 }),
          lot({ t = 0.5 }), lot({ at = "today" }), lot({ s = {} }),
        }
        local lots = {}
        for _, entry in ipairs(broken) do lots[#lots + 1] = entry end
        lots[#lots + 1] = lot({ o = 20, t = 20 * 150 })
        setup({ openLots = lots })
        stack(1, ORE, 20)
        compose()
        assert.equal("COMPLETE", ore().coverage)
        assert.equal(3000, ore().knownCost)
      end)

      it("takes nothing from an openLots that is not a list", function()
        setup({ openLots = "lots" })
        stack(1, ORE, 20)
        compose()
        assert.equal("UNKNOWN", ore().coverage)
      end)
    end)

    describe("which position a lot costs", function()
      it("costs a piece of gear held under one key", function()
        setup({ openLots = { lot({ i = GEAR, o = 1, t = 5000 }) } })
        kinds[GEAR] = false
        stack(1, GEAR, 1, BONUSED)
        slotKeys["0:1"] = itemKey(GEAR, 619)
        compose()
        local p = positionOf("item:222:619:0:0")
        assert.equal("COMPLETE", p.coverage)
        assert.equal(5000, p.knownCost)
      end)

      it("costs no piece of an item held under two keys: the site names no version", function()
        setup({ openLots = { lot({ i = GEAR, o = 2, t = 10000 }) } })
        kinds[GEAR] = false
        stack(1, GEAR, 1, BONUSED)
        stack(2, GEAR, 1, BONUSED)
        slotKeys["0:1"] = itemKey(GEAR, 619)
        slotKeys["0:2"] = itemKey(GEAR, 626)
        compose()
        assert.equal("UNKNOWN", positionOf("item:222:619:0:0").coverage)
        assert.equal("UNKNOWN", positionOf("item:222:626:0:0").coverage)
      end)

      -- A version sold down to nothing is not held: it does not make the item's key ambiguous.
      it("costs the piece held when another version of it was sold out here", function()
        setup({ openLots = { lot({ i = GEAR, o = 1, t = 5000 }) } })
        local spent = assert(GC.Acquisitions.Record({ source = "auction_house", itemID = GEAR,
          positionKey = "item:222:619:0:0", itemName = "Item 222", quantity = 1, total = 4000,
          acquiredAt = NOW - 7200, character = ME, region = REGION }))
        spent.remainingQty, spent.remainingTotal = 0, 0
        kinds[GEAR] = false
        stack(1, GEAR, 1, BONUSED)
        slotKeys["0:1"] = itemKey(GEAR, 626)
        compose()
        assert.equal("COMPLETE", positionOf("item:222:626:0:0").coverage)
      end)

      it("costs an item kept under its plain key", function()
        setup({ openLots = { lot({ i = 42, o = 1, t = 700 }) } })
        kinds[42] = false
        stack(1, 42, 1, PLAIN)
        compose()
        assert.equal("COMPLETE", positionOf("item:42:100:7:0").coverage)
      end)
    end)

    -- A save of 0.51.1's, with its own purchases: the same figures with no key, an empty one, or
    -- lots of another character.
    it("gives exactly 0.51.1's figures without the key", function()
      local function figures(appData)
        setup(appData)
        bought(ORE, 5, 5 * 100)
        stack(1, ORE, 20)
        compose()
        local p = ore()
        return { p.coverage, p.knownQty, p.knownCost, p.status, deep(p.allocations), p.trackedQty, p.heldQty,
          deep(p.batches), deep(SV) }
      end
      local before = figures(nil)
      assert.equal("PARTIAL", before[1])
      assert.same(before, figures({}))
      assert.same(before, figures({ openLots = {} }))
      assert.same(before, figures({ openLots = { lot({ c = "Other-Dentarg" }) } }))
    end)

    it("writes nothing of the lots into the save", function()
      local function run(appData)
        setup(appData)
        bought(ORE, 5, 5 * 100)
        stack(1, ORE, 20)
        OWNED = { { auctionID = 9, itemKey = { itemID = ORE }, quantity = 4, status = 0, buyoutAmount = 300,
          timeLeftSeconds = 40000 } }
        GC.Sell.OnOwnedAuctions(true)
        compose()
        return deep(SV)
      end
      local without = run(nil)
      local with = run({ openLots = { lot() } })
      assert.equal("COMPLETE", ore().coverage)
      assert.same(without, with)
    end)
  end)

  describe("MY LOTS", function()
    local function shown(kind)
      local found = {}
      for _, row in ipairs(GC.SellUI.rows) do
        if row.shown and row.kind == kind then found[#found + 1] = row end
      end
      return found
    end
    local function signed(copper) return (copper < 0 and "" or "+") .. GC.Sell._FormatAmount(copper) end
    local SOLD_OUT = { auctionID = 7002, itemKey = { itemID = ORE }, quantity = 20, status = 1,
      buyoutAmount = 4000, timeLeftSeconds = 3500 }

    local function readRoster()
      GC.Sell.OnOwnedAuctions(true)
      GC.SellState.filterMode = "listed"
      GC.SellUI.List.RenderRows()
    end

    it("gives a SOLD OUT row of units bought on the other computer its cost and profit", function()
      setup({ openLots = { lot({ o = 20, t = 3000 }) } })
      OWNED = { SOLD_OUT }
      readRoster()
      local out = shown("soldOut")[1]
      assert.equal(signed(3800 - 3000), out.soldChip.goldcapText)
      assert.matches("paid " .. GC.Sell._FormatAmount(3000), out.itemStock.text, 1, true)
      assert.same({}, SV.acquisitions)
    end)

    it("shows no profit on that row without the lot, as 0.51.1 did", function()
      setup({})
      OWNED = { SOLD_OUT }
      readRoster()
      assert.equal("+" .. GC.Sell._FormatAmount(3800), shown("soldOut")[1].soldChip.goldcapText)
    end)

    it("costs a listed lot's repost advice from the site's lot", function()
      setup({ openLots = { lot({ o = 20, t = 3000 }) } })
      OWNED = { { auctionID = 9, itemKey = { itemID = ORE }, quantity = 20, status = 0, buyoutAmount = 300,
        timeLeftSeconds = 40000 } }
      readRoster()
      local p = ore()
      assert.equal("COMPLETE", p.coverage)
      assert.equal("COMPLETE", p.ownedLots[1].allocation.coverage)
      assert.equal(3000, p.ownedLots[1].allocation.knownCost)
    end)

    -- The player's report: "cost basis incomplete. Set costs to get repost advice". With a fresh
    -- price on the book, the listed lot gets its advice, weighed against what it cost.
    it("gives a listed lot repost advice at the other computer's cost", function()
      for _, appData in ipairs({ {}, { openLots = { lot({ o = 20, t = 3000 }) } } }) do
        setup(appData)
        OWNED = { { auctionID = 9, itemKey = { itemID = ORE }, quantity = 20, status = 0, buyoutAmount = 300,
          timeLeftSeconds = 40000 } }
        GC.SellState.quotesSeeded = true
        GC.SellState.quotes[ORE] = 250
        readRoster()
        local p = ore()
        if appData.openLots then
          assert.equal("COMPLETE", p.coverage)
          assert.equal(150, p.knownCost / p.knownQty)
          assert.is_table(p.recommendation)
          assert.is_string(p.recommendation.action)
        else
          assert.equal("NO_COST", p.status)
          assert.is_nil(p.recommendation)
        end
      end
    end)
  end)
end)
