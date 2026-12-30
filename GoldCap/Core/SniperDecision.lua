local _, GC = ...

-- ACTIVATION BRANCH. Owner-authorized on 2026-08-16 after the first computed SAFE was observed
-- in shadow (item 236775, evidence in
-- docs/superpowers/reports/2026-08-12-verified-sniper-shadow-checklist.md). With this true a
-- mathematically SAFE decision reaches the player as buyable and a hardware click can complete
-- a real purchase. Setting it back to false is the rollback, and it is a one-word change.
GC.SniperDecision = { VERSION = 1, SAFE_PURCHASES_ENABLED = true }

-- Above this 24h market-value trend (whole percent), the import's stressUnit is treated as
-- spike-contaminated and the velocity release's ceiling deflates to the pre-spike estimate,
-- stress / (1 + trend/100). The stress exit is computed server-side from a 24-HOUR tape, so a
-- multi-hour price spike lifts it with the spike -- measured in game 2026-08-17: Crystalline
-- Glass exported stress 11g19s during a spike while the week's clearing price sat at 7g, and
-- Sanguithorn Tea arrived with trend +201%. The server is growing a weekly-median cap of its
-- own; this is the client-side layer for sessions running on an import taken mid-spike.
-- This constant is the DEFAULT: the live threshold is settings.sniper.spikeTrendPct
-- (player-editable in the settings panel), which reaches Evaluate through its config
-- (normalizeConfig validates it) and GC.Flips.RecommendPost's sell-side queue ceiling
-- through opts.spikePct (SellPositions passes it). Both fall back here when unset.
GC.SniperDecision.SPIKE_TREND_PCT = 30

-- A 24h market-value FALL of this many whole percent or more refuses the buy outright
-- (`market_falling`): the market value the whole trade is measured against is itself sliding,
-- and the exit is priced from a tape taken before the slide. This constant is the DEFAULT; the
-- live threshold is settings.sniper.dumpTrendPct, the "Dump-trend cap %" the settings panel has
-- always shown and described as "refuse a buy when the price fell more than this in the last 24
-- hours" -- a promise nothing kept, because both this gate and its discovery-time twin were
-- written as a hardcoded 10. Core/DealMath.lua reads the same setting for the discovery tier.
--
-- 30, where it shipped as 10. Three weeks of hourly snapshots (wow-auction's
-- scripts/analytics/sniper-exit-backtest.sql, 2026-10-19 to 11-09, us and eu): buys of an item
-- that had fallen 10-20% in a day resold at the exit 94-100% of the time and lost 0-4%, and those
-- fallen further 95-97% and 0-5%, the same as an item that had not moved (96-97%, 1-3%). The exit
-- is already priced under the week's clearing price and the tape's spread; at 10 this gate refused
-- about a fifth of the buys that would have passed, for nothing.
GC.SniperDecision.DUMP_TREND_PCT = 30

-- The most of an item's daily sales one buy may take (DemandCap). 2% until 0.27.1. Measured on the
-- week to 2026-11-09 against the lots that really sold at the exit price or more in the next 24
-- hours (the site's scripts/analytics/sniper-exit-backtest.sql, 1,269 buys): 2% of a day's sales
-- resold inside a day in 78-83 buys of 100, 5% in 73-78, 10% in 67-71, and half the buys could
-- have resold a quarter of a day. A buy two and a half times the size gives up five of those
-- hundred, and what does not resell inside the day is still stock bought under the exit.
-- The stock listed and the stress discount shrank it further until 0.48.0. Kept at 5% then: on
-- the real order book (DemandCap's comment), 10% of a day added nothing on EU's walls and 9% on
-- US's. A day's sales were read there as the last 24 hours, where DemandCap reads the typical day.
GC.SniperDecision.MAX_DAILY_DEMAND_SHARE = 0.05

-- The largest "Max wallet per buy %" (maxCapitalShare) a player may set, and the share past which
-- SETTINGS warns that one buy is a big risk. 0.20 was the most until 0.63.0. A player with 2,000g
-- asked for 30 or 40% (Discord, 2026-12-14), and on WoW: Forever nothing from 5% to 20% changed a
-- market row at all, which gets a quarter of the wallet there (GC.ForeverDeals.BuyLimits). Half is
-- as much as a buy a vendor pays for is given; a dearer one is still the player's "Buy anyway".
GC.SniperDecision.MAX_CAPITAL_SHARE = 0.50
GC.SniperDecision.RISKY_CAPITAL_SHARE = 0.20

-- The fewest units a day an item must sell to be bought for resale. 10, where it was 3: over the
-- same three weeks an item selling 3-9 a day reached its exit within a day 36-44% of the time,
-- one selling 10-49 a day 89-92%.
GC.SniperDecision.MIN_SOLD_PER_DAY = 10

-- The least share of an item's listings that must have sold (of those that sold or expired over the
-- last day, the site's sellThroughBps) for it to be bought for resale. 60%, where it was 70%. The
-- site's exit backtest (scripts/analytics/sniper-exit-backtest.sql's resale rule) on retail, the week
-- to 2026-12-04, one cheap lot over an untouched floor, every other gate as here:
--   under 50%: 1,983 buys, 82% resold at the exit, 13% lost, median return 26%, worst tenth -5%
--   50-60%:      546 buys, 88%, 10%, 24%, worst tenth +10%; 2% of a day resold at the exit in 67
--   60-70%:      524 buys, 94%,  4%, 29%, +12%; 2% of a day in 76
--   70-85%:      662 buys, 96%,  3%, 30%, +12%; 2% of a day in 80
-- and the week to 2026-11-27, the same way:
--   50-60%:      535 buys, 91%,  5%, 31%, +12%
--   60-70%:      501 buys, 91%,  6%, 27%, +11%
--   70-85%:      737 buys, 96%,  2%, 30%, +12%
-- Items at 60-70% paid as those over 70% did in both weeks, a few more of their buys lost a little,
-- and the worst tenth stayed well over cost. 50-60% lost one buy in ten in one of the two weeks, so
-- the bar stops at 60. It had cost deals as the market slowed: of the items DEALS had bought, the share of days at 70% or more
-- fell from about 68% in August to 47% in December (liquidity_snapshots).
GC.SniperDecision.MIN_SELL_THROUGH_BPS = 6000

-- The most units one purchase may hold, whatever settings.sniper.maxQuantity says -- the bound
-- the settings panel's field, discovery's flip size and Evaluate's own config all clamp to.
-- It was a bare 200 in three places, with no setting behind it: a wall of cheap cloth the
-- demand cap allowed 1,800 of took five purchases (seen in game 2026-09-21: 4 x 200, then 99).
-- What keeps a big number honest is not this ceiling but the gates under it -- the share of
-- daily sales (DemandCap), the share of the wallet, and the profit floors on the whole fill.
GC.SniperDecision.MAX_QUANTITY_CEILING = 5000

local MAX_EXACT = 9007199254740991
-- Three hours, calibrated to the upstream rather than picked round. Blizzard republishes
-- commodity data roughly once an hour, so a two-hour limit left no room for a single missed
-- ingest cycle and refused ordinary healthy data. Three tolerates one missed cycle and still
-- catches what this gate exists for: a dead Companion, an abandoned session, a day-old import.
local SOURCE_MAX_AGE = 10800
local MAXIMUM_ROI = 10 -- 1000%; larger edited settings fail closed instead of relaxing.

local function isFinite(n)
  return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function isInteger(n)
  return isFinite(n) and n % 1 == 0 and n >= 0 and n <= MAX_EXACT
end

local function isSignedInteger(n)
  return isFinite(n) and n % 1 == 0 and math.abs(n) <= MAX_EXACT
end

local function safeAdd(a, b)
  if a > MAX_EXACT - b then return nil end
  return a + b
end

-- `a` may be a prior signed profit while `b` is always a non-negative exact integer.
-- The branch avoids constructing an out-of-range intermediate before rejecting it.
local function safeSubtract(a, b)
  if a < -MAX_EXACT or a > MAX_EXACT or b < 0 or b > MAX_EXACT then return nil end
  if a < 0 and b > MAX_EXACT + a then return nil end
  return a - b
end

local function safeMultiply(a, b)
  if a ~= 0 and b > math.floor(MAX_EXACT / a) then return nil end
  return a * b
end

local function safeCeilDiv(n, d)
  local adjusted = safeAdd(n, d - 1)
  return adjusted and math.floor(adjusted / d) or nil
end

local function requiredProfitFor(entryTotal, minimumProfitCopper, minimumRoi)
  -- Preserve the caller's finite numeric ROI exactly as the v1 contract defines it. The
  -- multiplication is checked before ceil so an edited setting cannot round an unsafe value.
  local roiProduct = entryTotal * minimumRoi
  if not isFinite(roiProduct) or roiProduct < 0 or roiProduct > MAX_EXACT then return nil end
  local required = math.ceil(roiProduct)
  if not isInteger(required) then return nil end
  return math.max(minimumProfitCopper, required)
end

local function clamp(n, low, high)
  if n < low then return low end
  if n > high then return high end
  return n
end

-- The player's two DEALS filters (SETTINGS -> WHAT COUNTS AS A DEAL; Discord 2026-12-11): "Max
-- gold per buy" (`maxBuyCopper`, in copper) and "Min discount %" (`minDiscountPct`, a whole
-- percent under the market value a row is measured against). 0 or absent is off. Answers the cap
-- in copper or nil, and the discount as a fraction or nil; `false` for a value present but not one
-- the settings panel writes, which normalizeConfig fails closed on and the board reads as off.
-- The one reading of the two settings: the board (GC.DealMath.FiltersAdmit), the per-buy limits
-- below and WoW: Forever's ceilings (GC.ForeverDeals.CeilingFor) all come through here.
function GC.SniperDecision.PlayerFilters(config)
  if type(config) ~= "table" then return nil, nil end
  local cap, pct = config.maxBuyCopper, config.minDiscountPct
  if cap ~= nil and not isInteger(cap) then return false end
  if pct ~= nil and not (isInteger(pct) and pct <= 99) then return false end
  return (cap ~= nil and cap > 0) and cap or nil, (pct ~= nil and pct > 0) and pct / 100 or nil
end

local function normalizeConfig(config)
  if type(config) ~= "table" then return nil end
  local maxBuy, minDiscount = GC.SniperDecision.PlayerFilters(config)
  if maxBuy == false then return nil end
  local capital = config.maxCapitalShare
  local demand = config.maxDailyDemandShare
  local quantity = config.maxQuantity
  local profit = config.minimumProfitCopper
  local roi = config.minimumRoi
  if not isFinite(capital) or not isFinite(demand) or not isSignedInteger(quantity)
      or not isSignedInteger(profit) or not isFinite(roi) then
    return nil
  end
  if roi > MAXIMUM_ROI then return nil end
  -- Optional: how many hours of this item's sales the leftover cheap wall may amount to and
  -- still be treated as turnover rather than competition (the velocity release below). Absent
  -- means the default; present-but-garbage fails closed like every other field. 0 disables
  -- the release outright. Capped at 6h -- past that, "it will sell through" is a hope.
  local absorb = config.wallAbsorbHours
  if absorb ~= nil and not isFinite(absorb) then return nil end
  -- Optional: the spike-deflation threshold (whole percent, see SPIKE_TREND_PCT above).
  -- Same contract as wallAbsorbHours: absent means the default, present-but-garbage fails
  -- closed. Floor 1 so it cannot be disabled into deflating on every positive tick; ceiling
  -- 500 is effectively "never deflate" without letting a typo store nonsense.
  local spike = config.spikeTrendPct
  if spike ~= nil and not isFinite(spike) then return nil end
  -- Optional, same contract as the two above: absent means the default, present-but-garbage
  -- fails closed. Bounds match the settings panel's own field exactly (1-99), so a stored value
  -- can never be one the engine would silently re-clamp.
  local dump = config.dumpTrendPct
  if dump ~= nil and not isFinite(dump) then return nil end
  return {
    maxCapitalShare = clamp(capital, 0.01, GC.SniperDecision.MAX_CAPITAL_SHARE),
    maxDailyDemandShare = clamp(demand, 0, GC.SniperDecision.MAX_DAILY_DEMAND_SHARE),
    maxQuantity = clamp(quantity, 1, GC.SniperDecision.MAX_QUANTITY_CEILING),
    minimumProfitCopper = math.max(profit, 10000),
    minimumRoi = math.max(roi, 0.10),
    wallAbsorbHours = clamp(absorb or 2, 0, 6),
    spikeTrendPct = clamp(spike or GC.SniperDecision.SPIKE_TREND_PCT, 1, 500),
    dumpTrendPct = clamp(dump or GC.SniperDecision.DUMP_TREND_PCT, 1, 99),
    maxBuyCopper = maxBuy,
    minimumDiscount = minDiscount,
  }
end

-- The limits a player sets on ONE purchase, whatever else decides it: "Max units per buy"
-- (maxQuantity) and what one buy may spend (the budget): the share of the wallet
-- (maxCapitalShare), and no more than "Max gold per buy" (maxBuyCopper) when that is set.
-- `capped` says the gold cap is the tighter of the two, so a refusal names that limit and not the
-- wallet, which more gold would not move (`cap` is its figure). `normalized` is a config
-- normalizeConfig has already accepted, so every field is within bounds.
local function limitsFor(normalized, walletCopper)
  local budget = math.floor(walletCopper * normalized.maxCapitalShare)
  local cap = normalized.maxBuyCopper
  local capped = cap ~= nil and cap < budget
  return {
    maxQuantity = normalized.maxQuantity,
    budget = capped and cap or budget,
    share = normalized.maxCapitalShare, -- the share of the wallet `budget` is, for a needs-gold caption
    cap = cap,
    capped = capped or nil,
  }
end

-- The same two limits for a caller outside Evaluate. A live price cap (Core/Caps.lua) is the
-- player's own rule and may have no market data at all, so it applies exactly these two and
-- nothing market-derived -- but it must apply them as Evaluate does, through the same bounds,
-- or "your wallet limit" would mean one thing on a cap row and another on every other row.
-- nil, as Evaluate's own fail-closed answer is, when the settings or the wallet are not numbers.
function GC.SniperDecision.BuyLimits(config, walletCopper)
  local normalized = normalizeConfig(config)
  if not normalized or not isInteger(walletCopper) then return nil end
  return limitsFor(normalized, walletCopper)
end

local function preflightLevels(levels, maximum)
  if type(levels) ~= "table" then return nil, "invalid" end
  local visible, remaining, cost = 0, maximum, 0
  for i = 1, #levels do
    local level = levels[i]
    if type(level) ~= "table" or not isInteger(level.unitPrice) or not isInteger(level.quantity)
        or level.unitPrice <= 0 then
      return nil, "invalid"
    end
    visible = safeAdd(visible, level.quantity)
    if not visible then return nil, "invalid" end
    local take = math.min(level.quantity, remaining)
    local line = safeMultiply(level.unitPrice, take)
    cost = line and safeAdd(cost, line)
    if not cost then return nil, "invalid" end
    remaining = remaining - take
  end
  return visible
end

local function resultTemplate()
  return {
    version = GC.SniperDecision.VERSION,
    status = "AVOID",
    buyable = false,
    reasons = {},
    quantity = 0,
    entryTotal = nil,
    entryUnitDisplay = nil,
    competingUnit = nil,
    exitUnit = nil,
    ahCut = nil,
    deposit = 0,
    stressProfit = nil,
    requiredProfit = nil,
  }
end

-- The figures of a planned buy, as a SAFE result carries them -- what a refusal the wallet limit
-- alone decided takes over from the plan it would have made with the gold (see Evaluate's end).
local PLAN_FIELDS = { "quantity", "entryTotal", "entryUnitDisplay", "competingUnit", "exitUnit",
  "ahCut", "deposit", "stressProfit", "requiredProfit" }

-- The set of reasons the engine can return, and the sentence each one shows a player.
--
-- Through GC.L, even though nothing in this file draws anything. These are the most-read
-- sentences in the addon -- the check panel leads with one every time it refuses -- and
-- they sat English in eleven languages because every localisation guard looks for files
-- that EMIT text (SetText, AddLine, GC.Print). A file that hands prose to a caller is
-- invisible to that test; spec/locale_contract_spec.lua now pins this table directly. Kept
-- beside REASON_ORDER so a new gate cannot be added without deciding both its rank and its
-- explanation; the spec walks REASONS and fails if any is unexplained.
--
-- A bare token tells the player what the engine calls the problem. It has to say what to do:
-- "source_stale" is useless, "the price data is over two hours old" plus how to refresh it is
-- an instruction.
GC.SniperDecision.REASONS = {}
-- @localised-keys: literals in this table ARE GC.L keys; see the comment above for why
-- the lookup happens where the table is read rather than where it is built.
local REASON_TEXT = {
  live_verification_required = "Needs a live price check before it can be bought.",
  realm_item_unverified = "This is a realm item, and GoldCap only verifies commodity prices.",
  realm_no_reference = "No region reference for this item yet. Import again once goldcap.gg publishes one.",
  bundled_data_unverified = "Priced from bundled sample data, not from your realm.",
  source_stale = "The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads.",
  market_value_estimated = "The market value is an estimate, not a measurement.",
  price_history_sparse = "Too little price history to trust the value.",
  listings_too_low = "Too few sellers to read a real price.",
  velocity_missing = "No sales data for this item.",
  velocity_too_low = "Sells too rarely: you would be holding it for a long time.",
  sell_through_too_low = "Too little of what is listed actually sells.",
  liquidity_confidence_low = "The liquidity data is not reliable enough to act on.",
  market_falling = "The price is falling; buying into it is how you get stuck.",
  book_missing = "No live listings came back for this item.",
  no_comparable_lot = "Nothing listed matches the item level the reference price was measured on.",
  price_rose = "The cheapest listing is no longer far enough under the reference price.",
  cheaper_lots_up = "Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk.",
  market_unread = "Waiting for a fresh look at this piece's market.",
  book_exhausted = "Not enough units on the Auction House to fill that quantity.",
  competing_ask_missing = "Nothing left to sell against after this buy, so there is no exit price.",
  deposit_missing = "The Auction House would not quote a deposit, so the cost is unknown.",
  capital_limit = "Costs more than your per-buy wallet limit allows.",
  buy_cap = "Costs more than the gold one buy may take.",
  demand_limit = "Quantity is capped by how fast this item actually sells.",
  held_enough = "You already have as many of these as should sell soon. Sell those first.",
  stress_exit_missing = "No safe resale price could be worked out.",
  stress_profit_below_buffer = "The profit does not clear your minimum once the 5% cut and deposit are paid.",
  profit_below_minimum = "What this buy would make is under your minimum profit.",
  wall_absorbed = "Cheaper listings remain, but at this item's pace they sell through within hours.",
  invalid_input = "The data for this item is malformed, so GoldCap refuses to guess.",
  requote_broke_safety = "The price moved and the trade is no longer safe.",
  shadow_validation = "Purchases are turned off in this build.",
}

function GC.SniperDecision.ReasonText(reason)
  if type(reason) ~= "string" then return "" end
  -- Looked up HERE, not where the table is built. GC.L resolves through the locale
  -- ApplyLocale activates, and that runs at ADDON_LOADED -- long after this file. A
  -- table of GC.L[...] at file scope would capture the English fallback once and stay
  -- English in every language, forever, with nothing failing to say so.
  return GC.L[REASON_TEXT[reason] or reason]
end

-- The refusals of a WoW: Forever deal in a few words, for the line under its name on DEALS, which has no
-- room for the sentence. `gone`: the listing the row was found by is no longer there.
-- @localised-keys: looked up where the table is read, as REASON_TEXT is.
local REASON_SHORT = {
  price_rose = "price went up",
  no_comparable_lot = "bought or repriced",
  gone = "bought or repriced",
  profit_below_minimum = "under your minimum profit",
  held_enough = "you have enough of it",
  cheaper_lots_up = "cheaper copies are up",
  market_unread = "reading its market",
  buy_cap = "over your gold for one buy",
}

--- nil for a reason with no short form.
function GC.SniperDecision.ReasonShort(reason)
  local text = REASON_SHORT[reason]
  return text and GC.L[text] or nil
end

local REASON_ORDER = {
  live_verification_required = 10, realm_item_unverified = 11, bundled_data_unverified = 12,
  source_stale = 13, market_value_estimated = 14, price_history_sparse = 15,
  realm_no_reference = 16,
  listings_too_low = 20, velocity_missing = 21, velocity_too_low = 22,
  sell_through_too_low = 23, liquidity_confidence_low = 24, market_falling = 25,
  book_missing = 30, book_exhausted = 31, competing_ask_missing = 32, deposit_missing = 33,
  no_comparable_lot = 34, price_rose = 35, cheaper_lots_up = 36, market_unread = 37,
  capital_limit = 40, buy_cap = 40, demand_limit = 41, held_enough = 41, wall_absorbed = 42,
  stress_exit_missing = 50, stress_profit_below_buffer = 51, profit_below_minimum = 52,
  invalid_input = 60, requote_broke_safety = 70,
}

for reason in pairs(REASON_ORDER) do GC.SniperDecision.REASONS[reason] = true end
GC.SniperDecision.REASONS.shadow_validation = true

local function orderReasons(reasons)
  table.sort(reasons, function(a, b)
    return REASON_ORDER[a] < REASON_ORDER[b]
  end)
end

-- The demand-cap arithmetic Evaluate uses to decide how much of an item is safe to buy,
-- pulled out to a single pure function so nothing else in the codebase can recompute (and
-- drift from) it -- see this file's own header comment on why PreScreen already lives next to
-- Evaluate for exactly this reason. FullScan.RowsFromBrowse calls this too, at discovery time,
-- so the deals list can never advertise a quantity larger than a live Check could approve.
--
-- The cap is a share of a day's sales, and nothing more: the stock listed and the stress
-- discount no longer shrink it (0.48.0). Both did, on top of the share, and left a buy at about a
-- third of the units a dip had under its buy line. The order book, the exit and the wall release
-- in Evaluate already decide how many of those units pay; the cap only bounds them by the pace
-- of the market. Measured on the real order book (wow-auction's commodity_listings, retail, five
-- days to 2026-12-05, EU and US apart, every other gate as here), on the walls the addon lets
-- through: the total made rose by 31% (EU) and 46% (US), the median buy a board at 10g showed
-- from 32g to 47g (EU) and 41g to 62g (US), the share of buys that lost stayed at 9-10% and
-- 5-6%, and buys clearing 10g rose by a fifth. A lone cheap lot gained 15-29%. A larger share
-- than 5% added little there (none in EU, 9% in US): see MAX_DAILY_DEMAND_SHARE.
--
-- `visible` is the live order book's summed quantity (Evaluate's own preflightLevels total);
-- discovery, with no live book, passes 0. Only a missing book refuses: the cap no longer
-- depends on how much is listed.
-- The two config fields are clamped to the SAME bounds normalizeConfig applies, and clamped
-- here rather than trusted, because the two callers arrive with differently-trusted tables:
-- Evaluate has already run its input through normalizeConfig (so this is a no-op for it --
-- both clamps are idempotent), while RowsFromBrowse hands over GC.db.settings.sniper raw.
-- Neither field has a settings control today, so a value outside these bounds can only come
-- from a hand-edited SavedVariables -- but an unclamped maxDailyDemandShare there would make
-- discovery propose a quantity Evaluate then refuses, which is precisely the divergence this
-- shared function exists to make impossible.
--
-- Deliberately NOT normalizeConfig itself: that function fails closed to nil on any bad field,
-- including minimumRoi and minimumProfitCopper, which this calculation never reads. Routing
-- discovery through it would let one unrelated bad value collapse every quantity on the board
-- to 1 -- silently, and looking exactly like a quiet market rather than a broken setting.
--
-- `held` (optional): the units the account already holds of the item (GC.Holdings). The cap is
-- what one buy may take toward a day's share of the sales, and what is held already stands in that
-- share, so it comes off (GC.Holdings.Limit): a cap the holdings fill is 0, refused as demand_limit
-- like any other row with no room. Caps (GC.Caps.DecideCommodity) never come here.
--
-- The units a day it reads are CapPerDay's: the item's typical day of the last week where the
-- site sends one, else the last 24 hours.
function GC.SniperDecision.DemandCap(market, config, visible, held)
  if type(market) ~= "table" or type(config) ~= "table"
      or not isFinite(config.maxDailyDemandShare) or not isFinite(config.maxQuantity) then
    return 0
  end
  local perDay = GC.SniperDecision.CapPerDay(market)
  if not (isFinite(perDay) and perDay >= GC.SniperDecision.MIN_SOLD_PER_DAY and visible) then return 0 end
  local demandShare = clamp(config.maxDailyDemandShare, 0, GC.SniperDecision.MAX_DAILY_DEMAND_SHARE)
  local maxQuantity = clamp(config.maxQuantity, 1, GC.SniperDecision.MAX_QUANTITY_CEILING)
  local demandCap = math.max(1, math.floor(perDay * demandShare))
  local cap = math.min(demandCap, maxQuantity)
  if held ~= nil and GC.Holdings then return GC.Holdings.Limit(cap, held) end
  return cap
end

-- The units a day DemandCap sizes a buy from, and what the Check prints as sold a day beside it:
-- the median of the item's last 7 complete days (GCM1/GCS1's D, `typicalPerDay`) where the site
-- sends one, else the last 24 hours (`soldPerDay`). The last 24 hours alone jump tenfold on one
-- busy day and fall away on a quiet one; a week's typical day misses less both ways. nil when
-- neither is known.
function GC.SniperDecision.CapPerDay(market)
  if type(market) ~= "table" then return nil end
  local typical = market.typicalPerDay
  if isFinite(typical) and typical >= 0 then return typical end
  return market.soldPerDay
end

-- Which quantities Evaluate tries. It used to be every one from 1 to the cap, which was sound
-- while the cap could not pass 200 and is not at 5000: each attempt walks the book twice and
-- asks the client for a deposit, and Evaluate runs on every live check and every watch poll.
--
-- Up to EXHAUSTIVE_QUANTITY nothing changes -- every quantity, in order, exactly as before, so
-- a save that never raises its ceiling gets the answers it always got. Past it, only the
-- quantities at which the projected profit can turn. Between two of these the book is one price
-- level and the exit one figure, so the profit is a straight line and its best point is an end:
--   * the last unit of a level, and the first of the next (the competing ask jumps there);
--   * the quantity from which the velocity release lets the exit climb a rung, per rung;
--   * the last unit the wallet share pays for, and the cap itself.
-- One thing is NOT at an end: a floor crossed inside a level -- a dearer level that still adds
-- profit while dragging the purchase under the ROI floor, or the first quantity big enough to
-- clear the minimum profit. Each floor is crossed at most once between two marks, so where the
-- ends of a stretch disagree about one, that crossing is found by halving.
--
-- `attempt` applies every gate to every quantity it is handed, so this list can only cost a
-- better answer, never approve a worse one (spec/sniper_decision_spec.lua checks it against
-- trying everything).
local EXHAUSTIVE_QUANTITY = 200
local PROFIT_FLOORS = { "clearsMinimum", "clearsRoi" }

local function searchQuantities(attempt, cap, levels, budget, turnoverUnits, wall)
  for quantity = 1, math.min(cap, EXHAUSTIVE_QUANTITY) do
    if attempt(quantity) == "invalid" then return "invalid" end
  end
  if cap <= EXHAUSTIVE_QUANTITY then return nil end

  -- Both sides of every turn, so that no stretch between two marks has one inside it.
  local marked = {}
  local function mark(quantity)
    for near = quantity - 1, quantity + 1 do
      if near > EXHAUSTIVE_QUANTITY and near <= cap then marked[near] = true end
    end
  end
  mark(cap)
  if turnoverUnits and wall then mark(math.ceil(wall - turnoverUnits)) end
  local units, cost, overBudget = 0, 0, false
  for i = 1, #levels do
    local level = levels[i]
    if level.quantity > 0 then
      local levelCost = level.quantity * level.unitPrice
      if not overBudget and cost + levelCost > budget then
        overBudget = true
        mark(units + math.floor((budget - cost) / level.unitPrice))
      end
      units, cost = units + level.quantity, cost + levelCost
      mark(units)
      if turnoverUnits then mark(math.ceil(units - turnoverUnits)) end
      if units > cap then break end
    end
  end
  local marks = {}
  for quantity in pairs(marked) do marks[#marks + 1] = quantity end
  table.sort(marks)

  local low = EXHAUSTIVE_QUANTITY
  for _, high in ipairs(marks) do
    local ends = { attempt(low), attempt(high) }
    if ends[2] == "invalid" then return "invalid" end
    for _, floor in ipairs(PROFIT_FLOORS) do
      local from, to = low, high
      local atFrom = ends[1][floor]
      if atFrom ~= nil and ends[2][floor] ~= nil and atFrom ~= ends[2][floor] then
        while to - from > 1 do
          local middle = math.floor((from + to) / 2)
          local verdict = attempt(middle)
          if verdict == "invalid" then return "invalid" end
          if verdict[floor] == atFrom then from = middle else to = middle end
        end
      end
    end
    low = high
  end
  return nil
end

-- `probing` is set only on the asks the needsGold search below makes of itself: each is a plain
-- decision at one wallet, and must not start a search of its own.
local function evaluate(input, probing)
  local out = resultTemplate()
  -- This is the sole release gate. Keep the economic calculation intact for shadow
  -- validation, then shape only a mathematically SAFE public result into non-buyable WATCH.
  local function finalizePublicResult()
    out.computedStatus = out.status
    if out.computedStatus == "SAFE" and not GC.SniperDecision.SAFE_PURCHASES_ENABLED then
      out.status = "WATCH"
      out.buyable = false
      table.insert(out.reasons, 1, "shadow_validation")
    end
    return out
  end
  local severity = 0 -- WATCH 1, AVOID 2
  local knownReasons = {}
  local fixed = type(input) == "table" and type(input.live) == "table"
    and input.live.fixedQuantity or nil
  local fixedRequested = fixed ~= nil
  local function add(reason, level)
    if not knownReasons[reason] then
      knownReasons[reason] = true
      out.reasons[#out.reasons + 1] = reason
    end
    -- Level 0 reasons are notes, not refusals -- `demand_limit` is added at level 0 purely to
    -- say "the quantity chosen is below your maximum", which is normal. Reason ordering puts it
    -- ahead of the gate that actually refused, so a caller showing reasons[1] as THE reason
    -- shows a note while the real one hides further down. Record which are merely informational
    -- so a headline can skip them; the ordered list itself stays complete and unchanged.
    if level == 0 then
      out.informational = out.informational or {}
      out.informational[reason] = true
    elseif out.informational then
      out.informational[reason] = nil -- a later hard hit on the same reason outranks the note
    end
    if level > severity then severity = level end
  end
  local function finalizeFixedFailure()
    if fixedRequested and isInteger(fixed) and fixed > 0 then out.quantity = fixed end
    if fixedRequested then add("requote_broke_safety", 2) end
    out.status = "AVOID"
    out.buyable = false
    orderReasons(out.reasons)
    return finalizePublicResult()
  end
  local function invalid()
    add("invalid_input", 2)
    return finalizeFixedFailure()
  end

  if type(input) ~= "table" or type(input.market) ~= "table" or type(input.live) ~= "table"
      or not isInteger(input.now) or not isInteger(input.walletCopper)
      or type(input.depositForQuantity) ~= "function" then
    return invalid()
  end
  local market, live = input.market, input.live
  if (market.kind ~= "region_commodity" and market.kind ~= "realm_item")
      or (market.source ~= "import" and market.source ~= "bundled" and market.source ~= "region")
      or not isInteger(market.marketValue) or market.marketValue <= 0
      or not isInteger(live.itemID) or live.itemID <= 0 then
    return invalid()
  end
  local config = normalizeConfig(input.config)
  if not config then return invalid() end

  if (market.sourceAt ~= nil and not isInteger(market.sourceAt))
      or (market.estimated ~= nil and type(market.estimated) ~= "boolean")
      or (market.stressUnit ~= nil and not isInteger(market.stressUnit))
      or (market.soldPerDay ~= nil and not isFinite(market.soldPerDay))
      or (market.sellThroughBps ~= nil and not isInteger(market.sellThroughBps))
      or (market.liquidityConfidence ~= nil and not isInteger(market.liquidityConfidence))
      or (market.currentQty ~= nil and not isInteger(market.currentQty))
      or (market.listings ~= nil and not isInteger(market.listings))
      or (market.observations ~= nil and not isInteger(market.observations))
      or (market.madBps ~= nil and not isInteger(market.madBps))
      or (market.trend24hPct ~= nil and not isSignedInteger(market.trend24hPct)) then
    return invalid()
  end

  if fixed ~= nil and (not isInteger(fixed) or fixed <= 0) then return invalid() end
  if input.budget ~= nil and not isInteger(input.budget) then return invalid() end
  if live.quotedTotal ~= nil and (not isInteger(live.quotedTotal) or live.quotedTotal <= 0) then
    return invalid()
  end
  if live.quotedTotal ~= nil and not fixed then return invalid() end

  -- Confidence reasons are first and remain visible beside later live-book failures.
  local hasLive = live.levels ~= nil
  if not hasLive then add("live_verification_required", 1) end
  if market.kind == "realm_item" then add("realm_item_unverified", 1) end
  if market.source == "bundled" then add("bundled_data_unverified", 1) end
  if market.sourceAt == nil then
    add("source_stale", 1)
  elseif market.sourceAt > input.now
      or input.now - market.sourceAt > SOURCE_MAX_AGE then
    add("source_stale", 1)
  end
  if market.estimated then add("market_value_estimated", 1) end
  if market.observations == nil or market.observations < 12 then
    add("price_history_sparse", 1)
  end

  -- A scan has no actual purchase request: absent proof stays WATCH, never a synthetic book error.
  if not hasLive then
    if fixedRequested then return finalizeFixedFailure() end
    out.status = severity == 2 and "AVOID" or "WATCH"
    out.buyable = false
    orderReasons(out.reasons)
    return finalizePublicResult()
  end

  -- Live market-risk gates. Missing metrics are adverse only after an actual live query exists.
  if market.listings == nil or market.listings < 3 then
    add("listings_too_low", 2)
  end
  if market.soldPerDay == nil then
    add("velocity_missing", 2)
  elseif market.soldPerDay < GC.SniperDecision.MIN_SOLD_PER_DAY then
    add("velocity_too_low", 2)
  end
  if market.sellThroughBps == nil or market.sellThroughBps < GC.SniperDecision.MIN_SELL_THROUGH_BPS then
    add("sell_through_too_low", 2)
  end
  if market.liquidityConfidence == nil or market.liquidityConfidence < 70 then
    add("liquidity_confidence_low", 2)
  end
  if market.trend24hPct ~= nil and market.trend24hPct <= -config.dumpTrendPct then
    add("market_falling", 2)
  end

  local maxWant = math.max(config.maxQuantity, fixed or 0)
  local visible, levelError = preflightLevels(live.levels, maxWant)
  if levelError then return invalid() end
  if #live.levels == 0 or visible <= 0 then
    add("book_missing", 2)
  end

  local stressUnit = market.stressUnit
  if stressUnit == nil or stressUnit <= 0 then
    add("stress_exit_missing", 2)
  end
  -- `input.held`: what the account already holds of the item (GC.Holdings), nil for none known.
  local computedCap = GC.SniperDecision.DemandCap(market, config, visible, input.held)
  if computedCap <= 0 then
    add("demand_limit", 2)
  elseif not fixed and computedCap < config.maxQuantity then
    add("demand_limit", 0) -- informational: a passing lower quantity remains SAFE
  end
  if fixed and fixed > computedCap then add("demand_limit", 2) end

  local coarseCap = fixed or computedCap

  -- The player's "Min discount %" (GC.SniperDecision.PlayerFilters): a unit is bought only at
  -- that share or more under the market value, the very figure the board's discount is measured
  -- on (GC.DealMath.Measure). The book is bought cheapest first (GC.Book.Fill), so the buy may
  -- take at most the units listed at or under that price; with none there, or a fixed quantity
  -- past them, it is the refusal a price no longer far enough under the reference gets.
  if config.minimumDiscount and hasLive and GC.Book and GC.Book.UnitsAtOrBelow then
    local under = GC.Book.UnitsAtOrBelow(live.levels,
      math.floor(market.marketValue * (1 - config.minimumDiscount) + 1e-9))
    if under < coarseCap then
      if fixed or under == 0 then add("price_rose", 2) end
      if not fixed then coarseCap = under end
    end
  end

  -- `input.budget`: what this one buy may spend, in place of the per-buy limits. Only the buy
  -- window's "Buy anyway" sets it, to the gold the character holds, for a buy the player chose to
  -- make past their "Max wallet per buy %" or "Max gold per buy" (GC.BuyOverLimit); every other
  -- gate still holds. `capBinds`: the gold cap is the limit that holds the budget (limitsFor).
  local ownLimits = input.budget == nil and limitsFor(config, input.walletCopper) or nil
  local budget = input.budget or ownLimits.budget
  local capBinds = ownLimits ~= nil and ownLimits.capped == true
  -- Velocity release, computed once (the book is fixed across the quantity loop): the units
  -- listed at or below the stress exit. If what remains of them after the buy is no more than
  -- `wallAbsorbHours` of this item's measured daily sales, the leftover wall is not
  -- competition -- it is the next couple of hours' turnover, and the exit may re-anchor past
  -- it (see the partialLevel block inside the loop for the exact rule). Without this, ANY
  -- discounted wall deeper than the buyable quantity was an automatic AVOID (exit = own entry
  -- price minus one copper, a guaranteed loss after the cut), which refused exactly the deep
  -- liquid dips the discovery list exists to surface. The Sanguithorn shape stays refused:
  -- depth WITHOUT velocity gets no release, same as PostFloor's velocity path on the sell side.
  -- The ceiling the release may climb to: stressUnit, deflated to the pre-spike estimate when
  -- the 24h trend says the import was taken mid-spike (see SPIKE_TREND_PCT above). The BASE
  -- exit clamp (min(stress, competing - 1)) keeps the raw stressUnit -- it is already bounded
  -- by a real live ask; only the release, which prices PAST the visible clamp, must not chase
  -- a spike-inflated number.
  local releaseCeiling
  if stressUnit and stressUnit > 0 then
    releaseCeiling = stressUnit
    local trend = market.trend24hPct
    if isFinite(trend) and trend > config.spikeTrendPct then
      releaseCeiling = math.floor(stressUnit / (1 + trend / 100))
    end
    if releaseCeiling <= 0 then releaseCeiling = nil end
  end
  local wallBelowCeiling
  if releaseCeiling and GC.Book and GC.Book.UnitsAtOrBelow then
    wallBelowCeiling = GC.Book.UnitsAtOrBelow(live.levels, releaseCeiling)
  end
  -- What `wallAbsorbHours` of this item's sales comes to, or nil when the release cannot apply
  -- at all. Worked out once: each attempt measures its leftover wall against it, and the search
  -- needs it to know at which quantities that comparison turns.
  local turnoverUnits
  if releaseCeiling and wallBelowCeiling and config.wallAbsorbHours > 0
      and isFinite(market.soldPerDay) and market.soldPerDay >= GC.SniperDecision.MIN_SOLD_PER_DAY then
    turnoverUnits = market.soldPerDay * config.wallAbsorbHours / 24
  end
  local selected
  -- The best attempt that cleared every gate EXCEPT the profit floor. Published on a profit
  -- refusal so the panel can show the trade that was almost good enough -- "+38g, you require
  -- 150g" -- instead of "Can't price this" over a row of dashes (owner's client, 2026-09-11:
  -- Venomous Combatant's Heraldry, refused on ROI with every figure blank). Never selected,
  -- never buyable: it exists to explain the refusal, not to soften it.
  local bestShort
  local sawCapital, sawAffordable, sawProfit, sawExhausted, sawCompeting = false, false, false, false, false
  -- One quantity, judged in full: every gate below runs for every quantity the search proposes,
  -- so HOW the search picks its quantities (searchQuantities, further down) can cost a better
  -- answer but never approve a worse one. Remembers what it found in `tried` -- "invalid", or
  -- which of the two profit floors the attempt cleared (nil for both when it never got as far
  -- as a profit) -- which is what the search steers by.
  local tried = {}
  local function attempt(quantity)
    if tried[quantity] then return tried[quantity] end
    local verdict = {}
    tried[quantity] = verdict
    local fill = GC.Book and GC.Book.Fill and GC.Book.Fill(live.levels, quantity)
    if not fill then
      sawExhausted = true
    elseif fill.exhausted or fill.filled ~= quantity then
      sawExhausted = true
    elseif not isInteger(fill.total) or not isInteger(fill.unit) then
      tried[quantity] = "invalid"
    else
      local entryTotal = live.quotedTotal or fill.total
      if entryTotal <= budget then sawAffordable = true end
      if not fill.competing or not isInteger(fill.competing) or fill.competing <= 0 then
        sawCompeting = true
      elseif entryTotal > budget then
        sawCapital = true
      else
        local exitUnit = math.min(stressUnit or 0, fill.competing - 1)
        -- The release applies ONLY to a partially-bought wall (fill.partialLevel): a fill
        -- that consumed its levels whole is already anchored to a real untouched seller, and
        -- overriding THAT ask would price above the live book on a hope. When the wall is
        -- partial, the exit may climb the LADDER: each stocked level above the wall offers
        -- the candidate exit "that level's price minus one copper", viable when the units
        -- queued strictly below it (minus what this buy just removed) fit inside
        -- wallAbsorbHours of the item's measured daily sales -- they are the queue that must
        -- sell before that exit gets a turn, and at this velocity they clear within the
        -- window. The chosen exit is the HIGHEST viable candidate, bounded by stressUnit
        -- (whose own candidate needs the whole sub-stress book to fit). A single next-ask
        -- anchor was not enough: on dense ladders (a 222k/day commodity with asks every few
        -- silver) the next ask sits one step above the wall and the release changed nothing,
        -- while the two-hour turnover honestly clears several rungs. Never above the visible
        -- book, never above stress; the walk stops at the first level whose queue exceeds
        -- the budget, since the queue only grows with height.
        local released = false
        if fill.partialLevel and turnoverUnits and exitUnit < releaseCeiling then
          local budgetUnits = turnoverUnits
          local best = exitUnit
          -- The plain ceiling candidate needs PROOF the whole sub-ceiling book was visible: a
          -- stocked ask above the ceiling. Levels arrive ascending and are capped, so a book
          -- that merely ends below the ceiling says nothing about the units between its last
          -- rung and the exit -- releasing past the end of a truncated book prices against a
          -- queue nobody measured. Rung candidates below need no such proof (their queues are
          -- fully visible prefixes).
          local sawAboveCeiling = false
          for i = 1, #live.levels do
            local level = live.levels[i]
            if (level.quantity or 0) > 0 and level.unitPrice > releaseCeiling then
              sawAboveCeiling = true
              break
            end
          end
          local remaining = wallBelowCeiling - quantity
          if remaining < 0 then remaining = 0 end
          if sawAboveCeiling and remaining <= budgetUnits then
            best = releaseCeiling
          else
            local queued = 0
            for i = 1, #live.levels do
              local level = live.levels[i]
              local levelQty = level.quantity or 0
              if levelQty > 0 then
                if level.unitPrice > releaseCeiling then break end
                if level.unitPrice > fill.competing then
                  local ahead = queued - quantity
                  if ahead < 0 then ahead = 0 end
                  if ahead > budgetUnits then break end -- the queue only grows from here
                  local candidate = level.unitPrice - 1
                  if candidate > best then best = candidate end
                end
                queued = queued + levelQty
              end
            end
          end
          if best > exitUnit then
            exitUnit = best
            released = true
          end
        end
        if exitUnit <= 0 then
          add("stress_exit_missing", 2)
        else
          local gross = safeMultiply(exitUnit, quantity)
          local cutBase = gross and safeMultiply(gross, 5)
          local ahCut = cutBase and safeCeilDiv(cutBase, 100)
          local deposit = input.depositForQuantity(quantity)
          local afterCut = gross and ahCut and safeSubtract(gross, ahCut)
          local afterEntry = afterCut and safeSubtract(afterCut, entryTotal)
          local stressProfit = afterEntry and isInteger(deposit) and safeSubtract(afterEntry, deposit)
          local requiredProfit = requiredProfitFor(
            entryTotal, config.minimumProfitCopper, config.minimumRoi)
          if deposit == nil then
            add("deposit_missing", 2)
          elseif not isInteger(deposit) or not gross or not ahCut or not requiredProfit
              or not stressProfit then
            tried[quantity] = "invalid"
          else
            -- The two floors requiredProfit is the larger of, kept apart: inside one price
            -- level each of them is crossed at most once, which the greater of the two is not.
            verdict.clearsMinimum = stressProfit >= config.minimumProfitCopper
            verdict.clearsRoi = stressProfit >= requiredProfitFor(entryTotal, 0, config.minimumRoi)
            -- Ties go to the smaller purchase, as trying them in ascending order always did --
            -- said outright now that the search no longer visits them in order.
            if stressProfit < requiredProfit then
              sawProfit = true
              if not bestShort or stressProfit > bestShort.stressProfit
                  or (stressProfit == bestShort.stressProfit and quantity < bestShort.quantity) then
                bestShort = {
                  quantity = quantity, entryTotal = entryTotal, entryUnitDisplay = math.floor(entryTotal / quantity),
                  competingUnit = fill.competing, exitUnit = exitUnit, ahCut = ahCut,
                  deposit = deposit, stressProfit = stressProfit, requiredProfit = requiredProfit,
                }
              end
            else
              if not selected or stressProfit > selected.stressProfit
                  or (stressProfit == selected.stressProfit and quantity < selected.quantity) then
                selected = {
                  quantity = quantity, entryTotal = entryTotal, entryUnitDisplay = math.floor(entryTotal / quantity),
                  competingUnit = fill.competing, exitUnit = exitUnit, ahCut = ahCut,
                  deposit = deposit, stressProfit = stressProfit, requiredProfit = requiredProfit,
                  releasedByVelocity = released,
                }
              end
            end
          end
        end
      end
    end
    return tried[quantity]
  end

  if fixed then
    if attempt(fixed) == "invalid" then return invalid() end
  elseif searchQuantities(attempt, coarseCap, live.levels, budget, turnoverUnits, wallBelowCeiling)
      == "invalid" then
    return invalid()
  end

  if not selected then
    if sawExhausted and not knownReasons.book_missing then add("book_exhausted", 2) end
    if sawCompeting then add("competing_ask_missing", 2) end
    -- Held back by "Max gold per buy" rather than the wallet share, it says so: no gold the
    -- character could earn would change it, so there is no needs-gold figure to look for below.
    if sawCapital and not sawAffordable then add(capBinds and "buy_cap" or "capital_limit", 2) end
    if sawProfit then
      add("stress_profit_below_buffer", 2)
      if bestShort then
        for k, v in pairs(bestShort) do out[k] = v end
      end
    end
  end

  if selected then
    -- The note, not the flag: the dialog's Reason row can say WHY the exit prices at
    -- stressUnit despite cheaper listings, but the public result keeps its v1 field set.
    if selected.releasedByVelocity then add("wall_absorbed", 0) end
    selected.releasedByVelocity = nil
    for k, v in pairs(selected) do out[k] = v end
  end
  if selected and severity == 0 then
    out.status = "SAFE"
    out.buyable = true
    orderReasons(out.reasons)
    return finalizePublicResult()
  end

  if fixedRequested then return finalizeFixedFailure() end
  out.status = severity == 1 and "WATCH" or "AVOID"
  out.buyable = false
  orderReasons(out.reasons)
  -- A buy the wallet limit ALONE refuses is a deal that needs gold, not a bad one. Owner report
  -- 2026-09-24: a character with no gold watched the board for an hour, every Check came back
  -- capital_limit, every row went to Hidden, and the market read as having no deals at all.
  -- So when capital_limit is the one reason that refused, the same question is asked again with
  -- the wallet out of the way, and if THAT answer is a buy, `needsGold` is the least gold the
  -- character must HOLD for this same wallet limit to let ANY buy through, and that buy's plan
  -- rides along on the refusal: its figures fill the ones this attempt never got to (entryTotal
  -- is what the buy costs). `walletShare` is that limit's share, for the panel to name.
  --
  -- The least gold for any buy, not for the one unlimited gold would make: that one is the most
  -- profitable and so usually the largest, and asking for it (review 2026-09-27) named 400,000g
  -- where 2,000g already bought a unit -- and a row whose needsGold the wallet does not cover is
  -- left out of the background check with its Buy held, so it stayed stuck at the bigger figure.
  -- The wallet reaches this decision through the budget alone (limitsFor), and a bigger budget
  -- never refuses a quantity a smaller one allowed, so whether a wallet buys anything only turns
  -- from no to yes as it grows: bisected between this wallet (no) and the unlimited plan's own
  -- least wallet (yes), in copper, through the same Evaluate and limitsFor -- never a second
  -- copy of either rule.
  -- Nothing about the refusal changes -- status, reasons and buyable are this wallet's, and no
  -- purchase path reads `needsGold`. Any other reason, or a plan that would still be refused
  -- with the gold, names nothing and stays an ordinary refusal.
  if not probing and input.budget == nil and knownReasons.capital_limit and input.walletCopper < MAX_EXACT then
    local blocking = 0
    for i = 1, #out.reasons do
      if not (out.informational and out.informational[out.reasons[i]]) then blocking = blocking + 1 end
    end
    if blocking == 1 then
      local funded = {}
      for k, v in pairs(input) do funded[k] = v end
      funded.walletCopper = MAX_EXACT
      local plan = evaluate(funded, true)
      if plan.buyable then
        -- The quotient is the answer to within float rounding; limitsFor settles the copper.
        local wallet = math.ceil(plan.entryTotal / config.maxCapitalShare)
        while wallet > 0 and limitsFor(config, wallet - 1).budget >= plan.entryTotal do
          wallet = wallet - 1
        end
        while limitsFor(config, wallet).budget < plan.entryTotal do wallet = wallet + 1 end
        local short = input.walletCopper
        while wallet - short > 1 do
          local mid = short + math.floor((wallet - short) / 2)
          funded.walletCopper = mid
          local at = evaluate(funded, true)
          if at.buyable then wallet, plan = mid, at else short = mid end
        end
        for _, field in ipairs(PLAN_FIELDS) do out[field] = plan[field] end
        out.needsGold = wallet
        out.walletShare = config.maxCapitalShare
      else
        -- No wallet buys it, because "Max gold per buy" holds the budget however much gold there
        -- is: the refusal names that limit, not the wallet share.
        for _, reason in ipairs(plan.reasons or {}) do
          if reason == "buy_cap" then
            for i = 1, #out.reasons do
              if out.reasons[i] == "capital_limit" then out.reasons[i] = "buy_cap" end
            end
            break
          end
        end
      end
    end
  end
  return finalizePublicResult()
end

function GC.SniperDecision.Evaluate(input)
  return evaluate(input, false)
end

-- Sniper phase 2 (docs/superpowers/specs/2026-09-10-sniper-phase2-realm-items-design.md):
-- the verdict for a REALM item -- gear, a pet, a recipe, a mount -- which Evaluate above
-- cannot answer at all. Evaluate's whole engine is built on facts a realm item does not have:
-- a commodity order book to walk, a measured sell-through, a stress exit price from a 24-hour
-- tape. What IS known is a reference price for the item across the region, and what one lot
-- is being asked for right now.
--
-- So this answers a smaller question honestly instead of a big one by guessing: is the
-- cheapest COMPARABLE lot far enough under the reference to be worth the player's own
-- judgement? Comparable means the lot's item level is at least the one the reference was
-- measured on -- a 600 drop of a 623 item is a different item wearing the same name, and
-- pricing one against the other is how a "90% discount" turns into a bag full of vendor trash.
-- `refIlvl == 0` (an item with no item level, or a reference measured without one) makes every
-- lot comparable.
--
-- The result is NEVER SAFE and never `buyable`: nothing here knows how fast the item sells,
-- and the design says so rather than inventing a velocity. A WATCH result carries a candidate
-- -- one specific auction and its buyout -- and the dialog offers it as "BUY - unverified".
--
-- `lot.buyout` is the whole lot's price, and `reference` is one unit's: an item auction is an
-- atomic lot, and the overwhelming majority hold one item. A stack of several therefore reads
-- as more expensive than it is, which under-claims the discount rather than over-claiming it
-- -- the only direction a price comparison is allowed to be wrong in.
function GC.SniperDecision.EvaluateRealm(lots, reference, refIlvl, config)
  local out = {
    version = GC.SniperDecision.VERSION,
    status = "AVOID",
    buyable = false,
    reasons = {},
  }
  -- No region reference at all is not a fault and not a refusal: nothing is wrong with the
  -- item, there is simply no honest price to judge it against yet (the import predates the T
  -- section, or the region has not published one for this item). WATCH, no candidate, and a
  -- sentence that says what would change it. A reference that is PRESENT but unusable is a
  -- different thing entirely and still reads as malformed input.
  if reference == nil and type(lots) == "table" and type(config) == "table" then
    out.status = "WATCH"
    out.reasons = { "realm_no_reference" }
    return out
  end
  if type(lots) ~= "table" or type(config) ~= "table"
      or not isFinite(reference) or reference <= 0 then
    out.reasons = { "invalid_input" }
    return out
  end
  out.reference = reference
  refIlvl = (isFinite(refIlvl) and refIlvl > 0) and refIlvl or 0
  -- The same trigger the poll uses to decide the item was worth a live look at all, recomputed
  -- from the live lots so a price that rose between the two is caught here rather than shown.
  local trigger = GC.Trigger and GC.Trigger.ForRealm(reference, config) or nil

  -- Per UNIT, not per lot. A lot is one atomic purchase, but a stack of five is five items and
  -- the reference is the price of ONE -- comparing a stack's total against it refuses bargains
  -- (a stack of 5 at half price reads as 2.5x the reference) and understates the profit of the
  -- ones it does accept by the size of the stack.
  local best, bestUnit, bestQuantity
  for i = 1, #lots do
    local lot = lots[i]
    if type(lot) == "table" and isInteger(lot.auctionID) and lot.auctionID > 0
        and isFinite(lot.buyout) and lot.buyout > 0 then
      local level = isFinite(lot.itemLevel) and lot.itemLevel or 0
      if refIlvl == 0 or level >= refIlvl then
        local lotQuantity = (isInteger(lot.quantity) and lot.quantity > 0) and lot.quantity or 1
        local unit = math.floor(lot.buyout / lotQuantity)
        if not best or unit < bestUnit then
          best, bestUnit, bestQuantity = lot, unit, lotQuantity
        end
      end
    end
  end

  if not best then
    out.reasons = { "no_comparable_lot" }
    return out
  end
  if not trigger or bestUnit >= trigger then
    out.reasons = { "price_rose" }
    return out
  end

  local quantity = bestQuantity
  out.status = "WATCH"
  out.reasons = { "realm_item_unverified" }
  -- The same three fields the commodity result carries, so the check panel and the dialog can
  -- show what this costs without a second shape to understand. `entryTotal` is the lot price,
  -- which for an item auction is also exactly what PlaceBid will pay.
  out.quantity = quantity
  out.entryTotal = best.buyout
  out.entryUnitDisplay = math.floor(best.buyout / quantity)
  out.candidate = {
    auctionID = best.auctionID,
    buyout = best.buyout,
    itemLevel = isFinite(best.itemLevel) and best.itemLevel or 0,
    itemSuffix = best.itemSuffix,
    battlePetSpeciesID = best.battlePetSpeciesID,
    quantity = quantity,
  }
  -- A 0..1 fraction, the same shape Core/DealMath.lua's `discount` carries, so the row and
  -- the dialog format one number the same way wherever either of them shows it. Per unit,
  -- like the comparison it describes.
  out.discountPct = 1 - bestUnit / reference
  -- The 5% auction house cut, and nothing else: an item auction pays no deposit to buy, and
  -- there is no second lot to resell against the way a commodity book gives one. Per unit,
  -- then multiplied back out -- buying the whole stack is the only way to buy any of it.
  out.estProfit = (math.floor(reference * 0.95) - bestUnit) * quantity
  return out
end

-- WoW: Forever (Core/ForeverDeals.lua): the live Check of a row the player's own scan found.
-- Evaluate above cannot answer it -- every gate it has reads a region market (sale speed,
-- sell-through, a stress exit) Forever does not publish. What a Forever row knows is a CEILING:
-- the most one unit may cost and still pay (under the vendor price, or far under the scan's
-- median). So this buys the units at or under it, cheapest first, inside the player's own
-- per-buy limits -- GC.Caps.DecideCommodity is the picker, the one rule a live price cap already
-- buys by -- holds a server quote to what those same units cost on the book, and asks whether
-- the buy still clears the Forever minimum profit.
local CEILING_KINDS = { vendor = true, market = true }

local function refusal(reason, plan)
  local out = { version = GC.SniperDecision.VERSION, status = "AVOID", buyable = false, reasons = { reason } }
  for k, v in pairs(plan or {}) do out[k] = v end
  return out
end

-- Shared shape guard for a book/lot entry: a table whose two named fields are both positive
-- integers. Neither Caps.lua's DecideCommodity (levels: unitPrice/quantity) nor DecideRealm
-- (lots: auctionID/buyout, called through here already filtered) type-checks its input -- both
-- assume the caller's book is trustworthy, which a live commodity/browse result always is but a
-- caller of this file need not be. A malformed entry is dropped rather than failing the whole
-- call: one bad line in an otherwise good book should not refuse the units that are fine.
local function positiveEntry(entry, field1, field2)
  return type(entry) == "table" and isInteger(entry[field1]) and entry[field1] > 0
    and isInteger(entry[field2]) and entry[field2] > 0
end

local function ceilingProfit(kind, exitUnit, quantity, entryTotal, deposit)
  local gross = exitUnit * quantity
  if kind == "vendor" then return gross - entryTotal end
  return gross - safeCeilDiv(gross * 5, 100) - entryTotal - deposit
end

-- The unit a buy of `quantity` resells at. A "vendor" row sells to the NPC, at a price no book can
-- move. A "market" row sells back into this auction house, so the board's AH value (`exitUnit`,
-- from a scan that may be a quarter of an hour old or more) holds only while nobody asks less:
-- the units the plan leaves on the book have to sell first, so the exit is one copper under the
-- cheapest of them, as on retail (GC.DealMath.SellUnit, the Sell tab's rule). Review 2026-11-06,
-- a row on the owner's own save: the scan saw 55 units at 133c, an AH value of 199c, a ceiling
-- of 139c; since then 300 units were listed at 135c. The Check said SAFE for 200 units, 26,890c,
-- +10,920c, against the 155 left at 135c: resold at 134c, that buy loses about 1,430c. The book
-- arrives without the player's own units (driver.commodityBook), so their own listings never
-- hold the exit down; a plan that empties the book leaves nothing to undercut, and the AH value
-- stands. `levels` is ascending (EvaluateCeiling), so Book.Fill's units are the plan's own.
local function ceilingExit(input, levels, quantity)
  if input.kind ~= "market" then return input.exitUnit end
  local left = GC.Book.Fill(levels, quantity)
  return (GC.DealMath.SellUnit(input.exitUnit, left and left.competing))
end

-- One answer at one set of per-buy limits: EvaluateCeiling's own, and each one its needs-gold
-- search below asks of itself.
local decideCeiling

local function passes(answer)
  return answer.status == "SAFE" or answer.computedStatus == "SAFE"
end

-- A market row's resale is held to the asks its buy leaves (ceilingExit), so more units do not
-- always pay more: a buy that takes part of a level resells under that level's own price, and
-- every unit it took there loses. The largest buy the limits allow (DecideCommodity's) is also
-- tried cut at each whole level inside it, and the one that pays most is the answer (review
-- 2026-11-06: a book of 10 at 50c, 100 at 135c, 50 at 190c under a 139c ceiling refused the
-- 200-unit buy at -1,430c while its first 10 units made +773c, and the needs-gold search then
-- asked a 55,000c wallet for 2,000c, over and over).
local function bestCut(input, cap, levels, limits, whole)
  local planned = whole.quantity
  if input.kind ~= "market" or input.fixedQuantity ~= nil or input.quotedTotal ~= nil
      or not isInteger(planned) then
    return whole
  end
  local best, taken = whole, 0
  for i = 1, #levels do
    local level = levels[i]
    if level.unitPrice > cap.c then break end
    taken = taken + level.quantity
    if taken >= planned then break end
    local cut = {}
    for k, v in pairs(input) do cut[k] = v end
    cut.fixedQuantity = taken
    local answer = decideCeiling(cut, cap, levels, limits)
    if passes(answer) and (not passes(best) or answer.stressProfit > best.stressProfit) then
      best = answer
    end
  end
  return best
end

decideCeiling = function(input, cap, levels, limits)
  local plan = GC.Caps.DecideCommodity(cap, levels, limits, input.fixedQuantity)
  if not plan then
    if input.fixedQuantity ~= nil then return refusal("book_exhausted") end
    local any = GC.Caps.DecideCommodity(cap, levels, { maxQuantity = 1, budget = math.huge })
    -- Held back by "Max gold per buy" (limitsFor's `capped`), it names that limit, not the wallet.
    return refusal(any and (limits.capped and "buy_cap" or "capital_limit") or "price_rose")
  end
  if input.quotedTotal ~= nil and (not isInteger(input.quotedTotal) or input.quotedTotal > plan.entryTotal) then
    return refusal("requote_broke_safety")
  end
  local entryTotal = input.quotedTotal or plan.entryTotal
  local deposit = 0
  if input.kind == "market" then
    deposit = type(input.depositForQuantity) == "function" and input.depositForQuantity(plan.quantity) or nil
    if not isInteger(deposit) then return refusal("deposit_missing") end
  end
  -- `exitUnit` is the resale this buy is priced at, which the dialog shows; `refUnit` the board's
  -- own figure, the AH value or vendor price its words name (GC.Sniper._ForeverNote).
  local exitUnit = ceilingExit(input, levels, plan.quantity)
  local figures = {
    quantity = plan.quantity, entryTotal = entryTotal,
    entryUnitDisplay = math.floor(entryTotal / plan.quantity), unit = plan.unit,
    ceiling = input.ceilingUnit, forever = input.kind, exitUnit = exitUnit, refUnit = input.exitUnit,
    deposit = deposit, stressProfit = ceilingProfit(input.kind, exitUnit, plan.quantity, entryTotal, deposit),
    requiredProfit = input.minimumProfit,
  }
  if figures.stressProfit < input.minimumProfit then
    return bestCut(input, cap, levels, limits, refusal("profit_below_minimum", figures))
  end
  local out = { version = GC.SniperDecision.VERSION, status = "SAFE", buyable = true, reasons = {} }
  for k, v in pairs(figures) do out[k] = v end
  -- The same one-word rollback Evaluate's own SAFE answers obey (SAFE_PURCHASES_ENABLED).
  if not GC.SniperDecision.SAFE_PURCHASES_ENABLED then
    out.computedStatus, out.status, out.buyable, out.reasons = "SAFE", "WATCH", false, { "shadow_validation" }
  end
  return bestCut(input, cap, levels, limits, out)
end

local function usableLimits(limits)
  return type(limits) == "table" and isInteger(limits.maxQuantity) and limits.maxQuantity > 0
    and isInteger(limits.budget)
end

-- The book a ceiling decision walks, or nil when `input` is not one EvaluateCeiling can judge.
local function ceilingBook(input)
  if type(input) ~= "table" or not CEILING_KINDS[input.kind]
      or not isInteger(input.ceilingUnit) or input.ceilingUnit <= 0
      or not isInteger(input.exitUnit) or input.exitUnit <= 0
      or type(input.levels) ~= "table" or not isInteger(input.minimumProfit) then
    return nil
  end
  local levels = {}
  for i = 1, #input.levels do
    local level = input.levels[i]
    if positiveEntry(level, "unitPrice", "quantity") then levels[#levels + 1] = level end
  end
  -- Cheapest first, on this copy: Book.Fill walks the book in the order it is given, and the
  -- units it takes for a market resale (ceilingExit) must be the ones DecideCommodity buys, which
  -- sorts its own copy for the same reason (Core/Caps.lua, final review M3).
  table.sort(levels, function(a, b) return a.unitPrice < b.unitPrice end)
  return levels
end

-- The buy window's "Buy anyway" on a WoW: Forever row (Core/BuyOverLimit.lua): exactly
-- `input.fixedQuantity` units, cheapest first, past the row's ceiling ("your limit") and its
-- per-buy limits, out of the gold the character holds (`input.gold`). Priced by the same
-- decideCeiling as every other answer here. A minimum the buy does not make is the player's to
-- weigh, and the window says what it makes; a book that cannot fill it, a missing deposit or a
-- server quote above the book still refuse it.
function GC.SniperDecision.EvaluateCeilingPast(input)
  local levels = ceilingBook(input)
  if not levels or not isInteger(input.fixedQuantity) or input.fixedQuantity <= 0
      or not isInteger(input.gold) then
    return refusal("invalid_input")
  end
  local out = decideCeiling(input, { c = MAX_EXACT, l = 0 }, levels,
    { maxQuantity = input.fixedQuantity, budget = input.gold })
  if out.reasons[1] == "profit_below_minimum" and out.quantity and GC.SniperDecision.SAFE_PURCHASES_ENABLED then
    out.status, out.buyable, out.reasons = "SAFE", true, {}
  end
  return out
end

function GC.SniperDecision.EvaluateCeiling(input)
  local levels = ceilingBook(input)
  if not levels or not usableLimits(input.limits) then return refusal("invalid_input") end
  local cap = { c = input.ceilingUnit, l = 0 }
  local out = decideCeiling(input, cap, levels, input.limits)

  -- A buy the wallet limit ALONE refuses is a deal that needs gold, not a bad one: Evaluate's
  -- `needsGold` (owner report 2026-09-24), which this mode never had, though WoW: Forever is
  -- where characters start with no gold. Owner report 2026-10-16: a low character's Below
  -- vendor bandages, 8c a unit under the vendor, came back AVOID and went to Hidden. No unit
  -- inside the budget is capital_limit; too few inside it to clear the minimum is
  -- profit_below_minimum. Either is the wallet's doing when the same buy with the gold is one,
  -- and then the refusal says capital_limit, carries that buy's figures, and `needsGold` is the
  -- least gold the character must HOLD for any buy here, with `walletShare` the share that
  -- turns one into the other. Bisected through the caller's own `limitsFor` (a wallet to the
  -- limits this row keeps to, GC.ForeverDeals.BuyLimits), never a second copy of the Forever
  -- share, and only ever landing on a wallet the buy passes at. A typed quantity or a server
  -- quote asks about one buy, not about the gold for one.
  local reason = out.reasons[1]
  if out.buyable or type(input.limitsFor) ~= "function"
      or input.fixedQuantity ~= nil or input.quotedTotal ~= nil
      or (reason ~= "capital_limit" and reason ~= "profit_below_minimum") then
    return out
  end
  local function at(wallet)
    local limits = input.limitsFor(wallet)
    return usableLimits(limits) and decideCeiling(input, cap, levels, limits) or nil, limits
  end
  local plan, funded = at(MAX_EXACT)
  if not (plan and plan.buyable) then
    -- No wallet buys it while "Max gold per buy" holds the budget: the refusal names that limit.
    if reason == "capital_limit" and plan and plan.reasons and plan.reasons[1] == "buy_cap" then
      out.reasons[1] = "buy_cap"
    end
    return out
  end
  local wallet, short = MAX_EXACT, 0
  while wallet - short > 1 do
    local mid = short + math.floor((wallet - short) / 2)
    local answer = at(mid)
    if answer and answer.buyable then wallet, plan = mid, answer else short = mid end
  end
  -- Never the gold the character already holds: "you have enough gold for this now. Check again"
  -- over a buy no wallet makes pay (review 2026-11-06). That refusal is the buy's own.
  local held = input.limitsFor(wallet)
  if usableLimits(held) and held.budget <= input.limits.budget then return out end
  out = refusal("capital_limit")
  for k, v in pairs(plan) do
    if out[k] == nil then out[k] = v end
  end
  out.needsGold = wallet
  out.walletShare = funded.share
  return out
end

-- What a refusal for too little profit says of the lot it was about: the row, its card and the buy window
-- show that, and not the board's figure from before the Check, over the minimum it was refused for.
local function lotFigures(picked, exitUnit, refUnit, profit, required)
  return { quantity = picked.quantity, entryTotal = picked.entryTotal, entryUnitDisplay = picked.entryUnitDisplay,
    unit = picked.unit, exitUnit = exitUnit, refUnit = refUnit, stressProfit = profit, requiredProfit = required }
end

-- The same question for one auction (gear, most often): the cheapest lot at or under the
-- ceiling, by unit, from the live per-auction walk. An item auction has no quote step, so the
-- lot IS the purchase -- its auctionID and exact buyout -- and the shape is the one
-- onDialogPrimaryClick buys a lot on: WATCH plus a candidate. Kind "vendor": the vendor's price
-- for the lot is exact. Kind "market" (ClickUp 1an60dzy9nt): an item far under what it, or its
-- version, sold for on the house -- marketLot below. Kind "gearflip": a piece goldcap.gg's gear
-- flips buy (Core/ForeverGearFlips.lua), gearFlipLot below.
function GC.SniperDecision.EvaluateCeilingLot(input)
  if type(input) == "table" and input.kind == "market" then return GC.SniperDecision._MarketLot(input) end
  if type(input) == "table" and input.kind == "gearflip" then return GC.SniperDecision._GearFlipLot(input) end
  if type(input) ~= "table" or input.kind ~= "vendor"
      or not isInteger(input.ceilingUnit) or input.ceilingUnit <= 0
      or not isInteger(input.exitUnit) or input.exitUnit <= 0
      or type(input.lots) ~= "table" or not isInteger(input.minimumProfit) then
    return refusal("invalid_input")
  end
  -- A lot is one item at its buyout, in WoW: Forever as on retail (addon 0.15.2): an item search
  -- row groups identical one-item auctions, and PlaceBid on its auctionID pays buyoutAmount for
  -- one of them. driver.itemLots hands every lot over at quantity 1, so the ceiling is compared
  -- with exactly what the bid pays.
  local priced = {}
  for _, lot in ipairs(input.lots) do
    if positiveEntry(lot, "auctionID", "buyout") then priced[#priced + 1] = lot end
  end
  local picked = GC.Caps.DecideRealm({ c = input.ceilingUnit, l = 0 }, priced)
  if not picked then return refusal("price_rose") end
  local profit = input.exitUnit * picked.quantity - picked.entryTotal
  if profit < input.minimumProfit then
    return refusal("profit_below_minimum", lotFigures(picked, input.exitUnit, input.exitUnit, profit, input.minimumProfit))
  end
  return {
    version = GC.SniperDecision.VERSION, status = "WATCH", buyable = false, reasons = {},
    candidate = picked.candidate, quantity = picked.quantity, entryTotal = picked.entryTotal,
    entryUnitDisplay = picked.entryUnitDisplay, unit = picked.unit, ceiling = input.ceilingUnit,
    forever = input.kind, exitUnit = input.exitUnit, stressProfit = profit,
    -- The two figures the check panel's lot view reads (Core/CheckVerdict.lua, tone
    -- "unverified"): what the buy makes, and the price it is measured against.
    estProfit = profit, reference = input.exitUnit,
  }
end

-- Kind "market" of EvaluateCeilingLot. The resale estimate a single auction has no quote step to
-- check is held to the live lots instead: GC.ForeverItemMarket.Plan sells at `resaleUnit` (what is no
-- gear), or without one at 90% of the median (a dear version at the lower share it is first posted at),
-- or one copper under the first lot the buy leaves (one it has no `room` for included), after
-- the 5% cut and `depositUnit`, and the press buys the cheapest lot under the ceiling when that
-- one lot makes the minimum. `version`: the bonus key the row was priced for; a lot whose link
-- names another is not weighed (a lot with no link yet is the searched key's, which holds one
-- version). `room`: how many more of the item the player should take (half a day of its sales,
-- less what is held). `perDay`: its sales a day, carried onto the answer: the board reads a lot
-- whose pace is known as a buy (GC.BoardRows.Bucket).
function GC.SniperDecision._MarketLot(input)
  local IM = GC.ForeverItemMarket
  if not IM or not isInteger(input.ceilingUnit) or input.ceilingUnit <= 0
      or not isInteger(input.refUnit) or input.refUnit <= 0 or not isInteger(input.room)
      or (input.resaleUnit ~= nil and (not isInteger(input.resaleUnit) or input.resaleUnit <= 0))
      or type(input.lots) ~= "table" or not isInteger(input.minimumProfit) or input.minimumProfit < 0 then
    return refusal("invalid_input")
  end
  local same, other = {}, false
  for _, lot in ipairs(input.lots) do
    if positiveEntry(lot, "auctionID", "buyout") then
      if input.version and lot.ver and lot.ver ~= input.version then
        other = true
      else
        same[#same + 1] = lot
      end
    end
  end
  if #same == 0 then return refusal(other and "no_comparable_lot" or "price_rose") end
  if input.room < 1 then return refusal("held_enough") end
  table.sort(same, function(a, b) return a.buyout < b.buyout end)
  local units = {}
  for i, lot in ipairs(same) do units[i] = lot.buyout end
  local plan = IM.Plan({ ref = input.refUnit, ceiling = input.ceilingUnit, version = input.version,
    resale = input.resaleUnit }, units, input.depositUnit, input.room)
  local picked = plan and GC.Caps.DecideRealm({ c = input.ceilingUnit, l = 0 }, { same[1] })
  if not picked then return refusal("price_rose") end
  if plan.firstProfit < input.minimumProfit then
    return refusal("profit_below_minimum", lotFigures(picked, plan.exit, input.refUnit, plan.firstProfit, input.minimumProfit))
  end
  return {
    version = GC.SniperDecision.VERSION, status = "WATCH", buyable = false, reasons = {},
    candidate = picked.candidate, quantity = picked.quantity, entryTotal = picked.entryTotal,
    entryUnitDisplay = picked.entryUnitDisplay, unit = picked.unit, ceiling = input.ceilingUnit,
    forever = "market", exitUnit = plan.exit, refUnit = input.refUnit, stressProfit = plan.firstProfit,
    estProfit = plan.firstProfit, reference = input.refUnit, perDay = input.perDay,
  }
end

-- Kind "gearflip" of EvaluateCeilingLot (Core/ForeverGearFlips.lua, GCF1's G): one piece, the
-- cheapest lot of any version at or under the buy line (`ceilingUnit`) and at or over the floor, 5%
-- of the usual price. `flip`, from GC.ForeverDeals.CeilingFor: { floorUnit, postUnit, refUnit (the
-- usual price), depositUnit (one 24-hour post's), held }. No lot in the window is price_rose and a
-- piece the character holds already is held_enough.
-- What it is sold at: the day's `postUnit`, or a step under the cheapest other copy of the piece when
-- one is up for less (ForeverGearFlips.PostUnder), since buyers take that one first. That price is the
-- answer's `exitUnit` and the candidate's `postUnit`, which the buy is recorded with and SELL first
-- posts it at.
-- Posted at `postUnit` the buy has to make the player's minimum after the 5% cut, the lot and the
-- deposit (profit_below_minimum); under another copy it has to make UNDER_MARGIN of the lot too
-- (cheaper_lots_up). Both refusals carry what the buy would make (lotFigures).
-- `input.ownLots`: the player's own lots the same search answered, which are never bought; one under
-- `postUnit` is a piece held (held_enough), as the player does not sell against their own. `input.otherKeyUnit`:
-- the cheapest lot of the item's other keys the gear loop's browse read lately
-- (GC.Sniper._GearOtherKeyFloor), nil when it read none: the search reads one key, and WoW: Forever
-- files a random-suffix piece under one key per suffix. It is another copy as well.
-- `input.marketFresh`: whether the gear loop read the item's class whole lately
-- (GC.Sniper._GearMarketFresh). Without it the other keys are unknown: market_unread, a refusal
-- that waits (`waiting`), and the row stays on the board for the Check after the next read.
-- `input.oneKey`: the search read every lot of the piece, so it needs no such read: a piece with no
-- random suffix, searched under a key with none and with no other key the loop ever read. WoW:
-- Forever's bare key answers no lots at all for a piece with suffixes, so lots under a key with no
-- suffix are the piece's whole market (30.11.2026: a wand with no suffix waited for the read while
-- its own buy window held the loop).
function GC.SniperDecision._GearFlipLot(input)
  local F, flip = GC.ForeverGearFlips, input.flip
  if not F or type(flip) ~= "table" or not isInteger(input.ceilingUnit) or input.ceilingUnit <= 0
      or not isInteger(flip.floorUnit) or not isInteger(flip.postUnit) or flip.postUnit <= 0
      or not isInteger(flip.refUnit) or not isInteger(flip.depositUnit) or flip.depositUnit <= 0
      or type(input.lots) ~= "table" or not isInteger(input.minimumProfit) then
    return refusal("invalid_input")
  end
  local window = {}
  for _, lot in ipairs(input.lots) do
    if positiveEntry(lot, "auctionID", "buyout")
        and math.floor(lot.buyout / (lot.quantity or 1)) >= flip.floorUnit then
      window[#window + 1] = lot
    end
  end
  local picked = GC.Caps.DecideRealm({ c = input.ceilingUnit, l = 0 }, window)
  if not picked then return refusal("price_rose") end
  if flip.held then return refusal("held_enough") end
  for _, lot in ipairs(type(input.ownLots) == "table" and input.ownLots or {}) do
    if positiveEntry(lot, "auctionID", "buyout") and math.floor(lot.buyout / (lot.quantity or 1)) < flip.postUnit then
      return refusal("held_enough")
    end
  end
  -- The cheapest other copy: any lot but the one bought, of any version, under the floor or the buy
  -- line too. The bought one's row may stand for several identical auctions (`listed`): the others count.
  local other
  for _, lot in ipairs(input.lots) do
    if positiveEntry(lot, "auctionID", "buyout")
        and (lot.auctionID ~= picked.candidate.auctionID or (isInteger(lot.listed) and lot.listed > 1)) then
      local unit = math.floor(lot.buyout / (lot.quantity or 1))
      if not other or unit < other then other = unit end
    end
  end
  -- The post with `copy` the cheapest other one, what the buy makes at it, and the refusal when that
  -- is too little for a piece posted under a copy.
  local function priced(copy)
    local post = F.PostUnder(flip.postUnit, copy)
    local profit = F.Profit(post, picked.unit, flip.depositUnit)
    local required = input.minimumProfit
    if post < flip.postUnit then required = math.max(required, math.ceil(picked.unit * F.UNDER_MARGIN)) end
    return post, profit, profit < required and lotFigures(picked, post, flip.refUnit, profit, required) or nil
  end
  local post, profit, short = priced(other)
  if short and post < flip.postUnit then return refusal("cheaper_lots_up", short) end
  if input.marketFresh ~= true and input.oneKey ~= true then return refusal("market_unread", { waiting = true }) end
  if isInteger(input.otherKeyUnit) and (not other or input.otherKeyUnit < other) then
    post, profit, short = priced(input.otherKeyUnit)
  end
  if short then return refusal(post < flip.postUnit and "cheaper_lots_up" or "profit_below_minimum", short) end
  picked.candidate.postUnit = post
  -- SELL prices the piece again each day by the lots of its own key, so the strategy's post goes along
  -- only where that key is the piece's whole market.
  picked.candidate.topUnit = input.oneKey == true and flip.postUnit or nil
  return {
    version = GC.SniperDecision.VERSION, status = "WATCH", buyable = false, reasons = {},
    candidate = picked.candidate, quantity = picked.quantity, entryTotal = picked.entryTotal,
    entryUnitDisplay = picked.entryUnitDisplay, unit = picked.unit, ceiling = input.ceilingUnit,
    forever = "gearflip", exitUnit = post, refUnit = flip.refUnit, stressProfit = profit,
    estProfit = profit, reference = flip.refUnit,
  }
end

-- Discovery-time screen. A browse aggregate has no order book, so Evaluate cannot run on it --
-- but the import facts alone already decide several gates, and a row failing one of those can
-- never become buyable however the live book turns out. Running it at scan time is what stops
-- the deals list advertising rows whose only possible outcome is an AVOID after the player has
-- spent a click discovering it.
--
-- Deliberately mirrors Evaluate's own thresholds and reason names by living in this file --
-- a second copy of the sell-through bar somewhere else would drift the day one of them moves.
--
-- Only HARD (severity 2) gates are screened. Staleness and an estimated market value also
-- block SAFE, but they apply to every row at once and clear on the next sync, so screening on
-- them would empty the list instead of explaining it; the import-age banner already reports it.
function GC.SniperDecision.PreScreen(market, config)
  if type(market) ~= "table" or type(config) ~= "table" then return { "invalid_input" } end
  local reasons = {}
  local function add(reason) reasons[#reasons + 1] = reason end

  if market.listings == nil or market.listings < 3 then add("listings_too_low") end
  if market.soldPerDay == nil then
    add("velocity_missing")
  elseif market.soldPerDay < GC.SniperDecision.MIN_SOLD_PER_DAY then
    add("velocity_too_low")
  end
  local perDay = GC.SniperDecision.CapPerDay(market)
  if isFinite(perDay) and perDay < GC.SniperDecision.MIN_SOLD_PER_DAY and isFinite(market.soldPerDay)
      and market.soldPerDay >= GC.SniperDecision.MIN_SOLD_PER_DAY then
    add("demand_limit")
  end
  if market.sellThroughBps == nil or market.sellThroughBps < GC.SniperDecision.MIN_SELL_THROUGH_BPS then
    add("sell_through_too_low")
  end
  if market.liquidityConfidence == nil or market.liquidityConfidence < 70 then add("liquidity_confidence_low") end
  -- Clamped here rather than trusted, for the same reason DemandCap above clamps its own two
  -- fields: this one is handed GC.db.settings.sniper raw, while Evaluate's copy has already
  -- been through normalizeConfig. Both ends must read the same number, or discovery screens out
  -- rows a live Check would have allowed (or, worse, the other way round).
  local dumpPct = isFinite(config.dumpTrendPct)
    and clamp(config.dumpTrendPct, 1, 99) or GC.SniperDecision.DUMP_TREND_PCT
  if market.trend24hPct ~= nil and market.trend24hPct <= -dumpPct then add("market_falling") end
  if market.stressUnit == nil or market.stressUnit <= 0 then add("stress_exit_missing") end

  -- Evaluate's cap is floored at 1 (`math.max(1, ...)`), so it can only reach zero when CapPerDay
  -- is missing or under MIN_SOLD_PER_DAY. Without a typical day that is soldPerDay, which the
  -- velocity gates above already catch; a typical day under it, while the last 24 hours are not,
  -- is screened here as the demand_limit its Check would refuse. The other way `demand_limit` appears is a
  -- player typing a quantity larger than the cap, which needs a live book to know.
  orderReasons(reasons)
  return reasons
end

-- Whether a buy of `qty` units at `unitPrice` can clear the live Check's profit floor at the best
-- exit Evaluate could ever use: its stress exit with no competing ask (Evaluate's exit is never
-- above market.stressUnit), the 5% cut and no deposit, held to max(minimumProfitCopper, minimumRoi x
-- the outlay) after normalizeConfig. In real numbers, without the copper rounding: a Check that
-- passes a buy of at most `qty` units whose cheapest ask is `unitPrice` passes this too, since its
-- profit per unit is at most 0.95 x stressUnit less what the units cost. True when there is
-- nothing to judge by (no stress exit, a config Evaluate would refuse): Discovery then keeps the
-- row, as it always did.
function GC.SniperDecision.ExitCanClear(market, config, unitPrice, qty)
  local normalized = normalizeConfig(config)
  local stress = type(market) == "table" and market.stressUnit or nil
  if not normalized or not isFinite(stress) or stress <= 0 or not isFinite(unitPrice)
      or not isFinite(qty) or qty < 1 then
    return true
  end
  local outlay = unitPrice * qty
  local best = stress * qty * 0.95 - outlay
  return best + 1e-6 >= math.max(normalized.minimumProfitCopper, outlay * normalized.minimumRoi)
end

-- The one mapping from a stored import fact to the market table Evaluate and PreScreen read.
-- Both the dialog and the scan need it, and two copies would drift the first time a field is
-- renamed on the import side.
function GC.SniperDecision.MarketFromValue(value)
  value = value or {}
  return {
    kind = value.kind,
    source = value.source,
    sourceAt = value.sourceAt,
    marketValue = value.mv,
    estimated = value.estimated,
    stressUnit = value.stressUnit,
    soldPerDay = value.sold,
    typicalPerDay = value.typical,
    sellThroughBps = value.sellThroughBps,
    liquidityConfidence = value.liquidityConfidence,
    currentQty = value.currentQty,
    listings = value.listings,
    observations = value.observations,
    madBps = value.madBps,
    trend24hPct = value.trend,
  }
end
