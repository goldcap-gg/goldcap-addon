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

  -- The tab opens on TO POST, so after a /reload the pass is already built there, capped, when the
  -- player goes to MY LOTS: the owner's screen read "Pricing 9/40" over 214 lots (2026-12-11).
  describe("opened while a pass from the posting deck runs", function()
    local function begunOnPost(fullPass)
      S.filterMode = "post"
      S.refresh.queue, S.refresh.index, S.refresh.phase = GC.SellWalk.Queue(), 9, "waiting_result"
      S.refresh.fullPass, S.refresh.lots = fullPass, false
      S.filterMode = "listed"
    end

    it("takes every lot into that pass, once, and leaves what it asked alone", function()
      begunOnPost(true)
      local asked = { unpack(S.refresh.queue, 1, 9) }
      GC.SellWalk.Follow(S.positions)
      assert.equal(221, #S.refresh.queue)
      assert.same(asked, { unpack(S.refresh.queue, 1, 9) })
      local seen = {}
      for _, id in ipairs(S.refresh.queue) do
        assert.is_nil(seen[id])
        seen[id] = true
      end
      local done, total = S.refresh.deckProgress()
      assert.same({ 8, 220 }, { done, total }) -- the ninth is the stock in the bags
    end)

    it("takes them in on its last item too", function()
      begunOnPost(true)
      S.refresh.index = #S.refresh.queue
      GC.SellWalk.Follow(S.positions)
      assert.equal(221, #S.refresh.queue)
    end)

    it("does not grow again as the first ones fall due", function()
      begunOnPost(true)
      GC.SellWalk.Follow(S.positions)
      S.positions[222] = { positionKey = "commodity:222", itemID = 222, listedQty = 1, bagQty = 0 }
      price(1, 220, 300)
      GC.SellWalk.Follow(S.positions)
      assert.equal(221, #S.refresh.queue)
    end)

    it("leaves a short visit and a one-item ask as they are", function()
      begunOnPost(nil)
      GC.SellWalk.Follow(S.positions)
      assert.equal(40, #S.refresh.queue)
    end)
  end)

  describe("opened after a pass from the posting deck ended", function()
    local timers, refreshed
    local function passEnds(lots)
      timers, refreshed = {}, 0
      _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
      GC.SellWalk.Live = function() return true end
      GC.Sell.Refresh = function() refreshed = refreshed + 1 end
      GC.Sell.BulkOutstanding = function() return false end
      S.refresh.queue, S.refresh.index, S.refresh.phase = {}, 0, "pricing"
      S.refresh.fullPass, S.refresh.lots = true, lots
      GC.SellWalk.Advance()
      assert.equal("done", S.refresh.phase)
    end
    after_each(function() _G.C_Timer = nil end)
    local function fiveSeconds()
      now = now + 5
      local due = timers
      timers = {}
      for _, fn in ipairs(due) do fn() end
    end

    it("starts on the lots at once instead of a minute later", function()
      passEnds(false)
      fiveSeconds()
      assert.equal(1, refreshed)
    end)

    it("keeps the minute between two passes over the lots", function()
      passEnds(true)
      fiveSeconds()
      assert.equal(0, refreshed)
    end)

    it("keeps the minute on the posting deck", function()
      S.filterMode = "post"
      passEnds(false)
      fiveSeconds()
      assert.equal(0, refreshed)
    end)
  end)

  it("keeps the cap on the posting deck", function()
    S.filterMode = "post"
    assert.equal(40, #GC.SellWalk.Queue())
    assert.equal(221, GC.SellWalk.Queue()[1])
  end)
end)
