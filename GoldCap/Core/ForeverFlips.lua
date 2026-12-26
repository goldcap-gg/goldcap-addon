local _, GC = ...

-- WoW: Forever: flips through Blackwater, the neutral goblin auction house in Booty Bay, Gadgetzan
-- and Everlook that both factions share (ClickUp 1an60dzy5r4): bought there, posted at this
-- character's own faction house, where it brings what it really sells for less the 5% cut. The
-- deposit is not taken off: a lot that sells gets it back.
--
-- What it sells for (1an60e046c2): by the sales there, never by the cheapest listing, which often
-- nobody pays.
--
-- Blackwater's side comes in the Companion's payload (Core/ImportString.lua ParseForever, sections B
-- and L), or from the player's own newer scan of it (GC.ForeverScan.Blackwater). goldcap.gg works
-- the price at home out by these same steps for the addons that read B alone, so the two must agree
-- to the copper: the order of the steps and the rounding are not free to change on one side.
--
-- Pure: the two sides and the facts about an item are handed in.
GC.ForeverFlips = GC.ForeverFlips or {}
local F = GC.ForeverFlips
local IM = GC.ForeverItemMarket

-- The auction house's cut on a sale at home, in percent.
F.CUT_PCT = 5
-- A unit is worth its price when it makes at least this much after the cut, in copper...
F.MIN_PROFIT = 100
-- ...and at least this share of what it costs.
F.MIN_RATIO = 0.15
-- A row is worth its line when all its units together make this much after one deposit each.
F.ROW_MIN = 5000
-- An item sold more seldom than this a week has no price to go by: a seller alone with it can name any
-- (Tarnished Chain Boots, 2026-12-26: 5g50s on one market, 50 to 68s on the others).
F.MIN_PER_WEEK = 14
-- One sold more seldom than this goes for less than its median by the time it is posted.
F.FEW_PER_WEEK, F.FEW_SHARE = 35, 0.9
-- The cheapest of the last days takes the price's place once it is under this share of it.
F.FALL_SHARE, F.LAST_DAYS = 0.85, 3
-- How much of a commodity to take at once: this many days of what the home house sells of it (the
-- share DEALS takes, Core/ForeverDeals.lua SOLD_DAYS), and this many bag slots of it.
F.COMMODITY_DAYS, F.COMMODITY_SLOTS = 0.25, 5
-- A side of Blackwater's older than this is old news: the site reads one every hour.
F.STALE_SECONDS = 3 * 3600

local function positive(v)
  return type(v) == "number" and v == v and v > 0
end

-- What a unit sold at home for `price` brings once the cut is taken.
function F.Sell(price)
  return math.floor(price * (100 - F.CUT_PCT) / 100)
end

-- The most a unit may cost there and still be worth it, sold at home for `price`.
function F.Cap(price)
  local sell = F.Sell(price)
  return math.min(sell - F.MIN_PROFIT, math.floor(sell / (1 + F.MIN_RATIO)))
end

--- What the item sells for at home by its sales, or nil when it sells too seldom to say. `sold` is
--- GC.Data.ForeverSales' answer; `days` the median prices of the last LAST_DAYS closed days, a day
--- without one nil.
function F.SoldPrice(sold, days)
  if type(sold) ~= "table" or not positive(sold.median) or not positive(sold.hours) then return nil end
  local perWeek = (sold.sales or 0) * IM.C.WEEK_HOURS / sold.hours
  if perWeek < F.MIN_PER_WEEK then return nil end
  local price = sold.median
  if perWeek < F.FEW_PER_WEEK then price = price * F.FEW_SHARE end
  local low
  for i = 1, F.LAST_DAYS do
    local day = days and days[i]
    if day and (not low or day < low) then low = day end
  end
  if low and low < price * F.FALL_SHARE then price = low end
  price = math.floor(price)
  return price > 0 and price or nil
end

--- The price a row counts on: what the item sells for, a copper under the cheapest listing at home
--- (`home`, nil when nobody lists one) at most, and no more than `limit`, the site's own price, where
--- the payload had no room for the item's days.
function F.Price(price, home, limit)
  if not price then return nil end
  if home then price = math.min(price, home - 1) end
  if limit then price = math.min(price, limit) end
  return price > 0 and price or nil
end

--- How many units to carry home at once, and whether bag slots are what sets it: half a day of the
--- home house's sales, of a commodity a quarter and COMMODITY_SLOTS stacks of `stack` at most; one at
--- least. An item the client has not told apart yet (`commodity` nil) is taken for a commodity, the
--- lower of the two, and one whose stack it has not said for one to a slot.
function F.Want(perDay, commodity, stack)
  if commodity == false then return IM.HeldCap(perDay), false end
  local want = math.max(1, math.floor((perDay or 0) * F.COMMODITY_DAYS))
  local room = F.COMMODITY_SLOTS * (positive(stack) and stack or 1)
  return math.min(want, room), want > room
end

--- What is left of the levels the site has of an item (`levels`, { { unit, qty }, ... }, the cheapest
--- first, or nil) by a newer look at its list, which says the cheapest unit (`floor`) and how many
--- units are listed in all (`qty`): the levels under the floor are bought, a floor the site has no
--- level at is one unit, and of more units than are listed the dearest go.
function F.Left(levels, floor, qty)
  local out, units = {}, 0
  for _, level in ipairs(levels or {}) do
    if level[1] >= floor then out[#out + 1] = { level[1], level[2] } end
  end
  if not out[1] or out[1][1] ~= floor then table.insert(out, 1, { floor, 1 }) end
  for _, level in ipairs(out) do units = units + level[2] end
  local over = units - math.max(1, qty or 1)
  while over > 0 do
    local last = out[#out]
    local cut = math.min(over, last[2])
    last[2], over = last[2] - cut, over - cut
    if last[2] == 0 then out[#out] = nil end
  end
  return out
end

--- `levels` once `units` of them are bought, the cheapest first.
function F.Without(levels, units)
  local out = {}
  for _, level in ipairs(levels) do
    local gone = math.min(units, level[2])
    units = units - gone
    if level[2] > gone then out[#out + 1] = { level[1], level[2] - gone } end
  end
  return out
end

-- One item's row, or nil when it is not worth its line: `levels` as F.Left's, `price` what it sells
-- for by its sales, `limit` as F.Price's.
local function rowOf(itemID, levels, price, limit, facts)
  local home, homeAt = facts.home(itemID)
  price = F.Price(price, home, limit)
  if not price then return nil end
  local cap, avail = F.Cap(price), 0
  for _, level in ipairs(levels) do
    if level[1] <= cap then avail = avail + level[2] end
  end
  if avail == 0 then return nil end
  local sold, held = facts.sold(itemID), facts.held(itemID)
  local want, bySlots = F.Want(sold.perDay, facts.stack(itemID))
  local take = math.min(avail, want - held)
  if take < 1 then return nil end
  -- Each unit at its own price: they rarely all cost what the cheapest does.
  local spend, left = 0, take
  for _, level in ipairs(levels) do
    local n = math.min(left, level[2])
    spend, left = spend + n * level[1], left - n
    if left == 0 then break end
  end
  local make = F.Sell(price) * take - spend
  if make - IM.Deposit(facts.vendor(itemID)) * take < F.ROW_MIN then return nil end
  return {
    itemID = itemID, bw = levels[1][1], take = take, avail = avail, held = held,
    price = price, home = home, homeAt = homeAt,
    perDay = sold.perDay, units = math.floor(sold.perDay * sold.hours / 24 + 0.5), hours = sold.hours,
    spend = spend, make = make,
    pct = math.floor(make * 100 / spend), cap = cap,
    why = take < avail and (bySlots and "bags" or "sales") or nil,
  }
end

--- The list, or nil with neither side to read. `bw` is the payload's (GC.ImportString.ParseForever's
--- `blackwater`), `scan` the player's own (GC.ForeverScan.Blackwater); the newer one says what
--- Blackwater has. `facts` answers for an item: sold(id) (GC.Data.ForeverSales, nil for one no price
--- can be put on), days(id) (F.SoldPrice's; nil where the payload has no days of it), home(id) (the
--- cheapest unit listed at home and when that was seen), held(id) (how many the player has), bought(id, at)
--- (how many the account bought at an auction house since then, which the side of `at` still lists),
--- stack(id) (whether it is a commodity, its stack) and vendor(id) (what a vendor pays).
---   { at, mine (the scan's), rows, homeAt (the oldest listing price a row shows), fresh, gone, since
---     (what the scan added to the payload's rows and took from them, and when those were) }
--- Rows are the most profitable first: { itemID, bw (the cheapest unit there), take, avail (units
--- worth buying), held, price, home, homeAt, perDay, units (sold in `hours`), hours, spend, make, pct, cap,
--- why ("sales" or "bags": what holds `take` under `avail`), new }.
function F.Rows(bw, scan, facts)
  if type(bw) ~= "table" or type(bw.items) ~= "table" then bw = nil end
  if type(scan) ~= "table" or type(scan.items) ~= "table" then scan = nil end
  if not (bw or scan) then return nil end
  local mine = scan ~= nil and (bw == nil or scan.at > bw.at)

  local prices, limits = {}, {}
  local function priceOf(itemID)
    if prices[itemID] == nil then
      local sold = facts.sold(itemID)
      local days = sold and facts.days(itemID) or nil
      prices[itemID] = F.SoldPrice(sold, days) or false
      local site = bw and bw.items[itemID]
      limits[itemID] = not days and site and site.home or nil
    end
    return prices[itemID]
  end

  -- The payload's side. An older site sends no levels: its cheapest unit is one unit.
  local levels = bw and bw.levels
  if bw and not levels then
    levels = {}
    for itemID, e in pairs(bw.items) do levels[itemID] = { { e.bw, 1 } } end
  end
  local rows, byItem = {}, {}
  for itemID, of in pairs(levels or {}) do
    local price = priceOf(itemID)
    local row = price and rowOf(itemID, F.Without(of, facts.bought(itemID, bw.at)), price, limits[itemID], facts)
    if row then
      rows[#rows + 1] = row
      byItem[itemID] = row
    end
  end

  local fresh, gone = 0, 0
  if mine then
    local before = byItem
    rows, byItem = {}, {}
    for itemID, encoded in pairs(scan.items) do
      -- Most of the house costs more than the item could ever bring at home, and needs no more reading.
      local sold = facts.sold(itemID)
      local floor = sold and positive(sold.median) and type(encoded) == "string" and tonumber(encoded:match("^%d+"))
      local price = floor and floor <= F.Cap(sold.median) and priceOf(itemID)
      local e = price and GC.ForeverFold.Decode(encoded)
      if e and e.min <= F.Cap(price) then
        local left = F.Left(levels and levels[itemID], e.min, e.qty)
        local row = rowOf(itemID, F.Without(left, facts.bought(itemID, scan.at)), price, limits[itemID], facts)
        if row then
          rows[#rows + 1] = row
          byItem[itemID] = row
          if bw and not before[itemID] then row.new, fresh = true, fresh + 1 end
        end
      end
    end
    for itemID in pairs(before) do
      if not byItem[itemID] then gone = gone + 1 end
    end
  end

  table.sort(rows, function(a, b)
    if a.make ~= b.make then return a.make > b.make end
    return a.itemID < b.itemID
  end)
  local homeAt
  for _, r in ipairs(rows) do
    if r.homeAt and (not homeAt or r.homeAt < homeAt) then homeAt = r.homeAt end
  end
  return { at = mine and scan.at or bw.at, mine = mine, rows = rows, homeAt = homeAt,
    fresh = fresh, gone = gone, since = mine and bw and bw.at or nil }
end

--- Whether a list's prices are old news.
function F.Stale(list, now)
  return now - list.at > F.STALE_SECONDS
end

-- What the rows cost there and make at home: how many, copper out, copper made. With `checked`
-- ({ [itemID] = true }) only the checked rows count.
function F.Totals(rows, checked)
  local n, spend, make = 0, 0, 0
  for _, r in ipairs(rows or {}) do
    if checked == nil or checked[r.itemID] then
      n, spend, make = n + 1, spend + r.spend, make + r.make
    end
  end
  return n, spend, make
end

-- The BUY list for the checked rows: its lines ({ i, q, h }, as GC.AppRuns takes them: `q` more than the
-- `h` held now) and each line's cap ({ [itemID] = copper }).
function F.Lines(rows, checked)
  local lines, caps = {}, {}
  for _, r in ipairs(rows or {}) do
    if checked and checked[r.itemID] then
      lines[#lines + 1] = { i = r.itemID, q = r.take, h = r.held }
      caps[r.itemID] = r.cap
    end
  end
  return lines, caps
end
