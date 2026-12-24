local helper = require("spec.spec_helper")

-- A price answer prices again only what it moved (GC.SellPositions.Reprice), where it used to compose
-- every position again: 45-80 ms of frozen game an answer on the owner's save, about once a second
-- for the whole walk (AH opening probe, 2026-12-09). What it must never do is answer anything a whole
-- Build would not.
describe("Sell positions priced again for one answer", function()
  local GC
  local context = { char = "A-R", region = "eu" }
  local MAX_AGE = 120

  local function batch(id, itemID, positionKey, qty, total)
    return { id = id, source = "goldcap", itemID = itemID, positionKey = positionKey,
      remainingQty = qty, remainingTotal = total, acquiredAt = 1,
      character = context.char, region = context.region }
  end

  local function lot(itemID, positionKey, quantity, unitPrice, auctionID)
    return { itemID = itemID, positionKey = positionKey, quantity = quantity, unitPrice = unitPrice,
      auctionID = auctionID, firstSeenAt = 5 }
  end

  local function stock(itemID, positionKey, quantity, quoteKey)
    return { itemID = itemID, positionKey = positionKey, quantity = quantity, quoteKey = quoteKey,
      isCommodity = positionKey:find("^commodity:") ~= nil, stacks = {} }
  end

  local ladder = {
    { unitPrice = 10000, quantity = 40 }, { unitPrice = 10500, quantity = 30 }, { unitPrice = 12000, quantity = 200 },
  }

  -- Every kind of row the decoration treats on its own: a listed lot with bags and a cost, bags
  -- alone, a lot far under the market (the raise, WoW: Forever), a variant priced by its own key, a
  -- typed price, a gear flip, a followed group's step down, and a quote about to go stale.
  local function inputs(quotes, now, chosen)
    return {
      context = context, now = now, quotes = quotes, quoteMaxAge = MAX_AGE, chosenUnits = chosen or {},
      acquisitions = {
        batch("a42", 42, "commodity:42", 30, 30 * 6000),
        batch("a44", 44, "item:44:0:0:0", 1, 4000),
        batch("a46", 46, "commodity:46", 10, 10 * 500),
        batch("a47", 47, "item:47:0:0:0", 1, 9000),
        batch("a49", 49, "commodity:49", 5, 5 * 700),
      },
      ownedLots = {
        lot(42, "commodity:42", 10, 11000, 901),
        lot(44, "item:44:0:0:0", 1, 7000, 902),
        lot(47, "item:47:0:0:0", 1, 30000, 903),
      },
      bagStock = {
        stock(42, "commodity:42", 20),
        stock(43, "commodity:43", 7),
        stock(45, "item:45:200:0:0", 1, "item:45:200:0:0"),
        stock(46, "commodity:46", 10),
        stock(48, "commodity:48", 3),
        stock(49, "commodity:49", 5),
      },
      statsByItemID = {
        [42] = { mv = 12000, sold = 500, reach = 11000, p25 = 10000 },
        [43] = { mv = 800, sold = 50 },
        [44] = { mv = 9000, sold = 3 },
        [48] = { mv = 300, sold = 900 },
        [49] = { mv = 900, sold = 40 },
      },
      oneLevelPerItem = true,
      cancelForfeit = function(l) return l.auctionID == 902 and 50 or 10 end,
      relistDeposit = function() return 20 end,
      gearFlipFor = function(position)
        if position.itemID ~= 47 then return nil end
        return { post = 25000, bound = 2000, pastHold = true, durationIndex = 3 }
      end,
      rules = {
        ruleFor = function(itemID)
          if itemID ~= 49 then return nil end
          return { stepPct = 10, usualUnit = 1000, floorUnit = 600, perItem = 5 }
        end,
        roundsFor = function(itemID) return itemID == 49 and 2 or 0 end,
      },
    }
  end

  local function quotesAt()
    return {
      [42] = { unit = 10000, at = 990, levels = ladder },
      [43] = { unit = 900, at = 990 },
      [44] = { unit = 9000, at = 990, levels = { { unitPrice = 9000, quantity = 1 } } },
      ["item:45:200:0:0"] = { unit = 15000, at = 990 },
      [46] = { unit = 600, at = 990 },
      [47] = { unit = 20000, at = 990, levels = { { unitPrice = 20000, quantity = 1 } } },
      [48] = { unit = 350, at = 890 },
      [49] = { unit = 950, at = 990 },
    }
  end

  local function byKey(list)
    local out = {}
    for _, position in ipairs(list) do out[position.positionKey or position.unresolvedKey] = position end
    return out
  end

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    GC = helper.loadModule("Core/Flips.lua", GC)
    GC = helper.loadModule("Core/QuoteCache.lua", GC)
    GC = helper.loadModule("Core/SellPositions.lua", GC)
    GC.db = { settings = { sniper = {} } }
  end)

  -- WoW: Forever's lowered price (Core/ForeverLowered.lua) stands while the market is far over what
  -- players paid, and goes with the answer that brings the market down.
  it("lowers a price, and lets it go, as a whole build would", function()
    local KEY = "item:50:20:14299:0"
    local function args(quotes, now)
      return { context = context, now = now, quotes = quotes, quoteMaxAge = MAX_AGE, chosenUnits = {},
        acquisitions = {}, ownedLots = {}, bagStock = { stock(50, KEY, 1, KEY) }, statsByItemID = {},
        oneLevelPerItem = true,
        loweredFor = function(_, unit)
          return unit > 5000 and { unit = unit / 2, normal = unit, real = 400, returns = 3 } or nil
        end }
    end
    local quotes = { [KEY] = { unit = 30000, at = 990 } }
    local given = args(quotes, 1000)
    local positions, basis = GC.SellPositions.Build(given)
    assert.equal(15000, positions[1].lowered.unit)
    for _, ask in ipairs({ 20000, 4000, 40000 }) do
      given.now = given.now + 10
      GC.QuoteCache.Set(quotes, KEY, ask, given.now)
      positions = GC.SellPositions.Reprice(positions, basis, given)
      assert.same(GC.SellPositions.Build(args(quotes, given.now)), positions)
      assert.equal(ask > 5000 and ask / 2 or nil, positions[1].lowered and positions[1].lowered.unit)
    end
  end)

  it("answers what a whole build answers, over two answers and a quote going stale between them", function()
    local quotes, chosen = quotesAt(), { ["commodity:46"] = 777 }
    local args = inputs(quotes, 1000, chosen)
    local positions, basis = GC.SellPositions.Build(args)
    -- The lot of 44 stands a fifth and more under the market: a raise, while that market holds.
    assert.is_true(byKey(positions)["item:44:0:0:0"].facts.raise)

    -- The first answer: 43's price.
    GC.QuoteCache.Set(quotes, 43, 950, 1010)
    args.now = 1010
    local again
    positions, again = GC.SellPositions.Reprice(positions, basis, args)
    assert.equal(1, #again)
    assert.equal("commodity:43", again[1].positionKey)

    -- The second: 44's market falls under its lot, so the raise is gone; and 48's quote passes the
    -- max age on the way.
    GC.QuoteCache.Set(quotes, 44, 4500, 1020)
    quotes[44].levels = { { unitPrice = 4500, quantity = 2 } }
    args.now = 1020
    positions, again = GC.SellPositions.Reprice(positions, basis, args)
    local moved = {}
    for _, position in ipairs(again) do moved[position.positionKey] = true end
    assert.same({ ["item:44:0:0:0"] = true, ["commodity:48"] = true }, moved)

    local whole = GC.SellPositions.Build(inputs(quotes, 1020, chosen))
    assert.same(whole, positions)
    assert.is_nil(byKey(positions)["item:44:0:0:0"].facts.raise)
    assert.is_nil(byKey(positions)["commodity:48"].freshMarketUnit)
  end)

  it("moves the age of every other quote, which the walk and the expiry timer read", function()
    local quotes = quotesAt()
    local args = inputs(quotes, 1000)
    local positions, basis = GC.SellPositions.Build(args)
    args.now = 1005
    local again
    positions, again = GC.SellPositions.Reprice(positions, basis, args)
    assert.same({}, again)
    assert.equal(15, byKey(positions)["commodity:42"].quoteAge)
    assert.equal(115, byKey(positions)["commodity:48"].quoteAge)
    assert.same(GC.SellPositions.Build(inputs(quotes, 1005)), positions)
  end)

  it("prices a variant's answer under its own key", function()
    local quotes = quotesAt()
    local args = inputs(quotes, 1000)
    local positions, basis = GC.SellPositions.Build(args)
    GC.QuoteCache.Set(quotes, "item:45:200:0:0", 14000, 1005)
    args.now = 1005
    local again
    positions, again = GC.SellPositions.Reprice(positions, basis, args)
    assert.equal(1, #again)
    assert.equal("item:45:200:0:0", again[1].positionKey)
    assert.equal(14000, again[1].freshMarketUnit)
    assert.same(GC.SellPositions.Build(inputs(quotes, 1005)), positions)
  end)

  -- A typed price changes S.priceOverrides and repaints, with no compose (UI/Sell/Book.lua,
  -- Inspector.lua): the row's PROFIT took it at the next answer, and still does.
  it("decorates again a position whose typed price changed", function()
    local quotes, chosen = quotesAt(), {}
    local args = inputs(quotes, 1000, chosen)
    local positions, basis = GC.SellPositions.Build(args)
    chosen["commodity:43"] = 1234
    args.now = 1001
    local again
    positions, again = GC.SellPositions.Reprice(positions, basis, args)
    assert.equal(1, #again)
    assert.equal("commodity:43", again[1].positionKey)
    assert.is_number(again[1].chosenUnit)
    assert.same(GC.SellPositions.Build(inputs(quotes, 1001, chosen)), positions)
  end)

  it("decorates again the positions of an item whose market figures moved", function()
    local quotes = quotesAt()
    local args = inputs(quotes, 1000)
    local positions, basis = GC.SellPositions.Build(args)
    args.statsByItemID[42] = { mv = 15000, sold = 900 }
    local _, again = GC.SellPositions.Reprice(positions, basis, args, { [42] = true })
    assert.equal(1, #again)
    assert.equal(15000, again[1].marketValue)
  end)

  it("keeps a row that is not a position, untouched", function()
    local quotes = quotesAt()
    local args = inputs(quotes, 1000)
    args.pendingAcquisitions = { { id = "p1", itemID = 77, itemName = "Thing", quantity = 2,
      character = context.char, region = context.region } }
    local positions, basis = GC.SellPositions.Build(args)
    local unresolved
    for _, position in ipairs(positions) do if position.unresolved then unresolved = position end end
    assert.is_table(unresolved)
    local again
    positions = GC.SellPositions.Reprice(positions, basis, args)
    again = byKey(positions)[unresolved.unresolvedKey]
    assert.equal(unresolved, again)
  end)
end)

-- The walk's answer reaches the positions through Compose.Reprice: no bag scan, no purchase records,
-- unless something besides the quotes moved since the last compose.
describe("a Sell price answer", function()
  local now, scans, walks, GC

  local function load()
    now, scans, walks = { value = 100 }, 0, 0
    _G.time = function() return now.value end
    _G.GetTime = function() return now.value + 0.25 end
    _G.C_AuctionHouse = { QueryOwnedAuctions = function() end, GetOwnedAuctions = function() return {} end }
    GC = { Sell = {}, Sniper = { IsAHOpen = function() return true end, IsBusy = function() return false end } }
    GC = helper.loadModule("Core/Acquisitions.lua", GC)
    GC = helper.loadModule("Core/Flips.lua", GC)
    GC = helper.loadModule("Core/QuoteCache.lua", GC)
    GC = helper.loadModule("Core/SellPositions.lua", GC)
    GC.db = { settings = { sniper = {} }, acquisitions = {}, acquisitionPending = {} }
    GC.Acquisitions.Init(GC.db)
    GC.Ledger = { Context = function() return { char = "A-R", region = "eu" } end, GetEntries = function() return {} end }
    local getActivities = GC.Acquisitions.GetActivities
    GC.Acquisitions.GetActivities = function(...) walks = walks + 1 return getActivities(...) end
    helper.loadSell(GC)
    GC.SellBags.Scan = function()
      scans = scans + 1
      GC.SellState.bagStock = { { itemID = 42, positionKey = "commodity:42", quantity = 5, isCommodity = true, stacks = {} } }
    end
    GC.SellQuotes.driver = {
      isReady = function() return true end, keyInfo = function() return { isCommodity = true } end,
      send = function() end, item = function() return 111 end, itemLevels = function() return nil end,
      commodity = function() return 222 end, commodityLevels = function() return nil end,
    }
    return GC
  end

  after_each(function() _G.time, _G.GetTime, _G.C_AuctionHouse, _G.C_Timer = os.time, nil, nil, nil end)

  it("prices its own position again and composes nothing", function()
    load()
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions()
    local scansBefore, walksBefore = scans, walks
    now.value = 101
    GC.Sell.OnCommoditySearchResults(42)
    assert.equal(scansBefore, scans)
    assert.equal(walksBefore, walks)
    assert.equal(222, GC.SellState.positions[1].freshMarketUnit)
  end)

  it("composes whole when the bags moved since", function()
    load()
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions()
    local scansBefore = scans
    GC.Sell.OnBagsChanged()
    now.value = 101
    GC.Sell.OnCommoditySearchResults(42)
    assert.equal(scansBefore + 1, scans)
    assert.equal(222, GC.SellState.positions[1].freshMarketUnit)
  end)

  -- The client answers one QueryOwnedAuctions twice with the same list (probe on WoW: Forever,
  -- 2026-12-11), and each answer composed the tab whole. `lots` are the rows the client gives, a
  -- fresh copy each read as the client makes them.
  local function answers(lots)
    _G.C_AuctionHouse.GetOwnedAuctions = function()
      local copy = {}
      for i, lot in ipairs(lots) do
        copy[i] = { auctionID = lot.auctionID, quantity = lot.quantity, buyoutAmount = lot.buyoutAmount,
          status = lot.status or 0, timeLeftSeconds = lot.timeLeftSeconds, isCommodity = true,
          itemKey = { itemID = 42, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } }
      end
      return copy
    end
  end

  local function twoLots()
    return { { auctionID = 7, quantity = 3, buyoutAmount = 300, timeLeftSeconds = 3600 },
      { auctionID = 8, quantity = 2, buyoutAmount = 200, timeLeftSeconds = 3600 } }
  end

  it("composes once for the same owned list answered twice, and keeps its lots", function()
    load()
    answers(twoLots())
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    local scansBefore, lots = scans, GC.SellState.ownedLots
    assert.equal(2, #lots)
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore, scans)
    assert.equal(lots, GC.SellState.ownedLots)
    -- And the next price answer still only prices.
    GC.Sell.OnCommoditySearchResults(42)
    assert.equal(scansBefore, scans)
  end)

  it("composes again for the same list read more than a second after the one that made the lots", function()
    load()
    answers(twoLots())
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    local scansBefore, lots = scans, GC.SellState.ownedLots
    _G.GetTime = function() return now.value + 0.9 end
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore, scans)
    -- The window runs from the read that made the lots, not from the last read.
    _G.GetTime = function() return now.value + 1.5 end
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
    assert.are_not.equal(lots, GC.SellState.ownedLots)
  end)

  it("composes again when a lot in the second answer turned sold", function()
    load()
    local rows = twoLots()
    answers(rows)
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    local scansBefore = scans
    rows[2].status = GC.SellPositions.AUCTION_SOLD
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
    assert.equal(1, #GC.SellState.ownedLots)
    assert.equal(1, #GC.SellState.soldLots)
  end)

  it("composes again when units moved from one lot to another, the total the same", function()
    load()
    local rows = twoLots()
    answers(rows)
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    local scansBefore = scans
    rows[1].quantity, rows[2].quantity = 2, 3
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
    assert.equal(2, GC.SellState.ownedLots[1].quantity)
  end)

  it("composes again when the second answer leaves out a field a row had", function()
    load()
    local rows = twoLots()
    answers(rows)
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    assert.equal(3700, GC.SellState.ownedLots[2].expiresAt)
    local scansBefore = scans
    rows[2].timeLeftSeconds = nil
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
    assert.is_nil(GC.SellState.ownedLots[2].expiresAt)
  end)

  it("composes again for the same list when the bags moved between the two answers", function()
    load()
    answers(twoLots())
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    local scansBefore = scans
    GC.Sell.OnBagsChanged()
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
  end)

  it("reads the same list anew once a compose dropped a lot past its end", function()
    load()
    local rows = twoLots()
    rows[2].timeLeftSeconds = 1
    answers(rows)
    GC.Sell.Refresh(); GC.Sell.OnOwnedAuctions(true)
    -- A second on the clock that dates the lots, within the twin read's window on the other.
    now.value = 101
    _G.GetTime = function() return 100.5 end
    GC.Sell.RefreshListings()
    assert.equal(1, #GC.SellState.ownedLots)
    local scansBefore = scans
    -- The client still lists it, with its own time left: the read believes the list, as before.
    GC.Sell.OnOwnedAuctions(true)
    assert.equal(scansBefore + 1, scans)
    assert.equal(2, #GC.SellState.ownedLots)
  end)
end)
