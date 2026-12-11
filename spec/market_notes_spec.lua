local helper = require("spec.spec_helper")

-- Core/MarketNotes.lua: what goldcap.gg learned of the character's market from every GoldCap
-- player's deals, read from GoldCap_AppData.marketNotes at load: how many players have an item up
-- (3 and more), whether it sells out fast, and how long it takes to sell at a price.
describe("market notes (GoldCap_AppData.marketNotes)", function()
  local GC, forever

  local function load(markets, v)
    GC.MarketNotes.Adopt({ marketNotes = { v = v or 1, at = 1700000000, markets = markets } })
  end

  before_each(function()
    forever = true
    GC = helper.loadModule("Core/Util.lua")
    GC.Game = {
      Passport = function() return {} end,
      IsForever = function() return forever end,
      CharacterKey = function() return "Aria Vale-6928" end,
    }
    _G.UnitFactionGroup = function() return "Horde" end
    helper.loadModule("Core/StopList.lua", GC)
    helper.loadModule("Core/MarketNotes.lua", GC)
  end)

  after_each(function() _G.UnitFactionGroup = nil end)

  it("says how many GoldCap players sell the item here, from 3", function()
    load({ ["6928|Horde"] = { [10] = { crowd = 6 }, [11] = { crowd = 3 }, [12] = { crowd = 2 } } })
    assert.equal("6 GoldCap players are already selling this here", GC.MarketNotes.RowText(10))
    assert.equal("3 GoldCap players are already selling this here", GC.MarketNotes.RowText(11))
    assert.is_nil(GC.MarketNotes.RowText(12))
    assert.is_nil(GC.MarketNotes.For(12))
  end)

  it("says that the item sells out fast, after the players selling it", function()
    load({ ["6928|Horde"] = { [10] = { hot = true }, [11] = { crowd = 4, hot = true }, [12] = { hot = "yes" } } })
    assert.equal("sells out fast", GC.MarketNotes.RowText(10))
    assert.equal("4 GoldCap players are already selling this here · sells out fast", GC.MarketNotes.RowText(11))
    assert.is_nil(GC.MarketNotes.RowText(12))
  end)

  it("says the time to sell of a single band at any price", function()
    load({ ["6928|Horde"] = { [10] = { pace = { { 1500, 6 } } } } })
    assert.equal("about 6 h to sell at this price", GC.MarketNotes.PaceText(10, 1500))
    assert.equal("about 6 h to sell at this price", GC.MarketNotes.PaceText(10, 99999))
    assert.equal("about 6 h to sell at this price", GC.MarketNotes.PaceText(10, 1))
    assert.is_nil(GC.MarketNotes.RowText(10))
  end)

  it("takes the band nearest the price among several, the cheaper of two as near", function()
    load({ ["6928|Horde"] = { [10] = { pace = { { 2000, 48 }, { 1000, 2.4 }, { 1500, 30 } } } } })
    assert.equal("about 2 h to sell at this price", GC.MarketNotes.PaceText(10, 900))
    assert.equal("about 2 h to sell at this price", GC.MarketNotes.PaceText(10, 1250))
    assert.equal("about 30 h to sell at this price", GC.MarketNotes.PaceText(10, 1400))
    assert.equal("about 2 days to sell at this price", GC.MarketNotes.PaceText(10, 1800))
    assert.is_nil(GC.MarketNotes.PaceText(10, nil))
  end)

  it("says hours under two days, and days from there", function()
    assert.equal("1 h", GC.MarketNotes.HoursText(0.2))
    assert.equal("47 h", GC.MarketNotes.HoursText(47.4))
    assert.equal("2 days", GC.MarketNotes.HoursText(47.6))
    assert.equal("2 days", GC.MarketNotes.HoursText(48))
    assert.equal("4 days", GC.MarketNotes.HoursText(100))
  end)

  it("drops a malformed band alone, and a note with nothing left", function()
    load({ ["6928|Horde"] = {
      [10] = { pace = { { 1500, 6 }, { "1800", 48 }, { 1800 }, { 1900, 0 }, { -1, 5 }, "junk" } },
      [11] = { pace = { { 0, 6 } }, crowd = 1, hot = false },
      ["12"] = { crowd = 5 },
    } })
    assert.equal(1, #GC.MarketNotes.For(10).pace)
    assert.is_nil(GC.MarketNotes.For(11))
    assert.is_nil(GC.MarketNotes.For(12))
  end)

  it("says nothing without notes, for another market, off WoW: Forever, or at any version but 1", function()
    GC.MarketNotes.Adopt({})
    assert.is_nil(GC.MarketNotes.RowText(10))
    assert.is_nil(GC.MarketNotes.PaceText(10, 1500))
    GC.MarketNotes.Adopt(nil)
    assert.is_nil(GC.MarketNotes.For(10))
    load({ ["6928|Alliance"] = { [10] = { crowd = 6, hot = true, pace = { { 1500, 6 } } } } })
    assert.is_nil(GC.MarketNotes.RowText(10))
    assert.is_nil(GC.MarketNotes.PaceText(10, 1500))
    load({ ["6928|Horde"] = { [10] = { crowd = 6 } } }, 2)
    assert.same({}, GC.MarketNotes.markets)
    forever = false
    GC.StopList.Adopt({})
    load({ ["6928|Horde"] = { [10] = { crowd = 6 } } })
    assert.is_nil(GC.MarketNotes.RowText(10))
  end)
end)
