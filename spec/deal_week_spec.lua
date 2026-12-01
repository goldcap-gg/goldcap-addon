local helper = require("spec.spec_helper")

-- Core/DealWeek.lua: what WoW: Forever's DEALS board and buy window say about how an item sells,
-- on the owner's own market (EU5 Realm 7 PvE Horde, 01.12, a 168-hour tape): a Raider Shortsword of
-- Power and a Medicine Staff of Agility, as the payload and the client gave them.
describe("DealWeek", function()
  local GC, DW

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
  end)

  after_each(function() _G.GetCoinTextureString = nil end)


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

    it("heads the window with the kind, item level and level the gear requires, in plain letters", function()
      assert.equal("One-Handed Swords · item level 16 · requires 11", DW.Header(swordInfo()))
      local low = DW.Info("Worn Shortsword", nil, 1, 2, 1, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON", 1, 1, 2, 7)
      assert.equal("One-Handed Swords · item level 2", DW.Header(low))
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

  end)

  describe("the receipt", function()
    local Money
    before_each(function() Money = GC.Util.Money end)

    local function labels(sections)
      local out = {}
      for _, s in ipairs(sections) do
        out[#out + 1] = s.title
        for _, r in ipairs(s.rows) do out[#out + 1] = r.label end
      end
      return out
    end
    local function row(sections, key)
      for _, s in ipairs(sections) do
        for _, r in ipairs(s.rows) do if r.key == key then return r end end
      end
    end
    local function sword(extra)
      local o = { state = "buy", pay = SWORD.lot, qty = 1, ref = SWORD.version.median, kind = "market",
        vendorUnit = SWORD.vendor, sales = SWORD.version, chance = SWORD.chance, suffixed = true,
        base = "Raider Shortsword", whole = SWORD.item.median, single = true, up = SWORD.up, total = SWORD.total }
      for k, v in pairs(extra or {}) do o[k] = v end
      return DW.Receipt(o)
    end

    it("says every figure of the owner's sword once, a row each, in two sections", function()
      local r = sword()
      assert.same({ "THE PRICE", "You pay", "This version sells for", "Raider Shortsword (any)", "A vendor pays",
        "HOW IT SELLS", "Sold this week", "Listings that sell", "Listed now" }, labels(r))
      assert.same({ Money(823), "gold" }, { row(r, "pay").value, row(r, "pay").tone })
      assert.same({ Money(4299), "profit", "half of its 55 sales this week went higher" },
        { row(r, "sells").value, row(r, "sells").tone, row(r, "sells").sub })
      assert.same({ Money(900), "every version, middle of the week", "itemDim" },
        { row(r, "whole").value, row(r, "whole").sub, row(r, "whole").icon })
      -- A vendor pays more than the lot costs: in green.
      assert.same({ Money(825), "profit", "if it does not sell" },
        { row(r, "vendor").value, row(r, "vendor").tone, row(r, "vendor").sub })
      assert.same({ "55", DW.PerDayText(SWORD.version.perDay) }, { row(r, "sold").value, row(r, "sold").sub })
      assert.equal("44%", row(r, "chance").value)
      assert.same({ "1", "this is the only one · 52 listed across all versions" }, { row(r, "up").value, row(r, "up").sub })
    end)

    it("says the staff's lot is the cheapest of six, and a vendor's lower price dim", function()
      local r = DW.Receipt({ state = "buy", pay = STAFF.lot, qty = 1, ref = 4000, kind = "market", vendorUnit = STAFF.vendor,
        sales = STAFF.version, chance = STAFF.chance, suffixed = true, base = "Medicine Staff", whole = 2355, single = true,
        up = STAFF.up, total = STAFF.total })
      assert.equal("dim", row(r, "vendor").tone)
      assert.equal("this one is the cheapest · 122 listed across all versions", row(r, "up").sub)
    end)

    it("says nothing of where the price comes from when it is not the week's middle", function()
      assert.is_nil(row(sword({ ref = 4100 }), "sells").sub)
      assert.equal("its one sale this week",
        row(sword({ sales = { sales = 1, median = 4299, perDay = 1 / 7, hours = 168 } }), "sells").sub)
    end)

    it("leaves what you pay out of a refusal, and the sells row plain", function()
      local r = sword({ state = "refuse", pay = 0 }) -- a refusal has no buy to price
      assert.is_nil(row(r, "pay"))
      assert.is_nil(row(r, "sells").tone)
      assert.equal("dim", row(r, "vendor").tone)
    end)

    it("prices a commodity by the unit and the vendor by the lot, with no row of what is up", function()
      local r = DW.Receipt({ state = "buy", pay = 100, qty = 10, ref = 13, kind = "vendor",
        sales = { sales = 120, median = 40, perDay = 48, hours = 168 }, chance = 44, single = false })
      assert.same({ "THE PRICE", "You pay", "A vendor pays", "HOW IT SELLS", "Sold this week", "Listings that sell" },
        labels(r))
      assert.equal("10 units", row(r, "pay").sub)
      assert.same({ Money(130), "profit" }, { row(r, "vendor").value, row(r, "vendor").tone })
      assert.is_nil(row(r, "vendor").sub)
    end)

    it("says each beside a per-unit price, and the tape's days when they are not seven", function()
      local r = DW.Receipt({ state = "buy", pay = 900, qty = 3, ref = 400, kind = "market",
        sales = { sales = 9, median = 400, perDay = 3, hours = 72 } })
      assert.equal("each · half of its 9 sales this week went higher", row(r, "sells").sub)
      assert.equal("Sold in 3 days", row(r, "sold").label)
    end)

    it("answers no section without a figure, and nothing for no input", function()
      assert.same({}, DW.Receipt(nil))
      assert.same({}, DW.Receipt({ state = "refuse" }))
    end)
  end)
end)
