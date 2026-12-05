local helper = require("spec.spec_helper")
describe("Caps.Adopt", function()
  local GC
  before_each(function()
    GC = helper.loadModule("Core/Caps.lua")
    _G.GoldCap_AppRuns = nil
  end)
  after_each(function() _G.GoldCap_AppRuns = nil end)

  it("reads caps and groups with type guards and keeps delivery order", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1700000000, runs = {},
      groups = { "Transmog", "Ore" },
      caps = { { i = 212345, c = 1500000, l = 610, g = 1, m = true }, { i = 190311, c = 4200, g = 2 } } }
    assert.is_true(GC.Caps.Adopt())
    assert.equals(2, GC.Caps.Count())
    assert.same({ 212345, 190311 }, GC.Caps.Targets())
    assert.same({ c = 1500000, l = 610, group = "Transmog", manual = true }, GC.Caps.For(212345))
    assert.same({ c = 4200, l = 0, group = "Ore", manual = false }, GC.Caps.For(190311))
    assert.equals(1500001, GC.Caps.TriggerFor(212345))
    assert.is_nil(GC.Caps.TriggerFor(1))
    assert.equals(1700000000, GC.Caps.GeneratedAt())
  end)

  it("drops junk entries alone and a group index off the end", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "G" },
      caps = { "x", { i = "a" }, { i = 5 }, { i = 6, c = 0 }, { i = 7, c = 10, g = 9 }, { i = 7, c = 20 } } }
    assert.is_true(GC.Caps.Adopt())
    assert.same({ 7 }, GC.Caps.Targets())
    assert.same({ c = 10, l = 0, group = nil, manual = false }, GC.Caps.For(7))  -- first wins
  end)

  -- Final review M9: the type guard let infinity through. `v == v` catches a NaN and nothing
  -- else, so a `c` of math.huge became a cap no price on earth could break -- every lot
  -- qualifies, every server quote passes GC.Caps.QuoteOk. Neither is a number the site can have
  -- meant. An unusable `l` drops the entry rather than falling back to "no floor": widening the
  -- player's own "this much for ilvl >= 610" into "this much for anything" is how a junk
  -- variant gets bought at the good variant's price.
  it("drops a cap whose numbers are infinite", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = {},
      caps = { { i = 1, c = math.huge }, { i = 2, c = -math.huge }, { i = 3, c = 100, l = math.huge },
        { i = 4, c = 100, l = 10 } } }
    GC.Caps.Adopt()
    assert.same({ 4 }, GC.Caps.Targets())
    assert.is_nil(GC.Caps.For(1))
    assert.is_nil(GC.Caps.For(2))
    assert.is_nil(GC.Caps.For(3))
  end)

  -- Caps fixes 4a + 4c. Spec §5 held the poll to 200 ilvl-gated caps because each of them cost a
  -- drill to judge: the poll's aggregate floor says nothing about item level. The poll now judges
  -- a gated cap on the cheapest variant at its own level (Core/KeyPoll.lua's minIlvlFor), which
  -- costs no more than any other cap -- and every cap is polled, whatever board is on screen.
  describe("ilvl-gated caps", function()
    it("are all polled, in delivery order, however many there are", function()
      local caps = {}
      for i = 1, 210 do caps[#caps + 1] = { i = 2000 + i, c = 100, l = 610 } end
      for i = 1, 30 do caps[#caps + 1] = { i = 3000 + i, c = 100, l = 0 } end
      _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = {}, caps = caps }
      GC.Caps.Adopt()
      local targets = GC.Caps.Targets()
      assert.equal(240, #targets)
      assert.equal(2001, targets[1])
      assert.equal(2210, targets[210])
      assert.equal(3030, targets[240])
      assert.equal(101, GC.Caps.TriggerFor(2210))
    end)
  end)

  -- Caps fixes 5d: every drop above is silent by design -- a partly broken write must not block
  -- the parts that are fine -- which left a player whose price never fired nothing to go on.
  -- Counted instead, for `/gc board` to print; never a popup.
  it("counts the prices it dropped as unreadable and the ones it dropped as repeats", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = {},
      caps = { "x", { i = "a" }, { i = 5 }, { i = 6, c = 0 }, { i = 8, c = 10, l = "610" },
        { i = 7, c = 10 }, { i = 7, c = 20 } } }
    GC.Caps.Adopt()
    local malformed, duplicate = GC.Caps.Dropped()
    assert.equals(5, malformed)
    assert.equals(1, duplicate)

    _G.GoldCap_AppRuns = { v = 3, generatedAt = 2, runs = {}, groups = {}, caps = { { i = 7, c = 10 } } }
    GC.Caps.Adopt()
    assert.same({ 0, 0 }, { GC.Caps.Dropped() })
    _G.GoldCap_AppRuns = nil
    GC.Caps.Adopt()
    assert.same({ 0, 0 }, { GC.Caps.Dropped() })
  end)

  -- Followed groups (plan 2026-10-22, task 7): a cap from a group the player follows on
  -- goldcap.gg carries k (true from the Companion, 1 from a raw wire copy). It is marked
  -- `followed`; an alert cap keeps exactly the shape it always had, with no new key at all.
  it("marks a followed group's cap and leaves an alert cap's shape as it was", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "Herbs", "Consumables" },
      caps = { { i = 5, c = 800, g = 1, k = true, u = 1000, r = 1 },
        { i = 7, c = 600, l = 610, g = 2, m = true } },
      rules = { { n = "Herbs", p = "gather", d = 24, fp = 80 } } }
    assert.is_true(GC.Caps.Adopt())
    assert.same({ c = 800, l = 0, group = "Herbs", manual = false, followed = true, usual = 1000, price = 800 },
      GC.Caps.For(5))
    assert.same({ c = 600, l = 610, group = "Consumables", manual = true }, GC.Caps.For(7))

    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "Herbs" },
      caps = { { i = 5, c = 800, g = 1, k = 1 }, { i = 6, c = 900, k = "yes" }, { i = 8, c = 900, k = 2 } } }
    GC.Caps.Adopt()
    assert.is_true(GC.Caps.For(5).followed)
    assert.is_nil(GC.Caps.For(6).followed)
    assert.is_nil(GC.Caps.For(8).followed)
  end)

  -- A followed group's price is the most a lot may cost to be one of its deals, held to a resale
  -- that pays after the 5% cut at the lower of its usual price and the market's (owner,
  -- 2026-10-25: DEALS is for deals). The group's own price stays for the panel to name.
  it("DealLimit holds a group's price to a resale that pays", function()
    assert.equal(800, GC.Caps.DealLimit(800, 1000, nil))   -- 80% of usual resells at a profit
    assert.equal(800, GC.Caps.DealLimit(800, 1000, 1200))  -- a dearer market changes nothing
    assert.equal(664, GC.Caps.DealLimit(800, 1000, 700))   -- the market fell: 700 * 0.95 = 665
    assert.equal(800, GC.Caps.DealLimit(800, nil, nil))    -- nothing to hold it to
    assert.equal(474, GC.Caps.DealLimit(800, nil, 500))
  end)

  -- Owner 2026-12-06: Mana Thistle Leaf, nothing sold in a week and two lots asking 1,989g, came
  -- up as GROUP +12,505g on 9 units at 500g.
  it("holds a followed group's commodity to the sales a resale needs, and nothing else", function()
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    local values = {
      [5] = { kind = "region_commodity", mv = 19890000, sold = 0, typical = 0 },
      [6] = { kind = "region_commodity", mv = 1000, sold = 40, typical = 25 },
      [7] = { kind = "region_commodity", mv = 1000, sold = 0 },
      [8] = { kind = "realm_item", mv = 1000 },
    }
    GC.Data = { GetItemValue = function(itemID) return values[itemID] end }
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "Herbs" },
      caps = { { i = 5, c = 5000000, g = 1, k = true, u = 19890000 }, { i = 6, c = 800, g = 1, k = true, u = 1000 },
        { i = 7, c = 800, g = 1 }, { i = 8, c = 800, g = 1, k = true, u = 1000 } } }
    GC.Caps.Adopt()
    assert.is_nil(GC.Caps.For(5))
    assert.is_nil(GC.Caps.TriggerFor(5))
    assert.same({}, GC.Caps.BookHits({ [5] = { floor = 5000000 } }, function() return true end))
    assert.truthy(GC.Caps.For(6))
    assert.truthy(GC.Caps.For(7)) -- the player's own price is theirs
    assert.truthy(GC.Caps.For(8)) -- a realm item's sales are not the region's
    values[5].typical = 12 -- it sells again, and its row comes back
    assert.truthy(GC.Caps.For(5))
  end)

  it("Adopt holds a followed cap to the market the addon knows, and an alert cap to nothing", function()
    helper.loadModule("Core/DealMath.lua", GC)
    GC.Data = { GetItemValue = function(itemID) return ({ [5] = { mv = 700 }, [7] = { mv = 100 } })[itemID] end }
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "Herbs", "Mine" },
      caps = { { i = 5, c = 800, g = 1, k = true, u = 1000 }, { i = 7, c = 600, g = 2 } } }
    GC.Caps.Adopt()
    assert.equal(664, GC.Caps.For(5).c)
    assert.equal(800, GC.Caps.For(5).price)
    assert.equal(665, GC.Caps.TriggerFor(5))
    assert.equal(600, GC.Caps.For(7).c) -- the player's own price is theirs
    assert.is_nil(GC.Caps.For(7).price)

    -- The panel names the group's own price; the lot is held to the limit.
    local cap = GC.Caps.For(5)
    assert.is_nil(GC.Caps.DecideRealm(cap, { { auctionID = 1, buyout = 700, quantity = 1 } }))
    local decision = GC.Caps.DecideRealm(cap, { { auctionID = 2, buyout = 600, quantity = 1 } })
    assert.equal(800, decision.capUnit)
    local commodity = GC.Caps.DecideCommodity(cap, { { unitPrice = 600, quantity = 2 }, { unitPrice = 700, quantity = 5 } },
      { maxQuantity = 100, budget = math.huge })
    assert.equal(2, commodity.quantity) -- the dearer level would sell at a loss
    assert.equal(800, commodity.capUnit)
  end)

  it("Adopt reports a change when only the follow mark moves", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "Herbs" },
      caps = { { i = 5, c = 800, g = 1 } } }
    GC.Caps.Adopt()
    assert.is_false(GC.Caps.Adopt())
    _G.GoldCap_AppRuns.caps[1].k = true
    assert.is_true(GC.Caps.Adopt())
    assert.is_false(GC.Caps.Adopt())
    _G.GoldCap_AppRuns.caps[1].k = nil
    assert.is_true(GC.Caps.Adopt())
  end)

  it("an absent or unsupported file clears the set", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, caps = { { i = 1, c = 1 } } }
    GC.Caps.Adopt()
    _G.GoldCap_AppRuns = { v = 9, generatedAt = 2, runs = {}, caps = { { i = 1, c = 1 } } }
    assert.is_true(GC.Caps.Adopt())
    assert.equals(0, GC.Caps.Count())
    _G.GoldCap_AppRuns = nil
    GC.Caps.Adopt()
    assert.equals(0, GC.Caps.Count())
  end)

  -- WoW: Forever's board is its own scan's rows alone, so a cap row found there would never be
  -- drawn, while its poll and its ring would run: Forever holds no caps, and a followed group's
  -- items are marked on its own rows (Core/GroupRules.lua, Core/ForeverDeals.lua).
  it("holds no caps on WoW: Forever, and all of them on retail", function()
    _G.GoldCap_AppRuns = { v = 3, generatedAt = 1, runs = {}, groups = { "G" },
      caps = { { i = 7, c = 10, g = 1, k = 1, u = 40 } } }
    GC.Game = { Passport = function() return { interface = 16001 } end,
      IsForever = function(p) return p.interface >= 16000 and p.interface <= 16999 end }
    GC.Caps.Adopt()
    assert.equals(0, GC.Caps.Count())
    assert.is_nil(GC.Caps.For(7))
    GC.Game = { Passport = function() return { interface = 120105 } end, IsForever = function() return false end }
    assert.is_true(GC.Caps.Adopt())
    assert.same({ 7 }, GC.Caps.Targets())
  end)
end)
