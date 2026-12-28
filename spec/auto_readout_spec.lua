local helper = require("spec.spec_helper")

-- DEALS' AUTO readout (Core/AutoReadout.lua): the two lines under the toolbar's square buttons and
-- the block of the tooltip over them and under AUTO, from plain state, and the rolling five-minute count. How the lines
-- fit the tabs' row: spec/auto_readout_row_spec.lua.
describe("AUTO readout", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/AutoReadout.lua")
    GC.AutoReadout._Reset()
  end)

  local busy = { finds = 31, checked = 29, deals = 4 }

  -- Each case, as the owner's design has them (2026-12-28): the state, line 1's rungs (what AUTO does now,
  -- then one word for it), line 2's longest rung, and the line's tone.
  local CASES = {
    { what = "WoW: Forever, the full scan running",
      state = { full = { running = true, dueIn = 0 }, pass = { page = 2 }, counts = { finds = 104, checked = 55, deals = 32 } },
      now = { "Scanning the auction house", "Scanning" }, recent = "32 deals in the last 5 min" },
    { what = "WoW: Forever's gear loop at armor",
      state = { gear = { armor = true, seconds = 39 }, counts = { finds = 37, checked = 29, deals = 16 } },
      now = { "Looking through armor", "Searching" }, recent = "16 deals in the last 5 min" },
    { what = "the gear loop at weapons, then at pets",
      state = { gear = { seconds = 3 }, counts = busy }, now = { "Looking through weapons", "Searching" } },
    { what = "the gear loop at pets",
      state = { gear = { armor = true, pets = true, seconds = 90 }, counts = busy }, now = { "Looking through pets", "Searching" } },
    { what = "the gear loop between rounds",
      state = { gear = { armor = false }, counts = { finds = 14, checked = 2, deals = 1 } },
      now = { "Looking for new listings", "Searching" }, recent = "1 deal in the last 5 min" },
    { what = "WoW: Forever, the pointer on a deal's BUY: amber, and before any hold",
      state = { lot = 3, paused = true, gear = { seconds = 12 }, counts = { deals = 16 } },
      now = { "Waiting for you to buy, 3 s", "Waiting for you, 3 s", "Waiting, 3 s" }, recent = "16 deals in the last 5 min", tone = "warn" },
    { what = "nothing found",
      state = { gear = { armor = true, seconds = 21 }, counts = { finds = 6, checked = 6, deals = 0 } },
      now = { "Looking through armor", "Searching" }, recent = "No deals in the last 5 min" },
    { what = "AUTO switched off",
      state = { off = true, paused = true, gear = { armor = true, seconds = 39 }, counts = busy },
      now = { "Not looking for deals" }, recent = "Press AUTO to start", tone = "dim" },
    { what = "AUTO held, as the chip says why",
      state = { paused = true, pass = { page = 3 }, counts = busy },
      now = { "Paused" }, recent = "4 deals in the last 5 min", tone = "dim" },
    { what = "retail Commodities mid-pass",
      state = { pass = { page = 14 }, counts = busy }, now = { "Looking through the auction house", "Searching" } },
    { what = "retail Commodities between passes",
      state = { pass = {}, counts = busy }, now = { "Looking for deals", "Searching" } },
    { what = "retail Items board, a round under way",
      state = { items = { targets = 512 }, counts = busy }, now = { "Checking 512 items", "Searching" } },
    { what = "retail Items board between rounds",
      state = { items = { targets = 512, nextIn = 3.4 }, counts = busy }, now = { "Next check in 3 s", "Searching" } },
    { what = "nothing yet", state = {}, now = { "Looking for deals", "Searching" }, recent = "No deals in the last 5 min" },
  }

  for _, case in ipairs(CASES) do
    it(case.what, function()
      local lines = GC.AutoReadout.Lines(case.state)
      assert.same(case.now, lines.now)
      if case.recent then assert.equal(case.recent, lines.recent[1]) end
      assert.equal(case.tone, lines.tone)
      if not case.state.off then
        -- Line 2 drops its words, never its figure.
        assert.equal(3, #lines.recent)
        assert.truthy(lines.recent[2]:find(lines.recent[3], 1, true))
      end
    end)
  end

  it("brightens only the figure of the second line", function()
    local lines = GC.AutoReadout.Lines({ counts = { deals = 32 } }, function(text) return "[" .. text .. "]" end)
    assert.same({ "[32 deals] in the last 5 min", "[32 deals] in 5 min", "[32 deals]" }, lines.recent)
  end)

  -- The tooltip, over the readout and under AUTO's own sentence: the three counts, and the full scan's
  -- countdown said once, in words.
  it("tells the five minutes' counts and when the next full scan is", function()
    local tip = GC.AutoReadout.Tooltip({ full = { running = false, dueIn = 14 * 60 - 30 },
      counts = { finds = 104, checked = 55, deals = 32 } })
    assert.same({ { head = "AUTO in the last 5 minutes" }, { "Looked cheap", "104" }, { "Checked at the auctioneer", "55" },
      { "Worth buying", "32" }, "The next full scan is in 14 min." }, tip)
    assert.equal("A full scan is running.", GC.AutoReadout.Tooltip({ full = { running = true } })[5])
    assert.equal("A full scan can start now.", GC.AutoReadout.Tooltip({ full = { running = false, dueIn = 0 } })[5])
  end)

  it("tells retail's own prices and nothing of a full scan there", function()
    local tip = GC.AutoReadout.Tooltip({ caps = { count = 407, batch = 2, batches = 5 }, counts = busy })
    assert.same({ "Your prices: 407 · batch 2 of 5" }, { tip[5] })
    assert.equal(5, #tip)
    tip = GC.AutoReadout.Tooltip({ caps = { count = 407, nextIn = 3 } })
    assert.equal("Your prices: 407 · next round in 3 s", tip[5])
  end)

  it("fits the longest rung that is no wider than the room, and none rather than a cut one", function()
    local rungs = { "aaaaaaaa", "aaaa", "aa" }
    local function measure(text) return #text end
    assert.equal("aaaaaaaa", GC.AutoReadout.Fit(rungs, 8, measure))
    assert.equal("aaaa", GC.AutoReadout.Fit(rungs, 7, measure))
    assert.equal("aa", GC.AutoReadout.Fit(rungs, 2, measure))
    assert.is_nil(GC.AutoReadout.Fit(rungs, 1, measure))
    assert.is_nil(GC.AutoReadout.Fit(nil, 100, measure))
  end)

  it("counts finds, checks and deals over the last five minutes", function()
    local AR = GC.AutoReadout
    AR.Note("finds", 100)
    AR.Note("finds", 150)
    AR.Note("checked", 160)
    AR.Note("deals", 170)
    assert.same({ finds = 2, checked = 1, deals = 1 }, AR.Counts(200))
    assert.same({ finds = 1, checked = 1, deals = 1 }, AR.Counts(400)) -- the first find is five minutes old
    assert.same({ finds = 0, checked = 0, deals = 0 }, AR.Counts(470))
  end)
end)

-- What the readout reads, and where its five-minute count is fed.
describe("AUTO readout's sources", function()
  it("a browse pass tells its page and rows while it pages, and nothing between passes", function()
    local GC = helper.loadModule("Core/BookPass.lua")
    local now, results, full, done = 1000, {}, false, nil
    local pass = GC.BookPass.New({
      now = function() return now end,
      sendBrowseQuery = function() end, requestMoreBrowseResults = function() end,
      hasFullBrowseResults = function() return full end, getBrowseResults = function() return results end,
      triggerFor = function() return 100 end, onHit = function() end, onRows = function() end,
      onPassDone = function(info) done = info end,
    })
    assert.is_nil(pass:Progress())
    pass:Start("classes")
    pass:OnThrottleReady()
    now = 1004
    pass:OnResultsAdded({ { itemKey = { itemID = 1 }, minPrice = 50, totalQuantity = 1 },
      { itemKey = { itemID = 2 }, minPrice = 500, totalQuantity = 1 } })
    assert.same({ kind = "classes", pages = 1, items = 2, seconds = 4 }, pass:Progress())
    full = true
    now = 1009
    pass:OnResultsAdded({ { itemKey = { itemID = 3 }, minPrice = 60, totalQuantity = 1 } })
    assert.is_nil(pass:Progress())
    assert.same({ kind = "classes", pages = 2, items = 3, seconds = 9, startedAt = 1000 }, done)
  end)

  it("a poll tells its cycle and which batch of how many it has handed out", function()
    local GC = helper.loadModule("Core/KeyPoll.lua")
    local poll = GC.KeyPoll.New({ now = function() return 0 end, triggerFor = function() return nil end,
      onHit = function() end }, { maxBatch = 2 })
    poll:SetTargets({ 1, 2, 3, 4, 5 })
    poll:BeginCycle()
    assert.same({ cycle = 1, batch = 0, batches = 3 }, poll:Progress())
    poll:NextBatch()
    poll:NextBatch()
    assert.same({ cycle = 1, batch = 2, batches = 3 }, poll:Progress())
  end)

  it("the drill queue tells a new find once, never a hit handed back, and its oldest hit's age", function()
    local GC = helper.loadModule("Core/DrillQueue.lua")
    local now, finds = 100, 0
    local queue = GC.DrillQueue.New({ now = function() return now end, onQueued = function() finds = finds + 1 end })
    assert.is_nil(queue:OldestAge())
    queue:Push({ itemID = 1, floor = 10, estProfit = 5 })
    now = 130
    queue:Push({ itemID = 2, floor = 10, estProfit = 3 })
    queue:Push({ itemID = 2, floor = 10, estProfit = 3 }) -- the same find again
    assert.equal(2, finds)
    assert.equal(30, queue:OldestAge())
    local hit = queue:Pop()
    hit.declined = true
    queue:Push(hit) -- a declined send, handed back
    assert.equal(2, finds)
  end)

  it("the gear loop's round tells when it began and each row it took", function()
    local GC = helper.loadModule("Core/ForeverGearLoop.lua")
    local pushed = {}
    local rounds = GC.ForeverGearLoop.New({ vendorFor = function() return nil end, known = function() return true end,
      onPush = function(itemID) pushed[#pushed + 1] = itemID end })
    assert.is_nil(rounds:StartedAt())
    rounds:BeginRound(50)
    assert.equal(50, rounds:StartedAt())
    rounds:Push(7, 100, 51)
    assert.same({ 7 }, pushed)
  end)

  it("the deal bell counts nothing: a deal is counted where its Check answers", function()
    local GC = helper.loadModule("Core/AutoReadout.lua")
    helper.loadModule("UI/DealSound.lua", GC)
    GC.AutoReadout._Reset()
    GC.DealSound.Ring({ sound = false })
    assert.equal(0, GC.AutoReadout.Counts().deals)
  end)
end)
