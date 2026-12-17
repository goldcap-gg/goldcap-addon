local _, GC = ...

-- WoW: Forever: an item that is not a commodity, judged against what the same item -- or, for a
-- piece of gear with random suffixes, the same version -- sold for on this auction house over the
-- last week (goldcap.gg's GCF1 S and V sections, GC.Data.ForeverSales / ForeverVersionSales).
-- ClickUp 1an60dzy9nt. Pure: figures in, figures out.
--
-- The rules are the backtest's (wow-auction's scripts/analytics/forever-items-under-market/, prod
-- tape 2026-11-06..23, the 8 big houses, lots that stood an hour, resold at 90% of the median when
-- the item sold there again inside 48 h, else to a vendor). Per house a day:
--   * not gear at most 50% of its median, sold 35+ times a week: 360 lots, 76% resold, +17g;
--   * gear at most 40% of its version's median, 7+ a week, median under 10g: weapons +7g, armor
--     +16.6g, a quarter to a third of the buys losing;
--   * with no sales floor every rule lost (not gear, 50%, 7+ a week: -7g a day), and gear with a
--     median of 10g or more lost 1.2g a lot.
-- A version that sells twice a day or so pays at a higher price too: 15+ sales a week, at 40-50% of
-- its median, returned 34% and 39% of the gold paid on two stretches of tape (22-27.11 and, unseen
-- before, 03-07.12.2026; the 8 big houses, every such lot bought and posted for 24 h), 84-86% of the
-- pieces in profit, over zero on every house. At 50-60% it was 6-9% and lost on two of them; a
-- version sold 3-6 times a week lost at every price.
-- A version its house sold 3 to 6 times a week lost by its own median at every price. By the lower of
-- that and what the other big houses sold it for (the site works it out, GCF1's W), lots at up to 30%
-- of it returned 119% and 122% of the gold paid on two stretches of tape (03-07.12 and 08-11.12.2026),
-- 78-80% of the pieces in profit, over zero on all eight houses (RARE_VERSION).
-- What is no gear is bought by the median but does not sell near it: over 379 such buys made in DEALS
-- (25.11-02.12.2026, 95 players) the sales came at 0.78 of "90% of the median" and at 1.00 of 90% of
-- p25, the price a quarter of the week's sales went under. So that is what its row and its Check count
-- on (NOT_GEAR.exitOfQuarter); on the tape the lots it leaves out were the losing ones.
-- A green piece's version with a median of 10g and more lost for being posted at 90% of it: posted
-- lower, and for less each day, it pays too (DEAR_VERSION).
GC.ForeverItemMarket = {}
local M = GC.ForeverItemMarket

M.C = {
  NOT_GEAR = { share = 0.50, minPerWeek = 35, exitOfQuarter = 0.90 },
  GEAR = { share = 0.40, minPerWeek = 7, maxRef = 100000 },
  -- One version of a piece ("of the Bear"), sold this often: up to this share of its median.
  FAST_VERSION = { share = 0.50, minPerWeek = 15 },
  -- One version of a piece, sold this seldom: up to this share of what the site says it is worth.
  RARE_VERSION = { share = 0.30, minPerWeek = 3 },
  -- A dearer version of a green piece, from GEAR.maxRef up to this median. `exits`: the share of the
  -- median it is posted at on the day it is bought and on each day after, the last one standing.
  DEAR_VERSION = { share = 0.40, maxRef = 300000, exits = { 0.80, 0.70, 0.60, 0.50, 0.40 } },
  -- Where the resale is listed: under the median, so it sells in the 48 h the backtest gave it.
  EXIT_SHARE = 0.90,
  -- One 8-hour post's deposit on Forever, a share of the vendor price (Red Linen Bag: vendor 2s
  -- 50c, deposit 50c; owner's save, 2026-11-22). Counted once, as the post that does not sell.
  DEPOSIT_SHARE = 0.20,
  -- The most the player should hold of one item at once: half a day of its sales.
  HELD_DAYS = 0.5,
  WEEK_HOURS = 168,
  -- The lots a fold ladder is spread into (Units): the cheapest five levels hold more than enough.
  UNITS = 20,
}
local C = M.C

local function positive(n)
  return type(n) == "number" and n == n and n > 0
end

-- Whether a version ("0" is the plain piece) with this median is the dear rule's.
function M.IsDear(median, version)
  return positive(median) and version ~= nil and version ~= "0" and median >= C.GEAR.maxRef
    and median < C.DEAR_VERSION.maxRef
end

-- The share of its median a piece is posted at `days` whole days after it was bought (nil: that day).
function M.ExitShare(median, version, days)
  if not M.IsDear(median, version) then return C.EXIT_SHARE end
  local exits = C.DEAR_VERSION.exits
  return exits[math.max(1, math.min(#exits, (days or 0) + 1))]
end

-- The most a lot of any version of a piece may cost, `top` the median of its dearest one.
function M.MostUnit(top)
  local most = math.floor(math.min(top, C.GEAR.maxRef - 1) * C.FAST_VERSION.share)
  if top < C.GEAR.maxRef then return most end
  return math.max(most, math.floor(math.min(top, C.DEAR_VERSION.maxRef - 1) * C.DEAR_VERSION.share))
end

-- `sold`: GC.Data.ForeverSales or ForeverVersionSales. `gear`: a weapon or armor, measured per
-- version. `version`: the figures are one version's own, which a fast one is allowed more for.
-- `green`: the client says the piece is of that quality, the only one a dear version is taken of. nil
-- when the item does not sell often enough, or its gear is too dear, to be a deal. `resale`: the unit
-- price what is no gear is resold at, nil where the median's share is (M.ExitShare).
function M.Reference(sold, gear, version, green)
  if type(sold) ~= "table" or not positive(sold.median) or not positive(sold.hours) then return nil end
  local rule = gear and C.GEAR or C.NOT_GEAR
  local perWeek = (sold.sales or 0) * C.WEEK_HOURS / sold.hours
  if perWeek < rule.minPerWeek then
    if not (gear and version and positive(sold.rare)) or perWeek < C.RARE_VERSION.minPerWeek
        or sold.rare >= rule.maxRef then return nil end
    return { ref = sold.rare, ceiling = math.floor(sold.rare * C.RARE_VERSION.share), perWeek = perWeek,
      perDay = sold.perDay, gear = true, version = version }
  end
  local dear = gear and green and M.IsDear(sold.median, version)
  if rule.maxRef and sold.median >= rule.maxRef and not dear then return nil end
  local share = dear and C.DEAR_VERSION.share or rule.share
  if gear and version and not dear and perWeek >= C.FAST_VERSION.minPerWeek then share = C.FAST_VERSION.share end
  local resale = rule.exitOfQuarter and positive(sold.p25) and math.floor(sold.p25 * rule.exitOfQuarter + 1e-6) or nil
  return { ref = sold.median, ceiling = math.floor(sold.median * share), resale = resale, perWeek = perWeek,
    perDay = sold.perDay, gear = gear and true or false, version = gear and version or nil }
end

-- One 8-hour post's deposit for an item a vendor pays `vendor` for; 0 when it pays nothing.
function M.Deposit(vendor)
  return positive(vendor) and math.ceil(vendor * C.DEPOSIT_SHARE) or 0
end

-- The buy: of `units` (one version's lot prices, cheapest first, over the ceiling too), the lots
-- at or under the ceiling, as many as there is `room` for. Each resells at `ref.resale`, or without
-- one at 90% of the median (a dear version, `ref.version`, at the share it is first posted at), or one copper under the first lot the
-- buy leaves on the book when that is lower: a lot under the median the player had no room for still
-- has to be beaten. `deposit` (M.Deposit) is paid once a
-- lot, as the post that does not sell. `firstProfit` is what one press makes (an item buy is one
-- lot); `profit` all of them. nil when nothing is to be bought.
function M.Plan(ref, units, deposit, room)
  if type(ref) ~= "table" or type(units) ~= "table" or not positive(room) then return nil end
  local take, cost = 0, 0
  for _, unit in ipairs(units) do
    if take >= room or unit > ref.ceiling then break end
    take = take + 1
    cost = cost + unit
  end
  if take == 0 then return nil end
  local exit = ref.resale or math.floor(ref.ref * M.ExitShare(ref.ref, ref.version) + 1e-6)
  local after = units[take + 1]
  if positive(after) and after - 1 < exit then exit = after - 1 end
  deposit = positive(deposit) and deposit or 0
  local each = exit - math.ceil(exit * 5 / 100) - deposit
  return { take = take, cost = cost, exit = exit, deposit = deposit, profit = each * take - cost,
    firstProfit = each - units[1], discount = 1 - units[1] / ref.ref }
end

function M.HeldCap(perDay)
  local n = positive(perDay) and math.floor(perDay * C.HELD_DAYS) or 0
  return n < 1 and 1 or n
end

-- A fold ladder ({ { unit, qty }, ... }) as one price per lot: every Forever item lot is one unit
-- (the owner's save, 2026-11-06).
function M.Units(ladder, limit)
  local out = {}
  limit = limit or C.UNITS
  for _, level in ipairs(type(ladder) == "table" and ladder or {}) do
    for _ = 1, level[2] or 0 do
      if #out >= limit then return out end
      out[#out + 1] = level[1]
    end
  end
  return out
end
