local _, GC = ...

-- WoW: Forever: what an item sold for on each of the last 7 days in this auction house (goldcap.gg,
-- GCF1's T section, ClickUp 1an60e03huv), worked out as the columns the buy window and SELL draw
-- (UI/ForeverWeek_Camelot.lua). Pure: no frame, no client call, nothing looked up while this loads.
--
-- A column starts at a price, the lot's or the one SELL posts at, and goes up for a day the item sold
-- for more and down for a day it sold for less. A day with no sale has none.
GC.ForeverWeek = {}
local FW = GC.ForeverWeek

FW.DAYS = 7
-- What the auction house leaves of a sale.
FW.KEEP = 0.95
-- Under this many percent either way the week is steady; a fall of FALL or more is a warning.
FW.STEADY, FW.FALL = 3, 15
-- The least a whole column stands for, as a share of the price: a week that moved by a few percent
-- draws low columns, not a mountain range.
local LEAST = 0.1
-- The site's 62 steps between the week's cheapest and dearest day.
local STEPS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

local function positive(v) return type(v) == "number" and v == v and v > 0 and v ~= math.huge end

--- One T token after its item ("5295=9311=zXa-..."), as { lastDay, prices = { [1..7] = copper } },
-- the oldest day first and nothing for a day with no sale. nil when it is malformed.
function FW.Decode(raw, lastDay)
  if type(raw) ~= "string" or type(lastDay) ~= "number" then return nil end
  local low, high, marks = raw:match("^(%d+)=(%d+)=([%w%-]+)$")
  if not low or #marks ~= FW.DAYS then return nil end
  low, high = tonumber(low), tonumber(high)
  if low <= 0 or high < low then return nil end
  local prices = {}
  for i = 1, FW.DAYS do
    local mark = marks:sub(i, i)
    if mark ~= "-" then
      local at = STEPS:find(mark, 1, true) - 1
      prices[i] = math.floor(low + (high - low) * at / (#STEPS - 1) + 0.5)
    end
  end
  return { lastDay = lastDay, prices = prices }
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

--- The columns against `base`: { baseAt (the price line's place, a share of the height from the top),
-- top (the day sold for most), last (the newest day with a sale), bars = { [i] = { price, gap, share (of
-- the height), up, tone } } }. `tone` is "profit" when that day's price returns `breakEven`, "loss"
-- when it does not, "plain" without one. nil with no week or no price.
function FW.Bars(week, base, breakEven)
  if type(week) ~= "table" or not positive(base) then return nil end
  local up, down, top, last = base * LEAST, 0, nil, nil
  for i = 1, FW.DAYS do
    local price = week.prices[i]
    if price then
      up, down = math.max(up, price - base), math.max(down, base - price)
      if not top or price > week.prices[top] then top = i end
      last = i
    end
  end
  if not last then return nil end
  local out = { baseAt = up / (up + down), top = top, last = last, bars = {} }
  for i = 1, FW.DAYS do
    local price = week.prices[i]
    if price then
      out.bars[i] = { price = price, gap = price - base, share = math.abs(price - base) / (up + down),
        up = price >= base, tone = not breakEven and "plain" or price >= breakEven and "profit" or "loss" }
    end
  end
  return out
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

--- An amount as short as a column's label needs: "12g", "3g56s", "48s", "9c". The site sends a day's
-- price to about a hundredth of the week's range, so no label says more than that.
function FW.Short(copper)
  local c = math.floor(math.abs(copper) + 0.5)
  if c >= 100000 then return math.floor(c / 10000 + 0.5) .. "g" end
  if c >= 100 then
    local silver = math.floor(c / 100 + 0.5)
    if silver < 100 then return silver .. "s" end
    local rest = silver % 100
    return math.floor(silver / 100) .. "g" .. (rest > 0 and ("%02ds"):format(rest) or "")
  end
  return c .. "c"
end
