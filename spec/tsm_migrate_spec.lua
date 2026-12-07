local helper = require("spec.spec_helper")

-- Core/TsmMigrate.lua: TSM's groups, items and operations in, BUY lists and a selling-rule snapshot
-- out. The fixtures have the shape TSM 4.15.10 saves: the root group runs "#Default" for Shopping,
-- Sniper, Auctioning and Crafting and nothing for the other modules (GroupOperation.lua's
-- SanitizeGroups), and a group that does not override holds a copy of its parent's list.
describe("TsmMigrate", function()
  local M

  before_each(function()
    local GC = helper.loadModule("Core/ListStrings.lua")
    helper.loadModule("Core/TsmMigrate.lua", GC)
    M = GC.TsmMigrate
  end)

  local DEFAULT_MIN = "check(first(crafting,dbmarket,dbregionmarketavg),max(0.25*avg(crafting,dbmarket,dbregionmarketavg),1.5*vendorsell))"
  local DEFAULT_SNIPE = "max(vendorsell, ifgt(DBRegionMarketAvg, 250000g, 0.8, 0.05) * DBRegionMarketAvg)"

  local function op(fields)
    fields.ignorePlayer = fields.ignorePlayer or {}
    fields.ignoreFactionrealm = fields.ignoreFactionrealm or {}
    fields.relationships = fields.relationships or {}
    return fields
  end

  -- A group that runs its parent's operations, as TSM saves one: a copy of the list, no override.
  local function inherits()
    return { Auctioning = { "#Default" }, Shopping = { "#Default" }, Sniper = { "#Default" }, Crafting = { "#Default" },
      Mailing = {}, Vendoring = {}, Warehousing = {} }
  end

  local function tsm()
    return {
      groups = {
        [""] = { Auctioning = { "#Default", override = true }, Shopping = { "#Default", override = true },
          Sniper = { "#Default", override = true }, Crafting = { "#Default", override = true },
          Mailing = { override = true }, Vendoring = { override = true }, Warehousing = { override = true } },
        ["Herbs"] = inherits(),
        ["Herbs`Midnight"] = inherits(),
        ["Gear"] = inherits(),
      },
      items = {
        ["i:2589"] = "Herbs",
        ["i:2592"] = "Herbs",
        ["i:236761"] = "Herbs`Midnight",
        ["i:190395::i610"] = "Gear",
      },
      operations = {
        Auctioning = { ["#Default"] = op({ duration = 2, postCap = "5", keepQuantity = "0", minPrice = DEFAULT_MIN }) },
        Shopping = { ["#Default"] = op({ restockQuantity = "0", maxPrice = "dbmarket" }) },
        Sniper = { ["#Default"] = op({ belowPrice = DEFAULT_SNIPE }) },
        Crafting = { ["#Default"] = op({ minRestock = "1", maxRestock = "3" }) },
        Mailing = {}, Vendoring = {}, Warehousing = {},
      },
    }
  end

  -- TSM's value of a custom string for an item, from a table: prices[expr][itemString], or a value
  -- for every item. Counts the calls.
  local function evaluator(prices)
    local calls = {}
    local eval = function(expr, itemString)
      calls[#calls + 1] = expr .. "|" .. itemString
      local byItem = prices[expr]
      if type(byItem) == "table" then return byItem[itemString] end
      return byItem
    end
    return eval, calls
  end

  local function runAll(plan, eval)
    local job = M.NewJob(plan, eval)
    assert.is_true(job:Step())
    return job:Result()
  end

  describe("a group's operations", function()
    it("are its parent's, up to the root, unless it overrides them", function()
      local groups = {
        [""] = { Shopping = { "Root", override = true } },
        ["A"] = { Shopping = { "Root" } },
        ["A`B"] = { Shopping = { "Own", override = true } },
        ["A`B`C"] = { Shopping = {} },
        ["A`D"] = {},
      }
      local cases = {
        { "A", { "Root" } }, { "A`B", { "Own" } }, { "A`B`C", { "Own" } }, { "A`D", { "Root" } },
        { "A`Gone`E", { "Root" } }, { "", { "Root" } },
      }
      for _, case in ipairs(cases) do
        assert.same(case[2], M.GroupOperations(groups, case[1], "Shopping"), case[1])
      end
    end)

    it("are none when the group overrides with an empty list, or there is no root", function()
      assert.same({}, M.GroupOperations({ [""] = { Sniper = { "#Default", override = true } },
        ["A"] = { Sniper = { override = true } } }, "A", "Sniper"))
      assert.same({}, M.GroupOperations({ ["A"] = { Sniper = { "X" } } }, "A", "Sniper"))
    end)

    it("leave out one switched off for this character or this faction and realm", function()
      local snap = tsm()
      snap.operations.Shopping.Mine = op({ maxPrice = "50% dbmarket", ignorePlayer = { ["Al - Horde - Ravencrest"] = true } })
      snap.operations.Shopping.Realm = op({ maxPrice = "60% dbmarket", ignoreFactionrealm = { ["Horde - Ravencrest"] = true } })
      snap.groups.Herbs.Shopping = { "Mine", "Realm", "#Default", override = true }
      snap.who = { char = "Al - Horde - Ravencrest", factionrealm = "Horde - Ravencrest" }
      local names = {}
      for _, usable in ipairs(M.Usable(snap, "Herbs", "Shopping")) do names[#names + 1] = usable.name end
      assert.same({ "#Default" }, names)
      snap.who = nil
      assert.equal(3, #M.Usable(snap, "Herbs", "Shopping"))
    end)

    it("leave out a name with no operation behind it", function()
      local snap = tsm()
      snap.groups.Herbs.Shopping = { "Deleted", "#Default", override = true }
      local usable = M.Usable(snap, "Herbs", "Shopping")
      assert.equal(1, #usable)
      assert.equal("#Default", usable[1].name)
    end)
  end)

  describe("a price written simply", function()
    local cases = {
      { "80% dbmarket", 80, "dbmarket" }, { "80%DBMarket", 80, "dbmarket" }, { " 72.5 %  dbminbuyout ", 72.5, "dbminbuyout" },
      { "0.8 * dbmarket", 80, "dbmarket" }, { "dbmarket*0.75", 75, "dbmarket" }, { ".5*DBRegionMarketAvg", 50, "dbregionmarketavg" },
      { "DBRegionMarketAvg", 100, "dbregionmarketavg" }, { "120% crafting", 120, "crafting" },
    }
    for _, case in ipairs(cases) do
      it(("reads %q as %s%% of %s"):format(case[1], case[2], case[3]), function()
        local pct, source = M.PercentOf(case[1])
        assert.equal(case[2], pct)
        assert.equal(case[3], source)
      end)
    end
    for _, text in ipairs({ "100g", "0% dbmarket", "80% dbmarket + 1g", DEFAULT_MIN, "", "max(dbmarket, 1g)" }) do
      it(("does not read %q"):format(text), function()
        assert.is_nil(M.PercentOf(text))
      end)
    end
  end)

  describe("a whole number", function()
    it("is read as written, and a formula is not one", function()
      assert.equal(5, M.Whole("5"))
      assert.equal(10, M.Whole(" 10 "))
      assert.equal(0, M.Whole("0"))
      assert.equal(3, M.Whole(3))
      assert.is_nil(M.Whole("2.5"))
      assert.is_nil(M.Whole("min(5, 2)"))
      assert.is_nil(M.Whole(nil))
    end)
  end)

  describe("the selling rule", function()
    local function rule(fields, name)
      local ops = { [name or "Sell"] = op(fields) }
      return M.SellRule({ name = name or "Sell", settings = ops[name or "Sell"], ops = ops })
    end

    it("takes the duration index, also from the hours TSM once saved", function()
      for _, case in ipairs({ { 1, 1 }, { 2, 2 }, { 3, 3 }, { 12, 1 }, { 24, 2 }, { 48, 3 } }) do
        assert.equal(case[2], (rule({ duration = case[1] })).d, case[1])
      end
      assert.is_nil((rule({ duration = 7 })).d)
    end)

    it("posts one at a time when the post cap is one, and keeps the cap", function()
      assert.same({ op = "Sell", d = 3, pc = 1, q = 1, fp = 90, fs = "dbmarket" },
        (rule({ duration = 3, postCap = "1", keepQuantity = "0", minPrice = "90% dbmarket" })))
      assert.same({ op = "Sell", d = 2, pc = 5, keep = 2 }, (rule({ duration = 2, postCap = "5", keepQuantity = "2" })))
    end)

    it("names what it could not carry", function()
      local r, skip = rule({ duration = 2, postCap = "min(5, dbmarket)", keepQuantity = "first(2, 3)", minPrice = DEFAULT_MIN })
      assert.same({ op = "Sell", d = 2 }, r)
      assert.same({ "post_cap", "keep", "min_price" }, skip)
    end)

    it("reads a setting through the operation it is linked to, to the end of the chain", function()
      local ops = {
        A = op({ duration = 1, minPrice = "10% dbmarket", relationships = { minPrice = "B", duration = "Gone" } }),
        B = op({ minPrice = "20% dbmarket", relationships = { minPrice = "C" } }),
        C = op({ minPrice = "30% dbmarket" }),
      }
      local r = M.SellRule({ name = "A", settings = ops.A, ops = ops })
      assert.equal(30, r.fp)
      assert.equal(1, r.d)
    end)

    it("stops at a loop of links", function()
      local ops = {
        A = op({ minPrice = "10% dbmarket", relationships = { minPrice = "B" } }),
        B = op({ minPrice = "20% dbmarket", relationships = { minPrice = "A" } }),
      }
      assert.equal(20, (M.SellRule({ name = "A", settings = ops.A, ops = ops })).fp)
    end)
  end)

  describe("the plan", function()
    it("lists each group with items, parents first, named after its path", function()
      local plan = M.Plan(tsm())
      local seen = {}
      for _, group in ipairs(plan.groups) do seen[#seen + 1] = group.path .. "=" .. group.name end
      assert.same({ "Gear=Gear", "Herbs=Herbs", "Herbs`Midnight=Herbs: Midnight" }, seen)
      assert.same({ 2589, 2592 }, { plan.groups[2].items[1].id, plan.groups[2].items[2].id })
      assert.equal(610, plan.groups[1].items[1].minIlvl)
    end)

    it("counts groups, items and the operations they run, and what stays behind", function()
      local counts = M.Plan(tsm()).counts
      assert.equal(3, counts.groups)
      assert.equal(4, counts.items)
      -- Auctioning, Shopping, Sniper and Crafting "#Default".
      assert.equal(4, counts.operations)
      assert.same({ { module = "Crafting", count = 1 } }, counts.modules)
      -- The default minimum price is a formula.
      assert.equal(1, counts.floors)
      assert.equal(0, counts.pets)
      assert.equal(2, counts.notMoved)
    end)

    it("counts pets and item strings it cannot read, and passes over items of no group", function()
      local snap = tsm()
      snap.items["p:2:i25"] = "Herbs"
      snap.items["p:3:25:3"] = "Pets"
      snap.groups.Pets = inherits()
      snap.items["x:1"] = "Herbs"
      snap.items["i:7"] = ""
      snap.items["i:8"] = "Gone"
      local plan = M.Plan(snap)
      assert.equal(2, plan.counts.pets)
      assert.equal(1, plan.counts.unreadable)
      assert.equal(3, plan.counts.groups)
      assert.equal(4, plan.counts.items)
      assert.equal(1, plan.groups[2].pets)
      assert.equal(5, plan.counts.notMoved)
    end)

    it("makes one item of the variants TSM keeps of it, at the lowest level", function()
      local snap = tsm()
      snap.items["i:190395::i620"] = "Gear"
      snap.items["i:190395::i600"] = "Gear"
      local item = M.Plan(snap).groups[1].items[1]
      assert.equal(600, item.minIlvl)
      assert.same({ "i:190395::i600", "i:190395::i610", "i:190395::i620" }, item.strings)
      snap.items["i:190395"] = "Gear"
      assert.is_nil(M.Plan(snap).groups[1].items[1].minIlvl)
    end)

    it("keeps the first Auctioning operation and counts the others as not moved", function()
      local snap = tsm()
      snap.operations.Auctioning.Fast = op({ duration = 1, postCap = "1", minPrice = "70% dbmarket" })
      snap.groups.Herbs.Auctioning = { "Fast", "#Default", override = true }
      local plan = M.Plan(snap)
      local herbs = plan.groups[2]
      assert.same({ op = "Fast", d = 1, pc = 1, q = 1, fp = 70, fs = "dbmarket" }, herbs.sell)
      assert.same({ "more_auctioning", "crafting" }, herbs.skip)
      assert.equal(1, plan.counts.extraAuctioning)
    end)

    it("names a module it does not carry on each group that runs it", function()
      local snap = tsm()
      snap.operations.Mailing.Alt = op({ target = "Alt" })
      snap.groups.Gear.Mailing = { "Alt", override = true }
      local plan = M.Plan(snap)
      assert.same({ "min_price", "crafting", "mailing" }, plan.groups[1].skip)
      assert.same({ { module = "Crafting", count = 1 }, { module = "Mailing", count = 1 } }, plan.counts.modules)
    end)
  end)

  describe("the BUY lines", function()
    it("take the restock quantity and the max price of each item", function()
      local snap = tsm()
      snap.operations.Shopping.Stock = op({ restockQuantity = "20", maxPrice = "80% dbmarket" })
      snap.groups.Herbs.Shopping = { "Stock", override = true }
      local eval, calls = evaluator({ ["80% dbmarket"] = { ["i:2589"] = 1200, ["i:2592"] = 340.6, ["i:236761"] = 7200 },
        dbmarket = { ["i:190395::i610"] = 9000 } })
      local result = runAll(M.Plan(snap), eval)
      assert.same({ path = "Herbs", name = "Herbs", lines = { { i = 2589, q = 20, cc = 1200 }, { i = 2592, q = 20, cc = 340 } } },
        result.lists[2])
      -- The subgroup does not override, so it runs its parent's operation, not the root's.
      assert.same({ { i = 236761, q = 20, cc = 7200 } }, result.lists[3].lines)
      assert.same({ { i = 190395, q = 1, cc = 9000, minIlvl = 610 } }, result.lists[1].lines)
      -- A written number is never sent to TSM.
      for _, call in ipairs(calls) do assert.is_nil(call:find("^20|")) end
    end)

    it("asks TSM for a restock quantity that is a formula, and buys one when it has none", function()
      local snap = tsm()
      snap.operations.Shopping.Stock = op({ restockQuantity = "min(50, 10)", maxPrice = "dbmarket" })
      snap.groups.Herbs.Shopping = { "Stock", override = true }
      local eval = evaluator({ ["min(50, 10)"] = { ["i:2589"] = 10 }, dbmarket = 100 })
      local lines = runAll(M.Plan(snap), eval).lists[2].lines
      assert.same({ { i = 2589, q = 10, cc = 100 }, { i = 2592, q = 1, cc = 100 } }, lines)
    end)

    -- Without TSM's price data its default Sniper price is the vendor price (max() skips the missing
    -- source): a Shopping price with no value must not fall back to it.
    it("leaves an item whose Shopping price has no value without a ceiling, never on the Sniper price", function()
      local eval, calls = evaluator({ dbmarket = { ["i:2589"] = 500 }, [DEFAULT_SNIPE] = 7 })
      local result = runAll(M.Plan(tsm()), eval)
      assert.same({ { i = 2589, q = 1, cc = 500 }, { i = 2592, q = 1 } }, result.lists[2].lines)
      assert.same({ { i = 236761, q = 1 } }, result.lists[3].lines)
      assert.equal(3, result.noPrice)
      for _, call in ipairs(calls) do assert.is_nil(call:find(DEFAULT_SNIPE, 1, true)) end
    end)

    it("takes the Sniper price for a group with no Shopping operation", function()
      local snap = tsm()
      snap.groups.Herbs.Shopping = { override = true }
      local eval = evaluator({ dbmarket = 500, [DEFAULT_SNIPE] = { ["i:2589"] = 50 } })
      local result = runAll(M.Plan(snap), eval)
      assert.same({ { i = 2589, q = 1, cc = 50 }, { i = 2592, q = 1 } }, result.lists[2].lines)
      -- Its subgroup runs the same (no Shopping), the other group the root's Shopping.
      assert.same({ { i = 236761, q = 1 } }, result.lists[3].lines)
      assert.same({ { i = 190395, q = 1, cc = 500, minIlvl = 610 } }, result.lists[1].lines)
    end)

    it("never makes a ceiling of nothing", function()
      local eval = evaluator({ dbmarket = 0, [DEFAULT_SNIPE] = 0.4 })
      local result = runAll(M.Plan(tsm()), eval)
      for _, list in ipairs(result.lists) do
        for _, line in ipairs(list.lines) do assert.is_nil(line.cc) end
      end
      assert.equal(4, result.noPrice)
    end)

    it("makes a list of a group with no Shopping or Sniper operation, one of each item, without a ceiling", function()
      local snap = tsm()
      snap.groups.Herbs.Shopping = { override = true }
      snap.groups.Herbs.Sniper = { override = true }
      local eval, calls = evaluator({ dbmarket = 100 })
      local result = runAll(M.Plan(snap), eval)
      assert.same({ { i = 2589, q = 1 }, { i = 2592, q = 1 } }, result.lists[2].lines)
      for _, call in ipairs(calls) do assert.is_nil(call:find("i:25[89][92]$")) end
    end)

    it("buys the most any variant restocks to, at the lowest price any variant has", function()
      local snap = tsm()
      snap.items["i:190395::i620"] = "Gear"
      snap.operations.Shopping.Gear = op({ restockQuantity = "lvl", maxPrice = "dbmarket" })
      snap.groups.Gear.Shopping = { "Gear", override = true }
      local eval = evaluator({ lvl = { ["i:190395::i610"] = 2, ["i:190395::i620"] = 1 },
        dbmarket = { ["i:190395::i610"] = 9000, ["i:190395::i620"] = 12000 } })
      assert.same({ { i = 190395, q = 2, cc = 9000, minIlvl = 610 } }, runAll(M.Plan(snap), eval).lists[1].lines)
    end)

    it("caps a restock quantity at TSM's own most", function()
      local snap = tsm()
      snap.operations.Shopping.Stock = op({ restockQuantity = "999999", maxPrice = "dbmarket" })
      snap.groups.Gear.Shopping = { "Stock", override = true }
      assert.equal(50000, runAll(M.Plan(snap), evaluator({ dbmarket = 1 })).lists[1].lines[1].q)
    end)
  end)

  -- WoW: Forever: TSM keeps a random-suffix green in a group, in its "specific" mode, as
  -- `i:<id>::1:<bonus id>` (Core/ListStrings.lua's header). With keepVersions (Services/TsmMove.lua
  -- asks the BUY tab, which says yes on WoW: Forever alone) the line buys those suffixes alone.
  describe("the random suffixes of a green, with versions kept", function()
    local GC
    before_each(function()
      GC = helper.loadModule("Core/ListStrings.lua")
      helper.loadModule("Core/AppRuns.lua", GC)
      helper.loadModule("Core/TsmMigrate.lua", GC)
      M = GC.TsmMigrate
    end)

    local function greens(keep)
      local snap = tsm()
      snap.groups.Greens = inherits()
      snap.groups["Greens`Shields"] = inherits()
      snap.items["i:10164::1:12753"] = "Greens"
      snap.items["i:10164::1:12722"] = "Greens"
      snap.items["i:2140::1:12728"] = "Greens"
      snap.items["i:2140"] = "Greens"
      snap.items["i:15210::1:12729"] = "Greens`Shields"
      snap.keepVersions = keep
      return snap
    end

    local function listOf(result, path)
      for _, list in ipairs(result.lists) do if list.path == path then return list end end
    end

    it("makes one line per item that buys the suffixes the group keeps, and any when it keeps the item itself", function()
      local snap = greens(true)
      snap.operations.Shopping.Stock = op({ restockQuantity = "n", maxPrice = "dbmarket" })
      snap.groups.Greens.Shopping = { "Stock", override = true }
      local eval = evaluator({ n = { ["i:10164::1:12753"] = 2, ["i:10164::1:12722"] = 3, ["i:2140"] = 1, ["i:2140::1:12728"] = 1 },
        dbmarket = { ["i:10164::1:12753"] = 9000, ["i:10164::1:12722"] = 7000, ["i:2140"] = 500, ["i:2140::1:12728"] = 800 } })
      local plan = M.Plan(snap)
      local result = runAll(plan, eval)
      -- The largest restock over the item's strings, the lowest price, and both suffixes.
      assert.same({ { i = 2140, q = 1, cc = 500 }, { i = 10164, q = 3, cc = 7000, ver = "12722,12753" } },
        listOf(result, "Greens").lines)
      assert.same({ { i = 15210, q = 1, cc = nil, ver = "12729" } }, listOf(result, "Greens`Shields").lines)
      -- The plan says the same, item by item, and what goldcap.gg keeps is the item, as before.
      assert.equal("12722,12753", plan.groups[2].items[2].ver)
      local snapshot = M.Snapshot(plan, {})
      assert.equal("2140,10164", snapshot.groups[2].items)
    end)

    it("reads every string as the item itself without versions kept, as before", function()
      for _, keep in ipairs({ false, nil }) do
        local result = runAll(M.Plan(greens(keep)), evaluator({}))
        assert.same({ { i = 2140, q = 1 }, { i = 10164, q = 1 } }, listOf(result, "Greens").lines)
        assert.same({ { i = 15210, q = 1 } }, listOf(result, "Greens`Shields").lines)
      end
    end)

    it("never keeps more versions than a line holds, the same ones on every move", function()
      local snap = tsm()
      snap.groups.Greens = inherits()
      for n = 1, 30 do snap.items["i:2140::1:" .. (12700 + n)] = "Greens" end
      snap.keepVersions = true
      local first = runAll(M.Plan(snap), evaluator({})).lists[2].lines[1].ver
      assert.is_true(#first <= 160)
      assert.equal("12701", first:match("^(%d+)"))
      assert.equal(first, runAll(M.Plan(snap), evaluator({})).lists[2].lines[1].ver)
    end)
  end)

  describe("working a few items at a time", function()
    it("does at most as many items as asked, and the same lines as all at once", function()
      local eval = evaluator({ dbmarket = 100 })
      local job = M.NewJob(M.Plan(tsm()), eval)
      assert.is_false(job:Step(1))
      assert.equal(1, job.done)
      assert.is_false(job:Step(2))
      assert.is_true(job:Step(5))
      assert.same(runAll(M.Plan(tsm()), eval), job:Result())
    end)

    it("stops once its time is spent, after one item at the least", function()
      local now = 0
      local eval = function() now = now + 3; return 100 end
      local job = M.NewJob(M.Plan(tsm()), eval, function() return now end)
      -- Each item costs one evaluation here, 3 ms: the restock is a written number, and the max
      -- price has a value, so the Sniper price is never asked for.
      assert.is_false(job:Step(nil, 1))
      assert.equal(1, job.done)
      assert.is_false(job:Step(nil, 6))
      assert.equal(3, job.done)
      assert.is_true(job:Step(nil, 100))
      assert.equal(4, job.done)
    end)

    it("is done at once when there is nothing to do", function()
      local job = M.NewJob(M.Plan({ groups = {}, items = {}, operations = {} }), function() end)
      assert.is_true(job:Step())
      assert.same({ lists = {}, noPrice = 0 }, job:Result())
    end)
  end)

  describe("the snapshot", function()
    it("keeps each group's path, items and selling rule, and what did not come across", function()
      local snap = tsm()
      snap.items["p:9"] = "Gear"
      snap.items["i:190395::i620"] = "Gear"
      snap.items["i:1234"] = "Gear"
      snap.operations.Auctioning.Fast = op({ duration = 1, postCap = "1", keepQuantity = "2", minPrice = "70% dbmarket" })
      snap.groups.Herbs.Auctioning = { "Fast", override = true }
      local eval, calls = evaluator({})
      local plan = M.Plan(snap)
      local kept = M.Snapshot(plan, { at = 1765000000, game = "forever", profile = "Default" })
      assert.same({
        v = 1, at = 1765000000, game = "forever", profile = "Default", pets = 1, unreadable = 0,
        groups = {
          { path = "Gear", n = 2, items = "1234,190395:610", pets = 1, skip = { "min_price", "crafting" },
            sell = { op = "#Default", d = 2, pc = 5 } },
          { path = "Herbs", n = 2, items = "2589,2592", skip = { "crafting" },
            sell = { op = "Fast", d = 1, pc = 1, q = 1, keep = 2, fp = 70, fs = "dbmarket" } },
          -- Its parent's operation: it does not override.
          { path = "Herbs`Midnight", n = 1, items = "236761", skip = { "crafting" },
            sell = { op = "Fast", d = 1, pc = 1, q = 1, keep = 2, fp = 70, fs = "dbmarket" } },
        },
      }, kept)
      assert.same({}, calls)
      assert.is_function(eval)
    end)
  end)
end)
