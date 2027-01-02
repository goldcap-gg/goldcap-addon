local _, GC = ...

GC.ImportString = { MAX_LEN = 60000, REGION_MAX_LEN = 6000000 }

-- The one list of regions this addon understands, shared with Core/Data.lua's region
-- detection. Mirrors regionSchema in packages/schema (us/eu/kr/tw): the server has
-- emitted kr and tw import strings ever since those regions started ingesting, and
-- the companion app has known them for as long -- this list refusing them was the
-- only reason those two regions never worked.
GC.ImportString.REGIONS = { us = true, eu = true, kr = true, tw = true }

-- Section readers, shared by Parse (GCS1) and ParseRegion (GCM1): one grammar per section
-- letter, whichever wire carries it. Each fills `into` and returns how many entries it read.

-- I: the 4th field (trend) is a signed 24h market-value momentum percent; it only ever rides
-- alongside a sold figure (see itemToken's comment in packages/tsm), so a bare "id=mv" or
-- "id=mv=sold" token still parses identically to before this field existed.
local function readItems(body, into)
  local n = 0
  for id, mv, sold, trend in body:gmatch("(%d+)=(%d+)=?([%d%.]*)=?(%-?%d*)") do
    local entry = { m = tonumber(mv) }
    if sold ~= "" then entry.s = tonumber(sold) end
    if trend ~= "" then entry.t = tonumber(trend) end
    into[tonumber(id)] = entry
    n = n + 1
  end
  return n
end

-- I, as GCM1 reads it: the same three token shapes the site writes (id=mv, id=mv=sold,
-- id=mv=sold=trend), each token matched whole. readItems' pattern is unanchored, so on a digit
-- run with no "=" it restarts at every position and backtracks through the rest of the run:
-- quadratic, which Parse's 60,000-character cap keeps to seconds and the payload's 6,000,000
-- would turn into hours of a frozen load. Here every pattern is anchored and no two adjacent
-- captures can take the same characters, so a token costs one scan, and a malformed one drops
-- itself -- and stays out of counts.items -- like a malformed V, Q, R or M token does. readItems
-- itself stays as it is: GCS1 is frozen, and so is what Parse reads.
local function readItemTokens(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, mv, tail = token:match("^(%d+)=(%d+)(.*)$")
    local sold, trend
    if id and tail ~= "" then
      sold, trend = tail:match("^=([%d%.]+)=(%-?%d+)$")
      if not sold then sold = tail:match("^=([%d%.]+)$") end
      if not sold then id = nil end
    end
    if id then
      local entry = { m = tonumber(mv) }
      if sold then entry.s = tonumber(sold) end
      if trend then entry.t = tonumber(trend) end
      into[tonumber(id)] = entry
      n = n + 1
    end
  end
  return n
end

-- V: verification tokens are deliberately independent from I tokens. A malformed safety record
-- must not hide its matching market value: it simply leaves that item unverified.
local function readFacts(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, sourceAt, stressUnit, sellThroughBps, liquidityConfidence, currentQty,
        listings, observations, madBps, flags = token:match(
          "^(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)$")
    if id then
      into[tonumber(id)] = {
        sourceAt = tonumber(sourceAt),
        stressUnit = tonumber(stressUnit),
        sellThroughBps = tonumber(sellThroughBps),
        liquidityConfidence = tonumber(liquidityConfidence),
        currentQty = tonumber(currentQty),
        listings = tonumber(listings),
        observations = tonumber(observations),
        madBps = tonumber(madBps),
        flags = tonumber(flags),
      }
      n = n + 1
    end
  end
  return n
end

-- Q (p25 over listings) and R (reach24), copper per commodity: the Sell tab's ceilings for
-- posting above the cheapest ask (Flips.RecommendPost) -- R first, Q the fallback. Anchored per
-- token, a malformed token dropping itself and nothing else; sections of their own because the
-- I parser above is not anchored, and builds that predate them skip unknown sections cleanly.
-- Optional in both directions: a site build that predates R emits none and the Sell tab falls
-- back to Q.
local function readPrices(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, copper = token:match("^(%d+)=(%d+)$")
    if id then
      into[tonumber(id)] = tonumber(copper)
      n = n + 1
    end
  end
  return n
end

-- T: region reference price per REALM item (copper), plus the item level of the variant it was
-- measured on (0 when unknown or when the item has no item level at all). Realm items only: a
-- commodity carries a V fact instead, and the server excludes commodities here. What lets the
-- key poll (Core/KeyPoll.lua) judge gear, pets and recipes against something other than this
-- one realm's own median -- see Core/Trigger.lua's ForRealm. Anchored per token exactly like Q
-- and R.
local function readTargets(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, ref, ilvl = token:match("^(%d+)=(%d+)=(%d+)$")
    if id then
      into[tonumber(id)] = { ref = tonumber(ref), ilvl = tonumber(ilvl) }
      n = n + 1
    end
  end
  return n
end

-- M (GCM1 only): a realm item's region median and the listings it was measured over -- the
-- tooltip role the bundled table's realm entries play (`m`, `l`), from this hour instead of
-- release day. Anchored per token like Q, R and T. Two flat maps, id -> median and id -> listings:
-- a { m, l } table per item held twice the memory for a region's tens of thousands of them.
local function readRefs(body, medians, listingsInto)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, median, listings = token:match("^(%d+)=(%d+)=(%d+)$")
    if id then
      id = tonumber(id)
      medians[id] = tonumber(median)
      listingsInto[id] = tonumber(listings)
      n = n + 1
    end
  end
  return n
end

-- X (GCM1 only): what each version of an item sold per piece (crafted gear, tools, bags) sold for
-- over the last 7 days across the region, `itemId=<version>.<ilvl>.<sales>.<realms>.<median>/...`:
-- the version is its crafting quality, 0 for an item without ranks (and then 1..5); the item level
-- 0 when unknown; the median in copper. An item with nothing after `=` sold nothing this week but
-- is still sold per piece. Anchored per token like M; a version whose five fields are not all whole
-- numbers is dropped alone, and an item token with none left is not counted.
local function readCrafted(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, rest = token:match("^(%d+)=(.*)$")
    if id then
      local versions, kept, given = {}, 0, 0
      for part in rest:gmatch("[^/]+") do
        given = given + 1
        local v, ilvl, sales, realms, median = part:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)%.(%d+)$")
        v = tonumber(v)
        if v and v <= 5 then
          versions[v] = { ilvl = tonumber(ilvl), sales = tonumber(sales), realms = tonumber(realms),
            median = tonumber(median) }
          kept = kept + 1
        end
      end
      if kept > 0 or (given == 0 and rest == "") then
        into[tonumber(id)] = versions
        n = n + 1
      end
    end
  end
  return n
end

-- F (GCM1 only): a realm item that trades, `itemId=refCopper=sales7d=saleRealms7d`. refCopper is
-- the price a deal on it is measured against: the low quarter of what a unit SOLD for over the
-- last 7 days across the region's realms (the site's realm sales tape; the median until site
-- 1.74.1), with the sales and realms behind it. All four positive. Anchored per
-- token like M: a malformed token drops itself and is not counted.
local function readFlips(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, ref, sales, realms = token:match("^(%d+)=(%d+)=(%d+)=(%d+)$")
    id, ref, sales, realms = tonumber(id), tonumber(ref), tonumber(sales), tonumber(realms)
    if id and id > 0 and ref > 0 and sales > 0 and realms > 0 then
      into[id] = { ref = ref, sales7d = sales, realms = realms }
      n = n + 1
    end
  end
  return n
end

-- U (GCM1 only): a rare find, listed on many realms and rarely sold, which the site gives no price.
-- `itemId=sales30d=lastSaleCopper=lastSoldAgeHours=realmsListed=floorMin=floorP10=floorP25`: the
-- sales seen in 30 days, the last one's price per unit and its age in whole hours before the
-- payload's ts (0 and 0 when there was none), then how many realms list it and the min, 10th and
-- 25th percentile of those realms' cheapest listings. All whole; the id, the realm count and the
-- three floors positive. Anchored per token like F.
local function readRares(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local f = { token:match("^(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)=(%d+)$") }
    for i = 1, #f do f[i] = tonumber(f[i]) end
    local id = f[1]
    if id and id > 0 and f[5] > 0 and f[6] > 0 and f[7] > 0 and f[8] > 0 then
      into[id] = { sales30d = f[2], lastSaleCopper = f[3], lastSoldAgeHours = f[4], realmsListed = f[5],
        floorMin = f[6], floorP10 = f[7], floorP25 = f[8] }
      n = n + 1
    end
  end
  return n
end

-- L (GCM1 only): the item level a flip was priced at, `itemId=ilvl`, only for the flips that name
-- one (armor and weapons, priced at the level that sold most). A section of its own rather than a
-- fifth F field: readFlips above is anchored at four, and a fifth would have dropped every flip in
-- the builds already installed. Both positive.
local function readLevels(body, into)
  for token in body:gmatch("[^,]+") do
    local id, ilvl = token:match("^(%d+)=(%d+)$")
    id, ilvl = tonumber(id), tonumber(ilvl)
    if id and id > 0 and ilvl > 0 then into[id] = ilvl end
  end
end

-- C (GCM1 only): a connected realm of the region, `realmId=Display Name=key|key|...`: the name to
-- show, then every name the client may print for any of its member realms, keyed the way
-- GC.SellRoute.Key keys GetRealmName(). Two flat maps, id -> name and key -> id. A realm name holds
-- none of , ; = | and the site refuses one that would.
local function readRealms(body, names, keys)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, name, keyList = token:match("^(%d+)=([^=]+)=([^=]+)$")
    id = tonumber(id)
    if id and id > 0 then
      names[id] = name
      for key in keyList:gmatch("[^|]+") do keys[key] = id end
      n = n + 1
    end
  end
  return n
end

-- S (GCM1 only): a realm a flip sells on within a week, `itemId=realmId=listCopper=daysTenths=own`:
-- what to list it at there, tenths of a day until it sells, and 1 when that realm's own sales
-- priced it (else the region's price and the realm's appetite did). An item's tokens come best net
-- first and stay in that order. All positive, own 0 or 1. Counts the items, not the tokens.
local function readSpots(body, into)
  local n = 0
  for token in body:gmatch("[^,]+") do
    local id, realm, list, tenths, own = token:match("^(%d+)=(%d+)=(%d+)=(%d+)=([01])$")
    id, realm, list, tenths = tonumber(id), tonumber(realm), tonumber(list), tonumber(tenths)
    if id and id > 0 and realm > 0 and list > 0 and tenths > 0 then
      local spots = into[id]
      if not spots then
        spots = {}
        into[id] = spots
        n = n + 1
      end
      spots[#spots + 1] = { realmId = realm, list = list, days = tenths / 10, own = own == "1" }
    end
  end
  return n
end

-- K (GCM1 only): a flip's fifth cheapest realm floor at its priced level, and over how many realms,
-- `itemId=floor5thCopper=realmsListed`. A realm whose cheapest listing is at or under it is among
-- the five cheapest to buy on. All positive.
local function readCheap(body, into)
  for token in body:gmatch("[^,]+") do
    local id, floor5th, realms = token:match("^(%d+)=(%d+)=(%d+)$")
    id, floor5th, realms = tonumber(id), tonumber(floor5th), tonumber(realms)
    if id and id > 0 and floor5th > 0 and realms > 0 then
      into[id] = { floor5th = floor5th, realms = realms }
    end
  end
end

-- P (GCM1 and GCF1): how often one listing of an item sells, `itemId=pct`, pct a whole 0..100: of
-- the item's listings that ended in the last 14 days, the share that sold rather than ran out. Only
-- items with enough ended listings to say are sent, so an item P leaves out has no figure, never
-- 0%. Anchored per token; a malformed or out of range one drops itself.
local function readSellChance(body, into)
  for token in body:gmatch("[^,]+") do
    local id, pct = token:match("^(%d+)=(%d+)$")
    id, pct = tonumber(id), tonumber(pct)
    if id and id > 0 and pct <= 100 then into[id] = pct end
  end
end

-- D (GCM1 and GCS1): a commodity's typical day of sales, `itemId=unitsPerDay`: the median of the
-- units it sold on each of the last 7 complete UTC days, whole, 0 allowed. I's `sold` is the last
-- 24 hours alone, which one busy day multiplies tenfold. Only for I commodities; an item D leaves
-- out keeps I's figure. A section of its own, never a field of I: I's readers are anchored at
-- their field counts. Anchored per token; a malformed one drops itself.
local function readTypical(body, into)
  for token in body:gmatch("[^,]+") do
    local id, units = token:match("^(%d+)=(%d+)$")
    id = tonumber(id)
    if id and id > 0 then into[id] = tonumber(units) end
  end
end

-- W (site watchlist) and N (item ids the site has no name for -- Blizzard's API 404s them;
-- Core/ItemNames.lua resolves them from the client and the Companion reports the names back):
-- plain id lists, in order.
local function readIds(body, into)
  for id in body:gmatch("%d+") do
    into[#into + 1] = tonumber(id)
  end
end

function GC.ImportString.Parse(str)
  if type(str) ~= "string" then return nil, "empty" end
  if #str > GC.ImportString.MAX_LEN then return nil, "too_long" end
  str = str:gsub("%s+", "")
  if #str == 0 then return nil, "empty" end
  -- Browsers copying a text/plain response often prepend an invisible byte
  -- (UTF-8 BOM, zero-width space) that gsub("%s+") does not strip; drop any
  -- leading junk before the GCS1 marker so a clean paste isn't rejected.
  str = str:match("GCS1;.*") or str
  -- Two strings pasted one after the other. The match above starts at the FIRST marker and
  -- runs to the end of the paste, so the second string's sections are read as if they were
  -- the first string's -- one realm's prices silently overwriting another's under the first
  -- realm's name. Refuse the pair instead of merging them.
  if str:find("GCS1;", 2, true) then return nil, "two_strings" end

  -- The realm is a LABEL: it is stored, printed back in /goldcap status and never parsed.
  -- Matching it as "lowercase letters, digits and hyphens" therefore bought nothing and cost
  -- every Korean and Taiwanese player their import -- Blizzard's own realm slugs there are
  -- not ASCII, so a perfectly good string came back as "that does not look like a GoldCap
  -- import string", the one message that sends a player hunting for a broken copy-paste.
  -- Anything that is not the field separator is a realm now; only an empty one is an error,
  -- and it says so in its own words.
  local region, realm, ts, rest =
    str:match("^GCS1;(%l%l);([^;]*);(%d+);(.+)$")
  if not region then return nil, "bad_header" end
  if realm == "" then return nil, "no_realm" end
  -- Distinct from bad_header on purpose: "the string is shaped right but names a region
  -- this build does not know" is the one failure a player can act on (update the addon),
  -- and Core/Data.lua's companion path says exactly that.
  if not GC.ImportString.REGIONS[region] then return nil, "bad_region" end

  local result = {
    region = region, realm = realm, ts = tonumber(ts),
    items = {}, verification = {}, quarter = {}, reach = {}, targets = {},
    watchlist = {}, namesWanted = {},
  }
  local count = 0

  for section in rest:gmatch("[^;]+") do
    local kind, body = section:match("^(%u):(.+)$")
    if kind == "I" then
      count = count + readItems(body, result.items)
    elseif kind == "V" then
      readFacts(body, result.verification)
    elseif kind == "Q" then
      readPrices(body, result.quarter)
    elseif kind == "R" then
      readPrices(body, result.reach)
    elseif kind == "T" then
      readTargets(body, result.targets)
    elseif kind == "W" then
      readIds(body, result.watchlist)
    elseif kind == "N" then
      readIds(body, result.namesWanted)
    -- D only when the site had room for it after N: a string without one parses as before.
    elseif kind == "D" then
      result.typical = result.typical or {}
      readTypical(body, result.typical)
    end
  end

  if count == 0 then return nil, "no_items" end
  return result
end

-- GCM1: the whole commodity market of one region, which the Companion writes beside the import
-- string as GoldCap_AppData.regionString (GET /v1/addon/region-data). Never pasted, so none of
-- Parse's paste repairs apply; its own limit, a hundred times the import string's, because it
-- carries every commodity instead of the busiest 400. `counts` is what /goldcap status prints
-- without walking the tables again.
function GC.ImportString.ParseRegion(str)
  if type(str) ~= "string" then return nil, "empty" end
  if #str > GC.ImportString.REGION_MAX_LEN then return nil, "too_long" end
  -- Trailing whitespace goes: every reader below is anchored per token, so a newline a producer
  -- someday ends the payload with would otherwise cost the last section its last token, without
  -- a word. Walked back byte by byte (space, \t \n \v \f \r -- %s in the C locale): a `%s+$`
  -- gsub retries from every position of a whitespace run, quadratic on a long one.
  local last = #str
  while last > 0 do
    local b = str:byte(last)
    if b ~= 32 and (b < 9 or b > 13) then break end
    last = last - 1
  end
  if last == 0 then return nil, "empty" end
  if last < #str then str = str:sub(1, last) end
  local region, ts, rest = str:match("^GCM1;(%l%l);(%d+);(.*)$")
  if not region then return nil, "bad_header" end
  if not GC.ImportString.REGIONS[region] then return nil, "bad_region" end

  local result = {
    region = region, ts = tonumber(ts),
    items = {}, verification = {}, quarter = {}, reach = {}, refs = {}, refListings = {},
    counts = { items = 0, facts = 0, refs = 0 },
  }
  for section in rest:gmatch("[^;]+") do
    local kind, body = section:match("^(%u):(.+)$")
    if kind == "I" then
      result.counts.items = result.counts.items + readItemTokens(body, result.items)
    elseif kind == "V" then
      result.counts.facts = result.counts.facts + readFacts(body, result.verification)
    elseif kind == "Q" then
      readPrices(body, result.quarter)
    elseif kind == "R" then
      readPrices(body, result.reach)
    elseif kind == "M" then
      result.counts.refs = result.counts.refs + readRefs(body, result.refs, result.refListings)
    -- F and U only once the site's realm sales tape covers a week of the region. Until then a
    -- payload carries neither, and its result has neither table nor count: it parses exactly as a
    -- payload did before the sections existed.
    elseif kind == "F" then
      result.flips = result.flips or {}
      result.counts.flips = (result.counts.flips or 0) + readFlips(body, result.flips)
    elseif kind == "U" then
      result.rares = result.rares or {}
      result.counts.rares = (result.counts.rares or 0) + readRares(body, result.rares)
    -- L, C, S and K the same way: only once the site works out where each flip sells. A payload
    -- without them has none of their tables or counts.
    elseif kind == "L" then
      result.flipLevels = result.flipLevels or {}
      readLevels(body, result.flipLevels)
    elseif kind == "C" then
      result.realms, result.realmKeys = result.realms or {}, result.realmKeys or {}
      result.counts.realms = (result.counts.realms or 0) + readRealms(body, result.realms, result.realmKeys)
    elseif kind == "S" then
      result.spots = result.spots or {}
      result.counts.routes = (result.counts.routes or 0) + readSpots(body, result.spots)
    elseif kind == "K" then
      result.cheap = result.cheap or {}
      readCheap(body, result.cheap)
    elseif kind == "P" then
      result.sellChance = result.sellChance or {}
      readSellChance(body, result.sellChance)
    -- X the same way: a payload without it (an older Companion, or X dropped at the size cap) has
    -- no crafted table, and an item it does not name has no versions to read.
    elseif kind == "X" then
      result.crafted = result.crafted or {}
      result.counts.crafted = (result.counts.crafted or 0) + readCrafted(body, result.crafted)
    -- D the same way: a region the site has no week of sales for carries none.
    elseif kind == "D" then
      result.typical = result.typical or {}
      readTypical(body, result.typical)
    end
  end

  if result.counts.items == 0 then return nil, "no_items" end
  return result
end

-- WoW: Forever: every player's scans for one market, as the Companion writes it into the Forever
-- install's GoldCap_AppData.foreverString. The site's grammar (plan 2a, Task 9):
--   GCF1;<slug>;<regionId>;<realm>;<faction or ->;<ts>;I:<id>=<min>=<ah>=<mv>=<p50>=<qty>=<scanners>=<age>[=g],...
-- The realm has % ; , = : | percent-escaped. mv and p50 may be empty. age is minutes before ts.
-- Every token is matched whole and anchored: a malformed one drops itself, never the payload. So
-- an I token never gains a field (an older addon would drop every item); what the site adds comes
-- as a section of its own, which an older addon skips. A market goldcap.gg reads Blizzard's sales
-- for (ClickUp 869fpab6a) also carries
--   H:<hours>   hours of that house's sales tape, inside the last 168
--   S:<id>=<units>=<sales>=<median>=<p25>,...  what sold in them: units, sales (a partial fill is
--                                              one), and the median and quarter-way unit price
--   R:<id>=<price>,...  what a crafted item sells for now, where that is not S's median: the lower
--                       of the last day's and the last six hours' medians that hold three sales
--                       (the crafting panel's cap; an item R leaves out sells at S's median)
--   V:<id>=<version>=<units>=<sales>=<median>=<p25>,...  the same window per version of an item
--                       with random suffixes: the version is its bonus IDs sorted and joined by
--                       "." ("0" the plain one), the median the window's own
--   K:<id>=<version><sales>.<median>[.<p25>]/...,...  what V says, in short: every number in base 36, the
--                       version in exactly three characters ("000" the plain one), the units its sales,
--                       and no p25 where it is the median. The Companion asks for it in V's place when
--                       GoldCap_Camelot.toc says "X-GoldCap-Data: 2"; a version it cannot say is in V
--   W:<id>=<version>:<price>/<version>:<price>,...  the versions of V the house sold 3 to 6 times,
--                       too few to say what they sell for: what they are worth with the other big
--                       houses' sales of them, whole copper. Only on the houses it was measured on
--   Q:<id>=<suffix><price>/<suffix><price>,...  what players were really paid for a version in the
--                       last 7 days, whole copper: only where the version's V median or its
--                       cheapest lot is over twice it. Every number in base 36; <suffix>, three
--                       characters, is the one of the version's bonus IDs that names its suffix. A
--                       payload with little room left has the first of them only
--   T:<day>,<id>=<low>=<high>=<ddddddd>,...  what an item sold for on each of the last 7 closed days:
--                       the newest of them in days since 1970-01-01, then per item its cheapest and
--                       dearest day's median sale in copper and a character a day, the oldest first:
--                       "-" no sale, "+" off the scale (Core/ForeverWeek.lua reads it). Never an
--                       item V tells apart by version
--   E:<N>,<id>=<from>=<own>=<sib>=<rest>=<median>=<sales>=<xregion>,...  a crafted item its own
--                       house sold fewer than N times in those hours: `from` f when this house and
--                       the other faction's made up N sales, r when the whole region did, - when it
--                       did not; the sales taken from each; their median (empty for -); for - the
--                       region's sales one by one, <o|f|r><copper> joined by "."; and for - another
--                       region that sold it N times or more, <region>:<sales>:<median>
--   B:<ts>,<id>=<bw>=<bwQty>=<home>=<homeQty>,...  what the neutral Blackwater house sells for less than
--                       this one pays: its own time, then per item its cheapest unit there and how many
--                       units are worth buying, what one really sells for at home and how many are listed
--   L:<id>=<units>x<copper>/<units>x<copper>,...  every price Blackwater asks for such an item that is worth
--                       paying against what it sells for at home, the cheapest first; also of an item only
--                       today's cheapest listing at home keeps out of B
--   G:<buyPct>=<postPct>=<holdDays>,<id>=<usual>=<buy>=<post>,...  the blue and purple gear the
--                       site's gear flips strategy buys on this market today, only where its
--                       measured run passed there: the strategy's buy and post percents of the
--                       usual price and its days held, then per item its usual price, the most a
--                       lot may cost and what a piece is posted at, all whole copper
GC.ImportString.FOREVER_MAX_LEN = 2000000

local function unescapeField(s)
  return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

-- One E token, or nil when it is malformed.
local function poolToken(token)
  local id, from, own, sib, rest, median, list, x =
    token:match("^(%d+)=([fr%-])=(%d+)=(%d+)=(%d+)=(%d*)=([^=]*)=([^=]*)$")
  if not id or (from ~= "-" and median == "") then return nil end
  local sales = {}
  for part in list:gmatch("[^%.]+") do
    local where, copper = part:match("^([ofr])(%d+)$")
    if not where then return nil end
    sales[#sales + 1] = { where = where, copper = tonumber(copper) }
  end
  local xregion
  if x ~= "" then
    local region, count, price = x:match("^(%l+):(%d+):(%d+)$")
    if not region then return nil end
    xregion = { region = region, sales = tonumber(count), median = tonumber(price) }
  end
  return tonumber(id), { from = from, own = tonumber(own), sib = tonumber(sib), rest = tonumber(rest),
    median = tonumber(median), sales = sales, xregion = xregion }
end

-- Whose prices a GCF1 string holds, { slug, regionId, realm, faction, ts }, and where its sections
-- begin; nil for anything else. Reads the header alone: the string is over a megabyte, and the
-- Companion writes one for each of the player's auction houses (Core/Data.lua).
function GC.ImportString.ForeverHeader(str)
  if type(str) ~= "string" then return nil end
  local slug, regionId, realm, faction, ts, sections = str:match("^GCF1;([%l%d%-]+);(%d+);([^;]*);([^;]*);(%d+);()")
  if not slug then return nil end
  return { slug = slug, regionId = tonumber(regionId), realm = unescapeField(realm),
    faction = faction ~= "-" and faction ~= "" and faction or nil, ts = tonumber(ts) }, sections
end

function GC.ImportString.ParseForever(str)
  if type(str) ~= "string" then return nil, "empty" end
  if #str > GC.ImportString.FOREVER_MAX_LEN then return nil, "too_long" end
  local result, sections = GC.ImportString.ForeverHeader(str)
  if not result then return nil, "bad_header" end
  result.items, result.count = {}, 0
  local rest = str:sub(sections)
  for section in rest:gmatch("[^;]+") do
    local kind, body = section:match("^(%u):(.*)$")
    if kind == "I" then
      for token in body:gmatch("[^,]+") do
        local id, min, ah, mv, p50, qty, w, age, g =
          token:match("^(%d+)=(%d+)=(%d+)=(%d*)=(%d*)=(%d+)=(%d+)=(%d+)=?(g?)$")
        if id then
          result.items[tonumber(id)] = { min = tonumber(min), ah = tonumber(ah), mv = tonumber(mv),
            p50 = tonumber(p50), qty = tonumber(qty), w = tonumber(w), age = tonumber(age),
            gear = g == "g" or nil }
          result.count = result.count + 1
        end
      end
    elseif kind == "H" then
      -- Hours of the house's sales tape the S section covers (goldcap.gg, the last 168 at most).
      local hours = body:match("^(%d+)$")
      if hours then result.salesHours = tonumber(hours) end
    elseif kind == "S" then
      -- What sold in those hours, per item: units, sales (a partial fill is one), and the median
      -- and quarter-way unit price of the sales. An item the tape covered but S does not list
      -- sold nothing.
      result.sales = result.sales or {}
      for token in body:gmatch("[^,]+") do
        local id, units, count, median, p25 = token:match("^(%d+)=(%d+)=(%d+)=(%d+)=(%d+)$")
        if id then
          result.sales[tonumber(id)] = { units = tonumber(units), sales = tonumber(count),
            median = tonumber(median), p25 = tonumber(p25) }
        end
      end
    elseif kind == "V" then
      -- What each version of an item sold in those hours (goldcap.gg, ClickUp 1an60dzy9nt): only
      -- items some of whose sales carry a random suffix, every version of them, keyed by the
      -- version's bonus key as GC.ForeverGear.BonusKey writes it ("0" the plain one). The median is
      -- the window's own, never lowered to the last hours' as S's is: one cheap sale in six hours
      -- is no price for a piece of gear.
      result.versions = result.versions or {}
      for token in body:gmatch("[^,]+") do
        local id, version, units, count, median, p25 =
          token:match("^(%d+)=([%d%.]+)=(%d+)=(%d+)=(%d+)=(%d+)$")
        if id then
          local item = result.versions[tonumber(id)]
          if not item then
            item = {}
            result.versions[tonumber(id)] = item
          end
          item[version] = { units = tonumber(units), sales = tonumber(count),
            median = tonumber(median), p25 = tonumber(p25) }
        end
      end
    elseif kind == "K" then
      -- V in short (the grammar above), into the same table. A bad version drops itself.
      result.versions = result.versions or {}
      for token in body:gmatch("[^,]+") do
        local id, list = token:match("^(%w+)=(.+)$")
        local itemID = id and tonumber(id, 36)
        for part in (list or ""):gmatch("[^/]+") do
          local version, count, median, p25 = part:match("^(%w%w%w)(%w+)%.(%w+)%.?(%w*)$")
          if version then
            local item = result.versions[itemID]
            if not item then
              item = {}
              result.versions[itemID] = item
            end
            local sales, price = tonumber(count, 36), tonumber(median, 36)
            item[tostring(tonumber(version, 36))] = { units = sales, sales = sales, median = price,
              p25 = p25 ~= "" and tonumber(p25, 36) or price }
          end
        end
      end
    elseif kind == "W" then
      -- What a version this house seldom sells is worth (the grammar above). A bad one drops itself.
      result.rare = result.rare or {}
      for token in body:gmatch("[^,]+") do
        local id, list = token:match("^(%d+)=(.+)$")
        for part in (list or ""):gmatch("[^/]+") do
          local version, price = part:match("^([%d%.]+):(%d+)$")
          if version then
            local item = result.rare[tonumber(id)]
            if not item then
              item = {}
              result.rare[tonumber(id)] = item
            end
            item[version] = tonumber(price)
          end
        end
      end
    elseif kind == "Q" then
      -- What players were really paid for a version (the grammar above). A bad one drops itself.
      result.real = result.real or {}
      for token in body:gmatch("[^,]+") do
        local id, list = token:match("^(%w+)=(.+)$")
        for part in (list or ""):gmatch("[^/]+") do
          local suffix, price = part:match("^(%w%w%w)(%w+)$")
          if suffix then
            local itemID = tonumber(id, 36)
            local item = result.real[itemID]
            if not item then
              item = {}
              result.real[itemID] = item
            end
            item[tostring(tonumber(suffix, 36))] = tonumber(price, 36)
          end
        end
      end
    elseif kind == "T" then
      -- Kept as the site wrote it and read when a chart is drawn (GC.ForeverWeek.Decode): five
      -- thousand small tables at login would be for the few items a player looks at.
      local day, list = body:match("^(%d+),(.+)$")
      if day then
        result.week = { day = tonumber(day), items = {} }
        for token in list:gmatch("[^,]+") do
          local id, raw = token:match("^(%d+)=(%d+=%d+=[%w%-%+]+)$")
          if id then result.week.items[tonumber(id)] = raw end
        end
      end
    elseif kind == "R" then
      -- What a crafted item sells for now, where that is not S's median (goldcap.gg, ClickUp
      -- 1an60dzww4h): S's median is the lowest of the week's, the day's and six hours', which on a
      -- market that rose this week is last week's price.
      result.recent = result.recent or {}
      for token in body:gmatch("[^,]+") do
        local id, price = token:match("^(%d+)=(%d+)$")
        if id then result.recent[tonumber(id)] = tonumber(price) end
      end
    elseif kind == "P" then
      -- How often one listing sells in this house (readSellChance). The site may leave it out.
      result.sellChance = result.sellChance or {}
      readSellChance(body, result.sellChance)
    elseif kind == "E" then
      -- What a crafted item sold for on the nearest markets, when its own house sold it fewer than
      -- N times (the threshold first). A bad N drops the section, a bad token itself alone.
      local first = true
      for token in body:gmatch("[^,]+") do
        if first then
          first = false
          local n = tonumber(token:match("^(%d+)$"))
          if not (n and n > 0) then break end
          result.pool = { n = n, items = {} }
        else
          local id, entry = poolToken(token)
          if id then result.pool.items[id] = entry end
        end
      end
    elseif kind == "B" then
      -- WoW: Forever's neutral Blackwater auction house (Booty Bay, Gadgetzan, Everlook): the items
      -- it sells for less than this market's own house, from Blizzard's hourly snapshot of both or a
      -- player's newer scan of it (goldcap.gg, ClickUp 1an60dzy5r4). The first token is the time of
      -- Blackwater's side, then per item Blackwater's cheapest unit and how many of its units are a
      -- flip, and what a unit sells for in this house and how many units it lists. Random-suffix
      -- gear is never in it.
      local first = true
      for token in body:gmatch("[^,]+") do
        if first then
          first = false
          local at = token:match("^(%d+)$")
          if not at then break end
          result.blackwater = { at = tonumber(at), items = {} }
        else
          local id, bw, bwQty, home, homeQty = token:match("^(%d+)=(%d+)=(%d+)=(%d+)=(%d+)$")
          if id then
            result.blackwater.items[tonumber(id)] = { bw = tonumber(bw), bwQty = tonumber(bwQty),
              home = tonumber(home), homeQty = tonumber(homeQty) }
          end
        end
      end
    elseif kind == "L" and result.blackwater then
      -- Every price worth paying there (the grammar above), in the shape of a fold's ladder. A bad
      -- token drops itself.
      result.blackwater.levels = {}
      for token in body:gmatch("[^,]+") do
        local id, list = token:match("^(%d+)=(.+)$")
        local levels = {}
        for part in (list or ""):gmatch("[^/]+") do
          local units, copper = part:match("^(%d+)x(%d+)$")
          if not units then levels = {} break end
          levels[#levels + 1] = { tonumber(copper), tonumber(units) }
        end
        if #levels > 0 then result.blackwater.levels[tonumber(id)] = levels end
      end
    elseif kind == "G" then
      -- The blue and purple gear goldcap.gg's gear flips strategy buys on this market today (ClickUp
      -- 1an60dzzfbw), only where its measured run passed there. The first token is the rule: the
      -- buy and post percents of the usual price (1 to 100) and the days a piece is held; a bad one
      -- drops the section. Then per item its usual price, the most a lot may cost and what a piece
      -- is posted at, whole copper; a bad token drops itself.
      local first = true
      for token in body:gmatch("[^,]+") do
        if first then
          first = false
          local buyPct, postPct, holdDays = token:match("^(%d+)=(%d+)=(%d+)$")
          buyPct, postPct, holdDays = tonumber(buyPct), tonumber(postPct), tonumber(holdDays)
          if not (buyPct and buyPct >= 1 and buyPct <= 100 and postPct >= 1 and postPct <= 100) then break end
          result.gear = { buyPct = buyPct, postPct = postPct, holdDays = holdDays, items = {} }
        else
          local id, usual, buy, post = token:match("^(%d+)=(%d+)=(%d+)=(%d+)$")
          usual, buy, post = tonumber(usual), tonumber(buy), tonumber(post)
          if id and usual > 0 and buy > 0 and post > 0 then
            result.gear.items[tonumber(id)] = { usual = usual, buy = buy, post = post }
          end
        end
      end
    end
  end
  if result.count == 0 then return nil, "no_items" end
  return result
end
