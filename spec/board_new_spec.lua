local helper = require("spec.spec_helper")

-- Core/BoardNew.lua: which DEALS rows are new to the player, and when each came onto the board
-- (Discord, 2026-11-30, ClickUp 1an60dzzvr7).
describe("BoardNew", function()
  local GC, N

  before_each(function()
    GC = helper.loadModule("Core/BoardNew.lua")
    N = GC.BoardNew
    N.Reset()
  end)

  it("calls nothing new that the board held when first looked at in a visit", function()
    N.Note("commodities", { 1, 2 }, 100, true)
    assert.is_false(N.IsNew("commodities", 1))
    assert.is_false(N.IsNew("commodities", 2))
    -- A row that comes later is new.
    N.Note("commodities", { 1, 2, 3 }, 101, true)
    assert.is_true(N.IsNew("commodities", 3))
    assert.is_false(N.IsNew("commodities", 1))
  end)

  it("keeps a row new until it has been on screen for a minute, whatever time passed away from it", function()
    N.Note("commodities", { 1 }, 0, true)
    N.Note("commodities", { 1, 2 }, 10, false)     -- came while the player was on SELL
    N.Note("commodities", { 1, 2 }, 600, false)    -- ten minutes away
    assert.is_true(N.IsNew("commodities", 2))
    N.Note("commodities", { 1, 2 }, 900, true)     -- back: looking starts now, nothing counted yet
    assert.is_true(N.IsNew("commodities", 2))
    for t = 901, 959 do N.Note("commodities", { 1, 2 }, t, true) end
    assert.is_true(N.IsNew("commodities", 2))      -- 59 s on screen
    N.Note("commodities", { 1, 2 }, 960, true)
    assert.is_false(N.IsNew("commodities", 2))     -- a minute
  end)

  it("never counts a gap between two looks as time on screen", function()
    N.Note("commodities", {}, 0, true)
    N.Note("commodities", { 7 }, 1, true)
    N.Note("commodities", { 7 }, 2, true)          -- 1 s on screen
    -- The window closed and opened again without a Note between: the step is capped at a second.
    N.Note("commodities", { 7 }, 500, true)
    assert.is_true(N.IsNew("commodities", 7))
    assert.is_true(N.C.STEP_SECONDS <= 1)
  end)

  it("makes a row that left the board and came back new again", function()
    N.Note("items", { 5 }, 0, true)
    assert.is_false(N.IsNew("items", 5))
    N.Note("items", {}, 1, true)
    N.Note("items", { 5 }, 2, true)
    assert.is_true(N.IsNew("items", 5))
    assert.equal(2, N.Since("items", 5))
  end)

  it("keeps each board apart, and starts over on a new visit", function()
    N.Note("commodities", { 1 }, 0, true)
    N.Note("commodities", { 1, 9 }, 1, true)
    N.Note("items", { 9 }, 1, true)                -- the Items board's first look: not new there
    assert.is_true(N.IsNew("commodities", 9))
    assert.is_false(N.IsNew("items", 9))
    N.Reset()
    N.Note("commodities", { 1, 9 }, 50, true)
    assert.is_false(N.IsNew("commodities", 9))
  end)

  it("knows when each row came, for newest first; 0 for a row it was not told of", function()
    N.Note("commodities", { 1 }, 10, true)
    N.Note("commodities", { 1, 2 }, 20, true)
    N.Note("commodities", { 1, 2, 3 }, 30, true)
    assert.same({ 10, 20, 30 }, { N.Since("commodities", 1), N.Since("commodities", 2), N.Since("commodities", 3) })
    assert.equal(0, N.Since("commodities", 4))
    assert.equal(0, N.Since("items", 1))
    assert.is_false(N.IsNew("items", 1))
  end)

  it("switches the header sort between newest first and the usual order", function()
    local on = N.ToggleSort(nil)
    assert.same({ key = "new", desc = true }, on)
    assert.is_true(N.IsNewestFirst(on))
    assert.is_nil(N.ToggleSort(on))
    -- From another column's sort, ITEM turns newest first on.
    assert.same({ key = "new", desc = true }, N.ToggleSort({ key = "profit", desc = true }))
    assert.is_false(N.IsNewestFirst({ key = "profit", desc = true }))
    assert.is_false(N.IsNewestFirst(nil))
  end)
end)
