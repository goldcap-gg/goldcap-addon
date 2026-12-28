local helper = require("spec.spec_helper")

-- Fixtures here are built by calling GC.SellPositions.Build (and, for the quote cache,
-- GC.QuoteCache.Set) wherever that is possible, rather than hand-writing position tables --
-- a fixture that drifts from what Build actually produces is how a green test ends up proving
-- nothing, and this project has shipped that exact failure twice already (once through a
-- fixture, once through a widget double). The two exceptions are called out at their use sites
-- below, with the structural reason a real Build() call cannot reach that case.
describe("PostQueue", function()
  local GC
  local context = { char = "A-R", region = "eu" }

  local function batch(id, source, qty, total, at, itemID, positionKey)
    return { id = id, source = source, itemID = itemID or 42, positionKey = positionKey,
      remainingQty = qty, remainingTotal = total, acquiredAt = at,
      character = context.char, region = context.region }
  end

  local function stock(positionKey, itemID, itemName, quantity)
    return { positionKey = positionKey, itemID = itemID, itemName = itemName, quantity = quantity }
  end

  local function setQuote(quotes, itemID, unit, now)
    GC.QuoteCache.Set(quotes, itemID, unit, now or 10)
  end

  local function build(args)
    args = args or {}
    args.acquisitions = args.acquisitions or {}
    args.ownedLots = args.ownedLots or {}
    args.bagStock = args.bagStock or {}
    args.quotes = args.quotes or {}
    args.statsByItemID = args.statsByItemID or {}
    args.context = args.context or context
    args.now = args.now or 10
    return GC.SellPositions.Build(args)
  end

  local function findPosition(positions, positionKey)
    for _, position in ipairs(positions) do
      if position.positionKey == positionKey then return position end
    end
    return nil
  end

  local function findEntry(entries, positionKey)
    for _, entry in ipairs(entries) do
      if entry.positionKey == positionKey then return entry end
    end
    return nil
  end

  local function findSkip(skipped, positionKey)
    for _, skip in ipairs(skipped) do
      if skip.positionKey == positionKey then return skip end
    end
    return nil
  end

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    GC = helper.loadModule("Core/Flips.lua", GC)
    GC = helper.loadModule("Core/QuoteCache.lua", GC)
    GC = helper.loadModule("Core/SellPositions.lua", GC)
    GC = helper.loadModule("Core/PostQueue.lua", GC)
  end)

  -- Three plain bag-stock positions (no acquisitions, no listings): the simplest shape that
  -- reaches SellPositions' `elseif positive(bagQty) and fresh` recommendation branch, which
  -- always yields mode="match" with belowCost=false (no paidUnit means no breakeven), so
  -- value/order is the only thing under test here.
  --
  -- The quotes are whole silver and no ceiling reaches this branch, so the recommendation is
  -- the quote itself and each position's value is exactly unit * bagQty -- no rounding step
  -- between the number written here and the number asserted below.
  local function threeOrderedPositions(quotes)
    local positions = build({
      bagStock = {
        stock("commodity:1", 1, "Ore One", 4),  -- unit 10000 * qty 4 = 40000
        stock("commodity:2", 2, "Ore Two", 4),  -- unit 10000 * qty 4 = 40000 (ties with commodity:1)
        stock("commodity:3", 3, "Ore Three", 1), -- unit 50000 * qty 1 = 50000 (highest)
      },
      quotes = quotes,
    })
    return positions
  end

  it("orders included entries by value (unitPrice * bagQty) descending", function()
    local quotes = {}
    setQuote(quotes, 1, 10000, 10)
    setQuote(quotes, 2, 10000, 10)
    setQuote(quotes, 3, 50000, 10)
    local positions = threeOrderedPositions(quotes)

    local entries, skipped = GC.PostQueue.Build(positions)

    assert.equal(0, #skipped)
    assert.equal(3, #entries)
    assert.same({ "commodity:3", "commodity:1", "commodity:2" }, {
      entries[1].positionKey, entries[2].positionKey, entries[3].positionKey,
    })
    assert.equal(50000, entries[1].value)
    assert.equal(40000, entries[2].value)
    assert.equal(40000, entries[3].value)
  end)

  -- Ties are broken by positionKey ascending. commodity:1 and commodity:2 tie at value 40000
  -- above; commodity:1 must sort first regardless of what order the caller handed the
  -- positions over in, and regardless of how many times the same inputs are rebuilt.
  it("is stable: ties break by positionKey ascending, independent of input order or rebuild", function()
    local quotes = {}
    setQuote(quotes, 1, 10100, 10)
    setQuote(quotes, 2, 10100, 10)
    setQuote(quotes, 3, 50100, 10)
    local first = threeOrderedPositions(quotes)

    -- Same objects, deliberately handed over in a different array order.
    local shuffled = { first[3], first[1], first[2] }
    local shuffledEntries = GC.PostQueue.Build(shuffled)

    -- A completely independent SellPositions.Build() call from the same inputs.
    local secondQuotes = {}
    setQuote(secondQuotes, 1, 10100, 10)
    setQuote(secondQuotes, 2, 10100, 10)
    setQuote(secondQuotes, 3, 50100, 10)
    local second = threeOrderedPositions(secondQuotes)
    local secondEntries = GC.PostQueue.Build(second)

    local firstEntries = GC.PostQueue.Build(first)
    local function keys(entries)
      local out = {}
      for i, entry in ipairs(entries) do out[i] = entry.positionKey end
      return out
    end
    assert.same(keys(firstEntries), keys(shuffledEntries))
    assert.same(keys(firstEntries), keys(secondEntries))
  end)

  it("skips a position with no fresh quote, reason no_fresh_price, and excludes it from entries", function()
    local positions = build({
      bagStock = { stock("commodity:4", 4, "Undated Herb", 5) },
      -- No quote set at all for itemID 4: freshMarketUnit stays nil.
    })

    local entries, skipped = GC.PostQueue.Build(positions)

    assert.is_nil(findEntry(entries, "commodity:4"))
    local skip = findSkip(skipped, "commodity:4")
    assert.is_table(skip)
    assert.equal(4, skip.itemID)
    assert.equal("Undated Herb", skip.itemName)
    assert.equal("no_fresh_price", skip.reason)
  end)

  -- WoW: Forever (opts.nobodyElse, GC.Sell._QueueOpts): the auction house answered that nobody has
  -- one up. A player on Discord, 2026-12-20: seven green pieces with a suffix, every one held back as
  -- "needs a fresh price", however often REFRESH asked.
  describe("an item nobody else has up", function()
    local function lone()
      return build({
        bagStock = { stock("commodity:4", 4, "Undated Herb", 5) },
        statsByItemID = { [4] = { mv = 5000 } },
      })
    end

    it("joins the queue at GoldCap's own price once the auction house said so", function()
      local positions = lone()
      local position = findPosition(positions, "commodity:4")
      assert.is_nil(position.freshMarketUnit)
      assert.is_true(position.postRecommendation.unit > 0)
      local entries = GC.PostQueue.Build(positions, { nobodyElse = function(p) return p.itemID == 4 end })
      local entry = findEntry(entries, "commodity:4")
      assert.is_table(entry)
      assert.equal(position.postRecommendation.unit, entry.unitPrice)
    end)

    it("is held back as before without that answer, and on retail, which passes none", function()
      local _, skipped = GC.PostQueue.Build(lone(), { nobodyElse = function() return false end })
      assert.equal("no_fresh_price", findSkip(skipped, "commodity:4").reason)
      _, skipped = GC.PostQueue.Build(lone())
      assert.equal("no_fresh_price", findSkip(skipped, "commodity:4").reason)
    end)

    -- A group's floor is held against the live market; with none there is nothing to hold it against,
    -- and the post is raised to the floor anyway (GC.Flips.RecommendPost). Set by hand: a followed
    -- group's rule comes from Core/GroupRules.lua, which this file does not load.
    it("is not held under a group's floor it has no market to be under", function()
      local positions = lone()
      findPosition(positions, "commodity:4").rule = { floorUnit = 9000 }
      local entries = GC.PostQueue.Build(positions, { nobodyElse = function() return true end })
      assert.is_table(findEntry(entries, "commodity:4"))
    end)
  end)

  it("skips a position whose recommendation is below breakeven, reason below_breakeven", function()
    local quotes = {}
    -- Part 0 (silver-grid fix): a 100c/unit ask is exactly one silver, so the undercut candidate
    -- clamps to the grid floor (100c), not the pre-fix 99c.
    setQuote(quotes, 50, 100, 10) -- fresh ask 100c/unit -> match candidate 100c/unit (grid floor)
    local positions = build({
      -- Paid 200c/unit; breakeven = ceil(200/0.95) = 211c, well above the 100c candidate.
      acquisitions = { batch("acq:1", "goldcap", 5, 1000, 1, 50, "commodity:50") },
      bagStock = { stock("commodity:50", 50, "Overpaid Widget", 5) },
      quotes = quotes,
    })

    local position = findPosition(positions, "commodity:50")
    assert.equal("COMPLETE", position.coverage)
    -- What PostQueue actually reads to decide this.
    assert.is_true(position.postRecommendation.belowCost)

    local entries, skipped = GC.PostQueue.Build(positions)

    assert.is_nil(findEntry(entries, "commodity:50"))
    local skip = findSkip(skipped, "commodity:50")
    assert.is_table(skip)
    assert.equal("below_breakeven", skip.reason)
  end)

  -- The defect this module shipped with: a position that is COMPLETE-covered, ALREADY PARTLY
  -- LISTED, and still holds bag stock (bought 200, posted 100, 100 still in the bags) gets a
  -- RepostAdvice-shaped `recommendation` from SellPositions ({action, reason, rec}, no top-level
  -- `.unit`). Reading `recommendation.unit` there finds nothing and reports `no_fresh_price`,
  -- even though the row's own Post button posts the 100 bag units fine (BuildPostPlan never
  -- reads `recommendation` at all). `postRecommendation` answers "what would I post the bags
  -- at" independently of the repost question, and this is what actually fixes it.
  it("includes a position that is COMPLETE-covered, already partly listed, AND holds bag stock", function()
    local quotes = {}
    setQuote(quotes, 90, 20000, 10)
    local positions = build({
      acquisitions = { batch("acq:1", "goldcap", 200, 2000000, 1, 90, "commodity:90") },
      ownedLots = { { itemID = 90, positionKey = "commodity:90", quantity = 100,
        unitPrice = 15000, auctionID = 1, firstSeenAt = 1 } },
      bagStock = { stock("commodity:90", 90, "Partly Listed Ore", 100) },
      quotes = quotes,
    })

    local position = findPosition(positions, "commodity:90")
    assert.equal("COMPLETE", position.coverage)
    assert.is_true(position.listedQty > 0)
    assert.equal(100, position.bagQty)
    -- The bug, isolated: recommendation has no price to copy.
    assert.is_nil(position.recommendation.unit)
    -- The fix: postRecommendation does.
    assert.is_not_nil(position.postRecommendation)
    assert.is_true(position.postRecommendation.unit > 0)

    local entries, skipped = GC.PostQueue.Build(positions)

    assert.is_nil(findSkip(skipped, "commodity:90"))
    local entry = findEntry(entries, "commodity:90")
    assert.is_table(entry)
    assert.equal(position.postRecommendation.unit, entry.unitPrice)
    assert.equal(100, entry.bagQty)
  end)

  it("never posts an unresolved position -- absent from the queue Build() actually produces", function()
    -- Real SellPositions.Build() output: two acquisition batches carry distinct, proven
    -- position keys for itemID 5 (making the variant genuinely ambiguous), and a third batch
    -- for the same itemID carries no key at all, so it cannot be resolved and is filed as an
    -- unresolved repair row instead of a normal position.
    local positions = build({
      acquisitions = {
        batch("acq:a", "goldcap", 3, 300, 1, 5, "item:5:1:0:0"),
        batch("acq:b", "goldcap", 2, 200, 1, 5, "item:5:2:0:0"),
        batch("acq:c", "goldcap", 1, 100, 1, 5, nil),
      },
    })

    local sawUnresolved = false
    for _, position in ipairs(positions) do
      if position.itemID == 5 and position.unresolved then sawUnresolved = true end
    end
    assert.is_true(sawUnresolved)

    local entries, skipped = GC.PostQueue.Build(positions)
    for _, entry in ipairs(entries) do assert.is_not.equal(5, entry.itemID) end
    for _, skip in ipairs(skipped) do assert.is_not.equal(5, skip.itemID) end
  end)

  -- SellPositions.Build never produces a position that is BOTH `unresolved` and carries a
  -- postable `bagQty` -- bag stock only ever joins a position through a positionKey a
  -- classifier already resolved (see Core/BagStock.lua's own comment on `classify = nil`),
  -- while an unresolved row exists ONLY because no positionKey could be resolved at all. Those
  -- two facts are structurally exclusive, so the only way to prove the `unresolved` FLAG ITSELF
  -- (as opposed to the bagQty gate alone) is what excludes a position is to take a real,
  -- otherwise-fully-qualifying Build() position and add the flag SellPositions.BuildPostPlan
  -- already treats as disqualifying. This is the one fixture in this file that cannot be
  -- produced by Build() alone.
  it("excludes a position flagged unresolved even when it would otherwise qualify", function()
    local quotes = {}
    setQuote(quotes, 1, 51, 10)
    local positions = build({
      bagStock = { stock("commodity:1", 1, "Ore One", 4) },
      quotes = quotes,
    })
    local qualifying = findPosition(positions, "commodity:1")
    local baselineEntries, baselineSkipped = GC.PostQueue.Build({ qualifying })
    assert.equal(1, #baselineEntries)
    assert.equal(0, #baselineSkipped)

    local clone = {}
    for key, value in pairs(qualifying) do clone[key] = value end
    clone.unresolved = true

    local entries, skipped = GC.PostQueue.Build({ clone })
    assert.equal(0, #entries)
    assert.equal(1, #skipped)
    assert.equal("unresolved_identity", skipped[1].reason)
  end)

  -- A fully real Build() position: two acquisition batches whose combined quantity overflows
  -- MAX_EXACT flip SellPositions' own `position.invalid`, while a separate bagStock entry for
  -- the same key still supplies a positive bagQty and a fresh quote still resolves. This proves
  -- `invalid` alone -- not missing price, not bagQty -- is what excludes it.
  it("excludes an invalid position (SellPositions' own accounting overflowed)", function()
    local huge = 9007199254740991
    local quotes = {}
    setQuote(quotes, 60, 51, 10)
    local positions = build({
      acquisitions = {
        batch("acq:a", "goldcap", huge, 1, 1, 60, "commodity:60"),
        batch("acq:b", "goldcap", huge, 1, 1, 60, "commodity:60"),
      },
      bagStock = { stock("commodity:60", 60, "Overflowed Reagent", 10) },
      quotes = quotes,
    })
    local position = findPosition(positions, "commodity:60")
    assert.is_true(position.invalid)
    assert.equal(10, position.bagQty)
    assert.is_not_nil(position.freshMarketUnit)

    local entries, skipped = GC.PostQueue.Build(positions)
    assert.is_nil(findEntry(entries, "commodity:60"))
    local skip = findSkip(skipped, "commodity:60")
    assert.is_table(skip)
    assert.equal("unresolved_identity", skip.reason)
  end)

  it("leaves bagQty == 0 absent from both lists -- nothing to post, nothing to explain", function()
    local quotes = {}
    setQuote(quotes, 6, 51, 10)
    local positions = build({
      -- Cost basis and a fresh quote, but no bag stock at all: bagQty stays 0.
      acquisitions = { batch("acq:1", "goldcap", 3, 300, 1, 6, "commodity:6") },
      quotes = quotes,
    })
    local position = findPosition(positions, "commodity:6")
    assert.equal(0, position.bagQty)

    local entries, skipped = GC.PostQueue.Build(positions)
    assert.is_nil(findEntry(entries, "commodity:6"))
    assert.is_nil(findSkip(skipped, "commodity:6"))
  end)

  it("copies unitPrice from the position's own postRecommendation.unit, never recomputing it", function()
    local quotes = {}
    setQuote(quotes, 1, 10100, 10)
    setQuote(quotes, 2, 10100, 10)
    setQuote(quotes, 3, 50100, 10)
    local positions = threeOrderedPositions(quotes)

    local entries = GC.PostQueue.Build(positions)
    assert.is_true(#entries > 0)
    for _, entry in ipairs(entries) do
      local position = findPosition(positions, entry.positionKey)
      assert.equal(position.postRecommendation.unit, entry.unitPrice)
    end
  end)

  it("Without returns a new array minus the given entry, leaving the original untouched", function()
    local quotes = {}
    setQuote(quotes, 1, 10100, 10)
    setQuote(quotes, 2, 10100, 10)
    setQuote(quotes, 3, 50100, 10)
    local positions = threeOrderedPositions(quotes)
    local entries = GC.PostQueue.Build(positions)
    assert.equal(3, #entries)
    local originalFirstKey = entries[1].positionKey

    local result = GC.PostQueue.Without(entries, originalFirstKey)

    assert.is_not.equal(entries, result)
    assert.equal(2, #result)
    assert.is_nil(findEntry(result, originalFirstKey))
    -- The input array itself must be completely unaffected by the call.
    assert.equal(3, #entries)
    assert.equal(originalFirstKey, entries[1].positionKey)
  end)

  -- unitPrice and bagQty are each individually well within MAX_EXACT, but their product is not
  -- -- this is PostQueue's OWN arithmetic overflowing (unitPrice * bagQty), a different failure
  -- from SellPositions' internal `invalid` flag tested above. Built via Build() with a
  -- deliberately unrealistic bag quantity, the same technique BagStock's own overflow spec uses.
  it("skips a position whose value overflows exact-integer arithmetic, rather than clamping it", function()
    local quotes = {}
    setQuote(quotes, 7, 100000001, 10) -- match candidate, on the grid: 100000000
    local positions = build({
      bagStock = { stock("commodity:7", 7, "Absurd Stack", 100000000) },
      quotes = quotes,
    })
    local position = findPosition(positions, "commodity:7")
    assert.equal(100000000, position.postRecommendation.unit)
    assert.equal(100000000, position.bagQty)

    local entries, skipped = GC.PostQueue.Build(positions)
    assert.is_nil(findEntry(entries, "commodity:7"))
    local skip = findSkip(skipped, "commodity:7")
    assert.is_table(skip)
    assert.equal("unresolved_identity", skip.reason)
  end)
  -- A normal item posts ONE stack (PostItem pins a single ItemLocation), so a position holding
  -- five stacks of twenty is worth twenty units to the next click, not a hundred. The queue used
  -- to rank on the bag sum and put that position at the top of a list it could not deliver.
  it("[S11] ranks on what one click lists, not on the whole bag total", function()
    GC = helper.loadModule("Core/BagStock.lua", GC)
    local quotes = {}
    setQuote(quotes, 1, 10000, 10)
    setQuote(quotes, 2, 10000, 10)
    local positions = build({
      bagStock = {
        -- 100 units in the bags, but the largest stack is 20: 200000, not 1000000.
        { positionKey = "item:1:100:0:0", itemID = 1, itemName = "Blade", quantity = 100,
          isCommodity = false, stacks = { { bag = 0, slot = 1, quantity = 20 },
            { bag = 0, slot = 2, quantity = 20 }, { bag = 0, slot = 3, quantity = 20 },
            { bag = 0, slot = 4, quantity = 20 }, { bag = 0, slot = 5, quantity = 20 } } },
        -- A commodity aggregates: the whole pool is one postable quantity.
        { positionKey = "commodity:2", itemID = 2, itemName = "Ore", quantity = 30,
          isCommodity = true, stacks = { { bag = 0, slot = 6, quantity = 30 } } },
      },
      quotes = quotes,
    })
    local entries = GC.PostQueue.Build(positions)
    local blade = findEntry(entries, "item:1:100:0:0")
    local ore = findEntry(entries, "commodity:2")
    assert.equal(20, blade.postableQty)
    assert.equal(200000, blade.value)
    assert.equal(100, blade.bagQty) -- still honest about what is held
    assert.equal(30, ore.postableQty)
    assert.equal(300000, ore.value)
    -- ...and the commodity outranks the item, which the bag-sum ordering had backwards.
    assert.equal("commodity:2", entries[1].positionKey)
  end)

  it("holds back, in WoW: Forever, what a vendor pays at least as much for", function()
    local quotes = {}
    setQuote(quotes, 1, 51, 10)
    local positions = build({
      bagStock = { stock("commodity:1", 1, "Ore One", 4) },
      quotes = quotes,
    })
    local U = positions[1].postRecommendation.unit

    local entries, skipped = GC.PostQueue.Build(positions, { vendorUnit = function() return U end })
    assert.same({}, entries)
    assert.equal("below_vendor", skipped[1].reason)
    entries = GC.PostQueue.Build(positions, { vendorUnit = function() return math.floor(U * 0.95) - 1 end })
    assert.equal(1, #entries)
    entries = GC.PostQueue.Build(positions, { vendorUnit = function() return nil end })
    assert.equal(1, #entries)
  end)

  -- WoW: Forever (2026-11-06): a post whose gain over a vendor, after the 5% cut, does not cover
  -- the deposit it puts up is a bet that wins less than it stakes (the tooltip's verdict).
  describe("in WoW: Forever, weighing the deposit a post puts up", function()
    local function wolfMeat()
      local quotes = {}
      setQuote(quotes, 2672, 35, 10)
      return build({ bagStock = { stock("commodity:2672", 2672, "Stringy Wolf Meat", 7) }, quotes = quotes })
    end

    it("holds back a post whose gain over a vendor is no more than its deposit", function()
      local positions = wolfMeat()
      local U = positions[1].postRecommendation.unit
      local gain = math.floor(U * 7 * 0.95) - 4 * 7
      local asked = {}
      local function depositOf(amount)
        return function(position, quantity)
          asked[#asked + 1] = { position.positionKey, quantity }
          return amount
        end
      end
      local vendor = function() return 4 end
      local entries, skipped = GC.PostQueue.Build(positions, { vendorUnit = vendor, depositFor = depositOf(gain) })
      assert.same({}, entries)
      assert.equal("below_deposit", skipped[1].reason)
      assert.same({ "commodity:2672", 7 }, asked[1])
      entries = GC.PostQueue.Build(positions, { vendorUnit = vendor, depositFor = depositOf(gain - 1) })
      assert.equal(1, #entries)
      -- The seven at 35c and the 99c deposit the owner's save shows: worth it, so it goes.
      entries = GC.PostQueue.Build(positions, { vendorUnit = vendor, depositFor = depositOf(99) })
      assert.equal(1, #entries)
    end)

    it("weighs the deposit for the quantity one Post sends", function()
      local positions = wolfMeat()
      local asked
      GC.PostQueue.Build(positions, { quantities = { ["commodity:2672"] = 2 },
        depositFor = function(_, quantity) asked = quantity return 0 end })
      assert.equal(2, asked)
    end)

    it("holds nothing on a deposit the client does not quote, or with no weighing at all", function()
      local positions = wolfMeat()
      assert.equal(1, #GC.PostQueue.Build(positions, { depositFor = function() return nil end }))
      assert.equal(1, #GC.PostQueue.Build(positions, {}))
      assert.equal(1, #GC.PostQueue.Build(positions))
    end)

    it("says a vendor pays more before it weighs the deposit", function()
      local positions = wolfMeat()
      local U = positions[1].postRecommendation.unit
      local _, skipped = GC.PostQueue.Build(positions, { vendorUnit = function() return U end,
        depositFor = function() return 1000000 end })
      assert.equal("below_vendor", skipped[1].reason)
    end)
  end)

  describe("on WoW: Forever (minimumProfit, returnHold)", function()
    local function pair()
      local quotes = {}
      setQuote(quotes, 2672, 30, 10)
      return build({ bagStock = { stock("commodity:2672", 2672, "Stringy Wolf Meat", 2) }, quotes = quotes })
    end
    local function net(position)
      local value = position.postRecommendation.unit * 2
      return value - math.ceil(value / 20)
    end
    local function reasonFor(opts)
      local entries, skipped = GC.PostQueue.Build(pair(), opts)
      return entries[1] and "queued" or skipped[1].reason
    end

    it("holds a post that earns under the minimum", function()
      local n = net(pair()[1])
      local function with(deposit, minimum)
        return reasonFor({ minimumProfit = minimum, depositFor = function() return deposit end })
      end
      assert.equal("queued", with(n - 20, 20))
      assert.equal("low_profit", with(n - 19, 20))
      assert.equal("below_deposit", with(n, 20))
      assert.equal("queued", with(nil, 20))
      assert.equal("queued", with(n - 19, 0))
    end)

    -- A slow item's post comes back unsold several times for each time it sells, and every one
    -- of those loses its deposit: the gain has to cover them all, not one.
    it("asks a slow seller's gain to cover the deposits lost before it sells", function()
      local positions = pair()
      local n = net(positions[1])
      local function with(perDay, deposit)
        positions[1].pacePerDay = perDay
        local entries, skipped = GC.PostQueue.Build(positions, { depositFor = function() return deposit end })
        return entries[1] and "queued" or skipped[1].reason
      end
      local d = math.floor(n / 8) -- 8 deposits fit in the gain, 9 do not
      assert.is_true(d >= 2)
      -- No pace known, or a busy item: one deposit, as before.
      assert.equal("queued", with(nil, n - 1))
      assert.equal("below_deposit", with(nil, n))
      assert.equal("queued", with(300, n - 1))
      -- Under 1 a day: 8 unsold posts for each sale.
      assert.equal("below_deposit", with(0.5, d + 1))
      assert.equal("queued", with(0.5, math.floor((n - 1) / 8)))
      -- 1-3 a day 4, 3-10 a day 3, 10-30 a day 2, 30-300 a day one and a half.
      assert.equal("below_deposit", with(2, math.ceil(n / 4)))
      assert.equal("queued", with(2, math.floor((n - 1) / 4)))
      assert.equal("below_deposit", with(5, math.ceil(n / 3)))
      assert.equal("queued", with(5, math.floor((n - 1) / 3)))
      assert.equal("below_deposit", with(20, math.ceil(n / 2)))
      assert.equal("queued", with(20, math.floor((n - 1) / 2)))
      assert.equal("below_deposit", with(100, math.ceil(n * 2 / 3)))
      assert.equal("queued", with(100, math.floor((n - 1) * 2 / 3)))
    end)

    it("holds an item that keeps coming back", function()
      local positions = pair()
      local function with(rounds, opts, rule)
        positions[1].returnRounds, positions[1].rule = rounds, rule
        local entries, skipped = GC.PostQueue.Build(positions, opts)
        return entries[1] and "queued" or skipped[1].reason
      end
      assert.equal("keeps_returning", with(3, { returnHold = 3 }))
      assert.equal("queued", with(2, { returnHold = 3 }))
      assert.equal("queued", with(3, { returnHold = 3 }, { play = "flip" }))
      assert.equal("queued", with(3, {}))
    end)

    -- The mouse wheel over SELL's posting bar posts what only keeps coming back, so it has to be told
    -- when the same post would lose money as well.
    it("says what else holds an item that keeps coming back", function()
      local positions = pair()
      local n = net(positions[1])
      positions[1].returnRounds = 3
      local function with(deposit, minimum, quantity)
        local entries, skipped = GC.PostQueue.Build(positions, { returnHold = 3, minimumProfit = minimum,
          depositFor = function() return deposit end, quantities = { ["commodity:2672"] = quantity } })
        assert.equal(0, #entries)
        assert.equal("keeps_returning", skipped[1].reason)
        return skipped[1].also
      end
      assert.is_nil(with(1))
      assert.equal("below_deposit", with(n))
      assert.equal("low_profit", with(n - 19, 20))
    end)

    it("says how much it earns under", function()
      local view = { Sell = {} }
      helper.loadModule("Core/QuoteCache.lua", view)
      helper.loadModule("Core/ForeverDeals.lua", view)
      helper.loadSell(view)
      view.db = { settings = { sniper = {} } }
      assert.equal(20, view.Sell.MinimumProfit("commodity:2589"))
      assert.equal("Earns under 20|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t",
        view.SellUI.fmt.skipText({ reason = "low_profit", positionKey = "commodity:2589" })) -- "20c" in the Sell view's coins
      assert.equal("Keeps coming back", view.SellUI.fmt.skipText({ reason = "keeps_returning" }))
    end)

    -- A commodity is held to COMMODITIES' minimum, an item to ITEMS', in the queue and in the words.
    it("holds each position to its own board's minimum, and names that minimum", function()
      local view = { Sell = {} }
      helper.loadModule("Core/QuoteCache.lua", view)
      helper.loadModule("Core/ForeverDeals.lua", view)
      helper.loadSell(view)
      view.db = { settings = { sniper = {
        foreverCommodityMinimumProfitCopper = 20, foreverMinimumProfitCopper = 4000 } } }
      assert.equal(20, view.Sell.MinimumProfit("commodity:2589"))
      assert.equal(4000, view.Sell.MinimumProfit("item:2589:0:0:0"))
      -- Not known to be either: COMMODITIES', as a Deals row.
      assert.equal(20, view.Sell.MinimumProfit(nil))
      local quotes = {}
      setQuote(quotes, 2672, 30, 10)
      setQuote(quotes, 4306, 3000, 10)
      local positions = build({ bagStock = { stock("commodity:2672", 2672, "Stringy Wolf Meat", 2),
        stock("item:4306:0:0:0", 4306, "Silk Cloth", 1) }, quotes = quotes })
      -- Each post earns exactly 10s after the cut and its deposit: over 20c, under 40s.
      local opts = { minimumProfit = function(p) return view.Sell.MinimumProfit(p.positionKey) end,
        depositFor = function(p, qty)
          local value = p.postRecommendation.unit * qty
          return value - math.ceil(value / 20) - 1000
        end }
      local entries, skipped = GC.PostQueue.Build(positions, opts)
      assert.is_not_nil(findEntry(entries, "commodity:2672"))
      local held = findSkip(skipped, "item:4306:0:0:0")
      assert.equal("low_profit", held.reason)
      assert.equal("Earns under 40|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
        view.SellUI.fmt.skipText(held))
      -- The queue the Sell tab builds asks the same, position by position.
      view.ForeverScan = { Enabled = function() return true end }
      local minimum = view.Sell._QueueOpts().minimumProfit
      assert.equal(20, minimum({ positionKey = "commodity:2672" }))
      assert.equal(4000, minimum({ positionKey = "item:4306:0:0:0" }))
    end)
  end)

  -- The selling list (owner, 2026-10-09): POST and the post-next key list only what the player
  -- marked for selling. What Deals bought and the player still holds counts as marked until they
  -- say otherwise; the player's own choice, either way, wins and is kept per position.
  -- How many (the Sell tab's quantity box): the queue lists, and values, what each Post sends.
  it("lists and values the quantity the seller asked one Post for, never more than there is", function()
    local quotes = {}
    setQuote(quotes, 1, 10000, 10)
    local positions = build({ bagStock = { stock("commodity:1", 1, "Ore One", 4) }, quotes = quotes })
    local entries = GC.PostQueue.Build(positions, { quantities = { ["commodity:1"] = 2 } })
    assert.equal(2, entries[1].postableQty)
    assert.equal(entries[1].unitPrice * 2, entries[1].value)
    assert.equal(4, GC.PostQueue.Build(positions, { quantities = { ["commodity:1"] = 9 } })[1].postableQty)
  end)

  describe("the selling list", function()
    local function twoOres(acquisitions)
      local quotes = {}
      setQuote(quotes, 1, 10000, 10)
      setQuote(quotes, 2, 10000, 10)
      return build({
        acquisitions = acquisitions,
        bagStock = { stock("commodity:1", 1, "Ore One", 4), stock("commodity:2", 2, "Ore Two", 4) },
        quotes = quotes,
      })
    end

    it("lists only what is marked, and holds back nothing on behalf of the rest", function()
      local entries, skipped, notSelling = GC.PostQueue.Build(twoOres(), { marks = { ["commodity:1"] = true } })
      assert.equal(1, #entries)
      assert.equal("commodity:1", entries[1].positionKey)
      assert.same({}, skipped)
      assert.equal(1, #notSelling)
      assert.equal("commodity:2", notSelling[1].positionKey)
      assert.is_nil(notSelling[1].reason) -- it could go up; the player has not chosen it
    end)

    -- Its row still has its own Post, so its row still has to say why that would not go up.
    it("keeps the reason an unmarked item would be held back for, without holding it back", function()
      local positions = build({ bagStock = { stock("commodity:1", 1, "Ore One", 4) } }) -- no quote
      local entries, skipped, notSelling = GC.PostQueue.Build(positions, { marks = {} })
      assert.same({}, entries)
      assert.same({}, skipped)
      assert.equal("no_fresh_price", notSelling[1].reason)
    end)

    it("counts what Deals bought as selling, until the player unmarks it", function()
      -- Bought at half the market, so posting it is no loss.
      local positions = twoOres({ batch("b1", "goldcap", 4, 20000, 5, 1, "commodity:1") })
      assert.is_true(GC.PostQueue.Selling(findPosition(positions, "commodity:1"), {}))
      local entries = GC.PostQueue.Build(positions, { marks = {} })
      assert.equal(1, #entries)
      assert.equal("commodity:1", entries[1].positionKey)
      entries = GC.PostQueue.Build(positions, { marks = { ["commodity:1"] = false } })
      assert.same({}, entries)
    end)

    -- The BUY tab's runs are shopping lists -- what a craft still needs -- and a merchant sells
    -- thread as readily as anything: selling those by default would post the reagents a player
    -- just bought to use. Only the Deals board's purchases are bought to sell again.
    it("does not count the BUY tab's shopping, a vendor's goods or an outside purchase as selling", function()
      for _, source in ipairs({ "goldcap_buy", "vendor", "auction_house", "manual" }) do
        local positions = twoOres({ batch("b1", source, 4, 40000, 5, 1, "commodity:1") })
        assert.is_false(GC.PostQueue.Selling(findPosition(positions, "commodity:1"), {}), source)
      end
    end)

    it("keeps a choice per position: one caged pet marked is not every pet", function()
      local marks = { ["item:82800:25:0:1155"] = true }
      assert.is_true(GC.PostQueue.Selling({ positionKey = "item:82800:25:0:1155", itemID = 82800 }, marks))
      assert.is_false(GC.PostQueue.Selling({ positionKey = "item:82800:25:0:2526", itemID = 82800 }, marks))
    end)
  end)

  -- The Sell tab's GROUPS row (owner, 2026-10-25: post one group, the way TSM posts a group): the
  -- queue holds the picked group's items alone, and picking the group is the choice to sell them,
  -- so each is on POST's walk unless the player unmarked it.
  describe("with a group picked", function()
    local function threeOres()
      local quotes = {}
      for id = 1, 3 do setQuote(quotes, id, 10000, 10) end
      return build({
        bagStock = { stock("commodity:1", 1, "Ore One", 4), stock("commodity:2", 2, "Ore Two", 4),
          stock("commodity:3", 3, "Ore Three", 4) },
        quotes = quotes,
      })
    end
    local GROUP_OF = { ["commodity:1"] = "ores", ["commodity:2"] = "ores", ["commodity:3"] = "herbs" }
    local function inOres(key) return GROUP_OF[key] == "ores" end

    it("queues the group's items alone, each selling unless the player unmarked it", function()
      local entries, skipped, notSelling = GC.PostQueue.Build(threeOres(),
        { marks = { ["commodity:2"] = false }, group = "ores", inGroup = inOres })
      assert.equal(1, #entries)
      assert.equal("commodity:1", entries[1].positionKey) -- no choice of its own: the group's
      assert.same({}, skipped)
      assert.equal(1, #notSelling)
      assert.equal("commodity:2", notSelling[1].positionKey) -- unmarked: the player's choice wins
      -- Ore Three is in no list: its row is not on the deck.
      for _, list in ipairs({ entries, skipped, notSelling }) do
        assert.is_nil(findEntry(list, "commodity:3"))
      end
    end)

    it("leaves the selling list as it was with no group picked", function()
      local marks = { ["commodity:1"] = true }
      assert.same({ GC.PostQueue.Build(threeOres(), { marks = marks }) },
        { GC.PostQueue.Build(threeOres(), { marks = marks, inGroup = inOres }) })
      assert.is_false(GC.PostQueue.Selling(findPosition(threeOres(), "commodity:2"), {}))
      assert.is_true(GC.PostQueue.Selling(findPosition(threeOres(), "commodity:2"), {}, true))
      assert.is_false(GC.PostQueue.Selling(findPosition(threeOres(), "commodity:2"), { ["commodity:2"] = false }, true))
    end)
  end)

  it("is unchanged without options", function()
    local quotes = {}
    setQuote(quotes, 1, 51, 10)
    local positions = build({
      bagStock = { stock("commodity:1", 1, "Ore One", 4) },
      quotes = quotes,
    })
    assert.same({ GC.PostQueue.Build(positions) }, { GC.PostQueue.Build(positions, nil) })
  end)
end)
