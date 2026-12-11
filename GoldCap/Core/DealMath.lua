local _, GC = ...

GC.DealMath = {}

-- Float ratios vs decimal thresholds: 1 - 900000/1000000 is 0.09999999999999998,
-- and round-percentage listings are common, so every comparison gets an epsilon.
local EPS = 1e-9

-- The two figures every board row shows against the market: how far under it the unit sits
-- (`discount`, a fraction) and what reselling `qty` at it would make after the 5% cut, against
-- what they cost (`profit`; `cost` defaults to unitPrice * qty -- a YOUR PRICE row passes the
-- exact sum over the levels it buys). nil when there is no market to measure against -- no
-- value, or a realm item with no region reference (see Evaluate below for why its own median is
-- no yardstick). Evaluate uses it for a deal; the Sniper's watched and YOUR PRICE rows use it
-- for items that are not one (in game 2026-09-23 a pinned row showed its unit price and nothing
-- else).
-- A price that is one scan's look at the auction house (WoW: Forever, Core/ForeverScan.lua) rather
-- than a market. Every value GetItemValue answers from a scan carries source "scan": the player's
-- own last scan, and the Companion's community price (kind "crowd"), which is a scan too.
function GC.DealMath.IsScan(value)
  return type(value) == "table" and value.source == "scan"
end

-- The player's OWN single scan: "what you just saw once". Not a market, and not a community
-- price either -- the one scan-sourced value a surface that accepts community prices still refuses.
function GC.DealMath.IsOwnScan(value)
  return GC.DealMath.IsScan(value) and value.kind ~= "crowd"
end

function GC.DealMath.Measure(unitPrice, qty, value, cost)
  if not value or not value.mv or value.mv <= 0 then return nil end
  -- One player's own scan (WoW: Forever, Core/ForeverScan.lua) is not a market: no Deals row,
  -- no pinned row's profit is measured against it.
  if GC.DealMath.IsScan(value) then return nil end
  if value.kind == "realm_item" and not value.ref then return nil end
  return { discount = 1 - (unitPrice / value.mv),
    profit = math.floor(value.mv * 0.95) * qty - (cost or unitPrice * qty) }
end

function GC.DealMath.Evaluate(live, value, cfg)
  if not value or not value.mv or value.mv <= 0 then return nil end
  -- A realm item is a deal only against the REGION's price for it (the import's T section,
  -- exposed as `ref`). Its own realm median is not a second-best yardstick: a realm item can
  -- sit at two listings for days, and a median of two is whatever the odd one out happens to
  -- be. Measured in game 2026-09-11, before T shipped: two lots of Leather Gauntlets of the
  -- Sun, 90,000 and 5.4 million, made a "median" of 2.7 million -- so the cheap one showed as
  -- 97% off with 2.5 million gold of profit that could never be realised. Every one of those
  -- rows was noise, and the honest answer is not a smaller number, it is no row at all.
  -- Commodities are untouched: their market value is measured across the region already.
  local qty = live.qty or 1
  local measured = GC.DealMath.Measure(live.unitPrice, qty, value)
  if not measured then return nil end
  local discount, profit = measured.discount, measured.profit
  if discount < cfg.watchDiscount - EPS then return nil end

  -- Estimated stress-exit profit (Sniper discovery rework): mirrors the SHAPE of Check's own
  -- stressProfit (SniperDecision.Evaluate) so the number discovery sorts and displays by is the
  -- one that predicts what a live Check will say, not just how far under mv the ask sits.
  -- estExitUnit stands in for the live competing ask discovery has no order book to read:
  -- stressUnit (the same fact.stressUnit GC.Data.GetItemValue exposes) capped at mv, since a
  -- resale can never be usefully projected above the market value that produced it. Falls back
  -- to mv alone -- the same ceiling `profit` above has always used -- whenever this value
  -- carries no usable stressUnit (bundled data, a realm item, or a watch-loop poll of an item
  -- nobody has imported verification for), so estProfit degrades to the old projection instead
  -- of going nil.
  -- Only the 5% AH cut is modeled here, same fee `profit` above already applies. The deposit is
  -- unknowable at this point: it comes from a live StartCommoditiesPurchase quote, which
  -- discovery never has (that is exactly what Check's own live requery is for).
  local estExitUnit = value.stressUnit
  if not estExitUnit or estExitUnit <= 0 or estExitUnit > value.mv then estExitUnit = value.mv end
  local estProfit = math.floor(estExitUnit * qty * 0.95) - live.unitPrice * qty

  -- Liquidity gate against thin-market noise: an inflated mv with no real turnover
  -- otherwise dominates the tier+profit sort. Only an import entry's absent sold/day
  -- carries meaning ("zero recorded sales in the realm's last 24h"); bundled data has
  -- no liquidity figure at all, so gating on it would zero out HOT/GOOD for anyone who
  -- hasn't imported yet -- skip the gate entirely for bundled (or sourceless) values.
  -- A region-payload value (Core/Data.lua's GetItemValue, source "region") carries the same
  -- measured sold/day an import does, so it is gated the same way.
  local gated = value.source == "import" or value.source == "region"
  local sold = gated and (value.sold or 0) or nil

  -- Anti-dump gate (Sniper v2): a market actively crashing >= dumpTrendPct in
  -- the last 24h can't be trusted as "cheap" -- the mv itself may already be
  -- stale and falling, so cap it below GOOD no matter how good today's
  -- discount/profit look. Missing trend (no import, or the wire format
  -- omitted it -- see @wowa/tsm's itemToken) means no gate, same as before
  -- this field existed. Independent of, and composes with, the liquidity
  -- gate above -- either one alone is enough to deny HOT/GOOD.
  local falling = value.trend ~= nil and value.trend <= -cfg.dumpTrendPct

  local tier
  if discount > cfg.suspectDiscount + EPS then
    tier = "SUSPECT"
  elseif discount >= cfg.hotDiscount - EPS and profit >= cfg.hotProfit
      and (not gated or sold >= cfg.hotMinSold - EPS) and not falling then
    tier = "HOT"
  elseif discount >= cfg.goodDiscount - EPS and profit >= cfg.goodProfit
      and (not gated or sold >= cfg.goodMinSold - EPS) and not falling then
    tier = "GOOD"
  else
    tier = "WATCH"
  end

  return {
    itemID = live.itemID,
    isCommodity = live.isCommodity,
    auctionID = live.auctionID,
    unitPrice = live.unitPrice,
    qty = qty,
    -- Fix 1: how much is really out there (a browse-scan's totalQuantity, or a commodity
    -- book's summed level quantities) -- distinct from `qty`, which is only how much THIS
    -- deal proposes to buy. nil whenever the caller has no such figure (plain watchlist
    -- item snapshots never did, and still don't).
    avail = live.avail,
    mv = value.mv,
    discount = discount,
    profit = profit,
    estProfit = estProfit,
    estExitUnit = estExitUnit,
    tier = tier,
    falling = falling,
  }
end

-- Whether the board takes a market row under the player's "Min profit per buy"
-- (settings.sniper.minimumProfitCopper, `cfg` here). Check (SniperDecision.Evaluate) and the fast
-- loop's trigger (Core/Trigger.lua) have always honoured it; the scan did not, so a row whose
-- whole buy projected a few silver sat on the board as a lead until a Check refused it. In game
-- 2026-09-23 a Coastal Rejuvenation Potion read 97% off and +92s -- its planned buy projected
-- 2s 61c against a 5g floor -- and half the board wore AVOID.
--
-- Measured on `estProfit`: the stress-exit projection Evaluate above already makes for the buy
-- the row plans, and the one shaped like the figure Check holds against the same setting. Not a
-- second formula. Two kinds of row are the player's own choice and never turned away: a pinned
-- item (`cfg.watchPins`) and a YOUR PRICE row (`deal.cap`). No setting, no floor.
local function pinned(itemID, cfg)
  for _, pin in ipairs(type(cfg) == "table" and type(cfg.watchPins) == "table" and cfg.watchPins or {}) do
    if pin == itemID then return true end
  end
  return false
end
-- Whether the item is pinned (`cfg.watchPins`): WoW: Forever's ITEMS board shows a pin whatever
-- kind of item the player narrowed it to (Core/ForeverDeals.lua).
GC.DealMath.Pinned = pinned

function GC.DealMath.BoardAdmits(deal, cfg)
  local minimum = type(cfg) == "table" and cfg.minimumProfitCopper or nil
  if type(minimum) ~= "number" or deal.cap or pinned(deal.itemID, cfg) then return true end
  return type(deal.estProfit) ~= "number" or deal.estProfit >= minimum
end

-- A followed group's row is a deal (owner, 2026-10-25: "DEALS is for deals"), so it is held to
-- the player's Min profit per buy as any deal is (owner, 2026-12-06: GROUP rows at +1g to +8g on a
-- 10g setting). On the whole buy, after the cut: buildCapDeal's estProfit, measured against the
-- lower of the group's usual price and the market. A row with no yardstick (`mv` nil) has no
-- profit to hold and stays, as does a pinned item; the player's own price (a cap not followed) is
-- their rule and never held to it.
function GC.DealMath.GroupRowAdmits(deal, cfg)
  if not deal.capFollowed or deal.mv == nil then return true end
  return GC.DealMath.BoardAdmits({ itemID = deal.itemID, estProfit = deal.estProfit }, cfg)
end

-- Whether discovery keeps a market row the live Check could still pass: at the best exit the
-- Check could use, its buy reaches the Check's own profit floor, minimum profit and minimum return
-- alike (GC.SniperDecision.ExitCanClear). The board showed rows from 10% under the market while
-- the Check needs about 18% for a 10% return, so many rows were certain to be refused, each after
-- a drill. A pinned item and a YOUR PRICE row are the player's own and never turned away.
function GC.DealMath.ExitAdmits(deal, value, cfg)
  if deal.cap or pinned(deal.itemID, cfg) or not GC.SniperDecision then return true end
  return GC.SniperDecision.ExitCanClear(GC.SniperDecision.MarketFromValue(value), cfg, deal.unitPrice, deal.qty)
end

-- The lowest item quality the boards find under the market (settings.sniper.lowestQuality): 0 poor,
-- 1 common, 2 uncommon, 3 rare, 4 epic. Anything else reads as the default, Common.
GC.DealMath.QUALITY_DEFAULT, GC.DealMath.QUALITY_MAX = 1, 4

function GC.DealMath.QualityFloor(cfg)
  local q = type(cfg) == "table" and cfg.lowestQuality or nil
  if type(q) ~= "number" or q ~= math.floor(q) or q < 0 or q > GC.DealMath.QUALITY_MAX then
    return GC.DealMath.QUALITY_DEFAULT
  end
  return q
end

-- Whether a row found under the market clears the player's lowest item quality. Never turned away
-- for it, by the fields the rows carry: a vendor row (`deal.forever == "vendor"`: what a vendor pays
-- is a profit at any quality), a YOUR PRICE row (`deal.cap`), a followed group's (`capFollowed`, or
-- WoW: Forever's `refSource == "group"`) and a pinned item. A quality the client has not told us
-- (`quality` nil) passes: the filter never asks for item info itself.
function GC.DealMath.QualityAdmits(deal, quality, cfg)
  if deal.forever == "vendor" or deal.cap or deal.capFollowed or deal.refSource == "group"
      or pinned(deal.itemID, cfg) then
    return true
  end
  if type(quality) ~= "number" then return true end
  return quality >= GC.DealMath.QualityFloor(cfg)
end

-- The player's two DEALS filters on a board row (GC.SniperDecision.PlayerFilters; Discord
-- 2026-12-11). "Min discount %" holds a row to at least that discount, the very figure the row
-- shows (`deal.discount`, Measure above); "Max gold per buy" leaves out a row whose one unit
-- already costs more than the cap, since no buy of it can fit. A lot of several units under the
-- cap each but over it whole stays, and its Check says so. Never turned away: a pinned item; and
-- from the discount, the rows QualityAdmits keeps too (a vendor row, a YOUR PRICE row, a followed
-- group's), which are not measured against the market. A setting the panel would never write
-- reads as off here (the Check fails closed on it). Answers true, or false and "cap" | "discount".
function GC.DealMath.FiltersAdmit(deal, cfg)
  if type(deal) ~= "table" or pinned(deal.itemID, cfg) then return true end
  local decide = GC.SniperDecision and GC.SniperDecision.PlayerFilters
  if not decide then return true end
  local maxBuy, minDiscount = decide(cfg)
  if maxBuy == false then return true end
  if maxBuy and not deal.priceUnknown and type(deal.unitPrice) == "number" and deal.unitPrice > maxBuy then
    return false, "cap"
  end
  if minDiscount and not (deal.forever == "vendor" or deal.cap or deal.capFollowed or deal.refSource == "group")
      and type(deal.discount) == "number" and deal.discount < minDiscount - EPS then
    return false, "discount"
  end
  return true
end

function GC.DealMath.PriceIncreaseExceeds(quotedTotal, updatedTotal, maxRatio)
  local threshold = quotedTotal * (1 + maxRatio)
  return updatedTotal > threshold + math.abs(threshold) * EPS
end

-- The GROSS price to project a resale against, before the 5% AH cut -- callers still apply
-- their own floor(unit * 0.95). `competing` is GC.Book.Fill's cheapest surviving ask.
--
-- You cannot sell above what is already listed, so an mv the visible market broadly
-- contradicts must not drive the projection: on 2026-08-10 an mv of 195g on an item trading
-- near 35g turned into a +63,201g "profit" on the confirmation dialog. Clamping to one copper
-- under the competing ask is the same rule the Sell tab (Services/Sell/) already posts at
-- (`recommended = max(1, quote - 1)`), so the buy screen and the sell screen finally agree.
-- A legitimate snipe is untouched: the competing ask sits near mv, not far below it.
-- The market value arrives from an import that has been wrong before, and this function
-- is the last place a bad one can be caught before it reaches a projection.
function GC.DealMath.SellUnit(mv, competing)
  -- Guard against non-positive market values: there is no usable projection without one.
  if not mv or mv <= 0 then
    if not competing or competing <= 0 then return 1, false, nil end
    local ask = competing - 1
    if ask < 1 then ask = 1 end
    return ask, true, nil
  end
  if not competing or competing <= 0 then return mv, false, nil end
  local ratio = mv / competing
  local ask = competing - 1
  if ask < 1 then ask = 1 end
  if ask < mv then return ask, true, ratio end
  return mv, false, ratio
end

-- How hard to shout about a price that moved between the quote and the purchase.
-- Two thresholds on purpose: one alarm that fires on a 6% drift is the mechanism that trains
-- players to click through it, so the loud treatment is reserved for a rise that changes the
-- decision. Built on PriceIncreaseExceeds above so both tiers inherit its epsilon contract.
function GC.DealMath.RequoteSeverity(quotedTotal, updatedTotal, warnRatio, loudRatio)
  local ratio = (quotedTotal and quotedTotal > 0) and (updatedTotal / quotedTotal) or nil
  if not ratio then return "none", nil end
  if GC.DealMath.PriceIncreaseExceeds(quotedTotal, updatedTotal, loudRatio) then
    return "loud", ratio
  end
  if GC.DealMath.PriceIncreaseExceeds(quotedTotal, updatedTotal, warnRatio) then
    return "warn", ratio
  end
  return "none", ratio
end
