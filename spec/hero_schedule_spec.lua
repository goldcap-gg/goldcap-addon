local helper = require("spec.spec_helper")

-- GoldCap/Core/HeroSchedule.lua: when HERO's engine works and how much of a frame it takes. Pure:
-- the spec hands it a timer, two clocks and a job of its own, and reads what it did with them.
describe("HeroSchedule", function()
  local GC, M, C, prof

  -- A frame is 1/60 s. after(0, fn) runs on the next frame; after(s, fn) s later. The clock in
  -- milliseconds moves by the budget each step spends; the job takes `work` steps, then its answer
  -- is `r`. Each start, step, paint and end is recorded.
  local FRAME = 1 / 60
  local function world(work)
    local w = { timers = {}, t = 100, ms = 0, work = work or 1, steps = 0, starts = {}, renders = {}, ends = {},
      budgets = {}, r = { slots = {}, loading = 0 }, unsure = false }
    w.host = {
      after = function(s, fn) w.timers[#w.timers + 1] = { at = w.t + (s > 0 and s or FRAME), s = s, fn = fn } end,
      clock = function() return w.ms end,
      now = function() return w.t end,
      start = function(why, repoll)
        w.starts[#w.starts + 1] = { why = why, repoll = repoll == true }
        w.left = w.onStart and w.onStart(w) or w.work
      end,
      step = function(budget)
        w.steps, w.ms = w.steps + 1, w.ms + budget
        w.budgets[#w.budgets + 1] = budget
        w.left = w.left - 1
        return w.left <= 0
      end,
      result = function() return w.r end,
      render = function(r) w.renders[#w.renders + 1] = { t = w.t, r = r } end,
      finish = function(r, whys) w.ends[#w.ends + 1] = { r = r, whys = whys } end,
      unsure = function() return w.unsure end,
    }
    return w
  end
  -- Runs every timer due within `dt` seconds, in time order, the clock moving to each.
  local function advance(w, dt)
    local stop = w.t + dt + 1e-9
    while true do
      local k
      for i, tm in ipairs(w.timers) do
        if tm.at <= stop and (not k or tm.at < w.timers[k].at) then k = i end
      end
      if not k then break end
      local tm = table.remove(w.timers, k)
      w.t = math.max(w.t, tm.at)
      tm.fn()
    end
    w.t = stop - 1e-9
  end
  local function whysOf(e)
    local out = {}
    for why in pairs(e.whys) do out[#out + 1] = why end
    table.sort(out)
    return out
  end
  local function startsOf(w)
    local out = {}
    for i, s in ipairs(w.starts) do out[i] = s.why end
    return out
  end

  before_each(function()
    prof = { on = false, calls = {} }
    for _, name in ipairs({ "Reason", "BuildStart", "BuildEnd", "Step" }) do
      prof[name] = function(...) prof.calls[#prof.calls + 1] = { name, ... } end
    end
    GC = helper.loadModule("Core/HeroSchedule.lua", { HeroProf = prof })
    M, C = GC.HeroSchedule, GC.HeroSchedule.C
  end)

  it("weighs nothing while the tab is hidden: a request only marks the answer stale", function()
    local w = world()
    local s = M.New(w.host)
    s:Request("change")
    assert.is_false(s:Chase("iteminfo"))
    assert.is_true(s.stale)
    assert.same({}, w.timers)
    assert.same({}, w.starts)
    -- Hidden again after a Show: the same.
    s:Show()
    advance(w, 1)
    s:Hide()
    w.starts = {}
    s:Request("scan")
    advance(w, 5)
    assert.is_true(s.stale)
    assert.same({}, w.starts)
  end)

  it("weighs at once on Show, the first step before Show returns, which paints it itself", function()
    local w = world(3)
    local s = M.New(w.host)
    s:Show()
    assert.same({ { why = "show", repoll = true } }, w.starts)
    assert.equal(1, w.steps)
    assert.same({}, w.renders)                             -- the Show paints this one
    assert.is_true(s:Busy())
    assert.is_true(s:Running())
    assert.is_false(s.stale)
    advance(w, 2 * FRAME)
    assert.equal(3, w.steps)
    assert.equal(1, #w.ends)
    assert.equal(1, #w.renders)                            -- the end, always painted
    assert.is_false(s:Busy())
    assert.is_false(s:Running())
    -- Waiting for the debounce: busy, no job running yet.
    s:Request("money")
    assert.is_true(s:Busy())
    assert.is_false(s:Running())
    -- A job of one step ends inside the Show: the Show paints it, nothing after.
    w = world(1)
    s = M.New(w.host)
    s:Show()
    assert.equal(1, #w.ends)
    advance(w, 1)
    assert.same({}, w.renders)
  end)

  it("gives the engine FRAME_MS a frame, and tells the profiler each frame, the job's start and end", function()
    local w = world(4)
    local s = M.New(w.host)
    prof.on = true
    s:Show()
    advance(w, 1)
    assert.same({ C.FRAME_MS, C.FRAME_MS, C.FRAME_MS, C.FRAME_MS }, w.budgets)
    assert.same({ "Reason", "show" }, prof.calls[1])
    assert.same({ "BuildStart" }, prof.calls[2])
    local steps = 0
    for _, call in ipairs(prof.calls) do
      if call[1] == "Step" then
        steps = steps + 1
        assert.equal(C.FRAME_MS, call[2])
      end
    end
    assert.equal(4, steps)
    assert.same({ "BuildEnd", w.r }, prof.calls[#prof.calls])
    -- Hidden half way: the build ends there.
    prof.calls = {}
    w.work = 10
    s:Request("change")
    advance(w, C.DEBOUNCE_S + 2 * FRAME)
    s:Hide()
    assert.equal("BuildEnd", prof.calls[#prof.calls][1])
  end)

  it("paints at most every RENDER_S while a job runs, and always at its end", function()
    local w = world(60)                                    -- a second of frames
    local s = M.New(w.host)
    s:Show()
    advance(w, 2)
    assert.equal(1, #w.ends)
    local last = w.renders[#w.renders]
    assert.equal(w.ends[1].r, last.r)
    for i = 2, #w.renders - 1 do
      assert.is_true(w.renders[i].t - w.renders[i - 1].t >= C.RENDER_S - 1e-6, "paint " .. i)
    end
    assert.is_true(#w.renders >= 3 and #w.renders <= 1 / C.RENDER_S + 2, "paints: " .. #w.renders)
    -- No clock to tell the time by: the end alone.
    w = world(60)
    w.host.now = nil
    s = M.New(w.host)
    s:Show()
    advance(w, 2)
    assert.equal(1, #w.renders)
  end)

  it("makes one job of the requests within DEBOUNCE_S, and one more of those while it runs", function()
    local w = world(1)
    local s = M.New(w.host)
    s:Show()
    w.work = 5
    s:Request("money")
    advance(w, 0.1)
    s:Request("gear")
    s:Request("money")
    assert.is_true(s:Busy())
    advance(w, C.DEBOUNCE_S - 0.1 - 0.01)
    assert.same({ "show" }, startsOf(w))
    advance(w, 0.02)
    assert.same({ "show", "money" }, startsOf(w))
    -- While it runs: one more job after it, at once, for both.
    s:Request("weights")
    s:Request("style")
    advance(w, 5 * FRAME)
    assert.same({ "gear", "money" }, whysOf(w.ends[2]))
    assert.same({ "show", "money", "weights" }, startsOf(w))
    advance(w, 1)
    assert.same({ "style", "weights" }, whysOf(w.ends[3]))
    assert.equal(3, #w.starts)
    assert.is_false(s:Busy())
  end)

  it("stops everything on Hide, and goes on at the next Show with a job of its own", function()
    local w = world(10)
    local s = M.New(w.host)
    s:Show()
    advance(w, 2 * FRAME)
    local steps, renders = w.steps, #w.renders
    s:Request("money")
    s:Hide()
    advance(w, 5)
    assert.equal(steps, w.steps)
    assert.equal(renders, #w.renders)
    assert.same({}, w.ends)
    assert.is_true(s.stale)
    assert.is_false(s:Busy())
    s:Show()
    assert.same({ "show", "show" }, startsOf(w))
    advance(w, 1)
    assert.equal(1, #w.ends)
  end)

  it("asks the client again every POLL_S while items load, and gives up after POLL_FLAT that loaded nothing", function()
    local w = world(1)
    w.r = { slots = {}, loading = 5 }
    local s = M.New(w.host)
    s:Show()
    assert.is_true(s:Polling())
    advance(w, C.POLL_S - 0.01)
    assert.equal(1, #w.starts)
    advance(w, 0.02 + C.DEBOUNCE_S + FRAME)
    assert.same({ why = "poll", repoll = true }, w.starts[2])
    advance(w, 20)
    assert.equal(1 + C.POLL_FLAT, #w.starts)
    assert.is_false(s:Polling())
    assert.is_false(s:Chase("iteminfo"))                   -- given up: no chase of any kind
    -- A plain change still weighs.
    s:Request("money")
    advance(w, 1)
    assert.equal(2 + C.POLL_FLAT, #w.starts)
    -- A new open starts the rule over.
    s:Hide()
    s:Show()
    advance(w, 20)
    assert.equal(3 + 2 * C.POLL_FLAT, #w.starts)
  end)

  it("starts the give-up rule over for a new scan's items while the tab stays up", function()
    local w = world(1)
    w.r = { slots = {}, loading = 5 }
    local s = M.New(w.host)
    s:Show()
    advance(w, 20)
    assert.is_false(s:Chase("iteminfo"))
    local before = #w.starts
    s:Request("scan", { fresh = true })
    advance(w, C.DEBOUNCE_S + FRAME)
    assert.equal(before + 1, #w.starts)
    assert.is_true(s:Polling())
    assert.is_true(s:Chase("iteminfo"))
  end)

  it("polls at most POLL_MAX times an open while each loads something", function()
    local w = world(1)
    local left = 100
    w.onStart = function(ww)
      left = left - 1
      ww.r = { slots = {}, loading = left }
      return ww.work
    end
    local s = M.New(w.host)
    s:Show()
    advance(w, 60)
    assert.equal(1 + C.POLL_MAX, #w.starts)
    assert.is_false(s:Polling())
  end)

  it("counts an item's arrival as a chase: POLL_FLAT that load nothing give up, gold and gear never count", function()
    C.POLL_S = 1000                                        -- no poll of its own in the way here
    local w = world(1)
    w.r = { slots = {}, loading = 3 }
    local s = M.New(w.host)
    s:Show()
    for _ = 1, 10 do
      s:Request("money")
      advance(w, C.DEBOUNCE_S + FRAME)
    end
    assert.equal(11, #w.starts)
    for _ = 1, C.POLL_FLAT do
      assert.is_true(s:Chase("iteminfo"))
      advance(w, C.DEBOUNCE_S + FRAME)
    end
    assert.is_false(s:Chase("iteminfo"))
    -- One that loads something starts the count again.
    s:Hide()
    s:Show()
    for i = 1, 6 do
      w.r = { slots = {}, loading = i % 2 == 0 and 2 or 3 }
      assert.is_true(s:Chase("iteminfo"), "chase " .. i)
      advance(w, C.DEBOUNCE_S + FRAME)
    end
  end)

  it("chases weapon speeds still unread while their count shrinks", function()
    local w = world(1)
    local pending = { 30, 20, 20, 20 }
    w.onStart = function(ww)
      ww.r = { slots = {}, loading = 0, speedPending = pending[math.min(#ww.starts, #pending)] }
      return ww.work
    end
    local s = M.New(w.host)
    s:Show()
    advance(w, 5)
    assert.same({ "show", "speed", "speed" }, startsOf(w))
    assert.is_true(w.starts[2].repoll)
  end)

  it("asks again UNSURE_S after for a verdict the tooltip could not give, while shown", function()
    local w = world(1)
    w.unsure = true
    local s = M.New(w.host)
    s:Show()
    advance(w, C.UNSURE_S - 0.1)
    assert.equal(1, #w.starts)
    w.unsure = false                                       -- the tooltip tells this time
    advance(w, 0.1 + C.DEBOUNCE_S + FRAME)
    assert.equal("poll", w.starts[2].why)
    advance(w, 60)
    assert.equal(2, #w.starts)
  end)

  it("hands each job's reasons to the host as it ends, a request during it with the next", function()
    local w = world(3)
    local s = M.New(w.host)
    s:Show()
    s:Request("scan")
    advance(w, 1)
    assert.same({ "show" }, whysOf(w.ends[1]))
    assert.same({ "scan" }, whysOf(w.ends[2]))
  end)
end)
