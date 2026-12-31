local helper = require("spec.spec_helper")

-- Core/VendorPrices.lua: merchant prices, as the player saw them at a merchant. Offers are GC.BuyVendor.Offers' answer for that merchant.
describe("Merchant prices", function()
  local GC, V

  before_each(function()
    GC = helper.loadModule("Core/BuyVendor.lua")
    helper.loadModule("Core/VendorPrices.lua", GC)
    V = GC.VendorPrices
  end)

  -- What one of an item costs for each merchant offer, whole copper, never under what is paid.
  local UNITS = {
    { name = "one for 10c", offer = { price = 10, stack = 1 }, unit = 10 },
    { name = "a stack of 5 for 10c, 2c each", offer = { price = 10, stack = 5 }, unit = 2 },
    { name = "a stack of 3 for 10c, rounded up", offer = { price = 10, stack = 3 }, unit = 4 },
    { name = "a stack of 20 for 1c, rounded up to 1c", offer = { price = 1, stack = 20 }, unit = 1 },
    { name = "a price of nothing is no price", offer = { price = 0, stack = 1 }, unit = nil },
    { name = "a stack of none is no price", offer = { price = 10, stack = 0 }, unit = nil },
    { name = "a price that is not a number is no price", offer = { price = "x", stack = 1 }, unit = nil },
  }
  for _, case in ipairs(UNITS) do
    it("keeps " .. case.name, function()
      local root = {}
      V.Record(root, { [2320] = case.offer }, 100)
      assert.equal(case.unit, V.UnitFor(root, 2320))
    end)
  end

  it("keeps what the merchant sells for gold, and nothing else", function()
    local root = {}
    local offers = GC.BuyVendor.Offers({
      { index = 1, itemID = 2320, price = 10, stackCount = 1, numAvailable = -1 },  -- Coarse Thread
      { index = 2, itemID = 159, price = 25, stackCount = 5, numAvailable = -1 },   -- water, by five
      { index = 3, itemID = 3371, price = 20, stackCount = 1, numAvailable = 0 },   -- sold out: not an offer
      { index = 4, itemID = 2324, price = 25, stackCount = 1, hasExtendedCost = true }, -- not for gold
      { index = 5, itemID = 6261, price = 1000, stackCount = 1, numAvailable = 3 }, -- three left
    })
    assert.equal(3, V.Record(root, offers, 100))
    assert.same({ v = 1, items = { [2320] = { u = 10, at = 100 }, [159] = { u = 5, at = 100 },
      [6261] = { u = 1000, at = 100, l = true } } }, root.vendorPrices)
  end)

  it("never lets a counted few replace the price of a merchant who always has it", function()
    local root = {}
    V.Record(root, { [2320] = { price = 10, stack = 1 } }, 100)
    assert.equal(0, V.Record(root, { [2320] = { price = 7, stack = 1, available = 2 } }, 200))
    assert.equal(10, V.UnitFor(root, 2320))
    V.Record(root, { [6261] = { price = 1000, stack = 1, available = 2 } }, 200)
    V.Record(root, { [6261] = { price = 900, stack = 1 } }, 300)
    assert.same({ u = 900, at = 300 }, root.vendorPrices.items[6261])
  end)

  it("says how many prices are news", function()
    local root = {}
    local function news(offers, now) return (select(2, V.Record(root, offers, now))) end
    assert.equal(1, news({ [2320] = { price = 10, stack = 1 } }, 100))
    assert.equal(0, news({ [2320] = { price = 10, stack = 1 } }, 200))
    assert.equal(1, news({ [2320] = { price = 9, stack = 1 } }, 300))
    assert.equal(0, news({ [2320] = { price = 7, stack = 1, available = 2 } }, 400))
  end)

  -- The old store never said that a merchant held a counted few.
  it("lets any new visit say how much of a price taken over there is", function()
    local root = { foreverVendor = { v = 1, items = { [6261] = { u = 1000, at = 1 }, [2320] = { u = 10, at = 1 } } } }
    assert.equal(1000, V.BuyUnit(root, 6261))
    V.Record(root, { [6261] = { price = 1000, stack = 1, available = 2 } }, 200)
    assert.is_nil(V.BuyUnit(root, 6261))
    V.Record(root, { [2320] = { price = 10, stack = 1 } }, 200)
    V.Record(root, { [2320] = { price = 7, stack = 1, available = 2 } }, 300)
    assert.equal(10, V.BuyUnit(root, 2320))
  end)

  it("takes over the prices WoW: Forever kept before both games had them", function()
    local old = { v = 1, items = { [2320] = { u = 10, at = 1 } } }
    local root = { foreverVendor = old }
    assert.equal(10, V.UnitFor(root, 2320))
    assert.equal(old, root.vendorPrices)
    assert.is_nil(root.foreverVendor)
  end)

  -- What a BUY list weighs against the auction house.
  local ASKED = {
    { name = "what the player was asked", kept = { u = 9, at = 1 }, listed = 12, goods = 10, unit = 9 },
    { name = "what the list carries", listed = 12, goods = 10, unit = 12 },
    { name = "the checked list", goods = 10, unit = 10 },
    { name = "the checked list past a counted few", kept = { u = 9, at = 1, l = true }, goods = 10, unit = 10 },
    { name = "nothing for a counted few alone", kept = { u = 9, at = 1, l = true }, unit = nil },
    { name = "nothing for an item no vendor is known to sell", unit = nil },
  }
  for _, case in ipairs(ASKED) do
    it("answers a BUY list with " .. case.name, function()
      GC.VendorGoods = { units = { [2320] = case.goods } }
      local root = { vendorPrices = { v = 1, items = { [2320] = case.kept } } }
      assert.equal(case.unit, V.BuyUnit(root, 2320, case.listed))
    end)
  end

  for name, path in pairs({ retail = "Data/VendorGoods.lua", ["WoW: Forever"] = "Data/ForeverVendorGoods.lua" }) do
    it("has a whole price for each of its checked goods on " .. name, function()
      helper.loadModule(path, GC)
      local n = 0
      for id, unit in pairs(GC.VendorGoods.units) do
        n = n + 1
        assert.equal(unit, V.BuyUnit({}, id), id)
      end
      assert.is_true(n > 10)
    end)
  end

  it("takes the newest visit's price: reputation can change what a merchant asks", function()
    local root = {}
    V.Record(root, { [2320] = { price = 10, stack = 1 } }, 100)
    V.Record(root, { [2320] = { price = 9, stack = 1 } }, 200)
    assert.equal(9, V.UnitFor(root, 2320))
    assert.equal(200, root.vendorPrices.items[2320].at)
  end)

  it("keeps a price a later merchant does not sell", function()
    local root = {}
    V.Record(root, { [2320] = { price = 10, stack = 1 } }, 100)
    V.Record(root, { [3371] = { price = 20, stack = 1 } }, 200)
    assert.equal(10, V.UnitFor(root, 2320))
    assert.equal(20, V.UnitFor(root, 3371))
  end)

  it("makes no store until a merchant sells something for gold", function()
    local root = {}
    assert.equal(0, V.Record(root, { [159] = { price = 0, stack = 1 } }, 100))
    assert.is_nil(root.vendorPrices)
    assert.is_nil(V.UnitFor(root, 159))
  end)

  -- A store a newer GoldCap wrote, or one of another shape, is neither read nor written.
  local FOREIGN = {
    { name = "a newer version", store = { v = 2, items = { [2320] = { u = 10, at = 1 } } } },
    { name = "no items table", store = { v = 1 } },
    { name = "not a table", store = "x" },
  }
  for _, case in ipairs(FOREIGN) do
    it("leaves " .. case.name .. " alone", function()
      local root = { vendorPrices = case.store }
      assert.equal(0, V.Record(root, { [2320] = { price = 7, stack = 1 } }, 100))
      assert.is_nil(V.UnitFor(root, 2320))
      assert.equal(case.store, root.vendorPrices)
    end)
  end

  -- A kept price that is not whole copper above zero (a hand-edited save) is no price.
  for _, u in ipairs({ 0, -5, 2.5, "10" }) do
    it("reads no price from a kept " .. tostring(u), function()
      local root = { vendorPrices = { v = 1, items = { [2320] = { u = u, at = 1 } } } }
      assert.is_nil(V.UnitFor(root, 2320))
    end)
  end

  it("answers nothing without a save, an id or offers", function()
    assert.is_nil(V.UnitFor(nil, 2320))
    assert.is_nil(V.UnitFor({}, nil))
    assert.equal(0, V.Record(nil, { [2320] = { price = 10, stack = 1 } }, 100))
    assert.equal(0, V.Record({}, nil, 100))
    assert.equal(0, V.Record({}, {}, nil))
  end)
end)
