local helper = require("spec.spec_helper")

-- Shift over a stack in the bags, the bank or the mailbox: GoldCap's price lines for the whole stack
-- (Discord, 2026-11-30, ClickUp 1an60dzzvr6). Without Shift the tooltip is the one it always was,
-- and reads nothing more from the client.
describe("Tooltip.ForStack", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  it("prices each price line for the whole stack and names the count, and leaves the facts alone", function()
    local lines = {
      { kind = "live", left = "Cheapest", copper = 60, detail = "340 listed · just now" },
      { kind = "money", label = "AH value", copper = 72 },
      { kind = "text", left = "Sold per day", right = "52" },
      { kind = "verdict", tone = "good", text = "Sell it on the AH" },
    }
    local whole = GC.Tooltip.ForStack(lines, 20)
    assert.same({ kind = "live", left = "Cheapest x20", copper = 1200, detail = "340 listed · just now" }, whole[1])
    assert.same({ kind = "money", label = "AH value x20", copper = 1440 }, whole[2])
    assert.equal(lines[3], whole[3])
    assert.equal(lines[4], whole[4])
    -- The one-unit lines are not changed under it.
    assert.equal(72, lines[2].copper)
    assert.equal("AH value", lines[2].label)
  end)

  it("hands the lines back as they are without a stack", function()
    local lines = { { kind = "money", label = "AH value", copper = 72 } }
    assert.equal(lines, GC.Tooltip.ForStack(lines, nil))
    assert.equal(lines, GC.Tooltip.ForStack(lines, 1))
    assert.is_nil(GC.Tooltip.ForStack(nil, 20))
  end)
end)

describe("Tooltip.StackCount", function()
  local GC, located, counted

  local function location(inBag)
    return { IsBagAndSlot = function() return inBag end }
  end

  before_each(function()
    located, counted = {}, 0
    _G.C_Item = {
      GetItemLocation = function(guid)
        located[#located + 1] = guid
        if guid == "Item-bag" then return location(true) end
        if guid == "Item-worn" then return location(false) end
        if guid == "Item-error" then error("no item") end
        return nil
      end,
      GetStackCount = function() counted = counted + 1; return 20 end,
    }
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  after_each(function() _G.C_Item, _G.GetInboxItem, _G.GetInboxHeaderInfo = nil, nil, nil end)

  it("reads the stack of an item in a bag or bank slot from its guid", function()
    assert.equal(20, GC.Tooltip.StackCount({ guid = "Item-bag" }))
    assert.same({ "Item-bag" }, located)
  end)

  it("has none for a piece worn, an item the client cannot place, a link without a guid, or a client error", function()
    assert.is_nil(GC.Tooltip.StackCount({ guid = "Item-worn" }))
    assert.is_nil(GC.Tooltip.StackCount({ guid = "Item-gone" }))
    assert.is_nil(GC.Tooltip.StackCount({ hyperlink = "|Hitem:2447|h[Peacebloom]|h" }))
    assert.is_nil(GC.Tooltip.StackCount({ guid = "Item-error" }))
    assert.is_nil(GC.Tooltip.StackCount(nil))
    assert.equal(0, counted)
  end)

  it("has none for a single item", function()
    _G.C_Item.GetStackCount = function() return 1 end
    assert.is_nil(GC.Tooltip.StackCount({ guid = "Item-bag" }))
  end)

  -- GetInboxItem(mail, attachment): name, itemID, texture, count, quality, canUse, isCurrency.
  -- GetInboxHeaderInfo(mail): its 14th answer is firstItemQuantity (MailFrame.lua, both games).
  it("reads an open mail's attachment from GetInboxItem, and an inbox row from its first item's quantity", function()
    local asked = {}
    _G.GetInboxItem = function(mail, attachment)
      asked[#asked + 1] = "item " .. mail .. "/" .. attachment
      return "Blessing Blossom", 210796, 1, 532, 2, true, false
    end
    _G.GetInboxHeaderInfo = function(mail)
      asked[#asked + 1] = "header " .. mail
      return nil, nil, "Auction House", "Auction won: Blessing Blossom (532)", 0, 0, 27, 1, true, false, false,
        false, false, 200, "|Hitem:210796|h[Blessing Blossom]|h"
    end
    assert.equal(532, GC.Tooltip.StackCount({ mail = 3, attachment = 2 }))
    assert.equal(200, GC.Tooltip.StackCount({ mail = 3 }))
    assert.same({ "item 3/2", "header 3" }, asked)
  end)

  it("has none for a single item in the mailbox, a mail that is gone, or a client error", function()
    _G.GetInboxItem = function(_, attachment)
      if attachment == 1 then return "Linen Cloth", 2589, 1, 1, 1, true, false end
      if attachment == 2 then error("no mail") end
      return nil
    end
    _G.GetInboxHeaderInfo = function() return nil end
    assert.is_nil(GC.Tooltip.StackCount({ mail = 1, attachment = 1 }))
    assert.is_nil(GC.Tooltip.StackCount({ mail = 1, attachment = 2 }))
    assert.is_nil(GC.Tooltip.StackCount({ mail = 1, attachment = 3 }))
    assert.is_nil(GC.Tooltip.StackCount({ mail = 9 }))
  end)
end)

describe("Tooltip.StackSource", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  -- A tooltip as TooltipDataHandler.lua keeps it (both games): the setter's getter name and its
  -- arguments, SafePack'd ({ ..., n = count }).
  local function drawnBy(getterName, ...)
    local info = { getterName = getterName, getterArgs = { n = select("#", ...), ... } }
    return { GetProcessingTooltipInfo = function() return info end }
  end

  it("finds a bag or bank slot by its guid, and a mailbox item by how the tooltip was drawn", function()
    assert.same({ guid = "Item-1" }, GC.Tooltip.StackSource(drawnBy("GetBagItem", 0, 1), { guid = "Item-1" }))
    assert.same({ mail = 4, attachment = 7 }, GC.Tooltip.StackSource(drawnBy("GetInboxItem", 4, 7), {}))
    assert.same({ mail = 4 }, GC.Tooltip.StackSource(drawnBy("GetInboxItem", 4), {}))
  end)

  it("finds nothing for a link, an auction house row, or a tooltip that keeps no getter", function()
    assert.is_nil(GC.Tooltip.StackSource(drawnBy("GetHyperlink", "item:2447"), {}))
    assert.is_nil(GC.Tooltip.StackSource(drawnBy("GetItemKey", 2447, 0, 0), {}))
    assert.is_nil(GC.Tooltip.StackSource({}, {}))
    assert.is_nil(GC.Tooltip.StackSource({ GetProcessingTooltipInfo = function() error("gone") end }, {}))
    assert.is_nil(GC.Tooltip.StackSource(nil, nil))
  end)
end)

describe("Tooltip on a bag or bank slot", function()
  local GC, postCall, rows, shift, owner, shown, showed, located, counted, stackOf
  local GUID = "Item-1-0-4000000ABCDEF"
  local VALUE

  -- The client's tooltip as far as GoldCap uses it: lines with a left and a right string, the
  -- widget methods GetLeftLine and GetRightLine (FrameAPITooltipDocumentation.lua, both games),
  -- and no way to draw it again from here: a call to anything else fails the case.
  local function fontString(text)
    local fs = { text = text }
    function fs.GetText(self) return self.text end
    function fs.SetText(self, t) self.text = t end
    return fs
  end

  local function texts()
    local out = {}
    for i, r in ipairs(rows) do out[i] = r[1].text .. (r[2].text ~= "" and (" = " .. r[2].text) or "") end
    return out
  end

  before_each(function()
    postCall, rows, shift, shown, showed, located, counted, stackOf = nil, {}, false, true, 0, 0, 0, 20
    owner = { name = "a bank slot" }
    VALUE = { mv = 1500, ts = time(), source = "import", sold = 52 }   -- fresh: no age line
    _G.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCall = fn end }
    _G.Enum = { TooltipDataType = { Item = 0 } }
    _G.IsShiftKeyDown = function() return shift end
    _G.GameTooltip = {
      GetOwner = function() return owner end,
      IsShown = function() return shown end,
      Show = function() showed = showed + 1 end,
      NumLines = function() return #rows end,
      GetLeftLine = function(_, i) return rows[i] and rows[i][1] end,
      GetRightLine = function(_, i) return rows[i] and rows[i][2] end,
      AddLine = function(_, text) rows[#rows + 1] = { fontString(text), fontString("") } end,
      AddDoubleLine = function(_, left, right) rows[#rows + 1] = { fontString(left), fontString(right) } end,
    }
    _G.C_Item = {
      GetItemInfoInstant = function() return 2447 end,
      GetItemLinkByGUID = function() return "|Hitem:2447|h[Peacebloom]|h" end,
      GetItemLocation = function(guid)
        located = located + 1
        return guid == GUID and { IsBagAndSlot = function() return true end } or nil
      end,
      GetStackCount = function() counted = counted + 1; return stackOf end,
    }
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    GC.db = { settings = { tooltip = true } }
    GC.Data = { GetItemValue = function() return VALUE end }
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  after_each(function()
    _G.TooltipDataProcessor, _G.Enum, _G.GameTooltip, _G.C_Item, _G.IsShiftKeyDown = nil, nil, nil, nil, nil
    _G.GetInboxItem = nil
  end)

  local function unitLines()
    return { "GoldCap value = " .. GC.Util.CoinText(1500), "Sold per day = 52" }
  end
  local function stackLines()
    return { "GoldCap value x20 = " .. GC.Util.CoinText(1500 * 20), "Sold per day = 52" }
  end

  it("draws the one-unit lines without Shift, as a tooltip without a guid does, and reads no stack", function()
    postCall(_G.GameTooltip, { guid = GUID, hyperlink = "|Hitem:2447|h[Peacebloom]|h" })
    local withGuid = texts()
    rows = {}
    postCall(_G.GameTooltip, { hyperlink = "|Hitem:2447|h[Peacebloom]|h" })
    assert.same(texts(), withGuid)
    assert.same(unitLines(), withGuid)
    assert.equal(0, located)
    assert.equal(0, counted)
  end)

  it("draws the whole stack's price with Shift held at the hover", function()
    shift = true
    postCall(_G.GameTooltip, { guid = GUID })
    assert.same(stackLines(), texts())
    assert.equal(1, counted)
  end)

  it("writes the price lines again in place when Shift is pressed and let go over a slot that does not redraw", function()
    postCall(_G.GameTooltip, { guid = GUID })
    local drawn = #rows
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(stackLines(), texts())
    assert.equal(drawn, #rows)                    -- the same lines, nothing added or drawn again
    assert.equal(1, showed)                       -- sized to the new words
    shift = false
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
    assert.equal(2, showed)
    -- The right Shift too; the stack is read once for the slot.
    shift = true
    GC.Tooltip.OnModifier("RSHIFT")
    assert.same(stackLines(), texts())
    assert.equal(1, counted)
  end)

  it("ignores every other key, and a key that did not change Shift", function()
    postCall(_G.GameTooltip, { guid = GUID })
    shift = true
    GC.Tooltip.OnModifier("LCTRL")
    assert.same(unitLines(), texts())
    GC.Tooltip.OnModifier("LSHIFT")
    GC.Tooltip.OnModifier("RSHIFT")               -- still held: nothing to change
    assert.same(stackLines(), texts())
    assert.equal(1, showed)
  end)

  it("writes nothing over a tooltip that has moved on", function()
    postCall(_G.GameTooltip, { guid = GUID })
    owner = { name = "something else" }
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
    -- Drawn again by the game: its lines are not the ones GoldCap wrote.
    owner = { name = "a bank slot" }
    rows, shift = {}, false
    postCall(_G.GameTooltip, { guid = GUID })
    rows[1][1].text = "Something the game drew"
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.equal("Something the game drew", rows[1][1].text)
    assert.equal(0, showed)
    -- Hidden.
    rows = {}
    shift = false
    postCall(_G.GameTooltip, { guid = GUID })
    shown = false
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
  end)

  it("changes nothing for a single item, and asks the client once", function()
    stackOf = 1
    postCall(_G.GameTooltip, { guid = GUID })
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    shift = false
    GC.Tooltip.OnModifier("LSHIFT")
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
    assert.equal(1, counted)
    assert.equal(0, showed)
  end)

  it("leaves a tooltip without a guid to the key", function()
    postCall(_G.GameTooltip, { hyperlink = "|Hitem:2447|h[Peacebloom]|h" })
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
    assert.equal(0, located)
  end)

  it("prices a stack in the mailbox, which the tooltip names only by how it was drawn", function()
    local info = { getterName = "GetInboxItem", getterArgs = { 2, 1, n = 2 } }
    _G.GameTooltip.GetProcessingTooltipInfo = function() return info end
    local asked = 0
    _G.GetInboxItem = function() asked = asked + 1; return "Peacebloom", 2447, 1, 20, 1, true, false end
    postCall(_G.GameTooltip, { hyperlink = "|Hitem:2447|h[Peacebloom]|h" })
    assert.same(unitLines(), texts())
    assert.equal(0, asked)                        -- nothing read without Shift
    shift = true
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(stackLines(), texts())
    shift = false
    GC.Tooltip.OnModifier("LSHIFT")
    assert.same(unitLines(), texts())
    -- Held at the hover: drawn for the stack at once.
    rows, shift = {}, true
    postCall(_G.GameTooltip, { hyperlink = "|Hitem:2447|h[Peacebloom]|h" })
    assert.same(stackLines(), texts())
    assert.equal(2, asked)
    assert.equal(0, located)
  end)
end)
