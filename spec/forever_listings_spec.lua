local helper = require("spec.spec_helper")

-- WoW: Forever (Core/ForeverListings.lua, which only GoldCap_Camelot.toc loads): how often an item was
-- put up and how each time ended, read from the ledger's own rows (a player on Discord, 2026-12-18).
describe("how often an item was listed on WoW: Forever", function()
  local GC, entries

  local function row(kind, name, fields)
    local e = { key = kind .. #entries, kind = kind, itemID = 12009, itemName = name, qty = 1,
      char = "Me-1", region = "eu" }
    for k, v in pairs(fields or {}) do e[k] = v end
    entries[#entries + 1] = e
  end

  local function position(fields)
    local p = { itemID = 12009, itemName = "Tundra Ring of the Wolf", positionKey = "item:12009:wolf",
      character = "Me-1", region = "eu", variantKind = "level", ownedLots = {} }
    for k, v in pairs(fields or {}) do p[k] = v end
    return p
  end

  before_each(function()
    entries = {}
    GC = { Ledger = { GetEntries = function() return entries end } }
    helper.loadModule("Core/ForeverListings.lua", GC)
  end)

  it("sums the sales, the returns and the lots up now, and no lot the player took down", function()
    row("sale", "Tundra Ring of the Wolf"); row("sale", "Tundra Ring of the Wolf")
    row("expired", "Tundra Ring of the Wolf"); row("expired", "Tundra Ring of the Wolf"); row("expired", "Tundra Ring of the Wolf")
    row("cancelled", "Tundra Ring of the Wolf")
    row("buy", "Tundra Ring of the Wolf")
    assert.same({ listed = 6, sold = 2, unsold = 3, up = 1 },
      GC.ForeverListings.Of(position({ ownedLots = { { auctionID = 1, quantity = 1 } } })))
  end)

  -- Every version shares the itemID: the name is what tells them apart. A returned lot with no post
  -- record of its own has the plain name and is no version's.
  it("keeps each version of a piece to itself", function()
    row("expired", "Tundra Ring of the Bandit"); row("expired", "Tundra Ring")
    row("expired", "Tundra Ring of the Wolf")
    assert.equal(1, GC.ForeverListings.Of(position()).unsold)
  end)

  it("keeps to the character and the region the position is on", function()
    row("expired", "Tundra Ring of the Wolf", { char = "Alt-1" })
    row("expired", "Tundra Ring of the Wolf", { region = "us" })
    assert.is_nil(GC.ForeverListings.Of(position()))
  end)

  it("says nothing before a lot has ended, for a commodity, or without a name", function()
    row("cancelled", "Tundra Ring of the Wolf")
    assert.is_nil(GC.ForeverListings.Of(position({ ownedLots = { { auctionID = 1, quantity = 1 } } })))
    row("sale", "Linen Cloth", { itemID = 2589, qty = 20 })
    assert.is_nil(GC.ForeverListings.Of(position({ itemID = 2589, itemName = "Linen Cloth", positionKey = "commodity:2589" })))
    row("expired", "Tundra Ring of the Wolf")
    local nameless = position()
    nameless.itemName = nil
    assert.is_nil(GC.ForeverListings.Of(nameless))
  end)

  it("reads the ledger again once a row is added, and past the cap once one replaces another", function()
    row("expired", "Tundra Ring of the Wolf")
    assert.equal(1, GC.ForeverListings.Of(position()).listed)
    row("expired", "Tundra Ring of the Wolf")
    assert.equal(2, GC.ForeverListings.Of(position()).listed)
    table.remove(entries, 1)
    row("sale", "Tundra Ring of the Wolf", { key = "new" })
    assert.same({ listed = 2, sold = 1, unsold = 1, up = 0 }, GC.ForeverListings.Of(position()))
  end)

  -- How many times in a row it came back, what the lowered price goes by (Core/ForeverLowered.lua).
  describe("in a row", function()
    local HOUR = 3600

    it("counts the returns since the last sale", function()
      row("expired", "Tundra Ring of the Wolf", { at = 1 * HOUR })
      row("sale", "Tundra Ring of the Wolf", { at = 10 * HOUR })
      row("expired", "Tundra Ring of the Wolf", { at = 40 * HOUR })
      row("expired", "Tundra Ring of the Wolf", { at = 70 * HOUR })
      assert.equal(2, GC.ForeverListings.Returns(position()))
      row("sale", "Tundra Ring of the Wolf", { at = 90 * HOUR })
      assert.equal(0, GC.ForeverListings.Returns(position()))
    end)

    it("counts copies that came back in one visit to the mailbox once", function()
      for i = 0, 2 do row("expired", "Tundra Ring of the Wolf", { at = 40 * HOUR + i }) end
      assert.equal(1, GC.ForeverListings.Returns(position()))
      row("expired", "Tundra Ring of the Wolf", { at = 41 * HOUR - 1 })
      assert.equal(1, GC.ForeverListings.Returns(position()))
      row("expired", "Tundra Ring of the Wolf", { at = 41 * HOUR })   -- an hour after the first
      assert.equal(2, GC.ForeverListings.Returns(position()))
    end)

    it("reads the rows by their time, not by their order", function()
      row("expired", "Tundra Ring of the Wolf", { at = 70 * HOUR })
      row("expired", "Tundra Ring of the Wolf", { at = 40 * HOUR })
      row("sale", "Tundra Ring of the Wolf", { at = 10 * HOUR })
      assert.equal(2, GC.ForeverListings.Returns(position()))
    end)

    it("counts no other version, character or region, and no lot the player took down", function()
      row("expired", "Tundra Ring of the Bandit", { at = 1 * HOUR })
      row("expired", "Tundra Ring", { at = 5 * HOUR })
      row("expired", "Tundra Ring of the Wolf", { at = 9 * HOUR, char = "Alt-1" })
      row("expired", "Tundra Ring of the Wolf", { at = 13 * HOUR, region = "us" })
      row("cancelled", "Tundra Ring of the Wolf", { at = 17 * HOUR })
      assert.equal(0, GC.ForeverListings.Returns(position()))
    end)

    it("is none for a commodity, and none without a name or a time", function()
      row("expired", "Linen Cloth", { itemID = 2589, at = 1 * HOUR })
      assert.equal(0, GC.ForeverListings.Returns(position({ itemID = 2589, itemName = "Linen Cloth",
        positionKey = "commodity:2589" })))
      row("expired", "Tundra Ring of the Wolf")
      assert.equal(0, GC.ForeverListings.Returns(position()))
      local nameless = position()
      nameless.itemName = nil
      assert.equal(0, GC.ForeverListings.Returns(nameless))
      assert.equal(0, GC.ForeverListings.Returns(nil))
    end)
  end)
end)
