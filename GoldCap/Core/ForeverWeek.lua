local _, GC = ...

-- WoW: Forever: what an item sold for on each of the last 7 days in this auction house (goldcap.gg,
-- GCF1's T section, ClickUp 1an60e03huv), worked out as the line the buy window and SELL's dock draw
-- (UI/ForeverWeek_Camelot.lua). Pure: no frame, no client call, nothing looked up while this loads.
--
-- An ordinary chart: from zero at the bottom, a point a day, and a dashed line at a price, the lot's or
-- the one SELL posts at. A day with no sale has no point and breaks the line. A day the site marks as
-- off the scale (lots that ran out their time at a price nobody pays, read as sales) has no price
-- either: it shows at the top, apart from the line.
GC.ForeverWeek = {}
local FW = GC.ForeverWeek

FW.DAYS = 7
-- What the auction house leaves of a sale.
FW.KEEP = 0.95
-- Under this many percent either way the week is steady; a fall of FALL or more is a warning.
FW.STEADY, FW.FALL = 3, 15
-- Room over the dearest point or the price line, as a share of the height: a label fits over either.
local HEADROOM = 1.12
-- A price this many times the dearest day is not drawn to scale: the line sits at the top, marked.
FW.PIN = 3
-- The site's 62 steps between the week's cheapest and dearest day.
local STEPS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

local function positive(v) return type(v) == "number" and v == v and v > 0 and v ~= math.huge end

--- One T token after its item ("5295=9311=zXa-+..."), as { lastDay, prices = { [1..7] = copper },
-- off = { [1..7] = true } }, the oldest day first: no price for a day with no sale ("-") nor for one
-- off the scale ("+"), which `off` names. nil when it is malformed.
function FW.Decode(raw, lastDay)
  if type(raw) ~= "string" or type(lastDay) ~= "number" then return nil end
  local low, high, marks = raw:match("^(%d+)=(%d+)=([%w%-%+]+)$")
  if not low or #marks ~= FW.DAYS then return nil end
  low, high = tonumber(low), tonumber(high)
  if low <= 0 or high < low then return nil end
  local prices, off = {}, {}
  for i = 1, FW.DAYS do
    local mark = marks:sub(i, i)
    if mark == "+" then
      off[i] = true
    elseif mark ~= "-" then
      local at = STEPS:find(mark, 1, true) - 1
      prices[i] = math.floor(low + (high - low) * at / (#STEPS - 1) + 0.5)
    end
  end
  return { lastDay = lastDay, prices = prices, off = off }
end

--- The day of the month of column `i`, from the week's last day in days since 1970-01-01.
function FW.DayOfMonth(lastDay, i)
  local floor = math.floor
  local z = lastDay - FW.DAYS + i + 719468
  local doe = z - floor(z / 146097) * 146097
  local yoe = floor((doe - floor(doe / 1460) + floor(doe / 36524) - floor(doe / 146096)) / 365)
  local doy = doe - (365 * yoe + floor(yoe / 4) - floor(yoe / 100))
  local mp = floor((5 * doy + 2) / 153)
  return doy - floor((153 * mp + 2) / 5) + 1
end

--- What a unit bought at `unit` has to sell for to return what it cost, after the auction house's 5%.
-- The deposit is not in it.
function FW.BreakEven(unit)
  return positive(unit) and unit / FW.KEEP or nil
end

-- A round step for the grid near `v`: 1, 2, 2.5 or 5 times a power of ten.
local function roundStep(v)
  local power = 1
  while power * 10 <= v do power = power * 10 end
  local f = v / power
  return (f <= 1 and 1 or f <= 2 and 2 or f <= 2.5 and 2.5 or f <= 5 and 5 or 10) * power
end

--- The line against `price`: { top (the copper at the plot's top), ticks = { { copper, at } } (the grid
-- over zero, `at` a share of the height from the bottom), priceAt, pinned (the price is too far over the
-- week to draw to scale: at the top), high (the dearest day), last (the newest day with a price),
-- points = { [i] = { price, at, good } }, off = { [i] = true } }. `good` is a point at `goodFrom` or
-- more: what the lot has to sell for to return, in the buy window, or the price itself in SELL. nil with
-- no price or no day with one.
function FW.Line(week, price, goodFrom)
  if type(week) ~= "table" or type(week.prices) ~= "table" or not positive(price) then return nil end
  local high, last
  for i = 1, FW.DAYS do
    local p = week.prices[i]
    if p then
      if not high or p > week.prices[high] then high = i end
      last = i
    end
  end
  if not last then return nil end
  local dearest = week.prices[high]
  local pinned = price > dearest * FW.PIN
  local top = math.max(dearest, pinned and 0 or price) * HEADROOM
  local step = roundStep(top / 3)
  local out = { top = top, ticks = {}, priceAt = pinned and 1 or price / top, pinned = pinned, high = high,
    last = last, points = {}, off = {} }
  for k = 1, 3 do
    if step * k <= top then out.ticks[k] = { copper = step * k, at = step * k / top } end
  end
  for i = 1, FW.DAYS do
    local p = week.prices[i]
    if p then out.points[i] = { price = p, at = p / top, good = positive(goodFrom) and p >= goodFrom } end
    if week.off and week.off[i] then out.off[i] = true end
  end
  return out
end

--- Where `price` stands against the week's days with a price, in words, and its tone: "warn" over
-- every day, "good" at or under every day, "plain" in between. nil with no such day or no price.
function FW.Verdict(week, price)
  if type(week) ~= "table" or type(week.prices) ~= "table" or not positive(price) then return nil end
  local days, over, under = 0, 0, 0
  for i = 1, FW.DAYS do
    local p = week.prices[i]
    if p then
      days = days + 1
      if price > p then over = over + 1 elseif price < p then under = under + 1 end
    end
  end
  if days == 0 then return nil end
  if over == days then return GC.L["your price: above every day"], "warn" end
  if under == days then return GC.L["your price: below every day"], "good" end
  if over == 0 then return GC.L["your price: at or below every day"], "good" end
  return (GC.L["your price: above %d of %d days"]):format(over, days), "plain"
end

--- How far the price moved from the week's first day with a sale to its last, in whole percent.
function FW.Change(week)
  local first, last
  for i = 1, FW.DAYS do
    local price = week and week.prices[i]
    if price then first, last = first or price, price end
  end
  if not first then return nil end
  return math.floor((last / first - 1) * 100 + 0.5)
end

--- "down 47%" and whether it is a warning; "steady" for a week that hardly moved.
function FW.ChangeText(pct)
  if type(pct) ~= "number" then return nil, false end
  if math.abs(pct) < FW.STEADY then return GC.L["steady"], false end
  if pct > 0 then return (GC.L["up %d%%"]):format(pct), false end
  return (GC.L["down %d%%"]):format(-pct), pct <= -FW.FALL
end

--- An amount as short as a label beside the line needs: "12g", "3g56s", "48s", "5s31c", "9c". Cut
-- down, never rounded up, as GC.Util.Money cuts the receipt's figures: the price line of a 1g00s60c lot
-- says 1g, as YOU PAY does. The site sends a day's price to about a hundredth of the week's range, so
-- no label says more than that.
function FW.Short(copper)
  local c = math.floor(math.abs(copper))
  if c >= 100000 then return math.floor(c / 10000) .. "g" end
  if c >= 10000 then
    local silver = math.floor(c / 100) % 100
    return math.floor(c / 10000) .. "g" .. (silver > 0 and ("%02ds"):format(silver) or "")
  end
  if c >= 1000 then return math.floor(c / 100) .. "s" end
  if c >= 100 then
    local rest = c % 100
    return math.floor(c / 100) .. "s" .. (rest > 0 and ("%02dc"):format(rest) or "")
  end
  return c .. "c"
end
