-- GoldCap/Core/HeroSchedule.lua: when HERO's engine works, and how much of a frame it takes. WoW:
-- Forever only (GoldCap_Camelot.toc). Pure: the timer, the clocks and the work come from the host
-- (Services/HeroClient_Camelot.lua), so a spec drives it with its own.
--
--   local s = GC.HeroSchedule.New(host)
--   s:Show() / s:Hide()          -- the tab came up (a job at once) / went (everything stops)
--   s:Request(why, o)            -- something moved: one job a moment later, only while shown
--   s:Chase(why, repoll)         -- a request that chases the client, under the give-up rule
--   s:Busy(), s:Running()        -- a job runs or waits to; a job runs (its answer is partial)
--   s:Polling()                  -- the client will be asked again in a moment
--
-- host: after(seconds, fn) (C_Timer.After); clock() milliseconds (debugprofilestop), or nil;
-- now() seconds (GetTime), or nil; start(why, repoll) (read what to weigh, ask again for what the
-- last answer waits on); step(budgetMs) -> true once the job's work is done; result() -> the
-- answer as it stands; render(r); finish(r, whys) as a job ends; unsure() -> whether a verdict
-- the tooltip could not give waits.
--
-- One debounce: requests within DEBOUNCE_S make one job, and those while a job runs make one more
-- after it. While the tab is hidden a request only marks the answer stale: nothing is weighed until
-- it shows, and then at once. A job runs one step of FRAME_MS a frame, painted at most every
-- RENDER_S and always at its end. The give-up rule, for items the client never answers for: while
-- shown, the client is asked again POLL_S after a job ends with items still loading (UNSURE_S for
-- a verdict the tooltip could not give), at most POLL_MAX times an open; a chase (a poll, an
-- item's information arriving, Forever Leveling BiS's change while items load) that ends with no
-- fewer items loading counts one, and after POLL_FLAT in a row nothing chases until the tab opens
-- again. Weapon speeds still unread are chased while their count shrinks.
local _, GC = ...

GC.HeroSchedule = GC.HeroSchedule or {}
local M = GC.HeroSchedule

GC.HeroProf = GC.HeroProf or { on = false }
local Prof = GC.HeroProf

local C = {
  DEBOUNCE_S = 0.25,
  FRAME_MS = 4,
  RENDER_S = 0.25,
  POLL_S = 1,
  POLL_FLAT = 3,
  POLL_MAX = 15,
  UNSURE_S = 10,
}
M.C = C

local Schedule = {}
Schedule.__index = Schedule

function M.New(host)
  return setmetatable({ h = host, shown = false, stale = true, gen = 0, due = false, pollDue = false, polls = 0,
    flat = 0 }, Schedule)
end

-- Whether a job runs, or one waits for the debounce or for the one running: the answer may move.
function Schedule:Busy() return self.job ~= nil or self.due or self.pend ~= nil end

-- Whether a job runs: an answer handed out now is partial (the set may still be the last one's).
function Schedule:Running() return self.job ~= nil end

-- Whether the client is asked again in a moment for what the answer waits on.
function Schedule:Polling() return self.pollDue end

-- Whether the give-up rule still lets a chase run.
function Schedule:canChase() return self.flat < C.POLL_FLAT end

local function at(self)
  local now = self.h.now
  return now and now() or nil
end

-- The job for what is pending: its reasons, the first of them the profiler's.
function Schedule:start(p)
  self.job = { whys = p.whys, chase = p.chase }
  self.stale = false
  self.lastRender = at(self)
  if Prof.on then
    Prof.Reason(p.first)
    Prof.BuildStart()
  end
  self.h.start(p.first, p.repoll)
end

-- The job's next step on the next frame, while the tab is the one that asked.
function Schedule:next()
  local gen = self.gen
  self.h.after(0, function()
    if gen == self.gen then self:frame() end
  end)
end

function Schedule:begin()
  local p = self.pend
  self.pend = nil
  if not p then return end
  self:start(p)
  self:next()
end

function Schedule:paint(r)
  self.lastRender = at(self)
  self.h.render(r or self.h.result())
end

-- One frame's step: the engine's budget, the profiler's frame, a paint at most every RENDER_S.
function Schedule:frame()
  if not self.job then return end
  local clock = self.h.clock
  local t0 = clock and clock()
  local done = self.h.step(C.FRAME_MS)
  if Prof.on then Prof.Step(t0 and math.max(0, clock() - t0) or 0) end
  if done then return self:finish() end
  if not self.quiet then
    local now, last = at(self), self.lastRender
    if now and (not last or now - last >= C.RENDER_S or now < last) then self:paint() end
  end
  self:next()
end

-- A job's end: the give-up rule's count, what follows (a job for what came in meanwhile, the
-- speeds, a poll), then the paint, which reads Busy and Polling as they now are.
function Schedule:finish()
  local job = self.job
  self.job = nil
  local h = self.h
  local r = h.result()
  if Prof.on then Prof.BuildEnd(r) end
  h.finish(r, job.whys)
  local loading = tonumber(r.loading) or 0
  if job.chase and self.lastLoading then
    if loading < self.lastLoading then self.flat = 0 else self.flat = self.flat + 1 end
  end
  self.lastLoading = loading
  if self.pend and not self.due then self:begin() end
  local speeds = tonumber(r.speedPending) or 0
  if speeds > 0 and (self.speedLast == nil or speeds < self.speedLast) then
    self.speedLast = speeds
    self:Request("speed", { repoll = true })
  elseif speeds <= 0 then
    self.speedLast = nil
  end
  if not self:Busy() and not self.pollDue and self.polls < C.POLL_MAX and self:canChase()
      and (loading > 0 or h.unsure()) then
    self.pollDue = true
    local gen = self.gen
    h.after(loading > 0 and C.POLL_S or C.UNSURE_S, function()
      if gen ~= self.gen then return end
      self.pollDue = false
      self.polls = self.polls + 1
      self:Chase("poll", true)
    end)
  end
  if not self.quiet then self:paint(r) end
end

-- why: what asked, for the profiler. o.repoll: ask the client again for what the last answer
-- waits on; o.chase: a chase, counted under the give-up rule; o.fresh: new items to read (a scan),
-- so the give-up rule starts over as at a Show.
function Schedule:Request(why, o)
  if not self.shown then
    self.stale = true
    return
  end
  if o and o.fresh then self.polls, self.flat, self.lastLoading = 0, 0, nil end
  local p = self.pend or { whys = {} }
  self.pend = p
  p.first = p.first or why
  p.whys[why] = true
  p.repoll = p.repoll or (o and o.repoll) == true
  p.chase = p.chase or (o and o.chase) == true
  if self.job or self.due then return end
  self.due = true
  local gen = self.gen
  self.h.after(C.DEBOUNCE_S, function()
    if gen ~= self.gen then return end
    self.due = false
    if not self.job then self:begin() end
  end)
end

-- A request that chases the client: none once the give-up rule has given up. True when made.
function Schedule:Chase(why, repoll)
  if not self.shown then
    self.stale = true
    return false
  end
  if not self:canChase() then return false end
  self:Request(why, { chase = true, repoll = repoll })
  return true
end

-- The tab came up: a fresh give-up rule, and a job at once that asks again for what the last
-- answer waits on, its first step before this returns (the Show paints it), the rest a frame each.
function Schedule:Show()
  if self.job and Prof.on then Prof.BuildEnd(self.h.result()) end
  self.shown, self.gen = true, self.gen + 1
  self.job, self.pend, self.due, self.pollDue = nil, nil, false, false
  self.polls, self.flat, self.speedLast, self.lastLoading = 0, 0, nil, nil
  self:start({ whys = { show = true }, first = "show", repoll = true })
  self.quiet = true
  self:frame()
  self.quiet = false
end

-- The tab went: the job, the debounce and the polls stop where they are; the next Show goes on.
function Schedule:Hide()
  if self.job then
    if Prof.on then Prof.BuildEnd(self.h.result()) end
    self.stale = true
  end
  if self.pend then self.stale = true end
  self.shown, self.gen = false, self.gen + 1
  self.job, self.pend, self.due, self.pollDue = nil, nil, false, false
end
