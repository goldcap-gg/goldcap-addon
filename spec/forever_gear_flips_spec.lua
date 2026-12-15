local helper = require("spec.spec_helper")

-- WoW: Forever's gear flips (Core/ForeverGearFlips.lua): the rule the site's gear flips strategy
-- buys and posts by (GCF1's G), the record of the piece a character bought from such a row, and
-- whether a piece is held. Pure: the client is reached only through the module's replaceable
-- fields, stubbed here. The figures are the site's test: a usual price of 200g, a buy line of
-- 140g (70%) and a post price of 190g (95%), held 5 days.
describe("ForeverGearFlips", function()
  local GC, F, root, gear, rule, carried
  local DAY = 86400
  local NOW = 1800000000
  local CHAR = "Aya-Firemaw"
  local CTX = { char = CHAR, region = "eu" }

  before_each(function()
    root = {}
    gear = { [30001] = { usual = 2000000, buy = 1400000, post = 1900000 } }
    rule = { buyPct = 70, postPct = 95, holdDays = 5 }
    carried = {}
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverItemMarket.lua", GC)
    helper.loadModule("Core/Holdings.lua", GC)
    GC.ForeverScan = { Root = function() return root end }
    GC.Data = {
      ForeverGear = function(itemID)
        local g = gear[itemID]
        return g and { usual = g.usual, buy = g.buy, post = g.post } or nil
      end,
      ForeverGearRule = function() return rule end,
    }
    helper.loadModule("Core/ForeverGearFlips.lua", GC)
    F = GC.ForeverGearFlips
    F.Char = function() return CHAR end
    F.CountOf = function(itemID) return carried[itemID] or 0 end
    F.VendorUnit = function() return 1991 end
    F.ConfirmedVendorUnit = function() return 1991 end
  end)

  it("keeps its constants", function()
    assert.equal(1, F.VERSION)
    assert.equal(5, F.FLOOR_PCT)
    assert.equal(3, F.DURATION_INDEX)
    assert.equal(3, F.DEPOSIT_SCALE)
    assert.equal(2, F.KEEP_EXTRA_DAYS)
    assert.equal(30, F.KEEP_DAYS)
    assert.equal(200, F.MAX_PER_CHAR)
  end)

  describe("the rule", function()
    local floors = {
      { usual = 2000000, floor = 100000 },
      { usual = 1999, floor = 100 }, -- 99.95, up
      { usual = 20, floor = 1 },
    }
    for _, case in ipairs(floors) do
      it(("puts the floor at 5%% of %d, rounded up"):format(case.usual), function()
        assert.equal(case.floor, F.Floor(case.usual))
      end)
    end

    local grid = {
      { post = 1900000, unit = 1900000 },
      { post = 1900001, unit = 1900100 },
      { post = 1852500, unit = 1852500 },
      { post = 99, unit = 100 },
    }
    for _, case in ipairs(grid) do
      it(("posts %d on the silver grid, rounded up, at %d"):format(case.post, case.unit), function()
        assert.equal(case.unit, F.PostGrid(case.post))
      end)
    end

    -- The least SELL asks for a piece held its hold: 5% of the usual price, read back from the post
    -- (95% of it), and with a vendor price the least a sale beats the vendor by after the 5% cut and
    -- one 24-hour deposit; the larger, on the silver grid, rounded up.
    local bounds = {
      { post = 1900000, bound = 100000 },
      { post = 1900000, vendor = 0, bound = 100000 },
      { post = 1900000, vendor = 1991, bound = 100000 }, -- (1991 + 1197) / 95% = 3356, under the 5%
      { post = 1900000, vendor = 200000, bound = 336900 }, -- (200000 + 120000) / 95% = 336843, up
      { post = 1852500, bound = 97500 },
      { post = 1900100, bound = 100100 }, -- 100005.3, up
    }
    for _, case in ipairs(bounds) do
      it(("bounds a post of %d with a vendor price of %s at %d"):format(case.post, tostring(case.vendor), case.bound),
        function()
          assert.equal(case.bound, F.SellBound(case.post, case.vendor))
        end)
    end

    -- One 24-hour post: three times the 8-hour deposit (20% of the vendor price, rounded up).
    local deposits = { { vendor = 1991, deposit = 1197 }, { vendor = 2500, deposit = 1500 }, { vendor = nil, deposit = 0 } }
    for _, case in ipairs(deposits) do
      it(("asks a deposit of %d for a vendor price of %s"):format(case.deposit, tostring(case.vendor)), function()
        assert.equal(case.deposit, F.Deposit(case.vendor))
      end)
    end

    it("makes the post after the 5% cut, less the lot and one deposit", function()
      assert.equal(1805000 - 1400000 - 1197, F.Profit(1900000, 1400000, 1197))
      assert.equal(1805000 - 1400000, F.Profit(1900000, 1400000, 0))
    end)

    it("reads an item's rule from G: its floor, its buy line, its post on the grid and its hold", function()
      gear[30001].post = 1900050
      assert.same({ usual = 2000000, buy = 1400000, floor = 100000, post = 1900100, holdDays = 5 }, F.Rule(30001))
    end)

    it("has no rule for an item G leaves out, or without G", function()
      assert.is_nil(F.Rule(42))
      rule = nil
      assert.is_nil(F.Rule(30001))
    end)
  end)

  describe("the screen", function()
    local window = {
      { name = "at the buy line", unit = 1400000, sighted = true },
      { name = "between the floor and the buy line", unit = 700000, sighted = true },
      { name = "at the floor", unit = 100000, sighted = true },
      { name = "a copper over the buy line", unit = 1400001, sighted = false },
      { name = "a copper under the floor", unit = 99999, sighted = false },
    }
    for _, case in ipairs(window) do
      it((case.sighted and "takes a lot " or "leaves a lot ") .. case.name, function()
        local s = F.Sighting(30001, case.unit, NOW)
        if case.sighted then
          assert.same({ kind = "gearflip", usual = 2000000, buy = 1400000, floor = 100000, post = 1900000,
            deposit = 1197, holdDays = 5 }, s)
        else
          assert.is_nil(s)
        end
      end)
    end

    it("says nothing of an item G leaves out", function()
      assert.is_nil(F.Sighting(42, 100, NOW))
    end)

    it("ends at a held piece, in the window or out of it", function()
      carried[30001] = 1
      assert.is_false(F.Sighting(30001, 1400000, NOW))
      assert.is_false(F.Sighting(30001, 5, NOW))
    end)

    it("takes a lot again once a record is past its hold and two days and no piece is there", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW - 8 * DAY)
      assert.equal("gearflip", F.Sighting(30001, 1400000, NOW).kind)
    end)

    -- A deposit of 0 for a vendor price nobody knows would overstate what the piece makes.
    it("makes no sighting of an item whose vendor price nobody knows", function()
      F.ConfirmedVendorUnit = function() return nil end
      assert.is_nil(F.Sighting(30001, 1400000, NOW))
    end)

    describe("reads the vendor price", function()
      local sellPrice
      before_each(function()
        sellPrice = 2500
        GC.db = {}
        helper.loadModule("Core/ForeverValue.lua", GC)
        _G.C_Item = { GetItemInfo = function(itemID)
          if itemID ~= 30001 or not sellPrice then return nil end
          return "Gleaming Blade", "link", 4, 60, 55, "Weapon", "Sword", 1, "INVTYPE_WEAPON", 135274, sellPrice
        end }
        -- The module's own reader, not the stub above.
        helper.loadModule("Core/ForeverGearFlips.lua", GC)
        F.Char = function() return CHAR end
        F.CountOf = function(itemID) return carried[itemID] or 0 end
      end)
      after_each(function() _G.C_Item = nil end)

      it("the client answers when none is kept, and keeps it", function()
        assert.equal(1500, F.Sighting(30001, 1400000, NOW).deposit)
        sellPrice = nil
        assert.equal(1500, F.Sighting(30001, 1400000, NOW).deposit)
      end)

      -- A hotfix may reprice an item at a vendor with the game version unchanged (Maker's Spark,
      -- 2026-12-08): a price kept from an earlier session is not one a buy stands on.
      it("as the client gives it this session, over one kept from before", function()
        GC.db.foreverItemInfo = { [30001] = 1991 * 8 + 4 }
        assert.equal(1500, F.Sighting(30001, 1400000, NOW).deposit)
        assert.equal(2500 * 8 + 4, GC.db.foreverItemInfo[30001])
      end)

      it("and makes no sighting on a kept price alone while the client has not answered, saying it asked", function()
        GC.db.foreverItemInfo = { [30001] = 1991 * 8 + 4 }
        sellPrice = nil
        assert.same({ nil, true }, { F.Sighting(30001, 1400000, NOW) })
        assert.equal(1991, F.VendorUnit(30001)) -- SELL's bound still has the kept one
      end)

      it("and makes no sighting while neither knows it, saying it asked", function()
        sellPrice = nil
        assert.same({ nil, true }, { F.Sighting(30001, 1400000, NOW) })
      end)

      it("and waits on nothing for a lot outside the window", function()
        GC.db.foreverItemInfo = { [30001] = 1991 * 8 + 4 }
        sellPrice = nil
        assert.same({}, { F.Sighting(30001, 1400001, NOW) })
      end)
    end)
  end)

  describe("without G", function()
    it("offers nothing to buy, and SELL still prices the piece it bought by its record", function()
      assert.is_true(F.Record(CHAR, 30001, 1900000, 5, NOW - DAY))
      local position = { itemID = 30001, positionKey = "item:30001:60:0:0" }
      local listed = F.ForPosition(position, NOW)
      assert.equal(1900000, listed.post)
      rule, gear = nil, {}
      assert.is_nil(F.Rule(30001))
      assert.is_nil(F.Sighting(30001, 1300000, NOW))
      assert.same(listed, F.ForPosition(position, NOW))
      -- A piece no gear flip row bought stays SELL's as any other.
      assert.is_nil(F.ForPosition({ itemID = 30002, positionKey = "item:30002:60:0:0" }, NOW))
      assert.same({ at = NOW - DAY, post = 1900000, holdDays = 5 }, F.Live(CHAR, 30001, NOW))
      assert.same({ at = NOW - DAY, post = 1900000, holdDays = 5 }, root.foreverGearFlips.chars[CHAR][30001])
    end)
  end)

  describe("the record", function()
    it("is made by the first write, never by a read", function()
      assert.is_nil(F.Live(CHAR, 30001, NOW))
      assert.is_false(F.Held(CHAR, 30001, NOW))
      assert.is_nil(root.foreverGearFlips)
      assert.is_true(F.Record(CHAR, 30001, 1900000, 5, NOW))
      assert.same({ v = 1, chars = { [CHAR] = { [30001] = { at = NOW, post = 1900000, holdDays = 5 } } } },
        root.foreverGearFlips)
    end)

    local refused = {
      { name = "a character without a realm", args = { "Aya", 30001, 1900000, 5, NOW } },
      { name = "a character with an empty realm", args = { "Aya-", 30001, 1900000, 5, NOW } },
      { name = "an item id that is not whole", args = { CHAR, 30001.5, 1900000, 5, NOW } },
      { name = "no post price", args = { CHAR, 30001, nil, 5, NOW } },
      { name = "a post price off the silver grid", args = { CHAR, 30001, 1900050, 5, NOW } },
      { name = "a hold that is not a whole number of days", args = { CHAR, 30001, 1900000, 2.5, NOW } },
      { name = "no time", args = { CHAR, 30001, 1900000, 5, nil } },
    }
    for _, case in ipairs(refused) do
      it("writes nothing for " .. case.name, function()
        local a = case.args
        assert.is_false(F.Record(a[1], a[2], a[3], a[4], a[5]))
        assert.is_nil(root.foreverGearFlips)
      end)
    end

    it("keeps the strategy's post and what the piece cost when it is given both", function()
      assert.is_true(F.Record(CHAR, 30001, 1599900, 5, NOW, 1900000, 1300000))
      local kept = { at = NOW, post = 1599900, holdDays = 5, top = 1900000, paid = 1300000 }
      assert.same(kept, root.foreverGearFlips.chars[CHAR][30001])
      assert.same(kept, F.Live(CHAR, 30001, NOW))
    end)

    local partial = {
      { name = "no cost", top = 1900000 },
      { name = "no strategy's post", paid = 1300000 },
      { name = "a strategy's post off the silver grid", top = 1900050, paid = 1300000 },
      { name = "a strategy's post under the post", top = 1500000, paid = 1300000 },
      { name = "a cost that is not whole", top = 1900000, paid = 1300000.5 },
    }
    for _, case in ipairs(partial) do
      it("is written without the two for " .. case.name, function()
        assert.is_true(F.Record(CHAR, 30001, 1599900, 5, NOW, case.top, case.paid))
        assert.same({ at = NOW, post = 1599900, holdDays = 5 }, F.Live(CHAR, 30001, NOW))
      end)
    end

    -- Kept a month after its buy, the life of the mail the piece came in: SELL prices the piece by it
    -- all that time. It holds the item against a second buy only for its hold and two days more.
    it("is kept 30 days after its buy", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW)
      assert.same({ at = NOW, post = 1900000, holdDays = 5 }, F.Live(CHAR, 30001, NOW + 30 * DAY - 1))
      assert.is_nil(F.Live(CHAR, 30001, NOW + 30 * DAY))
      assert.is_nil(F.Live("Other-Firemaw", 30001, NOW))
    end)

    it("holds the item for its hold and two days more, and past that only a piece there does", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW)
      assert.is_true(F.Held(CHAR, 30001, NOW + 7 * DAY - 1))
      assert.is_false(F.Held(CHAR, 30001, NOW + 8 * DAY))
      carried[30001] = 1
      assert.is_true(F.Held(CHAR, 30001, NOW + 8 * DAY))
    end)

    it("prunes what is older than 30 days at the next write", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW)
      F.Record("Other-Firemaw", 30002, 1000000, 1, NOW)
      F.Record(CHAR, 30003, 1000000, 5, NOW + 3 * DAY)
      local chars = root.foreverGearFlips.chars
      assert.is_not_nil(chars[CHAR][30001])
      assert.is_not_nil(chars["Other-Firemaw"][30002])
      F.Record(CHAR, 30004, 1000000, 5, NOW + 31 * DAY)
      assert.is_nil(chars[CHAR][30001])
      assert.is_nil(chars["Other-Firemaw"]) -- and the character goes with its last record
      assert.is_not_nil(chars[CHAR][30003])
    end)

    it("is not read once 30 days old, written or not", function()
      root.foreverGearFlips = { v = 1, chars = { [CHAR] = { [30001] = { at = NOW - 31 * DAY, post = 1900000,
        holdDays = 5 } } } }
      assert.is_nil(F.Live(CHAR, 30001, NOW))
      assert.is_false(F.Held(CHAR, 30001, NOW))
      assert.is_nil(F.ForPosition({ itemID = 30001, positionKey = "item:30001:60:0:0" }, NOW))
    end)

    it("keeps at most 200 per character, the oldest going first", function()
      for i = 1, 201 do F.Record(CHAR, 40000 + i, 100, 5, NOW + i) end
      local items, count = root.foreverGearFlips.chars[CHAR], 0
      for _ in pairs(items) do count = count + 1 end
      assert.equal(200, count)
      assert.is_nil(items[40001])
      assert.is_not_nil(items[40002])
      assert.is_not_nil(items[40201])
    end)

    it("leaves a store a newer GoldCap wrote exactly as it is", function()
      root.foreverGearFlips = { v = 2, chars = { [CHAR] = { [30001] = { at = NOW, post = 1900000, holdDays = 5 } } } }
      assert.is_false(F.Record(CHAR, 30002, 1000000, 5, NOW))
      assert.is_nil(F.Live(CHAR, 30001, NOW))
      F.Sold(30001, NOW + 1, CTX)
      F.Bought(CTX, { itemID = 30002, forever = "gearflip", postUnit = 1000000, holdDays = 5 }, 1, NOW)
      assert.same({ v = 2, chars = { [CHAR] = { [30001] = { at = NOW, post = 1900000, holdDays = 5 } } } },
        root.foreverGearFlips)
    end)

    it("is never written where there is no save to write to (retail)", function()
      GC.ForeverScan = nil
      assert.is_false(F.Record(CHAR, 30001, 1900000, 5, NOW))
      assert.is_nil(F.Live(CHAR, 30001, NOW))
    end)

    describe("a buy", function()
      it("from a gear flip row writes the piece with that day's post on the grid and its hold", function()
        F.Bought(CTX, { itemID = 30001, forever = "gearflip", postUnit = 1900000, holdDays = 5 }, 1, NOW)
        assert.same({ at = NOW, post = 1900000, holdDays = 5 }, F.Live(CHAR, 30001, NOW))
      end)

      it("from any other row writes no record, and the piece still counts as held this session", function()
        F.Bought(CTX, { itemID = 30001, forever = "market" }, 1, NOW)
        assert.is_nil(root.foreverGearFlips)
        assert.is_true(F.Held(CHAR, 30001, NOW))
      end)
    end)

    describe("a sale", function()
      it("by this character after the buy ends the record and the session's buy", function()
        F.Bought(CTX, { itemID = 30001, forever = "gearflip", postUnit = 1900000, holdDays = 5 }, 1, NOW)
        F.Sold(30001, NOW + DAY, CTX)
        assert.is_nil(F.Live(CHAR, 30001, NOW + DAY))
        assert.is_false(F.Held(CHAR, 30001, NOW + DAY))
      end)

      it("from before the buy leaves it", function()
        F.Record(CHAR, 30001, 1900000, 5, NOW)
        F.Sold(30001, NOW - 1, CTX)
        assert.is_not_nil(F.Live(CHAR, 30001, NOW))
      end)

      it("by another character leaves it", function()
        F.Record(CHAR, 30001, 1900000, 5, NOW)
        F.Sold(30001, NOW + 1, { char = "Other-Firemaw", region = "eu" })
        assert.is_not_nil(F.Live(CHAR, 30001, NOW))
      end)
    end)
  end)

  describe("a held piece", function()
    local function holdings(char, place, count)
      root.holdings = root.holdings or { v = 1, chars = {} }
      root.holdings.chars[char] = root.holdings.chars[char] or {}
      root.holdings.chars[char][place] = { at = NOW, full = true, items = { [30001] = count } }
    end

    local sources = {
      { name = "a live record", held = true, set = function() F.Record(CHAR, 30001, 1900000, 5, NOW) end },
      { name = "a record past its hold and two days", held = false,
        set = function() F.Record(CHAR, 30001, 1900000, 5, NOW - 8 * DAY) end },
      { name = "a record past its hold and two days, with the piece in the bags", held = true, set = function()
        F.Record(CHAR, 30001, 1900000, 5, NOW - 8 * DAY)
        carried[30001] = 1
      end },
      { name = "the bags or the bank", held = true, set = function() carried[30001] = 1 end },
      { name = "a lot up on the auction house, read this session", held = true, set = function()
        GC.SellState = { ownedRead = true, ownedLots = { { itemID = 30001, quantity = 1 } } }
      end },
      { name = "the auctions place of the save, before this session's read", held = true, set = function()
        holdings(CHAR, "auctions", 1)
      end },
      { name = "the auctions place of the save, once this session's read holds none", held = false, set = function()
        holdings(CHAR, "auctions", 1)
        GC.SellState = { ownedRead = true, ownedLots = {} }
      end },
      { name = "the mail place of the save", held = true, set = function() holdings(CHAR, "mail", 1) end },
      { name = "the bank place of the save, while the bank has not been opened this session", held = true,
        set = function() holdings(CHAR, "bank", 1) end },
      { name = "the bank place of the save, once the bank was opened this session", held = false, set = function()
        holdings(CHAR, "bank", 1)
        GC.HoldingsRecord = { bankOpened = true }
      end },
      { name = "this session's buy", held = true, set = function() F.Bought(CTX, { itemID = 30001 }, 1, NOW) end },
      { name = "another character's mail and lots", held = false, set = function()
        holdings("Other-Firemaw", "mail", 1)
        holdings("Other-Firemaw", "auctions", 1)
      end },
      { name = "a holdings save a newer GoldCap wrote", held = false, set = function()
        holdings(CHAR, "mail", 1)
        root.holdings.v = 2
      end },
      { name = "nothing at all", held = false, set = function() end },
    }
    for _, case in ipairs(sources) do
      it((case.held and "is held through " or "is not held through ") .. case.name, function()
        case.set()
        assert.equal(case.held, F.Held(CHAR, 30001, NOW))
      end)
    end

    it("is asked of the character at the keyboard now", function()
      carried[30001] = 1
      assert.is_true(F.HeldNow(30001))
    end)
  end)

  describe("SELL's figures", function()
    local function position(fields)
      local p = { itemID = 30001, positionKey = "item:30001:60:0:0", batches = {} }
      for k, v in pairs(fields or {}) do p[k] = v end
      return p
    end

    it("are nil for a piece no gear flip row bought, whatever G lists and whenever it was bought", function()
      local p = position({ batches = { { acquiredAt = NOW - 10 * DAY, remainingQty = 1 } } })
      assert.is_nil(F.ForPosition(p, NOW))
    end)

    it("post a recorded piece at its post for 24 hours, from its buy", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW - 2 * DAY)
      local p = position({ batches = { { acquiredAt = NOW - 9 * DAY, remainingQty = 1 } } })
      assert.same({ post = 1900000, holdDays = 5, at = NOW - 2 * DAY, days = 2, pastHold = false, durationIndex = 3 },
        F.ForPosition(p, NOW))
    end)

    it("post a recorded piece at its buy day's post, whatever G says today", function()
      F.Record(CHAR, 30001, 1800000, 5, NOW - DAY)
      gear[30001].post = 2000000
      local flip = F.ForPosition(position(), NOW)
      assert.equal(1800000, flip.post)
      assert.equal(NOW - DAY, flip.at)
      assert.equal(1, flip.days)
    end)

    it("still know a recorded piece G no longer lists", function()
      F.Record(CHAR, 30001, 1800000, 4, NOW - DAY)
      gear[30001] = nil
      local flip = F.ForPosition(position(), NOW)
      assert.equal(1800000, flip.post)
      assert.equal(4, flip.holdDays)
    end)

    local holds = {
      { held = 5 * DAY - 1, days = 4, past = false },
      { held = 5 * DAY, days = 5, past = true },
      { held = 6 * DAY + 5, days = 6, past = true },
    }
    for _, case in ipairs(holds) do
      it(("say %d days held%s"):format(case.days, case.past and ", past the hold" or ""), function()
        F.Record(CHAR, 30001, 1900000, 5, NOW - case.held)
        local flip = F.ForPosition(position(), NOW)
        assert.equal(case.days, flip.days)
        assert.equal(case.past, flip.pastHold)
      end)
    end

    it("bound a piece past its hold by 5% of its usual price, or by what beats the vendor", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW - 5 * DAY)
      assert.equal(100000, F.ForPosition(position(), NOW).bound)
      F.VendorUnit = function() return 200000 end
      assert.equal(336900, F.ForPosition(position(), NOW).bound)
      F.VendorUnit = function() return nil end
      assert.equal(100000, F.ForPosition(position(), NOW).bound)
    end)

    it("price a piece still unsold past its hold and two days at market, while the record is kept", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW - 8 * DAY)
      local flip = F.ForPosition(position(), NOW)
      assert.same({ 1900000, 8, true }, { flip.post, flip.days, flip.pastHold })
    end)

    it("are nil once the record has ended, and for a commodity", function()
      F.Record(CHAR, 30001, 1900000, 5, NOW - 30 * DAY)
      assert.is_nil(F.ForPosition(position(), NOW))
      F.Record(CHAR, 30001, 1900000, 5, NOW)
      assert.is_nil(F.ForPosition(position({ positionKey = "commodity:30001" }), NOW))
    end)
  end)
end)
