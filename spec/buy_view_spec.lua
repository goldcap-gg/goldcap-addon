local helper = require("spec.spec_helper")

-- BUY 2.0's view rules (Core/BuyView.lua): pure, so every case is a row in a table.
describe("BuyView", function()
  local V

  before_each(function()
    V = helper.loadModule("Core/BuyView.lua", helper.loadModule("Core/NameMatch.lua")).BuyView
  end)

  local BOOK = { { unit = 67, qty = 53 }, { unit = 68, qty = 156 }, { unit = 69, qty = 24 },
                 { unit = 70, qty = 514 } }

  describe("Ladder", function()
    -- The design's own example: buy 120 of Linen at a 91c cap.
    it("lists the levels the purchase takes from, then the next price up", function()
      assert.same({
        { qty = 53, unit = 67, take = 53, over = false },
        { qty = 156, unit = 68, take = 67, over = false },
        { qty = 24, unit = 69, take = 0, over = false },
      }, V.Ladder(BOOK, 120, 91))
    end)

    local cases = {
      { "a line the first level fills", 10, 91, { { 53, 67, 10, false }, { 156, 68, 0, false } } },
      { "a cap under the cheapest level", 10, 60, { { 53, 67, 0, true } } },
      { "a cap between two levels", 100, 67, { { 53, 67, 53, false }, { 156, 68, 0, true } } },
      { "no cap at all", 120, nil, { { 53, 67, 53, false }, { 156, 68, 67, false }, { 24, 69, 0, false } } },
      { "nothing left to buy", 0, 91, { { 53, 67, 0, false } } },
    }
    for _, case in ipairs(cases) do
      it(case[1], function()
        local want = {}
        for i, r in ipairs(case[4]) do want[i] = { qty = r[1], unit = r[2], take = r[3], over = r[4] } end
        assert.same(want, V.Ladder(BOOK, case[2], case[3]))
      end)
    end

    it("stops at maxRows even while it is still taking", function()
      local rows = V.Ladder(BOOK, 10000, nil, 2)
      assert.equal(2, #rows)
      assert.equal(156, rows[2].take)
    end)

    it("answers an empty list for an empty or missing book", function()
      assert.same({}, V.Ladder({}, 5, 10))
      assert.same({}, V.Ladder(nil, 5, 10))
    end)
  end)

  describe("RaiseTo", function()
    local FINE = { { unit = 186, qty = 26 }, { unit = 187, qty = 264 } }
    local cases = {
      -- The design: cheapest 1s 86c, cap 1s 40c, market 1s 87c -> raise to the market.
      { "the market when it is above the cheapest ask", FINE, 140, 187, 187 },
      { "the cheapest ask when the market is below it", FINE, 140, 150, 186 },
      { "the cheapest ask when there is no market", FINE, 140, nil, 186 },
      { "nothing when the cheapest ask already fits", FINE, 186, 187, nil },
      { "nothing for a line with no cap", FINE, nil, 187, nil },
      { "nothing for an empty book", {}, 140, 187, nil },
      { "nothing for a missing book", nil, 140, 187, nil },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.equal(case[5], V.RaiseTo(case[2], case[3], case[4])) end)
    end
  end)

  describe("ParseAdd", function()
    -- Links as the client really writes them: retail and WoW: Forever both colour an item link by
    -- its quality as |cnIQ<quality>: (the owner's SavedVariables, 2026-10-01: retail |cnIQ2:|Hitem:167184,
    -- Forever |cnIQ1:|Hitem:4668). The quality digit is not a count.
    local GREEN = "|cnIQ2:|Hitem:167184::::::::80:::::|h[Darkmoon Bracers]|h|r"
    local EPIC = "|cnIQ4:|Hitem:4668::::::::40:::::|h[Elixir of 4 Winds]|h|r"
    local OLD = "|cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r"
    local cases = {
      { "a name", "Linen Cloth", { name = "Linen Cloth", qty = 1 } },
      { "a count before the name", "20 Linen Cloth", { name = "Linen Cloth", qty = 20 } },
      { "a count after the name", "Linen Cloth x20", { name = "Linen Cloth", qty = 20 } },
      { "a count with the times sign", "Linen Cloth ×20", { name = "Linen Cloth", qty = 20 } },
      { "a trailing bare count after a name", "Linen Cloth 20", { name = "Linen Cloth", qty = 20 } },
      { "a zero count is one", "0 Linen Cloth", { name = "Linen Cloth", qty = 1 } },
      { "an item id alone", "2589", { itemID = 2589, qty = 1 } },
      { "an item id and an x count after it", "2589 x20", { itemID = 2589, qty = 20 } },
      { "an x count before an item id", "20x 2589", { itemID = 2589, qty = 20 } },
      { "an x count first", "x20 2589", { itemID = 2589, qty = 20 } },
      { "an item id and a times-sign count", "2589 ×20", { itemID = 2589, qty = 20 } },
      { "an item id and a count with x after it", "2589 20x", { itemID = 2589, qty = 20 } },
      -- Two bare numbers say nothing about which is the item: refused, never guessed.
      { "two bare numbers", "2589 20", false },
      { "two bare numbers the other way", "20 2589", false },
      { "an x standing between two numbers", "20 x 2589", false },
      { "a green link", GREEN, { itemID = 167184, qty = 1 } },
      { "an epic link", EPIC, { itemID = 4668, qty = 1 } },
      { "a link and an x count after it", GREEN .. " x5", { itemID = 167184, qty = 5 } },
      { "a count before a link", "5 " .. GREEN, { itemID = 167184, qty = 5 } },
      { "an x count before a link", "x3 " .. EPIC, { itemID = 4668, qty = 3 } },
      { "a bare count after a link", EPIC .. " 3", { itemID = 4668, qty = 3 } },
      { "an old-style coloured link", OLD .. " x5", { itemID = 2589, qty = 5 } },
      { "nothing", "  ", nil },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.same(case[3], V.ParseAdd(case[2])) end)
    end
  end)

  -- WoW: Forever writes a random suffix as one bonus id in the link (the owner's save, 07.12:
  -- item:10164::::::::20:1488::1:1:12753:1:28:5239), and the suffix renames the item. With
  -- keepVersions -- the item box asks the BUY tab, which says yes on WoW: Forever alone -- such a
  -- link's version is the line's; without it, for a link with no bonus id, and for a crafted
  -- piece's (bonus id 3524 in the bags, none on any of its lots in the owner's scan), the item.
  describe("ParseAdd with versions kept", function()
    local GV
    before_each(function()
      local GC = helper.loadModule("Core/NameMatch.lua")
      helper.loadModule("Core/ForeverGear.lua", GC)
      GV = helper.loadModule("Core/BuyView.lua", GC).BuyView
    end)
    local BEAR = "|cnIQ2:|Hitem:10164::::::::20:1488::1:1:12753:1:28:5239:::::|h[Soldier's Shield of the Bear]|h|r"
    local PLAIN = "|cnIQ2:|Hitem:2140::::::::17:1488::::::::::|h[Carving Knife]|h|r"
    local CRAFTED = "|cnIQ2:|Hitem:2308::::::::17:1488:::1:3524::::::|h[Fine Leather Gloves]|h|r"
    -- The client's own names (C_Item.GetItemInfo by id).
    local OWN = { [10164] = "Soldier's Shield", [2140] = "Carving Knife", [2308] = "Fine Leather Gloves" }
    local KEEP = { keepVersions = true, itemName = function(id) return OWN[id] end }
    local cases = {
      { "a link of a random suffix", BEAR, { itemID = 10164, qty = 1, ver = "12753" }, { itemID = 10164, qty = 1 } },
      { "a count before it", "3 " .. BEAR, { itemID = 10164, qty = 3, ver = "12753" }, { itemID = 10164, qty = 3 } },
      { "a link with no bonus id", PLAIN, { itemID = 2140, qty = 1 }, { itemID = 2140, qty = 1 } },
      { "a crafted piece's link", CRAFTED, { itemID = 2308, qty = 1 }, { itemID = 2308, qty = 1 } },
      { "an item id", "10164 x2", { itemID = 10164, qty = 2 }, { itemID = 10164, qty = 2 } },
      { "a name", "Soldier's Shield of the Bear", { name = "Soldier's Shield of the Bear", qty = 1 },
        { name = "Soldier's Shield of the Bear", qty = 1 } },
    }
    for _, case in ipairs(cases) do
      it(case[1], function()
        assert.same(case[3], GV.ParseAdd(case[2], KEEP))
        assert.same(case[4], GV.ParseAdd(case[2]))
      end)
    end

    it("reads each of several links' versions", function()
      local entries = GV.ParseAddMany(BEAR .. ", 2 " .. PLAIN, KEEP)
      assert.same({ "12753", nil }, { entries[1].ver, entries[2].ver })
      assert.same({ 10164, 2140 }, { entries[1].itemID, entries[2].itemID })
      assert.is_nil(GV.ParseAddMany(BEAR)[1].ver)
    end)

    -- Which link is a suffix is told by its name: without the item's own name it cannot be told,
    -- and the link adds the item, as before.
    it("adds the item when the client has not named it", function()
      assert.same({ itemID = 10164, qty = 1 }, GV.ParseAdd(BEAR, { keepVersions = true, itemName = function() return nil end }))
      assert.same({ itemID = 10164, qty = 1 }, GV.ParseAdd(BEAR, { keepVersions = true }))
    end)
  end)

  describe("ParseAddMany", function()
    local LINEN = "|cnIQ1:|Hitem:2589::::::::|h[Linen Cloth]|h|r"
    local WOOL = "|cnIQ1:|Hitem:2592::::::::|h[Wool Cloth]|h|r"
    -- A name with a comma in it, as some clients' item names have.
    local COMMA = "|cnIQ3:|Hitem:12345::::::::|h[Vial of Blood, Thick]|h|r"
    local cases = {
      { "nothing", "  ", nil },
      { "one link", LINEN, { { itemID = 2589, qty = 1, text = LINEN } } },
      { "three links after commas, as three shift-clicks leave them", LINEN .. ", " .. WOOL .. ", 5 " .. COMMA,
        { { itemID = 2589, qty = 1, text = LINEN }, { itemID = 2592, qty = 1, text = WOOL },
          { itemID = 12345, qty = 5, text = "5 " .. COMMA } } },
      { "a comma inside a link's name splits nothing", COMMA .. " x2",
        { { itemID = 12345, qty = 2, text = COMMA .. " x2" } } },
      { "ids with x counts, after semicolons and line breaks", "2589 x20; 2592\n4306 x3",
        { { itemID = 2589, qty = 20, text = "2589 x20" }, { itemID = 2592, qty = 1, text = "2592" },
          { itemID = 4306, qty = 3, text = "4306 x3" } } },
      { "empty entries are skipped", ", 2589,, ;", { { itemID = 2589, qty = 1, text = "2589" } } },
      { "two links with nothing between them are two items", LINEN .. WOOL,
        { { itemID = 2589, qty = 1, text = "|Hitem:2589::::::::|h[Linen Cloth]|h" },
          { itemID = 2592, qty = 1, text = "|Hitem:2592::::::::|h[Wool Cloth]|h" } } },
      { "an entry it cannot read is kept, and said to be", "2589 20, 2592",
        { { bad = true, text = "2589 20" }, { itemID = 2592, qty = 1, text = "2592" } } },
      { "a name is a name", "Linen Cloth x5, 2592",
        { { name = "Linen Cloth", qty = 5, text = "Linen Cloth x5" }, { itemID = 2592, qty = 1, text = "2592" } } },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.same(case[3], V.ParseAddMany(case[2])) end)
    end
  end)

  describe("AppendLink", function()
    local L = "|cnIQ1:|Hitem:2592::::::::|h[Wool Cloth]|h|r"
    local OLD = "|cnIQ1:|Hitem:2589::::::::|h[Linen Cloth]|h|r"
    local cases = {
      { "into an empty box", "", L },
      { "after a link, behind a comma", OLD, OLD .. ", " .. L },
      { "after a link and its count", OLD .. " x5", OLD .. " x5, " .. L },
      { "straight after a count typed for it", "20 ", "20 " .. L },
      { "after a count with no space yet", "20", "20 " .. L },
      { "after an x count", "x5", "x5 " .. L },
      { "after a separator the player typed", OLD .. ";", OLD .. ";" .. L },
      { "after a name, behind a comma", "Linen", "Linen, " .. L },
      { "after an id with its count, behind a comma", "2589 x20", "2589 x20, " .. L },
      { "from nothing at all", nil, L },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.equal(case[3], V.AppendLink(case[2], L)) end)
    end

    it("three appends read back as three items", function()
      local text = ""
      for _, id in ipairs({ 2589, 2592, 4306 }) do
        text = V.AppendLink(text, ("|cnIQ1:|Hitem:%d::::::::|h[Cloth %d]|h|r"):format(id, id))
      end
      local ids = {}
      for i, e in ipairs(V.ParseAddMany(text)) do ids[i] = e.itemID end
      assert.same({ 2589, 2592, 4306 }, ids)
    end)
  end)

  describe("Status", function()
    -- Whole tables, not overrides of a template: `{ cap = nil }` cannot remove a key in Lua.
    local cases = {
      { "done wins over everything", { buy = 0, cap = 100, done = true, vendor = true }, { skipped = true }, "done" },
      { "skipped", { buy = 5, cap = 100, floor = 50 }, { skipped = true }, "skipped" },
      { "a craft line", { buy = 5, cap = 100, kind = "craft" }, {}, "craft" },
      { "a vendor line", { buy = 5, cap = 100, vendor = true, floor = 500 }, {}, "vendor" },
      { "a stranded confirm", { buy = 5, cap = 100, floor = 50 }, { stranded = true }, "stranded" },
      { "not a commodity", { buy = 5, cap = 100, floor = 50 }, { byHand = true }, "lots" },
      -- BUY 2.0 week 2: a lot line is bought here, one lot at a time, so its read can say over.
      { "a lot line with a lot to buy", { buy = 1, cap = 100 }, { byHand = true, quote = "fits" }, "lots" },
      { "a lot line whose read found nothing under the cap", { buy = 1, cap = 100 },
        { byHand = true, quote = "over" }, "over" },
      { "a lot line not read yet", { buy = 1, cap = 100 }, { byHand = true }, "lots" },
      { "the last read found nothing under the cap", { buy = 5, cap = 100, floor = 50 }, { quote = "over" }, "over" },
      { "the last read fits even though NOW says over", { buy = 5, cap = 100, floor = 150 }, { quote = "fits" }, "ready" },
      { "NOW over the cap with no read", { buy = 5, cap = 100, floor = 150 }, {}, "over" },
      { "NOW at the cap", { buy = 5, cap = 100, floor = 100 }, {}, "ready" },
      { "only a market price", { buy = 5, cap = 100, usual = 80 }, {}, "ready" },
      { "no cap and a price", { buy = 5, floor = 999 }, {}, "ready" },
      { "no price at all", { buy = 5 }, {}, "unpriced" },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.equal(case[4], V.Status(case[2], case[3])) end)
    end
  end)

  describe("Matches", function()
    local cases = {
      { "all keeps every status", "vendor", "Linen", "all", nil, true },
      { "nil filter is all", "done", "Linen", nil, nil, true },
      { "to buy keeps ready", "ready", "Linen", "buy", nil, true },
      { "to buy keeps unpriced, lots and stranded", "lots", "Boots", "buy", nil, true },
      { "to buy drops over", "over", "Linen", "buy", nil, false },
      { "over keeps over only", "over", "Linen", "over", nil, true },
      { "done keeps done", "done", "Linen", "done", nil, true },
      { "skipped keeps skipped", "skipped", "Linen", "skipped", nil, true },
      { "search is a plain, case-blind substring", "ready", "Linen Cloth", "all", "cLOT", true },
      { "search is case-blind in Russian too", "ready", "Плотные льняные бинты", "all", "ЛЬНЯН", true },
      { "search misses", "ready", "Linen Cloth", "all", "wool", false },
      { "search with magic characters is literal", "ready", "Linen (Cloth)", "all", "(cl", true },
      { "empty search matches", "ready", "Linen", "all", "", true },
      { "filter and search both have to agree", "vendor", "Linen", "buy", "lin", false },
    }
    for _, case in ipairs(cases) do
      it(case[1], function() assert.equal(case[6], V.Matches(case[2], case[3], case[4], case[5])) end)
    end
  end)

  it("counts progress over the run's own lines, not the reagents a split put under one", function()
    local lines = { { done = true }, { done = false }, { parent = 1, done = true }, { done = true } }
    local done, total = V.Progress(lines)
    assert.equal(2, done)
    assert.equal(3, total)
  end)

  describe("CostOf", function()
    local cases = {
      { "the quote for the whole remaining line", { buy = 10, floor = 5 }, { qty = 10, total = 70 }, 70, false },
      { "a quote for part of the line is an estimate", { buy = 10, floor = 5 }, { qty = 6, total = 30 }, 50, true },
      { "no quote: the floor", { buy = 10, floor = 5, usual = 9 }, nil, 50, true },
      { "no floor: the market", { buy = 10, usual = 9 }, nil, 90, true },
      { "a read still on screen, before the floor and the market", { buy = 10, floor = 5, usual = 9 }, nil, 30, true, 3 },
      { "the quote, before the read it came from", { buy = 10 }, { qty = 10, total = 70 }, 70, false, 3 },
      { "nothing known", { buy = 10 }, nil, nil, nil },
      { "nothing left to buy", { buy = 0, floor = 5 }, nil, nil, nil },
    }
    for _, case in ipairs(cases) do
      it(case[1], function()
        local cost, estimated = V.CostOf(case[2], case[3], case[6])
        assert.equal(case[4], cost)
        assert.equal(case[5], estimated)
      end)
    end
  end)

  describe("MarketNote", function()
    it("says how many scanners and how old for a crowd price", function()
      assert.same({ scanners = 3, age = 720 }, V.MarketNote({ source = "crowd", scanners = 3, at = 1000 }, 1720))
    end)
    it("never reads a clock skew as negative age", function()
      assert.same({ scanners = 1, age = 0 }, V.MarketNote({ source = "crowd", scanners = 1, at = 2000 }, 1000))
    end)
    it("says nothing for any other source", function()
      assert.is_nil(V.MarketNote({ source = "own", at = 1000 }, 1720))
      assert.is_nil(V.MarketNote(nil, 1720))
      assert.is_nil(V.MarketNote({ source = "crowd" }, 1720))
    end)
  end)
end)
