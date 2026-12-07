local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroIndex.lua: the scan's gear read once for HERO's engine, items in id order, lots
-- decoded per unit, in steps under a budget.
describe("HeroIndex", function()
  local GC, I, instants
  local KINDS = {
    [10] = { "INVTYPE_HEAD", 4, 2 }, [20] = { "INVTYPE_WEAPON", 2, 7 }, [30] = { "INVTYPE_FINGER", 4, 0 },
    [40] = { "INVTYPE_TRINKET", 4, 0 }, [50] = { "INVTYPE_SHIELD", 4, 6 },
  }
  local driver = { instant = function(id)
    instants = instants + 1
    local k = KINDS[id]
    if k then return k[1], k[2], k[3] end
  end }
  local function gear()
    return { v = 2, at = 7, items = { [30] = "100:0:0:0 200:0:0:5", [10] = "50:0:0:0", [20] = "70:0:0:0",
      [40] = "10:0:0:0", [50] = "90:0:0:0 95:0:0:0", [60] = "5:0:0:0" } }
  end
  local function strs(list)
    local out = {}
    for i, e in ipairs(list or {}) do out[i] = e.str end
    return out
  end
  local function strOf(id, encoded, n)
    return GC.ForeverGear.ItemString(id, GC.ForeverGear.Decode(encoded)[n])
  end

  before_each(function()
    GC = helper.loadModule("Core/ForeverGear.lua")
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    helper.loadModule("Core/HeroIndex.lua", GC)
    I, instants = GC.HeroIndex, 0
  end)

  it("puts the off hand with the main hand and the second finger with the first", function()
    for _, case in ipairs({ { "HEAD", "HEAD" }, { "MAINHAND", "MAINHAND" }, { "OFFHAND", "MAINHAND" },
        { "FINGER1", "FINGER1" }, { "FINGER2", "FINGER1" }, { "RANGED", "RANGED" } }) do
      assert.equal(case[2], I.UnitOf(case[1]), case[1])
    end
  end)

  it("reads every item once, in id order, and decodes the lots of the kinds HERO weighs", function()
    local g = gear()
    local idx = I.New(g, driver)
    assert.is_false(idx:Done())
    assert.equal(6, idx:Left())
    assert.is_true(idx:Step(nil))
    assert.equal(6, instants)
    assert.same({ 10, 20, 30, 40, 50, 60 }, idx.ids)
    assert.same({ strOf(10, "50:0:0:0", 1) }, strs(idx.units.HEAD))
    -- A one-hander is a lot of both hands, a shield of the off hand alone; both in the hands' unit.
    assert.same({ strOf(20, "70:0:0:0", 1), strOf(50, "90:0:0:0 95:0:0:0", 1), strOf(50, "90:0:0:0 95:0:0:0", 2) },
      strs(idx.units.MAINHAND))
    assert.same({ strOf(20, "70:0:0:0", 1) }, strs(idx.groups.MAINHAND))
    assert.equal(3, #idx.groups.OFFHAND)
    assert.same({ strOf(30, "100:0:0:0 200:0:0:5", 1), strOf(30, "100:0:0:0 200:0:0:5", 2) }, strs(idx.units.FINGER1))
    assert.equal(2, #idx.groups.FINGER2)
    local e = idx.units.FINGER1[2]
    assert.same({ 30, "INVTYPE_FINGER", "FINGER1", "FINGER2", 200, "5" },
      { e.id, e.equipLoc, e.first, e.second, e.lot.unit, e.lot.bonus })
    -- A trinket and an item the client does not know have no group: no lots kept.
    assert.is_nil(idx.items[40]); assert.is_nil(idx.items[60])
    assert.equal(6, idx.lots)
  end)

  it("reads in steps under a clock and comes to the same index", function()
    local now = 0
    local timed = { instant = function(id) now = now + 1; return driver.instant(id) end }
    local idx, steps = I.New(gear(), timed), 0
    repeat
      steps = steps + 1
      local t0 = now
      local done = idx:Step(function() return now - t0 >= 2 end)
      if not done then assert.equal(6 - 2 * steps, idx:Left()) end
    until done
    assert.equal(3, steps)
    local whole = I.New(gear(), driver)
    whole:Step(nil)
    for _, unit in ipairs({ "HEAD", "MAINHAND", "FINGER1" }) do
      assert.same(strs(whole.units[unit]), strs(idx.units[unit]), unit)
    end
  end)

  it("is the scan's only while the table and its at are the same", function()
    local g = gear()
    local idx = I.New(g, driver)
    for _, case in ipairs({
      { "the same table", g, true },
      { "a new table at the same at (the late-link pass)", gear(), false },
    }) do
      assert.equal(case[3], idx:For(case[2]), case[1])
    end
    g.at = 8
    assert.is_false(idx:For(g), "a browse top-up restamps at in place")
  end)
end)
