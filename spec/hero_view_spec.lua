local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroView.lua: what HERO's window shows, from the engine's overview (its shape is
-- spec/hero_engine_spec.lua's "Overview") and the player's Upgrades list. Pure: every case hands it
-- an overview and a list and reads the answer.
describe("HeroView", function()
  local GC, V, savedCoins

  before_each(function()
    savedCoins = _G.GetCoinTextureString
    _G.GetCoinTextureString = function(c) return c .. "c" end
    GC = helper.loadModule("Core/ForeverUpgrades.lua", {})
    helper.loadModule("Core/HeroSpec.lua", GC)
    helper.loadModule("Core/HeroView.lua", GC)
    V = GC.HeroView
  end)

  after_each(function() _G.GetCoinTextureString = savedCoins end)

  -- An offer as the overview hands one: the lot's price, its gain, the DPS it adds, why it is there.
  local function offer(id, price, gain, why, extra)
    local o = { itemID = id, itemString = "item:" .. id, link = "|Hitem:" .. id .. "|h[Item " .. id .. "]|h",
      version = "0", price = price, twoHand = false, gain = gain, worth = 10, perGold = gain * 10000 / price,
      diffs = { ITEM_MOD_AGILITY_SHORT = gain }, dps = gain / 10, why = why, strongest = false }
    for k, v in pairs(extra or {}) do o[k] = v end
    return o
  end

  -- Every compared slot, "none" unless given, then the four not compared.
  local GROUP_AT = { HEAD = 1, NECK = 2, SHOULDER = 3, BACK = 15, CHEST = 5, WRIST = 9, HANDS = 10, WAIST = 6,
    LEGS = 7, FEET = 8, FINGER1 = 11, FINGER2 = 12, MAINHAND = 16, OFFHAND = 17, RANGED = 18 }
  local ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER1", "FINGER2", "MAINHAND", "OFFHAND", "RANGED" }
  local function overview(slots, extra)
    local ov = { slots = {}, loading = 0, budget = 10000, money = 40000, share = 25, items = 3703 }
    local cost, count = 0, 0
    for _, key in ipairs(ORDER) do
      local s = { slot = GROUP_AT[key], group = key, labelKey = "INVTYPE_" .. key, worn = "item:9" .. GROUP_AT[key] }
      for k, v in pairs(slots[key] or { reason = "none" }) do s[k] = v end
      if s.offer and s.offer.why == "set" then cost, count = cost + s.offer.price, count + 1 end
      ov.slots[#ov.slots + 1] = s
    end
    for _, n in ipairs({ { 4, "INVTYPE_BODY" }, { 13, "INVTYPE_TRINKET" }, { 14, "INVTYPE_TRINKET" }, { 19, "INVTYPE_TABARD" } }) do
      ov.slots[#ov.slots + 1] = { slot = n[1], labelKey = n[2], reason = "not_compared" }
    end
    ov.set = { cost = cost, gain = 0, count = count, left = ov.budget - cost }
    for k, v in pairs(extra or {}) do ov[k] = v end
    return ov
  end

  -- A rogue's DPS model, as far as the window reads it: 30 DPS now (base 25, crit 20%).
  local DPS_MODEL = { K = 7, base = 25, crit = 0.2, per = { AP = 0.1, STR = 0.1, AGI = 0.2 } }

  -- A world: a cloak and a chest piece in the set, gloves the budget buys alone, boots over the
  -- budget, a ring on both fingers, bracers in the bags, a level-ahead belt, the trinkets not
  -- compared, the shoulders still loading.
  local function world()
    return overview({
      BACK = { offer = offer(101, 1000, 5, "set") },
      CHEST = { offer = offer(102, 4000, 8, "set") },
      HANDS = { offer = offer(103, 2000, 3, "budget") },
      FEET = { reason = "over_budget", cheapest = 18000, dearer = offer(104, 18000, 9, "over") },
      FINGER1 = { offer = offer(105, 1500, 4, "set") },
      FINGER2 = { offer = offer(105, 1500, 4, "budget") },
      WRIST = { reason = "in_bags", bag = { link = "|Hitem:106|h[Bracers]|h", itemID = 106, gain = 6, gainPct = 60,
        diffs = { ITEM_MOD_AGILITY_SHORT = 5 }, dps = 0.6 } },
      WAIST = { reason = "needs_level", level = 22 },
      SHOULDER = { reason = "loading" },
      OFFHAND = { reason = "two_hand", with = "item:777" },
    })
  end

  local function kinds(v)
    local out = {}
    for _, row in ipairs(v.rows) do
      out[#out + 1] = ("%s:%s%s%s%s%s"):format(row.kind, row.offer and row.offer.itemID or row.slot,
        row.ticked and "+tick" or "", row.star and "+star" or "", row.dim and "+dim" or "", row.over and "+over" or "")
    end
    return out
  end

  describe("the figure", function()
    -- { what the service answers, kind, the plate's words for +2.34 }
    local ROWS = {
      { { source = "goldcap", model = DPS_MODEL }, "dps", "+2.3 DPS" },
      { { source = "flbis", model = DPS_MODEL }, "flbis", "+2.3 Forever Leveling BiS score" },
      { { source = "goldcap", model = { kind = "role", role = "caster", K = 0.58, weights = {} } }, "points", "+2.3 points" },
      { { source = "goldcap", model = { kind = "role", role = "tank", K = 1, weights = {} } }, "points", "+2.3 points" },
      { { source = "goldcap" }, "points", "+2.3 points" },
      { {}, "points", "+2.3 points" },
    }
    for i, row in ipairs(ROWS) do
      it(("is %s for case %d"):format(row[2], i), function()
        local kind = V.FigureKind(row[1])
        assert.equal(row[2], kind)
        assert.equal(row[3], V.FigureWords(kind, 2.34))
      end)
    end

    it("takes the DPS a piece adds with the DPS model, else its gain, and writes small ones as 0.0", function()
      assert.equal(0.5, V.FigureOf("dps", { dps = 0.5, gain = 3.5 }))
      assert.equal(0, V.FigureOf("dps", { gain = 3.5 }))
      assert.equal(3.5, V.FigureOf("points", { dps = 0.5, gain = 3.5 }))
      assert.equal(3.5, V.FigureOf("flbis", { gain = 3.5 }))
      assert.same({ "+5.6", "0.0", "-1.2" }, { V.FigureText(5.64), V.FigureText(0.04), V.FigureText(-1.2) })
      assert.equal(30, V.DpsNow(DPS_MODEL))
      assert.is_nil(V.DpsNow({ kind = "role", base = 1, crit = 0 }))
    end)
  end)

  describe("the reasons", function()
    -- { the overview's slot, the character (level, main hand's pick a two-hander), the words }
    local ROWS = {
      { { reason = "none" }, {}, "Nothing on the auction house beats what you wear at your level." },
      { { reason = "not_compared" }, {}, "GoldCap does not weigh trinket, shirt and tabard effects." },
      { { reason = "loading" }, {}, "Still weighing this slot." },
      { { reason = "in_bags" }, {}, "Already yours: equip it, it costs nothing." },
      { { reason = "over_budget", cheapest = 18000 }, {},
        "Every upgrade here costs more than your budget: the cheapest is 18000c." },
      { { reason = "two_hand" }, { mainPick = true }, "Your main hand's pick is a two-hander." },
      { { reason = "two_hand" }, { mainPick = false }, "You wear a two-hander, so the off hand stays empty." },
      { { reason = "needs_level", level = 22 }, { level = 21 }, "Better ones need level 22: one level to go." },
      { { reason = "needs_level", level = 22 }, { level = 20 }, "Better ones need level 22: 2 levels to go." },
      { { offer = {} }, {}, nil },
    }
    for i, row in ipairs(ROWS) do
      it(("says %s, case %d"):format(tostring(row[1].reason), i), function()
        assert.equal(row[3], V.ReasonText(row[1], row[2]))
      end)
    end

    -- { a row's why, the compare tooltip's line }
    local WHY = {
      { "set", "In the best set for your gold." },
      { "budget", "Fits your budget, but the set spends it on stronger buys." },
      { "over", "Costs more than your budget." },
      { "bag", "Already yours: equip it, it costs nothing." },
    }
    for _, row in ipairs(WHY) do
      it("says why a " .. row[1] .. " row is there", function()
        assert.equal(row[2], V.WhyText({ why = row[1] }))
      end)
    end

    it("carries the level a piece for later asks for, and says the set buys only what is worn now", function()
      local o = V.ChoiceOffer({ itemID = 1491, itemString = "item:1491", unit = 73498, gain = 11.6, later = 22 }, 100000)
      assert.equal(22, o.later)
      assert.is_nil(V.ChoiceOffer({ itemID = 1, itemString = "item:1", unit = 5 }, 100).later)
      local later = "For later: the set buys only what you can wear at your level."
      assert.equal(later, V.WhyText({ why = "alt", offer = o }))
      assert.equal(later, V.WhyText({ why = "over", offer = o }))
      assert.equal("Your choice for this slot.", V.WhyText({ why = "chosen", offer = o }))
      assert.equal("Another choice for this slot.", V.WhyText({ why = "alt", offer = { later = nil } }))
    end)
  end)

  describe("the list and the ticks", function()
    -- { name, list lines, bought, rows in order, the picks still missing, the list's lines no row holds }
    local CASES = {
      { "an empty list: nothing ticked, the set's rows starred, its three picks to add", {}, {},
        { "bag:106", "skeleton:3", "offer:101+star", "offer:102+star", "offer:103+dim", "offer:104+dim+over",
          "offer:105+star", "offer:105+dim" }, 3, {} },
      { "the list is the set: every set row ticked, nothing to add",
        { { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" } }, {},
        { "bag:106", "skeleton:3", "offer:101+tick+star", "offer:102+tick+star", "offer:103+dim",
          "offer:104+dim+over", "offer:105+tick+star", "offer:105+dim" }, 0, {} },
      { "a ring listed twice is on both fingers",
        { { i = 105, q = 2, ver = "0" } }, {},
        { "bag:106", "skeleton:3", "offer:101+star", "offer:102+star", "offer:103+dim", "offer:104+dim+over",
          "offer:105+tick+star", "offer:105+tick" }, 2, {} },
      { "extra and stale lines: a budget row ticked without a star, an old piece listed under the foot",
        { { i = 103, q = 1, ver = "0" }, { i = 555, q = 2 }, { i = 101, q = 1, ver = "7" } }, {},
        { "bag:106", "skeleton:3", "offer:101+star", "offer:102+star", "offer:103+tick", "offer:104+dim+over",
          "offer:105+star", "offer:105+dim" }, 3, { { itemID = 555, left = 2 }, { itemID = 101, left = 1, ver = "7" } } },
      { "a pick bought on the list is not asked for again",
        { { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" } }, { [101] = 1 },
        { "bag:106", "skeleton:3", "offer:101+star", "offer:102+tick+star", "offer:103+dim", "offer:104+dim+over",
          "offer:105+star", "offer:105+dim" }, 1, {} },
      { "a piece over the budget on the list is ticked, still over",
        { { i = 104, q = 1, ver = "0" } }, {},
        { "bag:106", "skeleton:3", "offer:101+star", "offer:102+star", "offer:103+dim", "offer:104+tick+over",
          "offer:105+star", "offer:105+dim" }, 3, {} },
    }
    for _, case in ipairs(CASES) do
      it(case[1], function()
        local v = V.Build(world(), { r = { source = "goldcap", model = DPS_MODEL, partial = true }, lines = case[2],
          bought = case[3], level = 21 })
        assert.same(case[4], kinds(v))
        assert.equal(case[5], v.plate.missing)
        assert.same(case[6], v.stale)
      end)
    end

    -- Answers come in while the player reads: what changes is on the rows, never their order.
    it("keeps the rows in the strip's order whatever an answer changes: values, ticks, picks", function()
      local function order(v)
        local out = {}
        for _, row in ipairs(v.rows) do out[#out + 1] = row.slot end
        return out
      end
      local first = order(V.Build(world(), { r = {}, lines = {}, bought = {} }))
      assert.same({ 9, 15, 5, 10, 8, 11, 12 }, first)
      local ov = world()
      for _, s in ipairs(ov.slots) do
        if s.offer then
          s.offer.perGold, s.offer.gain = 1 / s.offer.perGold, s.offer.gain * 3
          s.offer.why = s.offer.why == "set" and "budget" or "set"
        end
      end
      assert.same(first, order(V.Build(ov, { r = {}, lines = { { i = 103, q = 1, ver = "0" } }, bought = {} })))
    end)

    it("hands each row the piece the list writes: the lot's price as its unit", function()
      local v = V.Build(world(), { r = {}, lines = {}, bought = {} })
      local row = v.rows[2]
      assert.same({ itemID = 101, itemString = "item:101", link = row.offer.link, version = "0", unit = 1000,
        twoHand = false }, row.piece)
      assert.same({ itemID = 555, version = "7" }, V.LinePiece({ itemID = 555, left = 2, ver = "7" }))
      local list = GC.ForeverUpgrades.ListAdd({}, {}, row.piece)
      assert.same({ { i = 101, q = 1, ver = "0" } }, list)
      assert.equal(1050, GC.ForeverUpgrades.LineCap(row.piece))
    end)
  end)

  describe("the strip", function()
    -- { inventory slot, badge kind, badge text, dimmed, has a row }
    local CELLS = {
      { 1, nil, nil, false, false },               -- none
      { 3, "loading", "\226\128\166", true, true }, -- still weighed: a skeleton row
      { 15, "off", "+0.5", false, true },          -- the set's cloak, not on the list
      { 5, "on", "+0.8", false, true },            -- the set's chest, on the list
      { 9, "bags", "bags", false, true },
      { 6, "level", "lvl 22", false, false },
      { 8, nil, nil, false, true },                -- over the budget: its row, no badge
      { 13, nil, nil, true, false },               -- a trinket: not compared
      { 17, nil, nil, false, false },              -- under a two-hander
    }
    for _, cell in ipairs(CELLS) do
      it("marks slot " .. cell[1], function()
        local v = V.Build(world(), { r = { model = DPS_MODEL, partial = true }, lines = { { i = 102, q = 1, ver = "0" } },
          level = 21 })
        local found
        for _, c in ipairs(v.strip) do
          if c.slot == cell[1] then found = c end
        end
        assert.equal(cell[2], found.badge and found.badge.kind)
        assert.equal(cell[3], found.badge and found.badge.text)
        assert.equal(cell[4], found.dim)
        assert.equal(cell[5], found.row ~= nil)
        if found.row then assert.equal(cell[1], v.rows[found.row].slot) end
      end)
    end

    it("lays the slots out as the character sheet reads them, with each one's reason", function()
      local v = V.Build(world(), { r = {}, level = 20 })
      local order = {}
      for _, c in ipairs(v.strip) do order[#order + 1] = c.slot end
      assert.same({ 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }, order)
      assert.equal("Better ones need level 22: 2 levels to go.", v.strip[8].tip)
      assert.equal("You wear a two-hander, so the off hand stays empty.", v.strip[16].tip)
      assert.equal("Every upgrade here costs more than your budget: the cheapest is 18000c.", v.strip[10].tip)
      assert.equal("HeadSlot", v.strip[1].art)
      assert.equal("item:91", v.strip[1].worn)
    end)
  end)

  describe("the plate", function()
    it("adds up the set in the DPS model's figure, from the DPS the character does now", function()
      local v = V.Build(world(), { r = { source = "goldcap", model = DPS_MODEL } })
      assert.equal("ready", v.state)
      assert.equal("dps", v.figure.kind)
      local p = v.plate
      assert.same({ 3, 6500, 3500, false }, { p.count, p.cost, p.left, p.nothing })
      assert.near(1.7, p.gain, 1e-9)
      assert.equal(30, p.now)
      assert.near(31.7, p.after, 1e-9)
      assert.equal(6, p.pct)
    end)

    it("adds up the set in points without a figure, and says nothing of a DPS now", function()
      local v = V.Build(world(), { r = { model = { kind = "role", role = "healer", K = 0.2, weights = {} } } })
      assert.equal("points", v.figure.kind)
      assert.equal(17, v.plate.gain)
      assert.is_nil(v.plate.now)
      assert.is_nil(v.plate.pct)
    end)

    it("has nothing to say with no set, or an empty one", function()
      local ov = world()
      ov.set = nil
      assert.is_true(V.Build(ov, { r = {} }).plate.nothing)
      ov = overview({})
      assert.is_true(V.Build(ov, { r = {} }).plate.nothing)
    end)
  end)

  describe("the set's stats", function()
    -- What the character wears and what each item string gives, as the service's driver answers:
    -- the worn pieces of the world above are item:9<slot>.
    local AGI, STA, SPI, ARMOR, DPS = "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_SPIRIT_SHORT",
      "RESISTANCE0_NAME", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"
    local function gear(worn, stats)
      return { equipped = function(slot) return worn[slot] end, stats = function(link) return stats[link] end }
    end
    local function said(v)
      local out = {}
      for _, s in ipairs(v.plate.stats or {}) do out[#out + 1] = ("%s %d>%d %+d"):format(s.token, s.now, s.after, s.change) end
      return out
    end

    it("adds up everything worn now and with the set on, and the change between them", function()
      local v = V.Build(world(), { r = {}, gear = gear(
        { [15] = "item:915", [5] = "item:95", [11] = "item:911", [12] = "item:912", [13] = "item:913" },
        { ["item:915"] = { [AGI] = 2, [ARMOR] = 10 }, ["item:95"] = { [SPI] = 4, [ARMOR] = 40 }, ["item:911"] = { [STA] = 1 },
          ["item:912"] = { [STA] = 3 }, ["item:913"] = { [AGI] = 5 },
          ["item:101"] = { [AGI] = 6, [ARMOR] = 12 }, ["item:102"] = { [AGI] = 3, [STA] = 2, [ARMOR] = 38 },
          ["item:105"] = { [AGI] = 4 } }) })
      -- The cloak, the chest and the first ring are the set; the second ring and the trinket stay on.
      assert.same({ "AGI 7>18 +11", "STA 4>5 +1", "SPI 4>0 -4", "ARMOR 50>50 +0" }, said(v))
      assert.is_true(v.plate.stats[3].loss)
      assert.is_false(v.plate.stats[4].loss)
    end)

    it("counts the piece the list holds for a slot in GoldCap's pick's place", function()
      local ov = overview({ BACK = { offer = offer(101, 1000, 5, "set") } })
      local r = { slots = { { group = "BACK", alts = { { itemID = 201, itemString = "item:201", version = "0", unit = 900, gain = 4 } } } } }
      local g = gear({ [15] = "item:915" }, { ["item:915"] = { [AGI] = 1 }, ["item:101"] = { [AGI] = 6 },
        ["item:201"] = { [AGI] = 5 } })
      assert.same({ "AGI 1>6 +5" }, said(V.Build(ov, { r = r, gear = g })))
      assert.same({ "AGI 1>5 +4" }, said(V.Build(ov, { r = r, gear = g, lines = { { i = 201, q = 1, ver = "0" } } })))
    end)

    it("takes both hands off for a two-hander, and never adds up weapon damage", function()
      local ov = overview({ MAINHAND = { offer = offer(301, 1000, 5, "set", { twoHand = true }) } })
      local v = V.Build(ov, { r = {}, gear = gear({ [16] = "item:916", [17] = "item:917" },
        { ["item:916"] = { [AGI] = 2, [DPS] = 10 }, ["item:917"] = { [STA] = 3, [DPS] = 8 },
          ["item:301"] = { [AGI] = 9, [DPS] = 20 } }) })
      assert.same({ "AGI 2>9 +7", "STA 3>0 -3" }, said(v))
    end)

    it("says nothing while a piece has not answered, and names the items it waits on", function()
      local ov = overview({ BACK = { offer = offer(101, 1000, 5, "set") } })
      local v = V.Build(ov, { r = {}, gear = gear({ [15] = "item:915", [13] = "item:913" }, { ["item:915"] = { [AGI] = 1 } }) })
      assert.is_nil(v.plate.stats)
      assert.same({ [101] = true, [913] = true }, v.plate.statsWait)
    end)

    it("says nothing without a set or a client that answers for stats", function()
      assert.is_nil(V.Build(overview({}), { r = {}, gear = gear({}, {}) }).plate.stats)
      assert.is_nil(V.Build(world(), { r = {} }).plate.stats)
    end)
  end)

  describe("the spec", function()
    local COMBAT = { spec = "combat", points = { 0, 12, 0 }, name = "Combat", at = 2, answered = true,
      names = { "Assassination", "Combat", "Subtlety" }, icons = { 132292, 132090, 132320 } }
    local CASES = {
      { "the name and the points per tree", COMBAT, false, "Combat (0 / 12 / 0)" },
      { "the name alone where room is short", COMBAT, true, "Combat" },
      { "the name alone before the talents answer", { spec = "combat", name = "Combat", points = { 0, 0, 0 } }, false, "Combat" },
      { "GoldCap's own name without the client's", { spec = "fury", answered = true, points = {} }, false, "Fury" },
      { "nothing without a spec", nil, false, nil },
    }
    for _, case in ipairs(CASES) do
      it(case[1], function() assert.equal(case[4], V.SpecLine(case[2], case[3])) end)
    end

    it("lists the class's three trees in the talent frame's order, the spec's one marked", function()
      assert.same({
        { name = "Assassination", spent = 0, icon = 132292, on = false },
        { name = "Combat", spent = 12, icon = 132090, on = true },
        { name = "Subtlety", spent = 0, icon = 132320, on = false },
      }, V.Trees(COMBAT, "ROGUE"))
      assert.same({}, V.Trees(nil, "ROGUE"))
      assert.same({}, V.Trees(COMBAT, nil))
    end)
  end)

  describe("the state", function()
    -- { name, overview (nil: none yet), what the service says, state, notes }
    local CASES = {
      { "no scan", { slots = {}, loading = 0, noScan = true }, {}, "noScan", {} },
      { "no scan, from the service", nil, { noScan = true }, "noScan", {} },
      { "no stats call", nil, { noStats = true }, "noStats", {} },
      { "no weights", { slots = {}, loading = 0, noWeights = true }, {}, "noWeights", {} },
      { "no answer yet", nil, {}, "loading", {} },
      { "mid-job", "world", { partial = true }, "loading", {} },
      { "items left while it weighs", "loading 4", { working = true }, "loading", {} },
      { "items left while it will ask again", "loading 4", { polling = true }, "loading", {} },
      { "items left once it stopped asking", "loading 4", {}, "ready",
        { "Items still loading: 4. Open this again in a moment." } },
      { "a stale scan", "world", { stale = true }, "ready", { "Scan again to read each version's own stats." } },
      { "done", "world", {}, "ready", {} },
    }
    for _, case in ipairs(CASES) do
      it(case[1], function()
        local ov = case[2]
        if ov == "world" then ov = world() elseif ov == "loading 4" then ov = world(); ov.loading = 4 end
        local v = V.Build(ov, { r = case[3] })
        assert.equal(case[4], v.state)
        assert.same(case[5], v.notes)
      end)
    end

    it("counts the slots weighed while it weighs, and the scan's items", function()
      local v = V.Build(world(), { r = { partial = true } })
      assert.same({ done = 14, total = 15, items = 3703 }, v.progress)
      -- A skeleton for each slot still weighed, only while it weighs, in the slot's own place.
      assert.equal("skeleton", v.rows[2].kind)
      assert.equal(3, v.rows[2].slot)
      v = V.Build(world(), { r = {} })
      for _, row in ipairs(v.rows) do assert.are_not.equal("skeleton", row.kind) end
    end)
  end)

  -- A slot's other choices (the engine's answer: r.slots' best and alts, r.set.picks) under an opened
  -- row, and the player's own choice for a slot.
  describe("the choices", function()
    -- A candidate as the engine publishes one: the lot's price as its unit.
    local function cand(id, unit, gain, inSet)
      return { group = "BACK", itemID = id, itemString = "item:" .. id, link = "|Hitem:" .. id .. "|h[Item " .. id .. "]|h",
        unit = unit, gain = gain, diffs = { ITEM_MOD_AGILITY_SHORT = gain }, dps = gain / 10, version = "0",
        twoHand = false, inSet = inSet }
    end
    -- The cloak's slot: the set's pick (101) its strongest, `n` cheaper choices beside it.
    local function answer(n)
      local alts = {}
      for i = 1, n do alts[i] = cand(110 + i, 1000 - i * 50, 5 - i * 0.5) end
      local pick = cand(101, 1000, 5, true)
      return { source = "goldcap", model = DPS_MODEL, slots = { { group = "BACK", best = pick, alts = alts, invSlot = 15 } },
        set = { picks = { BACK = pick } } }
    end
    -- An open group, top to bottom: "head:<slot>", each option as "<id>" with "*" for GoldCap's pick,
    -- "!" over the budget, "(o)" filled, then "done".
    local function groupRows(v)
      local out = {}
      for _, row in ipairs(v.rows) do
        if row.inGroup then
          if row.kind == "head" then out[#out + 1] = "head:" .. row.slot
          elseif row.kind == "done" then out[#out + 1] = "done"
          else
            out[#out + 1] = ("%d%s%s%s"):format(row.offer.itemID, row.star and "*" or "", row.over and "!" or "",
              row.ticked and "(o)" or "")
          end
        end
      end
      return out
    end

    it("opens a slot as a group in its row's place: a head that is no option, every piece as an equal option, the pick first", function()
      local v = V.Build(world(), { r = answer(3), lines = {}, bought = {}, open = 15 })
      assert.same({ "bag:106", "head:15", "option:101+star", "option:111", "option:112", "option:113", "done:15",
        "offer:102+star", "offer:103+dim", "offer:104+dim+over", "offer:105+star", "offer:105+dim" }, kinds(v))
      local head = v.rows[2]
      assert.equal("INVTYPE_BACK", head.labelKey)
      assert.is_nil(head.offer)                                     -- the slot, not a piece
      assert.is_nil(head.piece)
      assert.equal("item:915", head.worn)
      assert.same({ slot = 15, first = 2, last = 7 }, v.open)
      local o = v.rows[4]
      assert.same({ itemID = 111, itemString = "item:111", link = o.offer.link, version = "0", unit = 950, twoHand = false },
        o.piece)
      assert.equal("alt", o.why)
      assert.equal(0.45, o.figure)
      assert.equal("set", v.rows[3].why)
      -- Every row outside the group fades; none in it.
      for _, row in ipairs(v.rows) do assert.equal(not row.inGroup, row.faded == true) end
      -- The strip still finds the slot's row: the head, its badge from the slot's piece.
      for _, cell in ipairs(v.strip) do
        if cell.slot == 15 then
          assert.equal(2, cell.row)
          assert.equal("off", cell.badge.kind)
        end
        if cell.slot == 5 then assert.equal("offer", v.rows[cell.row].kind); assert.equal(102, v.rows[cell.row].offer.itemID) end
      end
      -- Shut: the row, no group, nothing faded.
      local shut = V.Build(world(), { r = answer(3), lines = {}, bought = {} })
      assert.same({}, groupRows(shut))
      assert.is_nil(shut.open)
      for _, row in ipairs(shut.rows) do assert.is_nil(row.faded) end
    end)

    it("orders the options by what they add after the pick, ties to the lower price, and lists them all", function()
      local r = answer(7)
      r.slots[1].alts[3].gain, r.slots[1].alts[3].dps = 4.5, 0.45   -- 113 level with 111, and cheaper
      assert.same({ "head:15", "101*", "113", "111", "112", "114", "115", "116", "117", "done" },
        groupRows(V.Build(world(), { r = r, lines = {}, bought = {}, open = 15 })))
    end)

    it("opens no group for a row without other choices, nor for a bag piece's slot", function()
      local v = V.Build(world(), { r = answer(0), lines = {}, bought = {}, open = 15 })
      assert.same({}, groupRows(v))
      assert.is_nil(v.open)
      v = V.Build(world(), { r = answer(3), lines = {}, bought = {}, open = 9 })   -- the wrist: in the bags
      assert.same({}, groupRows(v))
      assert.equal(0, v.rows[1].others or 0)
    end)

    it("counts a row's other choices shut as open, beside the piece it shows; none for a slot without", function()
      local shut = V.Build(world(), { r = answer(3), lines = {}, bought = {} })
      assert.is_nil(shut.rows[2].open)
      assert.equal(3, shut.rows[2].others)
      assert.equal(0, shut.rows[3].others or 0)                     -- the chest: the engine gave it nothing
      assert.equal(0, V.Build(world(), { r = answer(0), lines = {}, bought = {} }).rows[2].others)
    end)

    -- A ring fills either finger: each finger's row holds one unit of what the list buys.
    it("gives each finger its own unit: the set's ring on one, the player's other ring on the other", function()
      local band = { group = "FINGER2", itemID = 105, itemString = "item:105", link = "|Hitem:105|h[Item 105]|h",
        unit = 1500, gain = 4, version = "0", twoHand = false }
      local other = { group = "FINGER2", itemID = 121, itemString = "item:121", link = "|Hitem:121|h[Item 121]|h",
        unit = 1200, gain = 3, version = "0", twoHand = false }
      local r = { source = "goldcap", model = DPS_MODEL,
        slots = { { group = "FINGER2", best = band, alts = { other }, invSlot = 12 } } }
      local v = V.Build(world(), { r = r, lines = { { i = 105, q = 1, ver = "0" }, { i = 121, q = 1, ver = "0" } },
        bought = {} })
      local k = kinds(v)
      assert.same({ "offer:105+tick+star", "offer:121+tick" }, { k[#k - 1], k[#k] })
      assert.same({}, v.stale)
    end)

    -- A list line says no slot: a ring both fingers offer goes to the finger the player picked it
    -- for (opts.chosen), else to the first in the strip's order.
    it("hands a piece two slots offer to the slot the player chose it for", function()
      local other = function(group)
        return { group = group, itemID = 121, itemString = "item:121", link = "|Hitem:121|h[Item 121]|h", unit = 1200,
          gain = 3, version = "0", twoHand = false }
      end
      local band = function(group)
        return { group = group, itemID = 105, itemString = "item:105", link = "|Hitem:105|h[Item 105]|h", unit = 1500,
          gain = 4, version = "0", twoHand = false }
      end
      local r = { source = "goldcap", model = DPS_MODEL, slots = {
        { group = "FINGER1", best = band("FINGER1"), alts = { other("FINGER1") }, invSlot = 11 },
        { group = "FINGER2", best = band("FINGER2"), alts = { other("FINGER2") }, invSlot = 12 } } }
      local lines = { { i = 121, q = 1, ver = "0" } }
      local first = V.Build(world(), { r = r, lines = lines, bought = {} })
      assert.equal(121, first.bySlot[11].offer.itemID)
      assert.equal(105, first.bySlot[12].offer.itemID)
      local v = V.Build(world(), { r = r, lines = lines, bought = {}, chosen = { [12] = "item:121" } })
      assert.equal(105, v.bySlot[11].offer.itemID)
      assert.is_nil(v.bySlot[11].ticked)
      assert.equal(121, v.bySlot[12].offer.itemID)
      assert.is_true(v.bySlot[12].ticked)
      assert.is_true(v.bySlot[12].yours)
    end)

    it("shows the player's choice on the slot's row as theirs, fills it in the group, and Add counts the slot done", function()
      local lines = { { i = 112, q = 1, ver = "0" } }
      local shut = V.Build(world(), { r = answer(3), lines = lines, bought = {} })
      local back = shut.rows[2]
      assert.equal(112, back.offer.itemID)
      assert.is_true(back.ticked)
      assert.is_false(back.star)
      assert.is_true(back.yours)
      assert.equal("chosen", back.why)
      assert.equal("Your choice for this slot.", V.WhyText(back))
      assert.is_nil(shut.rows[3].yours)                             -- GoldCap's own pick: not "yours"
      local v = V.Build(world(), { r = answer(3), lines = lines, bought = {}, open = 15 })
      assert.same({ "head:15", "101*", "111", "112(o)", "113", "done" }, groupRows(v))
      assert.equal("chosen", v.rows[5].why)
      -- The set's three picks still count, the cloak's slot done: two left to add; open or shut alike.
      for _, b in ipairs({ shut, v }) do
        assert.equal(3, b.plate.count)
        assert.equal(2, b.plate.missing)
        assert.equal(1, b.plate.held)                               -- one slot already on the list
        assert.equal(900, b.plate.heldCost)                         -- the player's cloak
        assert.same({}, b.stale)
        assert.equal(112, b.bySlot[15].offer.itemID)
      end
      assert.same(shut.plate, v.plate)
      for i, cell in ipairs(shut.strip) do assert.same(cell.badge, v.strip[i].badge) end
      -- The plate adds up what the list makes: the player's cloak (900, 0.4 DPS) in GoldCap's
      -- (1000, 0.5) place, beside the chest and the ring; the set is the player's now.
      assert.same({ 6400, 3600, true }, { shut.plate.cost, shut.plate.left, shut.plate.yours })
      assert.near(1.6, shut.plate.gain, 1e-9)
      local own = V.Build(world(), { r = answer(3), lines = {}, bought = {} }).plate
      assert.same({ 3, 6500, 3500 }, { own.count, own.cost, own.left })
      assert.is_nil(own.yours)
    end)

    it("adds a slot's piece the list holds beyond GoldCap's set, and goes below nothing left over the budget", function()
      -- The gloves the budget buys alone, on the list: a fourth piece, the set the player's.
      local gloves = V.Build(world(), { r = answer(0), lines = { { i = 103, q = 1, ver = "0" } }, bought = {} }).plate
      assert.same({ 4, 8500, 1500, true, 1, 2000 },
        { gloves.count, gloves.cost, gloves.left, gloves.yours, gloves.held, gloves.heldCost })
      assert.near(2.0, gloves.gain, 1e-9)
      -- A dearer budget: the gloves now make the set cost more than it may spend.
      local ov = world()
      ov.budget = 8000
      local over = V.Build(ov, { r = answer(0), lines = { { i = 103, q = 1, ver = "0" } }, bought = {} }).plate
      assert.equal(-500, over.left)
    end)
  end)

  -- Where the hover's tooltips stand: a 1600 px screen, the window between `left` and `right`, the
  -- hovered row at 500..470 px, the card 260 x 200 or the piece 300 x 400 and the worn 300 x 380.
  describe("the hover's place", function()
    local function g(left, right, widths, heights, extra)
      local t = { screen = 1600, left = left, right = right, main = left + 200, top = 500, bottom = 470,
        widths = widths, heights = heights, gap = 8 }
      for k, v in pairs(extra or {}) do t[k] = v end
      return t
    end
    local CARD, PAIR = { 260 }, { 300, 300 }
    local CARD_H, PAIR_H = { 200 }, { 400, 380 }
    local CASES = {
      { "the card right of a window on the left", g(100, 820, CARD, CARD_H), "right" },
      { "the card left of a window on the right", g(1000, 1580, CARD, CARD_H), "left" },
      { "the pair side by side right, where it fits", g(100, 820, PAIR, PAIR_H), "right" },
      { "the pair side by side left, where only that side holds it", g(950, 1580, PAIR, PAIR_H), "left" },
      { "the pair stacked on the roomier side, where neither holds it side by side", g(500, 1220, PAIR, PAIR_H), "stackLeft" },
      { "...the right one when it has more room", g(300, 1020, PAIR, PAIR_H), "stackRight" },
      { "over the window when no side holds even one", g(150, 1450, PAIR, PAIR_H), "over" },
    }
    for _, case in ipairs(CASES) do
      it("puts " .. case[1], function()
        assert.equal(case[3], (V.Place(case[2])))
      end)
    end

    it("puts it over the window under the row when the screen has room below, else over the row", function()
      local mode, top = V.Place(g(150, 1450, CARD, CARD_H))
      assert.equal("over", mode)
      assert.equal(470 - 8, top)                                  -- 200 tall fits in the 462 under the row
      mode, top = V.Place(g(150, 1450, PAIR, PAIR_H))
      assert.equal("over", mode)
      assert.equal(500 + 8 + 780, top)                            -- 780 tall does not: over the row
    end)
  end)
end)
