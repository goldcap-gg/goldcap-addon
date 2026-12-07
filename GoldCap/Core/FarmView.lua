local _, GC = ...

-- What WoW: Forever's FARM tab (UI/FarmFrame.lua) shows, from the character's farm record
-- (Core/ForeverFarm.lua): the open session, its best loot and where it went, and the sessions that
-- ended. Pure: every figure is Farm.Totals'; this file picks what each part of the tab shows and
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
