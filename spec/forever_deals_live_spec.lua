local helper = require("spec.spec_helper")

-- WoW: Forever: gear the browse between scans saw under the vendor price is a row of the Items
-- board at once, whatever the scan's fold says of the item (GC.ForeverDeals.Live).
describe("ForeverDeals live rows", function()
  local GC, D, saved, vendor, clock

  local function rowOf(itemID)
    for _, r in ipairs(D.Rows(clock)) do
      if r.itemID == itemID then return r end
    end
    return nil
  end

  before_each(function()
    clock = 5000
    _G.time = function() return clock end
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/FullScan.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    D = GC.ForeverDeals
    vendor = {}
    saved = { at = 4000, items = {} }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.ForeverValue = { VendorUnit = function(id) return vendor[id] end, CommodityDepositUnit = function() return nil end }
    GC.db = { settings = { sniper = {} }, commodityByItem = {} }
  end)

  -- The client's own answer of whether a merchant buys the item (GC.ForeverValue.MerchantBuys):
  -- the shipped list misses items the game sends at runtime, gear among them.
  it("a lot of an item no merchant buys, as the client says, is no row; while it cannot say, none yet", function()
    local buys = false
    GC.ForeverValue.MerchantBuys = function() return buys end
    assert.is_nil(D.Live(3021, 2200, 3, 2426, clock))
    assert.is_nil(rowOf(3021))
    buys = nil
    assert.is_nil(D.Live(3021, 2200, 3, 2426, clock))
    assert.is_nil(rowOf(3021))
    buys = true
    assert.equal("new", D.Live(3021, 2200, 3, 2426, clock))
    assert.equal("vendor", rowOf(3021).forever)
  end)

  it("a lot under the vendor price is an Items row: one unit, a vendor lead that still needs its Check", function()
    assert.equal("new", D.Live(3021, 2200, 3, 2426, clock))
    local r = rowOf(3021)
    assert.equal("vendor", r.forever)
    assert.equal("items", r.board)
    assert.is_true(r.live)
    assert.is_false(r.isCommodity)
    assert.equal(2200, r.unitPrice)
    assert.equal(1, r.qty)
    assert.equal(3, r.avail)
    assert.equal(226, r.profit)
    assert.equal(2425, r.ceiling)
    assert.equal("Check", r.action)
    assert.is_false(r.buyable)
    assert.is_true(r.stale)
  end)

  it("hands its ceiling to the live Check as the fold's rows do", function()
    D.Live(3021, 2200, 3, 2426, clock)
    local ceiling = D.CeilingFor(3021)
    assert.equal(2425, ceiling.ceilingUnit)
    assert.equal("vendor", ceiling.kind)
    assert.equal(2426, ceiling.exitUnit)
  end)

  describe("makes no row", function()
    local cases = {
      { name = "at or over the vendor price", args = { 3021, 2426, 1, 2426 } },
      { name = "under the minimum profit of one buy (20c)", args = { 3021, 2410, 5, 2426 } },
      { name = "from numbers that are not whole and positive", args = { 3021, 2200.5, 1, 2426 } },
      { name = "with nothing up", args = { 3021, 2200, 0, 2426 } },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        assert.is_nil(D.Live(case.args[1], case.args[2], case.args[3], case.args[4], clock))
        assert.is_nil(rowOf(3021))
      end)
    end

    it("without a scan to stand on", function()
      GC.ForeverScan.Fold = function() return nil end
      assert.is_nil(D.Live(3021, 2200, 1, 2426, clock))
    end)
  end)

  it("the player's own minimum profit decides, a copper from zero", function()
    GC.db.settings.sniper.foreverMinimumProfitCopper = 0
    assert.equal("new", D.Live(3021, 2425, 1, 2426, clock))
  end)

  it("the same lot seen again is the same row, with what is up now", function()
    D.Live(3021, 2200, 3, 2426, clock)
    local first = rowOf(3021)
    assert.equal("same", D.Live(3021, 2200, 2, 2426, clock + 19))
    assert.equal(first, rowOf(3021))
    assert.equal(2, first.avail)
  end)

  it("a cheaper key of the item moves the row; a dearer one does not until the round has read them all", function()
    D.Live(2140, 380, 1, 500, clock)
    assert.is_nil(D.Live(2140, 400, 1, 500, clock))
    assert.equal(380, rowOf(2140).unitPrice)
    assert.equal("new", D.Live(2140, 350, 1, 500, clock))
    assert.equal(350, rowOf(2140).unitPrice)
    assert.equal("new", D.Live(2140, 400, 1, 500, clock + 19, true))
    assert.equal(400, rowOf(2140).unitPrice)
  end)

  it("stands over the fold's own row of the item, through a rebuild", function()
    vendor[3021] = 2426
    saved.items[3021] = "2300,1,2300,;0x1|0,0,1"
    assert.equal(2300, rowOf(3021).unitPrice)
    D.Live(3021, 2200, 1, 2426, clock)
    saved.rev = 2 -- the fold was written again: the board rebuilds
    local r = rowOf(3021)
    assert.equal(2200, r.unitPrice)
    assert.is_true(r.live)
    local count = 0
    for _, row in ipairs(D.Rows(clock)) do
      if row.itemID == 3021 then count = count + 1 end
    end
    assert.equal(1, count)
  end)

  it("leaves once a round no longer sees the lot", function()
    D.Live(3021, 2200, 1, 2426, clock)
    D.Live(2140, 350, 1, 500, clock)
    assert.equal(1, D.LiveKeep({ [2140] = true }))
    assert.is_nil(rowOf(3021))
    assert.is_not_nil(rowOf(2140))
    assert.is_nil(D.LiveRow(3021))
    assert.is_not_nil(D.LiveRow(2140))
    saved.rev = 2
    assert.is_nil(rowOf(3021))
  end)

  it("a Check that found the lot gone takes the row off, and that price is not put back for two minutes", function()
    D.Live(3021, 2200, 1, 2426, clock)
    D.Drop(3021)
    assert.is_nil(rowOf(3021))
    assert.is_nil(D.Live(3021, 2200, 1, 2426, clock + 19))
    assert.equal("new", D.Live(3021, 2100, 1, 2426, clock + 38))
    D.Drop(3021)
    clock = clock + D.C.LIVE_REFUSED_SECONDS + 1
    assert.equal("new", D.Live(3021, 2100, 1, 2426, clock))
  end)

  it("a bought lot takes the row off, and the next round may put it back", function()
    D.Live(3021, 2200, 3, 2426, clock)
    D.Bought(3021, 1)
    assert.is_nil(rowOf(3021))
    assert.equal("new", D.Live(3021, 2200, 2, 2426, clock + 19))
  end)

  it("a new sighting of an item whose fold row a Check dropped is a row again", function()
    vendor[3021] = 2426
    saved.items[3021] = "2300,1,2300,;0x1|0,0,1"
    assert.is_not_nil(rowOf(3021))
    D.Drop(3021)
    assert.is_nil(rowOf(3021))
    assert.equal("new", D.Live(3021, 2200, 1, 2426, clock))
    assert.equal(2200, rowOf(3021).unitPrice)
  end)

  -- ClickUp 1an60dzy9nt: a key far under what its own version sells for (40% of its median at most),
  -- seen by the gear loop, is an "Under market" row of the Items board.
  describe("under what its version sells for", function()
    local function info(over)
      local i = { ref = { ref = 5000, ceiling = 2000, perDay = 2, gear = true }, version = "12729", vendor = 300 }
      for k, v in pairs(over or {}) do i[k] = v end
      return i
    end

    it("is a market lead for one lot, priced for its version, still needing its Check", function()
      assert.equal("new", D.LiveMarket(15210, 1800, 2, info(), clock))
      local r = rowOf(15210)
      assert.same({ "market", "items", true, true, "12729", 5000, 2000, 1 },
        { r.forever, r.board, r.live, r.item, r.version, r.refUnit, r.ceiling, r.qty })
      -- 90% of 5000 = 4500, less 225 cut, less a 60c deposit, less 1800
      assert.equal(2415, r.profit)
      assert.equal(2415, r.firstProfit)
      assert.same({ "Check", false, true }, { r.action, r.buyable, r.stale })
      local ceiling = D.CeilingFor(15210)
      assert.same({ 2000, "market", 5000, "12729", 2, 60, true },
        { ceiling.ceilingUnit, ceiling.kind, ceiling.refUnit, ceiling.version, ceiling.perDay, ceiling.depositUnit, ceiling.item })
    end)

    it("makes no row over the ceiling, under the minimum, or with no room left", function()
      assert.is_nil(D.LiveMarket(15210, 2001, 1, info(), clock))
      GC.db.settings.sniper.foreverMinimumProfitCopper = 5000
      assert.is_nil(D.LiveMarket(15210, 1800, 1, info(), clock))
      GC.db.settings.sniper.foreverMinimumProfitCopper = nil
      _G.C_Item = { GetItemCount = function() return 1 end }
      assert.is_nil(D.LiveMarket(15210, 1800, 1, info(), clock)) -- 2 a day: room for one, and one is held
      _G.C_Item = nil
      assert.is_nil(rowOf(15210))
    end)

    it("takes the place of a vendor row of the item that makes less, mid-round", function()
      assert.equal("new", D.Live(15210, 250, 1, 300, clock))
      assert.equal("new", D.LiveMarket(15210, 1800, 1, info(), clock))
      assert.equal("market", rowOf(15210).forever)
      -- and a vendor sighting making less does not take it back before the round ends
      assert.is_nil(D.Live(15210, 260, 1, 300, clock))
      assert.equal("market", rowOf(15210).forever)
      assert.equal("same", D.LiveMarket(15210, 1800, 3, info(), clock))
    end)

    it("at the round's end is the item's row when it makes the most, whatever the other kind", function()
      local market = { kind = "market", unit = 1800, qty = 1, info = info({ key = { itemLevel = 16, itemSuffix = 14299 } }) }
      assert.equal("new", D.LiveBest(15210, { { unit = 250, qty = 1, vendor = 300 }, market }, clock))
      local r = rowOf(15210)
      assert.same({ "market", 16, 14299 }, { r.forever, r.keyLevel, r.keySuffix })
      -- The next round's end saw only a vendor lot: that is the row now.
      assert.equal("new", D.LiveBest(15210, { { unit = 100, qty = 1, vendor = 300 } }, clock))
      assert.equal("vendor", rowOf(15210).forever)
      assert.is_nil(D.LiveBest(15210, { { unit = 299, qty = 1, vendor = 300 } }, clock)) -- 1c: under the minimum
    end)

    it("at the round's end makes no vendor row of an item no merchant buys, as the client says", function()
      local buys = false
      GC.ForeverValue.MerchantBuys = function() return buys end
      assert.is_nil(D.LiveBest(15210, { { unit = 100, qty = 1, vendor = 300 } }, clock))
      assert.is_nil(rowOf(15210))
      -- its market row still stands: that sale is to the auction house
      assert.equal("new", D.LiveBest(15210, { { unit = 100, qty = 1, vendor = 300 },
        { kind = "market", unit = 1800, qty = 1, info = info() } }, clock))
      assert.equal("market", rowOf(15210).forever)
      buys = true
      assert.equal("new", D.LiveBest(15210, { { unit = 100, qty = 1, vendor = 300 } }, clock))
      assert.equal("vendor", rowOf(15210).forever)
    end)

    it("stands through a rebuild, and leaves once a round no longer sees it", function()
      D.LiveMarket(15210, 1800, 1, info(), clock)
      saved = { at = 4500, items = {} }
      assert.equal("market", rowOf(15210).forever)
      assert.equal(1, D.LiveKeep({}))
      assert.is_nil(rowOf(15210))
    end)
  end)

  -- The versions of one item ("of the Monkey", "of the Bear") are goods of their own: each has its
  -- own price, its own key to search and its own buyers, so each is a row of its own.
  describe("several versions of one item", function()
    local MONKEY, BEAR = "12729", "12718"
    after_each(function() _G.C_Item, _G.C_Container = nil, nil end)
    local function info(version, over)
      local i = { ref = { ref = 5000, ceiling = 2000, perDay = 2, gear = true }, version = version, vendor = 300,
        key = { itemLevel = 16, itemSuffix = version == MONKEY and 14299 or 14315 } }
      for k, v in pairs(over or {}) do i[k] = v end
      return i
    end
    local bear = { ref = { ref = 9000, ceiling = 3600, perDay = 3, gear = true } }
    local function sighting(version, unit, over)
      return { kind = "market", unit = unit, qty = 1, info = info(version, over) }
    end
    local function rowsOf(itemID)
      local out = {}
      for _, r in ipairs(D.Rows(clock)) do
        if r.itemID == itemID then out[r.version or r.forever] = r end
      end
      return out
    end
    local function count(t)
      local n = 0
      for _ in pairs(t) do n = n + 1 end
      return n
    end

    it("are a row each, seen one by one or at the round's end, through a rebuild", function()
      assert.equal("new", (D.LiveMarket(15210, 1800, 1, info(MONKEY), clock)))
      assert.equal("new", (D.LiveMarket(15210, 1800, 1, info(BEAR, bear), clock)))
      assert.equal("same", (D.LiveMarket(15210, 1800, 2, info(MONKEY), clock)))
      local rows = rowsOf(15210)
      assert.equal(2, count(rows))
      assert.same({ 14299, 14315 }, { rows[MONKEY].keySuffix, rows[BEAR].keySuffix })
      local answer, fresh = D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1700, bear) }, clock)
      assert.equal("new", answer) -- the bear's price moved
      assert.same({ BEAR }, { fresh[1].version })
      assert.is_nil(fresh[2])
      saved = { at = 4500, items = {} }
      rows = rowsOf(15210)
      assert.same({ 2, 1800, 1700 }, { count(rows), rows[MONKEY].unitPrice, rows[BEAR].unitPrice })
    end)

    it("are each judged by their own price, under their own name", function()
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      local rows = rowsOf(15210)
      assert.not_equal(D.KeyOf(rows[MONKEY]), D.KeyOf(rows[BEAR]))
      for version, want in pairs({ [MONKEY] = { 2000, 5000, 2 }, [BEAR] = { 3600, 9000, 3 } }) do
        local c = D.CeilingFor(D.KeyOf(rows[version]))
        assert.same({ want[1], want[2], want[3], version }, { c.ceilingUnit, c.refUnit, c.perDay, c.version })
        assert.equal(rows[version], D.LiveRow(D.KeyOf(rows[version])))
      end
      -- asked by the item alone, the row that makes the most answers, as before
      assert.equal(rows[BEAR], D.LiveRow(15210))
      assert.equal(BEAR, D.CeilingFor(15210).version)
      assert.is_true(D.Listed(15210))
    end)

    it("a row with no version keeps the item for its name", function()
      D.Live(3021, 2200, 1, 2426, clock)
      assert.equal(3021, D.KeyOf(rowOf(3021)))
      assert.is_nil(rowOf(3021).slot)
    end)

    it("a Check that found one gone takes that one off, and it alone stays off", function()
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      D.Drop(15210, rowsOf(15210)[BEAR])
      local rows = rowsOf(15210)
      assert.same({ 1, 1800 }, { count(rows), rows[MONKEY].unitPrice })
      assert.equal(rows[MONKEY], D.LiveRow(15210))
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock + 19)
      rows = rowsOf(15210)
      assert.is_not_nil(rows[MONKEY])
      assert.is_nil(rows[BEAR])
    end)

    it("a bought one leaves the others up, and their room is their own", function()
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      D.Bought(15210, 1, rowsOf(15210)[BEAR])
      local rows = rowsOf(15210)
      assert.same({ 1, 1800 }, { count(rows), rows[MONKEY].unitPrice })
      -- 3 a day: room for one bear, and it is in the mail. The monkey's is whole.
      assert.equal(0, D.Room(15210, 3, BEAR))
      assert.equal(1, D.Room(15210, 2, MONKEY))
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock + 19)
      rows = rowsOf(15210)
      assert.is_not_nil(rows[MONKEY])
      assert.is_nil(rows[BEAR])
    end)

    it("the bags take room from the version they hold; one whose link says nothing takes it from each", function()
      local function link(bonus)
        return "|cff1eff00|Hitem:15210::::::::16::::1:" .. bonus .. ":|h[Curved Dagger]|h|r"
      end
      local bag = { { itemID = 15210, stackCount = 1, hyperlink = link(BEAR) } }
      _G.C_Item = { GetItemCount = function() return #bag end }
      _G.C_Container = { GetContainerNumSlots = function(b) return b == 0 and #bag or 0 end,
        GetContainerItemInfo = function(_, slot) return bag[slot] end }
      helper.loadModule("Core/ForeverGear.lua", GC)
      assert.equal(0, D.Room(15210, 3, BEAR))
      assert.equal(1, D.Room(15210, 2, MONKEY))
      assert.equal(0, D.Room(15210, 2)) -- a row of no version counts them all
      bag[1].hyperlink = nil
      assert.equal(0, D.Room(15210, 2, MONKEY))
    end)

    it("at the round's end a version no longer seen leaves, and a vendor lot that makes more stands alone", function()
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      D.LiveBest(15210, { sighting(MONKEY, 1800) }, clock + 19)
      assert.is_nil(rowsOf(15210)[BEAR])
      assert.equal("new", (D.LiveBest(15210, { { unit = 100, qty = 1, vendor = 9000 }, sighting(MONKEY, 1800) },
        clock + 38)))
      local rows = rowsOf(15210)
      assert.same({ 1, 8900 }, { count(rows), rows.vendor.profit })
      -- and gives way again once the versions make more
      assert.equal("new", (D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock + 57)))
      rows = rowsOf(15210)
      assert.same({ 2, nil }, { count(rows), rows.vendor })
    end)

    it("leave together once a round no longer sees the item, each counted", function()
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      assert.equal(2, D.LiveKeep({}))
      assert.same({}, rowsOf(15210))
    end)

    it("one under the minimum is counted beside one that shows, and comes up once it is lowered", function()
      GC.db.settings.sniper.foreverMinimumProfitCopper = 3000 -- the monkey makes 2415
      D.Rows(clock)
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      assert.is_nil(rowsOf(15210)[MONKEY])
      assert.equal(1, (D.UnderMinimum("items")))
      GC.db.settings.sniper.foreverMinimumProfitCopper = 1000
      assert.equal(2, count(rowsOf(15210)))
      assert.equal(0, (D.UnderMinimum("items")))
    end)

    it("are a find each for AUTO's readout", function()
      local notes = {}
      GC.AutoReadout = { Note = function(what) notes[what] = (notes[what] or 0) + 1 end }
      D.Rows(clock) -- the first look
      D.LiveBest(15210, { sighting(MONKEY, 1800), sighting(BEAR, 1800, bear) }, clock)
      for _, r in pairs(rowsOf(15210)) do D.Found(D.KeyOf(r)) end
      saved.rev = 2
      D.Rows(clock)
      assert.equal(2, notes.finds)
      for _, r in pairs(rowsOf(15210)) do assert.is_true(D.Checked(D.KeyOf(r))) end
      assert.equal(2, notes.checked)
    end)
  end)

  -- The kinds menu on ITEMS (Core/ForeverKinds.lua): a live row is of a kind ticked, or a pin.
  -- Item 3021 is a weapon (2/7), 4000 cloth (4/1).
  describe("the kinds ticked on ITEMS", function()
    local prefs, clientItem
    local CLASS = { [3021] = { 2, 7 }, [4000] = { 4, 1 } }

    before_each(function()
      helper.loadModule("Core/ForeverGearLoop.lua", GC)
      helper.loadModule("Core/ForeverKinds.lua", GC)
      prefs = {}
      GC.ForeverScan.Prefs = function() return prefs end
      clientItem = _G.C_Item
      _G.C_Item = { GetItemInfoInstant = function(id)
        local c = CLASS[id]
        return id, nil, nil, nil, nil, c and c[1], c and c[2]
      end }
    end)

    after_each(function() _G.C_Item = clientItem end)

    it("makes no live row of an unticked kind", function()
      prefs.itemsKinds = { weapons = false }
      assert.is_nil(D.Live(3021, 2200, 3, 2426, clock))
      assert.is_nil(rowOf(3021))
    end)

    it("makes none from a round's sightings of an unticked kind either", function()
      prefs.itemsKinds = { weapons = false }
      assert.is_nil(D.LiveBest(3021, { { unit = 2200, qty = 3, vendor = 2426 } }, clock))
      assert.is_nil(rowOf(3021))
    end)

    it("makes one of a pinned item whatever its kind", function()
      prefs.itemsKinds = { weapons = false }
      GC.db.settings.sniper.watchPins = { 3021 }
      assert.equal("new", D.Live(3021, 2200, 3, 2426, clock))
    end)

    it("makes one of a kind still ticked", function()
      prefs.itemsKinds = { weapons = false }
      assert.equal("new", D.Live(4000, 2200, 3, 2426, clock))
    end)

    it("takes a live row off once its kind is unticked, and it does not come back", function()
      assert.equal("new", D.Live(3021, 2200, 3, 2426, clock))
      assert.is_not_nil(rowOf(3021))
      prefs.itemsKinds = { weapons = false }
      assert.is_true(D.Due(clock))
      assert.is_true(D.Refresh(clock))
      assert.is_nil(rowOf(3021))
      prefs.itemsKinds = nil
      assert.is_true(D.Refresh(clock))
      assert.is_nil(rowOf(3021))
    end)
  end)
end)
