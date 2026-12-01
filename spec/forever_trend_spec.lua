local helper = require("spec.spec_helper")

-- WoW: Forever's TREND: goldcap.gg's GCF1 T section, `itemId=pct`, how an item's AH value on this
-- market moved over the last 24 hours, a whole signed percent. It fills the DEALS TREND column and
-- nothing else: GetItemValue's `trend`, which the price-drop guard reads, stays retail's alone.
describe("WoW: Forever's TREND (GCF1 T)", function()
  local GC
  local TS = 1790000000
  local FOREVER = ("GCF1;s;90;R;Horde;%d;I:2589=68=75=74=79=7000=3=0,2592=255=269===2029=1=20"):format(TS)
  local HERE = { region = 90, realm = "R", faction = "Horde" }

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ImportString.lua", GC)
  end)

  describe("the parser", function()
    it("reads every token into an id-to-percent map, minus and zero included", function()
      local p = assert(GC.ImportString.ParseForever(FOREVER .. ";T:2589=-50,2592=0,4306=12"))
      assert.same({ [2589] = -50, [2592] = 0, [4306] = 12 }, p.trend)
      assert.equal(2, p.count)
    end)

    it("drops a bad token alone and keeps the rest of the payload", function()
      local p = assert(GC.ImportString.ParseForever(FOREVER
        .. ";T:2589=-5,x=3,7=,=9,8=1.5,9=+4,10=--1,11=1=2,12=7a,13=-,2592=40;P:2589=42"))
      assert.same({ [2589] = -5, [2592] = 40 }, p.trend)
      assert.same({ [2589] = 42 }, p.sellChance)
      assert.equal(2, p.count)
    end)

    it("has no table without the section, and an empty or bad one fails nothing", function()
      assert.is_nil(assert(GC.ImportString.ParseForever(FOREVER)).trend)
      assert.same({}, assert(GC.ImportString.ParseForever(FOREVER .. ";T:")).trend)
      assert.same({}, assert(GC.ImportString.ParseForever(FOREVER .. ";T:oops")).trend)
    end)
  end)

  describe("GC.Data", function()
    local function load(str)
      helper.loadModule("Core/Data.lua", GC)
      GC.db = { settings = {} }
      GC.Data.Init(GC.db)
      assert.is_truthy(GC.Data.AdoptForeverPayload(str, HERE))
    end

    before_each(function()
      _G.GetCVar = function(k) if k == "portal" then return "EU" end end
      _G.time = function() return TS end
    end)
    after_each(function() _G.GetCVar, _G.time = nil, os.time end)

    it("ForeverTrend answers the section's percent, 0 included, and nil for an item it leaves out", function()
      load(FOREVER .. ";T:2589=-50,2592=0")
      assert.equal(-50, GC.Data.ForeverTrend(2589))
      assert.equal(0, GC.Data.ForeverTrend(2592))
      assert.is_nil(GC.Data.ForeverTrend(4306))
    end)

    it("ForeverTrend is nil for a payload without T, and with no payload", function()
      load(FOREVER)
      assert.is_nil(GC.Data.ForeverTrend(2589))
      helper.loadModule("Core/Data.lua", GC)
      assert.is_nil(GC.Data.ForeverTrend(2589))
    end)

    -- The price-drop guard (Core/DealMath.lua's dumpTrendPct, and SniperDecision, SellPositions
    -- and Flips after it) reads GetItemValue's `trend`. T never reaches it: an item at -50 on
    -- Forever is valued as it was without T.
    it("leaves GetItemValue as it was without T, so the price-drop guard never sees it", function()
      load(FOREVER)
      local without = { GC.Data.GetItemValue(2589), GC.Data.GetItemValue(2592) }
      load(FOREVER .. ";T:2589=-50,2592=-50")
      assert.same(without, { GC.Data.GetItemValue(2589), GC.Data.GetItemValue(2592) })
      assert.is_nil(GC.Data.GetItemValue(2589).trend)
      assert.is_nil(GC.Data.ForeverValueFor(2589).trend)
    end)

    it("so a Forever deal at T -50 keeps its tier, where a -50 trend would have capped it", function()
      load(FOREVER .. ";T:2589=-50")
      helper.loadModule("Core/DealMath.lua", GC)
      local cfg = { hotDiscount = 0.40, hotProfit = 50, goodDiscount = 0.25, goodProfit = 10,
        watchDiscount = 0.10, suspectDiscount = 0.90, hotMinSold = 3, goodMinSold = 1, dumpTrendPct = 10 }
      local live = { itemID = 2589, isCommodity = true, unitPrice = 400, qty = 1 }
      -- A measurable value for the item, its trend whatever GetItemValue says.
      local value = { mv = 1000, trend = GC.Data.GetItemValue(2589).trend }
      assert.equal("HOT", GC.DealMath.Evaluate(live, value, cfg).tier)
      value.trend = GC.Data.ForeverTrend(2589)
      assert.equal("WATCH", GC.DealMath.Evaluate(live, value, cfg).tier) -- what leaking T would do
    end)
  end)
end)
