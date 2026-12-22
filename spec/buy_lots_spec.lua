local helper = require("spec.spec_helper")

-- A gear line's lots (Core/BuyLots.lua). A search row is N identical auctions and its
-- buyoutAmount is what ONE of them costs; PlaceBid buys one.
describe("BuyLots", function()
  local L
  before_each(function() L = helper.loadModule("Core/BuyLots.lua").BuyLots end)

  local function row(id, buyout, qty, over)
    local r = { auctionID = id, buyoutAmount = buyout, quantity = qty or 1, containsOwnerItem = false,
      itemKey = { itemID = 7, itemLevel = 20, itemSuffix = 0 } }
    for k, v in pairs(over or {}) do r[k] = v end
    return r
  end

  it("turns rows into lots, cheapest first, one buyout per lot", function()
    local lots = L.FromRows({ row(3, 1000, 2), row(1, 900, 4), row(2, 1900, 1) })
    assert.same({ 1, 3, 2 }, { lots[1].auctionID, lots[2].auctionID, lots[3].auctionID })
    assert.equal(900, lots[1].buyout)
    assert.equal(4, lots[1].count)
  end)

  -- Review Focus 3.
  it("never offers the player's own lot, or one with no buyout", function()
    -- The bid-only row is written out whole: `{ buyoutAmount = nil }` cannot remove a key in Lua.
    local bidOnly = { auctionID = 2, quantity = 1, containsOwnerItem = false, minBid = 400,
      itemKey = { itemID = 7, itemLevel = 20, itemSuffix = 0 } }
    local lots = L.FromRows({ row(1, 500, 1, { containsOwnerItem = true }), bidOnly, row(3, 900, 1) })
    assert.equal(1, #lots)
    assert.equal(3, lots[1].auctionID)
  end)

  it("keeps each lot's item level and suffix", function()
    local lots = L.FromRows({ row(1, 900, 1, { itemKey = { itemID = 7, itemLevel = 25, itemSuffix = 1019,
      battlePetSpeciesID = 0 } }) })
    assert.same({ 25, 1019, 0 }, { lots[1].itemLevel, lots[1].itemSuffix, lots[1].species })
  end)

  -- WoW: Forever's browse by an item's name names each variant with its cheapest price
  -- (GC.Buy._StepByName): one lot apiece at that price, never bid on, until its own key is read.
  it("turns the variants a browse by name named into one lot each, cheapest first", function()
    local lots = L.FromVariants({
      { itemLevel = 11, itemSuffix = 14300, battlePetSpeciesID = 0, floor = 700 },
      { itemLevel = 11, itemSuffix = 14301, floor = 400 },
      { itemLevel = 11, itemSuffix = 14302, floor = 0 },
    })
    assert.same({
      { auctionID = 0, buyout = 400, count = 1, itemLevel = 11, itemSuffix = 14301, species = 0 },
      { auctionID = 0, buyout = 700, count = 1, itemLevel = 11, itemSuffix = 14300, species = 0 },
    }, lots)
    assert.same({}, L.FromVariants(nil))
  end)

  it("swaps an armed variant's stand-in for its real lots and keeps the other variants", function()
    local all = L.FromVariants({ { itemLevel = 11, itemSuffix = 1, floor = 400 }, { itemLevel = 11, itemSuffix = 2, floor = 700 } })
    local fresh = L.FromRows({ { auctionID = 5, buyoutAmount = 450, quantity = 1, containsOwnerItem = false,
      itemKey = { itemID = 7, itemLevel = 11, itemSuffix = 1 } } })
    local lots = L.Replace(all, fresh, { itemLevel = 11, itemSuffix = 1 })
    assert.equal(2, #lots)
    assert.same({ 5, 450 }, { lots[1].auctionID, lots[1].buyout })
    assert.same({ 0, 700, 2 }, { lots[2].auctionID, lots[2].buyout, lots[2].itemSuffix })
  end)

  describe("Groups", function()
    local LOTS
    before_each(function() LOTS = L.FromRows({ row(1, 900, 4), row(2, 1000, 2), row(3, 1900, 1), row(4, 2500, 1) }) end)
    it("groups by price, cheapest first, three at most, marking what is over the cap", function()
      assert.same({ { buyout = 900, count = 4, over = false }, { buyout = 1000, count = 2, over = false },
        { buyout = 1900, count = 1, over = true } }, L.Groups(LOTS, 1170))
    end)
    it("adds the counts of two rows at one price", function()
      local lots = L.FromRows({ row(1, 900, 4), row(5, 900, 3) })
      assert.same({ { buyout = 900, count = 7, over = false } }, L.Groups(lots, 1000))
    end)
    it("leaves out lots below the line's item level", function()
      local lots = L.FromRows({ row(1, 500, 1, { itemKey = { itemLevel = 10 } }), row(2, 900, 1) })
      assert.equal(900, L.Groups(lots, 1000, 20)[1].buyout)
    end)
    it("marks nothing over with no cap", function()
      assert.is_false(L.Groups(LOTS, nil)[1].over)
    end)
  end)

  describe("Next", function()
    local LOTS
    before_each(function() LOTS = L.FromRows({ row(1, 900, 4), row(2, 1000, 2), row(3, 1900, 1) }) end)
    local cases = {
      { "the cheapest lot at or under the cap", 1170, nil, 100000, 1, nil },
      { "a lot exactly at the cap", 900, nil, 100000, 1, nil },
      { "nothing without a cap", nil, nil, 100000, nil, "nocap" },
      { "nothing when the cheapest is over the cap", 800, nil, 100000, nil, "over" },
      { "nothing the wallet cannot pay", 1170, nil, 850, nil, "wallet" },
      { "no money given means no wallet limit", 1170, nil, nil, 1, nil },
    }
    for _, case in ipairs(cases) do
      it(case[1], function()
        local lot, why = L.Next(LOTS, case[2], case[3], case[4])
        assert.equal(case[5], lot and lot.auctionID or nil)
        assert.equal(case[6], why)
      end)
    end
    it("skips lots below the item level", function()
      local lots = L.FromRows({ row(1, 500, 1, { itemKey = { itemLevel = 10 } }), row(2, 900, 1) })
      assert.equal(2, L.Next(lots, 1000, 20, 100000).auctionID)
    end)
    it("says none for an empty list", function()
      local lot, why = L.Next({}, 1000, nil, 100000)
      assert.is_nil(lot)
      assert.equal("none", why)
    end)
  end)

  it("swaps one variant's lots for its fresh read and keeps the others", function()
    local all = L.FromRows({ row(1, 900, 4), row(2, 1000, 2), row(3, 800, 1, { itemKey = { itemLevel = 25 } }) })
    local fresh = L.FromRows({ row(2, 1000, 2) })
    local lots = L.Replace(all, fresh, { itemID = 7, itemLevel = 20, itemSuffix = 0, battlePetSpeciesID = 0 })
    assert.same({ 3, 2 }, { lots[1].auctionID, lots[2].auctionID })
  end)

  it("gives the tooltip and the raise a ladder: one level per lot row", function()
    local lots = L.FromRows({ row(1, 900, 4), row(2, 1000, 2) })
    assert.same({ { unit = 900, qty = 4 }, { unit = 1000, qty = 2 } }, L.AsLevels(lots))
  end)

  -- The HERO plan (13.11): a line may name the versions it buys (bonus keys, Core/BuyRun.lua's
  -- `version`), and a lot of any other version is never bid on. Links from the HERO probe (P1).
  describe("a line that names its versions", function()
    local EAGLE = "|cnIQ2:|Hitem:15210::::::::17:1488:::1:12718::::::|h[Raider Shortsword of the Eagle]|h|r"
    local OWL = "|cnIQ2:|Hitem:15210::::::::17:1488:::1:12720::::::|h[Raider Shortsword of the Owl]|h|r"
    local OWL_SEARCHED = "|cnIQ2:|Hitem:15210::::::::17:1488::1:1:12720:1:28:5244:::::|h[Raider Shortsword of the Owl]|h|r"
    local EAGLE_ONLY = { ["12718"] = true }
    local function at(id, buyout, link, suffix)
      return row(id, buyout, 1, { itemLink = link, itemKey = { itemID = 15210, itemLevel = 20, itemSuffix = suffix or 0 } })
    end

    before_each(function()
      local GC = helper.loadModule("Core/ForeverGear.lua")
      L = helper.loadModule("Core/BuyLots.lua", GC).BuyLots
    end)

    it("reads each row's version from its link", function()
      local lots = L.FromRows({ at(1, 10, OWL), at(2, 20, OWL_SEARCHED), at(3, 30, EAGLE), at(4, 40, nil) })
      assert.same({ "12720", "12720", "12718" }, { lots[1].ver, lots[2].ver, lots[3].ver })
      assert.is_nil(lots[4].ver)
    end)

    it("never bids on another version of a pinned line, however cheap", function()
      local lots = L.FromRows({ at(1, 10, OWL), at(2, 20, EAGLE), at(3, 15, nil) })
      assert.equal(2, L.Next(lots, 1000, nil, 100000, EAGLE_ONLY).auctionID)
      assert.same({ { buyout = 20, count = 1, over = false } }, L.Groups(lots, 1000, nil, nil, EAGLE_ONLY))
      assert.same({ { unit = 20, qty = 1 } }, L.AsLevels(lots, nil, EAGLE_ONLY))
      -- Only the Owl on sale: nothing to buy, and the cap is not what stands in the way.
      local lot, why = L.Next(L.FromRows({ at(1, 10, OWL) }), 1000, nil, 100000, EAGLE_ONLY)
      assert.is_nil(lot)
      assert.equal("none", why)
    end)

    it("arms an unread browse variant of a pinned line, never bids on its rows unless they match", function()
      local variants = L.FromVariants({ { itemLevel = 20, itemSuffix = 14301, floor = 400 },
        { itemLevel = 20, itemSuffix = 14300, floor = 700 }, { itemLevel = 20, itemSuffix = 14302, floor = 300 } })
      variants[1].ver = "12720"                                   -- its sample link named the Owl
      -- The Owl's variant is never armed; of the others, not read yet, the cheapest is.
      local armed = L.Next(variants, 1000, nil, 100000, EAGLE_ONLY)
      assert.equal(14301, armed.itemSuffix)
      assert.equal(0, armed.auctionID)
      -- Its own key answers with the Owl after all: nothing there to bid on...
      local rows = L.FromRows({ at(5, 410, OWL_SEARCHED, 14301) })
      assert.is_nil(L.Next(rows, 1000, nil, 100000, EAGLE_ONLY))
      -- ...and the next variant not read yet is armed in its place.
      local all = L.Replace(variants, rows, { itemLevel = 20, itemSuffix = 14301 })
      assert.equal(14300, L.Next(all, 1000, nil, 100000, EAGLE_ONLY).itemSuffix)
      -- Its rows are the Eagle: that lot is bid on.
      rows = L.FromRows({ at(6, 690, EAGLE, 14300) })
      assert.equal(6, L.Next(rows, 1000, nil, 100000, EAGLE_ONLY).auctionID)
    end)

    it("leaves a line with no version as it was", function()
      local lots = L.FromRows({ at(1, 10, OWL), at(2, 20, EAGLE), at(3, 15, nil) })
      local variants = L.FromVariants({ { itemLevel = 20, itemSuffix = 14301, floor = 5 } })
      variants[1].ver = "12720"
      for _, list in ipairs({ lots, variants }) do
        assert.same({ L.Next(list, 1000, nil, 100000) }, { L.Next(list, 1000, nil, 100000, nil) })
        assert.same(L.Groups(list, 1000), L.Groups(list, 1000, nil, nil, nil))
        assert.same(L.AsLevels(list), L.AsLevels(list, nil, nil))
      end
      assert.equal(1, L.Next(lots, 1000, nil, 100000).auctionID)  -- the cheapest, whatever its version
      assert.equal(3, #L.AsLevels(lots))
    end)
  end)

  -- What a line's reads left it with, for a second look at the same item (GC.Buy._StepByName).
  it("takes the bought auction out of its row, and the row with its last one", function()
    local lots = { { auctionID = 1, buyout = 85, count = 2 }, { auctionID = 2, buyout = 88, count = 1 } }
    local left = L.Without(lots, 1)
    assert.same({ { auctionID = 1, buyout = 85, count = 1 }, { auctionID = 2, buyout = 88, count = 1 } }, left)
    assert.equal(2, lots[1].count) -- the read itself is not touched
    assert.same({ { auctionID = 2, buyout = 88, count = 1 } }, L.Without(left, 1))
    assert.same({}, L.Without(nil, 1))
  end)

  it("hands lots known from before back as variants to read, never as ones to bid on", function()
    local lots = { { auctionID = 7, buyout = 85, count = 2, itemLevel = 11, itemSuffix = 14300, species = 0, ver = "12718" } }
    assert.same({ { auctionID = 0, buyout = 85, count = 2, itemLevel = 11, itemSuffix = 14300, species = 0, ver = "12718" } },
      L.Known(lots))
    assert.equal(7, lots[1].auctionID)
  end)

  -- Owner's recording, 22.12: three with two at 1g 50s and one at 2g 10s said they cost 4g 50s.
  it("adds up what a count comes to, each lot at its own price and the missing ones at the last", function()
    local lots = L.FromRows({ row(1, 15030, 2), row(2, 21000, 1), row(3, 30000, 1, { itemKey = { itemID = 7, itemLevel = 25 } }) })
    assert.equal(15030, L.Cost(lots, 1))
    assert.equal(2 * 15030 + 21000, L.Cost(lots, 3))
    assert.equal(2 * 15030 + 21000 + 3 * 30000, L.Cost(lots, 6))
    assert.equal(30000, L.Cost(lots, 1, 25))
    assert.is_nil(L.Cost(lots, 1, 40))
    assert.is_nil(L.Cost(nil, 1))
  end)
end)
