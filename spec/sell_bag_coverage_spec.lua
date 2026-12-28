local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- The owner, in game (2026-09-23): "Jeb's Underwear isn't in Sell, and other items too -- why?"
-- A bag full of gear, none of it on TO POST. Two causes, both silent:
--   * the tab keyed a non-commodity stack from its item link and gave up on any link carrying
--     bonus IDs -- which is nearly all modern gear -- or a battle pet, rather than post under a
--     guessed item level. The client has an exact authority for this, the one the auction house
--     itself keys by: C_AuctionHouse.GetItemKeyFromItem on the stack's own bag slot.
--   * an item whose kind (commodity or not) the client had not answered yet was left out with no
--     row and no count.
describe("Sell tab, every tradeable bag item gets a row", function()
  local GC, root, render, container, bags, kinds, slotKeys, searches, results, posted, timers, created

  local function region(kind, parent)
    local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = v end
    function v:SetPoint() end
    function v:ClearAllPoints() end
    function v:SetSize() end function v:SetWidth() end function v:SetHeight() end
    function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
    function v:SetLabel(t) self.label = t end
    function v:SetVariant(name) self.variant = name end
    function v:SetBusy(on) self.busy = on and true or false end
    function v:SetScript(n, f) self.scripts[n] = f end
    function v:HookScript(n, f) self.scripts[n] = f end
    function v:Show() self.shown = true end function v:Hide() self.shown = false end
    function v:IsShown() return self.shown end
    function v:Enable() self.enabled = true end function v:Disable() self.enabled = false end
    function v:SetJustifyH() end function v:SetWordWrap(on) self.wordWrap = on end function v:SetTextColor(...) self.color = { ... } end
    function v:SetMaxLines(n) self.maxLines = n end
    function v:SetSpacing() end
    function v:SetAutoFocus() end function v:SetScrollChild() end
    function v:CreateTexture() return region("Texture", self) end
    function v:SetAllPoints() end function v:SetColorTexture() end
    function v:SetTexture() end function v:SetTexCoord() end
    function v:SetTextureSliceMargins() end function v:SetVertexColor() end
    function v:SetFrameStrata() end function v:SetFrameLevel() end
    function v:GetFrameLevel() return 0 end function v:EnableMouse() end
    return v
  end

  -- Links: the same item-string shape the existing specs use. Field 14 is the bonus-ID count.
  local PLAIN = "item:%d:0::0:0:0:7:0:0:0:0:0:0"
  local BONUSED = "item:%d:0::0:0:0:0:0:0:0:0:0:2:6652:1520"
  local PET = "battlepet:1234:25:3:1500:300:300:0"

  local function key(itemID, level, suffix, pet)
    return { itemID = itemID, itemLevel = level or 0, itemSuffix = suffix or 0, battlePetSpeciesID = pet or 0 }
  end

  local function keyName(k)
    return table.concat({ k.itemID, k.itemLevel or 0, k.itemSuffix or 0, k.battlePetSpeciesID or 0 }, ":")
  end

  before_each(function()
    bags, kinds, slotKeys, searches, results, posted = { [0] = {} }, {}, {}, {}, {}, {}
    timers, created = {}, {}
    _G.C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { seconds = seconds, fn = fn } end }
    _G.time = function() return 1000 end
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    _G.GetCoinTextureString = function(n) return tostring(n) end
    _G.Enum = { AuctionHouseSortOrder = { Buyout = 4 } }
    _G.C_Container = {
      GetContainerNumSlots = function(bag) return #(bags[bag] or {}) end,
      GetContainerItemInfo = function(bag, slot) return (bags[bag] or {})[slot] end,
      GetContainerItemLink = function(bag, slot) return ((bags[bag] or {})[slot] or {}).hyperlink end,
    }
    _G.C_Item = {
      GetItemNameByID = function(id) return "Item " .. id end,
      GetDetailedItemLevelInfo = function() return 100 end,
    }
    _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
    _G.C_AuctionHouse = {
      MakeItemKey = function(itemID, level, suffix, pet) return key(itemID, level, suffix, pet) end,
      -- `kinds[itemID]`: true commodity, false item, nil the client has not answered yet.
      GetItemKeyInfo = function(k)
        local kind = kinds[k.itemID]
        if kind == nil then return nil end
        return { isCommodity = kind, itemName = "Item " .. k.itemID }
      end,
      GetItemKeyFromItem = function(location) return slotKeys[location.bag .. ":" .. location.slot] end,
      IsThrottledMessageSystemReady = function() return true end,
      SendSearchQuery = function(k) searches[#searches + 1] = keyName(k) end,
      GetNumItemSearchResults = function(k) return #(results[keyName(k)] or {}) end,
      GetItemSearchResultInfo = function(k, i) return (results[keyName(k)] or {})[i] end,
      HasFullItemSearchResults = function() return true end,
      PostItem = function(location, _, quantity) posted[#posted + 1] = { slot = location.slot, quantity = quantity }; return false end,
      -- What AUCTION_HOUSE_AUCTION_CREATED's auctionID names, when the client knows it.
      GetAuctionInfoByID = function(auctionID) return created[auctionID] and { itemKey = created[auctionID] } or nil end,
    }

    GC = {
      Sell = {},
      Sniper = { IsAHOpen = function() return true end },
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
      Data = { GetItemValue = function() return nil end },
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
    _G.time, _G.CreateFrame, _G.GetCoinTextureString, _G.Enum = os.time, nil, nil, nil
    _G.C_Container, _G.C_AuctionHouse, _G.C_Item, _G.ItemLocation, _G.C_Timer = nil, nil, nil, nil, nil
  end)

  local function compose()
    GC.SellCompose.Positions()
    render()
  end

  -- The item goes in the dock (what a click on its row does, UI/Sell/Row.lua) and the dock's POST
  -- is pressed: the one place the posting deck posts from.
  -- The row put in the dock and painted there, as a click on it or the dock keys do: a press posts
  -- only the item the dock's panel shows (UI/Sell/Dock.lua's onQueueClick).
  local function postFromDock(row)
    GC.SellState.dockKey = row.position.positionKey
    GC.SellUI.Dock.PaintQueueButton()
    container.queueButton.scripts.OnClick(container.queueButton)
  end

  local function positions()
    return GC.SellState.positions
  end

  local function positionOf(positionKey)
    for _, p in ipairs(positions()) do if p.positionKey == positionKey then return p end end
    return nil
  end

  local function stack(slot, itemID, count, link, over)
    local info = { itemID = itemID, stackCount = count, itemName = "Item " .. itemID,
      hyperlink = link and link:format(itemID) or nil }
    for k, v in pairs(over or {}) do info[k] = v end
    bags[0][slot] = info
  end

  it("keys bonus-ID gear by the auction house's own ItemKey for its bag slot", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    compose()
    local p = positionOf("item:222:619:0:0")
    assert.is_truthy(p, "the bonus-ID stack has no row")
    assert.equal(1, p.bagQty)
    assert.equal("item:222:619:0:0", p.quoteKey)
  end)

  -- Everything already on the tab keeps its key byte for byte: ledgers, typed prices and
  -- listings are filed under it. Only stacks the link parse gave up on are keyed the new way.
  it("keeps a bonus-free item's key exactly as it was", function()
    kinds[42] = false
    stack(1, 42, 1, PLAIN)
    slotKeys["0:1"] = key(42, 555) -- even where the slot's ItemKey would say otherwise
    compose()
    local p = positionOf("item:42:100:7:0")
    assert.is_truthy(p)
    assert.is_nil(p.quoteKey)
    assert.is_nil(positionOf("item:42:555:0:0"))
  end)

  it("keys a caged battle pet by what its ItemKey carries, species included", function()
    kinds[82800] = false
    stack(1, 82800, 1, nil, { hyperlink = PET })
    slotKeys["0:1"] = key(82800, 25, 0, 1234)
    compose()
    assert.is_truthy(positionOf("item:82800:25:0:1234"))
  end)

  -- A pet's level on its row is the one its battle-pet link states. What the client's ItemKey
  -- carries in its level field for a pet is not confirmed off the client (final review M5), so
  -- the row never reads it as the pet's level.
  it("names a pet's level from its own link, never from the ItemKey", function()
    kinds[82800] = false
    stack(1, 82800, 1, nil, { hyperlink = "|Hbattlepet:1234:17:3:900:200:200:0|h[Anubisath Idol]|h" })
    slotKeys["0:1"] = key(82800, 1, 0, 1234)
    compose()
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    assert.matches("level 17", row.itemStock.text, 1, true)
    assert.is_nil(row.itemStock.text:find("level 1|", 1, true))
  end)

  -- The footer names the pet that went up, as the dock did a second before -- not "Pet Cage",
  -- the item every caged pet shares (final review M4).
  it("says Posted with the pet's own name", function()
    kinds[82800] = false
    stack(1, 82800, 1, nil, { hyperlink = "|Hbattlepet:1234:25:3:1500:300:300:0|h[Anubisath Idol]|h" })
    slotKeys["0:1"] = key(82800, 25, 0, 1234)
    local quotes = GC.SellState.quotes
    GC.QuoteCache.Set(quotes, "item:82800:25:0:1234", 90000, 1000)
    compose()
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" then postFromDock(row) end
    end
    assert.equal(1, #posted)
    GC.Sell.OnAuctionCreated(880)
    assert.matches("Posted · Anubisath Idol ×1", container.dockStatus.text, 1, true)
  end)

  local function rowOf(positionKey)
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" and row.position.positionKey == positionKey then return row end
    end
    return nil
  end

  -- Seen in WoW: Forever: names went blank on REFRESH, and some stayed blank after it. The client
  -- names an item it has not loaded yet "" (ContainerItemInfo.itemName is a string that is never
  -- nil), and the row painted that "" as the name.
  it("keeps the name a row already showed when the client names the item \"\"", function()
    kinds[2589] = true
    stack(1, 2589, 6, nil, { itemName = "Linen Cloth" })
    compose()
    assert.matches("Linen Cloth", rowOf("commodity:2589").cells.item.text, 1, true)
    bags[0][1].itemName = ""
    _G.C_Item.GetItemNameByID = function() return nil end
    compose()
    assert.matches("Linen Cloth", rowOf("commodity:2589").cells.item.text, 1, true)
  end)

  it("names an item first seen unloaded by its id, asks the client for it, and takes the name once it arrives", function()
    local asked = {}
    _G.C_Item.GetItemNameByID = function() return nil end
    _G.C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
    kinds[2589] = true
    stack(1, 2589, 6, nil, { itemName = "" })
    compose()
    assert.matches("Item 2589", rowOf("commodity:2589").cells.item.text, 1, true)
    assert.is_true(#asked > 0)
    for _, id in ipairs(asked) do assert.equal(2589, id) end
    _G.C_Item.GetItemNameByID = function() return "Linen Cloth" end
    compose()
    assert.matches("Linen Cloth", rowOf("commodity:2589").cells.item.text, 1, true)
  end)

  -- Every caged pet is item 82800: a name remembered by item would hand one pet another's.
  it("never names a caged pet after another pet it saw", function()
    kinds[82800] = false
    stack(1, 82800, 1, nil, { hyperlink = "|Hbattlepet:1234:25:3:1500:300:300:0|h[Anubisath Idol]|h" })
    slotKeys["0:1"] = key(82800, 25, 0, 1234)
    compose()
    assert.matches("Anubisath Idol", rowOf("item:82800:25:0:1234").cells.item.text, 1, true)
    stack(2, 82800, 1, nil, { hyperlink = "|Hbattlepet:5678:25:3:1500:300:300:0|h[]|h" })
    slotKeys["0:2"] = key(82800, 25, 0, 5678)
    compose()
    local text = rowOf("item:82800:25:0:5678").cells.item.text
    assert.is_nil(text:find("Anubisath Idol", 1, true))
    assert.matches("Item 82800", text, 1, true)
  end)

  -- Keyed gear the auction house will not take -- Warbound until equipped, and anything else not
  -- bound yet not auctionable -- is asked about too, while the auction house is open: no TO POST
  -- row, and no search spent on it (final review I3).
  it("asks the auction house about a keyed stack too, and leaves out one it refuses", function()
    GC.Sniper.IsAHOpen = function() return true end
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Warbound Helm" })
    stack(2, 222, 1, BONUSED, { itemName = "Tradeable Helm" })
    slotKeys["0:1"] = key(222, 619)
    slotKeys["0:2"] = key(222, 626)
    _G.C_AuctionHouse.IsSellItemValid = function(location) return location.slot ~= 1 end
    compose()
    assert.is_nil(positionOf("item:222:619:0:0"))
    assert.is_truthy(positionOf("item:222:626:0:0"))
    for _, row in ipairs(GC.SellUI.rows) do
      assert.is_false(row:IsShown() and row.kind == "waitItem")
    end
    local walk = GC.SellWalk.Queue()
    for _, id in ipairs(walk) do assert.are_not.equal("item:222:619:0:0", id) end
  end)

  -- A commodity the auction house will not take -- holiday candy that expires ("You cannot auction
  -- items with a limited duration") -- had a TO POST row, and its post went out and was never
  -- answered: the server drops it without a word, so the dock listened for a minute and then held
  -- the item. Blizzard's own Sell slot refuses it on the spot (probe 21.10).
  it("asks the auction house about a commodity stack too, and leaves out one it refuses", function()
    GC.Sniper.IsAHOpen = function() return true end
    kinds[37584] = true
    kinds[2589] = true
    stack(1, 37584, 4, PLAIN, { itemName = "Soothing Spearmint Candy" })
    stack(2, 2589, 20, PLAIN, { itemName = "Linen Cloth" })
    local displayErrors = {}
    _G.C_AuctionHouse.IsSellItemValid = function(location, displayError)
      displayErrors[#displayErrors + 1] = displayError
      return location.slot ~= 1
    end
    compose()
    assert.is_nil(positionOf("commodity:37584"))
    assert.is_truthy(positionOf("commodity:2589"))
    for _, row in ipairs(GC.SellUI.rows) do
      assert.is_false(row:IsShown() and row.kind == "waitItem")
    end
    for _, id in ipairs(GC.SellWalk.Queue()) do assert.are_not.equal("commodity:37584", id) end
    assert.is_true(#displayErrors > 0)
    for _, displayError in ipairs(displayErrors) do assert.is_false(displayError) end
  end)

  -- The client drops a bag item's data for a moment now and then, and while it is gone it says the
  -- auction house cannot take the stack. In a SELL refresh on WoW: Forever that took most rows off
  -- the list for one compose, and the next put them back (probe 08.11).
  it("keeps a stack whose item data the client has dropped for a moment", function()
    GC.Sniper.IsAHOpen = function() return true end
    kinds[2589], kinds[2947], kinds[774] = true, false, true
    stack(1, 2589, 20, PLAIN, { itemName = "Linen Cloth" })
    stack(2, 2947, 1, PLAIN, { itemName = "Small Throwing Knife" })
    local loaded = true
    _G.C_Item.IsItemDataCached = function() return loaded end
    _G.C_AuctionHouse.IsSellItemValid = function(location) return loaded and location.slot ~= 2 end
    compose()
    assert.is_truthy(positionOf("commodity:2589"))
    assert.is_nil(positionOf("item:2947:100:7:0"))

    loaded = false
    stack(3, 774, 2, PLAIN, { itemName = "Malachite" })
    compose()
    assert.is_truthy(positionOf("commodity:2589"), "a stack the auction house took stays")
    assert.is_nil(positionOf("item:2947:100:7:0"), "a stack it refused stays out")
    assert.is_truthy(positionOf("commodity:774"), "a stack never answered while loaded stays")

    loaded = true
    compose()
    assert.is_truthy(positionOf("commodity:2589"))
    assert.is_truthy(positionOf("commodity:774"))
    assert.is_nil(positionOf("item:2947:100:7:0"))
  end)

  -- /gc sellstate names a variant by its exact key: two item levels of one piece read as the same
  -- line by item ID alone (final review M7).
  it("names an unpriced variant by its exact key in /gc sellstate", function()
    local printed = {}
    GC.Print = function(line) printed[#printed + 1] = line end
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Foo Helm" })
    slotKeys["0:1"] = key(222, 619)
    compose()
    GC.slashHandlers.sellstate()
    assert.matches("Foo Helm (item:222:619:0:0)", table.concat(printed, "\n"), 1, true)
  end)

  it("still leaves soulbound stock out: the auction house refuses it", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { isBound = true })
    slotKeys["0:1"] = key(222, 619)
    compose()
    assert.is_nil(positionOf("item:222:619:0:0"))
    for _, row in ipairs(GC.SellUI.rows) do
      assert.is_false(row:IsShown() and row.kind == "waitItem")
    end
  end)

  -- An item the client has not classified yet is still on hand and still tradeable. It used to
  -- vanish: no row, no count, nothing to say it was there at all.
  it("shows an item it cannot key yet under its own heading, and files it once the client answers", function()
    GC.Sniper.IsAHOpen = function() return false end -- away from the auction house
    stack(1, 333, 1, PLAIN, { itemName = "Jeb's Underwear" })
    compose()
    local head, item
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "waitHead" then head = row end
      if row:IsShown() and row.kind == "waitItem" then item = row end
    end
    assert.is_truthy(head, "no heading for the stock the tab cannot key yet")
    assert.matches("WAITING FOR THE AUCTION HOUSE 1", helper.plain(head.sectionLabel.text), 1, true)
    -- The heading's aside is in the heading's own hint cell, to the row's right edge -- as long as
    -- the rest of the heading, it ran on past the list and was cut mid-word (M1). It wraps there
    -- rather than ending in "…", and the heading grows with it (owner's rule).
    assert.is_nil(head.sectionLabel.text:find("open the auction house", 1, true))
    assert.matches("open the auction house once", head.sectionHint.text, 1, true)
    assert.is_true(head.sectionHint.shown)
    assert.is_true(head.sectionHint.wordWrap)
    assert.is_nil(head.sectionHint.maxLines)
    assert.is_truthy(item)
    assert.matches("Jeb's Underwear ×1", item.sectionLabel.text, 1, true)
    assert.is_nil(positionOf("item:333:100:7:0"))
    -- The client answers (ITEM_KEY_ITEM_INFO_RECEIVED): the stack is re-scanned and filed.
    kinds[333] = false
    GC.Sell.OnItemKeyInfo(333)
    assert.is_truthy(positionOf("item:333:100:7:0"))
    for _, row in ipairs(GC.SellUI.rows) do
      assert.is_false(row:IsShown() and (row.kind == "waitHead" or row.kind == "waitItem"))
    end
  end)

  -- Post pins the stack it proved: for gear, the slot whose own ItemKey is the position's.
  it("posts a variant from the slot whose ItemKey is that variant's", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    stack(2, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    slotKeys["0:2"] = key(222, 626)
    compose()
    local state = GC.SellBags.LiveState(positionOf("item:222:626:0:0"), 1)
    assert.equal(2, state.slot)
    assert.equal("item:222:626:0:0", state.positionKey)
    state = GC.SellBags.LiveState(positionOf("item:222:619:0:0"), 1)
    assert.equal(1, state.slot)
  end)

  -- The market price of a variant is its own: the search goes out with the exact ItemKey and the
  -- answer is read from that key -- never the item's cheapest variant from the bare key.
  it("prices a variant from a search for its exact ItemKey", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    results["222:0:0:0"] = { { buyoutAmount = 1000, quantity = 1 } }  -- a cheaper, lower variant
    results["222:619:0:0"] = { { buyoutAmount = 50000, quantity = 1 } }
    compose()
    GC.Sell.Refresh(true)
    assert.same({ "222:619:0:0" }, searches)
    GC.Sell.OnItemSearchResults(222, key(222, 619))
    local p = positionOf("item:222:619:0:0")
    assert.equal(50000, p.displayMarketUnit)
  end)

  -- Player report, EU-Draenor (2026-09-26): Arcanoweave Reagent Rucksack, Blizzard's own browse
  -- showing "1,800g  150", and THE BOOK reading "12g  150" -- 1800/150. An item search row is
  -- identical auctions grouped, and buyoutAmount is what ONE of them costs: Blizzard's
  -- AuctionHouseItemSellFrame puts it straight into its per-unit price box. Dividing it by the
  -- row's quantity priced the bag at 12g, and MATCH matched that.
  it("reads an item row's buyoutAmount as the price of one, however many the row groups", function()
    kinds[240158] = false
    stack(1, 240158, 3, BONUSED)
    slotKeys["0:1"] = key(240158, 190)
    results["240158:190:0:0"] = {
      { buyoutAmount = 18000000, quantity = 150 },
      { buyoutAmount = 18940000, quantity = 3 },
    }
    compose()
    GC.Sell.Refresh(true)
    GC.Sell.OnItemSearchResults(240158, key(240158, 190))
    local quotes = GC.SellState.quotes
    local levels = quotes["item:240158:190:0:0"].levels
    assert.equal(18000000, levels[1].unitPrice)
    assert.equal(150, levels[1].quantity)
    assert.equal(18940000, levels[2].unitPrice)
    assert.equal(18000000, positionOf("item:240158:190:0:0").displayMarketUnit)
  end)

  -- The owner's save, WoW: Forever (2026-11-06): a scroll's item row grouped 2,774 lots at 1s, the
  -- player's one among them. An item row has no numOwnerItems, so the whole row read as the
  -- player's, and the 2s row behind it was the market. It counts its sellers, though: every one
  -- but the player holds at least one lot of it.
  describe("an item row holding the player's lot", function()
    local function scroll(rowOwners)
      kinds[222] = false
      stack(1, 222, 1, "item:%d::::::::10:::::::::")
      slotKeys["0:1"] = key(222, 10)
      results["222:10:0:0"] = {
        { buyoutAmount = 100, quantity = 2774, containsOwnerItem = true, totalNumberOfOwners = rowOwners },
        { buyoutAmount = 200, quantity = 38, containsOwnerItem = false, totalNumberOfOwners = 6 },
      }
      compose()
      GC.Sell.Refresh(true)
      GC.Sell.OnItemSearchResults(222, key(222, 10))
      return GC.SellState.quotes["item:222:10:0:0"]
    end

    it("counts its other sellers as competition in WoW: Forever", function()
      GC.ForeverScan = { Enabled = function() return true end }
      local quote = scroll(40)
      assert.equal(2774 - 39, quote.levels[1].ownerQty)
      assert.is_nil(quote.levels[2].ownerQty)
      assert.equal(100, quote.unit)
    end)

    it("stays the player's own when nobody else sells in it", function()
      GC.ForeverScan = { Enabled = function() return true end }
      local quote = scroll(1)
      assert.is_nil(quote.levels[1].ownerQty)
      assert.equal(200, quote.unit)
    end)

    it("is read as it always was on retail", function()
      local quote = scroll(40)
      assert.is_nil(quote.levels[1].ownerQty)
      assert.equal(200, quote.unit)
    end)
  end)

  -- WoW: Forever (2026-11-06): an item's deposit is quoted for the stack itself, the one bag slot
  -- POST posts from (C_AuctionHouse.CalculateItemDeposit takes its ItemLocation).
  it("names the deposit an item's post puts up, from its own bag slot, in WoW: Forever", function()
    GC.ForeverScan = { Enabled = function() return true end }
    local asked
    _G.C_AuctionHouse.CalculateItemDeposit = function(location, duration, quantity)
      asked = { location.bag, location.slot, duration, quantity }
      return 120
    end
    kinds[222] = false
    stack(1, 222, 1, "item:%d::::::::5:::::::::")
    slotKeys["0:1"] = key(222, 5)
    results["222:5:0:0"] = { { buyoutAmount = 50000, quantity = 1 } }
    compose()
    GC.Sell.Refresh(true)
    GC.Sell.OnItemSearchResults(222, key(222, 5))
    compose()
    assert.equal("item:222:5:0:0", GC.SellUI.PostPanel.position.positionKey)
    assert.is_truthy(container.dockSub.text:find("deposit " .. GC.Util.Money(120), 1, true), container.dockSub.text)
    assert.same({ 0, 1, 2, 1 }, asked)
  end)

  it("hands the searched ItemKey on with the item search results", function()
    local f = assert(io.open("GoldCap/Core/Init.lua", "r"))
    local init = f:read("*a")
    f:close()
    local handler = assert(init:match('event == "ITEM_SEARCH_RESULTS_UPDATED" then(.-)\n  elseif'))
    assert.is_truthy(handler:find("GC.Sell.OnItemSearchResults(itemKey.itemID, itemKey)", 1, true), handler)
  end)

  -- Two variants of one item are two positions, and one can be late while the other posts. A
  -- creation the client names must go to the variant it names -- item level and suffix, not the
  -- itemID alone, which both share (review M2).
  it("tells a late variant from the one on the wire by the item level the client names", function()
    local recorded, real = {}, GC.Acquisitions.RecordPost
    GC.Acquisitions.RecordPost = function(...) recorded[#recorded + 1] = { ... }; return real(...) end
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    stack(2, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    slotKeys["0:2"] = key(222, 626)
    local quotes = GC.SellState.quotes
    GC.QuoteCache.Set(quotes, "item:222:619:0:0", 50000, 1000)
    GC.QuoteCache.Set(quotes, "item:222:626:0:0", 60000, 1000)
    compose()
    local function press(positionKey)
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.positionKey == positionKey then
          postFromDock(row)
          return row
        end
      end
      error("no row for " .. positionKey)
    end
    press("item:222:619:0:0")
    for i = #timers, 1, -1 do if timers[i].seconds == 8 then table.remove(timers, i).fn() end end
    local wire = press("item:222:626:0:0")
    assert.equal(2, #posted)
    -- The WIRE's variant named first: by order alone the late 619 would take it (review NM2).
    created[702] = key(222, 626)
    GC.Sell.OnAuctionCreated(702)
    assert.is_nil(wire.postStage)
    local live = GC.Sell._LiveLate()
    assert.equal(1, #live)
    assert.equal("item:222:619:0:0", live[1].pin.positionKey) -- still listening for 619
    created[701] = key(222, 619)
    GC.Sell.OnAuctionCreated(701)
    assert.equal(0, #GC.Sell._LiveLate())
    -- 626 went out while 619's answer was open: neither creation is certain, so neither is
    -- written down here -- the owned list records both for what they are.
    assert.equal(0, #recorded)
  end)

  -- For gear the client's AuctionInfo also carries the buyout, which a pin knows exactly: a
  -- named creation whose buyout is another post's is not this one's.
  it("tells two posts of one item apart by the buyout the client names", function()
    local recorded, real = {}, GC.Acquisitions.RecordPost
    GC.Acquisitions.RecordPost = function(...) recorded[#recorded + 1] = { ... }; return real(...) end
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    stack(2, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    slotKeys["0:2"] = key(222, 626)
    local quotes = GC.SellState.quotes
    GC.QuoteCache.Set(quotes, "item:222:619:0:0", 50000, 1000)
    GC.QuoteCache.Set(quotes, "item:222:626:0:0", 60000, 1000)
    compose()
    local function press(positionKey)
      for _, row in ipairs(GC.SellUI.rows) do
        if row:IsShown() and row.kind == "position" and row.position.positionKey == positionKey then
          postFromDock(row)
          return row
        end
      end
      error("no row for " .. positionKey)
    end
    press("item:222:619:0:0")
    for i = #timers, 1, -1 do if timers[i].seconds == 8 then table.remove(timers, i).fn() end end
    press("item:222:626:0:0")
    -- Named by item alone (level 0), with 626's buyout.
    _G.C_AuctionHouse.GetAuctionInfoByID = function() return { itemKey = key(222), buyoutAmount = 60000 } end
    GC.Sell.OnAuctionCreated(703)
    local live = GC.Sell._LiveLate()
    assert.equal(1, #live)
    assert.equal("item:222:619:0:0", live[1].pin.positionKey) -- 626's, not the late 619's
    assert.equal(0, #recorded)
  end)

  -- A guessed variant is never written down (review NM-E). A late 626 takes an unnamed creation by
  -- the order rule; the auction is a 619 of the same item. Nothing records 626 from the guess,
  -- and the owned list records the 619 for what it is.
  it("never writes down a guessed variant", function()
    local recorded, real = {}, GC.Acquisitions.RecordPost
    GC.Acquisitions.RecordPost = function(...) recorded[#recorded + 1] = { ... }; return real(...) end
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 626)
    local quotes = GC.SellState.quotes
    GC.QuoteCache.Set(quotes, "item:222:626:0:0", 60000, 1000)
    compose()
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "position" then postFromDock(row) end
    end
    assert.equal(1, #posted)
    for i = #timers, 1, -1 do if timers[i].seconds == 8 then table.remove(timers, i).fn() end end
    GC.Sell.OnAuctionCreated(801) -- the client names nothing
    assert.equal(0, #recorded)
    _G.C_AuctionHouse.GetOwnedAuctions = function()
      return { { auctionID = 801, itemKey = key(222, 619), quantity = 1, buyoutAmount = 60000, status = 0,
        itemLink = BONUSED:format(222) } }
    end
    GC.Sell.OnOwnedAuctions()
    local keys = {}
    for _, activity in ipairs(GC.Acquisitions.GetActivities({ char = "Owner-Dentarg", region = "eu" })) do
      keys[#keys + 1] = activity.positionKey
    end
    assert.same({ "item:222:619:0:0" }, keys)
  end)

  -- goldcap.gg's rival facts on the player's own lots (GoldCapDB.ownedLots, GC.Data.RecordRivalFacts):
  -- an answer is for one exact ItemKey, and only the lots of that key take what it says. WoW:
  -- Forever's random suffixes share an item ID: an answer for "of the Bear" must never stamp an
  -- "of the Owl" lot.
  describe("the rival facts on the player's own lots", function()
    local BEAR, OWL = key(222, 40, 1001), key(222, 40, 1002)
    local stamped

    before_each(function()
      GC.ForeverScan = { Enabled = function() return true end }
      stamped = {}
      GC.Data.RecordRivalFacts = function(_, facts, scope, now)
        stamped.calls = (stamped.calls or 0) + 1
        for auctionID, fact in pairs(facts) do stamped[auctionID] = fact end
        stamped.scope, stamped.now = scope, now
        return 0
      end
      kinds[222] = false
      _G.C_AuctionHouse.GetOwnedAuctions = function()
        return {
          { auctionID = 901, itemKey = BEAR, quantity = 1, buyoutAmount = 30000, status = 0 },
          { auctionID = 902, itemKey = OWL, quantity = 1, buyoutAmount = 30000, status = 0 },
        }
      end
      GC.Sell.OnOwnedAuctions(true)
    end)

    it("stamps the lot of the answered suffix and leaves the other suffix's lot alone", function()
      results["222:40:1001:0"] = {
        { buyoutAmount = 29000, quantity = 2 },
        { buyoutAmount = 30000, quantity = 1 },
        { buyoutAmount = 30000, quantity = 1, containsOwnerItem = true },
      }
      compose()
      GC.Sell.Refresh(true)
      assert.equal("222:40:1001:0", searches[1])
      GC.Sell.OnItemSearchResults(222, BEAR)
      assert.same({ rivalUnit = 29000, rivalAhead = 2, rivalTied = 1 }, stamped[901])
      assert.is_nil(stamped[902])
      assert.equal("Owner-Dentarg", stamped.scope.char)
      assert.equal(1000, stamped.now)
    end)

    it("stamps a bare item's lot from the bare item's answer, and no variant's lot from it", function()
      _G.C_AuctionHouse.GetOwnedAuctions = function()
        return { { auctionID = 903, itemKey = key(333), quantity = 1, buyoutAmount = 30000, status = 0 },
          { auctionID = 901, itemKey = BEAR, quantity = 1, buyoutAmount = 30000, status = 0 } }
      end
      kinds[333] = false
      GC.Sell.OnOwnedAuctions(true)
      results["333:0:0:0"] = { { buyoutAmount = 29500, quantity = 4 }, { buyoutAmount = 30000, quantity = 1, containsOwnerItem = true } }
      compose()
      GC.Sell.Refresh(true)
      while searches[1] and searches[1] ~= "333:0:0:0" do
        GC.Sell.OnItemSearchResults(222, BEAR)
        table.remove(searches, 1)
      end
      stamped = {}
      GC.Sell.OnItemSearchResults(333, key(333))
      assert.same({ rivalUnit = 29500, rivalAhead = 4, rivalTied = 0 }, stamped[903])
      assert.equal(1, stamped.calls)
      -- The item's bare key answers for every variant at once: no lot of one variant takes it.
      stamped = {}
      GC.SellOwned.StampRivals("item", 222, { { unitPrice = 1, quantity = 9 } })
      assert.is_nil(stamped.calls)
    end)

    -- Retail: a recipe's ItemKey carries its one item level (a Midnight schematic is
    -- item:278333:80), and a lot of it with nothing in the bags is no variant, so the tab prices it
    -- by the bare item's search. That answer is its book, and its lot takes what it says.
    it("stamps a lot that is no variant from the bare item's answer, its key's level and all", function()
      GC.ForeverScan = nil
      kinds[444] = false
      _G.C_AuctionHouse.GetOwnedAuctions = function()
        return { { auctionID = 904, itemKey = key(444, 80), quantity = 1, buyoutAmount = 17000, status = 0 } }
      end
      GC.Sell.OnOwnedAuctions(true)
      results["444:0:0:0"] = { { buyoutAmount = 17000, quantity = 1 }, { buyoutAmount = 17000, quantity = 1, containsOwnerItem = true } }
      compose()
      assert.is_nil(positionOf("item:444:80:0:0").quoteKey)
      GC.Sell.Refresh(true)
      while searches[1] and searches[1] ~= "444:0:0:0" do
        GC.Sell.OnItemSearchResults(222, BEAR)
        table.remove(searches, 1)
      end
      stamped = {}
      GC.Sell.OnItemSearchResults(444, key(444))
      assert.same({ rivalUnit = 17000, rivalAhead = 0, rivalTied = 1 }, stamped[904])
    end)
  end)

  -- BagStock leaves a soulbound copy out, but the Post matcher could still pin one sharing the
  -- ItemKey -- the auction house refuses it, and the tradeable copy could never be posted (M8).
  it("never pins a soulbound copy for Post", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { isBound = true })
    stack(2, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    slotKeys["0:2"] = key(222, 619)
    compose()
    local state = GC.SellBags.LiveState(positionOf("item:222:619:0:0"), 1)
    assert.equal(2, state.slot)
  end)

  -- Two copies of one piece at two item levels were two identical rows. The row names its level,
  -- and its tooltip is the stack itself, not the base item (M9).
  it("names a variant's item level on its row, and shows the stack itself on hover", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Foo Helm" })
    slotKeys["0:1"] = key(222, 619)
    compose()
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    assert.matches("ilvl 619", row.itemStock.text, 1, true)
    local shown = {}
    _G.GameTooltip = { SetOwner = function() end, Show = function() end, AddLine = function() end,
      SetBagItem = function(_, bag, slot) shown.bag, shown.slot = bag, slot end,
      SetItemByID = function(_, id) shown.itemID = id end }
    GC.Theme.ItemTooltipOutside = function() end
    row.scripts.OnEnter(row)
    assert.same({ bag = 0, slot = 1 }, shown)
    -- The row owns the tooltip, and says which variant it stands for: GoldCap's own block under
    -- it (UI/Tooltip.lua) reads that off the tooltip's owner -- review N7, NI-B.
    assert.equal("level", row.goldcapVariant)
    -- Leaving closes the whole tooltip, the pet card Blizzard may have opened for a cage too
    -- (GameTooltip_Hide) -- review N5.
    local hid = false
    _G.GameTooltip_Hide = function() hid = true end
    row.scripts.OnLeave(row)
    _G.GameTooltip, _G.GameTooltip_Hide = nil, nil
    assert.is_true(hid)
    assert.is_nil(row.goldcapVariant)
  end)

  -- The auction house files a Midnight schematic under its one item level (item:278333:80), so its
  -- Sell key is a level key like gear's. But a recipe comes at no other level: the row names none,
  -- the panel has no "no market figure for this item level", and the hover shows GoldCap's block
  -- as a bag slot's does (owner, 2026-10-19). Its price is still its own book's.
  it("names no item level on a recipe, which comes at only one", function()
    _G.C_Item.GetItemInfoInstant = function(id) if id == 222 then return 222, "", "", "", 0, 9, 1 end end
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Schematic: Foo" })
    slotKeys["0:1"] = key(222, 80)
    compose()
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    assert.is_nil(row.cells.item.text:find("ilvl", 1, true))
    local p = positionOf("item:222:80:0:0")
    assert.equal("level", p.variantKind) -- still priced from its own book
    assert.is_nil((GC.SellViewModel.Expansion(p).factsText or ""):find("no market figure", 1, true))
    _G.GameTooltip = { SetOwner = function() end, Show = function() end, AddLine = function() end,
      SetBagItem = function() end, SetItemByID = function() end }
    GC.Theme.ItemTooltipOutside = function() end
    row.scripts.OnEnter(row)
    _G.GameTooltip = nil
    assert.is_nil(row.goldcapVariant)
  end)

  -- WoW: Forever (2026-11-06): an item ID has one item level there, and its ItemKey states it for
  -- gear and bags alike (item:828:5:0:0, Small Blue Pouch, on the owner's save). Its row names no
  -- level, and it keeps the item's own AH value, while the search stays on the stack's own key.
  it("keeps the item's own market value for a level key in WoW: Forever", function()
    _G.C_Item.GetItemInfoInstant = function(id) if id == 222 then return 222, "", "", "", 0, 4, 1 end end
    GC.ForeverScan = { Enabled = function() return true end }
    GC.Data.GetItemValue = function(id) return id == 222 and { mv = 30000, source = "scan" } or nil end
    kinds[222] = false
    -- A Forever link: the bonus-ID count (field 14) is empty, so the slot's ItemKey keys it.
    stack(1, 222, 1, "item:%d::::::::5:::::::::", { itemName = "Small Blue Pouch" })
    slotKeys["0:1"] = key(222, 5)
    compose()
    local p = positionOf("item:222:5:0:0")
    assert.equal("item:222:5:0:0", p.quoteKey)
    assert.is_nil(p.variantKind)
    assert.equal(30000, p.marketValue)
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    assert.is_nil((row.cells.item.text .. row.itemStock.text):find("ilvl", 1, true))
    GC.ForeverScan = nil
  end)

  it("still names the item level on armor", function()
    _G.C_Item.GetItemInfoInstant = function(id) if id == 222 then return 222, "", "", "", 0, 4, 1 end end
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Foo Helm" })
    slotKeys["0:1"] = key(222, 619)
    compose()
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    assert.matches("ilvl 619", row.itemStock.text, 1, true)
    assert.matches("no market figure for this item level",
      GC.SellViewModel.Expansion(positionOf("item:222:619:0:0")).factsText or "", 1, true)
  end)

  -- Escape, the auction house closing, a tab switch by keybinding, a re-render after a post: the
  -- row goes with the cursor still on it, and OnLeave never comes. The next item tooltip -- a bag
  -- slot's -- is its own, and keeps GoldCap's value (review NI-B).
  it("keeps GoldCap's value on the next item tooltip after a variant row goes without OnLeave", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED, { itemName = "Foo Helm" })
    slotKeys["0:1"] = key(222, 619)
    compose()
    local row
    for _, candidate in ipairs(GC.SellUI.rows) do
      if candidate:IsShown() and candidate.kind == "position" then row = candidate end
    end
    local owner, lines, postCall = nil, {}, nil
    _G.GameTooltip = { SetOwner = function(_, frame) owner = frame end, GetOwner = function() return owner end,
      Show = function() end, SetBagItem = function() end,
      AddLine = function(_, text) lines[#lines + 1] = text end,
      AddDoubleLine = function(_, left) lines[#lines + 1] = left end }
    GC.Theme.ItemTooltipOutside = function(frame) _G.GameTooltip:SetOwner(frame) end
    _G.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCall = fn end }
    _G.Enum.TooltipDataType = { Item = 0 }
    _G.C_Item.GetItemInfoInstant = function() return 222 end
    GC.db = { settings = { tooltip = true } }
    GC.Data.GetItemValue = function() return { mv = 9000000, sold = 50, ts = 1000 } end
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)

    row.scripts.OnEnter(row)
    postCall(_G.GameTooltip, { id = 222 })
    assert.matches("no market figure for this item level", table.concat(lines, " | "), 1, true)

    container:Hide() -- Escape: gone under a stationary cursor, no OnLeave
    row.scripts.OnHide(row)
    assert.is_nil(row.goldcapVariant)
    lines = {}
    _G.GameTooltip:SetOwner({}) -- a bag slot's button
    postCall(_G.GameTooltip, { id = 222 })
    local text = table.concat(lines, " | ")
    _G.GameTooltip, _G.TooltipDataProcessor = nil, nil
    assert.matches("GoldCap value", text, 1, true)
    assert.is_nil(text:find("no market figure", 1, true))
  end)

  -- A read cut short -- more rows than the tab reads, or an answer the client does not hold in
  -- full -- says so on the levels themselves, for THE BOOK's "past the read" (M5).
  it("marks a read the client cut short", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    local rows = {}
    for i = 1, 101 do rows[i] = { buyoutAmount = 1000 + i, quantity = 1 } end
    results["222:619:0:0"] = rows
    compose()
    GC.Sell.Refresh(true)
    GC.Sell.OnItemSearchResults(222, key(222, 619))
    local quotes = GC.SellState.quotes
    assert.is_true(quotes["item:222:619:0:0"].levels.cut)
  end)

  -- "PRICING n/m" counts the deck's own rows; a variant's walk entry is its quote id (M10).
  it("counts a variant's pricing in the deck's progress", function()
    kinds[222] = false
    stack(1, 222, 1, BONUSED)
    slotKeys["0:1"] = key(222, 619)
    compose()
    GC.Sell.Refresh(true)
    local refresh = GC.SellState.refresh
    local _, total = refresh.deckProgress()
    assert.equal(1, total)
  end)

  -- At the auction house, a stack the client has classified but will not key: when the auction
  -- house says it cannot take it, it is not tradeable stock at all; when it can, the heading
  -- says what is actually missing rather than "open the auction house" (M10).
  it("asks the auction house, while it is open, whether an unkeyable stack can ever be posted", function()
    GC.Sniper.IsAHOpen = function() return true end
    kinds[444] = false
    kinds[555] = false
    stack(1, 444, 1, BONUSED, { itemName = "Relic" })
    stack(2, 555, 1, BONUSED, { itemName = "Oddity" })
    local displayErrors = {}
    _G.C_AuctionHouse.IsSellItemValid = function(location, displayError)
      displayErrors[#displayErrors + 1] = displayError
      return location.slot == 2
    end
    compose()
    local head, items = nil, {}
    for _, row in ipairs(GC.SellUI.rows) do
      if row:IsShown() and row.kind == "waitHead" then head = row end
      if row:IsShown() and row.kind == "waitItem" then items[#items + 1] = row.sectionLabel.text end
    end
    assert.equal(1, #items)
    assert.matches("Oddity", items[1], 1, true)
    assert.matches("the auction house has not sent details for these yet", head.sectionHint.text, 1, true)
    -- Asked quietly: with its error display on, every compose at the auction house put the red
    -- "can't auction" error and its sound on screen, once a second through a Sell walk (N1).
    assert.is_true(#displayErrors > 0)
    for _, displayError in ipairs(displayErrors) do assert.is_false(displayError) end
  end)

  -- GC.db.commodityByItem is capped (Services/Sell/Bags.lua, 2000 answers): past it a bag scan
  -- keeps what is on hand or on sale -- and, in WoW: Forever, what the current scan's fold holds.
  describe("the remembered commodity answers past their cap", function()
    local function overfull()
      local known = {}
      for id = 50001, 52100 do known[id] = true end -- 2100 answers for items nobody carries
      return known
    end

    local function count(t)
      local n = 0
      for _ in pairs(t) do n = n + 1 end
      return n
    end

    it("keeps only what is on hand or on sale where no Forever fold is (retail)", function()
      GC.db = { commodityByItem = overfull() }
      kinds[42] = false
      stack(1, 42, 1, PLAIN)
      compose()
      assert.equal(1, count(GC.db.commodityByItem))
      assert.is_false(GC.db.commodityByItem[42])
    end)

    -- Review, 2026-11-06: the Forever Deals board remembers its answers here too (hundreds per
    -- fold), and every bag scan past the cap wiped them, so each session asked the server again.
    it("keeps every answer the current Forever fold holds, and no other", function()
      GC.db = { commodityByItem = overfull() }
      GC.ForeverScan = { Fold = function()
        return { at = 1, items = { [50001] = "1,1,1,;0x1", [50002] = "2,1,1,;0x1" } }
      end }
      kinds[42] = false
      stack(1, 42, 1, PLAIN)
      compose()
      assert.equal(3, count(GC.db.commodityByItem))
      assert.is_true(GC.db.commodityByItem[50001])
      assert.is_true(GC.db.commodityByItem[50002])
      assert.is_false(GC.db.commodityByItem[42])
    end)
  end)

  -- The auction house opening on another tab (GC.Sniper.OnAuctionHouseShow's GC.Sell.Refresh(nil,
  -- true)) composed the whole tab for the number on its rail button: 33-83 ms of the opening frame
  -- on the owner's save (AH opening probe, 2026-12-09). It counts the bags instead, and the rows
  -- are composed when the tab is shown.
  describe("a visit while the tab is not on screen", function()
    local builds

    -- A commodity in two stacks (one row), a plain item, bonus gear keyed by its slot, and an item
    -- the client has not keyed yet (no row until it answers).
    local function fill()
      kinds[2589], kinds[42], kinds[222] = true, false, false
      stack(1, 2589, 20, PLAIN)
      stack(2, 2589, 7, PLAIN)
      stack(3, 42, 1, PLAIN)
      stack(4, 222, 1, BONUSED)
      slotKeys["0:4"] = key(222, 619)
      stack(5, 999, 1, PLAIN)
      -- Records the build files under the same keys, and one with nothing in the bags: rows of
      -- their own, none of them counted.
      GC.Acquisitions.Record({ source = "goldcap", itemID = 2589, positionKey = "commodity:2589",
        itemName = "Item 2589", quantity = 30, total = 3000, acquiredAt = 1, evidenceKey = "buy:2589",
        character = "Owner-Dentarg", region = "eu" })
      GC.Acquisitions.Record({ source = "goldcap", itemID = 4306, positionKey = "commodity:4306",
        itemName = "Item 4306", quantity = 5, total = 500, acquiredAt = 1, evidenceKey = "buy:4306",
        character = "Owner-Dentarg", region = "eu" })
      builds = 0
      local build = GC.SellPositions.Build
      GC.SellPositions.Build = function(...)
        builds = builds + 1
        return build(...)
      end
    end

    it("counts the tab's number from the bags, the number a compose stamps, and composes nothing", function()
      fill()
      container:Hide()
      GC.Sell.Refresh(nil, true)
      assert.equal(0, builds)
      local counted = GC.Sell.SellableCount()
      assert.equal(3, counted)
      assert.equal(0, builds)
      GC.Sell.Show()
      assert.equal(1, builds)
      assert.equal(counted, GC.Sell.SellableCount())
      assert.is_truthy(positionOf("commodity:2589"))
      assert.is_nil(positionOf("commodity:4306")) -- bought, in no bag and on no auction: no row
    end)

    it("composes on the visit as before while the tab is on screen", function()
      fill()
      GC.Sell.Refresh(nil, true)
      assert.equal(1, builds)
      assert.equal(3, GC.Sell.SellableCount())
    end)

    -- The listings query the visit sends answers a moment later, and composed the tab again.
    it("reads an answer of the player's lots without composing the tab", function()
      fill()
      container:Hide()
      _G.C_AuctionHouse.GetOwnedAuctions = function()
        return { { auctionID = 7, itemKey = key(2589), quantity = 5, buyoutAmount = 900, unitPrice = 900,
          status = 0, timeLeftSeconds = 3600 } }
      end
      GC.Sell.OnOwnedAuctions(true)
      assert.equal(0, builds)
      assert.equal(1, #GC.SellState.ownedLots)
      GC.Sell.Show()
      assert.equal(1, builds)
      assert.equal(5, positionOf("commodity:2589").listedQty)
      -- A listed lot adds no count: the number is the items in the bags.
      assert.equal(3, GC.Sell.SellableCount())
    end)
  end)
end)
