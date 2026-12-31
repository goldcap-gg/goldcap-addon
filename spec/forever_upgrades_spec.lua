local helper = require("spec.spec_helper")

describe("ForeverUpgrades", function()
  local GC, U, items, statsOf, usableOf, speedOf, worn, requested, speedReads
  local W = { STR = 1, STA = 0.5 }

  local function drv(over)
    -- Speeds as the client's driver keeps them: per itemID, what it already knows on a lookup
    -- (read false), and one tooltip read (read true) when it knows none, which speedReads records.
    local kept = {}
    local d = {
      level = function() return 20 end,
      classFile = function() return "WARRIOR" end,
      equipped = function(slot) return worn[slot] end,
      instant = function(id)
        local it = items[id]
        if it then return it.loc, it.class, it.sub end
      end,
      info = function(str)
        local it = items[tonumber(str:match("item:(%d+)"))]
        if it and not it.loading then return it.minLevel or 1, "[" .. str .. "]" end
      end,
      stats = function(s) return statsOf[s] end,
      usable = function(s) return usableOf[s] end,
      speed = function(id, read)
        if kept[id] or not read then return kept[id] end
        speedReads[#speedReads + 1] = id
        kept[id] = speedOf[id]
        return kept[id]
      end,
      requestLoad = function(id) requested[#requested + 1] = id end,
    }
    for k, v in pairs(over or {}) do d[k] = v end
    return d
  end

  local function gear(t) return { v = 1, at = 5, items = t } end
  local function STR(n) return { ITEM_MOD_STRENGTH_SHORT = n } end
  local function DPS(n) return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = n } end
  local function idsOf(list)
    local out = {}
    for i, c in ipairs(list) do out[i] = c.itemID end
    return out
  end
  local function rogue(over)
    local d = drv(over)
    d.classFile = function() return "ROGUE" end
    return d
  end

  -- The owner's level 17 rogue (14.11) as the DPS model reads it: a dagger in each hand, the Fine
  -- Leather Tunic and Prospector's Mitts worn, and on the auction house the Feral Harness of Power
  -- and Rigid Gloves of Power. char: what the driver's char() answers.
  local MAIN, OFF, TUNIC, HARNESS, MITTS, RIGID = 2001, 2002, 3001, 3002, 3101, 3102
  local LOTS = { [HARNESS] = "900:0:0", [RIGID] = "500:0:0" }
  local CHAR = { ap = 100, rap = 50, crit = 0.05, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
    critPer = { AGI = 0.0005 } }
  local function dressRogue(char, mainDps, mainSpeed, offDps, offSpeed)
    local DAGGER = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 }
    local CHEST, HANDS = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }, { loc = "INVTYPE_HAND", class = 4, sub = 2 }
    items[MAIN], items[OFF], items[TUNIC], items[HARNESS], items[MITTS], items[RIGID] =
      DAGGER, DAGGER, CHEST, CHEST, HANDS, HANDS
    -- A thrown weapon in the ranged slot, as the owner's rogue carries one: a rogue only pulls with
    -- it, so it shoots nothing in the model (HANDS) and counts for its stats alone.
    items[2003] = { loc = "INVTYPE_THROWN", class = 2, sub = 16 }
    worn[16], worn[17], worn[18], worn[5], worn[10] = "item:2001", "item:2002", "item:2003", "item:3001", "item:3101"
    statsOf["item:2001"], statsOf["item:2002"], statsOf["item:2003"] = DPS(mainDps), DPS(offDps), {}
    speedOf[MAIN], speedOf[OFF] = mainSpeed, offSpeed
    statsOf["item:3001"] = { ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 3, RESISTANCE0_NAME = 73 }
    statsOf["item:3002"] = { RESISTANCE0_NAME = 81, ITEM_MOD_ATTACK_POWER_SHORT = 14 }
    statsOf["item:3101"] = { ITEM_MOD_STRENGTH_SHORT = 3, ITEM_MOD_AGILITY_SHORT = 2, RESISTANCE0_NAME = 47 }
    statsOf["item:3102"] = { RESISTANCE0_NAME = 50, ITEM_MOD_ATTACK_POWER_SHORT = 10 }
    return rogue({ char = function() return char end, level = function() return 17 end })
  end
  local function bestIn(r, group)
    for _, s in ipairs(r.slots) do if s.group == group then return s.best end end
    return nil
  end

  before_each(function()
    GC = helper.loadModule("Core/ForeverGear.lua")
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    helper.loadModule("Core/HeroIndex.lua", GC)
    helper.loadModule("Core/HeroEngine.lua", GC)
    U = GC.ForeverUpgrades
    items, statsOf, usableOf, speedOf, worn, requested, speedReads = {}, {}, {}, {}, {}, {}, {}
  end)

  -- Owner, 2026-11-06: the cheapest piece that beat the worn one offered "+1 armour" for 1s in every
  -- slot, "while there are much better things" a silver or two dearer.
  it("picks the piece that beats the worn one by the most, per slot", function()
    for _, id in ipairs({ 101, 102, 103 }) do items[id] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } end
    worn[1] = "item:900"
    statsOf = { ["item:900"] = STR(5), ["item:101"] = STR(4), ["item:102"] = STR(8), ["item:103"] = STR(7) }
    local r = U.Build(gear({ [101] = "100:0:0", [102] = "300:0:0", [103] = "200:0:0" }), drv(), W)
    assert.equal(1, #r.slots)
    local row = r.slots[1].best
    assert.equal("HEAD", row.group); assert.equal("INVTYPE_HEAD", r.slots[1].labelKey)
    assert.equal(102, row.itemID); assert.equal(300, row.unit); assert.equal(3, row.gain)
    assert.equal("[item:102]", row.link)
    assert.same({ ITEM_MOD_STRENGTH_SHORT = 3 }, row.diffs)
    assert.is_nil(row.later); assert.is_nil(row.known); assert.is_nil(row.usable)
  end)

  -- Owner's save, 2026-11-06, rogue weights: "+3 armour" for 6s on the feet and "+2 strength, -2
  -- stamina" for 5s on the chest cleared 5% of a white piece's near-zero score.
  it("wants at least MIN_GAIN_POINTS of the top primary stat, however weak the worn piece", function()
    local R = { AGI = 1, STR = 0.5, STA = 0.4, ARMOR = 0.01 }
    for _, id in ipairs({ 141, 142 }) do items[id] = { loc = "INVTYPE_FEET", class = 4, sub = 2 } end
    items[143] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    worn[8], worn[5] = "item:940", "item:941"
    statsOf = {
      ["item:940"] = { RESISTANCE0_NAME = 10 },
      ["item:141"] = { RESISTANCE0_NAME = 13 },                                  -- +0.03
      ["item:142"] = { RESISTANCE0_NAME = 10, ITEM_MOD_AGILITY_SHORT = 1 },      -- +1
      ["item:941"] = { RESISTANCE0_NAME = 20, ITEM_MOD_STAMINA_SHORT = 2 },
      ["item:143"] = { RESISTANCE0_NAME = 20, ITEM_MOD_STRENGTH_SHORT = 2 },     -- +0.2
    }
    local r = U.Build(gear({ [141] = "600:0:0", [142] = "900:0:0", [143] = "500:0:0" }), drv(), R)
    assert.equal(1, #r.slots)
    assert.equal(142, r.slots[1].best.itemID)
  end)

  -- HERO plan (2026-11-13): the strongest piece leads, and a cheaper one nearly as good sits beside
  -- it instead of taking its place (NEAR_BEST used to swap them, so the strongest was never seen).
  it("shows the strongest piece first and cheaper ones nearly as good beside it", function()
    for _, id in ipairs({ 111, 112, 113 }) do items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 } end
    statsOf = { ["item:111"] = STR(20), ["item:112"] = STR(18), ["item:113"] = STR(19) }
    local r = U.Build(gear({ [111] = "5000:0:0", [112] = "120:0:0", [113] = "400:0:0" }), drv(), W)
    assert.equal(1, #r.slots)
    assert.equal(111, r.slots[1].best.itemID)
    assert.same({ 113, 112 }, idsOf(r.slots[1].alts))       -- strongest first: 400 is under 80% of 5000, 120 of 400
  end)

  it("lists cheaper pieces on the price frontier, each at most 80% of the last one's price", function()
    local lots = {}
    for id, pg in pairs({ [1401] = { 100, 10 }, [1402] = { 90, 9.5 }, [1403] = { 60, 8 }, [1404] = { 50, 4 },
        [1405] = { 20, 3 } }) do
      items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      statsOf["item:" .. id] = STR(pg[2])
      lots[id] = pg[1] .. ":0:0"
    end
    -- By gain: 90 is over 80 (80% of 100), 60 is taken, 50 is over 48 (80% of 60), 20 is taken.
    local r = U.Build(gear(lots), drv(), W)
    assert.equal(1401, r.slots[1].best.itemID)
    assert.same({ 1403, 1405 }, idsOf(r.slots[1].alts))
    -- A frontier piece the tooltip refuses is not shown, and does not hide the ones it was ahead of.
    usableOf["item:1403"] = false
    r = U.Build(gear(lots), drv(), W)
    assert.same({ 1404, 1405 }, idsOf(r.slots[1].alts))
  end)

  it("reads at most FRONTIER_CHECKS tooltips for the cheaper pieces of a slot, none for one over the step", function()
    local lots, asked = { [1450] = "1000:0:0" }, {}
    items[1450] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    statsOf["item:1450"] = STR(20)
    items[1451] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }      -- 900: over 80% of 1000, never read
    statsOf["item:1451"], lots[1451] = STR(19), "900:0:0"
    for i = 1, 10 do                                               -- ten cheaper ones, each red on the tooltip
      local id = 1460 + i
      items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      statsOf["item:" .. id] = STR(19 - i)
      lots[id] = (800 - i) .. ":0:0"
      usableOf["item:" .. id] = false
    end
    local d = drv({ usable = function(s) asked[#asked + 1] = s; return usableOf[s] end })
    local r = U.Build(gear(lots), d, W)
    assert.equal(1450, r.slots[1].best.itemID)
    assert.same({}, r.slots[1].alts)
    assert.equal(1 + U.C.FRONTIER_CHECKS, #asked)                  -- the strongest, then eight of the ten
    for _, s in ipairs(asked) do assert.are_not.equal("item:1451", s) end
  end)

  it("passes over the strongest piece when the tooltip says it cannot be used", function()
    for _, id in ipairs({ 121, 122 }) do items[id] = { loc = "INVTYPE_WRIST", class = 4, sub = 2 } end
    statsOf = { ["item:121"] = STR(9), ["item:122"] = STR(4) }
    usableOf = { ["item:121"] = false }
    local r = U.Build(gear({ [121] = "50:0:0", [122] = "80:0:0" }), drv(), W)
    assert.equal(122, r.slots[1].best.itemID)
  end)

  -- HERO plan, Finding 4 (owner's scan, 2026-11-13): at 0 gold the window showed one line saying
  -- everything costs more, so the strongest piece on the auction house was never seen.
  it("shows the strongest piece even when it costs more than the gold carried, marked", function()
    for _, id in ipairs({ 131, 132 }) do items[id] = { loc = "INVTYPE_HAND", class = 4, sub = 2 } end
    items[133] = { loc = "INVTYPE_WAIST", class = 4, sub = 2 }
    statsOf = { ["item:131"] = STR(10), ["item:132"] = STR(3), ["item:133"] = STR(6) }
    local g = gear({ [131] = "3000:0:0", [132] = "200:0:0", [133] = "900:0:0" })
    local r = U.Build(g, drv({ money = function() return 1000 end }), W)
    assert.equal(2, #r.slots)
    local hands, waist = r.slots[1], r.slots[2]
    assert.equal("HANDS", hands.group)
    assert.equal(131, hands.best.itemID); assert.is_true(hands.best.overGold)   -- 3000c, more than 1000c
    assert.equal(132, hands.alts[1].itemID); assert.is_false(hands.alts[1].overGold)
    assert.equal(133, waist.best.itemID); assert.is_false(waist.best.overGold)  -- 900c fits
    r = U.Build(g, drv({ money = function() return 0 end }), W)
    assert.equal(2, #r.slots)
    assert.is_true(r.slots[1].best.overGold); assert.is_true(r.slots[2].best.overGold)
    r = U.Build(g, drv(), W)                                -- no money read: nothing is over it
    assert.is_false(r.slots[1].best.overGold)
    usableOf = { ["item:133"] = false }                     -- the waist piece is red on the tooltip
    r = U.Build(g, drv({ money = function() return 0 end }), W)
    assert.equal(1, #r.slots)
  end)

  it("offers a one-hand weapon for the off hand to a class that dual-wields", function()
    items[1300] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }    -- a one-handed sword
    statsOf["item:1300"] = DPS(10)
    local g, w = gear({ [1300] = "40:0:0" }), { STR = 1, DPS = 7 }
    local r = U.Build(g, drv(), w)                                 -- a level-20 warrior dual-wields
    assert.equal(2, #r.slots)
    assert.equal("MAINHAND", r.slots[1].group)
    assert.equal(70, r.slots[1].best.gain)
    assert.equal("OFFHAND", r.slots[2].group); assert.equal("INVTYPE_WEAPONOFFHAND", r.slots[2].labelKey)
    assert.same({ group = "OFFHAND", itemID = 1300, itemString = "item:1300", link = "[item:1300]", unit = 40,
      gain = 35, diffs = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }, overGold = false, inSet = false,
      twoHand = false }, r.slots[2].best)                          -- the off hand swings for half
    assert.are_not.equal(r.slots[1].best, r.slots[2].best)         -- one candidate per hand
    -- A mage dual-wields nothing; and a sword's DPS counts for nothing in its hand, its strength does.
    items[1301] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
    statsOf["item:1301"] = STR(3)
    local mage = U.Build(gear({ [1300] = "40:0:0", [1301] = "30:0:0" }), drv({ classFile = function() return "MAGE" end }), w)
    assert.equal(1, #mage.slots)
    assert.equal("MAINHAND", mage.slots[1].group)
    assert.equal(1301, mage.slots[1].best.itemID)
  end)

  it("keeps only daggers for the main hand of a Backstab rogue", function()
    local R = { AGI = 1 }
    items[1500] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }    -- sword
    items[1501] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 }   -- dagger
    statsOf["item:1500"], statsOf["item:1501"] = { ITEM_MOD_AGILITY_SHORT = 9 }, { ITEM_MOD_AGILITY_SHORT = 5 }
    local g = gear({ [1500] = "50:0:0", [1501] = "40:0:0" })
    local r = U.Build(g, rogue(), R, false, { style = "backstab" })
    assert.equal("MAINHAND", r.slots[1].group)
    assert.equal(1501, r.slots[1].best.itemID)
    assert.same({}, r.slots[1].alts)                              -- the sword is not offered for it
    assert.equal("OFFHAND", r.slots[2].group)
    assert.equal(1500, r.slots[2].best.itemID)                     -- the off hand takes any
    assert.equal(1500, U.Build(g, rogue(), R, false, { style = "sinister" }).slots[1].best.itemID)
    assert.equal(1500, U.Build(g, rogue(), R).slots[1].best.itemID)   -- no style: no filter
  end)

  it("picks a slower sword over a faster one with the same DPS for Sinister Strike", function()
    local R = { AGI = 1, DPS = 7 }
    items[1600] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
    items[1601] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
    statsOf["item:1600"], statsOf["item:1601"] = DPS(10), DPS(10)
    speedOf = { [1600] = 1.8, [1601] = 2.7 }
    local g = gear({ [1600] = "50:0:0", [1601] = "50:0:0" })
    local r = U.Build(g, rogue(), R, false, { style = "sinister" })
    assert.equal(1601, r.slots[1].best.itemID)
    assert.near(70 * U.DpsFactor("ROGUE", "MAINHAND", 2.7), r.slots[1].best.gain, 1e-9)
    -- A warrior has no ability timer: the same gain, and the tie goes to the lower item string.
    assert.equal(1600, U.Build(g, drv(), { STR = 1, DPS = 7 }).slots[1].best.itemID)
    -- The worn sword is weighed by its own speed too: 9 DPS at 2.7 beats 10 at 1.8.
    worn[16] = "item:1690"
    statsOf["item:1690"], speedOf[1690] = DPS(9), 2.7
    r = U.Build(g, rogue(), R, false, { style = "sinister" })
    assert.equal(1, #r.slots)
    assert.equal(1601, r.slots[1].best.itemID)
    assert.same({}, r.slots[1].alts)
    assert.equal("item:1690", r.slots[1].worn)
  end)

  it("reads a weapon's speed only for a rogue's main hand, once its stats answered, never on the count path", function()
    local R = { AGI = 1, DPS = 7 }
    items[1700] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }           -- either hand
    items[1701] = { loc = "INVTYPE_RANGEDRIGHT", class = 2, sub = 3 }      -- a gun
    items[1702] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
    items[1703] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }   -- its stats not answered yet
    worn[16] = "item:1790"
    statsOf = { ["item:1700"] = DPS(10), ["item:1701"] = DPS(10), ["item:1702"] = { ITEM_MOD_AGILITY_SHORT = 3 },
      ["item:1790"] = DPS(5) }
    speedOf = { [1700] = 2.6, [1701] = 2.6, [1703] = 2.6, [1790] = 2.6 }
    local g = gear({ [1700] = "10:0:0", [1701] = "10:0:0", [1702] = "10:0:0", [1703] = "10:0:0" })
    U.Build(g, rogue(), R)
    assert.same({ 1790, 1700 }, speedReads)                       -- the worn one first, then the candidate
    speedReads = {}
    local r = U.Build(g, rogue({ speed = function() error("a speed read on the count path") end,
      usable = function() error("a tooltip read on the count path") end }), R, true)
    assert.equal(3, #r.slots)                                     -- main hand, off hand, gloves: a gun's DPS is nothing to a rogue
    assert.is_nil(r.speedPending)
    U.Build(g, drv(), { STR = 1, DPS = 7 })                       -- a warrior
    assert.same({}, speedReads)
    U.Build(g, rogue(), { AGI = 1 })                              -- weights that do not count DPS
    assert.same({}, speedReads)
  end)

  -- A rogue's first build read a tooltip for every main-hand lot it weighed (13.11), several
  -- hundred in one frame. A suffix never changes a weapon's speed, so one read covers the item.
  it("reads a weapon's speed once per item, at most SPEED_READS a build, the rest at REF_SPEED", function()
    local R, lots = { AGI = 1, DPS = 7 }, {}
    for i = 1, 50 do
      local id = 2000 + i
      items[id] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
      statsOf["item:" .. id], speedOf[id], lots[id] = DPS(i), 2.6, "10:0:0"
    end
    local d = rogue()
    local r = U.Build(gear(lots), d, R)
    assert.equal(U.C.SPEED_READS, #speedReads)
    assert.equal(2050, speedReads[1]); assert.equal(2011, speedReads[40])   -- the strongest forty
    assert.equal(10, r.speedPending)
    assert.near(7 * 50 * U.DpsFactor("ROGUE", "MAINHAND", 2.6), r.slots[1].best.gain, 1e-9)
    r = U.Build(gear(lots), d, R)                                 -- the next build reads the other ten
    assert.equal(50, #speedReads)
    assert.is_nil(r.speedPending)
    U.Build(gear(lots), d, R)
    assert.equal(50, #speedReads)                                 -- every speed kept: no read at all
  end)

  it("reads the strongest main-hand item's speed first, ties on the itemID, each version weighed", function()
    local R = { AGI = 1, DPS = 7 }
    for _, id in ipairs({ 2101, 2102, 2103, 2104, 2105 }) do
      items[id] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
      speedOf[id] = 2.6
    end
    statsOf = { ["item:2101"] = DPS(5), ["item:2102"] = DPS(9), ["item:2103"] = DPS(9), ["item:2104"] = DPS(7),
      ["item:2105::::::::::::1:12729"] = DPS(3), ["item:2105::::::::::::1:12917"] = DPS(8) }
    local g = { v = 2, at = 5, items = { [2101] = "10:0:0", [2102] = "10:0:0", [2103] = "10:0:0", [2104] = "10:0:0",
      [2105] = "10:0:0:12729 12:0:0:12917" } }
    U.C.SPEED_READS = 2
    local d = rogue()
    local r = U.Build(g, d, R)
    assert.same({ 2102, 2103 }, speedReads)
    assert.equal(3, r.speedPending)
    assert.equal(1, U.Build(g, d, R).speedPending)
    assert.same({ 2102, 2103, 2105, 2104 }, speedReads)           -- 2105 by its stronger version, read once
    assert.is_nil(U.Build(g, d, R).speedPending)
    assert.same({ 2102, 2103, 2105, 2104, 2101 }, speedReads)
  end)

  -- HERO plan, Review Focus 2: the client's item cache answers part of the lots, and two builds over
  -- the same answers must show the same thing (the 0.28.1 rows came and went every half second).
  it("gives the same slots twice over the same answers", function()
    items[1800] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    items[1801] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    items[1802] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
    items[1803] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
    items[1804] = { loc = "INVTYPE_FEET", class = 4, sub = 2, loading = true }
    for _, id in ipairs({ 1805, 1806, 1807 }) do items[id] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } end
    statsOf = { ["item:1800:0:0:0:0:0:-5:3"] = STR(8), ["item:1800:0:0:0:0:0:-6:3"] = STR(8), ["item:1801"] = STR(8),
      ["item:1802"] = STR(6), ["item:1803"] = STR(6), ["item:1805"] = STR(9), ["item:1806"] = STR(4),
      ["item:1807"] = STR(4) }
    local entries = { { 1800, "100:-5:3 100:-6:3" }, { 1801, "100:0:0" }, { 1802, "60:0:0" }, { 1803, "60:0:0" },
      { 1804, "5:0:0" }, { 1805, "500:0:0" }, { 1806, "90:0:0" }, { 1807, "90:0:0" } }
    local function gearOf(list)
      local t = {}
      for _, e in ipairs(list) do t[e[1]] = e[2] end
      return gear(t)
    end
    local d = drv({ money = function() return 150 end })
    local a = U.Build(gearOf(entries), d, W)
    assert.same(a, U.Build(gearOf(entries), d, W))
    local reversed = {}
    for i = #entries, 1, -1 do reversed[#reversed + 1] = entries[i] end
    assert.same(a, U.Build(gearOf(reversed), d, W))
    -- Ties go to the lower price, then the lower item string.
    assert.equal("item:1805", a.slots[1].best.itemString)
    assert.equal(1, #a.slots[1].alts)
    assert.equal("item:1806", a.slots[1].alts[1].itemString)
    assert.equal("item:1800:0:0:0:0:0:-5:3", a.slots[2].best.itemString)
    assert.equal(1, a.loading)
  end)

  it("offers a stronger piece a level or two ahead beside the strongest one usable now", function()
    items[600] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 22 }
    items[602] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 18 }
    items[603] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 21 }   -- ahead, but weaker than 602
    statsOf = { ["item:600"] = STR(5), ["item:602"] = STR(2), ["item:603"] = { ITEM_MOD_STRENGTH_SHORT = 1.5 } }
    local r = U.Build(gear({ [600] = "10:0:0", [602] = "999:0:0", [603] = "1:0:0" }), drv(), W)
    assert.equal(602, r.slots[1].best.itemID)
    assert.same({ 600 }, idsOf(r.slots[1].alts))
    assert.equal(22, r.slots[1].alts[1].later)
    r = U.Build(gear({ [600] = "10:0:0", [603] = "1:0:0" }), drv(), W)   -- nothing usable now: the ahead one leads
    assert.equal(600, r.slots[1].best.itemID)
    assert.same({}, r.slots[1].alts)
  end)

  describe("the best set for the gold carried", function()
    local function cand(group, s, unit, gain, twoHand)
      return { group = group, itemID = tonumber(s:match("item:(%d+)")), itemString = s, unit = unit, gain = gain,
        twoHand = twoHand == true, diffs = { ITEM_MOD_STRENGTH_SHORT = gain } }
    end

    it("spends the purse where it adds the most", function()
      local h1, h2 = cand("HEAD", "item:1", 70, 9), cand("HEAD", "item:2", 30, 5)
      local c1, c2 = cand("CHEST", "item:3", 60, 8), cand("CHEST", "item:4", 25, 4)
      local f1 = cand("FEET", "item:5", 40, 5)
      -- The strongest head first leaves 30 for a 4-point chest (13); the cheaper head pays for all
      -- three: 30 + 25 + 40 = 95 for 5 + 4 + 5.
      local set = U.BestSet({ HEAD = { h1, h2 }, CHEST = { c1, c2 }, FEET = { f1 } }, 100)
      assert.equal(h2, set.picks.HEAD); assert.equal(c2, set.picks.CHEST); assert.equal(f1, set.picks.FEET)
      assert.equal(3, #set.list)
      assert.equal(h2, set.list[1]); assert.equal(c2, set.list[2]); assert.equal(f1, set.list[3])   -- GROUPS order
      assert.equal(95, set.cost); assert.equal(14, set.gain); assert.equal(5, set.left)
      assert.same({ ITEM_MOD_STRENGTH_SHORT = 14 }, set.diffs)
    end)

    it("buys nothing when nothing fits", function()
      assert.same({ picks = {}, list = {}, cost = 0, gain = 0, left = 0, diffs = {} },
        U.BestSet({ HEAD = { cand("HEAD", "item:1", 70, 9) } }, 0))
      assert.same({}, U.BestSet({ HEAD = { cand("HEAD", "item:1", 70, 9) } }, 69).picks)
      -- HERO plan, Review Focus 1: at 0 gold every slot still shows its strongest piece, and the set is empty.
      items[131] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
      statsOf["item:131"] = STR(10)
      local r = U.Build(gear({ [131] = "3000:0:0" }), drv({ money = function() return 0 end }), W)
      assert.equal(1, #r.slots)
      assert.is_true(r.slots[1].best.overGold)
      assert.is_false(r.slots[1].best.inSet)
      assert.same({}, r.set.picks)
      assert.equal(0, r.set.cost); assert.equal(0, r.set.left)
    end)

    it("gives nothing without a money read", function()
      assert.is_nil(U.BestSet({ HEAD = { cand("HEAD", "item:1", 70, 9) } }, nil))
      items[131] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
      statsOf["item:131"] = STR(10)
      local r = U.Build(gear({ [131] = "30:0:0" }), drv(), W)
      assert.is_nil(r.set)
      assert.is_false(r.slots[1].best.inSet)
    end)

    it("weighs a two-hander against both hands", function()
      local two = cand("MAINHAND", "item:10", 80, 15, true)
      local one, off = cand("MAINHAND", "item:11", 40, 8), cand("OFFHAND", "item:12", 40, 5)
      local set = U.BestSet({ MAINHAND = { two, one }, OFFHAND = { off } }, 100)
      assert.equal(two, set.picks.MAINHAND); assert.is_nil(set.picks.OFFHAND)   -- 15 beats 8 + 5
      off = cand("OFFHAND", "item:12", 40, 8)
      set = U.BestSet({ MAINHAND = { two, one }, OFFHAND = { off } }, 100)
      assert.equal(one, set.picks.MAINHAND); assert.equal(off, set.picks.OFFHAND)   -- 8 + 8 beats 15
      -- Never a two-hander with an off hand, however much gold: 15 + 8 for 120 is not a choice.
      set = U.BestSet({ MAINHAND = { two, one }, OFFHAND = { off } }, 200)
      assert.equal(one, set.picks.MAINHAND); assert.equal(off, set.picks.OFFHAND)
      assert.equal(80, set.cost)
    end)

    -- HERO plan, Review Focus 3: one lot cannot fill two hands.
    it("never puts one lot in both hands", function()
      local w = { STR = 1, DPS = 7 }
      items[1900] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
      items[1901] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
      statsOf["item:1900"], statsOf["item:1901"] = DPS(10), DPS(8)
      -- Main hand: 70 and 56. Off hand: 35 and 28. The stronger sword is the best choice for both.
      local d = drv({ money = function() return 1000 end })
      local r = U.Build(gear({ [1900] = "50:0:0", [1901] = "30:0:0" }), d, w)
      assert.equal(1900, r.set.picks.MAINHAND.itemID)
      assert.equal(1901, r.set.picks.OFFHAND.itemID)
      assert.equal(80, r.set.cost); assert.equal(98, r.set.gain)
      assert.equal("MAINHAND", r.slots[1].group)
      assert.is_true(r.slots[1].best.inSet)
      assert.equal("OFFHAND", r.slots[2].group)
      assert.is_false(r.slots[2].best.inSet)                       -- the stronger sword, in the other hand
      assert.equal(1901, r.slots[2].alts[1].itemID)                -- the set's off hand comes first
      assert.is_true(r.slots[2].alts[1].inSet)
      -- The weaker sword dearer than the stronger one: still the off hand's piece, though no
      -- price frontier of the off hand alone holds it.
      r = U.Build(gear({ [1900] = "50:0:0", [1901] = "60:0:0" }), d, w)
      assert.equal(1900, r.set.picks.MAINHAND.itemID)
      assert.equal(1901, r.set.picks.OFFHAND.itemID)
      assert.equal(110, r.set.cost)
      -- One sword only: one hand.
      r = U.Build(gear({ [1900] = "50:0:0" }), d, w)
      assert.equal(1900, r.set.picks.MAINHAND.itemID)
      assert.is_nil(r.set.picks.OFFHAND)
      assert.equal(50, r.set.cost)
    end)

    it("fills both fingers with two rings, never one item on both", function()
      local function ring(group, id, unit, gain)
        local c = cand(group, "item:" .. id, unit, gain)
        c.itemID = id
        return c
      end
      local a1, a2 = ring("FINGER1", 820, 40, 9), ring("FINGER2", 820, 40, 7)
      local b1, b2 = ring("FINGER1", 821, 30, 5), ring("FINGER2", 821, 30, 4)
      local set = U.BestSet({ FINGER1 = { a1, b1 }, FINGER2 = { a2, b2 } }, 100)
      assert.equal(a1, set.picks.FINGER1); assert.equal(b2, set.picks.FINGER2)   -- 9 + 4, not 9 + 7
      assert.equal(70, set.cost)
      -- Two versions of one ring are one item too: a BUY line buys one version of it.
      local v2 = ring("FINGER2", 820, 35, 8)
      v2.itemString = "item:820::::::::::::1:12718"
      set = U.BestSet({ FINGER1 = { a1 }, FINGER2 = { v2 } }, 100)
      assert.equal(a1, set.picks.FINGER1); assert.is_nil(set.picks.FINGER2)
      -- From Build: the strongest ring on the weaker finger, the next on the other.
      items[820], items[821] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }, { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
      statsOf = { ["item:820"] = STR(9), ["item:821"] = STR(6) }
      local r = U.Build(gear({ [820] = "40:0:0", [821] = "30:0:0" }), drv({ money = function() return 100 end }), W)
      assert.equal(820, r.set.picks.FINGER1.itemID)
      assert.equal(821, r.set.picks.FINGER2.itemID)
    end)

    it("offers a one-hander that a cheaper, stronger two-hander would hide, for its pair with the off hand", function()
      local w = { STR = 1 }
      items[1950] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
      items[1951] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
      items[1952] = { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
      statsOf = { ["item:1950"] = STR(10), ["item:1951"] = STR(9), ["item:1952"] = STR(5) }
      local r = U.Build(gear({ [1950] = "40:0:0", [1951] = "50:0:0", [1952] = "30:0:0" }),
        drv({ money = function() return 100 end }), w)
      assert.equal(1951, r.set.picks.MAINHAND.itemID)               -- 9 + 5 for 80 beats 10 for 40
      assert.equal(1952, r.set.picks.OFFHAND.itemID)
    end)

    it("reads at most FRONTIER_CHECKS tooltips for a slot's set choices", function()
      local lots, asked = { [1460] = "100:0:0" }, {}
      items[1460] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      statsOf["item:1460"] = STR(20)
      -- Ten a little cheaper, each red on the tooltip: all over the 80% step, so only the set's walk
      -- reads them.
      for i = 1, 10 do
        local id = 1460 + i
        items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
        statsOf["item:" .. id] = STR(19 - i)
        lots[id] = (91 - i) .. ":0:0"
        usableOf["item:" .. id] = false
      end
      local d = drv({ money = function() return 500 end,
        usable = function(s) asked[#asked + 1] = s; return usableOf[s] end })
      local r = U.Build(gear(lots), d, W)
      assert.equal(1460, r.set.picks.CHEST.itemID)
      assert.same({}, r.slots[1].alts)
      -- The strongest, eight of the ten for the set, and, the frontier finding none, the two left.
      assert.equal(1 + U.C.FRONTIER_CHECKS + 2, #asked)
    end)

    it("counts the set's piece, shown first, as the last one shown for the 80% step", function()
      for _, id in ipairs({ 1970, 1971, 1972 }) do items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 } end
      statsOf = { ["item:1970"] = STR(10), ["item:1971"] = STR(8), ["item:1972"] = STR(7) }
      local r = U.Build(gear({ [1970] = "100:0:0", [1971] = "60:0:0", [1972] = "55:0:0" }),
        drv({ money = function() return 70 end }), W)
      assert.equal(1970, r.slots[1].best.itemID)                     -- over the gold
      assert.equal(1971, r.set.picks.CHEST.itemID)
      assert.same({ 1971 }, idsOf(r.slots[1].alts))                -- 55 is over 48, 80% of the set's 60
    end)

    it("builds no set on the count-only path, which only counts slots", function()
      items[131] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
      statsOf["item:131"] = STR(10)
      local r = U.Build(gear({ [131] = "30:0:0" }), drv({ money = function() return 1000 end }), W, true)
      assert.equal(1, #r.slots)
      assert.is_nil(r.set)
    end)

    -- Discord 2026-11-30 (ClickUp 1an60dzwx7r): the set may spend a share of the gold carried.
    it("takes the share the player chose, and the whole purse for none or one it does not offer", function()
      assert.same({ 100, 50, 20, 10 }, U.SHARES)
      assert.equal(100, U.Share(nil))
      assert.equal(100, U.Share({}))
      assert.equal(20, U.Share({ heroShare = 20 }))
      assert.equal(100, U.Share({ heroShare = 33 }))
      assert.equal(100, U.Share({ heroShare = "x" }))
      assert.equal(1000, U.Budget(1000, nil))
      assert.equal(1000, U.Budget(1000, 100))
      assert.equal(199, U.Budget(999, 20))
      assert.is_nil(U.Budget(nil, 20))
    end)

    it("spends only the share of the gold the player chose, and all of it as before at 100%", function()
      for _, id in ipairs({ 1970, 1971, 1972 }) do items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 } end
      statsOf = { ["item:1970"] = STR(10), ["item:1971"] = STR(8), ["item:1972"] = STR(7) }
      local g = gear({ [1970] = "100:0:0", [1971] = "60:0:0", [1972] = "55:0:0" })
      local d = drv({ money = function() return 300 end })
      local whole = U.Build(g, d, W)
      assert.equal(1970, whole.set.picks.CHEST.itemID)
      assert.same(whole.set, U.Build(g, d, W, false, { share = 100 }).set)
      local fifth = U.Build(g, d, W, false, { share = 20 })            -- 60 of the 300 carried
      assert.equal(1971, fifth.set.picks.CHEST.itemID)
      assert.equal(60, fifth.set.cost)
      assert.equal(0, fifth.set.left)
      assert.equal(1970, fifth.slots[1].best.itemID)                   -- the strongest piece is still shown
      assert.is_false(fifth.slots[1].best.overGold)                    -- over the share, not the gold carried
      assert.is_false(fifth.slots[1].best.inSet)
      local tenth = U.Build(g, d, W, false, { share = 10 })            -- 30: nothing fits
      assert.same({}, tenth.set.picks)
    end)

    it("reads the set's choices within the share, so a cheap piece behind dearer ones is still found", function()
      local mine = { [1460] = "100:0:0", [1480] = "40:0:0" }
      items[1460] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      statsOf["item:1460"] = STR(20)
      for i = 1, 10 do
        local id = 1460 + i
        items[id] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
        statsOf["item:" .. id] = STR(19 - i)
        mine[id] = (91 - i) .. ":0:0"
      end
      items[1480] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      statsOf["item:1480"] = STR(5)
      -- 10% of 500 is 50: the ten between 81 and 90 are over it, and reading them first would spend
      -- every FRONTIER_CHECKS read before the one at 40.
      local r = U.Build(gear(mine), drv({ money = function() return 500 end }), W, false, { share = 10 })
      assert.equal(1480, r.set.picks.CHEST.itemID)
    end)

    -- Keeping only the cheapest states made a rich character's set spend less than it could: with
    -- two kept, the head and the chest together (11) lost to the head alone (5).
    it("thins a front past SET_STATES evenly, always keeping the cheapest and the strongest", function()
      local h, c = cand("HEAD", "item:1", 10, 5), cand("CHEST", "item:2", 20, 6)
      U.C.SET_STATES = 2
      assert.equal(11, U.BestSet({ HEAD = { h }, CHEST = { c } }, 100).gain)
      -- Five heads make a front of six states after the head: nothing and 10, 20, 30, 40, 50.
      -- Three kept are the first, a middle one (30) and the last, whatever comes after them.
      U.C.SET_STATES = 3
      local heads = {}
      for i = 1, 5 do heads[i] = cand("HEAD", "item:" .. i, 10 * i, i) end
      local function setWith(chest)
        return U.BestSet({ HEAD = heads, CHEST = { cand("CHEST", "item:9", chest[1], chest[2]) } }, 100)
      end
      local set = setWith({ 5, 10 })                               -- the strongest head still there
      assert.equal(heads[5], set.picks.HEAD); assert.equal(15, set.gain)
      set = setWith({ 65, 20 })                                    -- 35 left for a head: the middle one
      assert.equal(heads[3], set.picks.HEAD); assert.equal(95, set.cost)
      set = setWith({ 95, 30 })                                    -- nothing but the chest: the empty set
      assert.is_nil(set.picks.HEAD); assert.equal(30, set.gain)
    end)
  end)

  -- The HERO tab's shopping list (owner, 14.11): "+" puts a piece on the Upgrades list in BUY, "✓"
  -- takes it off, and a line buys one version of its item at a time.
  describe("the shopping list", function()
    local function pick(itemID, unit, version)
      return { itemID = itemID, unit = unit, version = version, itemString = "item:" .. itemID }
    end
    local A, B = pick(15210, 2700, "12718"), pick(15210, 2400, "12721")

    -- Another suffix of the piece added in BUY is a line of its own there (Core/AppRuns.lua's AddLines).
    it("leaves a line BUY added beside the item's own alone", function()
      local beside = { i = 200, q = 1, ver = "999", id = "200/999" }
      local a = { itemID = 200, version = "111", unit = 90 }
      local lines = U.ListAdd({ beside }, {}, a)
      assert.same({ beside, { i = 200, q = 1, ver = "111" } }, lines)
      assert.equal("listed", U.ListState(lines, {}, a))
      assert.same({ beside }, U.ListRemove(lines, {}, a))
    end)

    it("adds a piece as one more than was bought, of its version", function()
      local lines, joined = U.ListAdd({}, {}, A)
      assert.same({ { i = 15210, q = 1, ver = "12718" } }, lines)
      assert.is_false(joined)
      assert.equal("listed", U.ListState(lines, {}, A))
      assert.is_nil(U.ListState(lines, {}, B))                     -- another version is not on it
      -- Two of one version: one line of two.
      lines, joined = U.ListAdd(lines, {}, A)
      assert.same({ { i = 15210, q = 2, ver = "12718" } }, lines)
      assert.is_true(joined)
      -- The other version: it takes the line, never joins it, so BUY never buys the one let go.
      lines = U.ListAdd(lines, {}, B)
      assert.same({ { i = 15210, q = 1, ver = "12721" } }, lines)
      assert.is_nil(U.ListState(lines, {}, A))
      -- A lot from a scan saved before versions buys any.
      assert.same({ { i = 200, q = 1 } }, (U.ListAdd({}, {}, pick(200, 90))))
    end)

    -- Review, 14.11: max(q) and a union of versions on the old line meant a piece bought once could
    -- never be bought again.
    it("buys a piece again once what the line asked for was bought", function()
      local bought = { [15210] = 1 }
      local lines = { { i = 15210, q = 1, ver = "12718" } }
      assert.equal("bought", U.ListState(lines, bought, A))
      lines = U.ListAdd(lines, bought, A)
      assert.same({ { i = 15210, q = 2, ver = "12718" } }, lines)
      assert.equal("listed", U.ListState(lines, bought, A))
      lines = U.ListAdd({ { i = 15210, q = 1, ver = "12718" } }, bought, B)
      assert.same({ { i = 15210, q = 2, ver = "12721" } }, lines)
      -- A line the old union made: the version added is the only one it buys now.
      lines = U.ListAdd({ { i = 15210, q = 2, ver = "12718,12721" } }, {}, B)
      assert.same({ { i = 15210, q = 1, ver = "12721" } }, lines)
    end)

    it("takes one off, never below what was bought, and drops a line with nothing left", function()
      local lines = { { i = 15210, q = 2, ver = "12718" }, { i = 6125, q = 1 } }
      local out = U.ListRemove(lines, {}, A)
      assert.same({ { i = 15210, q = 1, ver = "12718" }, { i = 6125, q = 1 } }, out)
      out = U.ListRemove(out, {}, A)
      assert.same({ { i = 6125, q = 1 } }, out)
      assert.same({ { i = 15210, q = 1, ver = "12718" } }, U.ListRemove({ { i = 15210, q = 1, ver = "12718" } },
        { [15210] = 1 }, A))                                         -- bought: it stays, bought
      assert.same(lines, U.ListRemove(lines, {}, B))                -- not this version's line
      assert.same({ { i = 15210, q = 2, ver = "12718" }, { i = 6125, q = 1 } }, lines)   -- left as it was
    end)

    it("caps a piece's line 5% over its lot's price", function()
      assert.equal(2835, U.LineCap(A))
      assert.equal(2025, U.LineCap(pick(6125, 1929)))
    end)
  end)

  -- HERO plan, Task 9: an item's tooltip says whether the piece beats what the character wears, by
  -- the HERO tab's own rules, and reads no tooltip of its own to say it.
  describe("the upgrade line in an item's tooltip", function()
    local NAMES = { ITEM_MOD_STRENGTH_SHORT = "Strength", ITEM_MOD_STAMINA_SHORT = "Stamina",
      ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "Damage per Second", SPEED = "Speed" }
    local was
    before_each(function()
      was = {}
      for k, v in pairs(NAMES) do was[k] = _G[k]; _G[k] = v end
    end)
    after_each(function()
      for k in pairs(NAMES) do _G[k] = was[k] end
    end)

    -- A link as the client writes one, the name in brackets; a bonus ID makes it a suffix version.
    local function link(id, name, bonus)
      local tail = bonus and ("::::::::20:1488:::1:%d::::::"):format(bonus) or ""
      return ("|cff1eff00|Hitem:%d%s|h[%s]|h|r"):format(id, tail, name)
    end
    local function say(text, tone) return { kind = "verdict", tone = tone or "good", text = text } end
    -- A loss as the line writes it: in the client's red, its own fallback here.
    local function red(text) return GC.Util.Colored({ 1, 0.1, 0.1 }, text) end
    -- The spec's driver with no tooltip to read: a read inside a tooltip fails the spec.
    local function quiet(over)
      local d = drv(over)
      d.usable = function() error("a tooltip read inside a tooltip") end
      return d
    end
    local HEAD, RING = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }, { loc = "INVTYPE_FINGER", class = 4, sub = 0 }

    it("says how much a piece beats the worn one", function()
      items[101], items[900] = HEAD, HEAD
      local old, new = link(900, "Old Cap"), link(101, "Iron Cap", 12729)
      worn[1] = old
      statsOf[old] = { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 3 }
      statsOf[new] = { ITEM_MOD_STRENGTH_SHORT = 8, ITEM_MOD_STAMINA_SHORT = 1 }
      assert.same({ say("Upgrade: +3 Strength, " .. red("-2 Stamina") .. " over your Old Cap") },
        U.TooltipVerdict(new, quiet(), W))
      worn[1] = nil
      assert.same({ say("Upgrade: +8 Strength, +1 Stamina, nothing worn there") }, U.TooltipVerdict(new, quiet(), W))
      -- A ring beats the weaker of the two worn, and the stronger worn ring itself says nothing.
      items[801], items[802], items[803] = RING, RING, RING
      local weak, strong, bag = link(801, "Copper Band"), link(802, "Silver Band"), link(803, "Gold Band")
      worn[11], worn[12] = strong, weak
      statsOf[weak], statsOf[strong], statsOf[bag] = STR(2), STR(6), STR(4)
      assert.same({ say("Upgrade: +2 Strength over your Copper Band") }, U.TooltipVerdict(bag, quiet(), W))
      assert.is_nil(U.TooltipVerdict(strong, quiet(), W))
      worn[11], worn[12] = weak, strong                          -- either finger
      assert.same({ say("Upgrade: +2 Strength over your Copper Band") }, U.TooltipVerdict(bag, quiet(), W))
      assert.same({}, speedReads)
    end)

    -- Review, 14.11: the HERO tab never offers a piece more than LEVEL_AHEAD levels ahead.
    it("says nothing of a piece more than LEVEL_AHEAD levels ahead", function()
      items[104] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, minLevel = 20 + U.C.LEVEL_AHEAD }
      local cap = link(104, "Far Cap")
      statsOf[cap] = STR(9)
      local lines = U.TooltipVerdict(cap, quiet(), W)
      assert.equal("Upgrade: +9 Strength, nothing worn there", lines[1].text)
      items[104].minLevel = 21 + U.C.LEVEL_AHEAD
      assert.is_nil(U.TooltipVerdict(cap, quiet(), W))
    end)

    it("weighs a one-hand weapon for either hand and says the larger gain, with that hand's piece", function()
      local R = { AGI = 1, DPS = 7 }
      items[1300], items[1390] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
      items[1391] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 }
      local sword, main, off = link(1300, "Raider Shortsword"), link(1390, "Militant Shortsword"), link(1391, "Hook Dagger")
      worn[16], worn[17] = main, off
      statsOf[sword], statsOf[main], statsOf[off] = DPS(11), DPS(10), DPS(4)
      local d = quiet({ classFile = function() return "ROGUE" end })
      -- +1 DPS in the main hand is 7; +7 in the off hand, which swings for half, is 24.5.
      assert.same({ say("Upgrade: +7 Damage per Second over your Hook Dagger") },
        U.TooltipVerdict(sword, d, R, { style = "sinister" }))
      statsOf[off] = DPS(12)
      assert.same({ say("Upgrade: +1 Damage per Second over your Militant Shortsword") },
        U.TooltipVerdict(sword, d, R, { style = "sinister" }))
      -- A Backstab rogue's main hand takes only a dagger, and the sword is weaker than its off hand.
      assert.is_nil(U.TooltipVerdict(sword, d, R, { style = "backstab" }))
      -- A mage never dual-wields: an off-hand dagger goes nowhere it can wear it.
      items[1100] = { loc = "INVTYPE_WEAPONOFFHAND", class = 2, sub = 15 }
      local dirk = link(1100, "Dirk")
      statsOf[dirk] = DPS(20)
      assert.is_nil(U.TooltipVerdict(dirk, quiet({ classFile = function() return "MAGE" end }), R))
    end)

    it("weighs a two-hander against both hands, naming both", function()
      items[910], items[911] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
      items[701] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
      local main, shield, great = link(910, "Short Sword"), link(911, "Buckler"), link(701, "Claymore")
      worn[16], worn[17] = main, shield
      statsOf[main], statsOf[shield], statsOf[great] = STR(6), { ITEM_MOD_STAMINA_SHORT = 8 }, STR(12)
      assert.same({ say("Upgrade: +6 Strength, " .. red("-8 Stamina") .. " over your Short Sword and Buckler") },
        U.TooltipVerdict(great, quiet(), W))
      statsOf[great] = STR(10.5)                                   -- 0.5 over both: under MIN_GAIN_POINTS
      assert.is_nil(U.TooltipVerdict(great, quiet(), W))
    end)

    -- The tooltip weighs by Build's own numbers: a priest's wand by its DPS, a staff's DPS not at all.
    it("weighs a caster's wand by its DPS and says nothing of a staff's", function()
      items[1610], items[1611] = { loc = "INVTYPE_RANGEDRIGHT", class = 2, sub = 19 },
        { loc = "INVTYPE_RANGEDRIGHT", class = 2, sub = 19 }
      items[1612] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 10 }
      local old, new, staff = link(1610, "Lesser Magic Wand"), link(1611, "Greater Magic Wand"), link(1612, "Oak Staff")
      worn[18] = old
      statsOf[old], statsOf[new], statsOf[staff] = DPS(4), DPS(6), DPS(20)
      local d = quiet({ classFile = function() return "PRIEST" end })
      local w = U.DEFAULT_WEIGHTS.PRIEST
      assert.same({ say("Upgrade: +2 Damage per Second over your Lesser Magic Wand") }, U.TooltipVerdict(new, d, w))
      assert.is_nil(U.TooltipVerdict(staff, d, w))
      -- Build says the same of them.
      statsOf["item:1611"], statsOf["item:1612"] = DPS(6), DPS(20)
      local r = U.Build(gear({ [1611] = "50:0:0", [1612] = "50:0:0" }), drv({ classFile = function() return "PRIEST" end }), w)
      assert.equal(1, #r.slots)
      assert.equal("RANGED", r.slots[1].group)
      assert.equal(2 * 2, r.slots[1].best.gain)
    end)

    it("says when a piece is wearable in N levels", function()
      items[600] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 22 }
      items[601] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 21 }
      items[602] = { loc = "INVTYPE_LEGS", class = 4, sub = 4, minLevel = 40 }     -- plate, which a warrior wears from 40
      local silk, linen, plate = link(600, "Silk Pants"), link(601, "Linen Pants"), link(602, "Plate Legguards")
      statsOf[silk], statsOf[linen], statsOf[plate] = STR(5), STR(4), STR(9)
      assert.same({ say("Upgrade: +5 Strength, nothing worn there"), say("You can wear it in 2 levels", "dim") },
        U.TooltipVerdict(silk, quiet(), W))
      assert.same({ say("Upgrade: +4 Strength, nothing worn there"), say("You can wear it next level", "dim") },
        U.TooltipVerdict(linen, quiet(), W))
      assert.same({ say("Upgrade: +9 Strength, nothing worn there"), say("You can wear it in 2 levels", "dim") },
        U.TooltipVerdict(plate, quiet({ level = function() return 38 end }), W))
    end)

    it("says nothing of a cloth robe to a rogue, a warrior or a hunter, and still weighs a cloak", function()
      items[4001], items[4003] = { loc = "INVTYPE_ROBE", class = 4, sub = 1 }, { loc = "INVTYPE_CLOAK", class = 4, sub = 1 }
      local robe, cloak = link(4001, "Aboriginal Robe of the Tiger"), link(4003, "Linen Cloak")
      statsOf[robe], statsOf[cloak] = STR(9), STR(3)
      for _, class in ipairs({ "ROGUE", "WARRIOR", "HUNTER" }) do
        local d = quiet({ classFile = function() return class end })
        assert.is_nil(U.TooltipVerdict(robe, d, W), class)
        assert.same({ say("Upgrade: +3 Strength, nothing worn there") }, U.TooltipVerdict(cloak, d, W), class)
      end
      assert.same({ say("Upgrade: +9 Strength, nothing worn there") },
        U.TooltipVerdict(robe, quiet({ classFile = function() return "MAGE" end }), W))
      -- The robe worn: a leather chest is weighed against it.
      items[4002] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      local tunic = link(4002, "Dark Leather Tunic")
      statsOf[tunic], worn[5] = STR(12), robe
      assert.same({ say("Upgrade: +3 Strength over your Aboriginal Robe of the Tiger") },
        U.TooltipVerdict(tunic, quiet({ classFile = function() return "ROGUE" end }), W))
    end)

    it("says plainly when a piece holds nothing the class uses", function()
      items[810] = RING
      local owl = link(810, "Band of the Owl")
      statsOf[owl] = { ITEM_MOD_INTELLECT_SHORT = 5, ITEM_MOD_SPIRIT_SHORT = 3 }
      assert.same({ say("Not an upgrade for your Krieger: nothing here you use", "dim") },
        U.TooltipVerdict(owl, quiet({ className = function() return "Krieger" end }), W))
    end)

    it("says nothing for a weaker piece, one the class cannot wear, or one it cannot weigh", function()
      items[101], items[900] = HEAD, HEAD
      local old, new = link(900, "Old Cap"), link(101, "Iron Cap")
      worn[1], statsOf[old] = old, STR(5)
      statsOf[new] = STR(4)
      assert.is_nil(U.TooltipVerdict(new, quiet(), W))
      statsOf[new] = STR(5.5)                                      -- better, by less than a point of strength
      assert.is_nil(U.TooltipVerdict(new, quiet(), W))
      items[400] = { loc = "INVTYPE_CHEST", class = 4, sub = 4 }   -- plate at 20: the client's red line says so
      items[420] = { loc = "INVTYPE_TRINKET", class = 4, sub = 0 }
      items[430] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, loading = true }
      items[440] = HEAD                                            -- its stats not answered
      for _, id in ipairs({ 400, 420, 430 }) do statsOf[link(id, "Piece")] = STR(30) end
      for _, id in ipairs({ 400, 420, 430, 440 }) do assert.is_nil(U.TooltipVerdict(link(id, "Piece"), quiet(), W)) end
      statsOf["item:101"] = STR(30)                                -- a bare id: a suffix version's base stats
      assert.is_nil(U.TooltipVerdict(101, quiet(), W))
      assert.is_nil(U.TooltipVerdict(nil, quiet(), W))
      assert.is_nil(U.TooltipVerdict(link(101, "Iron Cap"), quiet(), {}))   -- no weights
    end)

    -- A worn 1.50 dagger kept (about 0.92) against a weapon not read yet (1) would call a weapon
    -- of the same DPS an upgrade.
    it("weighs a weapon's speed only as kept, for both sides or neither, and never reads one", function()
      local R = { AGI = 1, DPS = 7 }
      items[1600] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7 }
      items[1690] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 15 }
      local cutlass, dagger = link(1600, "Cutlass"), link(1690, "Hook Dagger")
      worn[16], statsOf[cutlass], statsOf[dagger] = dagger, DPS(10.3), DPS(10)
      local kept, reads = { [1690] = 1.5 }, 0
      local d = quiet({ classFile = function() return "ROGUE" end, speed = function(id, read)
        if read then reads = reads + 1 end
        return kept[id]
      end })
      -- The dagger's speed is kept and the cutlass's is not: both weigh at REF_SPEED, and 0.3 DPS
      -- more is under 5% of the dagger's score.
      assert.is_nil(U.TooltipVerdict(cutlass, d, R, { style = "sinister" }))
      kept[1600] = 2.7                                             -- Build has read it since
      assert.same({ say("Upgrade: +0.3 Damage per Second over your Hook Dagger") },
        U.TooltipVerdict(cutlass, d, R, { style = "sinister" }))
      -- The same DPS at a slower speed: the swing is all that changes, and the line says so.
      statsOf[cutlass] = DPS(10)
      assert.same({ say("Upgrade: +1.20 Speed over your Hook Dagger") }, U.TooltipVerdict(cutlass, d, R, { style = "sinister" }))
      assert.equal(0, reads)
    end)

    -- The tooltip weighs a two-hander against both hands as Build does, with the dual-wield miss.
    it("says the DPS a two-hander gives over a pair as the HERO tab does", function()
      local char = { ap = 400, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0004 } }
      local SWORD = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
      items[2022], items[2023], items[2024] = SWORD, SWORD, { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
      local main, off, great = link(2022, "Short Sword"), link(2023, "Main Gauche"), link(2024, "Greatsword")
      worn[16], worn[17] = main, off
      statsOf[main], statsOf[off], statsOf[great] = DPS(25), DPS(20), DPS(60)
      local d = quiet({ char = function() return char end })
      local m = U.ModelFor(d, "WARRIOR")
      -- 93 against 0.8 x (25 + 400 / 14) + 0.4 x (20 + 400 / 14), each times 1.05.
      assert.same({ say("Upgrade: +27.6 DPS (+15 Damage per Second) over your Short Sword and Main Gauche") },
        U.TooltipVerdict(great, d, U.WeightsFor({}, "WARRIOR", m), { model = m }))
      statsOf[great] = DPS(30)                                       -- -3.9: the off hand's swing was worth more
      assert.is_nil(U.TooltipVerdict(great, d, U.WeightsFor({}, "WARRIOR", m), { model = m }))
    end)

    -- Speed is where the two would drift apart: both speeds kept, the tooltip says Build's figure.
    it("says a rogue's slower dagger adds what the HERO tab says, both speeds kept", function()
      local owner = { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0015150 } }
      local d = dressRogue(owner, 10, 1.5, 10, 1.5)
      items[2011] = items[MAIN]
      statsOf["item:2011"], speedOf[2011] = DPS(10), 2.8
      local m = U.ModelFor(d, "ROGUE", true)
      local weights = U.WeightsFor({}, "ROGUE", m)
      local main = bestIn(U.Build(gear({ [2011] = "500:0:0" }), d, weights, nil, { model = m }), "MAINHAND")
      local slow = link(2011, "Slow Dagger")
      statsOf[slow] = DPS(10)
      local lines = U.TooltipVerdict(slow, d, weights, { model = U.ModelFor(d, "ROGUE", false) })
      assert.equal("Upgrade: " .. U.DpsFigure(main.dps) .. " DPS (Speed 1.50 to 2.80) over your item:2001",
        lines[1].text)
      assert.equal("+4.4", (U.DpsFigure(main.dps)))
    end)

    -- Owner, 14.11: Big Bronze Knife over Serrated Knife read "+1.9 DPS (-1 Agility, +0.9 Damage per
    -- Second), +2 Stamina", the parts well under the figure. Most of it is the slower swing, which
    -- adds Sinister Strike's damage: the brackets say so, for a main hand whose speed counts.
    describe("the main hand's speed in the brackets", function()
      local DAGGER = { loc = "INVTYPE_WEAPON", class = 2, sub = 15 }
      local knife, hook
      local function owner()
        _G.ITEM_MOD_AGILITY_SHORT = "Agility"
        items[2091], items[2092] = DAGGER, DAGGER
        knife, hook = link(2091, "Serrated Knife"), link(2092, "Hook Dagger of the Monkey")
        worn[16], worn[17] = knife, hook
        statsOf[knife] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 9.1, ITEM_MOD_AGILITY_SHORT = 1,
          ITEM_MOD_STAMINA_SHORT = 1 }
        statsOf[hook] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10, ITEM_MOD_AGILITY_SHORT = 2,
          ITEM_MOD_STAMINA_SHORT = 2 }
        speedOf[2091], speedOf[2092] = 1.6, 1.5
        local d = rogue({ level = function() return 17 end, char = function()
          return { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
            critPer = { AGI = 0.0015150 } }
        end })
        d.usable = function() return true end
        return d
      end
      local agility
      before_each(function() agility = _G.ITEM_MOD_AGILITY_SHORT end)
      after_each(function() _G.ITEM_MOD_AGILITY_SHORT = agility end)
      -- A main-hand dagger with `stats` at `speed` (nil: the client never tells it): Build reads its
      -- speed as the HERO tab does, then the tooltip says its line, by the speeds kept.
      local function line(id, name, stats, speed, loc)
        local d = owner()
        items[id], speedOf[id] = loc and { loc = loc, class = 2, sub = 15 } or DAGGER, speed
        local str = link(id, name)
        statsOf[str], statsOf["item:" .. id] = stats, stats
        local m = U.ModelFor(d, "ROGUE", true)
        local weights = U.WeightsFor({}, "ROGUE", m)
        local r = U.Build(gear({ [id] = "100:0:0" }), d, weights, nil, { model = m })
        if loc and speed then d.speed(id, true) end                   -- an off-hand piece: Build reads none
        local tip = U.TooltipVerdict(str, d, weights, { model = U.ModelFor(d, "ROGUE", false) })
        return tip and tip[1].text, r
      end
      local BIG = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 3 }
      local QUICK = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 3 }

      it("says the owner's slower knife's speed, in the line's own colour", function()
        local text, r = line(2093, "Big Bronze Knife", BIG, 1.9)
        assert.near(1.6916756, bestIn(r, "MAINHAND").dps, 1e-6)
        assert.equal("Upgrade: +1.7 DPS (" .. red("-1 Agility") .. ", +0.9 Damage per Second, Speed 1.60 to 1.90)"
          .. ", +2 Stamina over your Serrated Knife", text)
      end)

      it("says no speed when the two are the same", function()
        for _, speed in ipairs({ 1.6, 1.63 }) do                       -- 1.63: under 0.05 apart
          local text, r = line(2094, "Bronze Knife", BIG, speed)
          assert.equal("Upgrade: " .. U.DpsFigure(bestIn(r, "MAINHAND").dps) .. " DPS (" .. red("-1 Agility")
            .. ", +0.9 Damage per Second), +2 Stamina over your Serrated Knife", text, speed)
        end
      end)

      it("never says an off-hand piece's speed", function()
        local text = line(2095, "Parrying Dirk", QUICK, 1.9, "INVTYPE_WEAPONOFFHAND")
        assert.is_string(text)
        assert.is_nil(text:find("Speed", 1, true))
        assert.truthy(text:find("over your Hook Dagger of the Monkey", 1, true))
      end)

      it("says a faster one's speed in red", function()
        local text, r = line(2096, "Quick Knife", QUICK, 1.3)
        local figure = U.DpsFigure(bestIn(r, "MAINHAND").dps)
        assert.equal("Upgrade: " .. figure .. " DPS (" .. red("-1 Agility") .. ", +2.9 Damage per Second, "
          .. red("Speed 1.60 to 1.30") .. "), +2 Stamina over your Serrated Knife", text)
      end)

      it("says no speed the client has not told", function()
        local text = line(2097, "Odd Knife", BIG, nil)
        assert.equal("Upgrade: +0.7 DPS (" .. red("-1 Agility") .. ", +0.9 Damage per Second)"
          .. ", +2 Stamina over your Serrated Knife", text)
      end)
    end)

    -- The tooltip and the HERO tab say the same DPS, the worn main hand at the speed Build read.
    it("says what a piece adds to the character's DPS, the stats that make it in brackets, each loss red", function()
      local names = { ITEM_MOD_AGILITY_SHORT = "Agility", ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power",
        RESISTANCE0_NAME = "Armor" }
      local old = {}
      for k, v in pairs(names) do old[k], _G[k] = _G[k], v end
      finally(function() for k in pairs(names) do _G[k] = old[k] end end)
      local d = dressRogue(CHAR, 8, 1.8, 6, 1.7)
      local m = U.ModelFor(d, "ROGUE", true)
      local weights = U.WeightsFor({}, "ROGUE", m)
      local chest = bestIn(U.Build(gear(LOTS), d, weights, nil, { model = m }), "CHEST")
      d.usable = function() error("a tooltip read inside a tooltip") end
      local harness, vest, tunic = link(HARNESS, "Feral Harness of Power"), link(3003, "Sturdy Vest"),
        link(TUNIC, "Fine Leather Tunic")
      items[3003] = items[TUNIC]
      worn[5], statsOf[tunic], statsOf[harness] = tunic, statsOf["item:3001"], statsOf["item:3002"]
      statsOf[vest] = { ITEM_MOD_STAMINA_SHORT = 20, RESISTANCE0_NAME = 80 }
      local tip = { model = U.ModelFor(d, "ROGUE", false) }
      assert.same({ say("Upgrade: " .. U.DpsFigure(chest.dps) .. " DPS (" .. red("-4 Agility") .. ", +14 Attack Power), "
        .. red("-3 Stamina") .. ", +8 Armor over your Fine Leather Tunic") }, U.TooltipVerdict(harness, d, weights, tip))
      assert.equal("+0.9", (U.DpsFigure(chest.dps)))
      -- A piece that costs DPS and wins on the rest: the figure red too.
      assert.same({ say("Upgrade: " .. red("-0.4 DPS") .. " (" .. red("-4 Agility") .. "), +17 Stamina, +7 Armor"
        .. " over your Fine Leather Tunic") }, U.TooltipVerdict(vest, d, weights, tip))
      -- Without a model, as before.
      assert.same({ say("Upgrade: " .. red("-4 Agility") .. ", " .. red("-3 Stamina") .. ", +8 Armor, +14 Attack Power"
        .. " over your Fine Leather Tunic") }, U.TooltipVerdict(harness, d, weights))
    end)
  end)

  it("says a scan saved before suffix versions is stale", function()
    items[101] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
    statsOf["item:101"] = STR(3)
    assert.is_true(U.Build({ v = 1, at = 5, items = { [101] = "10:0:0" } }, drv(), W).stale)
    assert.is_nil(U.Build({ v = 2, at = 5, items = { [101] = "10:0:0" } }, drv(), W).stale)
  end)

  it("scores each version of a random-suffix item by its own stats", function()
    items[200] = { loc = "INVTYPE_CLOAK", class = 4, sub = 1 }
    statsOf = { ["item:200:0:0:0:0:0:-12:3"] = { ITEM_MOD_INTELLECT_SHORT = 6 },   -- of the Owl: nothing for W
                ["item:200:0:0:0:0:0:-9:3"] = STR(4) }                              -- of the Bear
    local r = U.Build(gear({ [200] = "50:-12:3 90:-9:3" }), drv(), W)
    assert.equal(1, #r.slots)
    assert.equal(90, r.slots[1].best.unit)
    assert.equal("item:200:0:0:0:0:0:-9:3", r.slots[1].best.itemString)
  end)

  it("never scores a piece the client has not answered for, and asks for it once", function()
    items[300] = { loc = "INVTYPE_FEET", class = 4, sub = 2, loading = true }   -- no level yet
    items[301] = { loc = "INVTYPE_FEET", class = 4, sub = 2 }                   -- no stats yet
    local r = U.Build(gear({ [300] = "10:0:0", [301] = "20:0:0" }), drv(), W)
    assert.equal(0, #r.slots)
    assert.equal(2, r.loading)
    table.sort(requested)
    assert.same({ 300, 301 }, requested)
    -- M1 (final review): the exact ids still loading, for the window to filter arrivals against.
    assert.same({ [300] = true, [301] = true }, r.loadingIds)
  end)

  -- Owner, 14.11: his rogue was offered cloth robes "of the Tiger", one as GoldCap's pick, over his
  -- leather tunic. A rogue, a warrior and a hunter can wear cloth and never want it; a cloak stays.
  it("never offers a rogue, a warrior or a hunter cloth, a cloak aside", function()
    local ROBE, LEATHER, CLOAK = 4001, 4002, 4003
    items[ROBE] = { loc = "INVTYPE_ROBE", class = 4, sub = 1 }
    items[LEATHER] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    items[CLOAK] = { loc = "INVTYPE_CLOAK", class = 4, sub = 1 }
    statsOf["item:4001"], statsOf["item:4002"], statsOf["item:4003"] = STR(9), STR(5), STR(3)
    local lots = gear({ [ROBE] = "100:0:0", [LEATHER] = "200:0:0", [CLOAK] = "50:0:0" })
    local function offered(class, money)
      local r = U.Build(lots, drv({ classFile = function() return class end, money = money }), W)
      local out = { CHEST = {}, BACK = {} }
      for _, sl in ipairs(r.slots) do
        local into = out[sl.group]
        if into then
          into[#into + 1] = sl.best.itemID
          for _, a in ipairs(sl.alts) do into[#into + 1] = a.itemID end
        end
      end
      return out, r
    end
    for _, class in ipairs({ "ROGUE", "WARRIOR", "HUNTER" }) do
      local out = offered(class)
      assert.same({ LEATHER }, out.CHEST, class)                    -- the robe scores more, and is no choice
      assert.same({ CLOAK }, out.BACK, class)
    end
    -- Nor GoldCap's pick: the set for the gold carried takes the leather.
    local _, r = offered("ROGUE", function() return 1000 end)
    assert.equal(LEATHER, r.set.picks.CHEST.itemID)
    for _, class in ipairs({ "PALADIN", "SHAMAN", "DRUID", "MAGE" }) do
      assert.equal(ROBE, offered(class).CHEST[1], class)
    end
    -- A robe worn is still what a chest is weighed against.
    worn[5] = "item:4001"
    statsOf["item:4002"] = STR(12)
    local out = offered("ROGUE")
    assert.same({ LEATHER }, out.CHEST)
    assert.same({ U.Wants("ROGUE", "INVTYPE_ROBE", 4, 1), U.Wants("ROGUE", "INVTYPE_CLOAK", 4, 1),
      U.Wants("ROGUE", "INVTYPE_CHEST", 4, 2), U.Wants("SHAMAN", "INVTYPE_CHEST", 4, 1) }, { false, true, true, true })
  end)

  -- An enhancement shaman in leather was offered mostly cloth (a player, 23.12): the class alone kept it
  -- out, so a shaman, a paladin and a druid got it whatever they fight as. Their role says it now.
  it("never offers cloth to a shaman, a paladin or a druid that fights in its armour, a cloak aside", function()
    local ROBE, LEATHER, CLOAK = 4001, 4002, 4003
    items[ROBE] = { loc = "INVTYPE_ROBE", class = 4, sub = 1 }
    items[LEATHER] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    items[CLOAK] = { loc = "INVTYPE_CLOAK", class = 4, sub = 1 }
    statsOf["item:4001"], statsOf["item:4002"], statsOf["item:4003"] = STR(9), STR(5), STR(3)
    local lots = gear({ [ROBE] = "100:0:0", [LEATHER] = "200:0:0", [CLOAK] = "50:0:0" })
    local function best(class, role)
      local d = drv({ classFile = function() return class end })
      local r = U.Build(lots, d, W, nil, { role = role })
      return bestIn(r, "CHEST").itemID, bestIn(r, "BACK").itemID, U.TooltipVerdict("item:4001", d, W, { role = role })
    end
    for _, case in ipairs({ { "SHAMAN", "melee" }, { "PALADIN", "melee" }, { "PALADIN", "tank" },
        { "DRUID", "melee" }, { "DRUID", "tank" } }) do
      local chest, back, tip = best(case[1], case[2])
      local who = case[1] .. " " .. case[2]
      assert.equal(LEATHER, chest, who)
      assert.equal(CLOAK, back, who)
      assert.is_nil(tip, who)                                       -- nor does the item's tooltip call it an upgrade
    end
    -- Casting or healing, they wear it; with no role said, as before.
    for _, case in ipairs({ { "SHAMAN", "caster" }, { "SHAMAN", "healer" }, { "PALADIN", "healer" },
        { "DRUID", "caster" }, { "DRUID", "healer" }, { "SHAMAN" }, { "MAGE", "caster" } }) do
      local chest, _, tip = best(case[1], case[2])
      assert.equal(ROBE, chest, case[1] .. " " .. tostring(case[2]))
      assert.is_table(tip, case[1] .. " " .. tostring(case[2]))
    end
  end)

  it("keeps out what the class cannot use: its armour rules, and a red line on the tooltip", function()
    items[400] = { loc = "INVTYPE_CHEST", class = 4, sub = 4 }        -- plate at 20: not before 40
    items[401] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }     -- two-handed sword
    items[402] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 1 }     -- two-handed axe
    statsOf = { ["item:400"] = STR(20), ["item:401"] = STR(10), ["item:402"] = STR(9) }
    usableOf = { ["item:401"] = false }                               -- the skill is not trained: red
    local r = U.Build(gear({ [400] = "10:0:0", [401] = "20:0:0", [402] = "30:0:0" }), drv(), W)
    assert.equal(1, #r.slots)
    assert.equal("MAINHAND", r.slots[1].best.group)
    assert.equal(402, r.slots[1].best.itemID)
    items[500] = { loc = "INVTYPE_LEGS", class = 4, sub = 2 }           -- leather
    statsOf["item:500"] = STR(3)
    assert.equal(0, #U.Build(gear({ [500] = "5:0:0" }), drv({ classFile = function() return "MAGE" end }), W).slots)
  end)

  it("offers a piece one or two levels ahead only when nothing usable now qualifies", function()
    items[600] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 22 }
    items[601] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 23 }   -- three ahead: never
    statsOf = { ["item:600"] = STR(5), ["item:601"] = STR(9) }
    local r = U.Build(gear({ [600] = "10:0:0", [601] = "5:0:0" }), drv(), W)
    assert.equal(600, r.slots[1].best.itemID)
    assert.equal(22, r.slots[1].best.later)
    items[602] = { loc = "INVTYPE_LEGS", class = 4, sub = 2, minLevel = 18 }
    statsOf["item:602"] = STR(2)
    r = U.Build(gear({ [600] = "10:0:0", [602] = "999:0:0" }), drv(), W)
    assert.equal(602, r.slots[1].best.itemID)                    -- usable now wins, even dearer
    assert.is_nil(r.slots[1].best.later)
  end)

  -- Final review M4: a level-ahead pick used to trust only the class table, so a class the table
  -- does not know could never get one -- even when the tooltip itself says yes.
  it("runs the tooltip usability check for a level-ahead pick too, not just the class table", function()
    items[1200] = { loc = "INVTYPE_LEGS", class = 4, sub = 1, minLevel = 22 }   -- TINKER: not in ARMOR
    statsOf["item:1200"] = STR(5)
    local tinker = drv({ classFile = function() return "TINKER" end })
    assert.equal(0, #U.Build(gear({ [1200] = "10:0:0" }), tinker, W).slots)
    usableOf["item:1200"] = true
    local r = U.Build(gear({ [1200] = "10:0:0" }), tinker, W)
    assert.equal(1, #r.slots)
    assert.equal(1200, r.slots[1].best.itemID)
    assert.equal(22, r.slots[1].best.later)
  end)

  it("compares a two-hander with main and off hand together, and skips the off hand under a two-hander", function()
    items[910] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }
    items[911] = { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
    worn[16], worn[17] = "item:910", "item:911"
    statsOf = { ["item:910"] = STR(6), ["item:911"] = { ITEM_MOD_STAMINA_SHORT = 8 } }   -- 6 + 4 = 10
    items[700] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
    items[701] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
    statsOf["item:700"], statsOf["item:701"] = STR(9), STR(12)
    local r = U.Build(gear({ [700] = "10:0:0", [701] = "80:0:0" }), drv(), W)
    assert.equal(1, #r.slots)
    assert.equal(701, r.slots[1].best.itemID)
    assert.equal(2, r.slots[1].best.gain)
    items[920] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
    worn[16], worn[17] = "item:920", nil
    statsOf["item:920"] = STR(12)
    items[702] = { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
    statsOf["item:702"] = { ITEM_MOD_STAMINA_SHORT = 20 }
    assert.equal(0, #U.Build(gear({ [702] = "1:0:0" }), drv(), W).slots)
  end)

  -- Final review I1: a class that can equip a dagger (per the WEAPON table) is not necessarily
  -- allowed to WEAR ONE IN THE OFF HAND -- that is a separate dual-wield restriction the tooltip
  -- does not redline, so ClassAllows alone offered it.
  it("offers an off-hand weapon only to a class and level that can dual-wield", function()
    items[1100] = { loc = "INVTYPE_WEAPONOFFHAND", class = 2, sub = 15 }   -- dagger
    statsOf["item:1100"] = STR(5)
    -- The default driver: a level-20 warrior -- dual-wields from level 20.
    assert.equal(1, #U.Build(gear({ [1100] = "10:0:0" }), drv(), W).slots)
    -- A level-19 warrior cannot yet.
    assert.equal(0, #U.Build(gear({ [1100] = "10:0:0" }), drv({ level = function() return 19 end }), W).slots)
    -- A rogue always can, at any level.
    assert.equal(1, #U.Build(gear({ [1100] = "10:0:0" }),
      drv({ classFile = function() return "ROGUE" end, level = function() return 1 end }), W).slots)
    -- A mage can equip a dagger (ClassAllows says yes) but can never dual-wield one.
    assert.equal(0, #U.Build(gear({ [1100] = "10:0:0" }),
      drv({ classFile = function() return "MAGE" end, level = function() return 60 end }), W).slots)
    -- Nor a shaman, on WoW: Forever as in Classic, at any level: an off-hand fist weapon it can use.
    items[1102] = { loc = "INVTYPE_WEAPONOFFHAND", class = 2, sub = 13 }
    statsOf["item:1102"] = STR(5)
    assert.is_true(U.ClassAllows("SHAMAN", 2, 13, 60))
    assert.equal(0, #U.Build(gear({ [1102] = "10:0:0" }),
      drv({ classFile = function() return "SHAMAN" end, level = function() return 60 end }), W).slots)
  end)

  it("trusts the client's own CanDualWield over the Classic fallback when it answers", function()
    items[1101] = { loc = "INVTYPE_WEAPONOFFHAND", class = 2, sub = 15 }
    statsOf["item:1101"] = STR(5)
    -- A rogue would fall back to true, but the client says no.
    assert.equal(0, #U.Build(gear({ [1101] = "10:0:0" }),
      drv({ classFile = function() return "ROGUE" end, canDualWield = function() return false end }), W).slots)
    -- A class the Classic fallback table does not list, but the client says yes.
    assert.equal(1, #U.Build(gear({ [1101] = "10:0:0" }),
      drv({ classFile = function() return "SHAMAN" end, canDualWield = function() return true end }), W).slots)
  end)

  it("weighs a ring against the ring on each finger, each finger its own slot", function()
    items[800] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    items[801] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    items[802] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    worn[11], worn[12] = "item:801", "item:802"
    statsOf = { ["item:801"] = STR(3), ["item:802"] = STR(6), ["item:800"] = STR(4) }
    local r = U.Build(gear({ [800] = "7:0:0" }), drv(), W)
    assert.equal(1, #r.slots)                                     -- it beats only the first finger's
    assert.equal("FINGER1", r.slots[1].group)
    assert.equal(800, r.slots[1].best.itemID)
    assert.equal(1, r.slots[1].best.gain)
  end)

  -- The HERO tab draws a group's choices on the paper doll's own slot: the one it is weighed against.
  it("names the worn slot each group is weighed against, each finger its own", function()
    items[300] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
    items[800] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    statsOf = { ["item:300"] = STR(5), ["item:800"] = STR(9), ["item:801"] = STR(6), ["item:802"] = STR(3) }
    worn[11], worn[12] = "item:801", "item:802"
    local r = U.Build(gear({ [300] = "5:0:0", [800] = "7:0:0" }), drv(), W)
    local got = {}
    for i, sl in ipairs(r.slots) do got[i] = { sl.group, sl.invSlot, sl.worn, sl.best.gain } end
    assert.same({ { "HEAD", 1, nil, 5 }, { "FINGER1", 11, "item:801", 3 }, { "FINGER2", 12, "item:802", 6 } }, got)
    worn[11], worn[12] = nil, nil                         -- an empty finger counts as nothing worn
    r = U.Build(gear({ [800] = "7:0:0" }), drv(), W)
    assert.same({ 11, 12 }, { r.slots[1].invSlot, r.slots[2].invSlot })
  end)

  -- Owner, 14.11: a slot with thirty rings showed one, the strongest also the cheapest.
  it("fills a slot's choices with the next strongest items when the strongest is also the cheapest", function()
    for id = 810, 815 do items[id] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 } end
    statsOf = { ["item:810"] = STR(9), ["item:811"] = STR(8), ["item:812"] = STR(7), ["item:813"] = STR(6),
      ["item:814"] = STR(5), ["item:815"] = STR(4) }
    statsOf["item:811::::::::::::1:12718"] = STR(8)
    local r = U.Build({ v = 2, at = 5, items = { [810] = "10:0:0", [811] = "20:0:0;21:0:0:12718", [812] = "30:0:0",
      [813] = "40:0:0", [814] = "50:0:0", [815] = "60:0:0" } }, drv(), W)
    assert.equal(810, r.slots[1].best.itemID)
    assert.same({ 811, 812, 813 }, idsOf(r.slots[1].alts))       -- one version of 811, any price
    assert.equal(U.C.ALTS, #r.slots[1].alts)
    -- A cheaper piece on the frontier: the frontier's choices only, as before.
    r = U.Build(gear({ [810] = "50:0:0", [811] = "20:0:0", [812] = "30:0:0" }), drv(), W)
    assert.same({ 811 }, idsOf(r.slots[1].alts))
  end)

  -- In game, 13.11: right after a reload five groups had no choices, and the panel said nothing beat
  -- what was worn, because the worn pieces' stats had not answered yet.
  it("says which groups wait for the stats of what is worn, instead of dropping them unsaid", function()
    items[101] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
    items[500] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    items[800] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    worn[1], worn[5], worn[11], worn[12], worn[7] = "item:900", "item:905", "item:801", "item:802", "item:907"
    statsOf = { ["item:101"] = STR(9), ["item:500"] = STR(9), ["item:800"] = STR(9), ["item:905"] = STR(1),
      ["item:801"] = STR(2) }
    -- The helm and the second ring worn have not answered; the legs worn neither, but nothing on the
    -- auction house goes there, so the legs wait for nothing. The first finger's ring answered.
    local function groups(r) local g = {} for i, sl in ipairs(r.slots) do g[i] = sl.group end return g end
    local r = U.Build(gear({ [101] = "5:0:0", [500] = "5:0:0", [800] = "5:0:0" }), drv(), W)
    assert.same({ HEAD = true, FINGER2 = true }, r.waiting)
    assert.same({ "CHEST", "FINGER1" }, groups(r))
    assert.is_true(r.loading >= 2)
    -- Answered: nothing waits, and the groups are weighed.
    statsOf["item:900"], statsOf["item:802"] = STR(1), STR(1)
    r = U.Build(gear({ [101] = "5:0:0", [500] = "5:0:0", [800] = "5:0:0" }), drv(), W)
    assert.is_nil(r.waiting)
    assert.same({ "HEAD", "CHEST", "FINGER1", "FINGER2" }, groups(r))
  end)

  it("shows a class it has no rules for only what the tooltip says it can use", function()
    items[1000] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
    statsOf["item:1000"] = STR(3)
    local tinker = drv({ classFile = function() return "TINKER" end })
    assert.equal(0, #U.Build(gear({ [1000] = "1:0:0" }), tinker, W).slots)
    usableOf["item:1000"] = true
    assert.equal(1, #U.Build(gear({ [1000] = "1:0:0" }), tinker, W).slots)
  end)

  it("says what it lacks instead of guessing", function()
    assert.is_true(U.Build(gear({}), drv(), {}).noWeights)
    assert.is_true(U.Build(nil, drv(), W).noScan)
  end)

  it("scores, diffs and words stats with the client's own names", function()
    local was = { _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_STAMINA_SHORT, _G.ITEM_MOD_DAMAGE_PER_SECOND_SHORT }
    _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_STAMINA_SHORT = "Strength", "Stamina"
    _G.ITEM_MOD_DAMAGE_PER_SECOND_SHORT = nil
    local score, parts = U.Score({ ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 2, ITEM_MOD_SPIRIT_SHORT = 9 }, W)
    assert.equal(5, score)
    assert.same({ ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 2 }, parts)   -- spirit weighs nothing here
    local diffs = U.Diff({ ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5.5 },
      { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 4 })
    assert.same({ ITEM_MOD_STRENGTH_SHORT = 3, ITEM_MOD_STAMINA_SHORT = -1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 1.5 }, diffs)
    assert.same({
      { text = "+3 Strength", loss = false, token = "STR", key = "ITEM_MOD_STRENGTH_SHORT", value = 3, name = "Strength" },
      { text = "-1 Stamina", loss = true, token = "STA", key = "ITEM_MOD_STAMINA_SHORT", value = -1, name = "Stamina" },
      { text = "+1.5 DPS", loss = false, token = "DPS", key = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", value = 1.5, name = "DPS" },
    }, U.DiffParts(diffs))   -- no client name: the token
    _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_STAMINA_SHORT, _G.ITEM_MOD_DAMAGE_PER_SECOND_SHORT = was[1], was[2], was[3]
  end)

  -- HERO plan, Finding 3 (2026-11-13): in Classic a point of weapon DPS is worth 14 attack power and
  -- the off hand swings for half. A rogue's or warrior's gun only pulls: its DPS counts for nothing
  -- (14.11, as GearQuest Forever weighs it; a seventh until then).
  -- One table maps the client's stat keys to GoldCap's stats: every stat has its keys, each key is
  -- one of the client's own strings, and spell power counts for damage and healing alike, said once.
  it("reads every stat through the one table of the client's keys, spell power for damage and healing", function()
    local seen = {}
    for _, row in ipairs(U.STAT_KEYS) do
      assert.is_truthy(row[1]:match("^ITEM_MOD_[%u%d_]+_SHORT$") or row[1] == "RESISTANCE0_NAME", row[1])
      assert.is_nil(seen[row[1]], row[1] .. " twice")
      seen[row[1]] = true
      assert.is_true(#row >= 2, row[1])
    end
    for _, token in ipairs(U.TOKEN_ORDER) do
      assert.is_true(#U.TOKENS[token] >= 1, token)
      assert.is_truthy(U.TokenKey(token), token)
    end
    assert.same({ "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT" }, U.TOKENS.SP)
    assert.same({ "ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT" }, U.TOKENS.HEAL)
    assert.equal("ITEM_MOD_SPELL_HEALING_DONE_SHORT", U.TokenKey("HEAL"))
    assert.equal("ITEM_MOD_SPELL_POWER_SHORT", U.TokenKey("SP"))
    -- "of Healing" (13.11): 9 healing, 3 damage, 1 intellect; "of Magic": 5 spell power.
    local healing = { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 9, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 3, ITEM_MOD_INTELLECT_SHORT = 1 }
    local magic = { ITEM_MOD_SPELL_POWER_SHORT = 5, ITEM_MOD_INTELLECT_SHORT = 1 }
    local healer = { HEAL = 1, SP = 0.25, INT = 2 }
    assert.near(9 + 0.75 + 2, (U.Score(healing, healer)), 1e-9)
    local score, parts = U.Score(magic, healer)
    assert.near(5 + 1.25 + 2, score, 1e-9)
    assert.same(magic, parts)
    _G.ITEM_MOD_SPELL_POWER_SHORT, _G.ITEM_MOD_INTELLECT_SHORT = "Spell Power", "Intellect"
    finally(function() _G.ITEM_MOD_SPELL_POWER_SHORT, _G.ITEM_MOD_INTELLECT_SHORT = nil, nil end)
    local said = {}
    for _, part in ipairs(U.DiffParts(U.Diff(parts, {}))) do said[#said + 1] = part.text end
    assert.same({ "+1 Intellect", "+5 Spell Power" }, said)
  end)

  it("weighs off-hand DPS at half and a rogue's gun at nothing", function()
    local w = { DPS = 7 }
    local dps = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }
    assert.equal(35, U.Score(dps, w, U.DpsFactor("ROGUE", "OFFHAND")))
    assert.equal(0, U.Score(dps, w, U.DpsFactor("ROGUE", "RANGED")))
    assert.equal(0, U.Score(dps, w, U.DpsFactor("WARRIOR", "RANGED")))
    assert.equal(70, U.Score(dps, w, U.DpsFactor("ROGUE", "MAINHAND")))
    assert.equal(70, U.Score(dps, w, U.DpsFactor("DEATHKNIGHT", "RANGED")))   -- a class not listed: as before
    assert.equal(70, U.Score(dps, w))                                    -- no factor: 1
    -- Only DPS's share is scaled, and the parts stay the piece's own numbers.
    local score, parts = U.Score({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10, ITEM_MOD_STRENGTH_SHORT = 2 },
      { DPS = 7, STR = 1 }, 0.5)
    assert.equal(37, score)
    assert.same({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10, ITEM_MOD_STRENGTH_SHORT = 2 }, parts)
  end)

  it("prefers a slower main hand for Sinister Strike", function()
    local ref = 1 + 2 / 4.5
    assert.near((1 + 2.6 / 4.5) / ref, U.DpsFactor("ROGUE", "MAINHAND", 2.6), 1e-9)
    assert.near((1 + 1.8 / 4.5) / ref, U.DpsFactor("ROGUE", "MAINHAND", 1.8), 1e-9)
    assert.equal(1, U.DpsFactor("ROGUE", "MAINHAND", nil))
    assert.equal(0.5, U.DpsFactor("ROGUE", "OFFHAND", 2.6))        -- Sinister Strike swings the main hand
    assert.equal(1, U.DpsFactor("WARRIOR", "MAINHAND", 3.8))       -- no ability timer: speed changes nothing
  end)

  it("reads the rogue's style from the worn main hand unless the player chose one", function()
    assert.equal("backstab", U.StyleFor({}, "ROGUE", 15))
    assert.equal("sinister", U.StyleFor({}, "ROGUE", 7))
    assert.equal("sinister", U.StyleFor(nil, "ROGUE", nil))         -- nothing worn, no prefs yet
    assert.equal("sinister", U.StyleFor({ heroStyle = "sinister" }, "ROGUE", 15))
    assert.equal("backstab", U.StyleFor({ heroStyle = "backstab" }, "ROGUE", 7))
    assert.equal("backstab", U.StyleFor({ heroStyle = "bogus" }, "ROGUE", 15))   -- not a style: the weapon says
    assert.is_nil(U.StyleFor({ heroStyle = "backstab" }, "WARRIOR", 15))
  end)

  -- Owner, 14.11: does HERO weigh every class right? Each class's weapon DPS per hand, the hand it
  -- fights with at 1, and its starting DPS and AP weights.
  it("weighs every class's weapon DPS in the hand it fights with, at 14 attack power", function()
    local CLASSES = {
      -- class        main  off   ranged  DPS  AP
      { "WARRIOR",    1,    0.5,  0,      7,   0.5 },
      { "ROGUE",      1,    0.5,  0,      7,   0.5 },
      { "PALADIN",    1,    0.5,  0,      7,   0.5 },
      { "SHAMAN",     1,    0.5,  0,      4.2, 0.3 },
      { "HUNTER",     0.1,  0.05, 1,      5.6, 0.4 },
      { "MAGE",       0,    0,    1,      2,   nil },
      { "PRIEST",     0,    0,    1,      2,   nil },
      { "WARLOCK",    0,    0,    1,      2,   nil },
      { "DRUID",      0,    0,    0,      nil, 0.3 },
    }
    for _, row in ipairs(CLASSES) do
      local class = row[1]
      assert.same({ row[2], row[3], row[4] },
        { U.DpsFactor(class, "MAINHAND"), U.DpsFactor(class, "OFFHAND"), U.DpsFactor(class, "RANGED") }, class)
      local d = U.DEFAULT_WEIGHTS[class]
      assert.equal(row[5], d.DPS, class)
      assert.equal(row[6], d.AP, class)
      -- A weapon class's DPS is 14 of its attack power.
      if d.DPS and d.AP then assert.near(14 * d.AP, d.DPS, 1e-9, class) end
    end
    assert.equal(1, U.DpsFactor("DEATHKNIGHT", "MAINHAND"))      -- a class not listed counts as 1
  end)

  it("gives a hunter the bow over a sword that adds more DPS", function()
    items[1500] = { loc = "INVTYPE_RANGED", class = 2, sub = 2 }     -- a bow
    items[1501] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }     -- a one-handed sword
    statsOf["item:1500"], statsOf["item:1501"] = DPS(3), DPS(10)
    local hunter = drv({ classFile = function() return "HUNTER" end, money = function() return 60 end })
    local r = U.Build(gear({ [1500] = "50:0:0", [1501] = "50:0:0" }), hunter, U.DEFAULT_WEIGHTS.HUNTER)
    local by = {}
    for _, slot in ipairs(r.slots) do by[slot.group] = slot.best end
    assert.near(3 * 5.6, by.RANGED.gain, 1e-9)
    assert.near(10 * 5.6 * 0.1, by.MAINHAND.gain, 1e-9)
    assert.is_true(by.RANGED.gain > by.MAINHAND.gain)
    -- Gold for one of them: the bow.
    assert.equal(1500, r.set.picks.RANGED.itemID)
    assert.is_nil(r.set.picks.MAINHAND)
  end)

  it("gives a priest the wand's DPS and none of a staff's, the staff counted for its stats", function()
    items[1600] = { loc = "INVTYPE_RANGEDRIGHT", class = 2, sub = 19 }   -- a wand
    items[1601] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 10 }      -- a staff
    items[1602] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 10 }
    statsOf["item:1600"], statsOf["item:1601"] = DPS(5), DPS(20)
    statsOf["item:1602"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20, ITEM_MOD_INTELLECT_SHORT = 2 }
    local priest = drv({ classFile = function() return "PRIEST" end })
    local w = U.DEFAULT_WEIGHTS.PRIEST
    local r = U.Build(gear({ [1600] = "50:0:0", [1601] = "50:0:0" }), priest, w)
    assert.equal(1, #r.slots)                                        -- the staff's DPS is nothing to it
    assert.equal("RANGED", r.slots[1].group)
    assert.equal(5 * 2, r.slots[1].best.gain)
    r = U.Build(gear({ [1602] = "50:0:0" }), priest, w)
    assert.equal("MAINHAND", r.slots[1].group)
    assert.equal(2, r.slots[1].best.gain)
    assert.same({ ITEM_MOD_INTELLECT_SHORT = 2 }, r.slots[1].best.diffs)   -- its DPS not even shown
  end)

  it("values attack power on a shaman's ring", function()
    items[1700] = { loc = "INVTYPE_FINGER", class = 4, sub = 0 }
    statsOf["item:1700"] = { ITEM_MOD_ATTACK_POWER_SHORT = 10 }
    local shaman = drv({ classFile = function() return "SHAMAN" end })
    local r = U.Build(gear({ [1700] = "50:0:0" }), shaman, U.DEFAULT_WEIGHTS.SHAMAN)
    assert.equal("FINGER1", r.slots[1].group)
    assert.near(3, r.slots[1].best.gain, 1e-9)
  end)

  describe("the character's DPS", function()
    -- Owner, 14.11: "Feral Harness of Power: -4 Agility, -3 Stamina, +8 Armor, +14 Attack Power" left
    -- him adding up stats. Each choice now says what it adds to the character's DPS, counted from
    -- its own numbers as the game counts them, and ranks by it. The numbers below are worked by hand
    -- from the base: each hand's factor times its weapon's DPS and attack power / 14, the main
    -- hand's white part and the off hand at 0.8 while a weapon swings in each, times (1 + crit).
    it("counts a rogue's DPS from its attack power, crit and daggers, and ranks each choice by it", function()
      local d = dressRogue(CHAR, 8, 1.8, 6, 1.7)
      local m = U.ModelFor(d, "ROGUE", true)
      assert.equal(7, m.K)
      -- Main hand (1 + 1.8 / 4.5 - 0.2) / (1 + 2 / 4.5) = 0.8308, off hand 0.5 x 0.8, no ranged.
      assert.near(0.0923077, m.per.AP, 1e-6)
      assert.near(0.0923077, m.per.STR, 1e-6)
      assert.near(0.1012264, m.per.AGI, 1e-6)
      assert.near(17.8373626, m.base, 1e-6)
      -- The weights in force: K times what a point adds, weapon DPS at K (1 + crit), the rest as set.
      local weights, derived = U.WeightsFor({}, "ROGUE", m)
      assert.is_true(derived)
      assert.near(7 * m.per.AGI, weights.AGI, 1e-9)
      assert.near(7 * m.per.STR, weights.STR, 1e-9)
      assert.near(7 * m.per.AP, weights.AP, 1e-9)
      assert.near(7.35, weights.DPS, 1e-9)
      assert.same({ 0.4, 0.01 }, { weights.STA, weights.ARMOR })
      -- Typed into, at the two decimals the window shows.
      local edit = U.EditWeights({}, "ROGUE", m)
      assert.same({ AGI = 0.71, STR = 0.65, AP = 0.65, DPS = 7.35, STA = 0.4, ARMOR = 0.01 }, edit)
      local r = U.Build(gear(LOTS), d, weights, nil, { model = m })
      local chest, hands = bestIn(r, "CHEST"), bestIn(r, "HANDS")
      assert.equal(HARNESS, chest.itemID)
      assert.near(0.8856440, chest.dps, 1e-6)                        -- +14 AP -4 AGI, the crit it costs too
      assert.near(7 * chest.dps - 0.4 * 3 + 0.01 * 8, chest.gain, 1e-9)
      assert.equal(RIGID, hands.itemID)
      assert.near(0.4432615, hands.dps, 1e-6)                        -- +10 AP -3 STR -2 AGI
      assert.near(7 * hands.dps + 0.01 * 3, hands.gain, 1e-9)
      assert.same({ "+0.9", 1 }, { U.DpsFigure(chest.dps) })
      assert.same({ "0.0", 0 }, { U.DpsFigure(0.049) })
      assert.same({ "-0.1", -1 }, { U.DpsFigure(-0.05) })
    end)

    -- The owner's own numbers, read in the client (14.11 13:16): attack power 126, ranged 139, crit
    -- 14.5565%, a point of strength or agility a point of attack power, a point of agility 0.1515% crit,
    -- both daggers about 10 DPS at 1.5, a thrown weapon in the ranged slot (dressRogue) that only
    -- pulls, so the ranged attack power counts for nothing. Two daggers swing: the white hits miss
    -- more, Sinister Strike's do not.
    it("gives the owner's rogue both pieces he doubted as gains, the chest the larger", function()
      local owner = { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0015150 } }
      local d = dressRogue(owner, 10, 1.5, 10, 1.5)
      local m = U.ModelFor(d, "ROGUE", true)
      -- Main hand (1 + 1.5 / 4.5 - 0.2) / (1 + 2 / 4.5) = 0.7846, off hand 0.4: 1.1846 x 19 = 22.51.
      assert.near(0.0969324, m.per.AP, 1e-6)
      assert.near(0.0969324, m.per.STR, 1e-6)
      assert.near(0.1310316, m.per.AGI, 1e-6)
      assert.near(22.5076923, m.base, 1e-6)
      local r = U.Build(gear(LOTS), d, U.WeightsFor({}, "ROGUE", m), nil, { model = m })
      local chest, hands = bestIn(r, "CHEST"), bestIn(r, "HANDS")
      assert.near(0.8277999, chest.dps, 1e-6)
      assert.near(0.4151819, hands.dps, 1e-6)
      assert.is_true(hands.dps > 0)
      assert.is_true(chest.dps > hands.dps)
      assert.is_true(chest.gain > hands.gain)
    end)

    it("gives a warrior's strength the two attack power the game says it does", function()
      items[2101], items[105] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }, { loc = "INVTYPE_HEAD", class = 4, sub = 3 }
      worn[16], statsOf["item:2101"] = "item:2101", DPS(10)
      statsOf["item:105"] = STR(3)
      local d = drv({ char = function()
        return { ap = 200, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
          critPer = { AGI = 0.0004 } }
      end })
      local m = U.ModelFor(d, "WARRIOR")
      assert.near(0.15, m.per.STR, 1e-9)                              -- 2 x (main hand 1) / 14 x 1.05
      assert.near(0.075, m.per.AP, 1e-9)                              -- main hand / 14 x 1.05: no bow worn
      assert.near(0.0097143, m.per.AGI, 1e-6)                         -- crit only: 0.0004 x 24.29
      assert.near(24.285714, m.base, 1e-5)                            -- 10 + 200 / 14
      local r = U.Build(gear({ [105] = "100:0:0" }), d, U.WeightsFor({}, "WARRIOR", m), nil, { model = m })
      assert.near(0.45, bestIn(r, "HEAD").dps, 1e-9)
    end)

    it("counts a hunter's agility through its ranged attack power and the bow", function()
      local BOW = { loc = "INVTYPE_RANGED", class = 2, sub = 2 }
      items[2201], items[2202], items[106] = BOW, BOW, { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
      worn[18] = "item:2201"
      statsOf["item:2201"] = DPS(12)
      statsOf["item:2202"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 14, ITEM_MOD_AGILITY_SHORT = 2 }
      statsOf["item:106"] = { ITEM_MOD_AGILITY_SHORT = 5 }
      local d = drv({ classFile = function() return "HUNTER" end, char = function()
        return { ap = 80, rap = 150, crit = 0.06, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 2 },
          critPer = { AGI = 0.0006 } }
      end })
      local m = U.ModelFor(d, "HUNTER")
      assert.equal(5.6, m.K)
      assert.near(23.285714, m.base, 1e-5)                            -- the bow's 12 and 150 / 14, a melee tenth
      assert.near(0.1729714, m.per.AGI, 1e-6)                         -- (0.1 + 2 x 1) / 14 x 1.06 + 0.0006 x base
      assert.near(0.0075714, m.per.STR, 1e-6)                         -- melee only
      local r = U.Build(gear({ [2202] = "400:0:0", [106] = "100:0:0" }), d, U.WeightsFor({}, "HUNTER", m), nil,
        { model = m })
      assert.near(0.8671071, bestIn(r, "HEAD").dps, 1e-6)             -- 25.1 x 1.063 - 23.29 x 1.06
      assert.near(2.4687029, bestIn(r, "RANGED").dps, 1e-6)
    end)

    -- Review, 14.11: a piece that changes a hand changes how much of the attack power that hand
    -- carries, and the stats on it reach the hands it leaves: each figure is the character's whole
    -- DPS with the piece worn, less what it does now, never a sum of points.
    describe("a weapon that changes a hand", function()
      local function gain(class, char, before, after)
        local m0, m1 = U.DpsModel(class, char, before), U.DpsModel(class, char, after)
        return (m1.base - m0.base) * (1 + char.crit)
      end
      local WARRIOR_CHAR = { ap = 400, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0004 } }
      -- The review's warrior: 280 attack power, two per point of strength, 5% crit.
      local REVIEW = { ap = 280, rap = 140, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 2 },
        critPer = { AGI = 0.0005 } }
      local SWORD, GREAT = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
      local function pair()
        items[2022], items[2023] = SWORD, SWORD
        worn[16], worn[17] = "item:2022", "item:2023"
        statsOf["item:2022"], statsOf["item:2023"] = DPS(20), DPS(15)
        return drv({ char = function() return REVIEW end })
      end

      it("counts a rogue's slower main hand with the attack power it swings with", function()
        local owner = { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
          critPer = { AGI = 0.0015150 } }
        local d = dressRogue(owner, 10, 1.5, 10, 1.5)
        items[2011] = items[MAIN]
        statsOf["item:2011"], speedOf[2011] = DPS(10), 2.8
        local m = U.ModelFor(d, "ROGUE", true)
        local r = U.Build(gear({ [2011] = "500:0:0" }), d, U.WeightsFor({}, "ROGUE", m), nil, { model = m })
        -- 1.3 / 4.5 more Sinister Strikes' worth of the hand's 19, over 1 + 2 / 4.5, times 1.1456.
        assert.near(4.353147, bestIn(r, "MAINHAND").dps, 1e-6)
        assert.near(gain("ROGUE", owner,
          { MAINHAND = { dps = 10, speed = 1.5 }, OFFHAND = { dps = 10 }, RANGED = { dps = 0 } },
          { MAINHAND = { dps = 10, speed = 2.8 }, OFFHAND = { dps = 10 }, RANGED = { dps = 0 } }),
          bestIn(r, "MAINHAND").dps, 1e-9)
        assert.is_nil(bestIn(r, "OFFHAND"))                           -- the same dagger in the off hand: nothing
      end)

      -- The 5% an upgrade must beat what is worn by is of the worn piece's own score, whatever
      -- attack power its hand carries.
      it("still offers a dagger a little better than the one worn, whatever attack power the hand carries", function()
        local owner = { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
          critPer = { AGI = 0.0015150 } }
        local d = dressRogue(owner, 10, 1.5, 10, 1.5)
        items[2012] = items[MAIN]
        statsOf["item:2012"], speedOf[2012] = DPS(10.6), 1.5
        local m = U.ModelFor(d, "ROGUE", true)
        local r = U.Build(gear({ [2012] = "500:0:0" }), d, U.WeightsFor({}, "ROGUE", m), nil, { model = m })
        local main = bestIn(r, "MAINHAND")
        assert.equal(2012, main.itemID)
        assert.near(0.5392968, main.dps, 1e-6)                         -- 0.6 in a 0.78 hand, crits on top
      end)

      -- Review, 14.11: 33 DPS and 30 strength over a bare 20 and 15 showed +2.0, the strength's 60
      -- attack power counted in both hands. The two-hander swings in one.
      it("counts a two-hander's strength in the one hand it swings", function()
        local d = pair()
        items[2021], items[2025] = GREAT, GREAT
        statsOf["item:2021"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 33, ITEM_MOD_STRENGTH_SHORT = 30 }
        statsOf["item:2025"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 21, ITEM_MOD_STRENGTH_SHORT = 30 }
        local m = U.ModelFor(d, "WARRIOR")
        local weights = U.WeightsFor({}, "WARRIOR", m)
        -- (33 + 340 / 14) x 1.05 against (0.8 x 40 + 0.4 x 35) x 1.05 = 48.3.
        local great = bestIn(U.Build(gear({ [2021] = "500:0:0" }), d, weights, nil, { model = m }), "MAINHAND")
        assert.near(11.85, great.dps, 1e-9)
        -- Its strength is 60 / 14 x 1.05 = 4.5 in the one hand, not 30 x per.STR = 5.4 over two.
        assert.near(0.18, m.per.STR, 1e-9)
        assert.near(4.5, great.dps - gain("WARRIOR", REVIEW, { MAINHAND = { dps = 20 }, OFFHAND = { dps = 15 } },
          { MAINHAND = { dps = 33 } }), 1e-9)
        assert.near(7 * great.dps, great.gain, 1e-9)
        -- A weaker one with the same strength costs DPS, and neither tab nor tooltip offers it.
        assert.is_nil(bestIn(U.Build(gear({ [2025] = "500:0:0" }), d, weights, nil, { model = m }), "MAINHAND"))
        assert.is_nil(U.TooltipVerdict("item:2025", d, weights, { model = m }))
        local mm = U.DpsModel("WARRIOR", { ap = 340, rap = 140, crit = 0.05, apPer = { STR = 2, AGI = 0 },
          rapPer = { AGI = 2 }, critPer = { AGI = 0.0005 } }, { MAINHAND = { dps = 21 } })
        assert.near(-0.75, mm.base * 1.05 - 48.3, 1e-9)
      end)

      -- Its mirror: a one-hander with strength in an empty off hand, or for a shield, reaches the
      -- main hand's swing too (the review's 21.15 against the base's own figure).
      it("counts a one-hander's strength in both hands once it fills the off hand", function()
        local d = pair()
        items[2026], items[2032] = SWORD, { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
        worn[17] = nil
        statsOf["item:2026"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 18, ITEM_MOD_STRENGTH_SHORT = 8 }
        statsOf["item:2032"] = { RESISTANCE0_NAME = 500, ITEM_MOD_STAMINA_SHORT = 5 }
        for _, shield in ipairs({ false, true }) do
          worn[17] = shield and "item:2032" or nil
          local m = U.ModelFor(d, "WARRIOR")
          local r = U.Build(gear({ [2026] = "300:0:0" }), d, U.WeightsFor({}, "WARRIOR", m), nil, { model = m })
          -- (0.8 x (20 + 296 / 14) + 0.4 x (18 + 296 / 14)) x 1.05 = 51 against (20 + 20) x 1.05 = 42.
          assert.near(9, bestIn(r, "OFFHAND").dps, 1e-9, shield and "for a shield" or "empty")
          -- The strength: 16 / 14 x 1.2 x 1.05 = 1.44, in both hands; the model's per.STR, 1.2, in one.
          assert.near(1.44, bestIn(r, "OFFHAND").dps - gain("WARRIOR", REVIEW, { MAINHAND = { dps = 20 } },
            { MAINHAND = { dps = 20 }, OFFHAND = { dps = 18 } }), 1e-9)
        end
        -- A shield in the empty off hand swings nothing and misses nothing: its stats alone, no figure.
        -- By the weights GoldCap sets from the model it adds no DPS and is not offered (owner, 06.12);
        -- by the player's own table of the same weights, it is, for those stats.
        worn[17], statsOf["item:2022"] = nil, DPS(25)
        local m = U.ModelFor(d, "WARRIOR")
        local weights = U.WeightsFor({}, "WARRIOR", m)
        assert.is_nil(bestIn(U.Build(gear({ [2032] = "300:0:0" }), d, weights, nil, { model = m }), "OFFHAND"))
        local own = {}
        for k, v in pairs(weights) do own[k] = v end
        local shield = bestIn(U.Build(gear({ [2032] = "300:0:0" }), d, own, nil, { model = m }), "OFFHAND")
        assert.is_nil(shield.dps)
        assert.near(500 * weights.ARMOR + 5 * weights.STA, shield.gain, 1e-9)
      end)

      -- Classic's dual-wield miss (DUAL_WIELD_WHITE): the review's bare 34 two-hander over a bare 20
      -- and 15 read -3.5, the pair counted at full white damage.
      it("counts the white hits a pair misses, and offers the two-hander that swings without", function()
        local d = pair()
        items[2021] = GREAT
        statsOf["item:2021"] = DPS(34)
        local m = U.ModelFor(d, "WARRIOR")
        assert.near(0.8 * (20 + 20) + 0.4 * (15 + 20), m.base, 1e-9)      -- 46
        assert.near(20 + 20, U.DpsModel("WARRIOR", REVIEW, { MAINHAND = { dps = 20 } }).base, 1e-9)
        local main = bestIn(U.Build(gear({ [2021] = "500:0:0" }), d, U.WeightsFor({}, "WARRIOR", m), nil, { model = m }),
          "MAINHAND")
        assert.equal(2021, main.itemID)
        assert.near(8.4, main.dps, 1e-9)                                -- (54 - 46) x 1.05
        -- A rogue's Sinister Strike misses as before: a 2.0 weapon alone still counts 1, with an off
        -- hand its white part, 1 / (1 + 2 / 4.5), at 0.8.
        local CH0 = { ap = 140, rap = 0, crit = 0, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 }, critPer = { AGI = 0 } }
        assert.near(20, U.DpsModel("ROGUE", CH0, { MAINHAND = { dps = 10, speed = 2 } }).base, 1e-9)
        assert.near((1 - 0.2 / (1 + 2 / 4.5)) * 20 + 0.4 * 20,
          U.DpsModel("ROGUE", CH0, { MAINHAND = { dps = 10, speed = 2 }, OFFHAND = { dps = 10 } }).base, 1e-9)
      end)

      it("weighs a warrior's two-hander against both hands of a pair, with the pair's misses", function()
        items[2022], items[2023] = SWORD, SWORD
        items[2021], items[2024] = GREAT, GREAT
        worn[16], worn[17] = "item:2022", "item:2023"
        statsOf["item:2022"], statsOf["item:2023"] = DPS(25), DPS(20)
        statsOf["item:2021"], statsOf["item:2024"] = DPS(30), DPS(60)
        local d = drv({ char = function() return WARRIOR_CHAR end })
        local m = U.ModelFor(d, "WARRIOR")
        local pairW = { MAINHAND = { dps = 25 }, OFFHAND = { dps = 20 } }
        local lose, win = gain("WARRIOR", WARRIOR_CHAR, pairW, { MAINHAND = { dps = 30 } }),
          gain("WARRIOR", WARRIOR_CHAR, pairW, { MAINHAND = { dps = 60 } })
        assert.near(-3.9, lose, 1e-9)
        assert.near(27.6, win, 1e-9)
        local r = U.Build(gear({ [2021] = "500:0:0", [2024] = "900:0:0" }), d, U.WeightsFor({}, "WARRIOR", m), nil,
          { model = m })
        local main = nil
        for _, sl in ipairs(r.slots) do if sl.group == "MAINHAND" then main = sl end end
        assert.equal(2024, main.best.itemID)
        assert.near(win, main.best.dps, 1e-9)
        for _, c in ipairs(main.alts) do assert.are_not.equal(2021, c.itemID) end
      end)

      -- The 5% a weapon must beat the worn one by is of what the worn one adds to the character's
      -- DPS now, the pair's misses counted as in the gain: 5% of its score asked a dual-wielder's
      -- main hand for 6.25%.
      it("asks a dual-wielder's weapon for 5% over what the worn one adds, its misses counted", function()
        local d = pair()
        items[2081], items[2082] = SWORD, SWORD
        statsOf["item:2081"], statsOf["item:2082"] = DPS(20 * 1.055), DPS(20 * 1.045)
        local m = U.ModelFor(d, "WARRIOR")
        local weights = U.WeightsFor({}, "WARRIOR", m)
        local function main(id)
          return bestIn(U.Build(gear({ [id] = "100:0:0" }), d, weights, nil, { model = m }), "MAINHAND")
        end
        -- The worn 20 adds 0.8 x 20 x 1.05 = 16.8 DPS: the bar is 5% of 7 x 16.8, 5.88.
        local better = main(2081)
        assert.equal(2081, better.itemID)
        assert.near(1.1 * 0.8 * 1.05, better.dps, 1e-9)
        assert.near(7 * better.dps, better.gain, 1e-9)                 -- 6.47
        assert.is_nil(main(2082))                                       -- 0.9 x 0.8 x 1.05 x 7 = 5.29
        -- An empty slot asks for minGain alone, as before: a point of strength, 7 x 0.18. A Stamina cap
        -- adds no DPS, so the player's own table of the same weights shows it (GoldCap's offers none).
        items[108] = { loc = "INVTYPE_HEAD", class = 4, sub = 3 }
        statsOf["item:108"] = { ITEM_MOD_STAMINA_SHORT = 3 }
        local own = {}
        for k, v in pairs(weights) do own[k] = v end
        assert.is_nil(bestIn(U.Build(gear({ [108] = "100:0:0" }), d, weights, nil, { model = m }), "HEAD"))
        local head = bestIn(U.Build(gear({ [108] = "100:0:0" }), d, own, nil, { model = m }), "HEAD")
        assert.near(1.5, head.gain, 1e-9)
        statsOf["item:108"] = { ITEM_MOD_STAMINA_SHORT = 2 }
        assert.is_nil(bestIn(U.Build(gear({ [108] = "100:0:0" }), d, own, nil, { model = m }), "HEAD"))
      end)

      -- Review, 14.11: with nothing in the main hand the set put the only sword in the off hand.
      it("offers no off-hand weapon while nothing is in the main hand, nor puts one in the set", function()
        local DIRK = { loc = "INVTYPE_WEAPONOFFHAND", class = 2, sub = 15 }
        items[2071], items[2072], items[2073] = SWORD, SWORD, DIRK
        statsOf["item:2071"], statsOf["item:2072"], statsOf["item:2073"] = DPS(18), DPS(17), DPS(16)
        local d = drv({ char = function() return REVIEW end, money = function() return 1e6 end })
        local m = U.ModelFor(d, "WARRIOR")
        local weights = U.WeightsFor({}, "WARRIOR", m)
        local lots = gear({ [2071] = "100:0:0", [2072] = "100:0:0", [2073] = "100:0:0" })
        local r = U.Build(lots, d, weights, nil, { model = m })
        assert.equal(2071, bestIn(r, "MAINHAND").itemID)
        assert.is_nil(bestIn(r, "OFFHAND"))
        assert.equal(2071, r.set.picks.MAINHAND.itemID)
        assert.is_nil(r.set.picks.OFFHAND)
        assert.is_nil(U.TooltipVerdict("item:2073", d, weights, { model = m }))
        -- A main hand worn: weapons for the off hand again.
        items[2070], worn[16], statsOf["item:2070"] = SWORD, "item:2070", DPS(10)
        m = U.ModelFor(d, "WARRIOR")
        assert.is_not_nil(bestIn(U.Build(lots, d, U.WeightsFor({}, "WARRIOR", m), nil, { model = m }), "OFFHAND"))
        -- Without the character's numbers, as before the model.
        worn[16] = nil
        assert.is_not_nil(bestIn(U.Build(lots, d, U.WeightsFor({}, "WARRIOR")), "OFFHAND"))
      end)

      -- Review, 14.11: a weapon whose speed was not read yet scored at REF_SPEED, and against a worn
      -- 1.5 dagger that credited it 7.7% of what its hand hits for.
      it("weighs a weapon whose speed is not read yet at the worn main hand's, in the tab and the tooltip", function()
        local owner = { ap = 126, rap = 139, crit = 0.145565, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
          critPer = { AGI = 0.0015150 } }
        local d = dressRogue(owner, 10, 1.5, 10, 1.5)
        items[2013], items[2014] = items[MAIN], items[MAIN]
        statsOf["item:2013"], statsOf["item:2014"] = DPS(10), DPS(10.6)   -- no speed the client tells
        local m = U.ModelFor(d, "ROGUE", true)
        local weights = U.WeightsFor({}, "ROGUE", m)
        local lots = gear({ [2013] = "500:0:0", [2014] = "600:0:0" })
        local r = U.Build(lots, d, weights, nil, { model = m })
        assert.equal(2, r.speedPending)
        local main = nil
        for _, sl in ipairs(r.slots) do if sl.group == "MAINHAND" then main = sl end end
        assert.equal(2014, main.best.itemID)
        assert.near(0.5392968, main.best.dps, 1e-6)                    -- as at the worn dagger's 1.5
        for _, c in ipairs(main.alts) do assert.are_not.equal(2013, c.itemID) end   -- the same dagger: nothing
        local tip = { model = U.ModelFor(d, "ROGUE", false) }
        assert.is_nil(U.TooltipVerdict("item:2013", d, weights, tip))
        assert.equal("Upgrade: " .. U.DpsFigure(main.best.dps) .. " DPS (+0.6 DPS) over your item:2001",
          U.TooltipVerdict("item:2014", d, weights, tip)[1].text)
        -- Without the character's numbers too, and on the count-only path, which reads no speed.
        assert.is_nil(bestIn(U.Build(gear({ [2013] = "500:0:0" }), d, U.WeightsFor({}, "ROGUE")), "MAINHAND"))
        assert.is_nil(bestIn(U.Build(gear({ [2013] = "500:0:0" }), d, weights, true, { model = m }), "MAINHAND"))
      end)

      it("counts a hunter's bow in an empty ranged slot with its ranged attack power", function()
        local char = { ap = 80, rap = 150, crit = 0.06, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 2 },
          critPer = { AGI = 0.0006 } }
        items[2041] = { loc = "INVTYPE_RANGED", class = 2, sub = 2 }
        statsOf["item:2041"] = DPS(12)
        local d = drv({ classFile = function() return "HUNTER" end, char = function() return char end })
        local m = U.ModelFor(d, "HUNTER")
        local want = gain("HUNTER", char, {}, { RANGED = { dps = 12 } })
        assert.near(24.08, want, 0.005)                                -- the bow's own DPS alone was 12.72
        local r = U.Build(gear({ [2041] = "300:0:0" }), d, U.WeightsFor({}, "HUNTER", m), nil, { model = m })
        assert.near(want, bestIn(r, "RANGED").dps, 1e-9)
      end)
    end)

    -- Review, 14.11: with no bow a hunter's agility moves only its melee tenth and its crit, and the
    -- figure says so (+10 agility read +1.62 while the base moved 0.09). The panel's weights still
    -- count the hand it fights with, for between bows.
    it("says a small figure for a hunter's agility with nothing in the ranged slot", function()
      local char = { ap = 150, rap = 300, crit = 0.07, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 2 },
        critPer = { AGI = 0.0005 } }
      items[2042], items[106] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 6 }, { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
      items[3010] = { loc = "INVTYPE_CHEST", class = 4, sub = 2 }
      worn[16], statsOf["item:2042"] = "item:2042", DPS(20)
      statsOf["item:106"] = { ITEM_MOD_AGILITY_SHORT = 5 }
      statsOf["item:3010"] = { ITEM_MOD_AGILITY_SHORT = 10, ITEM_MOD_STAMINA_SHORT = 6 }
      local d = drv({ classFile = function() return "HUNTER" end, char = function() return char end })
      local m = U.ModelFor(d, "HUNTER")
      assert.near(0.1 * (20 + 150 / 14), m.base, 1e-9)                -- a melee tenth: no bow, nothing shot
      assert.near((0.1 + 2 * 1) / 14 * 1.07 + 0.0005 * m.base, m.per.AGI, 1e-9)
      local weights = U.WeightsFor({}, "HUNTER", m)
      assert.is_true(weights.AGI > 0.9)                                -- 5.6 x 0.162: its top stat on the panel
      local r = U.Build(gear({ [106] = "100:0:0", [3010] = "100:0:0" }), d, weights, nil, { model = m })
      local chest = bestIn(r, "CHEST")
      -- 0.1 x (20 + 160 / 14) x 1.075 - 0.1 x (20 + 150 / 14) x 1.07.
      assert.near(0.0921429, chest.dps, 1e-6)
      assert.near(5.6 * chest.dps + 0.4 * 6, chest.gain, 1e-9)        -- offered for its stamina
      assert.is_nil(bestIn(r, "HEAD"))                                 -- 5 agility: 0.05 DPS, under a point of it
      -- A rogue's ranged hand still counts only with something in it.
      local rogueM = U.DpsModel("ROGUE", CHAR, { MAINHAND = { dps = 8 } })
      assert.near(1 / 14 * 1.05, rogueM.per.AP, 1e-9)
    end)

    -- 14.11: a rogue's or warrior's bow, gun, crossbow or thrown weapon only pulls (GearQuest Forever
    -- weighs its damage at 0 too): its DPS counts for nothing, and the piece for its stats alone.
    it("offers a rogue or a warrior a ranged weapon for its stats only, never for its DPS", function()
      local d = dressRogue(CHAR, 8, 1.8, 6, 1.7)
      local BOW, KNIFE = { loc = "INVTYPE_RANGED", class = 2, sub = 2 }, { loc = "INVTYPE_THROWN", class = 2, sub = 16 }
      items[2051], items[2052], items[2053] = BOW, KNIFE, BOW
      statsOf["item:2051"], statsOf["item:2052"] = DPS(20), DPS(15)               -- damage and nothing else
      statsOf["item:2053"] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 20, ITEM_MOD_AGILITY_SHORT = 3 }
      local m = U.ModelFor(d, "ROGUE", true)
      local weights = U.WeightsFor({}, "ROGUE", m)
      assert.equal(0, U.DpsFactor("ROGUE", "RANGED"))
      assert.is_nil(bestIn(U.Build(gear({ [2051] = "100:0:0", [2052] = "100:0:0" }), d, weights, nil, { model = m }),
        "RANGED"))
      -- With agility, offered for the agility, and its figure is the agility's alone.
      local bow = bestIn(U.Build(gear({ [2053] = "100:0:0" }), d, weights, nil, { model = m }), "RANGED")
      assert.equal(2053, bow.itemID)
      assert.near(0.3040747, bow.dps, 1e-6)
      assert.near(7 * bow.dps, bow.gain, 1e-9)
      -- A warrior's the same, with or without the character's numbers.
      worn[16], worn[17], worn[18] = nil, nil, nil
      local warrior = drv({ char = function()
        return { ap = 200, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 },
          critPer = { AGI = 0.0004 } }
      end })
      local wm = U.ModelFor(warrior, "WARRIOR")
      assert.near(0.075, wm.per.AP, 1e-9)                              -- main hand only
      assert.is_nil(bestIn(U.Build(gear({ [2051] = "100:0:0", [2052] = "100:0:0" }), warrior,
        U.WeightsFor({}, "WARRIOR", wm), nil, { model = wm }), "RANGED"))
      assert.is_nil(bestIn(U.Build(gear({ [2051] = "100:0:0", [2052] = "100:0:0" }), warrior, U.WeightsFor({}, "WARRIOR")),
        "RANGED"))
    end)

    it("has no model for a mage, a priest, a warlock or a druid, whose choices read as before", function()
      local char = function() return CHAR end
      for _, class in ipairs({ "MAGE", "PRIEST", "WARLOCK", "DRUID" }) do
        assert.is_nil(U.DpsModel(class, CHAR), class)
        assert.is_nil(U.ModelFor(drv({ classFile = function() return class end, char = char }), class), class)
      end
      assert.is_nil(U.DpsModel("ROGUE", nil))
      assert.is_nil(U.DpsModel("ROGUE", { ap = 100, rap = 50, crit = 0.05, apPer = { STR = 1 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0005 } }))                                -- a number missing
      items[107] = { loc = "INVTYPE_HEAD", class = 4, sub = 1 }
      statsOf["item:107"] = { ITEM_MOD_INTELLECT_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 2 }
      local d = drv({ classFile = function() return "MAGE" end, char = char })
      local weights, derived = U.WeightsFor({}, "MAGE", U.ModelFor(d, "MAGE"))
      assert.is_nil(derived)
      assert.same(U.DEFAULT_WEIGHTS.MAGE, weights)
      local head = bestIn(U.Build(gear({ [107] = "100:0:0" }), d, weights), "HEAD")
      assert.is_nil(head.dps)
      assert.same({ ITEM_MOD_INTELLECT_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 2 }, head.diffs)
    end)

    it("ranks by the player's own weights when there are some, and still says the true DPS", function()
      local d = dressRogue(CHAR, 8, 1.8, 6, 1.7)
      local m = U.ModelFor(d, "ROGUE", true)
      local own = { AGI = 1, ARMOR = 1 }                              -- no attack power
      local weights, derived = U.WeightsFor({ weights = { ROGUE = own }, weightsV = 4 }, "ROGUE", m)
      assert.equal(own, weights)
      assert.is_nil(derived)
      local chest = bestIn(U.Build(gear(LOTS), d, weights, nil, { model = m }), "CHEST")
      assert.equal(4, chest.gain)                                     -- 81 armour over 4 agility and 73
      assert.near(0.8856440, chest.dps, 1e-6)                         -- the 14 attack power counted all the same
      assert.is_nil(chest.diffs.ITEM_MOD_ATTACK_POWER_SHORT)
    end)

    -- Review, 14.11: a saved table ranks as it did before the character's numbers were read, by its
    -- weighted sum alone: a warrior's tank table had a bare 12 DPS sword over a 900 armour shield,
    -- on the attack power its swing would carry. And a two-hander its DPS weight prefers is offered.
    it("ranks by a saved table as before the model, the figure still the character's", function()
      local REVIEW = { ap = 280, rap = 140, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 2 },
        critPer = { AGI = 0.0005 } }
      items[2022], items[2061] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
      items[2062], items[2063] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_SHIELD", class = 4, sub = 6 }
      worn[16], worn[17] = "item:2022", "item:2061"
      statsOf["item:2022"], statsOf["item:2062"] = DPS(20), DPS(12)
      statsOf["item:2061"] = { RESISTANCE0_NAME = 600, ITEM_MOD_STAMINA_SHORT = 5 }
      statsOf["item:2063"] = { RESISTANCE0_NAME = 900, ITEM_MOD_STAMINA_SHORT = 12 }
      local d = drv({ char = function() return REVIEW end })
      local m = U.ModelFor(d, "WARRIOR")
      local tank = { STR = 1, AGI = 0.5, STA = 1.5, AP = 0.5, DPS = 7, ARMOR = 0.05 }
      assert.equal(tank, U.WeightsFor({ weights = { WARRIOR = tank }, weightsV = 4 }, "WARRIOR", m))
      local lots = gear({ [2062] = "100:0:0", [2063] = "100:0:0" })
      local with, without = U.Build(lots, d, tank, nil, { model = m }), U.Build(lots, drv(), tank)
      local off = nil
      for _, sl in ipairs(with.slots) do if sl.group == "OFFHAND" then off = sl end end
      assert.equal(2063, off.best.itemID)
      assert.near(25.5, off.best.gain, 1e-9)                          -- 45 + 18 over 30 + 7.5
      assert.equal(2062, off.alts[1].itemID)
      assert.near(4.5, off.alts[1].gain, 1e-9)                        -- 7 x 0.5 x 12 over the shield's 37.5
      assert.near(5.04, off.alts[1].dps, 1e-9)                         -- its swing, with the pair's misses
      assert.equal(2063, bestIn(without, "OFFHAND").itemID)
      assert.near(off.best.gain, bestIn(without, "OFFHAND").gain, 1e-9)
      -- A two-hander the table's DPS weight prefers, over the pair's 25 and half of 20.
      items[2024], items[2023] = { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }, items[2022]
      worn[16], worn[17] = "item:2022", "item:2023"
      statsOf["item:2022"], statsOf["item:2023"], statsOf["item:2024"] = DPS(25), DPS(20), DPS(40)
      local wd = drv({ char = function()
        return { ap = 400, rap = 20, crit = 0.05, apPer = { STR = 2, AGI = 0 }, rapPer = { AGI = 1 }, critPer = { AGI = 0.0004 } }
      end })
      local own = { STR = 1, DPS = 7 }
      local great = bestIn(U.Build(gear({ [2024] = "500:0:0" }), wd, own, nil, { model = U.ModelFor(wd, "WARRIOR") }),
        "MAINHAND")
      assert.equal(2024, great.itemID)
      assert.near(35, great.gain, 1e-9)                                -- 7 x (40 - 25 - 10)
      assert.near(6.6, great.dps, 1e-9)
    end)

    it("reads exactly as before when the character's numbers do not answer", function()
      local function build(char)
        items, statsOf, worn, speedOf = {}, {}, {}, {}
        local d = dressRogue(char, 8, 1.8, 6, 1.7)
        local m = U.ModelFor(d, "ROGUE", true)
        return m, U.Build(gear(LOTS), d, U.WeightsFor({}, "ROGUE", m), nil, { style = "sinister", model = m })
      end
      local m, r = build(nil)
      assert.is_nil(m)
      for _, s in ipairs(r.slots) do assert.is_nil(s.best.dps, s.group) end
      local d = dressRogue(CHAR, 8, 1.8, 6, 1.7)
      d.char = nil
      -- Round 7's build: the class's default weights (a copy, summed in the same order), no model.
      assert.same(U.Build(gear(LOTS), d, U.WeightsFor({}, "ROGUE"), nil, { style = "sinister" }), r)
      d.char = function() error("no client") end
      assert.is_nil(U.ModelFor(d, "ROGUE"))
    end)
  end)

  it("reads a red tooltip line as unusable, and cannot tell without colours or a client", function()
    local function api(lines) return { GetHyperlink = function() return { lines = lines } end } end
    local white, red = { r = 1, g = 1, b = 1 }, { r = 1, g = 0.125, b = 0.125 }
    assert.is_false(U.TooltipUsable("item:1", api({ { leftText = "Chest", leftColor = white, rightText = "Plate", rightColor = red } })))
    assert.is_true(U.TooltipUsable("item:1", api({ { leftText = "Chest", leftColor = white } })))
    assert.is_nil(U.TooltipUsable("item:1", api({ { leftText = "Chest" } })))
    assert.is_nil(U.TooltipUsable("item:1", api({})))
    assert.is_nil(U.TooltipUsable("item:1", {}))
    assert.is_nil(U.TooltipUsable("item:1", { GetHyperlink = function() error("not loaded") end }))
  end)

  -- The HERO probe's tooltips (13.11, a level 17 rogue), line by line as the client drew them: the
  -- worn Hook Dagger of the Falcon (P4) and Feet of the Lynx, which requires level 19 (P5).
  local WHITE, GREEN, BLUE, GOLD = { r = 1, g = 1, b = 1 }, { r = 0.12, g = 1, b = 0 }, { r = 0, g = 0.44, b = 0.87 },
    { r = 1, g = 0.82, b = 0 }
  local LEVEL_RED = { r = 1, g = 0.13, b = 0.13 }
  local function hookDagger()
    return {
      { leftText = "Hook Dagger of the Falcon", leftColor = GREEN, type = 22 },
      { leftText = "Binds when equipped", leftColor = WHITE, type = 20 },
      { leftText = "One-Hand", leftColor = WHITE, rightText = "Dagger", rightColor = WHITE, type = 21 },
      { leftText = "10 - 20 Damage", leftColor = WHITE, rightText = "Speed 1.50", rightColor = WHITE, type = 0 },
      { leftText = "(10.0 damage per second)", leftColor = WHITE, type = 0 },
      { leftText = "+2 Agility", leftColor = WHITE, type = 0 },
      { leftText = "+2 Intellect", leftColor = WHITE, type = 0 },
      { leftText = "Requires Level 15", leftColor = WHITE, type = 43 },
      { leftText = "", leftColor = GOLD, type = 11 },
    }
  end
  local function feetOfTheLynx()
    return {
      { leftText = "Feet of the Lynx", leftColor = BLUE, type = 22 },
      { leftText = "Binds when equipped", leftColor = WHITE, type = 20 },
      { leftText = "Feet", leftColor = WHITE, rightText = "Leather", rightColor = WHITE, type = 21 },
      { leftText = "63 Armor", leftColor = WHITE, type = 0 },
      { leftText = "+3 Strength", leftColor = WHITE, type = 0 },
      { leftText = "+8 Agility", leftColor = WHITE, type = 0 },
      { leftText = "Requires Level 19", leftColor = LEVEL_RED, type = 43 },
      { leftText = "", leftColor = GOLD, type = 11 },
    }
  end
  local function tip(lines) return { GetHyperlink = function() return { lines = lines } end } end
  local function withGlobals(values, fn)
    local was = {}
    for k, v in pairs(values) do was[k] = _G[k]; _G[k] = v end
    local ok, err = pcall(fn)
    for k in pairs(values) do _G[k] = was[k] end
    if not ok then error(err, 0) end
  end

  it("reads weapon speed from the tooltip", function()
    withGlobals({ SPEED = "Speed", RETRIEVING_ITEM_INFO = "Retrieving item information" }, function()
      assert.equal(1.5, U.TooltipSpeed("item:3184", tip(hookDagger())))
      -- Jagged Knives (P4): the thrown weapon's damage line.
      assert.equal(1.8, U.TooltipSpeed("item:285282", tip({
        { leftText = "10 - 19 Damage", leftColor = WHITE, rightText = "Speed 1.80", rightColor = WHITE, type = 0 } })))
      -- A language that writes the decimal with a comma reads the same.
      local comma = hookDagger()
      comma[4].rightText = "Speed 1,50"
      assert.equal(1.5, U.TooltipSpeed("item:3184", tip(comma)))
      assert.is_nil(U.TooltipSpeed("item:1121", tip(feetOfTheLynx())))   -- no speed line
      -- ...from a tooltip that had loaded: the driver keeps the reference speed instead of reading
      -- the same tooltip again on every build.
      assert.is_true(select(2, U.TooltipSpeed("item:1121", tip(feetOfTheLynx()))))
      assert.is_false(select(2, U.TooltipSpeed("item:3184", tip({
        { leftText = "Retrieving item information", leftColor = LEVEL_RED } }))))
      assert.is_nil(U.TooltipSpeed("item:3184", {}))                       -- no client call
      assert.is_nil(U.TooltipSpeed("item:3184", { GetHyperlink = function() error("not loaded") end }))
    end)
    withGlobals({ SPEED = false }, function()
      assert.is_nil(U.TooltipSpeed("item:3184", tip(hookDagger())))        -- no word to look for
    end)
  end)

  it("offers a level-ahead piece whose only red line is its level", function()
    withGlobals({ ITEM_MIN_LEVEL = "Requires Level %d" }, function()
      assert.is_true(U.TooltipUsable("item:1121", tip(feetOfTheLynx())))
      -- Any other red line still says no: leather this class cannot wear, here.
      local leather = feetOfTheLynx()
      leather[3].rightColor = LEVEL_RED
      assert.is_false(U.TooltipUsable("item:1121", tip(leather)))
      -- A red line that only starts like the level line is not it.
      local other = feetOfTheLynx()
      other[7].leftText = "Requires Level 19 Engineering"
      assert.is_false(U.TooltipUsable("item:1121", tip(other)))
    end)
    -- Without the client's string the level line cannot be known, and red is a no, as before.
    withGlobals({ ITEM_MIN_LEVEL = false }, function()
      assert.is_false(U.TooltipUsable("item:1121", tip(feetOfTheLynx())))
    end)
  end)

  -- Blizzard draws RETRIEVING_ITEM_INFO in RED_FONT_COLOR: a tooltip still loading is not a "no".
  it("cannot tell from a tooltip that is still loading", function()
    withGlobals({ RETRIEVING_ITEM_INFO = "Retrieving item information" }, function()
      assert.is_nil(U.TooltipUsable("item:1121", tip({
        { leftText = "Retrieving item information", leftColor = { r = 1, g = 0.125, b = 0.125 } } })))
      assert.is_false(U.TooltipUsable("item:1121", tip({                  -- loaded, and red: a no
        { leftText = "Feet", leftColor = WHITE, rightText = "Plate", rightColor = { r = 1, g = 0.125, b = 0.125 } } })))
    end)
  end)

  it("knows Classic's armour and weapon rules, and says nothing for a class it does not know", function()
    assert.is_false(U.ClassAllows("WARRIOR", 4, 4, 39))
    assert.is_true(U.ClassAllows("WARRIOR", 4, 4, 40))
    assert.is_true(U.ClassAllows("HUNTER", 4, 3, 40))
    assert.is_false(U.ClassAllows("ROGUE", 4, 3, 60))
    assert.is_true(U.ClassAllows("MAGE", 2, 19, 5))          -- wand
    assert.is_false(U.ClassAllows("PRIEST", 2, 7, 5))        -- one-handed sword
    assert.is_false(U.ClassAllows("WARRIOR", 15, 0, 20))     -- neither armour nor weapon
    assert.is_nil(U.ClassAllows("TINKER", 4, 2, 20))
    -- WoW: Forever's rogue takes a one-hand axe, never a two-hand one.
    assert.is_true(U.ClassAllows("ROGUE", 2, 0, 10))
    assert.is_false(U.ClassAllows("ROGUE", 2, 1, 60))
  end)

  -- Discord, 30.11: HERO weighs by Forever Leveling BiS when it is there (opts.flb). The driver's
  -- score is its ScoreItem: scores[s] a number, or { main, off } for a weapon scored in either
  -- hand; LOADING while it loads. asked: each call, its item and whether it asked for the off hand.
  describe("by Forever Leveling BiS's scores", function()
    local scores, asked
    local LOADING = {}
    local function flbDrv(over)
      local d = drv(over)
      d.score = function(s, offHand)
        asked[#asked + 1] = { s, offHand }
        local v = scores[s]
        if v == LOADING then return nil, true end
        if type(v) == "table" then v = offHand and v.off or v.main end
        return v
      end
      return d
    end
    local FLB = { flb = true }
    before_each(function() scores, asked = {}, {} end)
    local function offAsked(s)
      for _, a in ipairs(asked) do if a[1] == s then return a[2] end end
      return nil
    end

    it("picks by its scores, never by the weights, and lists the stats as before", function()
      for _, id in ipairs({ 101, 102 }) do items[id] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } end
      worn[1] = "item:900"
      statsOf = { ["item:900"] = STR(5), ["item:101"] = STR(9), ["item:102"] = STR(6) }
      -- GoldCap's weights would take 101; Forever Leveling BiS scores 102 higher (its crit, say).
      scores = { ["item:900"] = 20, ["item:101"] = 20.5, ["item:102"] = 30 }
      local g = gear({ [101] = "100:0:0", [102] = "200:0:0" })
      local r = U.Build(g, flbDrv(), W, false, FLB)
      local best = bestIn(r, "HEAD")
      assert.equal(102, best.itemID)
      assert.equal(10, best.gain)
      assert.same({ ITEM_MOD_STRENGTH_SHORT = 1 }, best.diffs)
      assert.is_nil(best.dps)
      assert.is_nil(r.flbFailed)
      -- 20.5 over 20 is short of 5% of the worn score: no choice at all.
      assert.same({}, r.slots[1].alts)
      -- Other weights change nothing the scores decide.
      local again = U.Build(g, flbDrv(), { STA = 50, STR = 0.1 }, false, FLB)
      assert.equal(102, bestIn(again, "HEAD").itemID)
      assert.equal(10, bestIn(again, "HEAD").gain)
    end)

    it("weighs a two-hander against both hands, each weapon scored for its hand", function()
      local ONE, TWO = { loc = "INVTYPE_WEAPON", class = 2, sub = 7 }, { loc = "INVTYPE_2HWEAPON", class = 2, sub = 8 }
      items[501], items[502], items[503], items[504] = ONE, ONE, TWO, ONE
      worn[16], worn[17] = "item:501", "item:502"
      statsOf = { ["item:501"] = STR(1), ["item:502"] = STR(1), ["item:503"] = STR(3), ["item:504"] = STR(2) }
      scores = { ["item:501"] = { main = 10, off = 99 }, ["item:502"] = { main = 99, off = 6 }, ["item:503"] = 20,
        ["item:504"] = { main = 12, off = 7 } }
      local g = gear({ [503] = "500:0:0", [504] = "300:0:0" })
      local r = U.Build(g, flbDrv(), W, false, FLB)
      assert.is_false(offAsked("item:501"))
      assert.is_true(offAsked("item:502"))
      assert.equal(503, bestIn(r, "MAINHAND").itemID)
      assert.equal(4, bestIn(r, "MAINHAND").gain)                    -- 20 over 10 and 6
      assert.equal(504, bestIn(r, "OFFHAND").itemID)
      assert.equal(1, bestIn(r, "OFFHAND").gain)                     -- 7 over 6, as an off hand
      -- A two-hander short of the pair loses to the one-hander for the main hand.
      scores["item:503"] = 15
      r = U.Build(g, flbDrv(), W, false, FLB)
      assert.equal(504, bestIn(r, "MAINHAND").itemID)
      assert.equal(2, bestIn(r, "MAINHAND").gain)
    end)

    it("waits for a piece it still loads, a candidate or the one worn, as for stats not loaded", function()
      for _, id in ipairs({ 101, 102 }) do items[id] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } end
      items[201] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
      worn[1], worn[10] = "item:900", "item:901"
      statsOf = { ["item:900"] = STR(1), ["item:901"] = STR(1), ["item:101"] = STR(2), ["item:102"] = STR(3),
        ["item:201"] = STR(2) }
      scores = { ["item:900"] = 10, ["item:901"] = LOADING, ["item:101"] = 20, ["item:102"] = LOADING,
        ["item:201"] = 20 }
      local r = U.Build(gear({ [101] = "1:0:0", [102] = "1:0:0", [201] = "1:0:0" }), flbDrv(), W, false, FLB)
      assert.equal(101, bestIn(r, "HEAD").itemID)
      assert.is_nil(bestIn(r, "HANDS"))
      assert.same({ HANDS = true }, r.waiting)
      assert.is_true(r.loadingIds[102])
      assert.is_true(r.loadingIds[901])
      assert.equal(2, r.loading)
      table.sort(requested)
      assert.same({ 102, 901 }, requested)
      assert.is_nil(r.flbFailed)
      -- Loaded: it is weighed like any other.
      scores["item:102"], scores["item:901"] = 30, 10
      r = U.Build(gear({ [101] = "1:0:0", [102] = "1:0:0", [201] = "1:0:0" }), flbDrv(), W, false, FLB)
      assert.equal(102, bestIn(r, "HEAD").itemID)
      assert.equal(201, bestIn(r, "HANDS").itemID)
      assert.equal(0, r.loading)
    end)

    it("says it failed on an answer that is not a score", function()
      items[101] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
      statsOf = { ["item:101"] = STR(2) }
      for _, bad in ipairs({ "12", 0 / 0, math.huge }) do
        scores = { ["item:101"] = bad }
        assert.is_true(U.Build(gear({ [101] = "1:0:0" }), flbDrv(), W, false, FLB).flbFailed)
      end
      scores = {}
      assert.is_true(U.Build(gear({ [101] = "1:0:0" }), flbDrv(), W, false, FLB).flbFailed)
      -- Without opts.flb, or a driver with no score, the weights weigh as before.
      assert.equal(101, bestIn(U.Build(gear({ [101] = "1:0:0" }), drv(), W, false, FLB), "HEAD").itemID)
      assert.equal(101, bestIn(U.Build(gear({ [101] = "1:0:0" }), flbDrv(), W), "HEAD").itemID)
    end)

    -- Its API answers nil "for an item that isn't gear": a normal answer, not a failure. One such piece
    -- used to send the whole tab back to GoldCap's weights while the menu still named Forever Leveling
    -- BiS (owner's rogue, 2026-12-01).
    it("passes over a piece it does not score, and gives up only when it can score nothing at all", function()
      for _, id in ipairs({ 101, 102 }) do items[id] = { loc = "INVTYPE_HEAD", class = 4, sub = 2 } end
      items[201] = { loc = "INVTYPE_HAND", class = 4, sub = 2 }
      worn[1], worn[10] = "item:900", "item:901"
      statsOf = { ["item:900"] = STR(1), ["item:901"] = STR(1), ["item:101"] = STR(9), ["item:102"] = STR(2),
        ["item:201"] = STR(1) }
      -- 101 and the worn gloves get no score; the rest do.
      scores = { ["item:900"] = 10, ["item:102"] = 20, ["item:201"] = 5 }
      local g = gear({ [101] = "1:0:0", [102] = "1:0:0", [201] = "1:0:0" })
      local r = U.Build(g, flbDrv(), W, false, FLB)
      assert.is_nil(r.flbFailed)
      assert.equal(102, bestIn(r, "HEAD").itemID)
      assert.equal(10, bestIn(r, "HEAD").gain)
      -- Gloves it does not score are worth nothing to it: any it scores replace them.
      assert.equal(201, bestIn(r, "HANDS").itemID)
      assert.equal(5, bestIn(r, "HANDS").gain)
      -- Its call failing for one piece passes over that piece alone: builds by its scores and by
      -- GoldCap's took turns while items loaded, the list jumping (owner's rogue, 2026-12-01).
      scores["item:102"] = nil
      r = U.Build(g, flbDrv(), W, false, FLB)
      assert.is_nil(r.flbFailed)
      assert.is_nil(bestIn(r, "HEAD"))
      assert.equal(201, bestIn(r, "HANDS").itemID)
      -- Nothing worn, every answer still loading but one, that one no score: it waits, and gives up
      -- on nothing.
      worn[1], worn[10] = nil, nil
      scores, asked = { ["item:101"] = LOADING, ["item:201"] = LOADING }, {}
      r = U.Build(g, flbDrv(), W, false, FLB)
      assert.is_nil(offAsked("item:900"))                            -- nothing worn asked
      assert.is_false(offAsked("item:102"))                          -- the one with no score was
      assert.is_nil(r.flbFailed)
      assert.is_true(r.loading > 0)
      -- Not one score and nothing loading: no spec to score for, say. Gives up.
      scores = {}
      assert.is_true(U.Build(g, flbDrv(), W, false, FLB).flbFailed)
    end)

    it("decides the tooltip's upgrade line, and gives its score when no stat listed changes", function()
      local HEAD = { loc = "INVTYPE_HEAD", class = 4, sub = 2 }
      items[101], items[900] = HEAD, HEAD
      local old, new = "|Hitem:900|h[Old Cap]|h", "|Hitem:101|h[Iron Cap]|h"
      worn[1] = old
      statsOf[old], statsOf[new] = STR(5), STR(5)
      local was = _G.ITEM_MOD_STRENGTH_SHORT
      _G.ITEM_MOD_STRENGTH_SHORT = "Strength"
      finally(function() _G.ITEM_MOD_STRENGTH_SHORT = was end)
      scores = { [old] = 20, [new] = 32.5 }
      local d = flbDrv()
      d.usable = function() error("a tooltip read inside a tooltip") end
      assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +12.5 Forever Leveling BiS score over your Old Cap" } },
        U.TooltipVerdict(new, d, W, FLB))
      statsOf[new] = STR(7)
      assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +2 Strength over your Old Cap" } },
        U.TooltipVerdict(new, d, W, FLB))
      -- Its score says no: no line, whatever the weights would say.
      scores[new] = 20.5
      assert.is_nil(U.TooltipVerdict(new, d, W, FLB))
      -- No score for it, the worn cap scored: to it this is no gear, so no line, and nothing failed.
      scores[new] = "x"
      local lines, failed = U.TooltipVerdict(new, d, W, FLB)
      assert.is_nil(lines)
      assert.is_nil(failed)
      -- Not one score: nothing, and the second value says so.
      scores[old] = nil
      lines, failed = U.TooltipVerdict(new, d, W, FLB)
      assert.is_nil(lines)
      assert.is_true(failed)
    end)
  end)
end)

describe("ForeverUpgrades in the client", function()
  local GC, db, printed, saved
  local INFO = { [101] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = 8 } } }
  -- The character sheet's reads (realDriver's char()): none in this suite unless a case puts them.
  local CHAR_KEYS = { "GetCritChance", "UnitAttackPower", "UnitRangedAttackPower", "UnitStat", "GetAttackPowerForStat",
    "GetRangedAttackPowerForStat", "GetCritChanceFromStat", "issecretvalue" }
  local KEYS = { "C_Item", "UnitLevel", "UnitClass", "GetInventoryItemLink", "C_TooltipInfo", "GetItemStats",
    "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_STAMINA_SHORT", "GetMoney", "SPEED", "ForeverLevelingBiS_API",
    "C_ClassTalents", "C_Traits", "UnitGUID", "UnitName", "UnitNameUnmodified" }
  for _, k in ipairs(CHAR_KEYS) do KEYS[#KEYS + 1] = k end
  -- The role models' reads (realDriver's sheet()): none unless a case puts them.
  local SHEET_KEYS = { "GetSpellBonusDamage", "GetSpellBonusHealing", "GetSpellCritChance", "GetSpellCritChanceFromStat",
    "GetSpellHitModifier", "GetRangedHitModifier", "GetHitModifier", "GetCombatRatingBonus", "UnitPowerMax",
    "GetManaRegen", "GetManaRegenFromSpirit", "MANA_PER_INTELLECT", "INTELLECT_BREAK", "UnitHealthMax",
    "UnitHPPerStamina", "UnitArmor", "C_PaperDollInfo", "GetDodgeChance", "GetParryChance", "GetBlockChance",
    "GetShieldBlock", "GetDodgeChanceFromAttribute", "UnitDefenseSkill" }
  for _, k in ipairs(SHEET_KEYS) do KEYS[#KEYS + 1] = k end

  local function init(interface)
    GC.ForeverScan.Init(db, { passport = function() return { interface = interface, region = 90, realm = "Forever" } end })
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    local function idOf(s) return tonumber(tostring(s):match("item:(%d+)")) end
    _G.C_Item = {
      GetItemInfoInstant = function(id)
        local it = INFO[id]
        if it then return id, "Armor", "Leather", it.loc, 0, it.class, it.sub end
      end,
      GetItemInfo = function(s) if INFO[idOf(s)] then return "Cap", "|Hitem:" .. idOf(s) .. "|h[Cap]|h", 2, 20, 18 end end,
      GetItemStats = function(s) return INFO[idOf(s)] and INFO[idOf(s)].stats or nil end,
      RequestLoadItemDataByID = function() end,
    }
    _G.UnitLevel = function() return 20 end
    _G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
    _G.GetInventoryItemLink = function() return nil end
    _G.C_TooltipInfo, _G.GetItemStats, _G.GetMoney = nil, nil, nil
    _G.C_ClassTalents, _G.C_Traits, _G.UnitGUID, _G.UnitName, _G.UnitNameUnmodified = nil, nil, nil, nil, nil
    for _, k in ipairs(SHEET_KEYS) do _G[k] = nil end
    for _, k in ipairs(CHAR_KEYS) do _G[k] = nil end
    _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_STAMINA_SHORT = "Strength", "Stamina"
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/Game.lua", "Core/ForeverFold.lua", "Core/ForeverGear.lua", "Core/ForeverScan.lua",
        "Core/ForeverUpgrades.lua", "Core/HeroIndex.lua", "Core/HeroEngine.lua", "Core/HeroSpec.lua",
        "Core/HeroModels.lua", "Services/HeroClient_Camelot.lua" }) do
      helper.loadModule(f, GC)
    end
    printed = {}
    GC.Print = function(m) printed[#printed + 1] = m end
    db = { foreverScan = { fold = { region = 90, realm = "Forever", at = 5000, items = {} },
      gear = { v = 1, at = 5000, items = { [101] = "250:0:0" } } } }
  end)

  after_each(function() for _, k in ipairs(KEYS) do _G[k] = saved[k] end end)

  it("counts slots after a scan, through the client's own reads", function()
    init(16001)
    GC.ForeverUpgrades.PrintCount()
    assert.same({ "Upgrades for your gear on the auction house: 1. Type /gc upgrades to see them." }, printed)
    local r = GC.ForeverUpgrades.Current()
    assert.equal("|Hitem:101|h[Cap]|h", r.slots[1].best.link)
    assert.equal("|Hitem:101|h[Cap]|h", r.slots[1].best.link)
    assert.equal(5000, r.at)
    assert.is_true(r.stale)                                   -- a v1 save: no suffix versions in it
    -- A slot whose strongest piece costs more than the gold carried still counts (HERO plan, Finding 4).
    _G.GetMoney = function() return 0 end
    GC.ForeverUpgrades.PrintCount()
    assert.equal(2, #printed)
    assert.equal(printed[1], printed[2])
    assert.is_true(GC.ForeverUpgrades.Current().slots[1].best.overGold)
  end)

  it("with a session record: the same count is not said twice, a changed one is", function()
    init(16001)
    local said = {}
    GC.ForeverUpgrades.PrintCount(nil, said)
    GC.ForeverUpgrades.PrintCount(nil, said)
    assert.equal(1, #printed)
    GC.ForeverUpgrades.PrintCount({ slots = { {}, {} } }, said)
    assert.equal(2, #printed)
    GC.ForeverUpgrades.PrintCount()
    assert.equal(3, #printed) -- a direct call always says it
  end)

  it("says nothing when nothing beats the worn piece, and reports a client with no stats call", function()
    init(16001)
    _G.GetInventoryItemLink = function(_, slot) return slot == 1 and "item:101" or nil end
    GC.ForeverUpgrades.PrintCount()
    assert.same({}, printed)
    _G.C_Item.GetItemStats = nil
    assert.is_true(GC.ForeverUpgrades.Current().noStats)
  end)

  -- The owner's window, 2026-11-13 (recorded): ~1170 lots asked about on every repaint, a client
  -- cache that held about half of them, and the two halves swapping places on each repaint -- the
  -- rows came and went every half second. Here the client holds one piece: the last one asked for.
  it("keeps what the client said about a piece, so one its cache drops later stays on the window", function()
    init(16001)
    INFO[102] = { loc = "INVTYPE_HAND", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = 6 } }
    finally(function() INFO[102] = nil end)
    db.foreverScan.gear.items[102] = "300:0:0"
    local function idOf(s) return tonumber(tostring(s):match("item:(%d+)")) end
    local held, asked = {}, {}
    local info, stats = _G.C_Item.GetItemInfo, _G.C_Item.GetItemStats
    _G.C_Item.GetItemInfo = function(s)
      if held[idOf(s)] then return info(s) end
      asked[#asked + 1] = idOf(s)
    end
    _G.C_Item.GetItemStats = function(s)
      if held[idOf(s)] then return stats(s) end
      asked[#asked + 1] = idOf(s)
    end
    local counts = {}
    for i = 1, 4 do
      counts[i] = #GC.ForeverUpgrades.Current().slots
      held = {}
      if #asked > 0 then held[asked[#asked]] = true end
      asked = {}
    end
    assert.same({ 0, 1, 2, 2 }, counts)
  end)

  -- The tooltip read is the priciest call here, and its answer only changes with the character's
  -- level (or a skill trained, which a level-up or a /reload then picks up): kept per piece and level.
  it("asks the tooltip about a piece once per level, and again when it could not tell", function()
    init(16001)
    local level, reads, colour = 20, 0, { r = 1, g = 1, b = 1 }
    _G.UnitLevel = function() return level end
    _G.C_TooltipInfo = { GetHyperlink = function()
      reads = reads + 1
      return { lines = { { leftText = "Cap", leftColor = colour } } }
    end }
    assert.equal(1, #GC.ForeverUpgrades.Current().slots)
    GC.ForeverUpgrades.Current()
    assert.equal(1, reads)
    level = 21
    GC.ForeverUpgrades.Current()
    assert.equal(2, reads)
    level, colour = 22, nil                                    -- no colours: the tooltip cannot tell
    GC.ForeverUpgrades.Current()
    GC.ForeverUpgrades.Current()
    assert.equal(4, reads)
  end)

  it("keeps no \"no\" from a tooltip that was still loading, and asks it again", function()
    init(16001)
    local was = _G.RETRIEVING_ITEM_INFO
    _G.RETRIEVING_ITEM_INFO = "Retrieving item information"
    finally(function() _G.RETRIEVING_ITEM_INFO = was end)
    local reads, red = 0, { r = 1, g = 0.125, b = 0.125 }
    _G.C_TooltipInfo = { GetHyperlink = function()
      reads = reads + 1
      if reads == 1 then return { lines = { { leftText = "Retrieving item information", leftColor = red } } } end
      return { lines = { { leftText = "Cap", leftColor = { r = 1, g = 1, b = 1 } } } }
    end }
    assert.equal(1, #GC.ForeverUpgrades.Current().slots)         -- cannot tell: the class rules say yes
    assert.equal(1, #GC.ForeverUpgrades.Current().slots)
    assert.equal(2, reads)                                        -- asked again, then kept
    GC.ForeverUpgrades.Current()
    assert.equal(2, reads)
  end)

  it("shows a rogue with a dagger in hand only daggers for the main hand, unless it chose otherwise", function()
    init(16001)
    INFO[150] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15, stats = { ITEM_MOD_AGILITY_SHORT = 1 } }
    INFO[151] = { loc = "INVTYPE_WEAPON", class = 2, sub = 7, stats = { ITEM_MOD_AGILITY_SHORT = 9 } }
    INFO[152] = { loc = "INVTYPE_WEAPON", class = 2, sub = 15, stats = { ITEM_MOD_AGILITY_SHORT = 5 } }
    finally(function() INFO[150], INFO[151], INFO[152] = nil, nil, nil end)
    db.foreverScan.gear.items = { [151] = "300:0:0", [152] = "200:0:0" }
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.GetInventoryItemLink = function(_, slot) return slot == 16 and "item:150" or nil end
    local r = GC.ForeverUpgrades.Current()
    assert.equal("backstab", r.style)
    assert.equal("MAINHAND", r.slots[1].group)
    assert.equal(152, r.slots[1].best.itemID)
    assert.equal(151, r.slots[2].best.itemID)                  -- the off hand takes the sword
    GC.ForeverScan.Prefs().heroStyle = "sinister"
    r = GC.ForeverUpgrades.Current()
    assert.equal("sinister", r.style)
    assert.equal(151, r.slots[1].best.itemID)
  end)

  -- HERO probe P4 (13.11): the speed is on the tooltip's damage line. A random suffix changes a
  -- weapon's stats, never its speed, so one bare "item:<id>" read serves every version and the worn
  -- piece; read per item string, two versions of one sword cost two reads.
  it("reads a weapon's speed from its tooltip once per item, by its bare item string, the worn one's too", function()
    init(16001)
    _G.SPEED = "Speed"
    local function idOf(s) return tonumber(tostring(s):match("item:(%d+)")) end
    INFO[150] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 9 } }
    INFO[160] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 } }
    INFO[161] = { loc = "INVTYPE_WEAPONMAINHAND", class = 2, sub = 7, stats = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 } }
    finally(function() INFO[150], INFO[160], INFO[161] = nil, nil, nil end)
    db.foreverScan.gear = { v = 2, at = 5000, items = { [160] = "300:0:0:12729 310:0:0:12917",
      [161] = "300:0:0:12800" } }
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    local WORN = "|cnIQ2:|Hitem:150::::::::17:1488:::1:12718::::::|h[Worn Sword of the Monkey]|h|r"
    _G.GetInventoryItemLink = function(_, slot) return slot == 16 and WORN or nil end
    local speeds, asked = { [150] = "Speed 2.70", [160] = "Speed 1.80", [161] = "Speed 2.70" }, {}
    _G.C_TooltipInfo = { GetHyperlink = function(s)
      asked[s] = (asked[s] or 0) + 1
      return { lines = { { leftText = "10 - 20 Damage", leftColor = { r = 1, g = 1, b = 1 }, rightText = speeds[idOf(s)],
        rightColor = { r = 1, g = 1, b = 1 } } } }
    end }
    local r = GC.ForeverUpgrades.Current()
    -- The slower sword at the same DPS; the faster one beats nothing the worn 2.7 sword does.
    assert.equal(1, #r.slots)
    assert.equal(161, r.slots[1].best.itemID)
    assert.equal(WORN, r.slots[1].worn)
    assert.equal(1, asked["item:150"])                            -- the worn sword, by its item
    assert.is_nil(asked[WORN])
    assert.equal(1, asked["item:160"])                            -- one read for both versions
    assert.equal(1, asked["item:161"])
    GC.ForeverUpgrades.Current()
    assert.equal(1, asked["item:150"])                            -- kept: not asked again
    assert.equal(1, asked["item:160"])
    assert.equal(1, asked["item:161"])
  end)

  it("tells the character looking at a piece whether it is an upgrade, on WoW: Forever only", function()
    INFO[102] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = 5 } }
    INFO[103] = { loc = "INVTYPE_FINGER", class = 4, sub = 0, stats = { ITEM_MOD_INTELLECT_SHORT = 5 } }
    finally(function() INFO[102], INFO[103] = nil, nil end)
    _G.GetInventoryItemLink = function(_, slot) return slot == 1 and "|cffffffff|Hitem:102|h[Old Cap]|h|r" or nil end
    _G.C_TooltipInfo = { GetHyperlink = function() error("a tooltip read inside a tooltip") end }
    local cap, ring = "|cff1eff00|Hitem:101|h[Cap]|h|r", "|cff1eff00|Hitem:103|h[Band]|h|r"
    init(120100)
    assert.is_nil(GC.ForeverUpgrades.TooltipVerdict(cap))
    assert.is_nil(db.forever)                                     -- retail never makes Forever's prefs
    init(16001)
    assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +3 Strength over your Old Cap" } },
      GC.ForeverUpgrades.TooltipVerdict(cap))
    assert.same({ { kind = "verdict", tone = "dim", text = "Not an upgrade for your Warrior: nothing here you use" } },
      GC.ForeverUpgrades.TooltipVerdict(ring))
  end)

  -- WoW: Forever's client drops worn pieces from its item cache too, and then links them with an
  -- empty name: what was read of the piece is found by its item string, so its slot is still weighed
  -- (owner's probe, 2026-12-01: up to 13 slots "Still reading what you wear" about once a second).
  it("keeps weighing a worn piece the client links with an empty name once it has dropped it", function()
    INFO[102] = { loc = "INVTYPE_HEAD", class = 4, sub = 2, stats = { ITEM_MOD_STRENGTH_SHORT = 5 } }
    finally(function() INFO[102] = nil end)
    local worn = "|cffffffff|Hitem:102::::::::20|h[Old Cap]|h|r"
    _G.GetInventoryItemLink = function(_, slot) return slot == 1 and worn or nil end
    init(16001)
    local r = GC.ForeverUpgrades.Current()
    assert.is_nil(r.waiting)
    assert.equal(3, r.slots[1].best.gain)                        -- STR 8 over the cap's 5
    -- Dropped: an empty name, and the client no longer answers for the piece.
    worn = "|cffffffff|Hitem:102::::::::20|h[]|h|r"
    local stats = _G.C_Item.GetItemStats
    _G.C_Item.GetItemStats = function(s) if tostring(s):find("[]", 1, true) then return nil end return stats(s) end
    r = GC.ForeverUpgrades.Current()
    assert.is_nil(r.waiting)
    assert.equal(0, r.loading)
    assert.equal(3, r.slots[1].best.gain)
  end)

  it("says there is no scan when the saved gear lots are not this fold's", function()
    init(16001)
    db.foreverScan.gear.at = 4000
    assert.is_true(GC.ForeverUpgrades.Current().noScan)
  end)

  -- Review, 14.11: with no scan the HERO tab's weights panel still shows the weights in force, so
  -- the character's model comes with the no-scan answer too.
  it("reads the character's model with no scan saved too", function()
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.GetCritChance = function() return 14.5565 end
    _G.UnitAttackPower = function() return 126, 0, 0 end
    _G.UnitRangedAttackPower = function() return 139, 0, 0 end
    _G.UnitStat = function(_, i) if i == 1 then return 41, 41 elseif i == 2 then return 71, 71 end end
    _G.GetAttackPowerForStat = function(_, v) return v end
    _G.GetRangedAttackPowerForStat = function(_, v) return v end
    _G.GetCritChanceFromStat = function(i, v) return i == 2 and 0.107565 + (v - 71) * 0.001515 or 0 end
    init(16001)
    db.foreverScan.gear.at = 4000
    local r = GC.ForeverUpgrades.Current()
    assert.is_true(r.noScan)
    assert.near(0.145565, r.model.crit, 1e-9)
    _G.GetAttackPowerForStat = nil                                   -- a missing call: no model
    assert.is_nil(GC.ForeverUpgrades.Current().model)
  end)

  it("shows, changes and resets the class's stat weights with /gc weights", function()
    init(16001)
    GC.ForeverUpgrades.SlashWeights("")
    assert.equal("Stat weights: Strength 1, AGI 0.5, Stamina 0.5, ARMOR 0.01, DPS 7, AP 0.5", printed[1])
    GC.ForeverUpgrades.SlashWeights("str 2 dps 0")
    assert.same({ STR = 2, AGI = 0.5, STA = 0.5, AP = 0.5, ARMOR = 0.01 }, db.forever.weights.WARRIOR)
    assert.equal("Stat weights: Strength 2, AGI 0.5, Stamina 0.5, ARMOR 0.01, AP 0.5", printed[2])
    GC.ForeverUpgrades.SlashWeights("LUCK 3")
    assert.equal("Unknown stat LUCK. Use one of: STR, AGI, STA, INT, SPI, ARMOR, DPS, AP, SP, HEAL, RAP, FERALAP, CRIT, HIT, SPELLCRIT, " ..
      "SPELLHIT, MP5, DEF, DODGE, PARRY, BLOCK, BLOCKVALUE, HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE", printed[3])
    GC.ForeverUpgrades.SlashWeights("STR lots")
    assert.equal("Unknown stat STR lots. Use one of: STR, AGI, STA, INT, SPI, ARMOR, DPS, AP, SP, HEAL, RAP, FERALAP, CRIT, HIT, SPELLCRIT, " ..
      "SPELLHIT, MP5, DEF, DODGE, PARRY, BLOCK, BLOCKVALUE, HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE", printed[4])
    assert.equal(2, db.forever.weights.WARRIOR.STR)          -- a refused line changes nothing
    GC.ForeverUpgrades.SlashWeights("reset")
    assert.is_nil(db.forever.weights.WARRIOR)
    assert.equal(printed[1], printed[5])
  end)

  -- 0.49.0: the player's own weights are kept per character and per spec. The account's old table for
  -- the class (prefs.weights) is each character's starting set, for the spec its talents give it when
  -- it is first seen with them, once; the old table stays in the save. Until the talents are said it
  -- is read, never written; only with no key at all is it written, as before.
  it("carries the account's weights for the class to each character's spec once, and keeps the old table", function()
    local U = GC.ForeverUpgrades
    local prefs = { weightsV = 4, weights = { WARRIOR = { STR = 2, STA = 1 } } }
    local fury = { char = "Ana Lane-6949", spec = "fury", settled = true }
    local early = { char = "Ana Lane-6949", spec = "arms", settled = false }
    assert.same({ STR = 2, STA = 1 }, U.WeightsFor(prefs, "WARRIOR", nil, early))
    assert.is_nil(prefs.heroChars, "nothing written before the talents are said")
    assert.same({ STR = 2, STA = 1 }, U.WeightsFor(prefs, "WARRIOR", nil, fury))
    assert.same({ STR = 2, STA = 1 }, prefs.heroChars["Ana Lane-6949"].sets.fury)
    assert.is_true(prefs.heroChars["Ana Lane-6949"].seeded)
    assert.same({ STR = 2, STA = 1 }, prefs.weights.WARRIOR, "the old table stays")
    -- Another spec of hers starts from GoldCap's; her fury set is hers alone.
    local prot = { char = "Ana Lane-6949", spec = "protection", settled = true }
    assert.same(U.DEFAULT_WEIGHTS.WARRIOR, U.WeightsFor(prefs, "WARRIOR", nil, prot))
    U.SetWeights(prefs, "WARRIOR", fury, { STR = 3 })
    assert.same({ STR = 3 }, U.WeightsFor(prefs, "WARRIOR", nil, fury))
    assert.same({ STR = 2, STA = 1 }, prefs.weights.WARRIOR)
    -- Reset: GoldCap's again, never the old table a second time.
    U.SetWeights(prefs, "WARRIOR", fury, nil)
    assert.same(U.DEFAULT_WEIGHTS.WARRIOR, U.WeightsFor(prefs, "WARRIOR", nil, fury))
    assert.is_nil(prefs.heroChars["Ana Lane-6949"].sets)
    -- Another warrior of the account starts from the old table too, for its own spec.
    local alt = { char = "Bo Reed-6949", spec = "arms", settled = true }
    assert.same({ STR = 2, STA = 1 }, U.WeightsFor(prefs, "WARRIOR", nil, alt))
    -- A number typed before the talents are said: this character's, for the spec in force, from a
    -- copy of the old table; the old table untouched, Reset included.
    local third = { char = "Cy Moor-6949", spec = "arms", settled = false }
    U.SetWeights(prefs, "WARRIOR", third, { STR = 2, STA = 1, AGI = 1 })
    assert.same({ STR = 2, STA = 1, AGI = 1 }, prefs.heroChars["Cy Moor-6949"].sets.arms)
    U.SetWeights(prefs, "WARRIOR", third, nil)
    assert.same(U.DEFAULT_WEIGHTS.WARRIOR, U.WeightsFor(prefs, "WARRIOR", nil, third))
    assert.same({ STR = 2, STA = 1 }, prefs.weights.WARRIOR)
    -- With no key (the client has not said who this is): the class's table, read and written.
    U.SetWeights(prefs, "WARRIOR", { spec = "arms", settled = true }, { STR = 5 })
    assert.same({ STR = 5 }, prefs.weights.WARRIOR)
    assert.same({ STR = 5 }, U.WeightsFor(prefs, "WARRIOR", nil, nil))
  end)

  -- The account's table is moved by the old moves first (weightsV 4), then carried: a table that only
  -- ever held the class's defaults is gone before any character could start from it.
  it("carries the account's weights only after the old moves, so a defaults table is never carried", function()
    local U = GC.ForeverUpgrades
    local defaults = {}
    for k, v in pairs(U.DEFAULT_WEIGHTS.ROGUE) do defaults[k] = v end
    local prefs = { weights = { ROGUE = defaults, MAGE = { INT = 1, DPS = 0.5 } } }
    local ctx = { char = "Ana Lane-6949", spec = "combat", settled = true }
    local w = U.WeightsFor(prefs, "ROGUE", nil, ctx)
    assert.same(U.DEFAULT_WEIGHTS.ROGUE, w)
    assert.is_nil(prefs.heroChars["Ana Lane-6949"].sets)
    assert.equal(4, prefs.weightsV)
    assert.same({ INT = 1, DPS = 2 }, U.WeightsFor(prefs, "MAGE", nil, { char = "Mo Vale-6949", spec = "frost", settled = true }))
  end)

  it("keeps named sets per class, used by any character and spec of it", function()
    local U = GC.ForeverUpgrades
    local prefs = { weightsV = 4 }
    local fury = { char = "Ana Lane-6949", spec = "fury", settled = true }
    local prot = { char = "Ana Lane-6949", spec = "protection", settled = true }
    assert.is_true(U.SaveSet(prefs, "WARRIOR", fury, "Pull", { STR = 1, STA = 2 }))
    assert.same({ "Pull" }, U.SetNames(prefs, "WARRIOR"))
    assert.same({}, U.SetNames(prefs, "MAGE"))
    local used, name = U.UseSet(prefs, "WARRIOR", prot, "pull")
    assert.same({ STR = 1, STA = 2 }, used)
    assert.equal("Pull", name)
    assert.same({ STR = 1, STA = 2 }, U.WeightsFor(prefs, "WARRIOR", nil, prot))
    assert.equal("Pull", prefs.heroChars["Ana Lane-6949"].named.protection)
    -- A copy: the set saved stays as it was when the character's weights change.
    U.SetWeights(prefs, "WARRIOR", prot, { STR = 9 })
    assert.same({ STR = 1, STA = 2 }, prefs.heroSets.WARRIOR.Pull)
    assert.is_nil(prefs.heroChars["Ana Lane-6949"].named.protection)
    assert.is_nil((U.UseSet(prefs, "WARRIOR", prot, "Nope")))
    assert.is_false(U.SaveSet(prefs, "WARRIOR", prot, "", {}))
  end)

  -- No point spent is no spec yet: the talents may not have loaded at login. Until they name a tree
  -- (or the player names one), the class's table stays in force and nothing is carried.
  it("waits for the talents to name a tree, or the player to, before keeping weights per spec", function()
    local U, S = GC.ForeverUpgrades, GC.HeroSpec
    assert.is_nil(U.WeightsCtx(nil))
    local none = S.Resolve("WARRIOR", {})
    none.char = "Ana Lane-6949"
    assert.same({ char = "Ana Lane-6949", spec = "arms", settled = false }, U.WeightsCtx(none))
    local fury = S.Resolve("WARRIOR", { { line = 256, spent = 5 } })
    fury.char = "Ana Lane-6949"
    assert.is_true(U.WeightsCtx(fury).settled)
    local chosen = S.Resolve("WARRIOR", nil, { spec = "protection" })
    assert.same({ spec = "protection", settled = true }, { spec = U.WeightsCtx(chosen).spec, settled = U.WeightsCtx(chosen).settled })
    assert.is_false(U.WeightsCtx(S.Resolve("WARRIOR", nil)).settled)
  end)

  -- Finding 3 (13.11): the old DPS default of 2 rode along in every table /gc weights saved. It moves
  -- to the new default once, for the account's every melee class, and never again.
  it("moves a saved DPS weight of the old default to the new one, once", function()
    init(16001)
    db.forever = { weights = { ROGUE = { AGI = 1.5, DPS = 2 }, WARRIOR = { STR = 1, DPS = 2 },
      MAGE = { INT = 1, DPS = 2 }, PALADIN = { STR = 1, DPS = 3 } } }
    assert.same({ AGI = 1.5, DPS = 7 }, GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE"))
    assert.same({ STR = 1, DPS = 7 }, db.forever.weights.WARRIOR)   -- the alt's too, in the same pass
    assert.same({ INT = 1, DPS = 2 }, db.forever.weights.MAGE)      -- a mage's 2 was never the old melee one
    assert.same({ STR = 1, DPS = 3 }, db.forever.weights.PALADIN)   -- typed, not the old default
    assert.equal(4, db.forever.weightsV)
    -- Typed again after the move, a 2 is the player's own.
    db.forever.weights.ROGUE.DPS = 2
    assert.same({ AGI = 1.5, DPS = 2 }, GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE"))
    -- A save with no weights of its own is marked done too, so a 2 typed later stays.
    db.forever = {}
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE")
    assert.equal(4, db.forever.weightsV)
    db.forever.weights = { ROGUE = { AGI = 1, DPS = 2 } }
    assert.equal(2, GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE").DPS)
  end)

  -- 14.11: every class's DPS weighed by the weapon it fights with, and AP for shamans and druids.
  -- The other classes' old defaults move too, once, after the melee move; a player's own stays.
  it("moves the other classes' old DPS defaults and adds AP for shamans and druids, once", function()
    init(16001)
    -- A save from before either move.
    db.forever = { weights = { ROGUE = { AGI = 1, DPS = 2 }, HUNTER = { AGI = 1, DPS = 2 },
      SHAMAN = { INT = 1, DPS = 1.5 }, DRUID = { INT = 1 }, MAGE = { INT = 1, DPS = 0.5 },
      PRIEST = { INT = 1, DPS = 0.5 }, WARLOCK = { INT = 1, DPS = 0.5 } } }
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "HUNTER")
    local own = db.forever.weights
    assert.same({ AGI = 1, DPS = 7 }, own.ROGUE)                   -- the melee move still runs first
    assert.same({ AGI = 1, DPS = 5.6 }, own.HUNTER)
    assert.same({ INT = 1, DPS = 4.2, AP = 0.3 }, own.SHAMAN)
    assert.same({ INT = 1, AP = 0.3 }, own.DRUID)
    for _, class in ipairs({ "MAGE", "PRIEST", "WARLOCK" }) do assert.same({ INT = 1, DPS = 2 }, own[class], class) end
    assert.equal(4, db.forever.weightsV)
    -- A save from after the melee move: a melee 2 is the player's own, the others still move.
    db.forever = { weightsV = 2, weights = { ROGUE = { AGI = 1, DPS = 2 }, MAGE = { INT = 1, DPS = 0.5 } } }
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "MAGE")
    assert.same({ AGI = 1, DPS = 2 }, db.forever.weights.ROGUE)
    assert.same({ INT = 1, DPS = 2 }, db.forever.weights.MAGE)
    -- The player's own numbers stay: a hunter's 3, a shaman's AP 1, a druid's DPS, a priest without DPS.
    db.forever = { weightsV = 2, weights = { HUNTER = { AGI = 1, DPS = 3 }, SHAMAN = { INT = 1, DPS = 1.5, AP = 1 },
      DRUID = { INT = 1, DPS = 1, AP = 0.2 }, PRIEST = { INT = 1 } } }
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "HUNTER")
    assert.same({ AGI = 1, DPS = 3 }, db.forever.weights.HUNTER)
    assert.same({ INT = 1, DPS = 4.2, AP = 1 }, db.forever.weights.SHAMAN)
    assert.same({ INT = 1, DPS = 1, AP = 0.2 }, db.forever.weights.DRUID)
    assert.same({ INT = 1 }, db.forever.weights.PRIEST)
    -- Once: an old number typed again after the move stays.
    db.forever.weights.HUNTER.DPS = 2
    assert.equal(2, GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "HUNTER").DPS)
  end)

  -- The owner's level 17 rogue as the client answered a probe (14.11 13:16): crit as a percent, a
  -- stat's crit as a fraction, attack power with its buffs; the ranged 1 a point of agility is the
  -- game's rule for a rogue, not read.
  it("reads the character's own numbers for its DPS, and goes without when one does not answer", function()
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.GetCritChance = function() return 14.5565 end
    _G.UnitAttackPower = function() return 126, 0, 0 end
    _G.UnitRangedAttackPower = function() return 139, 0, 0 end
    _G.UnitStat = function(_, i) if i == 1 then return 41, 41 elseif i == 2 then return 71, 71 end end
    _G.GetAttackPowerForStat = function(_, v) return v end
    _G.GetRangedAttackPowerForStat = function(_, v) return v end
    _G.GetCritChanceFromStat = function(i, v) return i == 2 and 0.107565 + (v - 71) * 0.001515 or 0 end
    init(16001)
    local r = GC.ForeverUpgrades.Current()
    local m = r.model
    assert.near(0.145565, m.crit, 1e-9)
    -- Nothing worn: the main hand's 126 / 14 before crits, and no ranged weapon to count.
    assert.near(9, m.base, 1e-9)
    assert.near(0.0818261, m.per.AP, 1e-6)
    assert.near(0.0818261, m.per.STR, 1e-6)
    assert.near(0.0818261 + 0.001515 * m.base, m.per.AGI, 1e-6)
    assert.near(7 * m.per.AGI, r.weights.AGI, 1e-9)
    assert.near(7 * 1.145565, r.weights.DPS, 1e-9)
    -- The tooltip and /gc weights read the same numbers: a cap's 8 strength is about 0.7 DPS to a
    -- rogue wearing nothing, and the weights print as the window shows them.
    _G.GetInventoryItemLink = function() return nil end
    assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +0.7 DPS (+8 Strength), nothing worn there" } },
      GC.ForeverUpgrades.TooltipVerdict("|cff1eff00|Hitem:101|h[Cap]|h|r"))
    GC.ForeverUpgrades.SlashWeights("")
    local said = "Stat weights: Strength 0.57, AGI 0.67, Stamina 0.4, ARMOR 0.01, DPS 8.02, AP 0.57"
    assert.equal(said, printed[#printed])
    GC.ForeverUpgrades.SlashWeights("sta 0.5")
    assert.same({ STR = 0.57, AGI = 0.67, STA = 0.5, ARMOR = 0.01, DPS = 8.02, AP = 0.57 }, db.forever.weights.ROGUE)
    GC.ForeverUpgrades.SlashWeights("reset")
    assert.is_nil(db.forever.weights.ROGUE)
    assert.equal(said, printed[#printed])
    -- A buff alone moves nothing: the numbers are read again for a level, the talents or a piece put
    -- on, never for a buff (the lag of 06.12). A piece put on reads them again, the buff and the
    -- debuff up then with them.
    _G.UnitAttackPower = function() return 126, 30, -10 end
    assert.near(9, GC.ForeverUpgrades.Current().model.base, 1e-9)
    _G.GetInventoryItemLink = function(_, slot) if slot == 1 then return "|Hitem:101|h[Cap]|h" end end
    assert.near(146 / 14, GC.ForeverUpgrades.Current().model.base, 1e-9)
    -- A client without one of the reads has no model, and the defaults.
    _G.GetRangedAttackPowerForStat = nil
    r = GC.ForeverUpgrades.Current()
    assert.is_nil(r.model)
    assert.same(GC.ForeverUpgrades.DEFAULT_WEIGHTS.ROGUE, r.weights)
  end)

  -- The talent trees as the client's own talent frame reads them (C_ClassTalents, C_Traits): the
  -- spec with the most points, a tree the currency read leaves out at 0, read again only after a
  -- talent event, and a read that does not answer keeps the last one.
  it("weighs for the spec the talent points chose, read as the client's talent frame reads them", function()
    local spent, calls = { [11] = 3, [12] = 21 }, 0
    _G.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
    _G.C_Traits = {
      GetConfigInfo = function(id) return id == 7 and { treeIDs = { 1117 } } or nil end,
      GetGroupDisplayInfoByTreeID = function()
        calls = calls + 1
        return { { groupID = 11, skillLineID = 26, orderIndex = 0, displayName = "Arms", icon = 132355 },
          { groupID = 12, skillLineID = 256, orderIndex = 1, displayName = "Fury", icon = 132347 },
          { groupID = 13, skillLineID = 257, orderIndex = 2, displayName = "Protection", icon = 132341 } }
      end,
      GetGroupCurrencyInfo = function(_, ids)
        local out = {}
        for _, id in ipairs(ids) do
          if spent[id] then out[#out + 1] = { traitNodeGroupID = id, currencyInfos = { { spent = spent[id] } } } end
        end
        return out
      end,
    }
    init(16001)
    local s = GC.ForeverUpgrades.Current().heroSpec
    assert.same({ "fury", "melee", "talents", "Fury" }, { s.spec, s.role, s.source, s.name })
    assert.same({ 3, 21, 0 }, s.points)
    assert.same({ 132355, 132347, 132341 }, s.icons)
    GC.ForeverUpgrades.Current()
    assert.equal(1, calls, "read once")
    spent = { [13] = 31 }
    assert.equal("fury", GC.ForeverUpgrades.Current().heroSpec.spec, "no talent event: as read")
    GC.HeroClient.OnCharacterEvent("PLAYER_TALENT_UPDATE")
    s = GC.ForeverUpgrades.Current().heroSpec
    assert.same({ "protection", "tank" }, { s.spec, s.role })
    _G.C_ClassTalents.GetActiveConfigID = function() return nil end
    GC.HeroClient.OnCharacterEvent("TRAIT_CONFIG_UPDATED")
    assert.equal("protection", GC.ForeverUpgrades.Current().heroSpec.spec, "no answer: the last read")
  end)

  -- A mage weighs as a caster (no talents: its levelling spec, frost) by the character sheet's
  -- numbers: spell power of its school, spell crit and what intellect adds to it, spell hit, mana and
  -- its regen. A read kept secret as the numbers are read again keeps the last ones; a client with
  -- none of the reads weighs by the role's typical numbers and says so.
  it("weighs a caster by the character sheet's numbers, keeps them through a secret, and says what is a default", function()
    local SECRET, crit = 999, 6
    _G.UnitClass = function() return "Mage", "MAGE", 8 end
    _G.UnitLevel = function() return 40 end
    _G.UnitStat = function(_, i) return 100, ({ 20, 30, 40, 120, 80 })[i], 0, 0 end
    _G.GetSpellBonusDamage = function(school) return school == 5 and 50 or 40 end
    _G.GetSpellBonusHealing = function() return 40 end
    _G.GetSpellCritChance = function() return crit end
    _G.GetSpellCritChanceFromStat = function(_, v) return v * 0.0003 end
    _G.GetSpellHitModifier = function() return 1 end
    _G.GetCombatRatingBonus = function() return 0 end
    _G.UnitPowerMax = function() return 2000 end
    _G.GetManaRegen = function() return 10, 1 end
    _G.GetManaRegenFromSpirit = function() return 8, 0 end
    _G.MANA_PER_INTELLECT, _G.INTELLECT_BREAK = 15, 20
    _G.issecretvalue = function(v) return v == SECRET end
    init(16001)
    local r = GC.ForeverUpgrades.Current()
    local M = GC.HeroModels
    assert.equal("caster", r.role)
    assert.equal("frost", r.heroSpec.spec)
    local E, share = 450, 0.5 / 2180
    local critW = E * 0.005 / 1.03
    local int = M.K.caster * (0.03 * critW + E * share * 15)
    assert.near(int, r.weights.INT, 1e-5)
    assert.equal("measured", r.weightsFrom.INT)
    assert.equal("measured", r.weightsFrom.SPELLCRIT)
    assert.equal("default", r.weightsFrom.STA)
    assert.is_nil(r.model.dps)
    -- A piece put on, the crit secret: the last numbers stand.
    _G.GetInventoryItemLink = function(_, slot) if slot == 1 then return "|Hitem:101|h[Cap]|h" end end
    crit = SECRET
    assert.near(int, GC.ForeverUpgrades.Current().weights.INT, 1e-5)
    -- A client with none of the reads: the typical caster's numbers, each a default.
    for _, k in ipairs(SHEET_KEYS) do _G[k] = nil end
    GC.HeroClient.OnCharacterEvent("PLAYER_TALENT_UPDATE")
    r = GC.ForeverUpgrades.Current()
    assert.equal("caster", r.role)
    for _, token in ipairs({ "INT", "SPI", "MP5", "SPELLCRIT", "SP" }) do
      assert.equal("default", r.weightsFrom[token], token)
    end
  end)

  -- /gc weights for a character the client names: its spec and role said, chosen and given back to
  -- the talents; a number typed kept for this character and spec; named sets saved and used.
  it("says the spec and role, takes the player's own per character, and keeps named sets", function()
    init(16001)
    GC.Game.CharacterKey = function() return "Ana Lane-6949" end
    local spent = { [12] = 21 }
    _G.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
    _G.C_Traits = {
      GetConfigInfo = function() return { treeIDs = { 1117 } } end,
      GetGroupDisplayInfoByTreeID = function()
        return { { groupID = 11, skillLineID = 26, displayName = "Arms" },
          { groupID = 12, skillLineID = 256, displayName = "Fury" },
          { groupID = 13, skillLineID = 257, displayName = "Protection" } }
      end,
      GetGroupCurrencyInfo = function(_, ids)
        local out = {}
        for _, id in ipairs(ids) do
          if spent[id] then out[#out + 1] = { traitNodeGroupID = id, currencyInfos = { { spent = spent[id] } } } end
        end
        return out
      end,
    }
    local U = GC.ForeverUpgrades
    U.SlashWeights("spec")
    assert.equal("Weighing gear for Fury, as melee, from your talents.", printed[#printed])
    U.SlashWeights("spec protection")
    assert.equal("Weighing gear for Protection, as tank, your choice.", printed[#printed])
    assert.equal("protection", db.forever.heroChars["Ana Lane-6949"].spec)
    U.SlashWeights("role melee")
    assert.equal("Weighing gear for Protection, as melee, your choice.", printed[#printed])
    U.SlashWeights("role healer")
    assert.equal("Unknown role healer. Use one of: melee, tank", printed[#printed])
    U.SlashWeights("spec shadow")
    assert.equal("Unknown spec shadow. Use one of: Arms, Fury, Protection", printed[#printed])
    U.SlashWeights("spec auto")
    U.SlashWeights("role auto")
    assert.equal("Weighing gear for Fury, as melee, from your talents.", printed[#printed])
    -- A number typed is this character's, for fury.
    U.SlashWeights("str 2")
    assert.equal(2, db.forever.heroChars["Ana Lane-6949"].sets.fury.STR)
    assert.is_nil((db.forever.weights or {}).WARRIOR)
    U.SlashWeights("sets")
    assert.equal("No saved weights yet. Save these with /gc weights save <name>", printed[#printed])
    U.SlashWeights("save Pull")
    assert.equal("Saved these weights as Pull.", printed[#printed])
    U.SlashWeights("reset")
    assert.is_nil(db.forever.heroChars["Ana Lane-6949"].sets)
    U.SlashWeights("use nope")
    assert.same({ "No saved weights named nope.", "Saved weights: Pull" }, { printed[#printed - 1], printed[#printed] })
    U.SlashWeights("use pull")
    assert.equal("Using your weights Pull.", printed[#printed - 1])
    assert.equal(2, db.forever.heroChars["Ana Lane-6949"].sets.fury.STR)
  end)

  -- The talent events and a level up read the numbers again; the gold, a buff or the crit moving
  -- read nothing, so the weights and the engine's key stay and nothing is weighed again.
  it("reads the character's numbers again for its talents, its level and its gear, never for a buff", function()
    local reads, level, ap = 0, 20, 126
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.UnitLevel = function() return level end
    _G.GetCritChance = function() reads = reads + 1; return 14 end
    _G.UnitAttackPower = function() return ap, 0, 0 end
    _G.UnitRangedAttackPower = function() return 139, 0, 0 end
    _G.UnitStat = function(_, i) if i == 1 then return 41, 41 elseif i == 2 then return 71, 71 end end
    _G.GetAttackPowerForStat = function(_, v) return v end
    _G.GetRangedAttackPowerForStat = function(_, v) return v end
    _G.GetCritChanceFromStat = function(i, v) return i == 2 and 0.1 + (v - 71) * 0.0015 or 0 end
    init(16001)
    local first = GC.ForeverUpgrades.Current()
    assert.equal(1, reads)
    ap = 180
    _G.GetCritChance = function() reads = reads + 1; return 30 end
    local again = GC.ForeverUpgrades.Current()
    assert.equal(1, reads, "a buff reads nothing")
    assert.same(first.model, again.model)
    assert.same(first.weights, again.weights)
    GC.HeroClient.OnCharacterEvent("TRAIT_CONFIG_UPDATED")
    assert.near(180 / 14, GC.ForeverUpgrades.Current().model.base, 1e-9)
    assert.equal(2, reads, "the talents read again")
    level = 21
    GC.ForeverUpgrades.Current()
    assert.equal(3, reads, "a level reads again")
    _G.GetInventoryItemLink = function(_, slot) if slot == 5 then return "|Hitem:101|h[Cap]|h" end end
    GC.ForeverUpgrades.Current()
    assert.equal(4, reads, "a piece put on reads again")
    GC.ForeverUpgrades.Current()
    assert.equal(4, reads)
  end)

  -- Every one of these reads is SecretWhenUnitStatsRestricted in Forever: where the client keeps unit
  -- stats secret, its answer cannot be counted with. The tab keeps the last numbers it read whole, at
  -- the same level, rather than dropping its DPS figures and ranking by other weights for a while.
  it("keeps the character's last numbers while the client keeps one secret, at the same level", function()
    local SECRET, level = 999, 17
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.UnitLevel = function() return level end
    _G.GetCritChance = function() return 14.5565 end
    _G.UnitAttackPower = function() return 126, 0, 0 end
    _G.UnitRangedAttackPower = function() return 139, 0, 0 end
    _G.UnitStat = function(_, i) if i == 1 then return 41, 41 elseif i == 2 then return 71, 71 end end
    _G.GetAttackPowerForStat = function(_, v) return v end
    _G.GetRangedAttackPowerForStat = function(_, v) return v end
    _G.GetCritChanceFromStat = function(i, v) return i == 2 and 0.107565 + (v - 71) * 0.001515 or 0 end
    _G.issecretvalue = function(v) return v == SECRET end
    init(16001)
    local before = GC.ForeverUpgrades.Current().model
    assert.near(0.145565, before.crit, 1e-9)
    -- Secret, then an error, as a piece is put on (the numbers are read again): the same numbers
    -- both times.
    _G.GetInventoryItemLink = function(_, slot) if slot == 1 then return "|Hitem:101|h[Cap]|h" end end
    _G.GetCritChance = function() return SECRET end
    _G.UnitAttackPower = function() return 200, 0, 0 end
    local m = GC.ForeverUpgrades.Current().model
    assert.near(0.145565, m.crit, 1e-9)
    assert.near(before.base, m.base, 1e-9)
    _G.GetCritChance = function() error("secret arithmetic") end
    assert.near(before.per.AGI, GC.ForeverUpgrades.Current().model.per.AGI, 1e-9)
    -- A level up: the old numbers no longer stand, so no model until the client answers again.
    level = 18
    assert.is_nil(GC.ForeverUpgrades.Current().model)
    _G.GetCritChance = function() return 15 end
    m = GC.ForeverUpgrades.Current().model
    assert.near(0.15, m.crit, 1e-9)
    assert.near(200 / 14, m.base, 1e-9)
  end)

  -- /gc weights saved the class's whole table, so a table of the defaults was never the player's
  -- choice: it goes, once, and the class's weights come from the character. An edited one stays.
  it("lets go of a saved table that only ever held the class's defaults, once, and keeps an edited one", function()
    init(16001)
    local defaults = GC.ForeverUpgrades.DEFAULT_WEIGHTS
    local function copy(t, over)
      local out = {}
      for k, v in pairs(t) do out[k] = v end
      for k, v in pairs(over or {}) do out[k] = v end
      return out
    end
    db.forever = { weightsV = 3, weights = { ROGUE = copy(defaults.ROGUE), MAGE = copy(defaults.MAGE),
      WARRIOR = copy(defaults.WARRIOR, { STR = 1.2 }), PALADIN = copy(defaults.PALADIN, { SPI = 0.1 }) } }
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE")
    local own = db.forever.weights
    assert.is_nil(own.ROGUE)
    assert.is_nil(own.MAGE)
    assert.same(copy(defaults.WARRIOR, { STR = 1.2 }), own.WARRIOR)
    assert.same(copy(defaults.PALADIN, { SPI = 0.1 }), own.PALADIN)    -- a stat more is the player's too
    assert.equal(4, db.forever.weightsV)
    -- A save from before the DPS move: the old whole default moves first, then goes.
    db.forever = { weights = { ROGUE = copy(defaults.ROGUE, { DPS = 2 }) } }
    GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE")
    assert.is_nil(db.forever.weights.ROGUE)
    -- Once: the defaults typed again after it stay.
    db.forever.weights.ROGUE = copy(defaults.ROGUE)
    assert.same(copy(defaults.ROGUE), GC.ForeverUpgrades.WeightsFor(GC.ForeverScan.Prefs(), "ROGUE"))
  end)

  -- V3: a valid token with nothing after it at all ("/gc weights STR") is a different mistake
  -- than a genuinely unrecognized word -- calling STR "unknown" while listing it as a valid
  -- option one comma later is self-contradictory. "STR lots" (a trailing word that is not a
  -- number either) keeps the old message; only the lone-token case changes.
  it("tells a valid stat typed with no number apart from a genuinely unknown one", function()
    init(16001)
    GC.ForeverUpgrades.SlashWeights("STR")
    assert.equal("STR needs a number, for example /gc weights STR 1.5", printed[#printed])
    GC.ForeverUpgrades.SlashWeights("STR lots")
    assert.equal("Unknown stat STR lots. Use one of: STR, AGI, STA, INT, SPI, ARMOR, DPS, AP, SP, HEAL, RAP, FERALAP, CRIT, HIT, SPELLCRIT, " ..
      "SPELLHIT, MP5, DEF, DODGE, PARRY, BLOCK, BLOCKVALUE, HOLY, FIRE, NATURE, FROST, SHADOW, ARCANE",
      printed[#printed])
  end)

  it("asks for weights for a class it has none for", function()
    init(16001)
    _G.UnitClass = function() return "Tinker", "TINKER", 13 end
    GC.ForeverUpgrades.SlashWeights("")
    assert.equal("No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5", printed[1])
    assert.is_true(GC.ForeverUpgrades.Current().noWeights)
  end)

  -- Forever Leveling BiS's public table, only as its README (version 4) describes it: what HERO
  -- calls answers as there. scored: each ScoreItem call, its link and offHand; onChanged: each
  -- function handed to OnChanged.
  describe("with Forever Leveling BiS", function()
    local scored, onChanged
    local function installFlb(over)
      scored, onChanged = {}, {}
      local api = {
        version = 4,
        UPGRADE_GAIN = 0.05,
        GetSpec = function() return "fury", "dualwield", "WARRIOR" end,
        ScoreItem = function(link, offHand)
          scored[#scored + 1] = { link, offHand }
          return 12
        end,
        OnChanged = function(fn) onChanged[#onChanged + 1] = fn end,
      }
      for k, v in pairs(over or {}) do api[k] = v end
      _G.ForeverLevelingBiS_API = api
    end
    local LINK = "|Hitem:101|h[Cap]|h"
    before_each(function() _G.ForeverLevelingBiS_API = nil end)

    it("weighs by its score of the piece's full link, whatever GoldCap's weights say", function()
      init(16001)
      installFlb()
      db.forever = { weights = { WARRIOR = { STA = 1 } } }        -- by these, the cap is worth nothing
      local r = GC.ForeverUpgrades.Current()
      assert.equal("flbis", r.source)
      assert.equal("fury", r.flbSpec)
      assert.equal(1, #r.slots)
      assert.equal(101, r.slots[1].best.itemID)
      assert.equal(12, r.slots[1].best.gain)
      assert.same({ ITEM_MOD_STRENGTH_SHORT = 8 }, r.slots[1].best.diffs)
      assert.same({ LINK, false }, scored[1])
      -- The tooltip says the same.
      assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +8 Strength, nothing worn there" } },
        GC.ForeverUpgrades.TooltipVerdict(LINK))
    end)

    it("keeps the player's choice of GoldCap's weights, and goes back to Forever Leveling BiS", function()
      init(16001)
      installFlb()
      local prefs = GC.ForeverScan.Prefs()
      GC.ForeverUpgrades.SetWeightSource(prefs, "goldcap")
      assert.equal("goldcap", db.forever.heroWeights)
      local r = GC.ForeverUpgrades.Current()
      assert.equal("goldcap", r.source)
      assert.equal("fury", r.flbSpec)                              -- still there to switch back to
      assert.equal(8, r.slots[1].best.gain)                         -- STR 1 x 8
      assert.same({}, scored)
      GC.ForeverUpgrades.SetWeightSource(prefs, "flbis")
      assert.is_nil(db.forever.heroWeights)
      assert.equal("flbis", GC.ForeverUpgrades.Current().source)
      -- Without it, GoldCap's whatever was chosen.
      _G.ForeverLevelingBiS_API = nil
      assert.equal("goldcap", (GC.ForeverUpgrades.WeightSource(prefs)))
      assert.equal("goldcap", (GC.ForeverUpgrades.WeightSource(nil)))
    end)

    it("weighs by GoldCap's own without it, before version 2, with no spec, and when it fails", function()
      init(16001)
      local function goldcap(flbSpec)
        local r = GC.ForeverUpgrades.Current()
        assert.equal("goldcap", r.source)
        assert.equal(flbSpec, r.flbSpec)
        assert.equal(8, r.slots[1].best.gain)
        assert.same({ { kind = "verdict", tone = "good", text = "Upgrade: +8 Strength, nothing worn there" } },
          GC.ForeverUpgrades.TooltipVerdict(LINK))
      end
      goldcap(nil)
      installFlb({ version = 1 })
      goldcap(nil)
      installFlb()
      _G.ForeverLevelingBiS_API.version = nil                       -- version 1, as the README reads it
      goldcap(nil)
      installFlb({ GetSpec = function() return nil end })
      goldcap(nil)
      installFlb({ GetSpec = function() error("not yet") end })
      goldcap(nil)
      installFlb({ ScoreItem = function() error("boom") end })
      goldcap("fury")
      installFlb({ ScoreItem = function() return "lots" end })
      goldcap("fury")
      installFlb({ ScoreItem = function() return nil end })
      goldcap("fury")
    end)

    it("waits for a piece it still loads, and asks the client for it", function()
      init(16001)
      local loads = {}
      _G.C_Item.RequestLoadItemDataByID = function(id) loads[#loads + 1] = id end
      installFlb({ ScoreItem = function() return nil, true end })
      local r = GC.ForeverUpgrades.Current()
      assert.equal("flbis", r.source)
      assert.same({}, r.slots)
      assert.equal(1, r.loading)
      assert.is_true(r.loadingIds[101])
      assert.same({ 101 }, loads)
      assert.is_nil(GC.ForeverUpgrades.TooltipVerdict(LINK))
    end)

    it("joins OnChanged once, and repaints HERO a moment later only while it weighs", function()
      init(16001)
      installFlb()
      local repaints = 0
      GC.Hero = { OnFlbChanged = function() repaints = repaints + 1 end }
      GC.ForeverUpgrades.Current()
      GC.ForeverUpgrades.Current()
      assert.equal(1, #onChanged)
      onChanged[1]()
      assert.equal(1, repaints)
      GC.ForeverUpgrades.SetWeightSource(GC.ForeverScan.Prefs(), "goldcap")
      onChanged[1]()
      assert.equal(1, repaints)
    end)

    -- Its scores read the client's item cache, which holds only part of a scan: asked again each time
    -- HERO weighs, its "still loading" moved between the two halves of the lots and the count of items
    -- left jumped (owner's probe, 2026-12-01). A score it gave is kept until it says something changed.
    it("asks for a piece's score once, and again after it says its spec, level, weights or gear changed", function()
      init(16001)
      installFlb()
      GC.ForeverUpgrades.Current()
      local first = #scored
      assert.is_true(first > 0)
      GC.ForeverUpgrades.Current()
      assert.equal(first, #scored)
      onChanged[1]()
      GC.ForeverUpgrades.Current()
      assert.equal(2 * first, #scored)
      -- "Still loading" is never kept: asked again the time after.
      installFlb({ ScoreItem = function(link, offHand)
        scored[#scored + 1] = { link, offHand }
        return nil, true
      end })
      GC.ForeverUpgrades.Current()
      local waiting = #scored
      assert.is_true(waiting > 0)
      GC.ForeverUpgrades.Current()
      assert.is_true(#scored > waiting)
    end)

    it("joins OnChanged again on a later build when it failed the first time", function()
      init(16001)
      local tries = 0
      installFlb({ OnChanged = function() tries = tries + 1; error("not now") end })
      GC.ForeverUpgrades.Current()
      GC.ForeverUpgrades.Current()
      assert.equal(2, tries)
    end)
  end)

  it("does nothing on retail", function()
    init(120100)
    GC.ForeverUpgrades.PrintCount()
    GC.ForeverUpgrades.SlashWeights("STR 2")
    assert.is_nil(GC.ForeverUpgrades.Current())
    assert.same({}, printed)
    assert.is_nil(db.forever)
  end)
end)
