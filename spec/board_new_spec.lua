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

  -- Looks once a second from `from` to `to`, as the window's clock does.
  local function watch(board, from, to)
    local ended = false
    for t = from, to do ended = N.Look(board, t, true) or ended end
    return ended
  end

  it("calls nothing new that came with the board's first rows of a visit", function()
    N.Note("commodities", {}, 0)                  -- the auction house open, the board still empty
    N.Note("commodities", {}, 5)
    N.Note("commodities", { 1, 2 }, 100)          -- the first scan of the session lands in one go
    assert.is_false(N.IsNew("commodities", 1))
    assert.is_false(N.IsNew("commodities", 2))
    -- A row that comes later is new.
    N.Note("commodities", { 1, 2, 3 }, 101)
    assert.is_true(N.IsNew("commodities", 3))
    assert.is_false(N.IsNew("commodities", 1))
  end)

  it("marks the batches after the first on a board that fills a batch at a time", function()
    N.Note("items", { 5 }, 0)
    N.Note("items", { 5, 6, 7 }, 3)
    assert.is_false(N.IsNew("items", 5))
    assert.is_true(N.IsNew("items", 6))
    assert.is_true(N.IsNew("items", 7))
  end)

  it("keeps a row new until it has been on screen for a minute, whatever time passed away from it", function()
    N.Note("commodities", { 1 }, 0)
    N.Note("commodities", { 1, 2 }, 10)           -- came while the player was on SELL
    N.Look("commodities", 600, false)
    assert.is_true(N.IsNew("commodities", 2))     -- ten minutes away
    N.Look("commodities", 900, true)              -- back: looking starts now, nothing counted yet
    assert.is_true(N.IsNew("commodities", 2))
    assert.is_false(watch("commodities", 901, 959))
    assert.is_true(N.IsNew("commodities", 2))     -- 59 s on screen
    assert.is_true(N.Look("commodities", 960, true)) -- a minute: the mark comes off, draw the board
    assert.is_false(N.IsNew("commodities", 2))
    assert.is_false(N.Look("commodities", 961, true)) -- and only once
  end)

  it("counts the screen time without a single Note in it: a quiet board loses the mark on time", function()
    N.Note("items", { 5 }, 0)
    N.Note("items", { 5, 6 }, 1)
    assert.is_true(watch("items", 1, 61))
    assert.is_false(N.IsNew("items", 6))
  end)

  it("never counts a gap between two looks as time on screen", function()
    N.Note("commodities", { 1 }, 0)
    N.Note("commodities", { 1, 7 }, 1)
    watch("commodities", 1, 30)                   -- 29 s on screen
    -- The window closed and opened again with no Look between: one step, at most STEP_SECONDS.
    N.Look("commodities", 500, true)
    assert.is_true(N.IsNew("commodities", 7))
    watch("commodities", 501, 528)
    assert.is_true(N.IsNew("commodities", 7))     -- 29 + 2 + 28 = 59
  end)

  it("counts only the board the player is looking at", function()
    N.Note("commodities", { 1 }, 0)
    N.Note("commodities", { 1, 2 }, 1)
    N.Note("items", { 5 }, 0)
    N.Note("items", { 5, 6 }, 1)
    watch("items", 1, 100)
    assert.is_true(N.IsNew("commodities", 2))
    assert.is_false(N.IsNew("items", 6))
    -- Back on Commodities after the Items board: its clock starts again from here.
    N.Look("commodities", 200, true)
    assert.is_true(N.IsNew("commodities", 2))
  end)

  it("makes a row that left the board and came back new again", function()
    N.Note("items", { 5 }, 0)
    assert.is_false(N.IsNew("items", 5))
    N.Note("items", {}, 1)
    N.Note("items", { 5 }, 2)
    assert.is_true(N.IsNew("items", 5))
    assert.equal(2, N.Since("items", 5))
  end)

  it("keeps each board apart, and starts over on a new visit", function()
    N.Note("commodities", { 1 }, 0)
    N.Note("commodities", { 1, 9 }, 1)
    N.Note("items", { 9 }, 1)                     -- the Items board's first rows: not new there
    assert.is_true(N.IsNew("commodities", 9))
    assert.is_false(N.IsNew("items", 9))
    N.Reset()
    N.Note("commodities", { 1, 9 }, 50)
    assert.is_false(N.IsNew("commodities", 9))
    assert.is_false(N.Look("unknown", 51, true))
  end)

  it("knows when each row came, for newest first; 0 for a row it was not told of", function()
    N.Note("commodities", { 1 }, 10)
    N.Note("commodities", { 1, 2 }, 20)
    N.Note("commodities", { 1, 2, 3 }, 30)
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
