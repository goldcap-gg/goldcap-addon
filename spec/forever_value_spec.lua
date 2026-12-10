local helper = require("spec.spec_helper")

describe("ForeverValue", function()
  local GC, saved
  before_each(function()
    saved = { C_Item = _G.C_Item, C_AuctionHouse = _G.C_AuctionHouse }
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverValue.lua", GC)
  end)
  after_each(function() for k, v in pairs(saved) do _G[k] = v end end)

  describe("StackValue", function()
    -- { units, vendorUnit, mv, bound } -> { vendor total, AH total after the cut or nil }
    local CASES = {
      { { 3, 100, 400, false }, { 300, 1140 } },
      { { 3, 100, 400, true }, { 300, nil } },   -- bound: a vendor only
      { { 2, nil, 101, false }, { 0, 190 } },    -- no merchant buys it
      { { 2, 0, 0, false }, { 0, nil } },        -- no price anywhere
      { { 1, 5, nil, false }, { 5, nil } },
    }
    for i, c in ipairs(CASES) do
      it(("prices a stack, case %d"):format(i), function()
        local vendor, ah = GC.ForeverValue.StackValue(c[1][1], c[1][2], c[1][3], c[1][4])
        assert.same(c[2], { vendor, ah })
      end)
    end
  end)

  describe("Verdict", function()
    local V
    before_each(function() V = GC.ForeverValue.Verdict end)
    -- 1000c on the AH is 950 after the cut, 850 over a vendor's 100.
    it("holds a slow seller's gain to the deposits it loses before it sells, as the Sell queue does", function()
      helper.loadModule("Core/PostQueue.lua", GC)
      assert.equal("ah", V(1000, 100, 120, false))          -- no pace known: one deposit
      assert.equal("ah", V(1000, 100, 120, false, 500))     -- a busy item: one deposit
      assert.equal("deposit", V(1000, 100, 120, false, 0.5)) -- under 1 a day: eight, 960
      assert.equal("ah", V(1000, 100, 106, false, 0.5))      -- 848
      assert.equal("deposit", V(1000, 100, 213, false, 2))   -- 1-3 a day: four, 852
      assert.equal("ah", V(1000, 100, 212, false, 2))        -- 848
      assert.equal("deposit", V(1000, 100, 567, false, 100)) -- 30-300 a day: one and a half, 850.5
      assert.equal("ah", V(1000, 100, 566, false, 100))      -- 849
    end)
    it("sends to the vendor what the AH pays no more for, after its cut", function()
      assert.equal("vendor", V(100, 95, 5, false))    -- floor(95) - 95 = 0
    end)
    it("says the AH when the gain beats the deposit", function()
      assert.equal("ah", V(1000, 100, 50, false))
    end)
    it("says not worth the deposit when the gain does not cover it", function()
      assert.equal("deposit", V(200, 100, 90, false)) -- gain 90
      assert.equal("deposit", V(20, nil, 30, false))  -- no vendor price, tiny AH value
    end)
    it("says the AH without counting a deposit it cannot know", function()
      assert.equal("ah_nodeposit", V(1000, 100, nil, false))
    end)
    it("never sends gear to the vendor on its cheapest version's price", function()
      assert.is_nil(V(100, 200, 5, true))
      assert.equal("ah", V(1000, 100, 5, true))
    end)
    it("says nothing without an AH value, or when nobody pays anything", function()
      assert.is_nil(V(nil, 100, 5, false))
      assert.is_nil(V(0, 100, 5, false))
      assert.is_nil(V(1, nil, nil, false))             -- floor(0.95) = 0, no vendor
    end)
  end)

  describe("SellTiming", function()
    -- cheapest lot, what it sold for lately, sold a day, gear -> what the tooltip may say
    local cases = {
      { "at recent sales", 1000, 1000, 20, false, { kind = "now" } },
      { "at 95% of recent sales", 950, 1000, 20, false, { kind = "now" } },
      { "above recent sales", 1500, 1000, 20, false, { kind = "now" } },
      { "between 90% and 95%: nothing to say", 920, 1000, 20, false, nil },
      { "10% under", 900, 1000, 20, false, { kind = "under", pct = 10 } },
      { "35% under, rounded down", 649, 1000, 20, false, { kind = "under", pct = 35 } },
      { "5 sold a day is enough", 500, 1000, 5, false, { kind = "under", pct = 50 } },
      { "under 5 sold a day: nothing", 500, 1000, 4.9, false, nil },
      { "under 5 sold a day, at its price: nothing", 1000, 1000, 1, false, nil },
      { "no pace known: nothing", 1000, 1000, nil, false, nil },
      { "gear: nothing", 500, 1000, 50, true, nil },
      { "no cheapest lot: nothing", nil, 1000, 20, false, nil },
      { "no recent sales: nothing", 1000, nil, 20, false, nil },
      { "a zero sales price: nothing", 1000, 0, 20, false, nil },
    }
    for _, c in ipairs(cases) do
      it(c[1], function()
        assert.same(c[6], GC.ForeverValue.SellTiming(c[2], c[3], c[4], c[5]))
      end)
    end
  end)

  it("reads the vendor price from the client, and nil where it has none", function()
    _G.C_Item = { GetItemInfo = function(id)
      if id == 2589 then return "Linen Cloth", nil, 1, 1, 1, "Trade Goods", "Cloth", 20, "", 1, 13 end
      if id == 5 then error("not cached") end
      return "Thing", nil, 1, 1, 1, "Misc", "Junk", 1, "", 1, 0
    end }
    assert.equal(13, GC.ForeverValue.VendorUnit(2589))
    assert.is_nil(GC.ForeverValue.VendorUnit(7))
    assert.is_nil(GC.ForeverValue.VendorUnit(5))
    _G.C_Item = nil
    assert.is_nil(GC.ForeverValue.VendorUnit(2589))
  end)

  it("reads the quality from the same answer, poor included, and nil where the client has none", function()
    _G.C_Item = { GetItemInfo = function(id)
      if id == 3401 then return "Rough Crocolisk Scale", nil, 0, 1, 0, "Junk", "Junk", 5, "", 1, 81 end
      if id == 2589 then return "Linen Cloth", nil, 1, 1, 1, "Trade Goods", "Cloth", 20, "", 1, 13 end
      if id == 5 then error("not cached") end
      return nil
    end }
    assert.equal(0, GC.ForeverValue.Quality(3401))
    assert.equal(1, GC.ForeverValue.Quality(2589))
    assert.is_nil(GC.ForeverValue.Quality(7))
    assert.is_nil(GC.ForeverValue.Quality(5))
    _G.C_Item = nil
    assert.is_nil(GC.ForeverValue.Quality(2589))
  end)

  -- Owner's client, 2026-11-11: 101 Mote of Magic bought at 5c, sold at 7c. One post of them pays
  -- the 1s floor once, about a copper a unit; the tooltip weighed the 1-unit quote, a whole silver
  -- against a copper's gain, and said the deposit outweighs it over a stack that pays.
  it("spreads the deposit over the units held, for the tooltip of a stack", function()
    _G.C_AuctionHouse = { CalculateCommodityDeposit = function(_, _, qty) return math.max(100, qty) end }
    GC.db = { settings = { sniper = { postDuration = 3 } }, commodityByItem = { [247786] = true } }
    _G.C_Item = { GetItemCount = function() return 101 end }
    assert.equal(1, GC.ForeverValue.DepositUnit(247786))            -- 101c over 101 units
    assert.equal("ah", GC.ForeverValue.Verdict(7, 1, GC.ForeverValue.DepositUnit(247786), false, 2000))
    _G.C_Item = { GetItemCount = function() return 0 end }           -- none held: one unit's post
    assert.equal(100, GC.ForeverValue.DepositUnit(247786))
    assert.equal("deposit", GC.ForeverValue.Verdict(7, 1, GC.ForeverValue.DepositUnit(247786), false, 2000))
    _G.C_Item = nil
    assert.equal(100, GC.ForeverValue.DepositUnit(247786))
  end)

  it("asks a commodity's deposit at the player's post duration, and nothing of an unknown item", function()
    local asked
    _G.C_AuctionHouse = { CalculateCommodityDeposit = function(id, duration, qty)
      asked = { id, duration, qty }; return 12 end }
    GC.db = { settings = { sniper = { postDuration = 3 } }, commodityByItem = { [2589] = true, [9] = false } }
    assert.equal(12, GC.ForeverValue.DepositUnit(2589))
    assert.same({ 2589, 3, 1 }, asked)
    assert.is_nil(GC.ForeverValue.DepositUnit(9))
    assert.is_nil(GC.ForeverValue.DepositUnit(10))
    -- The Deals board's own read (the caller already knows it is a commodity): no bag history needed.
    assert.equal(12, GC.ForeverValue.CommodityDepositUnit(10))
    assert.same({ 10, 3, 1 }, asked)
    _G.C_AuctionHouse = { CalculateCommodityDeposit = function() error("AH closed") end }
    assert.is_nil(GC.ForeverValue.DepositUnit(2589))
    assert.is_nil(GC.ForeverValue.CommodityDepositUnit(2589))
    GC.db.settings.sniper.postDuration = "48"
    assert.equal(2, GC.Flips.PostDurationIndex())
  end)

  -- The client forgets. On WoW: Forever (owner's client, 2026-11-10, a probe of 56 board builds
  -- from one unchanged scan) C_Item.GetItemInfo answered for an item at one build and not at the
  -- next, five seconds on: the items with a quality went 138 to 184 and back, the board's rows 2
  -- to 8 and back, and 2,740 of 4,710 items never had one when asked. So the answer is kept, and
  -- stands in while the client has none.
  it("keeps an item's vendor price and quality once the client has answered", function()
    GC.db = {}
    local answers = true
    _G.C_Item = { GetItemInfo = function(id)
      if not answers or id ~= 2589 then return nil end
      return "Linen Cloth", nil, 1, 5, 0, "Trade Goods", "Cloth", 20, "", 0, 13
    end }
    assert.equal(13, GC.ForeverValue.VendorUnit(2589))
    answers = false
    assert.equal(13, GC.ForeverValue.VendorUnit(2589))
    assert.equal(1, GC.ForeverValue.Quality(2589))
    assert.is_nil(GC.ForeverValue.VendorUnit(2590))
    assert.is_nil(GC.ForeverValue.Quality(2590))
    -- Saved with the account, so the next session starts with it.
    local GC2 = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Flips.lua", GC2)
    helper.loadModule("Core/ForeverValue.lua", GC2)
    GC2.db = GC.db
    assert.equal(1, GC2.ForeverValue.Quality(2589))
    assert.equal(13, GC2.ForeverValue.VendorUnit(2589))
  end)

  -- The same forgetting, measured on the build that kept the item's own figures (owner's client,
  -- 2026-11-10): from one scan, with every other answer steady, the client quoted a deposit for 45
  -- of 53 asks at one build and 5 of 28 at the next, and the commodity rows went 8, 0, 8, 0.
  it("keeps a commodity deposit quote for the session once the client has given it", function()
    local answers = true
    _G.C_AuctionHouse = { CalculateCommodityDeposit = function(_, duration, quantity)
      if not answers then return nil end
      return 100 * duration + quantity
    end }
    assert.equal(210, GC.ForeverValue.CommodityDeposit(2589, 10))
    answers = false
    assert.equal(210, GC.ForeverValue.CommodityDeposit(2589, 10))
    assert.is_nil(GC.ForeverValue.CommodityDeposit(2589, 11)) -- never quoted
    assert.is_nil(GC.ForeverValue.CommodityDeposit(2590, 10))
    -- Another post duration is another quote.
    GC.db = { settings = { sniper = { postDuration = 3 } } }
    assert.is_nil(GC.ForeverValue.CommodityDeposit(2589, 10))
    answers = true
    assert.equal(310, GC.ForeverValue.CommodityDeposit(2589, 10))
  end)

  -- Owner's client, 2026-11-13: asking again for a kept answer made the client load the item again.
  it("reads a kept answer without asking the client, and asks nothing when told not to", function()
    GC.db = { foreverItemInfo = { [2589] = 13 * 8 + 1 } }
    local asked = 0
    _G.C_Item = { GetItemInfo = function() asked = asked + 1; return nil end }
    assert.equal(13, GC.ForeverValue.VendorUnit(2589))
    assert.equal(1, GC.ForeverValue.Quality(2589))
    assert.is_true(GC.ForeverValue.Known(2589))
    assert.equal(0, asked)
    assert.is_nil(GC.ForeverValue.VendorUnit(2590, false))
    assert.is_nil(GC.ForeverValue.Quality(2590, false))
    assert.is_false(GC.ForeverValue.Known(2590))
    assert.equal(0, asked)
    assert.is_nil(GC.ForeverValue.VendorUnit(2590))
    assert.equal(1, asked)
  end)

  it("starts over on a new game version, and takes answers kept before versions were stamped as this one's", function()
    local version = "1.60.1"
    _G.GetBuildInfo = function() return version, "70938", "Nov 13 2026", 16001 end
    local db = { foreverItemInfo = { [2589] = 13 * 8 + 1 } }
    local function load()
      local G = helper.loadModule("Core/Util.lua")
      helper.loadModule("Core/Flips.lua", G)
      helper.loadModule("Core/ForeverValue.lua", G)
      G.db = db
      return G
    end
    assert.equal(13, load().ForeverValue.VendorUnit(2589, false))
    assert.equal("1.60.1", db.foreverItemInfoVersion)
    version = "1.61.0"
    assert.is_nil(load().ForeverValue.VendorUnit(2589, false))
    assert.equal("1.61.0", db.foreverItemInfoVersion)
    _G.GetBuildInfo = nil
  end)

  it("keeps a quality for an item no vendor buys", function()
    GC.db = {}
    local answers = true
    _G.C_Item = { GetItemInfo = function()
      if not answers then return nil end
      return "Thing", nil, 2, 5, 0, "Trade Goods", "Other", 20, "", 0, 0
    end }
    assert.is_nil(GC.ForeverValue.VendorUnit(7))
    answers = false
    assert.is_nil(GC.ForeverValue.VendorUnit(7))
    assert.equal(2, GC.ForeverValue.Quality(7))
  end)

  -- A player and the owner, 2026-12-08: DEALS listed Maker's Spark (273128) "Below vendor 73%" at
  -- 60s. The owner's save kept it at 2g50s (25000 * 8 + 2) on 1.60.1; the client answered 50s and a
  -- merchant paid 50s: a hotfix had repriced it with the game version unchanged. The kept answer is
  -- read against the client's own once a session, for free while the client holds the item, and a
  -- buy (ConfirmedVendorUnit) stands only on the client's own.
  describe("a kept answer the client may since have changed", function()
    local SPARK = 273128
    local held, answer, infoCalls
    before_each(function()
      GC.db = { foreverItemInfo = { [SPARK] = 25000 * 8 + 2 } }
      held, answer, infoCalls = false, { 5000, 2 }, 0
      -- The client's calls as Blizzard documents them: IsItemDataCachedByID asks nothing, and
      -- GetItemInfo of an item the client does not hold answers nothing and loads it.
      _G.C_Item = {
        IsItemDataCachedByID = function(id) return id == SPARK and held end,
        GetItemInfo = function(id)
          infoCalls = infoCalls + 1
          if id ~= SPARK or not held or not answer then return nil end
          return "Maker's Spark", "|cff1eff00|Hitem:273128::::::::60:::::|h[Maker's Spark]|h|r", answer[2], 60, 1,
            "Tradeskill", "Other", 200, "", 7137590, answer[1], 7, 11, 0, 0, nil, true
        end,
      }
    end)

    -- { what, client holds it, its sell price and quality, the read's `ask`,
    --   then VendorUnit, Quality, the kept answer after, ConfirmedVendorUnit(id, false), GetItemInfo calls }
    local cases = {
      { "held at 50s: the client's price, kept in place of 2g50s",
        true, { 5000, 2 }, false, 5000, 2, 5000 * 8 + 2, { 5000, true }, 1 },
      { "held at 2g50s: the kept price, now the client's own",
        true, { 25000, 2 }, false, 25000, 2, 25000 * 8 + 2, { 25000, true }, 1 },
      { "held with another quality: the client's quality too",
        true, { 25000, 3 }, false, 25000, 3, 25000 * 8 + 3, { 25000, true }, 1 },
      { "held, and no merchant buys it now: no price, and that is an answer",
        true, { 0, 2 }, false, nil, 2, 0 * 8 + 2, { nil, true }, 1 },
      { "not held, read without asking: the kept price, not the client's, and nothing asked",
        false, { 5000, 2 }, false, 25000, 2, 25000 * 8 + 2, { nil, false }, 0 },
      { "not held, read for a tooltip: the kept price, and nothing asked",
        false, { 5000, 2 }, nil, 25000, 2, 25000 * 8 + 2, { nil, false }, 0 },
    }
    for _, c in ipairs(cases) do
      it(c[1], function()
        held, answer = c[2], c[3]
        assert.equal(c[5], GC.ForeverValue.VendorUnit(SPARK, c[4]))
        assert.equal(c[6], GC.ForeverValue.Quality(SPARK, c[4]))
        assert.equal(c[7], GC.db.foreverItemInfo[SPARK])
        assert.same(c[8], { GC.ForeverValue.ConfirmedVendorUnit(SPARK, false) })
        assert.equal(c[9], infoCalls)
      end)
    end

    it("reads the client once a session, however often the board reads the item", function()
      held = true
      for _ = 1, 5 do
        assert.equal(5000, GC.ForeverValue.VendorUnit(SPARK, false))
        assert.equal(2, GC.ForeverValue.Quality(SPARK, false))
        assert.equal(5000, (GC.ForeverValue.ConfirmedVendorUnit(SPARK, false)))
      end
      assert.equal(1, infoCalls)
    end)

    it("takes the client's price once it holds the item, later in the session", function()
      assert.equal(25000, GC.ForeverValue.VendorUnit(SPARK, false))
      held = true
      assert.equal(5000, GC.ForeverValue.VendorUnit(SPARK, false))
      assert.equal(5000 * 8 + 2, GC.db.foreverItemInfo[SPARK])
    end)

    it("asks the client for a buy, and confirms the price once it answers", function()
      assert.same({ nil, false }, { GC.ForeverValue.ConfirmedVendorUnit(SPARK) })
      assert.equal(1, infoCalls)                -- the request
      assert.equal(25000, GC.ForeverValue.VendorUnit(SPARK, false))
      held = true                               -- GET_ITEM_INFO_RECEIVED
      assert.same({ 5000, true }, { GC.ForeverValue.ConfirmedVendorUnit(SPARK, false) })
      assert.equal(5000 * 8 + 2, GC.db.foreverItemInfo[SPARK])
    end)

    it("keeps the kept answer while the client holds the item and answers nothing, and reads it once", function()
      held, answer = true, nil
      assert.equal(25000, GC.ForeverValue.VendorUnit(SPARK, false))
      assert.equal(25000, GC.ForeverValue.VendorUnit(SPARK, false))
      assert.equal(1, infoCalls)
      assert.same({ nil, false }, { GC.ForeverValue.ConfirmedVendorUnit(SPARK, false) })
      assert.equal(25000 * 8 + 2, GC.db.foreverItemInfo[SPARK])
    end)

    it("reads nothing of an item with no kept answer when told not to, held or not", function()
      GC.db.foreverItemInfo = nil
      held = true
      assert.same({ nil, false }, { GC.ForeverValue.ConfirmedVendorUnit(SPARK, false) })
      assert.is_nil(GC.ForeverValue.VendorUnit(SPARK, false))
      assert.equal(0, infoCalls)
      assert.same({ 5000, true }, { GC.ForeverValue.ConfirmedVendorUnit(SPARK) })
      assert.equal(5000 * 8 + 2, GC.db.foreverItemInfo[SPARK])
    end)

    it("reads the client again in a new session", function()
      held = true
      assert.equal(5000, GC.ForeverValue.VendorUnit(SPARK, false))
      local G = helper.loadModule("Core/Util.lua")
      helper.loadModule("Core/Flips.lua", G)
      helper.loadModule("Core/ForeverValue.lua", G)
      G.db = GC.db
      answer = { 25000, 2 }
      assert.equal(25000, G.ForeverValue.VendorUnit(SPARK, false))
      assert.equal(2, infoCalls)
    end)
  end)

  -- A player and the owner, 2026-12-05: the client answers 125 for Blinding Powder (the owner's
  -- saved data kept 1001 = 125 * 8 + 1), the game flags it NO_VENDOR_VALUE, and a merchant refuses
  -- it. Whether the answer is fresh or was kept before this build, no vendor price; the item stays
  -- known and keeps its quality, so the board does not ask the client about it again.
  describe("an item the game says no merchant buys", function()
    local cases = {
      { "a fresh answer", nil },
      { "an answer kept before this build", { [5530] = 125 * 8 + 1 } },
    }
    for _, case in ipairs(cases) do
      it("has no vendor price from " .. case[1], function()
        helper.loadModule("Data/ForeverNoVendor.lua", GC)
        GC.db = { foreverItemInfo = case[2] }
        _G.C_Item = { GetItemInfo = function(id)
          if id == 5530 then return "Blinding Powder", nil, 1, 34, 0, "Miscellaneous", "Junk", 20, "", 1, 125 end
          if id == 2589 then return "Linen Cloth", nil, 1, 5, 0, "Trade Goods", "Cloth", 20, "", 1, 13 end
          return nil
        end }
        assert.is_nil(GC.ForeverValue.VendorUnit(5530))
        assert.is_nil(GC.ForeverValue.VendorUnit(5530, false))
        assert.is_true(GC.ForeverValue.Known(5530))
        assert.equal(1, GC.ForeverValue.Quality(5530))
        assert.equal(13, GC.ForeverValue.VendorUnit(2589))
      end)
    end

    it("is in the list shipped with the addon, read from the game's own data", function()
      helper.loadModule("Data/ForeverNoVendor.lua", GC)
      local data = GC.ForeverNoVendor
      local ids = {}
      for _, id in ipairs(data.ids) do ids[id] = true end
      assert.equal(data.count, #data.ids)
      assert.is_true(ids[5530])    -- Blinding Powder
      assert.is_true(ids[17771])   -- Elementium Bar, 10g by the client's answer
      assert.is_nil(ids[2589])     -- Linen Cloth sells
      assert.is_nil(ids[5140])     -- Flash Powder sells
    end)
  end)

  -- The owner's client, 2026-12-11 (C_TooltipInfo.GetItemByID): an item no merchant buys has no
  -- sell price line (type 11) in its tooltip, Blinding Powder's a lone name line (type 22) and
  -- Sebacious Poison's no sell line either; Flash Powder's and Brawler Gloves' (an item the game
  -- sends at runtime, which no shipped list sees) have one with the price; an item the client does
  -- not hold is a lone error line (type 41), "Retrieving item information".
  describe("whether a merchant buys an item, as the client says", function()
    -- REFUSED stands for an item the shipped list does not name (one the game sends at runtime, or
    -- flagged by a patch the list was not rebuilt for), with Sebacious Poison's measured tooltip.
    local REFUSED, FLASH, GLOVES = 990001, 5140, 720
    local held, tips, reads, requests, tooltipBefore
    local TIPS = {
      [REFUSED] = { { type = 22, leftText = "Sebacious Poison" }, { type = 43, leftText = "Classes: Rogue" } },
      [FLASH] = { { type = 22, leftText = "Flash Powder" }, { type = 11, leftText = "", price = 6 } },
      [GLOVES] = { { type = 22, leftText = "Brawler Gloves" }, { type = 20, leftText = "Binds when equipped" },
        { type = 11, leftText = "", price = 1070 } },
    }
    local PRICES = { [REFUSED] = 175, [FLASH] = 6, [GLOVES] = 1070 }
    before_each(function()
      held, tips, reads, requests, tooltipBefore = {}, TIPS, 0, 0, _G.C_TooltipInfo
      GC.db = {}
      -- The calls as Blizzard documents them: IsItemDataCachedByID asks nothing, GetItemByID of an
      -- item the client does not hold answers its error line.
      _G.C_Item = {
        IsItemDataCachedByID = function(id) return held[id] == true end,
        RequestLoadItemDataByID = function() requests = requests + 1 end,
        GetItemInfo = function(id)
          if not held[id] or not PRICES[id] then return nil end
          return "Item " .. id, nil, 1, 60, 1, "Miscellaneous", "Reagent", 20, "", 1, PRICES[id]
        end,
      }
      _G.C_TooltipInfo = {
        GetItemByID = function(id)
          reads = reads + 1
          if not held[id] then return { lines = { { type = 41, leftText = "Retrieving item information" } } } end
          return { lines = tips[id] }
        end,
      }
      helper.loadModule("Data/ForeverNoVendor.lua", GC)
      helper.loadModule("Core/ForeverNoVendorClient.lua", GC)
    end)
    after_each(function() _G.C_TooltipInfo = tooltipBefore end)

    -- { what, item, held, MerchantBuys, tooltip reads, load requests }
    local cases = {
      { "a merchant buys an item whose tooltip has a sell line", FLASH, true, true, 1, 0 },
      { "a sent-at-runtime item with a sell line too", GLOVES, true, true, 1, 0 },
      { "no merchant buys one with none, though the list does not name it", REFUSED, true, false, 1, 0 },
      { "one in the list is refused without a read", 5530, true, false, 0, 0 },
      { "one the client does not hold: no answer yet, and it is asked to load it", FLASH, false, nil, 0, 1 },
    }
    for _, c in ipairs(cases) do
      it(c[1], function()
        held[c[2]] = c[3]
        assert.equal(c[4], GC.ForeverValue.MerchantBuys(c[2]))
        assert.equal(c[5], reads)
        assert.equal(c[6], requests)
      end)
    end

    it("reads an item once a session, whatever it answered", function()
      held[FLASH], held[REFUSED] = true, true
      for _ = 1, 3 do
        assert.is_true(GC.ForeverValue.MerchantBuys(FLASH))
        assert.is_false(GC.ForeverValue.MerchantBuys(REFUSED))
      end
      assert.equal(2, reads)
    end)

    -- The client forgets an item within seconds (Core/ForeverValue.lua's top): the answer is read
    -- when the item arrives (GET_ITEM_INFO_RECEIVED), not left for a build that may find it gone.
    it("reads the answer the moment the item arrives, and keeps it once the client forgets the item", function()
      assert.is_nil(GC.ForeverValue.MerchantBuys(FLASH))
      assert.is_nil(GC.ForeverValue.MerchantBuys(REFUSED))
      assert.equal(2, requests)
      assert.is_false(GC.ForeverValue.OnItemInfo(FLASH))   -- another item's arrival: still not held
      assert.equal(2, requests)                             -- and nothing asked again
      held[FLASH], held[REFUSED] = true, true
      assert.is_true(GC.ForeverValue.OnItemInfo(FLASH))
      assert.is_true(GC.ForeverValue.OnItemInfo(REFUSED))
      assert.is_false(GC.ForeverValue.OnItemInfo(FLASH))   -- answered: no longer waited for
      assert.is_false(GC.ForeverValue.OnItemInfo(GLOVES))  -- never waited for
      held[FLASH], held[REFUSED] = false, false
      assert.is_true(GC.ForeverValue.MerchantBuys(FLASH))
      assert.is_false(GC.ForeverValue.MerchantBuys(REFUSED))
      assert.equal(2, reads)
      assert.equal(2, requests)
    end)

    it("reads again while the tooltip is still its error line, and answers once it is whole", function()
      held[FLASH] = true
      tips = { [FLASH] = { { type = 41, leftText = "Retrieving item information" } } }
      assert.is_nil(GC.ForeverValue.MerchantBuys(FLASH))
      tips = TIPS
      assert.is_true(GC.ForeverValue.MerchantBuys(FLASH))
      assert.equal(2, reads)
    end)

    it("has no vendor price for an item the client said no merchant buys, for the rest of the session", function()
      held[REFUSED] = true
      assert.equal(175, GC.ForeverValue.VendorUnit(REFUSED))
      assert.same({ 175, true }, { GC.ForeverValue.ConfirmedVendorUnit(REFUSED) })
      assert.is_false(GC.ForeverValue.MerchantBuys(REFUSED))
      assert.is_nil(GC.ForeverValue.VendorUnit(REFUSED))
      assert.same({ nil, true }, { GC.ForeverValue.ConfirmedVendorUnit(REFUSED) })
      assert.equal(1, GC.ForeverValue.Quality(REFUSED))
    end)

    it("reads no tooltip for a vendor price, only for MerchantBuys", function()
      held[FLASH] = true
      assert.equal(6, GC.ForeverValue.VendorUnit(FLASH))
      assert.same({ 6, true }, { GC.ForeverValue.ConfirmedVendorUnit(FLASH) })
      assert.equal(0, reads)
    end)

    it("leaves the list to decide on a client without the tooltip call, or whose read fails", function()
      held[FLASH], held[REFUSED] = true, true
      _G.C_TooltipInfo = nil
      assert.is_true(GC.ForeverValue.MerchantBuys(FLASH))
      assert.is_false(GC.ForeverValue.MerchantBuys(5530))
      _G.C_TooltipInfo = { GetItemByID = function() error("no") end }
      assert.is_true(GC.ForeverValue.MerchantBuys(REFUSED))
    end)

    it("leaves the list to decide on a tooltip of a shape never measured", function()
      held[GLOVES], held[FLASH] = true, true
      tips = { [GLOVES] = {}, [FLASH] = { { type = 20, leftText = "Binds when equipped" } } }
      assert.is_true(GC.ForeverValue.MerchantBuys(GLOVES))
      assert.is_true(GC.ForeverValue.MerchantBuys(FLASH))
    end)

    it("is only the list without the client's reader, as on retail", function()
      GC.ForeverNoVendorClient = nil
      held[REFUSED] = true
      assert.is_true(GC.ForeverValue.MerchantBuys(REFUSED))
      assert.is_false(GC.ForeverValue.MerchantBuys(5530))
      assert.equal(0, reads)
    end)
  end)
end)

describe("ForeverValue bags", function()
  local GC
  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverValue.lua", GC)
  end)

  local BAGS = {
    [0] = {
      { itemID = 2589, stackCount = 20 },                       -- AH 67, vendor 13
      { itemID = 6948, stackCount = 1, isBound = true },        -- hearthstone: bound, no value
      { itemID = 99, stackCount = 2, isBound = true },          -- bound, vendor 50
    },
    [1] = { nil, { itemID = 7, stackCount = 3 } },               -- no AH value, vendor 5
    [5] = { { itemID = 8, stackCount = 1, hasNoValue = true } }, -- reagent bag, AH 1000
  }
  local driver = {
    numSlots = function(bag) return BAGS[bag] and 3 or 0 end,
    itemInfo = function(bag, slot) return BAGS[bag] and BAGS[bag][slot] or nil end,
  }
  local AH = { [2589] = 67, [8] = 1000 }
  local VENDOR = { [2589] = 13, [99] = 50, [7] = 5, [8] = 400 }

  it("adds a vendor's price for everything and the AH's, after its cut, for what can be sold there", function()
    local t = GC.ForeverValue.BagTotals(driver,
      function(id) return AH[id] and { mv = AH[id] } or nil end,
      function(id) return VENDOR[id] end)
    assert.equal(20 * 13 + 2 * 50 + 3 * 5, t.vendor)            -- hasNoValue: the vendor takes nothing
    assert.equal(20 * math.floor(67 * 0.95) + math.floor(1000 * 0.95), t.ah)
    assert.equal(2, t.priced)
    assert.equal(1, t.unpriced)
  end)

  it("prints the two totals and the way to post, or the vendor total and the scan hint", function()
    local printed = {}
    GC.Print = function(m) printed[#printed + 1] = m end
    GC.Data = { GetItemValue = function(id) return AH[id] and { mv = AH[id] } or nil end }
    GC.ForeverValue.VendorUnit = function(id) return VENDOR[id] end
    GC.ForeverValue.PrintBags(driver)
    assert.truthy(printed[1]:find("^Your bags: .* at a vendor, .* on the AH after its cut$"))
    assert.equal("The Sell tab's POST button lists everything worth more than a vendor pays, one click each.", printed[2])
    GC.Data.GetItemValue = function() return nil end
    GC.ForeverValue.PrintBags(driver)
    assert.truthy(printed[3]:find("Scan the auction house to see what they would fetch there.", 1, true))
  end)

  it("with a session record: the bags line is not repeated unchanged, the POST hint prints once", function()
    local printed = {}
    GC.Print = function(m) printed[#printed + 1] = m end
    GC.Data = { GetItemValue = function(id) return AH[id] and { mv = AH[id] } or nil end }
    GC.ForeverValue.VendorUnit = function(id) return VENDOR[id] end
    local said = {}
    GC.ForeverValue.PrintBags(driver, said)
    GC.ForeverValue.PrintBags(driver, said)
    assert.equal(2, #printed) -- the line and the hint, once each
    GC.Data.GetItemValue = function(id) return AH[id] and { mv = AH[id] * 2 } or nil end
    GC.ForeverValue.PrintBags(driver, said) -- the totals moved: the line says so, the hint does not repeat
    assert.equal(3, #printed)
    GC.ForeverValue.PrintBags(driver) -- /gc bags: in full, every time
    assert.equal(5, #printed)
  end)

  it("adds each stack at the better of a vendor and the AH, and what the AH adds over a vendor", function()
    local t = GC.ForeverValue.BagTotals(driver,
      function(id) return AH[id] and { mv = AH[id] } or nil end,
      function(id) return VENDOR[id] end)
    -- Linen: 20 x max(13, 63); bound: 2 x 50 at a vendor; 3 x 5; the reagent: 950 on the AH, no vendor price.
    assert.equal(20 * 63 + 2 * 50 + 3 * 5 + 950, t.best)
    assert.equal(20 * (63 - 13), t.gain)        -- only where a vendor pays something to compare with
    assert.equal(1, t.gainItems)
    -- The four fields the tooltip and /gc bags read are unchanged.
    assert.equal(20 * 13 + 2 * 50 + 3 * 5, t.vendor)
    assert.equal(2, t.priced)
  end)

  it("gives the same totals from the client's own bags", function()
    GC.Data = { GetItemValue = function(id) return AH[id] and { mv = AH[id] } or nil end }
    GC.ForeverValue.VendorUnit = function(id) return VENDOR[id] end
    local was = _G.C_Container
    _G.C_Container = { GetContainerNumSlots = driver.numSlots, GetContainerItemInfo = driver.itemInfo }
    local t = GC.ForeverValue.RealBagTotals()
    _G.C_Container = was
    assert.equal(20 * 63 + 2 * 50 + 3 * 5 + 950, t.best)
  end)
end)
