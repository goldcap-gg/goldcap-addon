local helper = require("spec.spec_helper")

-- Core/DealWeek.lua: what WoW: Forever's DEALS board and buy window say about how an item sells,
-- on the owner's own market (EU5 Realm 7 PvE Horde, 01.12, a 168-hour tape): a Raider Shortsword of
-- Power and a Medicine Staff of Agility, as the payload and the client gave them.
describe("DealWeek", function()
  local GC, DW, M

  -- The owner's two rows.
  local SWORD = {
    version = { units = 55, sales = 55, median = 4299, p25 = 3365, perDay = 55 * 24 / 168, hours = 168 },
    item = { units = 1090, sales = 1090, median = 900, p25 = 823, perDay = 1090 * 24 / 168, hours = 168 },
    chance = 44, lot = 823, vendor = 825, up = 1, total = 52,
  }
  local STAFF = {
    version = { units = 40, sales = 40, median = 4000, p25 = 1499, perDay = 40 * 24 / 168, hours = 168 },
    item = { median = 2355 },
    chance = 41, lot = 1494, vendor = 1487, up = 6, total = 122,
  }

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    helper.loadModule("Core/DealCard.lua", GC)
    helper.loadModule("Core/DealWeek.lua", GC)
    DW = GC.DealWeek
    M = GC.Util.FormatMoney
  end)

  after_each(function() _G.GetCoinTextureString = nil end)

  local function near(expected, actual)
    assert.is_true(math.abs(expected - actual) < 1e-4, ("%f, not %f"):format(expected, actual))
  end

  describe("the sales a row is measured by", function()
    it("takes the version's for a row with a version, else the item's", function()
      assert.equal(SWORD.version, DW.Sales("12733", SWORD.version, SWORD.item))
      assert.equal(SWORD.item, DW.Sales(nil, nil, SWORD.item))
      assert.is_nil(DW.Sales("12733", nil, SWORD.item)) -- the site does not tell its versions apart
      assert.equal(SWORD.version, DW.Sales("0", SWORD.version, SWORD.item))
    end)

    it("knows a suffix from the plain version", function()
      assert.is_true(DW.Suffixed("12733"))
      for _, none in ipairs({ "0", "", false }) do assert.is_false(DW.Suffixed(none)) end
      assert.is_false(DW.Suffixed(nil))
    end)
  end)

  describe("SELLS", function()
    local cases = {
      { "the sword of Power", SWORD.version.perDay, SWORD.chance, "~8 a day", "44% of lots sell" },
      { "the staff of Agility", STAFF.version.perDay, STAFF.chance, "~6 a day", "41% of lots sell" },
      { "an item under one a day", 0.4, nil, "under 1 a day", nil },
      { "an item that sold none", 0, 0, "under 1 a day", "0% of lots sell" },
      { "an item with no figures", nil, nil, nil, nil },
    }
    for _, c in ipairs(cases) do
      it("reads " .. c[1], function()
        local perDay, lots = DW.SellsCell(c[2], c[3])
        assert.equal(c[4], perDay)
        assert.equal(c[5], lots)
      end)
    end
  end)

  describe("the item's kind", function()
    local slots = { INVTYPE_WEAPON = "One-Hand", INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WAIST = "Waist",
      INVTYPE_FINGER = "Finger" }
    local cases = {
      { "a subtype that says its slot", { "One-Handed Swords", "INVTYPE_WEAPON", 2, 7 }, "One-Handed Swords" },
      { "a weapon, slot first", { "Staves", "INVTYPE_2HWEAPON", 2, 10 }, "Two-Hand Staves" },
      { "armour, material first", { "Cloth", "INVTYPE_WAIST", 4, 1 }, "Cloth Waist" },
      { "armour of no material", { "Miscellaneous", "INVTYPE_FINGER", 4, 0 }, "Finger" },
      { "an item with no slot", { "Leather", "", 7, 6 }, "Leather" },
      { "nothing", { nil, nil }, nil },
    }
    for _, c in ipairs(cases) do
      it("names " .. c[1], function()
        local a = c[2]
        assert.equal(c[3], DW.Kind(a[1], a[2], a[3], a[4], slots))
      end)
    end
  end)

  describe("the line under a row's name and the window's caps line", function()
    local saved
    before_each(function()
      saved = _G.INVTYPE_WEAPON
      _G.INVTYPE_WEAPON = "One-Hand" -- the client's own string for the slot
    end)
    after_each(function() _G.INVTYPE_WEAPON = saved end)

    -- C_Item.GetItemInfo's answer for the sword, in the client's order.
    local function swordInfo()
      return DW.Info("Raider Shortsword", "|Hitem:15210|h", 2, 16, 11, "Weapon", "One-Handed Swords", 1,
        "INVTYPE_WEAPON", 135321, 825, 2, 7)
    end

    it("says one kind of line for every row: kind, item level, how many are up", function()
      assert.equal("One-Handed Swords · item level 16 · 1 up", DW.UnderName(swordInfo(), SWORD.up))
      assert.equal("One-Handed Swords · item level 16 · 6 up", DW.UnderName(swordInfo(), 6))
    end)

    it("says how many are up alone while the client loads the item, never an id", function()
      assert.is_nil(DW.Info(nil))
      assert.equal("1 up", DW.UnderName(nil, 1))
      assert.is_nil(DW.UnderName(nil, nil))
    end)

    it("leaves the item level out for an item that is no gear", function()
      local info = DW.Info("Light Leather", nil, 1, 10, 0, "Trade Goods", "Leather", 20, "", 1, 5, 7, 6)
      assert.equal("Leather · 3 up", DW.UnderName(info, 3))
      assert.is_nil(DW.Header(info))
    end)

    it("heads the window with the kind, item level and level the gear requires", function()
      assert.equal("ONE-HANDED SWORDS · ITEM LEVEL 16 · REQUIRES 11", DW.Header(swordInfo()))
      local low = DW.Info("Worn Shortsword", nil, 1, 2, 1, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON", 1, 1, 2, 7)
      assert.equal("ONE-HANDED SWORDS · ITEM LEVEL 2", DW.Header(low))
    end)
  end)

  describe("the version's names", function()
    it("reads the suffix off the version's name", function()
      assert.equal("of Power", DW.Suffix("Raider Shortsword of Power", "Raider Shortsword"))
      assert.equal("of Agility", DW.Suffix("Medicine Staff of Agility", "Medicine Staff"))
      assert.is_nil(DW.Suffix("Raider Shortsword", "Raider Shortsword"))
      assert.is_nil(DW.Suffix("Another Sword of Power", "Raider Shortsword"))
      assert.is_nil(DW.Suffix(nil, "Raider Shortsword"))
    end)

    it("names any of the item by its last word", function()
      assert.equal("shortsword", DW.LastWord("Raider Shortsword"))
      assert.equal("staff", DW.LastWord("Medicine Staff"))
      assert.is_nil(DW.LastWord(nil))
    end)
  end)

  describe("the sentence for a version priced on its own sales", function()
    it("says what any of the item sells for, then what this version sold for", function()
      assert.equal(("Priced like any Raider Shortsword (%s in the middle this week). "
        .. "This version sold 55 times, half of them for more than %s."):format(M(900), M(4299)),
        DW.Sentence({ base = "Raider Shortsword", whole = 900, sales = 55, median = 4299 }))
      assert.equal(("Priced like any Medicine Staff (%s in the middle this week). "
        .. "This version sold 40 times, half of them for more than %s."):format(M(2355), M(4000)),
        DW.Sentence({ base = "Medicine Staff", whole = 2355, sales = 40, median = 4000 }))
    end)

    it("says the version alone while the item's name or median is missing, and one sale as one", function()
      assert.equal(("This version sold once, for %s."):format(M(4299)),
        DW.Sentence({ whole = 900, sales = 1, median = 4299 }))
      assert.is_nil(DW.Sentence({ base = "Raider Shortsword", whole = 900, sales = 0 }))
    end)
  end)

  describe("SOLD THIS WEEK's bar", function()
    it("puts the sword's lot far left of where its version sells, by any shortsword's middle", function()
      local bar = DW.Bar({ median = 4299, p25 = 3365, lot = 823, whole = 900, word = "shortsword" })
      local top = 4299 * 1.12
      near(3365 / top, bar.from)
      near(4299 / top, bar.to)
      near(823 / top, bar.pay)
      near(900 / top, bar.whole)
      assert.equal(("half sold from %s to %s"):format(M(3365), M(4299)), bar.range)
      assert.equal(("YOU PAY %s"):format(M(823)), bar.payLabel)
      assert.equal(("any shortsword, middle %s"):format(M(900)), bar.wholeLabel)
    end)

    it("puts the staff's lot on its quarter mark and any staff's middle inside the green", function()
      local bar = DW.Bar({ median = 4000, p25 = 1499, lot = 1494, whole = 2355, word = "staff" })
      local top = 4000 * 1.12
      near(1499 / top, bar.from)
      near(4000 / top, bar.to)
      near(1494 / top, bar.pay)
      near(2355 / top, bar.whole)
      assert.is_true(bar.whole > bar.from and bar.whole < bar.to)
    end)

    it("scales to the lot or the item's middle when either is over the median", function()
      local bar = DW.Bar({ median = 1000, p25 = 800, lot = 2000, whole = 1500 })
      near(1 / 1.12, bar.pay)
      near(0.5 / 1.12, bar.to)
      assert.equal(("every version, middle %s"):format(M(1500)), bar.wholeLabel)
    end)

    it("draws no item tick without a suffix, and nothing without a median", function()
      local bar = DW.Bar({ median = 900, p25 = 823, lot = 823 })
      assert.is_nil(bar.whole)
      assert.is_nil(bar.wholeLabel)
      assert.is_nil(DW.Bar({ lot = 823 }))
      assert.equal(("half sold for more than %s"):format(M(900)), DW.Bar({ median = 900 }).range)
    end)

    it("keeps a label inside the bar at either end", function()
      assert.equal(10, DW.Place(823 / (4299 * 1.12), 80, 294))     -- centred on the dot
      assert.equal(0, DW.Place(0.02, 80, 294))                      -- slid in from the left edge
      assert.equal(194, DW.Place(0.9, 100, 294))                    -- and from the right
      assert.equal(0, DW.Place(0.5, 400, 294))                      -- wider than the bar: from its start
    end)
  end)

  describe("SOLD THIS WEEK's figures", function()
    it("says how many sold in the tape's days, how many a day, and how many lots sell", function()
      assert.same({
        { value = "55", label = "sold in 7 days" },
        { value = "~8", label = "a day" },
        { value = "44%", label = "of listings sell" },
      }, DW.Stats(SWORD.version, SWORD.chance))
      assert.same({ value = "~6", label = "a day" }, DW.Stats(STAFF.version, STAFF.chance)[2])
    end)

    it("says under one a day as <1, and leaves a missing figure out", function()
      local stats = DW.Stats({ units = 2, sales = 2, perDay = 2 * 24 / 168, hours = 168 })
      assert.equal(2, #stats)
      assert.same({ value = "<1", label = "a day" }, stats[2])
      assert.same({}, DW.Stats(nil, 44))
    end)
  end)

  describe("ON THE AUCTION HOUSE NOW", function()
    it("says the sword's lot is the last of its version, and how many of every version are up", function()
      local first, second = DW.UpLines({ up = SWORD.up, suffix = "of Power", suffixed = true,
        base = "Raider Shortsword", total = SWORD.total })
      assert.equal("One of Power up, this one: after you buy, none is listed.", first)
      assert.equal("Raider Shortsword, every version: 52 up.", second)
    end)

    it("says the staff's lot is the cheapest of six", function()
      local first, second = DW.UpLines({ up = STAFF.up, suffix = "of Agility", suffixed = true,
        base = "Medicine Staff", total = STAFF.total })
      assert.equal("6 of Agility up, this one the cheapest.", first)
      assert.equal("Medicine Staff, every version: 122 up.", second)
    end)

    it("says no second line for an item with no suffix, or with no count of every version", function()
      local first, second = DW.UpLines({ up = 5, suffixed = false, base = "Linen Belt", total = 9 })
      assert.equal("5 up, this one the cheapest.", first)
      assert.is_nil(second)
      assert.equal("One up, this one: after you buy, none is listed.", (DW.UpLines({ up = 1 })))
      assert.is_nil(select(2, DW.UpLines({ up = 2, suffix = "of Power", suffixed = true, base = "Raider Shortsword" })))
      assert.is_nil(DW.UpLines({}))
    end)
  end)

  describe("what fits the panel", function()
    local cases = {
      { "everything with room for it", 400, true, 2 },
      { "the first line alone, one line short", 379, true, 1 },
      { "no ON THE AUCTION HOUSE NOW", 359, true, 0 },
      { "not SOLD THIS WEEK either, on a panel shorter than that", 299, false, 0 },
      { "everything, on a panel with no height yet", nil, true, 2 },
    }
    for _, c in ipairs(cases) do
      it("keeps " .. c[1], function()
        local week, lines = DW.Fit(c[2], 200, 100, 60, 20)
        assert.equal(c[3], week)
        assert.equal(c[4], lines)
      end)
    end

    it("counts one line for a block with no second, and none for no block", function()
      assert.same({ true, 1 }, { DW.Fit(400, 200, 100, 60, 0) })
      assert.same({ true, 0 }, { DW.Fit(400, 200, 100, nil, nil) })
    end)
  end)
end)
