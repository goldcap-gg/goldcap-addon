local helper = require("spec.spec_helper")

-- The owner's 220 lots (2026-12-11): a pass asked about 40 rows from the top, the next began a
-- minute later, and by then those 40 were owed a price again, so it took them again. The journal
-- had 56 checks of 40 items, and row 41 was never read.
describe("the pricing walk over a long MY LOTS", function()
  local GC, S, now

  before_each(function()
    now = 10000
    _G.time = function() return now end
    GC = { Sell = {} }
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadSell(GC)
    S = GC.SellState
    S.filterMode, S.positions = "listed", {}
    for i = 1, 220 do
      S.positions[i] = { positionKey = "commodity:" .. i, itemID = i, listedQty = 1, bagQty = 0 }
      S.rowPlaces["commodity:" .. i] = i
    end
    S.positions[221] = { positionKey = "commodity:221", itemID = 221, listedQty = 0, bagQty = 5 }
  end)
  after_each(function() _G.time = os.time end)

  local function price(from, to, age)
    for i = from, to do S.positions[i].displayMarketUnit, S.positions[i].quoteAge = 100, age end
  end

  it("asks about every lot in one pass, top to bottom", function()
    local queue = GC.SellWalk.Queue()
    assert.equal(220, #queue)
    for i, id in ipairs(queue) do assert.equal(i, id) end
  end)

  it("goes on down the list after a pass that was cut short", function()
    price(1, 40, 200)
    local queue = GC.SellWalk.Queue()
    assert.equal(220, #queue)
    assert.equal(41, queue[1])
    assert.equal(220, queue[180])
    assert.equal(1, queue[181])
  end)

  it("takes the oldest price past its use first, then the rest as drawn", function()
    price(1, 220, 60)
    price(100, 100, 130)
    price(200, 200, 500)
    local queue = GC.SellWalk.Queue()
    assert.same({ 200, 100, 1, 2 }, { queue[1], queue[2], queue[3], queue[4] })
  end)

  it("gives 'nothing listed' the age of its answer, not the front of every pass", function()
    price(1, 220, 200)
    S.positions[7].displayMarketUnit, S.positions[7].quoteAge = nil, nil
    S.emptyAnswers[7] = { at = now - 90, answered = true }
    assert.equal(7, GC.SellWalk.Queue()[220])
  end)

  it("keeps a read lot's verdict for fifteen minutes, and only one given this session", function()
    local skipped = { { positionKey = "commodity:1", reason = "no_fresh_price" }, { positionKey = "commodity:2", reason = "no_fresh_price" },
      { positionKey = "commodity:3", reason = "deposit" } }
    S.quotes[1], S.quotes[2] = { unit = 5, at = now - 300 }, { unit = 5, at = now - 300 }
    S.lotSections["commodity:1"] = "hold" -- 2 only has a price from the save
    local kept = GC.SellCompose.KeepVerdicts(skipped)
    assert.same({ "commodity:2", "commodity:3" }, { kept[1].positionKey, kept[2].positionKey })
    S.quotes[1].at = now - 901
    assert.equal(3, #GC.SellCompose.KeepVerdicts(skipped))
  end)

  it("keeps the cap on the posting deck", function()
    S.filterMode = "post"
    assert.equal(40, #GC.SellWalk.Queue())
    assert.equal(221, GC.SellWalk.Queue()[1])
  end)
end)
