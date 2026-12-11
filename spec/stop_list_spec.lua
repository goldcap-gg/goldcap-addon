local helper = require("spec.spec_helper")

-- Core/StopList.lua: the items goldcap.gg says this character's market keeps losing on, read from
-- GoldCap_AppData.stopList at load. Only the market of the character at the keyboard counts, and an
-- item the player showed again stays shown while its entry keeps the same listing time.
describe("stop list (GoldCap_AppData.stopList)", function()
  local GC, forever, charKey, faction

  local function load(markets, v)
    GC.StopList.Adopt({ stopList = { v = v or 1, at = 1700000000, markets = markets } })
  end

  before_each(function()
    forever, charKey, faction = true, "Aria Vale-6928", "Horde"
    GC = helper.loadModule("Core/Util.lua")
    GC.Game = {
      Passport = function() return {} end,
      IsForever = function() return forever end,
      CharacterKey = function() return charKey end,
    }
    _G.UnitFactionGroup = function() return faction end
    GC.db = { settings = { sniper = {} } }
    helper.loadModule("Core/StopList.lua", GC)
  end)

  after_each(function() _G.UnitFactionGroup = nil end)

  it("keys the market by what follows the last hyphen of the character key, and the faction", function()
    assert.equal("6928|Horde", GC.StopList.MarketKey())
  end)

  it("takes the character's own market and no other", function()
    load({
      ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } },
      ["6928|Alliance"] = { { i = 20, r = "stuck", g = 0, n = 2, t = 100 } },
      ["7001|Horde"] = { { i = 30, r = "stuck", g = 0, n = 2, t = 100 } },
    })
    assert.is_not_nil(GC.StopList.Hiding(10))
    assert.is_nil(GC.StopList.Hiding(20))
    assert.is_nil(GC.StopList.Hiding(30))
  end)

  it("reads another market for a character of the other faction", function()
    faction = "Alliance"
    load({
      ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } },
      ["6928|Alliance"] = { { i = 20, r = "stuck", g = 0, n = 2, t = 100 } },
    })
    assert.is_nil(GC.StopList.Hiding(10))
    assert.is_not_nil(GC.StopList.Hiding(20))
  end)

  it("refuses any version but 1", function()
    load({ ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } } }, 2)
    assert.same({}, GC.StopList.markets)
    assert.is_nil(GC.StopList.Hiding(10))
    GC.StopList.Adopt({ stopList = { markets = {} } })
    assert.same({}, GC.StopList.markets)
  end)

  it("drops a malformed entry alone", function()
    load({ ["6928|Horde"] = {
      { i = 10, r = "losing", g = 4500, n = 3, t = 100 },
      { i = 11, r = "cheap", g = 1, n = 1, t = 100 },
      { i = 12, r = "stuck", g = 0, n = 0, t = 100 },
      { i = "13", r = "stuck", g = 0, n = 1, t = 100 },
      { i = 14, r = "losing", g = 1.5, n = 1, t = 100 },
      { i = 15, r = "stuck", g = 0, n = 1 },
      "junk",
      { i = 16, r = "stuck", g = 0, n = 4, t = 200 },
    } })
    local list = GC.StopList.ForCurrent()
    local ids = {}
    for id in pairs(list) do ids[#ids + 1] = id end
    table.sort(ids)
    assert.same({ 10, 16 }, ids)
  end)

  it("has nothing without the key, and nothing off WoW: Forever", function()
    GC.StopList.Adopt({})
    assert.is_nil(GC.StopList.ForCurrent())
    GC.StopList.Adopt(nil)
    assert.is_nil(GC.StopList.ForCurrent())
    forever = false
    load({ ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } } })
    assert.is_nil(GC.StopList.Hiding(10))
  end)

  it("waits for the character and its faction, then keeps the market", function()
    load({ ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } } })
    charKey, faction = nil, "Neutral"
    assert.is_nil(GC.StopList.Hiding(10))
    charKey, faction = "Aria Vale-6928", "Horde"
    assert.is_not_nil(GC.StopList.Hiding(10))
    charKey = nil
    assert.is_not_nil(GC.StopList.Hiding(10))
  end)

  it("shows an item again while its entry keeps the same listing time", function()
    load({ ["6928|Horde"] = { { i = 10, r = "losing", g = 4500, n = 3, t = 100 } } })
    GC.StopList.Show(10)
    assert.same({ [10] = 100 }, GC.db.settings.sniper.stopListShown)
    assert.is_nil(GC.StopList.Hiding(10))
    load({ ["6928|Horde"] = { { i = 10, r = "losing", g = 9000, n = 5, t = 300 } } })
    assert.is_not_nil(GC.StopList.Hiding(10))
  end)

  it("says why, for a losing item and for a stuck one", function()
    load({ ["6928|Horde"] = {
      { i = 10, r = "losing", g = 4500, n = 3, t = 100 },
      { i = 20, r = "stuck", g = 0, n = 2, t = 100 },
    } })
    assert.equal("goldcap.gg: you lost " .. GC.Util.Money(4500) .. " on 3 lots of this item", GC.StopList.Reason(10))
    assert.equal("2 lots unsold for 14 days", GC.StopList.Reason(20))
    assert.is_nil(GC.StopList.Reason(30))
    GC.StopList.Show(20)
    assert.is_nil(GC.StopList.Reason(20))
  end)

  -- A trap (`r` "trap") names a price, not the item: lots bought at `p` a unit and up came back for
  -- `n` GoldCap players, and at `g` they mostly sold. It hides a row only from `p` up.
  describe("a trap", function()
    local TRAP = { i = 10, r = "trap", p = 1500, g = 1100, n = 4, t = 100 }

    it("hides the item bought at its price and up, never below it or with no price", function()
      load({ ["6928|Horde"] = { TRAP } })
      assert.is_nil(GC.StopList.Hiding(10, 1499))
      assert.is_not_nil(GC.StopList.Hiding(10, 1500))
      assert.is_not_nil(GC.StopList.Hiding(10, 9000))
      assert.is_nil(GC.StopList.Hiding(10))
    end)

    it("says how many players' lots came back from which price, and where they sell", function()
      load({ ["6928|Horde"] = { TRAP } })
      assert.equal("4 GoldCap players' lots at " .. GC.Util.Money(1500) .. " or more came back; at "
        .. GC.Util.Money(1100) .. " they sell", GC.StopList.Reason(10, 1500))
      assert.is_nil(GC.StopList.Reason(10, 1000))
    end)

    it("is shown again at its listing time, from a price it hides at", function()
      load({ ["6928|Horde"] = { TRAP } })
      GC.StopList.Show(10, 1000)
      assert.is_nil(GC.db.settings.sniper.stopListShown)
      GC.StopList.Show(10, 2000)
      assert.same({ [10] = 100 }, GC.db.settings.sniper.stopListShown)
      assert.is_nil(GC.StopList.Hiding(10, 2000))
    end)

    it("needs its price, and gives way to an entry that hides at any price", function()
      load({ ["6928|Horde"] = {
        { i = 10, r = "trap", g = 1100, n = 4, t = 100 },
        { i = 11, r = "trap", p = 0, g = 1100, n = 4, t = 100 },
        TRAP,
        { i = 10, r = "stuck", g = 0, n = 2, t = 100 },
        { i = 20, r = "losing", g = 300, n = 3, t = 100, p = 5000 },
        { i = 20, r = "trap", p = 1500, g = 1100, n = 4, t = 100 },
      } })
      assert.is_nil(GC.StopList.ForCurrent()[11])
      assert.equal("stuck", GC.StopList.Hiding(10, 1).reason)
      assert.equal("losing", GC.StopList.Hiding(20, 1).reason)
    end)
  end)
end)
