local _, GC = ...

-- What WoW: Forever's FARM tab (UI/FarmFrame.lua) and the farm window over the game
-- (UI/FarmMini_Camelot.lua) show, from the character's farm record (Core/ForeverFarm.lua): the open
-- session, its best loot and where it went, and the sessions that ended. Pure: every figure is Farm.Totals'; this file picks what each part of the tab shows and
-- words the times. Item and zone names, icons and money are the frame's. Only GoldCap_Camelot.toc
-- loads it.
GC.FarmView = GC.FarmView or {}
local FV = GC.FarmView
local Farm = GC.ForeverFarm

-- Where an item sells better: on the auction house when its cut leaves more than a vendor pays.
local function sellsAt(it)
  return (it.ah and it.ah > it.vendor) and "ah" or "vendor"
end

-- The best items of figures `t`, worth first: the ones worth anything, at most TOP_ITEMS.
local function bestLoot(t)
  local rows = {}
  for _, it in ipairs(t.items) do
    if #rows >= Farm.C.TOP_ITEMS or it.best <= 0 then break end
    rows[#rows + 1] = { id = it.id, n = it.n, q = it.q, worth = it.best, at = sellsAt(it) }
  end
  return rows
end

-- The zones of the open session, time first, at most TOP_ZONES, each with its share of the time
-- the zones counted. Before its second loot no zone has time yet: the zone it started in, else the
-- one the player stands in, with all of it.
local function zones(t, here)
  local total, rows = 0, {}
  for _, z in ipairs(t.zones) do total = total + z.seconds end
  for _, z in ipairs(t.zones) do
    if #rows >= Farm.C.TOP_ZONES then break end
    rows[#rows + 1] = { map = z.map, time = Farm.Duration(z.seconds), share = total > 0 and z.seconds / total or 0 }
  end
  local first = t.map or here
  if #rows == 0 and first then rows[1] = { map = first, time = Farm.Duration(t.seconds), share = 1 } end
  return rows
end

-- When a session ended, `seconds` ago: "Just now" under a minute, else "5m ago", "2h ago".
function FV.Ago(seconds)
  seconds = math.max(0, math.floor(seconds or 0))
  if seconds < 60 then return GC.L["Just now"] end
  return GC.L["%s ago"]:format(GC.Util.FormatElapsedWords(seconds))
end

-- How long a session runs before it has a gold an hour, in minutes.
local function rateMinutes() return math.floor(Farm.C.RATE_SECONDS / 60) end

--- The tab's model for record `r` at `now`. `price(itemID)` prices an item as the farm does
--- (FarmClient's FC.Price), `cfg` is the player's settings (the loot card, gold an hour's basis),
--- `here` the zone the player stands in. An open session idle past IDLE_SECONDS ends here, as
--- anywhere the record is read.
---   { empty = true when nothing was ever farmed,
---     card = { on, min },                          -- the loot card, for the empty tab
---     now = nil | { t (Totals), time, here, wait (gold an hour's "in 3 min") | nil, after,
---                   basis (the sentence), loot, zones },
---     past = { { key, t, when, time, map, under (no gold an hour) | nil, loot }, ... } }
function FV.Build(r, now, price, cfg, here)
  local basis = Farm.Basis(cfg)
  local vm = { past = {}, card = { on = Farm.CardOn(cfg), min = Farm.CardMin(cfg) } }
  local s = r and Farm.Current(r, now, price) or nil
  if s then
    local t = Farm.Totals(s, price, basis, now)
    local n = {
      t = t, time = Farm.Duration(t.seconds), basis = Farm.BasisLine(t.basis), loot = bestLoot(t),
      zones = zones(t, here), here = here or (t.zones[1] and t.zones[1].map) or t.map,
      after = GC.L["shows after %d min"]:format(rateMinutes()),
    }
    if not t.perHour then
      n.wait = GC.L["in %d min"]:format(math.max(1, math.ceil((Farm.C.RATE_SECONDS - t.seconds) / 60)))
    end
    vm.now = n
  end
  for _, p in ipairs(r and r.past or {}) do
    local t = Farm.Totals(p, price, basis)
    vm.past[#vm.past + 1] = {
      key = p.start, t = t, when = FV.Ago(now - (p.ended or now)), time = Farm.Duration(t.seconds),
      map = (t.zones[1] and t.zones[1].map) or t.map, loot = bestLoot(t),
      under = not t.perHour and GC.L["under %d min"]:format(rateMinutes()) or nil,
    }
  end
  vm.empty = vm.now == nil and #vm.past == 0
  return vm
end

-- The farm window over the game (UI/FarmMini_Camelot.lua) ------------------------------------------

-- Its clock: "09:11", "1:02:05" past an hour. Figures only, so no language needs it.
function FV.Clock(seconds)
  seconds = math.max(0, math.floor(seconds or 0))
  local h, m, s = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60
  if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
  return ("%02d:%02d"):format(m, s)
end

-- How many ended sessions with a gold an hour the usual needs: one or two say nothing of a habit.
FV.USUAL_MIN = 3

-- The player's usual gold an hour: the median of the ended sessions of `r` that had one, `shown` left
-- out (the ended session on screen is not compared with itself). nil from fewer than USUAL_MIN.
local usualMemo = setmetatable({}, { __mode = "k" })
local function usual(r, shown, price, basis)
  -- Ended sessions never change: the usual is read again only when the list or the basis moves.
  local memo = usualMemo[r]
  if memo and memo.first == r.past[1] and memo.n == #r.past and memo.shown == shown and memo.basis == basis then
    return memo.value
  end
  local value = nil
  local rates = {}
  for _, p in ipairs(r.past or {}) do
    if p ~= shown then
      local rate = Farm.Totals(p, price, basis).perHour
      if rate then rates[#rates + 1] = rate end
    end
  end
  local n = #rates
  if n >= FV.USUAL_MIN then
    table.sort(rates)
    value = n % 2 == 1 and rates[(n + 1) / 2] or math.floor((rates[n / 2] + rates[n / 2 + 1]) / 2)
  end
  usualMemo[r] = { first = r.past[1], n = #r.past, shown = shown, basis = basis, value = value }
  return value
end

-- How long after the clock's last reading the window's clock runs on: two of FarmClient's looks.
-- Past it the player has stood still, and the window stops the clock there (paused) rather than
-- run it to the clock's gap and then take those minutes back, as the record does.
FV.STILL_SECONDS = 2 * Farm.C.POLL_SECONDS

--- The window's model for record `r` at `now` (`price` and `cfg` as Build's). nil without a record;
--- { state = "none" } before the first loot; else the open session, or the last that ended:
---   { state = "running" | "ended", t (Totals at now), clock ("09:11"), time ("9m"), map (the zone it
---     spent most time in, else the one it started in), loot (best, as Build's),
---     paused (running, and the player has stood still past STILL_SECONDS: the clock stands),
---     wait ("in 3 min": running without a gold an hour yet) | nil,
---     under ("under 5 min": ended without one) | nil, ago ("2h ago": ended) | nil,
---     usual = { perHour, pct (gold an hour against it, rounded) } | nil }
--- An open session idle past IDLE_SECONDS ends here, as anywhere the record is read.
function FV.Mini(r, now, price, cfg)
  if not r then return nil end
  local s = Farm.Latest(r, now, price)
  if not s then return { state = "none" } end
  local basis = Farm.Basis(cfg)
  local still = not s.ended and type(s.last) == "number" and now - s.last > FV.STILL_SECONDS
  local t = Farm.Totals(s, price, basis, still and s.last + FV.STILL_SECONDS or now)
  local m = {
    state = t.open and "running" or "ended", t = t, clock = FV.Clock(t.seconds), time = Farm.Duration(t.seconds),
    map = (t.zones[1] and t.zones[1].map) or t.map, loot = bestLoot(t), paused = false,
  }
  if t.open then
    m.paused = still
    if not t.perHour then
      m.wait = GC.L["in %d min"]:format(math.max(1, math.ceil((Farm.C.RATE_SECONDS - t.seconds) / 60)))
    end
  else
    m.ago = FV.Ago(now - (t.ended or now))
    if not t.perHour then m.under = GC.L["under %d min"]:format(rateMinutes()) end
  end
  if t.perHour then
    local u = usual(r, s, price, basis)
    if u and u > 0 then m.usual = { perHour = u, pct = math.floor((t.perHour / u - 1) * 100 + 0.5) } end
  end
  return m
end
