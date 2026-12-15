local helper = require("spec.spec_helper")

-- The sold side of the owned list: NormalizeOwnedLots hands the sold rows back on their own, the
-- live lot of a sold row's auctionID carries what sold, SellPositions.Build adds it up per
-- position, and GC.SoldLots says what MY LOTS shows of it (Core/SoldLots.lua).
describe("Sold lots", function()
  local GC
  local context = { char = "A-R", region = "eu" }
  local SHELLFISH = 13545

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    GC = helper.loadModule("Core/Flips.lua", GC)
    GC = helper.loadModule("Core/QuoteCache.lua", GC)
    GC = helper.loadModule("Core/SellPositions.lua", GC)
    GC = helper.loadModule("Core/SoldLots.lua", GC)
    GC.L = setmetatable({}, { __index = function(_, key) return key end })
  end)

  -- The owner's read, WoW: Forever, 2026-11-21.
  local function shellfish(order)
    local rows = {
      { auctionID = 198344858, itemKey = { itemID = SHELLFISH }, isCommodity = true, quantity = 5, status = 1,
        buyoutAmount = 1100, timeLeftSeconds = 3591 },
      { auctionID = 198344858, itemKey = { itemID = SHELLFISH }, isCommodity = true, quantity = 10, status = 0,
        buyoutAmount = 220, timeLeftSeconds = 28776 },
    }
    return order == "live first" and { rows[2], rows[1] } or rows
  end

  describe("NormalizeOwnedLots", function()
    for _, order in ipairs({ "sold first", "live first" }) do
      it("keeps a part-sold lot's 10 live units, with its 5 sold (" .. order .. ")", function()
        local lots, sold = GC.SellPositions.NormalizeOwnedLots(shellfish(order), 500)
        assert.equal(1, #lots)
        assert.same({ positionKey = "commodity:13545", itemID = SHELLFISH, quantity = 10, unitPrice = 220,
          auctionID = 198344858, firstSeenAt = 500, isCommodity = true, expiresAt = 500 + 28776,
          soldQty = 5, soldTotal = 1100 }, lots[1])
        -- A sold row's time left is its gold's delivery ("Delivered in: %s"), kept as when it lands.
        assert.same({ { auctionID = 198344858, itemID = SHELLFISH, positionKey = "commodity:13545",
          isCommodity = true, soldQty = 5, soldTotal = 1100, seenAt = 500, deliverAt = 500 + 3591 } }, sold)
      end)
    end

    local cases = {
      { name = "a fully sold lot is a sold row and no lot",
        rows = { { auctionID = 7, itemKey = { itemID = 42 }, isCommodity = true, quantity = 62, status = 1,
          buyoutAmount = 6200 } },
        lots = 0, sold = { { auctionID = 7, soldQty = 62, soldTotal = 6200 } } },
      { name = "a sold row with no total still counts as sold, with none",
        rows = { { auctionID = 7, itemKey = { itemID = 42 }, isCommodity = true, quantity = 3, status = 1 } },
        lots = 0, sold = { { auctionID = 7, soldQty = 3 } } },
      { name = "separate auctionIDs (no merged rows) leave the live lot with nothing sold",
        rows = { { auctionID = 7, itemKey = { itemID = 42 }, isCommodity = true, quantity = 3, status = 1,
          buyoutAmount = 30 },
          { auctionID = 8, itemKey = { itemID = 42 }, isCommodity = true, quantity = 9, status = 0, buyoutAmount = 10 } },
        lots = 1, liveSold = nil, sold = { { auctionID = 7, soldQty = 3, soldTotal = 30 } } },
      { name = "no sold rows at all (a client that returns none)",
        rows = { { auctionID = 8, itemKey = { itemID = 42 }, isCommodity = true, quantity = 9, status = 0, buyoutAmount = 10 } },
        lots = 1, liveSold = nil, sold = {} },
      { name = "two sold rows of one lot add up on it",
        rows = { { auctionID = 8, itemKey = { itemID = 42 }, isCommodity = true, quantity = 2, status = 1, buyoutAmount = 20 },
          { auctionID = 8, itemKey = { itemID = 42 }, isCommodity = true, quantity = 3, status = 1, buyoutAmount = 30 },
          { auctionID = 8, itemKey = { itemID = 42 }, isCommodity = true, quantity = 9, status = 0, buyoutAmount = 10 } },
        lots = 1, liveSold = 5, liveTotal = 50,
        sold = { { auctionID = 8, soldQty = 2, soldTotal = 20 }, { auctionID = 8, soldQty = 3, soldTotal = 30 } } },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        local lots, sold = GC.SellPositions.NormalizeOwnedLots(case.rows, 500)
        assert.equal(case.lots, #lots)
        if lots[1] then
          assert.equal(case.liveSold, lots[1].soldQty)
          assert.equal(case.liveTotal, lots[1].soldTotal)
        end
        assert.equal(#case.sold, #sold)
        for i, want in ipairs(case.sold) do
          assert.equal(want.auctionID, sold[i].auctionID)
          assert.equal(want.soldQty, sold[i].soldQty)
          assert.equal(want.soldTotal, sold[i].soldTotal)
        end
      end)
    end
  end)

  describe("SellPositions.Build", function()
    it("carries the sold units on the position, and lists only the live ones", function()
      local lots = GC.SellPositions.NormalizeOwnedLots(shellfish(), 500)
      local positions = GC.SellPositions.Build({ ownedLots = lots, context = context, now = 600 })
      assert.equal(1, #positions)
      assert.equal(10, positions[1].listedQty)
      assert.equal(2200, positions[1].listedValue)
      assert.equal(5, positions[1].soldQty)
      assert.equal(1100, positions[1].soldTotal)
    end)

    it("leaves soldQty unset on a position nothing of which sold", function()
      local lots = GC.SellPositions.NormalizeOwnedLots({ shellfish()[2] }, 500)
      local positions = GC.SellPositions.Build({ ownedLots = lots, context = context, now = 600 })
      assert.is_nil(positions[1].soldQty)
      assert.is_nil(positions[1].soldTotal)
    end)
  end)

  describe("SoldLots.Summary", function()
    local function row(auctionID, key, qty, total, soldAt)
      return { auctionID = auctionID, positionKey = key, itemID = tonumber(key:match("%d+$")), soldQty = qty,
        soldTotal = total, soldAt = soldAt }
    end
    local LIVE = { { auctionID = 1 } }

    local cases = {
      { name = "nothing sold", sold = {}, sales = 0, net = nil, soldOut = 0, chips = {}, more = 0 },
      { name = "a part sold: on its live lot, not SOLD OUT", sold = { row(1, "commodity:42", 5, 1100) },
        sales = 1, net = 1045, soldOut = 0, chips = { 1045 }, more = 0, byAuction = { [1] = 1045 } },
      { name = "a lot sold out", sold = { row(2, "commodity:43", 62, 10000) },
        sales = 1, net = 9500, soldOut = 1, outQty = { 62 }, chips = { 9500 }, more = 0 },
      { name = "two sold-out lots of one item are one SOLD OUT row",
        sold = { row(2, "commodity:43", 2, 100), row(3, "commodity:43", 3, 200) },
        sales = 2, net = 95 + 190, soldOut = 1, outQty = { 5 }, chips = { 285 }, more = 0 },
      { name = "the two items that brought most are the chips, the rest is +N more",
        sold = { row(1, "commodity:42", 1, 100), row(2, "commodity:43", 1, 900), row(3, "commodity:44", 1, 500),
          row(4, "commodity:45", 1, 10) },
        sales = 4, net = 95 + 855 + 475 + 9, soldOut = 3, chips = { 855, 475 }, more = 2 },
      { name = "a sold row with no total adds nothing to the money and makes no chip",
        sold = { row(2, "commodity:43", 4, nil), row(3, "commodity:44", 1, 100) },
        sales = 2, net = 95, soldOut = 2, outQty = { 4, 1 }, chips = { 95 }, more = 0 },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        local summary = GC.SoldLots.Summary(case.sold, LIVE)
        assert.equal(case.sales, summary.sales)
        assert.equal(case.net, summary.net)
        assert.equal(case.soldOut, #summary.soldOut)
        for i, qty in ipairs(case.outQty or {}) do assert.equal(qty, summary.soldOut[i].soldQty) end
        local chips = {}
        for i, chip in ipairs(summary.chips) do chips[i] = chip.net end
        assert.same(case.chips, chips)
        assert.equal(case.more, summary.more)
        for id, net in pairs(case.byAuction or {}) do assert.equal(net, summary.byAuction[id].net) end
      end)
    end

    -- The owner's Shellfish (2026-11-22): lots of 5, 10 and 10 sold out while 106 more stood on
    -- the auction house under a newer post. "all 25 sold" in SOLD OUT read as nothing left.
    it("keeps an item still listed under another auction off SOLD OUT, its sales on the item", function()
      local lots = { { auctionID = 9, positionKey = "commodity:13545" } }
      local summary = GC.SoldLots.Summary({ row(5, "commodity:13545", 5, 1100), row(6, "commodity:13545", 10, 2200),
        row(7, "commodity:13545", 10, 2200), row(8, "commodity:43", 2, 100) }, lots)
      assert.equal(1, #summary.soldOut)                      -- only the item with nothing listed
      assert.equal("commodity:43", summary.soldOut[1].positionKey)
      local part = summary.byPosition["commodity:13545"]
      assert.same({ 25, 3 }, { part.soldQty, part.sales })
      assert.equal(1045 + 2090 + 2090, part.net)
      assert.equal(4, summary.sales)
    end)

    it("the banner's money is the chips' money and the rest, so they add up", function()
      local summary = GC.SoldLots.Summary({ row(2, "commodity:43", 1, 333), row(3, "commodity:44", 1, 777) }, {})
      assert.equal(summary.chips[1].net + summary.chips[2].net, summary.net)
    end)

    it("counts only the rows the GROUPS pick keeps", function()
      local summary = GC.SoldLots.Summary({ row(2, "commodity:43", 1, 100), row(3, "commodity:44", 1, 100) }, {},
        function(key) return key == "commodity:44" end)
      assert.equal(1, summary.sales)
      assert.equal("commodity:44", summary.soldOut[1].positionKey)
    end)
  end)

  -- What the sold units made (owner's player, 2026-12-07: "no one can see my profit info on this
  -- screen (including me)"): the cost of a position's sold units from this character's open
  -- purchase batches, oldest first, as GC.Acquisitions.ReconcileSale will book them, and the profit
  -- over what they brought after the cut. Known only when every unit is covered, every row has a
  -- total and its gold is still on its way: a row past its delivery may already be booked.
  describe("SoldLots.Summary with the cost of what sold", function()
    local NOW = 1795000000
    local function key(id) return "commodity:" .. id end
    -- A sold row whose gold lands `deliverIn` seconds from NOW (nil: no countdown).
    local function row(auctionID, id, qty, total, deliverIn)
      return { auctionID = auctionID, positionKey = key(id), itemID = id, soldQty = qty, soldTotal = total,
        deliverAt = deliverIn and NOW + deliverIn or nil }
    end
    -- Purchases of item `id`, oldest first: { qty, total } each, a day apart.
    local function bought(id, lots)
      for i, lot in ipairs(lots) do
        assert.is_table(GC.Acquisitions.Record({ source = "auction_house", itemID = id, positionKey = key(id),
          itemName = "Item " .. id, quantity = lot[1], total = lot[2], acquiredAt = NOW - 86400 * (10 - i),
          character = context.char, region = context.region }))
      end
    end
    local function summary(sold, lots)
      return GC.SoldLots.Summary(sold, lots or {}, nil,
        { batches = GC.Acquisitions.GetActive(context), now = NOW })
    end

    before_each(function()
      GC.Acquisitions.Init({})
    end)

    local cases = {
      { name = "complete: three of ten bought at 1s each, sold for 6s",
        bought = { [43] = { { 10, 1000 } } }, sold = { row(2, 43, 3, 600, 3000) },
        out = { { cost = 300, profit = 570 - 300 } }, profit = 270, profitSales = 1 },
      { name = "the oldest purchase first, then the next",
        bought = { [43] = { { 2, 200 }, { 5, 1500 } } }, sold = { row(2, 43, 4, 2000, 3000) },
        out = { { cost = 200 + 600, profit = 1900 - 800 } }, profit = 1100, profitSales = 1 },
      { name = "partial: two bought, three sold, so no profit",
        bought = { [43] = { { 2, 200 } } }, sold = { row(2, 43, 3, 600, 3000) },
        out = { { cost = nil, profit = nil } }, profit = nil, profitSales = 0 },
      { name = "unknown: nothing bought", bought = {}, sold = { row(2, 43, 3, 600, 3000) },
        out = { { cost = nil, profit = nil } }, profit = nil, profitSales = 0 },
      { name = "a loss: bought for 10s, sold for 10s, the cut makes it -50c",
        bought = { [43] = { { 1, 1000 } } }, sold = { row(2, 43, 1, 1000, 3000) },
        out = { { cost = 1000, profit = -50 } }, profit = -50, profitSales = 1 },
      { name = "several sold-out lots of one item: one SOLD OUT row, its units costed once",
        bought = { [43] = { { 10, 1000 } } }, sold = { row(2, 43, 2, 400, 3000), row(3, 43, 3, 600, 1200) },
        out = { { cost = 500, profit = 380 + 570 - 500 } }, profit = 450, profitSales = 2 },
      { name = "two items: each its own cost, the banner adds them",
        bought = { [43] = { { 1, 100 } }, [44] = { { 1, 300 } } },
        sold = { row(2, 43, 1, 200, 3000), row(3, 44, 1, 200, 3000) },
        out = { { cost = 100, profit = 90 }, { cost = 300, profit = -110 } }, profit = -20, profitSales = 2 },
      { name = "one item without a cost: the banner counts the other, on one of two sales",
        bought = { [44] = { { 1, 100 } } }, sold = { row(2, 43, 1, 200, 3000), row(3, 44, 1, 200, 3000) },
        out = { { cost = nil, profit = nil }, { cost = 100, profit = 90 } }, profit = 90, profitSales = 1 },
      { name = "a row with no total: its item has no profit",
        bought = { [43] = { { 10, 1000 } } }, sold = { row(2, 43, 2, 400, 3000), row(3, 43, 3, nil, 3000) },
        out = { { cost = nil, profit = nil } }, profit = nil, profitSales = 0 },
      { name = "a row past its delivery may already be booked: its item has no profit",
        bought = { [43] = { { 10, 1000 } } }, sold = { row(2, 43, 2, 400, 3000), row(3, 43, 3, 600, 0) },
        out = { { cost = nil, profit = nil } }, profit = nil, profitSales = 0 },
      { name = "a row with no countdown: no profit",
        bought = { [43] = { { 10, 1000 } } }, sold = { row(2, 43, 3, 600, nil) },
        out = { { cost = nil, profit = nil } }, profit = nil, profitSales = 0 },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        for id, lots in pairs(case.bought) do bought(id, lots) end
        local s = summary(case.sold)
        assert.equal(#case.out, #s.soldOut)
        for i, want in ipairs(case.out) do
          assert.same({ want.cost, want.profit }, { s.soldOut[i].cost, s.soldOut[i].profit }, "row " .. i)
        end
        assert.same({ case.profit, case.profitSales }, { s.profit, s.profitSales })
        -- What the counted rows cost, for the banner's percent: the costs of the rows that have one.
        local cost = nil
        for _, want in ipairs(case.out) do if want.cost then cost = (cost or 0) + want.cost end end
        assert.equal(cost, s.profitCost)
      end)
    end

    it("costs another variant of the item nothing: the position's own purchases only", function()
      assert.is_table(GC.Acquisitions.Record({ source = "auction_house", itemID = 9861, positionKey = "item:9861:35:14312:0",
        itemName = "Archer's Gloves", quantity = 1, total = 500, acquiredAt = NOW - 3600,
        character = context.char, region = context.region }))
      local s = summary({ { auctionID = 2, positionKey = "item:9861:35:0:0", itemID = 9861, soldQty = 1,
        soldTotal = 2000, deliverAt = NOW + 3000 } })
      assert.is_nil(s.soldOut[1].profit)
      assert.is_nil(s.profit)
    end)

    -- A part-sold lot of an item and an earlier lot of it sold out: Summary puts both on the item
    -- still listed (no SOLD OUT row), so its sold units are one figure, from the front of FIFO,
    -- and the live lot's own units are not counted.
    it("counts a part-sold lot and an earlier sold-out lot of one item once, with no SOLD OUT row", function()
      bought(43, { { 4, 400 }, { 10, 2000 } })
      local s = summary({ row(9, 43, 2, 400, 3000), row(5, 43, 3, 600, 1200) },
        { { auctionID = 9, positionKey = key(43), quantity = 6 } })
      assert.equal(0, #s.soldOut)
      assert.equal(380, s.byAuction[9].net)
      assert.equal(570, s.byPosition[key(43)].net)
      -- 5 units: the 4 at 1s and 1 at 2s.
      assert.same({ 380 + 570 - (400 + 200), 2 }, { s.profit, s.profitSales })
    end)

    it("has no profit without the batches (the deck badge's count)", function()
      bought(43, { { 10, 1000 } })
      local s = GC.SoldLots.Summary({ row(2, 43, 3, 600, 3000) }, {})
      assert.is_nil(s.soldOut[1].profit)
      assert.same({ nil, 0 }, { s.profit, s.profitSales })
    end)

    -- The figure MY LOTS shows is the one the SOLD tab books once the mail is read: ReconcileSale's
    -- cost, and its profit less the cut (Core/SoldView.lua's LocalRow), on amounts whose 5% is whole.
    describe("against the booking", function()
      local function observe()
        assert.is_table(GC.Acquisitions.ObserveOwnedPosition(key(43), 43, "Item 43", context.char, context.region,
          NOW - 7200, 1000))
      end
      local function book(qty, total, at)
        return GC.Acquisitions.ReconcileSale({ kind = "sale", source = "mail", key = "mail:" .. at, itemName = "Item 43",
          qty = qty, total = total, at = at, char = context.char, region = context.region, pending = false })
      end

      it("shows the profit the mail books later", function()
        bought(43, { { 2, 300 }, { 4, 1600 } })
        observe()
        local s = summary({ row(2, 43, 3, 3000, 3000) })
        local booked = book(3, 3000, NOW + 3000)
        assert.equal("applied", booked.status)
        assert.equal(booked.cost, s.soldOut[1].cost)
        assert.equal(booked.profit - 3000 * 5 / 100, s.soldOut[1].profit)
      end)

      -- Booked while its row is still on the list (its delivery run out, the mail read): its units
      -- are gone from the batches, and the next ones are not its cost.
      it("shows no profit for a row whose sale is already booked", function()
        bought(43, { { 1, 100 }, { 1, 5000 } })
        observe()
        assert.equal("applied", book(1, 2000, NOW - 60).status)
        -- What the batches hold now is the later purchase, which is not what this sale cost.
        local left = GC.Acquisitions.GetActive(context)
        assert.same({ 1, 5000 }, { #left, left[1].remainingTotal })
        local s = summary({ row(2, 43, 1, 2000, -60) })
        assert.is_nil(s.soldOut[1].profit)
      end)

      -- An earlier sale's mail booked and left in the inbox does not blank a new sale on its way:
      -- the new one is costed from the units left.
      it("costs a new sale on its way from what an earlier booked sale left", function()
        bought(43, { { 1, 100 }, { 1, 500 } })
        observe()
        assert.equal("applied", book(1, 2000, NOW - 4000).status)
        local s = summary({ row(3, 43, 1, 2000, 3000) })
        assert.same({ 500, 1900 - 500 }, { s.soldOut[1].cost, s.soldOut[1].profit })
      end)
    end)
  end)

  -- The profit as a percent of what the units cost (the owner, 2026-12-07: "ещё бы хотел % увидеть
  -- сколько заработано"), to the nearest whole percent, with the loss said apart.
  describe("SoldLots.Percent", function()
    local cases = {
      { name = "a gain", net = 15300, cost = 4000, pct = 283, loss = false },
      { name = "a loss", net = 17, cost = 20, pct = -15, loss = true },
      { name = "the owner's wool", net = 9500, cost = 6200, pct = 53, loss = false },
      { name = "even", net = 100, cost = 100, pct = 0, loss = false },
      { name = "a loss under half a percent rounds to 0 and still loses", net = 1995, cost = 2000, pct = 0, loss = true },
      { name = "units that cost nothing make no percent", net = 500, cost = 0 },
      { name = "no net", net = nil, cost = 5 },
      { name = "a cost that is not whole", net = 10, cost = 2.5 },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        local pct, loss = GC.SoldLots.Percent(case.net, case.cost)
        assert.same({ case.pct, case.loss }, { pct, loss })
      end)
    end
  end)

  describe("SoldLots.Stamp", function()
    it("dates a sale only when a read close before it did not have it", function()
      local memory = {}
      local first = { { auctionID = 1, soldQty = 5 } }
      GC.SoldLots.Stamp(memory, first, 1000, nil)
      assert.is_nil(first[1].soldAt) -- there at the first read: when it sold is not known
      local later = { { auctionID = 1, soldQty = 5 }, { auctionID = 2, soldQty = 3 } }
      GC.SoldLots.Stamp(memory, later, 1100, 1000)
      assert.is_nil(later[1].soldAt)
      assert.equal(1100, later[2].soldAt)
      local after = { { auctionID = 2, soldQty = 3 }, { auctionID = 3, soldQty = 1 } }
      GC.SoldLots.Stamp(memory, after, 1100 + 3600, 1100) -- an hour since the last read
      assert.equal(1100, after[1].soldAt)
      assert.is_nil(after[2].soldAt)
    end)

    it("says in how many minutes the gold is in the mailbox, rounded up, and nothing once it is", function()
      assert.equal(22, GC.SoldLots.Arrives(1000 + 21 * 60 + 5, 1000))
      assert.equal(1, GC.SoldLots.Arrives(1001, 1000))
      assert.is_nil(GC.SoldLots.Arrives(1000, 1000))
      assert.is_nil(GC.SoldLots.Arrives(nil, 1000))
    end)

    it("says how long ago, in minutes and then hours", function()
      assert.equal("51 min ago", GC.SoldLots.Ago(1000, 1000 + 51 * 60 + 20))
      assert.equal("3 h ago", GC.SoldLots.Ago(1000, 1000 + 3 * 3600 + 5))
      assert.is_nil(GC.SoldLots.Ago(nil, 1000))
    end)
  end)
end)
