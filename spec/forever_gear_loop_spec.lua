local helper = require("spec.spec_helper")

-- WoW: Forever: gear under the vendor price, judged from a browse row (Core/ForeverGearLoop.lua).
describe("ForeverGearLoop", function()
  local GC, L, vendor, known

  local function row(itemID, level, suffix, minPrice, qty)
    return { itemKey = { itemID = itemID, itemLevel = level, itemSuffix = suffix, battlePetSpeciesID = 0 },
      minPrice = minPrice, totalQuantity = qty }
  end

  local function new()
    return L.New({
      vendorFor = function(id) return vendor[id] end,
      known = function(id) return known[id] == true or vendor[id] ~= nil end,
    })
  end

  before_each(function()
    GC = helper.loadModule("Core/ForeverGearLoop.lua")
    L = GC.ForeverGearLoop
    vendor, known = {}, {}
  end)

  describe("a page of browse rows", function()
    local cases = {
      { name = "a key cheaper than the vendor price is under it",
        rows = { row(3021, 20, 0, 2200, 1) }, vendor = { [3021] = 2426 }, under = { "3021/20/0 2200" } },
      { name = "a key at the vendor price is not",
        rows = { row(3021, 20, 0, 2426, 1) }, vendor = { [3021] = 2426 }, under = {} },
      { name = "each suffix is its own key, judged against the item's one vendor price",
        rows = { row(2140, 11, 14315, 400, 121), row(2140, 11, 14300, 350, 13), row(2140, 11, 14307, 2500, 6) },
        vendor = { [2140] = 401 }, under = { "2140/11/14315 400", "2140/11/14300 350" } },
      { name = "a key with nothing up, or no price, is no lot",
        rows = { row(2140, 11, 0, 0, 0), row(2141, 20, 0, 100, 0), { itemKey = { itemID = 5 } } },
        vendor = { [2140] = 500, [2141] = 500, [5] = 500 }, under = {} },
      { name = "an item with no kept vendor price is not judged",
        rows = { row(7001, 30, 0, 1, 1) }, vendor = {}, under = {}, ask = { 7001 } },
      { name = "an item kept as having no vendor price is neither judged nor asked about",
        rows = { row(7002, 30, 0, 1, 1) }, vendor = {}, knownItems = { [7002] = true }, under = {}, ask = {} },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        vendor, known = case.vendor, case.knownItems or {}
        local loop = new()
        loop:BeginRound(100)
        local under, ask = loop:Fold(case.rows)
        local got = {}
        for _, u in ipairs(under) do got[#got + 1] = L.KeyText(u.key) .. " " .. u.unit end
        assert.same(case.under, got)
        if case.ask then assert.same(case.ask, ask) end
      end)
    end

    it("says what the lot is: the unit, how many are up, what a vendor pays", function()
      vendor = { [3021] = 2426 }
      local loop = new()
      loop:BeginRound(100)
      local under = loop:Fold({ row(3021, 20, 0, 2200, 3) })
      assert.equal(3021, under[1].itemID)
      assert.equal(2200, under[1].unit)
      assert.equal(3, under[1].qty)
      assert.equal(2426, under[1].vendor)
    end)

    it("folds nothing outside a round", function()
      vendor = { [3021] = 2426 }
      local under = new():Fold({ row(3021, 20, 0, 2200, 1) })
      assert.same({}, under)
    end)
  end)

  describe("the client is asked about unknown items", function()
    it("at most ASKS_PER_PAGE a page", function()
      local rows = {}
      for i = 1, L.C.ASKS_PER_PAGE + 10 do rows[i] = row(9000 + i, 10, 0, 5, 1) end
      local loop = new()
      loop:BeginRound(100)
      local _, ask = loop:Fold(rows)
      assert.equal(L.C.ASKS_PER_PAGE, #ask)
      local _, more = loop:Fold(rows)
      assert.equal(10, #more)
    end)

    it("once a session, whatever round it is seen in again", function()
      local loop = new()
      loop:BeginRound(100)
      local _, ask = loop:Fold({ row(9001, 10, 0, 5, 1), row(9001, 10, 77, 6, 1) })
      assert.same({ 9001 }, ask)
      loop:EndRound(120)
      loop:BeginRound(121)
      local _, again = loop:Fold({ row(9001, 10, 0, 5, 1) })
      assert.same({}, again)
    end)
  end)

  -- 2026-12-08: a vendor price kept from an earlier session may be from before a hotfix (Maker's
  -- Spark, kept at 2g50s, a vendor paying 50s). A lot is under the price the client gives this
  -- session; one under the kept price alone is asked about, within ASKS_PER_PAGE, and not judged.
  -- The driver as UI/SniperGearLoop_Camelot.lua binds it, on Core/ForeverValue.lua and a client
  -- whose calls are shaped as Blizzard documents them.
  describe("a vendor price kept from before the session", function()
    local SWORD = 3021
    local held, answer, infoCalls

    local function real()
      helper.loadModule("Core/ForeverValue.lua", GC)
      local V = GC.ForeverValue
      return L.New({
        vendorFor = function(id) return (V.ConfirmedVendorUnit(id, false)) end,
        keptFor = function(id) return V.VendorUnit(id, false) end,
        known = function(id) return V.Known(id) end,
      })
    end

    before_each(function()
      GC.db = { foreverItemInfo = { [SWORD] = 2426 * 8 + 2 } }
      held, answer, infoCalls = false, 2426, 0
      _G.C_Item = {
        IsItemDataCachedByID = function(id) return id == SWORD and held end,
        GetItemInfo = function(id)
          infoCalls = infoCalls + 1
          if id ~= SWORD or not held then return nil end
          return "Militia Shortsword", "link", 2, 20, 15, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON",
            135274, answer, 2, 7, 2, 0, nil, false
        end,
      }
    end)
    after_each(function() _G.C_Item = nil end)

    -- { what, the client holds it, its price, the lot, under, asked }
    local cases = {
      { "the client gives a lower price: the lot is not under it", true, 1000, 2200, {}, {} },
      { "the client gives the kept price: the lot is under it", true, 2426, 2200, { "3021/20/0 2200" }, {} },
      { "the client has not answered: not judged, and asked about", false, 2426, 2200, {}, { SWORD } },
      { "the client has not answered and the lot is over the kept price: not asked about", false, 2426, 2500, {}, {} },
    }
    for _, c in ipairs(cases) do
      it(c[1], function()
        held, answer = c[2], c[3]
        local loop = real()
        loop:BeginRound(100)
        local under, ask = loop:Fold({ row(SWORD, 20, 0, c[4], 1) })
        local got = {}
        for _, u in ipairs(under) do got[#got + 1] = L.KeyText(u.key) .. " " .. u.unit end
        assert.same(c[5], got)
        assert.same(c[6], ask)
        assert.equal(c[2] and 1 or 0, infoCalls)  -- read for free when held, never asked from here
      end)
    end

    it("judges the lot once the client answers, asked once a session", function()
      local loop = real()
      loop:BeginRound(100)
      local _, ask = loop:Fold({ row(SWORD, 20, 0, 2200, 1) })
      assert.same({ SWORD }, ask)
      held = true                               -- GET_ITEM_INFO_RECEIVED
      local under, again = loop:Fold({ row(SWORD, 20, 0, 2200, 1) })
      assert.equal(1, #under)
      assert.equal(2426, under[1].vendor)
      assert.same({}, again)
    end)

    it("asks about at most ASKS_PER_PAGE a page", function()
      local rows = {}
      for i = 1, L.C.ASKS_PER_PAGE + 10 do
        GC.db.foreverItemInfo[9000 + i] = 500 * 8 + 2
        rows[i] = row(9000 + i, 10, 0, 5, 1)
      end
      local loop = real()
      loop:BeginRound(100)
      local _, ask = loop:Fold(rows)
      assert.equal(L.C.ASKS_PER_PAGE, #ask)
    end)
  end)

  describe("a round", function()
    it("ends with what it read and the items it saw under the vendor price", function()
      vendor = { [2140] = 401, [3021] = 2426 }
      local loop = new()
      loop:BeginRound(100)
      loop:Fold({ row(2140, 11, 14315, 400, 121), row(2140, 11, 14300, 350, 13), row(4000, 5, 0, 9, 1) })
      loop:Fold({ row(3021, 20, 0, 9999, 1) })
      local figures = loop:EndRound(119.5)
      assert.equal(19.5, figures.seconds)
      assert.equal(4, figures.rows)
      assert.equal(2, figures.pages)
      assert.equal(1, figures.underCount)
      assert.equal(1, figures.unknown)
      assert.is_not_nil(figures.under[2140])
      assert.is_nil(figures.under[3021])
      assert.is_false(loop:InRound())
    end)

    it("keeps an item's keys under the vendor price as a browse by its name would leave them", function()
      vendor = { [2140] = 401 }
      local loop = new()
      loop:BeginRound(100)
      loop:Fold({ row(2140, 11, 14315, 400, 121), row(2140, 11, 14300, 350, 13) })
      local variants = loop:Variants(2140)
      assert.equal(2, #variants)
      assert.equal(14300, variants[2].itemSuffix)
      assert.equal(350, variants[2].floor)
      assert.equal(11, variants[2].itemLevel)
    end)

    it("keeps every key with lots of an item the board already shows, under the vendor price or not", function()
      vendor = { [2140] = 300 }
      local loop = L.New({ vendorFor = function(id) return vendor[id] end,
        known = function() return true end, listed = function(id) return id == 2140 end })
      loop:BeginRound(100)
      local under = loop:Fold({ row(2140, 11, 14315, 400, 121), row(2140, 11, 14300, 350, 13), row(4000, 5, 0, 9, 1) })
      assert.same({}, under)
      assert.equal(2, #loop:Variants(2140))
      assert.is_nil(loop:Variants(4000))
      assert.is_not_nil(loop:Tracked()[2140])
    end)

    it("cut short answers nothing", function()
      vendor = { [2140] = 401 }
      local loop = new()
      loop:BeginRound(100)
      loop:Fold({ row(2140, 11, 14315, 400, 121) })
      loop:AbortRound()
      assert.is_nil(loop:EndRound(110))
      assert.is_nil(loop:Variants(2140))
    end)
  end)

  -- ClickUp 1an60dzy9nt: a key far under what its version sells for (the driver's marketFor, which
  -- reads the version and judges it) is a find of its own, beside the vendor test.
  describe("a key under what its version sells for", function()
    local function marketLoop(answers)
      return L.New({
        vendorFor = function(id) return vendor[id] end,
        known = function() return true end,
        marketFor = function(_, key, unit)
          local a = answers[L.KeyText(key)]
          return a and unit <= a.ceiling and a or nil
        end,
      })
    end

    it("is found beside the vendor test, and its keys kept for the Check", function()
      vendor = { [15210] = 300 }
      local loop = marketLoop({ ["15210/16/14299"] = { ceiling = 2000, version = "12729" } })
      loop:BeginRound(100)
      local under, _, market = loop:Fold({ row(15210, 16, 14299, 1800, 2), row(15210, 16, 14300, 1800, 1) })
      assert.same({}, under)
      assert.equal(1, #market)
      assert.same({ 15210, 1800, 2, "12729" }, { market[1].itemID, market[1].unit, market[1].qty, market[1].market.version })
      assert.equal("15210/16/14299", L.KeyText(market[1].key))
      assert.equal(2, #loop:Variants(15210))         -- every key of the item from its first find on
      local figures = loop:EndRound(130)
      assert.equal(1, figures.marketCount)
      assert.equal(1, #figures.market[15210])
      assert.equal("12729", figures.market[15210][1].market.version)
    end)

    it("is not asked of a key with nothing up", function()
      local asked = 0
      local loop = L.New({ vendorFor = function() return nil end, known = function() return true end,
        marketFor = function() asked = asked + 1 end })
      loop:BeginRound(100)
      loop:Fold({ row(15210, 16, 14299, 0, 0) })
      assert.equal(0, asked)
    end)
  end)

  describe("the lots waiting for their Check", function()
    it("come oldest first, one an item, and are let go after HIT_WAIT_SECONDS", function()
      local loop = new()
      loop:Push(1, 100, 10)
      loop:Push(2, 200, 12)
      loop:Push(1, 90, 14)
      local waiting = loop:Waiting(15)
      assert.equal(2, #waiting)
      assert.equal(2, waiting[1].itemID)
      assert.equal(90, waiting[2].unit)
      assert.equal(1, #loop:Waiting(12 + L.C.HIT_WAIT_SECONDS + 1))
      assert.equal(1, loop:Take(1).itemID)
      assert.equal(0, #loop:Waiting(15))
    end)

    -- ClickUp 1an60e0083n: a gear flip's lot let go unchecked is counted (L.NoteGear), so the queue
    -- says which went and keeps each lot's kind.
    it("answer the lots let go for their age second, each with its kind", function()
      local loop = new()
      loop:Push(1, 100, 10, "gearflip")
      loop:Push(2, 200, 20)
      loop:Requeue(3, 300, 25, "gearflip")
      local waiting, late = loop:Waiting(10 + L.C.HIT_WAIT_SECONDS + 1)
      assert.same({ 2, 3 }, { waiting[1].itemID, waiting[2].itemID })
      assert.is_nil(waiting[1].kind)
      assert.equal("gearflip", waiting[2].kind)
      assert.equal(1, #late)
      assert.same({ 1, 100, "gearflip" }, { late[1].itemID, late[1].unit, late[1].kind })
      local _, none = loop:Waiting(10 + L.C.HIT_WAIT_SECONDS + 1)
      assert.same({}, none)
    end)
  end)

  describe("the save's journal", function()
    it("keeps the last rounds and lots, and is made by the first note alone", function()
      local root = {}
      assert.is_nil(L.Journal(root, false))
      for i = 1, L.C.KEEP_ROUNDS + 3 do
        L.NoteRound(root, 1000 + i, { seconds = 19.25, rows = 13963, pages = 29, underCount = 2, unknown = 40 })
      end
      -- Thirty: the three runs of the kinds menu's in-game check (a minute of weapons rounds, a
      -- minute of cloth, two of everything) all stay in it.
      assert.equal(30, L.C.KEEP_ROUNDS)
      assert.equal(L.C.KEEP_ROUNDS, #root.foreverGearLoop.rounds)
      assert.equal(("%d 19.2 13963 29 2 40 0 0 0"):format(1000 + L.C.KEEP_ROUNDS + 3),
        root.foreverGearLoop.rounds[L.C.KEEP_ROUNDS])
      L.NoteRound(root, 3000, { seconds = 1, ringKeys = 7 })
      assert.matches(" 7$", root.foreverGearLoop.rounds[L.C.KEEP_ROUNDS])
      L.NoteHit(root, 2000, "3021/20/0", 2200, 2426, 0.75)
      assert.equal("2000 3021/20/0 2200 v2426 0.8", root.foreverGearLoop.hits[1])
      L.NoteHit(root, 2001, "15210/16/14299", 1800, 6000, 0.5, "market")
      assert.equal("2001 15210/16/14299 1800 m6000 0.5", root.foreverGearLoop.hits[2])
    end)

    -- What became of a find, for reading where the lots are lost: gone before the Check, armed,
    -- refused (and why), or bought.
    it("ends a find's line with what its Check and the player's press made of it", function()
      local root = {}
      L.NoteHit(root, 2000, "3021/20/0", 2200, 2426, 0.75)
      L.NoteHit(root, 2001, "15210/16/14299", 1800, 6000, 0.5, "market")
      L.NoteOutcome(root, 15210, "armed")
      L.NoteOutcome(root, 15210, "armed")          -- a second Check of the same find says nothing new
      L.NoteOutcome(root, 15210, "bought")
      L.NoteOutcome(root, 3021, "refused:price_rose")
      L.NoteOutcome(root, 4242, "gone")            -- no find of it: nothing written
      assert.equal("2000 3021/20/0 2200 v2426 0.8 =refused:price_rose", root.foreverGearLoop.hits[1])
      assert.equal("2001 15210/16/14299 1800 m6000 0.5 =armed =bought", root.foreverGearLoop.hits[2])
      assert.equal(2, #root.foreverGearLoop.hits)
    end)

    it("leaves a store of another shape alone", function()
      local root = { foreverGearLoop = { v = 2 } }
      L.NoteRound(root, 1, { seconds = 1 })
      L.NoteRing(root, 1, "finds")
      assert.same({ v = 2 }, root.foreverGearLoop)
    end)

    -- ClickUp 1an60e00aga: what the ring of blue and purple gear brings, read off the save.
    it("marks a find the ring saw first, and counts the ring's finds and those only it saw", function()
      local root = {}
      L.NoteHit(root, 2000, "30001/60/14299", 1300000, 2000000, 0.5, "gearflip", "ring")
      L.NoteOutcome(root, 30001, "armed")
      assert.equal("2000 30001/60/14299 1300000 g2000000 0.5 ring =armed", root.foreverGearLoop.hits[1])
      L.NoteRing(root, 2000, "finds")
      L.NoteRing(root, 2005, "finds")
      L.NoteRing(root, 2010, "only")
      L.NoteRing(root, 2010, "other")              -- not a count: nothing
      assert.same({ since = 2000, finds = 2, only = 1 }, root.foreverGearLoop.ring)
    end)

    -- ClickUp 1an60e0083n: where the gear flips' lots are lost, read off the save.
    it("counts the gear flips' finds by what became of them, made by the first count", function()
      local root = {}
      L.NoteGear(root, 3000, "found")
      L.NoteGear(root, 3001, "found")
      L.NoteGear(root, 3002, "checked")
      L.NoteGear(root, 3003, "refused:cheaper_lots_up")
      L.NoteGear(root, 3004, "refused:cheaper_lots_up")
      L.NoteGear(root, 3005, "open", 61.8)            -- whole seconds
      L.NoteGear(root, 3006, "open", 30)
      L.NoteGear(root, 3007, "other")                 -- not a count: nothing
      L.NoteGear(root, 3008, "found", -1)             -- nor a negative one
      L.NoteGear(root, 3009, "found", 0 / 0)
      assert.same({ since = 3000, found = 2, checked = 1, ["refused:cheaper_lots_up"] = 2, open = 91 },
        root.foreverGearLoop.gear)
      for _, what in ipairs({ "rings", "left", "late", "gone", "armed", "bought" }) do
        L.NoteGear(root, 3010, what)
        assert.equal(1, root.foreverGearLoop.gear[what], what)
      end
      assert.equal(3000, root.foreverGearLoop.gear.since)
    end)

    -- The board starts empty after a /reload and on each visit to the auction house: a lot found
    -- before is found again, and its steps were counted already.
    it("counts a lot once whatever the sessions: found, then again, each step once", function()
      local root = {}
      L.GearFind(root, 4000, 30001, 1300000)
      L.GearStep(root, 4001, 30001, 1300000, "checked")
      L.GearStep(root, 4002, 30001, 1300000, "refused:cheaper_lots_up")
      L.GearFind(root, 4100, 30001, 1300000)          -- after a /reload
      L.GearStep(root, 4101, 30001, 1300000, "checked")
      L.GearStep(root, 4102, 30001, 1300000, "refused:cheaper_lots_up")
      L.GearStep(root, 4103, 30001, 1300000, "armed") -- its cheaper neighbour gone
      L.GearFind(root, 4200, 30001, 1250000)          -- another lot of the piece
      L.GearStep(root, 4201, 30001, 999, "armed")     -- a lot it never found: nothing
      L.GearStep(root, 4202, 30001, 1250000, "other") -- not a count: nothing, and not marked
      assert.same({ since = 4000, found = 2, again = 1, checked = 1, ["refused:cheaper_lots_up"] = 1, armed = 1 },
        root.foreverGearLoop.gear)
      assert.same({ at = 4000, checked = true, ["refused:cheaper_lots_up"] = true, armed = true },
        root.foreverGearLoop.gearLots["30001:1300000"])
      assert.same({ at = 4200 }, root.foreverGearLoop.gearLots["30001:1250000"])
    end)

    it("forgets a lot after the longest a lot stands", function()
      local root = {}
      L.GearFind(root, 4000, 30001, 1300000)
      L.GearFind(root, 4000 + L.C.GEAR_LOT_SECONDS, 30002, 500000)
      assert.is_not_nil(root.foreverGearLoop.gearLots["30001:1300000"])
      L.GearFind(root, 4001 + L.C.GEAR_LOT_SECONDS, 30001, 1300000)
      assert.equal(3, root.foreverGearLoop.gear.found)
      assert.is_nil(root.foreverGearLoop.gear.again)
      root.foreverGearLoop.gearLots.junk = "x"        -- a hand-edited save
      L.GearFind(root, 4002 + L.C.GEAR_LOT_SECONDS, 30003, 1)
      assert.is_nil(root.foreverGearLoop.gearLots.junk)
      L.GearFind(root, 4003 + L.C.GEAR_LOT_SECONDS, nil, 1)
      L.GearFind(root, 4003 + L.C.GEAR_LOT_SECONDS, 30004, 0)
      assert.equal(4, root.foreverGearLoop.gear.found)
    end)

    it("makes no count of nothing, and leaves a store of another shape alone", function()
      local root = {}
      L.NoteGear(root, 1, "other")
      assert.is_nil(root.foreverGearLoop)
      root = { foreverGearLoop = { v = 2 } }
      L.NoteGear(root, 1, "found")
      assert.same({ v = 2 }, root.foreverGearLoop)
    end)
  end)

  -- ClickUp 1an60e00aga: armor read in the parts of the client's own armor tree, every subclass in
  -- exactly one part, weapons first.
  describe("the parts a round reads", function()
    it("reads weapons, then cloth, leather, mail and the rest of armor, then pets", function()
      local names = {}
      for i, part in ipairs(L.C.PARTS) do names[i] = part.name end
      assert.same({ "weapons", "cloth", "leather", "mail", "rest", "pets" }, names)
      assert.same({ { classID = 2 } }, L.C.PARTS[1].itemClassFilters)
      -- Miscellaneous / CompanionPet, as Blizzard's own Pet category asks for them.
      assert.same({ { classID = 15, subClassID = 2 } }, L.C.PARTS[6].itemClassFilters)
      for i, part in ipairs(L.C.PARTS) do assert.equal(i == 6, part.notGear == true, part.name) end
    end)

    it("puts every armor subclass of the client in exactly one part, and weapons of any subclass in the first", function()
      for sub = 0, 11 do
        local parts = 0
        for _, part in ipairs(L.C.PARTS) do
          for _, f in ipairs(part.itemClassFilters) do
            if f.classID == 4 and f.subClassID == sub then parts = parts + 1 end
          end
        end
        assert.equal(1, parts, "armor subclass " .. sub)
      end
      assert.equal(1, L.PartOf(2, 7))
      assert.equal(2, L.PartOf(4, 1))
      assert.equal(3, L.PartOf(4, 2))
      assert.equal(4, L.PartOf(4, 3))
      assert.equal(5, L.PartOf(4, 4))
      assert.equal(5, L.PartOf(4, 6))
      assert.equal(6, L.PartOf(15, 2))
      assert.is_nil(L.PartOf(15, 0))
      assert.is_nil(L.PartOf(4, nil))
    end)

    it("rings blue and purple weapons and armor in one query", function()
      assert.same({ { classID = 2 }, { classID = 4 } }, L.C.RING.itemClassFilters)
      assert.same({ 9, 10 }, L.C.RING.filters)
    end)
  end)
end)
