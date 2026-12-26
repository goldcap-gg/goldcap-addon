local helper = require("spec.spec_helper")

-- The seam from the Sniper's browse passes to the Deals board's live view: every pass the scanner
-- is told of reaches GC.ForeverDeals.OnBrowsePass first, whole or given up; none at Blackwater,
-- and none where there is no scanner (retail).
describe("ForeverScan browse passes to the Deals board", function()
  local GC, calls, now

  -- A house with no full list to give: the scan on opening is a browse pass of its own. `scanning`
  -- leaves that pass out; else it ends with nothing seen, and the next pass is one between scans.
  local function scanner(neutral, scanning)
    local store = {}
    local s = GC.ForeverScan.New({
      now = function() return now end,
      after = function() end,
      replicate = function() return false end,
      numRows = function() return 0 end,
      rowInfo = function() return nil end,
      isGear = function() return false end,
      startBrowse = function() return "started" end,
      store = function() return store end,
      passport = function() return { region = 90, realm = "Forever", faction = "Horde" } end,
      notify = function() end,
      neutral = function() return neutral end,
    })
    s:OnAuctionHouseShow()
    if not scanning and s:State() == "browsing" then s:OnBrowsePassDone({}) end
    return s
  end

  before_each(function()
    now = 100000
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    calls = {}
    GC.ForeverDeals = { OnBrowsePass = function(book, whole, own) calls[#calls + 1] = { book, whole, own } end }
  end)

  local book = { [2589] = { floor = 60, qty = 5, kind = "classes" } }
  local cases = {
    { name = "a pass that ended is whole", fn = "OnBrowsePassDone", neutral = false, want = true },
    { name = "a pass given up is not", fn = "OnBrowsePassAbandoned", neutral = false, want = false },
    { name = "Blackwater's pass that ended reaches no Deals board", fn = "OnBrowsePassDone", neutral = true, want = nil },
    { name = "nor one given up there", fn = "OnBrowsePassAbandoned", neutral = true, want = nil },
  }
  for _, case in ipairs(cases) do
    it(case.name, function()
      GC.ForeverScan._scanner = scanner(case.neutral)
      GC.ForeverScan[case.fn](book)
      if case.want == nil then
        assert.equal(0, #calls)
      else
        assert.same({ { book, case.want, false } }, calls)
      end
    end)
  end

  -- The full scan's own pass is saved as a new fold a few frames later: the board builds no rows
  -- from it on the fold it replaces (owner's client, 2026-12-09: a 59 ms patch thrown away).
  for _, fn in ipairs({ "OnBrowsePassDone", "OnBrowsePassAbandoned" }) do
    it("tells the board a full scan's own pass is the scan's, ended or given up: " .. fn, function()
      local s = scanner(false, true)
      assert.equal("browsing", s:State())
      GC.ForeverScan._scanner = s
      GC.ForeverScan[fn](book)
      assert.same({ { book, fn == "OnBrowsePassDone", true } }, calls)
    end)
  end

  it("reaches nothing without a scanner, as on retail", function()
    GC.ForeverScan._scanner = nil
    GC.ForeverScan.OnBrowsePassDone(book)
    GC.ForeverScan.OnBrowsePassAbandoned(book)
    assert.equal(0, #calls)
  end)
end)
