local helper = require("spec.spec_helper")

-- Services/PublicAPI.lua: what other addons read GoldCap's prices through. Its answers are a
-- promise to another author's code, so these cases pin them, and the first numbers they check are
-- the tooltip's own: an addon showing "GoldCap" beside a price must never show a second figure.
describe("GoldCap public API", function()
  local NOW = 100000
  local GC, values, live

  -- An own WoW: Forever scan of a non-gear item: AH value 72c, cheapest lot 60c.
  local SCAN = { mv = 72, min = 60, ts = 99000, source = "scan", kind = "own_scan" }
  -- A retail commodity from the region payload.
  local COMMODITY = { mv = 123400, sold = 52, ts = 98000, source = "region", kind = "region_commodity" }
  -- WoW: Forever gear: its value is already the cheapest version's.
  local GEAR = { mv = 5000, min = 4000, ts = 99000, source = "scan", kind = "own_scan", gear = true }
  -- An imported realm item with no region reference: its realm median, which the tooltip labels
  -- unverified and nothing in GoldCap trades on.
  local MEDIAN = { mv = 2700000, ts = 99000, source = "import", kind = "realm_item" }

  local function load(existing)
    _G.GoldCap = existing
    helper.loadModule("Services/PublicAPI.lua", GC)
    return _G.GoldCap
  end

  before_each(function()
    values, live = {}, {}
    GC = helper.loadModule("Core/Trigger.lua")
    helper.loadModule("UI/Tooltip.lua", GC)
    GC.Data = { GetItemValue = function(itemID) return values[itemID] end }
    GC.Sniper = { LiveFloor = function(itemID) return live[itemID] end }
    GC.db = { settings = { tooltip = true } }
    _G.time = function() return NOW end
    _G.C_Item = { GetItemInfoInstant = function(link)
      local id = link:match("|Hitem:(%d+)")
      return id and tonumber(id) or nil
    end }
  end)

  after_each(function()
    _G.GoldCap, _G.time, _G.C_Item = nil, nil, nil
  end)

  it("is the global GoldCap, and keeps a table another addon made first", function()
    local api = load(nil)
    assert.is_function(api.GetValue)
    assert.is_function(api.IsTooltipShown)
    local early = {}
    assert.equal(early, load(early))
    assert.is_function(early.GetValue)
  end)

  it("gives a WoW: Forever scan's AH value and cheapest lot, the two figures the tooltip prints", function()
    values[17] = SCAN
    local value, cheapest, seenAt = load(nil).GetValue(17)
    assert.equal(72, value)
    assert.equal(60, cheapest)
    assert.equal(99000, seenAt)
    local lines = GC.Tooltip.BuildLines(SCAN, NOW)
    assert.equal(cheapest, lines[1].copper) -- "Cheapest"
    assert.equal(value, lines[2].copper) -- "AH value"
  end)

  it("gives the lot the auction house showed this session as the cheapest, as the tooltip does", function()
    values[17] = SCAN
    live[17] = { floor = 58, qty = 3, age = 120 }
    local value, cheapest, seenAt = load(nil).GetValue(17)
    assert.equal(72, value)
    assert.equal(58, cheapest)
    assert.equal(99000, seenAt) -- the value's
    assert.equal(58, GC.Tooltip.BuildLines(SCAN, NOW, { live = live[17] })[1].copper)
  end)

  it("gives a retail commodity's GoldCap value, with no cheapest lot until the auction house shows one", function()
    values[17] = COMMODITY
    local value, cheapest, seenAt = load(nil).GetValue(17)
    assert.equal(123400, value)
    assert.is_nil(cheapest)
    assert.equal(98000, seenAt)
  end)

  it("gives gear its cheapest version's price as the value and no separate cheapest lot", function()
    values[17] = GEAR
    local value, cheapest = load(nil).GetValue(17)
    assert.equal(5000, value)
    assert.is_nil(cheapest)
  end)

  -- Retail realm items: the figure the tooltip leads with, whichever table answered.
  it("gives a retail realm item the figure its tooltip leads with", function()
    local cases = {
      { { mv = 640000, listings = 9, ts = 99000, source = "bundled", kind = "realm_item" }, 640000 },
      { { mv = 510000, listings = 4, ts = 99000, source = "region", kind = "realm_item" }, 510000 },
      -- An imported realm item with a region reference: the lower of the two, as the tooltip's
      -- "GoldCap region price".
      { { mv = 2700000, ref = 450000, refIlvl = 623, ts = 99000, source = "import", kind = "realm_item" }, 450000 },
    }
    for _, case in ipairs(cases) do
      values[17] = case[1]
      local value = load(nil).GetValue(17)
      assert.equal(case[2], value)
      assert.equal(value, GC.Tooltip.BuildLines(case[1], NOW)[1].copper)
    end
  end)

  it("never gives the realm median the tooltip marks unverified", function()
    values[17] = MEDIAN
    assert.is_nil(load(nil).GetValue(17))
    live[17] = { floor = 900000, qty = 1, age = 60 }
    local value, cheapest, seenAt = GoldCap.GetValue(17)
    assert.is_nil(value)
    assert.equal(900000, cheapest)
    assert.equal(NOW - 60, seenAt) -- the lot's, the only figure there is
  end)

  it("gives nothing for an item GoldCap has no price for", function()
    local value, cheapest, seenAt = load(nil).GetValue(17)
    assert.is_nil(value)
    assert.is_nil(cheapest)
    assert.is_nil(seenAt)
  end)

  it("takes an item link as well as an ID", function()
    values[17] = SCAN
    assert.equal(72, (load(nil).GetValue("|cffffffff|Hitem:17::::::::80:::::|h[Martin Fury]|h|r")))
    assert.is_nil(GoldCap.GetValue("not a link"))
    assert.is_nil(GoldCap.GetValue(nil))
  end)

  it("gives nothing before GoldCap has loaded its data", function()
    values[17] = SCAN
    GC.db = nil
    assert.is_nil(load(nil).GetValue(17))
    assert.is_false(GoldCap.IsTooltipShown())
  end)

  it("says whether the player has GoldCap's tooltip on", function()
    local api = load(nil)
    assert.is_true(api.IsTooltipShown())
    GC.db.settings.tooltip = false
    assert.is_false(api.IsTooltipShown())
  end)
end)
