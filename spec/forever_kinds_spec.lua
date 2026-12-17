local helper = require("spec.spec_helper")

-- WoW: Forever: the kinds of item DEALS' ITEMS board can be narrowed to (Core/ForeverKinds.lua),
-- and what a choice of them reads.
describe("ForeverKinds", function()
  local GC, K, Loop

  local ALL = "weapons,cloth,leather,mail,rest,recipes,pets,other"

  -- A choice that ticks only `kinds` (a list), as the save writes it.
  local function only(kinds)
    local off = {}
    for _, kind in ipairs(K.LIST) do off[kind] = false end
    for _, kind in ipairs(kinds) do off[kind] = nil end
    return K.Ticked({ itemsKinds = off })
  end

  before_each(function()
    GC = helper.loadModule("Core/ForeverGearLoop.lua")
    helper.loadModule("Core/ForeverKinds.lua", GC)
    K, Loop = GC.ForeverKinds, GC.ForeverGearLoop
  end)

  describe("an item's kind, from its class and subclass", function()
    local cases = {
      { 2, 7, "weapons" }, { 4, 1, "cloth" }, { 4, 2, "leather" }, { 4, 3, "mail" }, { 4, 0, "rest" },
      { 4, 4, "rest" }, { 4, 6, "rest" }, { 4, 11, "rest" }, { 9, 0, "recipes" }, { 15, 2, "pets" },
      { 15, 0, "other" }, { 0, 0, "other" }, { nil, nil, "other" },
    }
    for _, c in ipairs(cases) do
      it(("%s/%s is %s"):format(tostring(c[1]), tostring(c[2]), c[3]), function()
        assert.equal(c[3], K.Of(c[1], c[2]))
      end)
    end
  end)

  describe("what the save ticks", function()
    it("ticks everything with no save, and says so", function()
      local t = K.Ticked(nil)
      assert.equal(ALL, K.Key(t))
      assert.equal("all", K.Face(t))
      assert.is_false(K.Narrowed(t))
    end)

    it("leaves out a kind kept as false", function()
      local t = K.Ticked({ itemsKinds = { recipes = false } })
      assert.equal("weapons,cloth,leather,mail,rest,pets,other", K.Key(t))
      assert.equal(7, K.Face(t))
      assert.is_true(K.Narrowed(t))
    end)

    it("reads a save that is not a table as everything ticked", function()
      assert.equal(ALL, K.Key(K.Ticked({ itemsKinds = "x" })))
    end)

    it("reads a save that ticks nothing as everything ticked: never an empty board", function()
      assert.equal(ALL, K.Key(only({})))
    end)

    it("names the one kind ticked", function()
      assert.equal("weapons", K.Face(only({ "weapons" })))
    end)
  end)

  describe("a tick", function()
    it("unticks a kind, and ticks it again, leaving no table behind", function()
      local p = {}
      assert.is_true(K.Toggle(p, "weapons"))
      assert.equal(false, p.itemsKinds.weapons)
      assert.is_true(K.Toggle(p, "weapons"))
      assert.is_nil(p.itemsKinds)
    end)

    it("never takes the last tick away", function()
      local p = {}
      for i = 1, #K.LIST - 1 do assert.is_true(K.Toggle(p, K.LIST[i])) end
      local last = K.LIST[#K.LIST]
      assert.is_false(K.Toggle(p, last))
      assert.equal(last, K.Key(K.Ticked(p)))
    end)

    it("refuses a kind it does not know, writing nothing", function()
      local p = {}
      assert.is_false(K.Toggle(p, "nope"))
      assert.is_nil(p.itemsKinds)
    end)

    it("ticks everything again", function()
      local p = { itemsKinds = { weapons = false, pets = false } }
      K.TickAll(p)
      assert.is_nil(p.itemsKinds)
    end)
  end)

  describe("the gear loop's parts a choice reads", function()
    it("reads all six in order when everything is ticked", function()
      local t = K.Ticked(nil)
      assert.equal(1, K.NextPart(t, 0))
      assert.equal(2, K.NextPart(t, 1))
      assert.equal(6, K.NextPart(t, 5))
      assert.is_nil(K.NextPart(t, 6))
    end)

    it("skips the parts left unticked", function()
      local t = only({ "weapons", "mail", "recipes" })
      assert.equal(1, K.NextPart(t, 0))
      assert.equal(4, K.NextPart(t, 1))
      assert.is_nil(K.NextPart(t, 4))
    end)

    it("reads pets alone with no gear ticked, and none with neither", function()
      assert.equal(6, K.NextPart(only({ "recipes", "pets" }), 0))
      assert.is_nil(K.NextPart(only({ "recipes" }), 0))
    end)
  end)

  describe("the ring a choice reads", function()
    it("is today's ring, the same table, when all gear is ticked", function()
      assert.equal(Loop.C.RING, K.Ring(only({ "weapons", "cloth", "leather", "mail", "rest" })))
    end)

    it("never asks for pets, ticked or not", function()
      assert.equal(Loop.C.RING, K.Ring(K.Ticked(nil)))
      assert.same({ { classID = 2 } }, K.Ring(only({ "weapons", "pets" })).itemClassFilters)
    end)

    it("is the weapons class alone, with the ring's qualities, for weapons", function()
      assert.same({ name = "ring", itemClassFilters = { { classID = 2 } }, filters = { 9, 10 } },
        K.Ring(only({ "weapons", "recipes" })))
    end)

    it("is the ticked armor subclasses in the parts' order", function()
      local want = { { classID = 4, subClassID = 1 } }
      for _, sub in ipairs({ 0, 4, 5, 6, 7, 8, 9, 10, 11 }) do want[#want + 1] = { classID = 4, subClassID = sub } end
      assert.same(want, K.Ring(only({ "rest", "cloth" })).itemClassFilters)
    end)

    it("is none with no gear ticked", function()
      assert.is_nil(K.Ring(only({ "recipes", "pets", "other" })))
    end)
  end)
end)
