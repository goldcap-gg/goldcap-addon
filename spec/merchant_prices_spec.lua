local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")
local TS = require("spec.support.trade_skill")
local Merchant = require("spec.support.merchant")

-- Services/MerchantPrices.lua: every merchant the player opens is read, in both games, and the price
-- is what a BUY list weighs against the auction house.
describe("Reading a merchant's prices", function()
  local GC, restore, restoreMerchant

  local function load(forever)
    restore = TS.install({ recipes = {} })
    GC = helper.loadModule("Core/BuyVendor.lua")
    helper.loadModule("Core/VendorBuys.lua", GC)
    helper.loadModule("Core/VendorPrices.lua", GC)
    helper.loadModule("Data/VendorGoods.lua", GC)
    GC.db = {}
    -- Core/ForeverScan.lua loads in both games and has no root of its own on retail.
    GC.ForeverScan = { Root = function() return forever and GC.db or nil end }
    helper.loadModule("Services/MerchantPrices.lua", GC)
    restoreMerchant = Merchant.install({ { itemID = 2320, price = 50, stackCount = 5 } })
  end

  after_each(function()
    if restoreMerchant then restoreMerchant() end
    if restore then restore() end
    restore, restoreMerchant = nil, nil
  end)

  for name, forever in pairs({ retail = false, ["WoW: Forever"] = true }) do
    it("keeps them in GoldCapDB on " .. name, function()
      load(forever)
      assert.is_nil(GC.MerchantPrices.BuyUnit(2320))
      local ev = GC.MerchantPrices._events
      assert.is_true(W.state(ev).events.MERCHANT_SHOW)
      ev:GetScript("OnEvent")(ev, "MERCHANT_SHOW")
      TS.runTimers()
      assert.equal(10, GC.db.vendorPrices.items[2320].u)
      assert.equal(10, GC.MerchantPrices.BuyUnit(2320))
    end)
  end

  -- The vendor panel and the BUY tab were drawn before the price was read.
  it("has the vendor panel and the BUY tab read again when a price is news, and only then", function()
    load(false)
    local panel, tab = 0, 0
    GC.BuyVendorPanel = { OnListChanged = function() panel = panel + 1 end }
    GC.Buy = { RefreshIfShown = function() tab = tab + 1 end }
    GC.MerchantPrices.Read(100)
    assert.same({ 1, 1 }, { panel, tab })
    GC.MerchantPrices.Read(200)
    assert.same({ 1, 1 }, { panel, tab })
  end)

  it("knows an everyday good before any merchant was opened, and what the list carries", function()
    load(false)
    assert.equal(1000, GC.MerchantPrices.BuyUnit(242647)) -- Tavern Fixings
    assert.equal(77, GC.MerchantPrices.BuyUnit(9, 77))
    assert.is_nil(GC.MerchantPrices.BuyUnit(9))
  end)
end)
