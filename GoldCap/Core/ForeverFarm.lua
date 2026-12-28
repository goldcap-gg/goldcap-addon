local _, GC = ...

-- WoW: Forever's farm session (decision 8 of the farm design, wow-auction
-- .superpowers/sdd/2026-12-06-reach/farm.md): what one stretch of farming brought in, and how fast.
-- Pure: Services/FarmClient_Camelot.lua reads the client and hands in the clock, the zone, the coin,
-- each item, each source and the prices; nothing here calls the game. Only GoldCap_Camelot.toc loads it.
--
-- A session starts at the first loot. It ends after IDLE_SECONDS without loot, at the next login
-- (a logout ends it), or on /gc farm reset, and the next loot starts a new one. Its time is played
-- time from its first loot to its last: the adapter reads the clock at each loot and every
-- POLL_SECONDS while the player moves, fights or casts, and a silence counts for its first
-- STILL_SECONDS, the rest is time away. Time after the last loot is not the farm's: it waits in
-- `played` and `pz` and is kept only when another loot follows.
--
-- Its worth: the coin, and each item at a vendor and on the auction house after its cut, priced
-- the way the bags are (GC.ForeverValue.StackValue: a bound item at a vendor only). An open
-- session is priced as the prices stand now, so a scan after the loot prices it; an ended one
-- keeps the figures it had when it ended. Gold an hour is the coin plus the items at the player's
-- pick (Basis): each item at the better of the two (the default, as the bags' "best"), at a vendor,
-- or on the auction house.
--
-- Per character. The companion shares them, and only once the player was told and while they leave it
-- on (Farm.Share): GoldCapDB.forever.farm[<character GUID>] =
--   { v = 1, cur = <session> | nil, past = { <session>, ... } }      past: newest first, at most KEEP
--   session = { start, lastLoot, loots, coin (copper), lootPlayed (seconds, the session's time),
--     map = <uiMapID of its first loot> | nil,
--     lvl = <the player's level>, class = "ROGUE" | nil,  -- at its latest loot
--     sk = { mining = 150, herbalism = 80 } | nil,        -- gathering skill then, only what they know
--     party = <the most in the group at a loot, 1 alone> | nil,
--     inst = <instance id> | nil,               -- when every loot was in that one instance
--     k = { m = creatures looted, s = skinned, n = herbs, veins and chests } | nil, -- sources, not windows
--     pts = { ["<uiMapID>:<x>:<y>:<m|s|n>:<creature or object id>"] = loots } | nil,
--       -- where on the zone's map, x and y in half percents from its top left, 0 to 200
--     last, played, pz = { [uiMapID] = s }      -- the clock, and the time since the last loot
--     zones = { [uiMapID] = seconds }, items = { [itemID] = { n = units, q = quality, b = true (bound) } },
--     ended = <epoch of its last loot> | nil }  -- set when it ends, with each item's v and a
GC.ForeverFarm = GC.ForeverFarm or {}
local Farm = GC.ForeverFarm

local C = {
  VERSION = 1,
  IDLE_SECONDS = 600,  -- ten minutes without loot end a session
  KEEP = 10,           -- ended sessions kept per character
  RATE_SECONDS = 300,  -- gold an hour only from five minutes farmed: two quick loots say nothing
  POLL_SECONDS = 15,   -- how often the adapter looks whether the player moves, fights or casts
  STILL_SECONDS = 30,  -- two looks: past them the player stands still, and the clock stands too
  RARE = 3,            -- Enum.ItemQuality.Rare: a card for rare and better, whatever its price
  CARD_MIN = 10000,    -- a card for one unit worth 1g or more after the cut, unless the player says
  QUEUE_MAX = 3,       -- cards waiting behind the one on screen
  TOP_ITEMS = 3, TOP_ZONES = 3,
  MAX_POINTS = 400,    -- spots kept per session (pts); past it only those already there count on
}
Farm.C = C

local function stackValue(units, vendorUnit, mv, bound)
  return GC.ForeverValue.StackValue(units, vendorUnit, mv, bound)
end

-- The character's record in `prefs` (GoldCapDB.forever), made on first use. nil without a
-- character, and for a record of a version this code does not know, which is never written.
function Farm.Record(prefs, guid)
  if type(prefs) ~= "table" or type(guid) ~= "string" or guid == "" then return nil end
  if type(prefs.farm) ~= "table" then prefs.farm = {} end
  local r = prefs.farm[guid]
  if type(r) ~= "table" then
    r = { v = C.VERSION, past = {} }
    prefs.farm[guid] = r
  end
  if r.v ~= C.VERSION then return nil end
  if type(r.past) ~= "table" then r.past = {} end
  if type(r.cur) ~= "table" then r.cur = nil end
  return r
end

-- The player's settings (settings.sniper): whether a card shows, from what worth, and how gold an
-- hour counts the items. Unset is on, 1g, the better of the two.
function Farm.CardOn(cfg) return not (type(cfg) == "table" and cfg.lootCard == false) end

function Farm.CardMin(cfg)
  local v = type(cfg) == "table" and cfg.lootCardMin or nil
  return (type(v) == "number" and v >= 0) and math.floor(v) or C.CARD_MIN
end

local BASES = { best = true, vendor = true, ah = true }
function Farm.Basis(cfg)
  local v = type(cfg) == "table" and cfg.farmBasis or nil
  return BASES[v] and v or "best"
end

local function newSession(now)
  return { start = now, lastLoot = now, loots = 0, coin = 0, lootPlayed = 0, last = now, played = 0,
    pz = {}, zones = {}, items = {}, k = { m = 0, s = 0, n = 0 } }
end

-- What the clock ran from its last reading to `now`: it stands once the player has stood still for
-- STILL_SECONDS, and goes on from there.
local function ran(s, now)
  if type(s.last) ~= "number" or now < s.last then return 0 end
  return math.min(now - s.last, C.STILL_SECONDS)
end

-- A reading of the session's clock at `now`, the player in zone `map`: what it adds waits in
-- `played` and `pz` until a loot keeps it.
local function tick(s, now, map)
  s.pz = type(s.pz) == "table" and s.pz or {}
  local added = ran(s, now)
  s.played, s.last = (s.played or 0) + added, now
  if added > 0 and type(map) == "number" and map > 0 then s.pz[map] = (s.pz[map] or 0) + added end
end

-- Ends the open session and keeps it first in `past`, each item at the price `price(itemID)`
-- gives now (its vendor price and AH value a unit, either nil). A session with no loot is dropped.
-- Answers the session kept.
function Farm.Close(r, price)
  local s = r and r.cur
  if not s then return nil end
  r.cur = nil
  if (s.loots or 0) == 0 then return nil end
  s.ended = s.lastLoot
  s.last, s.played, s.pz = nil, nil, nil
  for id, it in pairs(s.items or {}) do
    local vendorUnit, mv = price(id)
    local v, a = stackValue(it.n, vendorUnit, mv, it.b)
    it.v, it.a = v, a or false
  end
  table.insert(r.past, 1, s)
  while #r.past > C.KEEP do table.remove(r.past) end
  return s
end

-- The open session at `now`, after ending one whose last loot is IDLE_SECONDS behind. nil when
-- none is open.
function Farm.Current(r, now, price)
  local s = r and r.cur
  if s and now - (s.lastLoot or now) > C.IDLE_SECONDS then
    Farm.Close(r, price)
    return nil
  end
  return s
end

-- The open session, else the last one that ended. nil before the first loot.
function Farm.Latest(r, now, price)
  return Farm.Current(r, now, price) or (r and r.past[1]) or nil
end

-- Whether sessions go to goldcap.gg, for every character of the save: nil until the player
-- has been told (FC.MaybeShareIntro), then true, or false once they turned it off. Only true shares.
function Farm.Share(prefs)
  if type(prefs) ~= "table" or type(prefs.farmShare) ~= "boolean" then return nil end
  return prefs.farmShare
end

function Farm.SetShare(prefs, on)
  if type(prefs) == "table" then prefs.farmShare = on == true end
end

-- What is shared, in full, for the switch's tooltip; and the one line in chat, with where to stop it.
function Farm.ShareText()
  return GC.L["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."]
end
function Farm.ShareLine()
  return GC.L["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] .. " " .. GC.L["Turn it off in %s."]:format(GC.L["Settings"] .. " > " .. GC.L["Loot and farm"])
end

-- Who looted and where, at one loot: { lvl, class, sk, party, inst }, each nil when the client did not
-- say. `party` and `inst` speak for every loot of the session, so they start with it: one begun
-- before this was kept, or whose first loot had no answer, stays without.
local function stamp(s, who, first)
  s.lvl, s.class, s.sk = who.lvl or s.lvl, who.class or s.class, who.sk or s.sk
  if first then
    s.party, s.inst = who.party, who.inst
    return
  end
  if s.party and who.party then s.party = math.max(s.party, who.party) end
  if s.inst ~= who.inst then s.inst = nil end
end

-- A loot window opened at `now`, the player in zone `map`: it starts a session when none is open,
-- and the time since the last loot becomes the session's. `who`: see stamp. Answers the session.
function Farm.Loot(r, now, map, price, who)
  local s = Farm.Current(r, now, price)
  if not s then
    s = newSession(now)
    -- Where it started: the zones count time from the second loot on, so a session of one loot
    -- still says where it was.
    if type(map) == "number" and map > 0 then s.map = map end
    r.cur = s
  else
    tick(s, now, map)
    s.lootPlayed = s.played
    for m, seconds in pairs(s.pz) do s.zones[m] = (s.zones[m] or 0) + seconds end
    s.pz = {}
  end
  stamp(s, type(who) == "table" and who or {}, s.loots == 0)
  s.lastLoot, s.loots = now, (s.loots or 0) + 1
  return s
end

-- The player moved, fought or cast at `now`: the clock runs on. Nothing without an open session.
function Farm.Activity(r, now, map, price)
  local s = Farm.Current(r, now, price)
  if s then tick(s, now, map) end
  return s
end

-- Coin taken from a loot window.
function Farm.Coin(s, copper)
  if type(s) == "table" and type(copper) == "number" and copper > 0 then
    s.coin = (s.coin or 0) + math.floor(copper)
  end
end

-- The sources one loot window added (GC.ForeverLoot.Fresh), looted at `x` and `y` (0 to 1) of zone
-- `map`'s map; a place the client did not say, or 0 and 0, costs them their spot and not their count.
-- A session begun before kinds were kept stays without: its counts would not be the whole of it.
function Farm.Sources(s, fresh, map, x, y)
  if type(s) ~= "table" or type(s.k) ~= "table" then return end
  for _, b in ipairs(fresh) do s.k[b.kind] = (s.k[b.kind] or 0) + 1 end
  if not (type(map) == "number" and map > 0 and type(x) == "number" and type(y) == "number") then return end
  if not (x >= 0 and x <= 1 and y >= 0 and y <= 1) or (x == 0 and y == 0) then return end
  s.pts = type(s.pts) == "table" and s.pts or {}
  local kept = 0
  for _ in pairs(s.pts) do kept = kept + 1 end
  for _, b in ipairs(fresh) do
    local key = ("%d:%d:%d:%s:%d"):format(map, math.floor(x * 200 + 0.5), math.floor(y * 200 + 0.5), b.kind, b.id)
    if s.pts[key] then
      s.pts[key] = s.pts[key] + 1
    elseif kept < C.MAX_POINTS then
      s.pts[key], kept = 1, kept + 1
    end
  end
end

-- `units` of item `id` taken from a loot window, of `quality`, bound to the player or not.
function Farm.Receive(s, id, units, quality, bound)
  if type(s) ~= "table" or type(id) ~= "number" or type(units) ~= "number" or units <= 0 then return end
  local it = s.items[id] or { n = 0 }
  it.n = it.n + math.floor(units)
  if type(quality) == "number" then it.q = quality end
  if bound then it.b = true end
  s.items[id] = it
end

-- What one stack received is worth now, for its card: the vendor's total, the auction house's after
-- its cut (nil: no price, or bound), the better of the two, and one unit's better of the two.
function Farm.Worth(units, vendorUnit, mv, bound)
  local vendor, ah = stackValue(units, vendorUnit, mv, bound)
  local unitVendor, unitAh = stackValue(1, vendorUnit, mv, bound)
  return { units = units, vendor = vendor, ah = ah, best = math.max(vendor, ah or 0),
    unit = math.max(unitVendor, unitAh or 0) }
end

-- Whether an item received earns a card: rare or better, or one unit worth `threshold` or more.
function Farm.Notable(worth, quality, threshold)
  if type(quality) == "number" and quality >= C.RARE then return true end
  return type(worth) == "table" and worth.unit > 0 and worth.unit >= (threshold or C.CARD_MIN)
end

local function byWorth(a, b)
  if a.best ~= b.best then return a.best > b.best end
  if a.n ~= b.n then return a.n > b.n end
  return a.id < b.id
end

local function bySeconds(a, b)
  if a.seconds ~= b.seconds then return a.seconds > b.seconds end
  return a.map < b.map
end

-- The session's time at `now`: an ended one's, its first loot to its last; an open one's, what it
-- would be if a loot came now (Farm.Loot's tick), so a window open on it runs on while the player
-- farms, stands while they stand still and never goes back. Without `now`, the time at the last loot.
function Farm.LiveSeconds(s, now)
  local kept = s.lootPlayed or 0
  if s.ended or type(now) ~= "number" then return kept end
  return math.max(kept, (s.played or 0) + ran(s, now))
end

-- The session's figures: time (at `now`, Farm.LiveSeconds; at its last loot without `now`), coin,
-- its items at a vendor, on the auction house after its cut and at the better of the two, how many
-- items the auction house has no price for (gear the player can still sell; poor items it never
-- takes are not counted), gold an hour on `basis` (nil before RATE_SECONDS), its items and zones,
-- worth and time first, and the zone of its first loot (map).
function Farm.Totals(s, price, basis, now)
  local t = { coin = s.coin or 0, vendor = 0, ah = 0, best = 0, unpriced = 0, seconds = Farm.LiveSeconds(s, now),
    loots = s.loots or 0, open = s.ended == nil, start = s.start, lastLoot = s.lastLoot, ended = s.ended,
    map = s.map, items = {}, zones = {} }
  for id, it in pairs(s.items or {}) do
    local v, a
    if s.ended then
      v, a = it.v or 0, it.a or nil
    else
      local vendorUnit, mv = price(id)
      v, a = stackValue(it.n, vendorUnit, mv, it.b)
    end
    t.vendor = t.vendor + v
    if a then
      t.ah = t.ah + a
    elseif not it.b and it.q ~= 0 then
      t.unpriced = t.unpriced + 1
    end
    local best = math.max(v, a or 0)
    t.best = t.best + best
    t.items[#t.items + 1] = { id = id, n = it.n, q = it.q, vendor = v, ah = a, best = best }
  end
  table.sort(t.items, byWorth)
  for map, seconds in pairs(s.zones or {}) do t.zones[#t.zones + 1] = { map = map, seconds = seconds } end
  table.sort(t.zones, bySeconds)
  t.basis = BASES[basis] and basis or "best"
  t.value = t[t.basis]
  t.total = t.coin + t.value
  if t.seconds >= C.RATE_SECONDS then t.perHour = math.floor(t.total * 3600 / t.seconds) end
  return t
end

-- "45s", "42m", "1h 5m", in the player's language (the units GC.Util.FormatElapsedWords writes).
function Farm.Duration(seconds)
  seconds = math.max(0, math.floor(seconds or 0))
  if seconds < 60 then return GC.L["%ds"]:format(seconds) end
  local minutes = math.floor(seconds / 60)
  if minutes < 60 then return GC.L["%dm"]:format(minutes) end
  local hours, rest = math.floor(minutes / 60), minutes % 60
  if rest == 0 then return GC.L["%dh"]:format(hours) end
  return GC.L["%dh"]:format(hours) .. " " .. GC.L["%dm"]:format(rest)
end

-- What gold an hour counts, in a sentence, for `basis`.
function Farm.BasisLine(basis)
  if basis == "vendor" then return GC.L["Gold an hour counts the coin and the items at a vendor."] end
  if basis == "ah" then return GC.L["Gold an hour counts the coin and the items on the AH after its cut."] end
  return GC.L["Gold an hour counts the coin and each item at the better of a vendor and the AH."]
end

-- /gc farm's lines for figures `t` (Totals). `names.item(id)` and `names.zone(map)` name them (nil:
-- left out), `coin(copper)` writes money.
function Farm.Lines(t, names, coin)
  local lines = {}
  local time = Farm.Duration(t.seconds)
  if t.open then
    lines[1] = t.perHour and GC.L["Farming now: %s, %s an hour."]:format(time, coin(t.perHour))
      or GC.L["Farming now: %s. Gold an hour shows after 5 minutes of farming."]:format(time)
  else
    lines[1] = t.perHour and GC.L["Last farm: %s, %s an hour."]:format(time, coin(t.perHour))
      or GC.L["Last farm: %s, too short for gold an hour."]:format(time)
  end
  lines[#lines + 1] = GC.L["Coin %s. Items: %s at a vendor, %s on the AH after its cut."]:format(
    coin(t.coin), coin(t.vendor), coin(t.ah))
  lines[#lines + 1] = Farm.BasisLine(t.basis)
  if t.unpriced > 0 then
    lines[#lines + 1] = GC.L["%d items have no AH price yet: scan the auction house."]:format(t.unpriced)
  end
  local best = {}
  for _, it in ipairs(t.items) do
    if #best >= C.TOP_ITEMS or it.best <= 0 then break end
    local name = names.item(it.id)
    if name then best[#best + 1] = GC.L["%s x%d (%s)"]:format(name, it.n, coin(it.best)) end
  end
  if #best > 0 then lines[#lines + 1] = GC.L["Best loot: %s."]:format(table.concat(best, ", ")) end
  local where = {}
  for _, z in ipairs(t.zones) do
    if #where >= C.TOP_ZONES then break end
    local name = names.zone(z.map)
    if name then where[#where + 1] = name .. " " .. Farm.Duration(z.seconds) end
  end
  if #where > 0 then lines[#lines + 1] = GC.L["Where: %s."]:format(table.concat(where, ", ")) end
  if t.open then lines[#lines + 1] = GC.L["Type /gc farm reset to start a new session."] end
  return lines
end

-- The loot cards (UI/LootCard_Camelot.lua): one on screen (q.showing), the rest waiting in order
-- (q.waiting). A card is { id, units, vendor, ah, best, ... } (Worth plus what draws it). A second
-- of an item on screen or waiting joins its card, the units and the worth added up; past QUEUE_MAX
-- waiting, the card worth the least goes. Answers "showing" or "waiting", where the card went.
local function join(into, card)
  into.units = (into.units or 0) + (card.units or 0)
  into.vendor = (into.vendor or 0) + (card.vendor or 0)
  if into.ah or card.ah then into.ah = (into.ah or 0) + (card.ah or 0) end
  into.best = math.max(into.vendor, into.ah or 0)
end

function Farm.Enqueue(q, card)
  q.waiting = q.waiting or {}
  if q.showing and q.showing.id == card.id then
    join(q.showing, card)
    return "showing"
  end
  for _, w in ipairs(q.waiting) do
    if w.id == card.id then
      join(w, card)
      return "waiting"
    end
  end
  q.waiting[#q.waiting + 1] = card
  if #q.waiting > C.QUEUE_MAX then
    local low = 1
    for i, w in ipairs(q.waiting) do
      if (w.best or 0) < (q.waiting[low].best or 0) then low = i end
    end
    table.remove(q.waiting, low)
  end
  return "waiting"
end

-- The next card to show, now on screen; nil when none waits.
function Farm.NextCard(q)
  q.waiting = q.waiting or {}
  q.showing = table.remove(q.waiting, 1)
  return q.showing
end
