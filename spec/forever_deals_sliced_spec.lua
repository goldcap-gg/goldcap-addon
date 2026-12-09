local helper = require("spec.spec_helper")

-- WoW: Forever's board builds a fold a slice a frame on the client (GC.ForeverDeals' rebuild): in
-- one go, 5,800 items were one 128-177 ms frame at every new scan and at the first opening of a
-- session (owner's client, 2026-12-09, diag/ah-open-lag). The client's clock is debugprofilestop,
-- and each slice runs on C_Timer.After; the board shows its last rows until the new ones replace
-- them in one step, which repaints it.
describe("ForeverDeals, a build a slice a frame", function()
  local GC, D, saved, vendor, timers, ms, repaints, realTime, clock

  -- 5 at 8c under a vendor price of 13c: a "Below vendor" row of every item.
  local ENTRY = "8,355,5,;0x5 1x10 3x40 1x100 2x200"

  local function fold(n, from, entry)
    local items = {}
    for i = 1, n do
      items[from + i] = entry or ENTRY
      vendor[from + i] = 13
      GC.db.commodityByItem[from + i] = true
    end
    return { at = from, itemCount = n, rev = 1, items = items }
  end

  local function ids(rows)
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = r.itemID end
    table.sort(out)
    return out
  end

  -- One frame: the slice the last one asked for.
  local function frame()
    local fn = table.remove(timers, 1)
    if fn then fn() end
    return fn ~= nil
  end

  local function frames()
    local n = 0
    while frame() do n = n + 1 end
    return n
  end

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    for _, m in ipairs({ "Core/DealMath.lua", "Core/FullScan.lua", "Core/ForeverFold.lua", "Core/ForeverDeals.lua" }) do
      helper.loadModule(m, GC)
    end
    D = GC.ForeverDeals
    vendor, timers, ms, repaints, clock = {}, {}, 0, {}, 1000
    GC.db = { settings = { sniper = { watchPins = {} } }, commodityByItem = {} }
    GC.ForeverValue = { VendorUnit = function(id) return vendor[id] end, CommodityDepositUnit = function() return nil end }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.Sniper = { OnForeverFold = function(fromClock) repaints[#repaints + 1] = fromClock end }
    -- Every read of the client's clock is a quarter of a millisecond on.
    _G.debugprofilestop = function() ms = ms + 0.25; return ms end
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    realTime = _G.time
    _G.time = function() return clock end
    saved = fold(3000, 10000)
  end)

  after_each(function()
    _G.debugprofilestop, _G.C_Timer, _G.time = nil, nil, realTime
  end)

  it("builds a fold over several frames, shows nothing new before the last, and repaints once", function()
    assert.same({}, D.Rows(clock))      -- the build starts; nothing is built in the caller
    assert.equal(1, #timers)
    assert.is_true(frame())
    assert.same({}, D.Rows(clock))      -- one slice in: still the board as it was
    assert.same({}, repaints)
    assert.is_true(frames() > 2)
    assert.equal(D.C.ROW_CAP, #D.Rows(clock))
    assert.same({ true }, repaints)
  end)

  it("shows the last fold's rows until the new fold's replace them", function()
    D.Rows(clock)
    frames()
    local before = D.Rows(clock)
    saved = fold(3000, 20000)
    assert.equal(before, D.Rows(clock))
    frame()
    assert.equal(before, D.Rows(clock))
    assert.is_false(D.Refresh(clock))   -- the board clock waits for it too
    frames()
    assert.is_true(ids(D.Rows(clock))[1] > 20000)
  end)

  it("builds the rows a build in one go builds", function()
    D.Rows(clock)
    frames()
    local sliced = ids(D.Rows(clock))
    _G.debugprofilestop = nil           -- no clock: at once, as before
    saved = { at = 999, itemCount = saved.itemCount, rev = 1, items = saved.items }
    assert.same(sliced, ids(D.Rows(clock)))
  end)

  it("starts again for the fold the scan saved while it built", function()
    D.Rows(clock)
    frame()
    saved = fold(3000, 20000)
    frames()
    local rows = ids(D.Rows(clock))
    assert.equal(D.C.ROW_CAP, #rows)
    assert.is_true(rows[1] > 20000)
    assert.same({ true }, repaints)
  end)

  it("starts again for a minimum the player changed while it built", function()
    D.Rows(clock)
    frame()
    GC.db.settings.sniper.foreverCommodityMinimumProfitCopper = 1000000
    frames()
    assert.same({}, D.Rows(clock))
    assert.is_false(D.Due())
  end)

  -- Items of the new fold only: the board being replaced has no row of them, and a floor that went
  -- up is news to a row only. An item the build had read before the pass moved it is patched after.
  it("patches nothing while it builds, and patches after it what a pass moved meanwhile", function()
    D.C.ROW_CAP = 5000                  -- every row on the board, the moved one too
    D.Rows(clock)
    frames()
    saved = fold(3000, 40000)
    local read, vendorUnit = {}, GC.ForeverValue.VendorUnit
    GC.ForeverValue.VendorUnit = function(id) read[id] = true; return vendorUnit(id) end
    D.Rows(clock)                       -- a build of the new fold is under way
    frame()
    local moved = next(read)            -- built already, in the first slice
    assert.is_truthy(moved)
    D.OnBrowsePass({ [moved] = { floor = 12, qty = 5, kind = "classes" } }, true)
    assert.is_false(D.Refresh(clock))
    frames()
    local function unitOf(itemID)
      for _, r in ipairs(D.Rows(clock)) do if r.itemID == itemID then return r.unitPrice end end
    end
    assert.equal(8, unitOf(moved))      -- the build read it before the pass
    assert.is_true(D.Refresh(clock))    -- the pass's floor, read after the swap
    assert.equal(12, unitOf(moved))
  end)
end)

-- One build asks the client about ASKS_PER_BUILD items at most however many slices it takes: a
-- context per slice would have asked that many each frame, the item loads of 2026-11-13 again.
describe("ForeverDeals, a build a slice a frame, asking the client", function()
  it("asks within one build's budget across every slice", function()
    local GC = helper.loadModule("Core/Util.lua")
    for _, m in ipairs({ "Core/DealMath.lua", "Core/FullScan.lua", "Core/ForeverFold.lua", "Core/Flips.lua",
      "Core/ForeverValue.lua", "Core/ForeverDeals.lua" }) do
      helper.loadModule(m, GC)
    end
    local items, asked, timers, ms = {}, {}, {}, 0
    for id = 1, 5000 do items[id] = "100,10,1,;0x10" end
    local saved = { at = 5000, items = items, itemCount = 5000 }
    GC.ForeverScan = { Enabled = function() return true end, Fold = function() return saved end }
    GC.db = { settings = { sniper = { watchPins = {} } }, commodityByItem = {} }
    _G.C_Item = {
      GetItemInfo = function(id) asked[id] = true; return nil end,
      RequestLoadItemDataByID = function() end,
    }
    _G.debugprofilestop = function() ms = ms + 0.25; return ms end
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    GC.ForeverDeals.Rows(1000)
    local slices = 0
    while #timers > 0 do
      table.remove(timers, 1)()
      slices = slices + 1
    end
    local n = 0
    for _ in pairs(asked) do n = n + 1 end
    _G.C_Item, _G.debugprofilestop, _G.C_Timer = nil, nil, nil
    assert.is_true(slices > 2)
    assert.equal(GC.ForeverDeals.C.ASKS_PER_BUILD, n)
  end)
end)
