local helper = require("spec.spec_helper")

-- Core/BuyRun.lua: a line whose vendor price is known is bought wherever it is cheaper. Nothing is
-- marked by hand: at a vendor while the auction house asks more or has none, on the auction house
-- while it asks the vendor's price or less, and never above it there.
describe("BuyRun: a vendor or the auction house", function()
  local GC, known, usual, caps, held, pct, unread, asked

  before_each(function()
    GC = helper.loadModule("Core/BuyRun.lua", {})
    known, usual, caps, held, pct, unread, asked = {}, {}, {}, nil, 130, nil, nil
  end)

  local function newRun(line, runFields)
    local data = { code = "abcd2345", name = "Mine", updatedAt = 1, lines = { line } }
    for k, v in pairs(runFields or {}) do data[k] = v end
    local run = GC.BuyRun.New(data, {
      now = function() return 1000 end,
      haveOf = function() return 0 end,
      usualUnit = function(id) return usual[id] end,
      capPct = function() return pct end,
      lineCaps = function() return caps end,
      vendorUnit = function(id, listed) return known[id] or listed end,
      held = function(entry)
        asked = { entry.itemID, entry.buy }
        return held == entry.id
      end,
      unread = function(entry) return unread == entry.id end,
    })
    run:Refresh()
    return run
  end

  local function only(run) return run:Lines()[1] end

  -- Coarse Thread, 10c at a vendor. `seen` is what the last look at the auction house found:
  -- a price, false for none up, nil for no look yet.
  local CASES = {
    { name = "no auction house price at all", vendor = true },
    { name = "the market asks more", usual = 25, vendor = true },
    { name = "the market asks less", usual = 6, vendor = false, cap = 7 },
    { name = "the market asks the same", usual = 10, vendor = false, cap = 10 },
    { name = "a look found it dearer than the market says", usual = 6, seen = 11, vendor = true },
    { name = "a look found it cheaper than the market says", usual = 25, seen = 9, vendor = false, cap = 10 },
    { name = "a look found none up", usual = 6, seen = false, vendor = true },
    -- Over the player's percent of the market and still under the vendor: the vendor is no answer,
    -- and the cap stays the player's.
    { name = "over the percent cap, under the vendor", usual = 4, seen = 8, vendor = false, cap = 5 },
    { name = "the player's cap is the vendor's price, the market dearer", usual = 25, own = 10, vendor = true },
    { name = "the player's cap is over the market", usual = 25, own = 30, vendor = false, cap = 30 },
    { name = "the player's cap is over the vendor, the market over both", usual = 40, own = 30, vendor = true },
    { name = "the player's cap is under the vendor", usual = 25, own = 5, vendor = false, cap = 5 },
  }
  for _, c in ipairs(CASES) do
    it(c.name .. (c.vendor and ": at a vendor" or ": to buy"), function()
      known[2320], usual[2320], caps[2320] = 10, c.usual, c.own
      local run = newRun({ i = 2320, q = 20 })
      if c.seen ~= nil then
        run:SeeAuction(2320, c.seen)
        run:Refresh()
      end
      assert.equal(c.vendor, only(run).vendor)
      assert.equal(10, only(run).vendorUnit)
      if not c.vendor then assert.equal(c.cap, only(run).cap) end
      assert.equal(c.vendor and 1 or 0, run:Totals().atVendor)
    end)
  end

  it("buys on the auction house only up to the vendor's price", function()
    known[2320], usual[2320] = 10, 9
    local run = newRun({ i = 2320, q = 20 })
    local qty, total, capped = run:PurchaseQuantity(2320, { { unit = 8, qty = 5 }, { unit = 11, qty = 50 } })
    assert.same({ 5, 40, true }, { qty, total, capped })
  end)

  it("sends the rest to the vendor once the cheap ones are gone, and brings it back", function()
    known[2320], usual[2320] = 10, 9
    local run = newRun({ i = 2320, q = 20 })
    run:RecordPurchase(2320, 5, 40, 1000)
    run:SeeAuction(2320, 11)
    run:Refresh()
    assert.is_true(only(run).vendor)
    assert.equal(15, only(run).buy)
    assert.equal(150, run:Totals().left)
    run:SetFloor(2320, 7, 1001) -- the next sweep of the list
    run:Refresh()
    assert.is_false(only(run).vendor)
  end)

  -- A sweep's price can be the player's own lot, which the line's own book leaves out.
  it("does not go back and forth over a sweep's price the book did not bear out", function()
    known[2320], usual[2320] = 10, 9
    local run = newRun({ i = 2320, q = 20 })
    run:SetFloor(2320, 8, 1000)
    run:SeeAuction(2320, false)
    run:SetFloor(2320, 8, 1020)
    run:Refresh()
    assert.is_true(only(run).vendor)
    run:SetFloor(2320, 7, 1040)
    run:Refresh()
    assert.is_false(only(run).vendor)
  end)

  -- The cheap lot went, the item was off the auction house for a while, and somebody listed it at the
  -- very price the last sweep had said.
  it("comes back at the price it left at, once a sweep has found none up", function()
    known[2320], usual[2320] = 10, 9
    local run = newRun({ i = 2320, q = 20 })
    run:SetFloor(2320, 8, 1000)
    run:SeeAuction(2320, false)
    run:SetFloor(2320, 8, 1001)
    run:Refresh()
    assert.is_true(only(run).vendor)
    run:NoneSwept(2320)
    run:Refresh()
    assert.is_true(only(run).vendor)
    assert.equal(8, only(run).floor) -- the last price seen stays the last price seen
    run:SetFloor(2320, 8, 1040)
    run:Refresh()
    assert.is_false(only(run).vendor)
  end)

  -- A sweep never prices an item sold one by one: only its lots say whether one is cheaper.
  it("keeps an item sold one by one to buy until its lots were read", function()
    known[2320], usual[2320], unread = 10, 25, 2320
    local run = newRun({ i = 2320, q = 1 })
    assert.is_false(only(run).vendor)
    assert.equal(10, only(run).cap)
    unread = nil
    run:Refresh()
    assert.is_true(only(run).vendor)
  end)

  it("asks about a purchase of the line with what is left to buy known", function()
    known[2320] = 10
    newRun({ i = 2320, q = 20 })
    assert.same({ 2320, 20 }, asked)
  end)

  it("treats a line goldcap.gg marked the same way", function()
    usual[2320] = 6
    assert.is_false(only(newRun({ i = 2320, q = 20, v = true, vu = 10 })).vendor)
    usual[2320] = 25
    assert.is_true(only(newRun({ i = 2320, q = 20, v = true, vu = 10 })).vendor)
  end)

  it("keeps a marked line with no price at a vendor, as it always was", function()
    usual[2320] = 6
    local line = only(newRun({ i = 2320, q = 20, v = true }))
    assert.is_true(line.vendor)
    assert.is_nil(line.vendorUnit)
  end)

  it("leaves a line no vendor is known to sell as it was", function()
    usual[2589] = 100
    local line = only(newRun({ i = 2589, q = 20 }))
    assert.is_false(line.vendor)
    assert.equal(130, line.cap)
  end)

  -- What the auction house alone can answer: a pinned version, a level, one exact variant, and an
  -- alert group's finds.
  for name, field in pairs({ version = { ver = "12753" }, level = { minIlvl = 200 }, variant = { key = { itemID = 2320 } } }) do
    it("never sends a line that asks for a " .. name .. " to a vendor", function()
      known[2320], usual[2320] = 10, 25
      field.i, field.q = 2320, 1
      assert.is_false(only(newRun(field)).vendor)
    end)
  end
  it("never sends an alert group's find to a vendor", function()
    known[2320], usual[2320] = 10, 25
    assert.is_false(only(newRun({ i = 2320, q = 1, cc = 8 }, { k = "alert" })).vendor)
  end)

  it("does not move a line while its purchase is in the client's hands", function()
    known[2320], usual[2320], held = 10, 9, 2320
    local run = newRun({ i = 2320, q = 20 })
    run:SeeAuction(2320, 50)
    run:Refresh()
    assert.is_false(only(run).vendor)
    held = nil
    run:Refresh()
    assert.is_true(only(run).vendor)
  end)

  -- What the vendor panel may offer the line at (UI/BuyVendorPanel.lua): a vendor asking a little
  -- more than the remembered price is still the vendor the line is waiting for.
  it("holds a vendor stop to the player's own cap alone", function()
    known[2320], usual[2320] = 10, 25
    assert.is_nil(only(newRun({ i = 2320, q = 20 })).merchantCap)
    caps[2320] = 12
    assert.equal(12, only(newRun({ i = 2320, q = 20 })).merchantCap)
    caps[2320], usual[2320] = nil, 8
    assert.equal(10, only(newRun({ i = 2320, q = 20 })).merchantCap)
  end)

  it("sends a split craft's reagent to a vendor by the same rule", function()
    known[2320], usual[2320] = 10, 25
    local data = { i = 1, q = 1, cr = { r = 1, n = 1, c = 1, i = { { i = 2320, q = 2 } } } }
    local run = GC.BuyRun.New({ code = "x", updatedAt = 1, lines = { data } }, {
      now = function() return 1 end, haveOf = function() return 0 end,
      usualUnit = function(id) return usual[id] end, capPct = function() return 130 end,
      splits = function() return { [1] = true } end,
      vendorUnit = function(id) return known[id] end,
    })
    run:Refresh()
    assert.is_true(run:Lines()[2].vendor)
  end)
end)
