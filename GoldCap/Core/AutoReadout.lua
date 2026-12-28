local _, GC = ...

-- What AUTO is doing on DEALS, in plain words: the two short lines under the toolbar's square buttons,
-- what it does now and how many deals it found in the last five minutes, and the block of the tooltip
-- over them and over AUTO (UI/SniperFrame.lua gathers the state and paints). The owner asked for words a
-- player reads at a glance, not the loops' pages and laps (2026-12-28). Pure: it reads plain tables and
-- answers text, and keeps one rolling count of what AUTO did in the last five minutes, fed where each
-- thing happens (Note).
--
-- The state (every field optional; seconds are plain numbers, already measured by the caller):
--   off     AUTO is switched off
--   paused  AUTO is off or held: the chip says why
--   lot     the pointer on a deal's BUY keeps the searches waiting this many seconds more (WoW: Forever)
--   pass    the commodity browse pass: { page } while a page is being read
--   items   the Items board's realm poll (retail): { targets, nextIn }
--   caps    the caps' poll (retail): { count, batch, batches, nextIn }
--   full    the full scan (WoW: Forever): { running, dueIn }
--   gear    the gear loop (WoW: Forever's Items board): { armor, pets, seconds } (seconds: a round is on)
--   counts  { finds, checked, deals } over the last five minutes (Counts)
local AR = {}
GC.AutoReadout = AR

AR.WINDOW_SECONDS = 300
local SEP = " · "

local events = {} -- { at, kind }, oldest first

local function clock(now) return now or (GetTime or time)() end

local function prune(now)
  local keep = 1
  while events[keep] and now - events[keep].at >= AR.WINDOW_SECONDS do keep = keep + 1 end
  if keep > 1 then
    local kept = {}
    for i = keep, #events do kept[#kept + 1] = events[i] end
    events = kept
  end
end

-- The three counts mean the same in both games and nest, each once per appearance:
--   finds    a new hit in the drill queue, or a new row on WoW: Forever's DEALS
--   checked  that find's first live answer (UI/SniperFrame.lua's resolvePrewarm)
--   deals    that answer was a buy (GC.BoardRows.IsBuy: SAFE, BUY, a cap or a group's buy)
-- so deals <= checked <= finds over the same five minutes, but for a find made before the window
-- began: its check, and its deal, count in the window its answer came in, its find in the one
-- before.
function AR.Note(kind, now)
  now = clock(now)
  prune(now)
  events[#events + 1] = { at = now, kind = kind }
end

function AR.Counts(now)
  prune(clock(now))
  local c = { finds = 0, checked = 0, deals = 0 }
  for _, e in ipairs(events) do
    if c[e.kind] then c[e.kind] = c[e.kind] + 1 end
  end
  return c
end

function AR._Reset() events = {} end

local function n(v) return GC.Util.Grouped(v or 0) end
local function secs(v) return n(math.floor((v or 0) + 0.5)) end

-- Whether two states hold the same figures, so the caller writes nothing when nothing moved.
function AR.Same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do
    if not AR.Same(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

-- The first rung `measure` says is no wider than `width`, or nil when none is: never cut.
function AR.Fit(list, width, measure)
  for _, text in ipairs(list or {}) do
    if measure(text) <= width then return text end
  end
  return nil
end

-- The first line: what AUTO does now, then one word for it where the row is short of room.
local function nowRungs(s)
  if s.off then return { GC.L["Not looking for deals"] } end
  if s.lot then
    return { GC.L["Waiting for you to buy, %s s"]:format(n(s.lot)), GC.L["Waiting for you, %s s"]:format(n(s.lot)),
      GC.L["Waiting, %s s"]:format(n(s.lot)) }
  end
  if s.paused then return { GC.L["Paused"] } end
  if s.full and s.full.running then return { GC.L["Scanning the auction house"], GC.L["Scanning"] } end
  local words
  local g, it = s.gear, s.items
  if g then
    words = not g.seconds and GC.L["Looking for new listings"] or g.pets and GC.L["Looking through pets"]
      or g.armor and GC.L["Looking through armor"] or GC.L["Looking through weapons"]
  elseif it and (it.targets or 0) > 0 then
    words = it.nextIn and GC.L["Next check in %s s"]:format(secs(it.nextIn)) or GC.L["Checking %s items"]:format(n(it.targets))
  elseif s.pass and s.pass.page then
    words = GC.L["Looking through the auction house"]
  else
    words = GC.L["Looking for deals"]
  end
  return { words, GC.L["Searching"] }
end

-- How many deals, as the line's figure: "32 deals", "1 deal", "No deals".
local function dealsWord(count)
  if count == 0 then return GC.L["No deals"] end
  if count == 1 then return GC.L["1 deal"] end
  return GC.L["%s deals"]:format(n(count))
end

-- The two lines: { now = rungs, recent = rungs, tone = nil | "warn" | "dim" }. `bright` colours the figure
-- of the second line (UI/SniperFrame.lua passes the text colour; the rest of the line is muted).
function AR.Lines(s, bright)
  s = s or {}
  bright = bright or function(text) return text end
  if s.off then
    return { now = nowRungs(s), recent = { GC.L["Press AUTO to start"] }, tone = "dim" }
  end
  local figure = bright(dealsWord((s.counts or {}).deals or 0))
  return { now = nowRungs(s), tone = s.lot and "warn" or s.paused and "dim" or nil,
    recent = { GC.L["%s in the last 5 min"]:format(figure), GC.L["%s in 5 min"]:format(figure), figure } }
end

-- The tooltip's block: a heading, the three counts as label and figure, then a sentence or two. Each entry
-- is { head = text }, { label, figure } or a plain string.
function AR.Tooltip(s)
  s = s or {}
  local c = s.counts or {}
  local out = { { head = GC.L["AUTO in the last 5 minutes"] },
    { GC.L["Looked cheap"], n(c.finds) },
    { GC.L["Checked at the auctioneer"], n(c.checked) },
    { GC.L["Worth buying"], n(c.deals) } }
  local f = s.full
  if f then
    out[#out + 1] = f.running and GC.L["A full scan is running."]
      or (f.dueIn and f.dueIn > 0) and GC.L["The next full scan is in %s min."]:format(n(math.ceil(f.dueIn / 60)))
      or GC.L["A full scan can start now."]
  end
  local caps = s.caps
  if caps and (caps.count or 0) > 0 then
    out[#out + 1] = GC.L["Your prices: %s"]:format(table.concat({ n(caps.count), caps.nextIn
      and GC.L["next round in %s s"]:format(secs(caps.nextIn)) or GC.L["batch %s of %s"]:format(n(caps.batch), n(caps.batches)) }, " · "))
  end
  return out
end
