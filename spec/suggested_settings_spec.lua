local helper = require("spec.spec_helper")

-- Core/SuggestedSettings.lua: the DEALS settings goldcap.gg suggests for this character's market,
-- read from GoldCap_AppData.suggestedSettings at load. Only the five settings the card knows, and
-- only the reasons it can word, are kept.
describe("suggested settings (GoldCap_AppData.suggestedSettings)", function()
  local GC

  local function load(markets, v)
    GC.SuggestedSettings.Adopt({ suggestedSettings = { v = v or 1, at = 1700000000, markets = markets } })
  end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    GC.Game = { Passport = function() return {} end, IsForever = function() return true end,
      CharacterKey = function() return "Aria Vale-6928" end }
    _G.UnitFactionGroup = function() return "Alliance" end
    helper.loadModule("Core/StopList.lua", GC)
    helper.loadModule("Core/SuggestedSettings.lua", GC)
  end)

  after_each(function() _G.UnitFactionGroup = nil end)

  it("answers the character's own market", function()
    load({
      ["6928|Alliance"] = { settings = { maxQuantity = 40 }, why = { maxQuantity = "quantity_cap" } },
      ["6928|Horde"] = { settings = { maxQuantity = 90 }, why = {} },
    })
    assert.same({ settings = { maxQuantity = 40 }, why = { maxQuantity = "quantity_cap" } },
      GC.SuggestedSettings.ForCurrent())
  end)

  it("keeps the five settings it knows and the reasons it can word, and nothing else", function()
    load({ ["6928|Alliance"] = {
      settings = { foreverCommodityMinimumProfitCopper = 500, foreverMinimumProfitCopper = 4500,
        maxCapitalShare = 0.08, maxQuantity = 40, postDuration = 3, minimumRoi = 0.5, maxQuantityX = 1,
        lowestQuality = "x" },
      why = { postDuration = "duration_24h", maxQuantity = "made_up", minimumRoi = "wallet_band" },
    } })
    local s = GC.SuggestedSettings.ForCurrent()
    assert.same({ foreverCommodityMinimumProfitCopper = 500, foreverMinimumProfitCopper = 4500,
      maxCapitalShare = 0.08, maxQuantity = 40, postDuration = 3 }, s.settings)
    assert.same({ postDuration = "duration_24h" }, s.why)
  end)

  it("drops a market with nothing it can use, and keeps the others", function()
    load({
      ["6928|Alliance"] = { settings = { maxQuantity = "lots", postDuration = 0 / 0 } },
      ["7001|Alliance"] = { settings = { maxQuantity = 40 } },
      ["7002|Alliance"] = "junk",
    })
    assert.is_nil(GC.SuggestedSettings.ForCurrent())
    assert.is_not_nil(GC.SuggestedSettings.markets["7001|Alliance"])
    assert.is_nil(GC.SuggestedSettings.markets["7002|Alliance"])
  end)

  it("refuses any version but 1, and has nothing without the key", function()
    load({ ["6928|Alliance"] = { settings = { maxQuantity = 40 } } }, 2)
    assert.is_nil(GC.SuggestedSettings.ForCurrent())
    GC.SuggestedSettings.Adopt({})
    assert.is_nil(GC.SuggestedSettings.ForCurrent())
  end)
end)
