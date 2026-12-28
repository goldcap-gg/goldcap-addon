local _, GC = ...

-- WoW: Forever's Deals board, from the player's own full scan (Core/ForeverScan.lua's fold).
--
-- Discovery only. A row here is a lead -- WATCH, "Check", never buyable by itself -- exactly like
-- every row a retail scan finds (Core/FullScan.lua). Each carries a CEILING, the most one unit may
-- cost and still pay. The live Check holds the live book to it (GC.SniperDecision.EvaluateCeiling
-- and EvaluateCeilingLot, routed by UI/SniperFrame.lua), and the Sniper's own buy window buys.
--
-- Kind "vendor" ("Below vendor"): the fold's price levels under what a vendor pays for one
-- (C_Item.GetItemInfo's sellPrice as the client gives it this session,
-- GC.ForeverValue.ConfirmedVendorUnit, never one kept from before a hotfix). Buying pays no cut and
-- a vendor charges no fee, so the profit is exact: vendor - price, per unit. Ceiling: vendor - 1.
-- Only the fold's five cheapest levels are seen, so qty can be short of what the live book
-- holds; the Check reads the book itself. On the Items board a buy is one lot, so a row there
-- must clear the minimum profit in its cheapest lot alone (oneBuyAdmits).
--
-- Kind "market" ("Under market"), commodities only: levels at or under 70% of the AH value -- the
-- price the cheapest tenth of the listed units reach (GC.ForeverFold.Value, the figure the tooltip
-- calls "AH value"), never above the half-way price -- whose resale at that value, after the 5%
-- cut and the deposit, still makes at least a copper each. Not the half-way price itself: in a
-- thin Forever book half the units are asks nobody pays (Linen at 66-82c with half the units at
-- 3s+ made a 2g29s "deal" of ordinary stock, beta 2026-09-27), so a row appears only when lots sit
-- clearly under where the cheap end of the book already is. Riskier than a vendor deal: nothing in
-- Forever measures how fast an item sells. A thin book (under 20 units, or under three prices) is
-- no market at all, and an item auction is left out: its deposit needs a bag location a scan has
-- not got, and it has no quote step to catch a bad resale estimate before PlaceBid.
-- A crowd AH value taken from a thin book is no market either: item 250945's crowd value was 79s98
-- from two units listed, and the board offered 47 of them at 40s (owner, 2026-11-07).
-- A poor (grey) item is never a market row: its listings are what nobody buys -- 80 Rough Crocolisk
-- Scales sat at 4s43 and up, and the board offered the two at 2s "under market" (owner,
-- 2026-11-07). Bought under its vendor price, it is a vendor row like any other item.
GC.ForeverDeals = GC.ForeverDeals or {}

local C = {
  MIN_PROFIT_COPPER = 20,            -- a Forever row's whole buy, unless the player changed theirs
  MARKET_SHARE = 0.70,               -- a market deal asks at most this share of the AH value
  MARKET_MIN_UNITS = 20,             -- thin-market guard: units listed
  MARKET_MIN_LEVELS = 3,             -- thin-market guard: distinct prices listed
  -- Sales a day, over the sales window, for a sold reference. 40, where the rule was 3 sales in the
  -- whole window. Against the houses' own sales tape (wow-auction's
  -- scripts/analytics/forever-deals-backtest.sql, all 24 houses, 2026-11-08 and 09): of the lots
  -- listed at 70% of the reference or less, the item went on to sell at the reference within a day
  -- 14% of the time when it had sold 3-19 times and 23% at 20-49, the buy losing 78% and 65% of the
  -- time; from 100 sales in the two to three days of tape there was, 51-90%, losing 39-10%. A slow
  -- item's cheap lot is its new price, not a lot under it.
  SOLD_MIN_SALES_A_DAY = 40,
  -- An item sold this many times a day is a deal up to BUSY_MARKET_SHARE of what it sells for,
  -- where a slower one stays at MARKET_SHARE. On the same tape, against the reference the payload
  -- carries since 2026-11-10 (the lowest of the week's, the last day's and the last six hours'
  -- median) and resold at the next day's median sale: items sold 100 times a day or more returned
  -- 39% of the gold spent on lots at 70-75% of the reference, 12% at 75-80% and at 80-85%, 2% at
  -- 85-90%, the buy losing 18, 28, 27 and 33 times in 100; items sold 40 to 100 times a day
  -- returned 3% and 1% at 70-75% and 75-80% and lost money above. Four times the rows for a busy
  -- item (800 such lots a day over 24 houses against 218 at 70% or less).
  BUSY_SALES_A_DAY = 100,
  BUSY_MARKET_SHARE = 0.85,
  SOLD_WINDOW_HOURS = 168,           -- the window when the tape does not say (the payload's own)
  -- A buy takes at most this many days of what sells. A quarter of a day, where it was 2: what a
  -- buy takes it has to sell again, and after a cheap lot appeared the house went on to sell two
  -- days of the item's sales at the reference or more inside a day 2% of the time, half a day 23%,
  -- a quarter 33% (wow-auction's scripts/analytics/forever-deals-backtest.sql, 24 houses,
  -- 2026-11-08 and 09; the upper quarter of those days sold 0.41 of a day there).
  SOLD_DAYS = 0.25,
  -- A floor-only entry (below) is measured against the crowd's AH value only when the crowd saw
  -- the item no more than this long before the scan did.
  FLOOR_CROWD_MAX_AGE_SECONDS = 6 * 3600,
  ROW_CAP = 100,                     -- per board, as UI/SniperFrame.lua's WIN.ROW_CAP
  -- Items no build could ask about yet (past the budgets below) are built again ASKS_PER_BUILD at
  -- a time, at most this often: the pace the client saw when an arrival rebuilt the whole board.
  FEED_SECONDS = 5,
  REQUEST_PER_BUILD = 100,           -- item-data requests per build
  -- A build of the board on the client: this much of a frame's own work a slice (debugprofilestop),
  -- the clock read every BUILD_CLOCK_EVERY items (rebuild).
  BUILD_BUDGET_MS = 6,
  BUILD_CLOCK_EVERY = 8,
  -- Client questions per build about items with no kept answer (GC.ForeverValue.Known). A build
  -- asked about all 5,800 items of a scan, and the client answered by loading again every one it
  -- had dropped: ~3,800 item loads and two or three 130-200 ms frames a build (owner's client,
  -- 2026-11-13). A new install, with nothing kept yet, learns a scan's items over a few builds.
  ASKS_PER_BUILD = 1000,
  REQUEST_WAIT_SECONDS = 30,         -- after this, an item still without a vendor price has none
  -- Decision 5 of plan 3c: a small per-buy share makes "Below vendor" useless at low level (13s in
  -- the bags buys 69c at 5%), so a vendor row gets half the wallet while the player's share is this
  -- or more. It was the shipped share, which is 15% since 2026-12-28 (Core/Init.lua).
  WIDE_FROM_CAPITAL_SHARE = 0.05,
  VENDOR_CAPITAL_SHARE = 0.50,
  -- A market row's resale is a bet, so less than a vendor row's half -- but 5% left a new
  -- character's wallet buying nothing at all ("needs 2g" on a 10s lot; owner, 2026-11-06).
  MARKET_CAPITAL_SHARE = 0.25,
  -- A gear flip (Core/ForeverGearFlips.lua) buys one piece whose resale goldcap.gg's strategy
  -- measured, and a blue or purple piece costs more than a quarter of most wallets: the whole one.
  GEARFLIP_CAPITAL_SHARE = 1.0,
  -- A live row (below) whose Check found the lot gone is not put back at that price for this long.
  LIVE_REFUSED_SECONDS = 120,
  -- The minimums the ALL ITEMS menu offers besides the built-in one, and the one the empty board's
  -- button brings a board down to, where that shows something (LowerMinimum).
  MINIMUM_STEPS = { items = { 500, 1000, 2500, 5000, 10000 } },
  LOWER_MINIMUM = { items = 1000 },
}
GC.ForeverDeals.C = C

-- Task S (Settings for Forever): each board its own key, edited in copper by UI/SettingsFrame.lua,
-- so an edit there can never move retail's own minimumProfitCopper (5g), and the field never
-- shows a number this function ignores. A commodity buy takes many units at a small profit each,
-- an item buy one piece at a larger one: one minimum for both made 40s for gear empty COMMODITIES
-- (two players and the owner, 2026-12-01). Once a key holds a number (even 0) it wins. Without
-- one, 20c.
--
-- Retail's own field is never read here. It used to be, for a player who had changed it before
-- the Forever key existed (decision 4 of plan 3c), but retail's field is at least 1g
-- (SniperDecision's normalizeConfig), a gold economy's figure: carried into Forever's copper and
-- silver, a 2g minimum hid every row the board could find, with nothing on screen saying why
-- (review, 2026-11-07).
GC.ForeverDeals.MINIMUM_KEYS = {
  commodities = "foreverCommodityMinimumProfitCopper", -- per buy
  items = "foreverMinimumProfitCopper",                -- per item
}

-- A saved minimum as the boards read it: a whole copper amount, nil for anything else.
function GC.ForeverDeals.ValidMinimum(value)
  if type(value) == "number" and value == value and value >= 0 and value < math.huge then
    return math.floor(value)
  end
  return nil
end

-- `board` is "commodities" or "items", never left out: a caller that forgot it would quietly
-- hold its rows to the other board's minimum.
function GC.ForeverDeals.MinimumProfit(settings, board)
  local key = GC.ForeverDeals.MINIMUM_KEYS[board]
  if not key then error("GC.ForeverDeals.MinimumProfit: board must be \"commodities\" or \"items\"", 2) end
  local own = type(settings) == "table" and GC.ForeverDeals.ValidMinimum(settings[key]) or nil
  return own or C.MIN_PROFIT_COPPER
end

-- Writes `board`'s minimum, as its row in SETTINGS does. False, writing nothing, for an amount that is
-- none or without a save. The board is built again by its own clock (foldChanged).
function GC.ForeverDeals.SetMinimum(board, copper)
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper
  local key, value = GC.ForeverDeals.MINIMUM_KEYS[board], GC.ForeverDeals.ValidMinimum(copper)
  if not (type(settings) == "table" and key and value) then return false end
  settings[key] = value
  return true
end

-- The minimums to pick `board`'s from, least first: the built-in one, the steps, and the one in force
-- when it is neither (typed in SETTINGS).
function GC.ForeverDeals.MinimumChoices(board)
  local now = GC.ForeverDeals.MinimumProfit(GC.db and GC.db.settings and GC.db.settings.sniper, board)
  local out, has = { C.MIN_PROFIT_COPPER }, now == C.MIN_PROFIT_COPPER
  for _, step in ipairs(C.MINIMUM_STEPS[board] or {}) do
    out[#out + 1] = step
    has = has or step == now
  end
  if not has then out[#out + 1] = now end
  table.sort(out)
  return out
end

local KEEP = 0.95 -- the 5% cut, as Core/ForeverValue.lua and Core/DealMath.lua apply it

local function lead(itemID, e, kind, ceiling, refUnit, units, cost, profit)
  local unit = e.ladder[1][1]
  return {
    itemID = itemID, forever = kind, ceiling = ceiling, refUnit = refUnit,
    unitPrice = unit, qty = units, avail = e.qty, capTotal = cost,
    mv = refUnit, discount = 1 - unit / refUnit, profit = profit, estProfit = profit,
    -- Discovery evidence, never a resolved lot or a live book: the same four fields a retail
    -- scan row carries (Core/FullScan.lua), and `stale`, so openDialog's first click Checks.
    tier = "WATCH", status = "WATCH", reason = "live_verification_required", action = "Check",
    buyable = false, stale = true,
  }
end

local function belowVendor(itemID, e, vendor)
  local ceiling = vendor - 1
  local units, cost, profit = 0, 0, 0
  for _, level in ipairs(e.ladder) do
    if level[1] > ceiling then break end
    units = units + level[2]
    cost = cost + level[1] * level[2]
    profit = profit + (vendor - level[1]) * level[2]
  end
  if units == 0 then return nil end
  return lead(itemID, e, "vendor", ceiling, vendor, units, cost, profit)
end

-- The price a market row is measured against: the AH value, or the half-way price when that is
-- lower (it never is in one consistent book; a crowd payload's two figures are separate numbers).
local function referenceUnit(ref)
  local unit = ref.value
  if type(unit) ~= "number" or unit <= 0 then return nil end
  if type(ref.p50) == "number" and ref.p50 > 0 and ref.p50 < unit then unit = ref.p50 end
  return unit
end

-- `isCommodity` is a function: for an item key the client has not cached, its answer is a server
-- request, so it is asked only once the cheapest lot sits under the ceiling a zero deposit would
-- allow. Nothing under that, no row, whatever the item is.
-- The reference while the listings are all there is: the AH value (the cheapest tenth of the
-- units listed), the crowd's or the scan's, from a book deep enough to mean something.
local function listedReference(itemID, e, ctx)
  if not e.qty or e.qty < C.MARKET_MIN_UNITS then return nil end
  if not e.floorOnly and not (e.levels and e.levels >= C.MARKET_MIN_LEVELS) then return nil end
  local ref = ctx.referenceFor and ctx.referenceFor(itemID, e)
  if not ref or (ref.source == "crowd" and type(ref.qty) == "number" and ref.qty < C.MARKET_MIN_UNITS) then
    ref = { value = e.value, p50 = e.p50, source = "own" }
  end
  -- A floor-only entry has no AH value of its own: its one price is the floor itself. Only the
  -- crowd's will do, and only one the crowd took about when the scan did.
  if e.floorOnly and (ref.source ~= "crowd" or (type(ref.at) == "number" and type(e.foldAt) == "number"
      and e.foldAt - ref.at > C.FLOOR_CROWD_MAX_AGE_SECONDS)) then
    return nil
  end
  return ref
end

-- The reference once goldcap.gg reads what this auction house sold (ClickUp 869fpab6a): the median
-- price the item sold at, which is what a buyer pays, and how many units go a day. Measured
-- against the cheapest tenth of what is listed, a lot holding a tenth of the units set that price
-- itself and never read as cheap, and a price that was only falling read as a bargain: 18 rows from
-- 3003 items (owner's scan, 2026-11-07). An item sold fewer than SOLD_MIN_SALES_A_DAY times a day
-- over the window (a partial fill of a lot is one sale) gets no row: a resale nobody buys is no
-- deal at any price. The listings' depth no longer
-- matters: the sales are the proof the listings were standing in for.
local function soldReference(sold)
  local hours = type(sold.hours) == "number" and sold.hours > 0 and sold.hours or C.SOLD_WINDOW_HOURS
  if (sold.sales or 0) * 24 < C.SOLD_MIN_SALES_A_DAY * hours
      or type(sold.median) ~= "number" or sold.median <= 0 then
    return nil
  end
  return { value = sold.median, source = "sold", perDay = sold.perDay,
    busy = (sold.sales or 0) * 24 >= C.BUSY_SALES_A_DAY * hours }
end

-- The buy that makes the most out of the ladder's levels at or under `limit` a unit, resold at
-- `refUnit` after the 5% cut and the deposit, as a "market" lead; nil when no level is under the
-- limit, the item is not a commodity, or no buy pays.
local function resaleRow(itemID, e, ctx, isCommodity, refUnit, limit, maxUnits)
  if e.ladder[1][1] > limit then return nil end
  if isCommodity() ~= true then return nil end
  -- The deposit is the post's, not a unit's: the client's quote for posting what the buy took
  -- (GC.ForeverValue.CommodityDeposit). It used to be the 1-unit quote, which on WoW: Forever is a
  -- post's 1s floor, taken once per unit and off the most a unit may cost: no cheap commodity ever
  -- made a row (owner's client, 2026-11-07: 1s on every item under 5c a unit at a vendor).
  local ceiling = limit
  if ceiling < 1 then return nil end
  -- Priced as the Check prices it (GC.SniperDecision.EvaluateCeiling): resold one copper under the
  -- cheapest ask the buy leaves on the book, never above the AH value, and of the buys that take
  -- whole levels under the ceiling, the one that pays most. At the AH value itself every row read
  -- richer than its Check, which the next level up always holds lower, and some the board listed
  -- the Check then refused (review 2026-11-06: Silverleaf +1,155c on the board, +544c checked).
  -- A level past the ladder's last is not known; the AH value stands in for it.
  local units, cost = 0, 0
  local best
  for i, level in ipairs(e.ladder) do
    if level[1] > ceiling or (maxUnits and units + level[2] > maxUnits) then break end
    units = units + level[2]
    cost = cost + level[1] * level[2]
    local after = e.ladder[i + 1]
    local exit = after and math.max(1, math.min(refUnit, after[1] - 1)) or refUnit
    local gross = exit * units
    local deposit = ctx.depositFor(itemID, units)
    if type(deposit) ~= "number" or deposit < 0 then return nil end
    local profit = gross - math.ceil(gross * 5 / 100) - cost - deposit
    if not best or profit > best.profit then
      best = { units = units, cost = cost, profit = profit, deposit = deposit, exit = exit }
    end
  end
  if not best or best.profit <= 0 then return nil end
  local row = lead(itemID, e, "market", ceiling, refUnit, best.units, best.cost, best.profit)
  row.depositUnit = math.ceil(best.deposit / best.units)
  -- What the same units make sold at the AH value, GoldCap's price for them, beside the profit at
  -- the exit the row is admitted by: the card and the panel show both (Core/DealCard.lua Targets).
  local atRef = refUnit * best.units
  row.exitUnit = best.exit
  row.targetProfit = atRef - math.ceil(atRef * 5 / 100) - best.cost - best.deposit
  return row
end

-- Whether an "Under market" row may be built for the item: its quality at or above the player's
-- lowest item quality (GC.DealMath.QualityAdmits; Common by default, a pin excepted). Not loaded yet
-- waits as it always has: the client loads an item's quality with its vendor price, which Build has
-- already asked for, and the rebuild that picks the price up picks the quality up too. A vendor row
-- and a followed group's never come here.
local function qualityAdmits(itemID, ctx)
  if not ctx.qualityFor then return true end
  local quality = ctx.qualityFor(itemID)
  if type(quality) ~= "number" then return false end
  return GC.DealMath.QualityAdmits({ itemID = itemID }, quality,
    { lowestQuality = ctx.lowestQuality, watchPins = ctx.watchPins })
end

-- The kinds the player ticked on ITEMS (Core/ForeverKinds.lua, the menu in
-- UI/SniperFrame_Camelot.lua): a set, nil while nothing is unticked or on retail, and its key for
-- foldChanged ("" there). A player asked for weapons, armor, recipes and so on, several at once; the
-- owner chose «на доске ровно то, что выбрано» (09.12.2026).
local function kindsNow()
  local K = GC.ForeverKinds
  if not K then return nil, "" end
  local scan = GC.ForeverScan
  local ticked = K.Ticked(scan and scan.Prefs and scan.Prefs() or nil)
  return K.Narrowed(ticked) and ticked or nil, K.Key(ticked)
end

-- An item's kind from the client (C_Item.GetItemInfoInstant, which needs no load). Guarded: a
-- missing API makes the kind "other". The BLACKWATER board reads it too.
local function realKindOf(itemID)
  local item = _G.C_Item
  local classID, subClassID
  if item and type(item.GetItemInfoInstant) == "function" then
    local ok, _, _, _, _, _, c, sc = pcall(item.GetItemInfoInstant, itemID)
    if ok then classID, subClassID = c, sc end
  end
  return GC.ForeverKinds.Of(classID, subClassID)
end
GC.ForeverDeals.KindOf = realKindOf

-- Whether ITEMS shows a row of the item: everything shows while `kinds` is nil, a pin always
-- (as qualityAdmits excepts it), else only a kind ticked.
local function kindShown(itemID, kinds, kindOf, watchPins)
  if not kinds then return true end
  if GC.DealMath.Pinned(itemID, { watchPins = watchPins }) then return true end
  return kinds[kindOf(itemID)] == true
end

local function underMarket(itemID, e, ctx, isCommodity)
  if not qualityAdmits(itemID, ctx) then return nil end
  local sold = ctx.salesFor and ctx.salesFor(itemID) or nil
  local ref, maxUnits, soldMax, held
  if sold then
    ref = soldReference(sold)
    -- No more than SOLD_DAYS of what sells: a buy that took a month of the item's sales would sit
    -- on the auction house, relisted and paying a deposit each time. Less what the account already
    -- holds of it (`ctx.heldOf`, Core/Holdings.lua), which sits in those days of sales too: no row
    -- once that fills them.
    soldMax = ref and math.max(1, math.floor((sold.perDay or 0) * C.SOLD_DAYS))
    maxUnits = soldMax
    held = soldMax and ctx.heldOf and ctx.heldOf(itemID) or 0
    if held > 0 then
      maxUnits = GC.Holdings.Limit(soldMax, held)
      if maxUnits <= 0 then return nil end
    end
  else
    ref = listedReference(itemID, e, ctx)
  end
  if not ref then return nil end
  local refUnit = referenceUnit(ref)
  if not refUnit then return nil end
  local net = math.floor(refUnit * KEEP)
  local share = ref.busy and C.BUSY_MARKET_SHARE or C.MARKET_SHARE
  local row = resaleRow(itemID, e, ctx, isCommodity, refUnit, math.min(math.floor(refUnit * share), net - 1),
    maxUnits)
  if not row then return nil end
  -- Whose AH value this is: the check panel's caption says so (CheckVerdict market_crowd,
  -- market_sold), and how much a day sells, which the live Check holds the buy to.
  row.refSource, row.refScanners = ref.source, ref.scanners
  row.soldPerDay, row.maxUnits = ref.perDay, maxUnits
  -- The limit before holdings, which the Check counts again (CeilingFor), and what was held where
  -- that lowered it, for the tooltip card.
  row.soldMax, row.held = soldMax, held and held > 0 and held or nil
  return row
end

-- ClickUp 1an60dzy9nt: an item that is not a commodity and not gear, against what it sold for on the
-- house (GC.ForeverItemMarket: half its median at most, 35 sales a week or more). Its lots are one
-- unit each, so the fold's cheapest levels are the lots a buy would take, as many as the player has
-- room for (`ctx.roomFor`, half a day of its sales less what is held). Gear is the gear loop's
-- (UI/SniperGearLoop_Camelot.lua): a fold entry holds every version of a piece together, and a
-- piece is measured against its own version. The minimum profit is one press's: an item buy is
-- one lot (Build admits the row on `firstProfit`).
local function itemUnderMarket(itemID, e, ctx, isCommodity, vendor)
  local IM = GC.ForeverItemMarket
  if not (IM and ctx.salesFor) or e.gear then return nil end
  if not qualityAdmits(itemID, ctx) then return nil end
  local ref = IM.Reference(ctx.salesFor(itemID), false)
  if not ref or e.ladder[1][1] > ref.ceiling then return nil end
  if isCommodity() ~= false then return nil end
  local room = ctx.roomFor and ctx.roomFor(itemID, ref.perDay) or IM.HeldCap(ref.perDay)
  local plan = IM.Plan(ref, IM.Units(e.ladder), IM.Deposit(vendor), room)
  if not plan or plan.profit <= 0 then return nil end
  local row = lead(itemID, e, "market", ref.ceiling, ref.ref, plan.take, plan.cost, plan.profit)
  row.exitUnit, row.depositUnit, row.firstProfit = plan.exit, plan.deposit, plan.firstProfit
  row.refSource, row.soldPerDay, row.maxUnits, row.item = "sold", ref.perDay, room, true
  row.resaleUnit = ref.resale
  return row
end

-- A followed group's item (Core/GroupRules.lua's Followed): the group's price held to a resale
-- that pays (GC.Caps.DealLimit, as retail's cap rows are), measured against the usual price the
-- site worked the group out from. The player picked the group, so the thin-book, grey and
-- sales-window guards of an "Under market" row do not apply: the Check still holds the live book
-- to the ceiling. Commodities only, for the reason underMarket gives. A row of the kind "market"
-- (its buy limit, its Check), whose reference is the group's.
local function underGroup(itemID, e, group, ctx, isCommodity)
  if not (group and group.usual and group.usual > 0 and group.price and group.price > 0) then return nil end
  local row = resaleRow(itemID, e, ctx, isCommodity, group.usual, GC.Caps.DealLimit(group.price, group.usual))
  if row then row.refSource = "group" end
  return row
end

-- The minimum profit is per BUY. A commodity buy takes many units at once, so a row's sum over its
-- levels is what one buy can make. An Items-board buy is one lot (PlaceBid), and every Forever
-- non-commodity lot holds one unit (the owner's save, 2026-11-06), so the row's best buy is its
-- cheapest lot, one unit of it: 53 Training Swords at 6c profit each made a 318c row whose every
-- click earned 6c and took a bag slot (review, 2026-11-06). Asked only of a row the summed rule
-- already admits, which Build asks the commodity question of anyway; an item the client has not
-- answered for yet keeps the summed rule rather than wait. The row's totals stay as they are.
local function oneBuyAdmits(row, isCommodity, admit)
  if isCommodity() ~= false then return true end
  return GC.DealMath.BoardAdmits({ itemID = row.itemID, estProfit = row.refUnit - row.unitPrice }, admit)
end

-- The board an item's row goes on: ITEMS once the client says it is no commodity, COMMODITIES
-- otherwise (an item it has not answered for yet included).
local function boardOf(commodity)
  return commodity == false and "items" or "commodities"
end

-- The admit rule of each board (GC.DealMath.BoardAdmits): its own minimum, the same pins.
-- `minimum` is { commodities = n, items = n }, or one number for both.
local function boardAdmits(minimum, ctx)
  local function admit(n) return { minimumProfitCopper = n, watchPins = ctx.watchPins } end
  if type(minimum) ~= "table" then return { commodities = admit(minimum), items = admit(minimum) } end
  return { commodities = admit(minimum.commodities), items = admit(minimum.items) }
end

-- One item's row from its entry `e`, decoded, with a ladder: the row (nil for none), whether the
-- client has no vendor price for it yet, whether it waits on the client's commodity answer, and
-- the board whose minimum alone turned every candidate away (nil when none was) with the most one
-- of them would make, held to the minimum as the row would be.
local function itemLead(itemID, e, ctx, admits)
  local vendor = ctx.vendorFor(itemID)
  local vendorRow, noVendor
  if type(vendor) == "number" and vendor > 0 then
    vendorRow = belowVendor(itemID, e, vendor)
    -- A "Below vendor" row stands only on the price the client gives this session: a kept one may
    -- be from before a hotfix (Maker's Spark, kept at 2g50s, listed at 60s, a vendor paying 50s;
    -- 2026-12-08). Asked only of an item the kept price makes a row of; while the client has not
    -- answered, no row (ctx.confirmedVendorFor waits for it).
    if vendorRow and ctx.confirmedVendorFor then
      local confirmed = ctx.confirmedVendorFor(itemID)
      if confirmed ~= vendor then
        vendorRow = confirmed and belowVendor(itemID, e, confirmed) or nil
        vendor = confirmed or vendor
      end
    end
    -- ...and only for an item a merchant buys, as the client says (GC.ForeverValue.MerchantBuys):
    -- the shipped list misses items the game sends at runtime and a patch's changes. While the
    -- client cannot say, no row (ctx.merchantBuys waits for it).
    if vendorRow and ctx.merchantBuys and ctx.merchantBuys(itemID) ~= true then vendorRow = nil end
  else
    noVendor = true
  end
  -- At most one isCommodity call per item, shared by the market candidate and the board
  -- placement below, and only when one of them needs it. Gear is never a commodity, and is
  -- not asked. Both candidates are built before either is judged: a vendor row too small for
  -- the Forever minimum (or otherwise refused) must not block a market row that would
  -- otherwise qualify. One row an item; which of the two is decided below.
  local askedCommodity, commodity = false, nil
  local function isCommodity()
    if not askedCommodity then
      askedCommodity = true
      if e.gear then commodity = false else commodity = ctx.isCommodity(itemID, e) end
    end
    return commodity
  end
  -- A followed group's item (ctx.groupFor): its own row comes before an "Under market" one,
  -- and a row of the item of any kind carries the group's name.
  local groupName, groupPrice, groupUsual
  if ctx.groupFor then groupName, groupPrice, groupUsual = ctx.groupFor(itemID) end
  local groupRow = groupName and underGroup(itemID, e,
    { price = groupPrice, usual = groupUsual }, ctx, isCommodity) or nil
  local marketRow = underMarket(itemID, e, ctx, isCommodity)
  local itemRow = not marketRow and itemUnderMarket(itemID, e, ctx, isCommodity, vendor) or nil
  if not (groupRow or marketRow or itemRow or vendorRow) then
    return nil, noVendor, askedCommodity and commodity == nil
  end
  -- Each candidate is held to the minimum of the board its row goes on, so the board, the Check
  -- (CeilingFor) and SELL hold one row to one minimum. Asked only once there is a candidate.
  isCommodity()
  local board = boardOf(commodity)
  -- A kind unticked on ITEMS has no row there and is not counted under its minimum; nor is the
  -- client asked about it for this build (a tick back rebuilds, and asks then).
  if board == "items" and not kindShown(itemID, ctx.kinds, ctx.kindOf, ctx.watchPins) then return nil end
  local admit = admits[board]
  local row
  if groupRow and GC.DealMath.BoardAdmits(groupRow, admit) then
    row = groupRow
  elseif marketRow and GC.DealMath.BoardAdmits(marketRow, admit) then
    row = marketRow
  elseif itemRow and GC.DealMath.BoardAdmits({ itemID = itemID, estProfit = itemRow.firstProfit }, admit) then
    row = itemRow
  end
  -- The vendor row wins unless the resale pays more. A resale row's ceiling is over the vendor
  -- price whenever it does, so its buy takes the vendor row's units too, and those keep the
  -- vendor for a way out. The vendor row always winning left every level between the vendor
  -- price and the resale ceiling unbought: 5 units for 25c on the board over 105 for 78s.
  if vendorRow and GC.DealMath.BoardAdmits(vendorRow, admit) and oneBuyAdmits(vendorRow, isCommodity, admit)
      and not (row and row.profit > vendorRow.profit) then
    row = vendorRow
  end
  local notSure = commodity == nil
  if not row then
    local most = math.max(groupRow and groupRow.estProfit or 0, marketRow and marketRow.estProfit or 0,
      itemRow and itemRow.firstProfit or 0)
    if vendorRow then
      local one = commodity == false and vendorRow.refUnit - vendorRow.unitPrice or vendorRow.estProfit
      most = math.max(most, math.min(one, vendorRow.estProfit))
    end
    return nil, noVendor, notSure, board, most
  end
  if groupName then row.capGroup, row.capFollowed = groupName, true end
  row.isCommodity = commodity == true
  row.board = board
  return row, noVendor, notSure
end

-- One item's entry (an encoded string) for itemLead; a floor-only entry gets its one unit. The
-- decoded entry and whether it is floor-only, or nil for an entry with nothing to measure.
local function decodeEntry(encoded, foldAt)
  local e = GC.ForeverFold.Decode(encoded)
  if not e then return nil end
  local floorOnly = e.browse and #e.ladder == 0
  if floorOnly then e.ladder, e.floorOnly, e.foldAt = { { e.min, 1 } }, true, foldAt end
  if #e.ladder == 0 then return nil end
  return e, floorOnly
end

-- Each board's ROW_CAP best of `cands` (board -> itemID -> row), in one list. CapDeals takes the
-- rows past the cap out of the table it is given, so it is given a copy: `cands` stays whole.
local function capped(cands)
  local rows = {}
  for _, board in ipairs({ "commodities", "items" }) do
    local copy = {}
    for itemID, row in pairs(cands[board]) do copy[itemID] = row end
    for _, row in ipairs(GC.FullScan.CapDeals(copy, C.ROW_CAP)) do rows[#rows + 1] = row end
  end
  return rows
end

-- rows, missing (no vendor price yet), unsure (a row or a market candidate waits on the client's
-- word that the item is a commodity), floorOnly (how many entries had only their lowest price),
-- cands (board -> itemID -> row: every row before the cap, for GC.ForeverDeals' patch).
--
-- A floor-only entry: the browse pass's (Core/ForeverScan.lua), which is all an item gets once
-- the server cut the full dump short -- every dump of the owner's evening of 2026-11-06 came back
-- at 1023 rows, the board was left with 1525 items and no price levels, and it said "deals 0". The
-- browse pass sees each item's lowest price and how many units are listed in all, not at what
-- prices. One unit at the lowest price is all that proves, so a row from it is that one unit,
-- vendor or market alike, and stands only when that one unit clears the minimum profit. The Check
-- reads the live book when the row is opened and buys whatever more there is under the ceiling.
--
-- ctx.overlay (itemID -> entry, or false for an item no longer listed): the live view between full
-- scans, read over the fold's own entries; an entry the fold lacks is an item new since. Only the
-- fold's own floor-only items count in floorOnly: the readout says from it that the full scan
-- came back cut, which a browse pass's new items do not say.
--
-- ctx.minimumProfit: { commodities = n, items = n }, each board's own (or one number for both).
-- under (board -> itemID -> true): the items whose every candidate that board's minimum turned
-- away, kept by item as `cands` is, so a patch moves the count as a build would.
--
-- A build goes item by item (buildStep), so the board can build a fold a slice a frame (rebuild):
-- `read(itemID)` is the entry the board reads for an item, nil for none; the items are the fold's,
-- then those `overlay` lists that the fold lacks, as they were when the build began.
local function newBuild(fold, ctx, overlay, read)
  local keys = {}
  for itemID in pairs(fold.items) do keys[#keys + 1] = itemID end
  local own = #keys
  for itemID, o in pairs(overlay) do
    if o and fold.items[itemID] == nil then keys[#keys + 1] = itemID end
  end
  return { fold = fold, ctx = ctx, read = read, keys = keys, own = own, i = 1, floorOnly = 0,
    admits = boardAdmits(ctx.minimumProfit, ctx), missing = {}, unsure = {},
    cands = { commodities = {}, items = {} }, under = { commodities = {}, items = {} } }
end

-- The build's next items, until `over()` says the slice is spent (all of them without one). True
-- once every item is built.
local function buildStep(b, over)
  local keys, ctx, admits = b.keys, b.ctx, b.admits
  while b.i <= #keys do
    local i = b.i
    b.i = i + 1
    local itemID = keys[i]
    local encoded = b.read(itemID)
    local e, onlyFloor
    if encoded then e, onlyFloor = decodeEntry(encoded, b.fold.at) end
    if e then
      if onlyFloor and i <= b.own then b.floorOnly = b.floorOnly + 1 end
      local row, noVendor, notSure, below, most = itemLead(itemID, e, ctx, admits)
      if row then b.cands[row.board][itemID] = row end
      if below then b.under[below][itemID] = most end
      if noVendor then b.missing[#b.missing + 1] = itemID end
      if notSure then b.unsure[#b.unsure + 1] = itemID end
    end
    if over and over() then return b.i > #keys end
  end
  return true
end

-- What Build answers, from a build every item of which is built.
local function buildRows(b)
  table.sort(b.missing)
  table.sort(b.unsure)
  return capped(b.cands), b.missing, b.unsure, b.floorOnly, b.cands, b.under
end

function GC.ForeverDeals.Build(fold, ctx)
  if type(fold) ~= "table" or type(fold.items) ~= "table" or type(ctx) ~= "table" then
    return {}, {}, {}, 0, { commodities = {}, items = {} }, { commodities = {}, items = {} }
  end
  local overlay = type(ctx.overlay) == "table" and ctx.overlay or {}
  local b = newBuild(fold, ctx, overlay, function(itemID)
    local o = overlay[itemID]
    if o == nil then return fold.items[itemID] end
    return o or nil
  end)
  buildStep(b)
  return buildRows(b)
end

-- The client, for Rows. Guarded: a missing API answers "unknown", never an error. Asked the way
-- the Sell tab asks it (Services/Sell/Bags.lua's classifyBagItem) and Blizzard's own auction house
-- decides it: the remembered answer, else GetItemKeyInfo of the item's key, remembered once it
-- comes. Not GetItemCommodityStatus: it takes an ItemLocation, a bag slot, and refuses an item ID
-- -- asked with one, every item the Sell tab had never seen stayed unknown, and WoW: Forever's
-- board had no Under market row at all (2026-11-06). nil while the client has not cached the key.
local function realIsCommodity(itemID)
  local known = GC.db and GC.db.commodityByItem and GC.db.commodityByItem[itemID]
  if known ~= nil then return known == true end
  local ah = _G.C_AuctionHouse
  if not (ah and type(ah.GetItemKeyInfo) == "function" and type(ah.MakeItemKey) == "function") then
    return nil
  end
  local ok, info = pcall(function() return ah.GetItemKeyInfo(ah.MakeItemKey(itemID)) end)
  if not (ok and type(info) == "table" and info.isCommodity ~= nil) then return nil end
  local answer = info.isCommodity == true
  if GC.db and type(GC.db.commodityByItem) == "table" then GC.db.commodityByItem[itemID] = answer end
  return answer
end

-- `from`: the fold table the rows were built from (Drop reads the entry a row came from).
-- `byItem`: the item's row (of several versions, the one that makes the most). `byKey`: every row by
-- its own name (GC.ForeverDeals.KeyOf).
local cache = { at = nil, itemCount = nil, rev = nil, from = nil, groups = nil,
  rows = {}, byItem = {}, byKey = {}, floorOnly = 0, entries = 0 }
-- keyAsked: when each unsure item's key was first asked, for this fold only (rebuild wipes it when
-- the fold changes, OnAuctionHouseShow when the auction house opens).
local requested, dropped, keyAsked = {}, {}, {}
-- unsureItems: the items the board left waiting on the client's commodity answer (itemID -> true),
-- kept by the build and every patch since. The auction house opening asks about them again
-- (GC.ForeverDeals.OnAuctionHouseShow).
-- backlog: items a build waited for but could not ask about, its budgets spent (ASKS_PER_BUILD,
-- REQUEST_PER_BUILD), and the unsure items the auction house opening asks about again: the board
-- clock builds them again ASKS_PER_BUILD at a time, once every FEED_SECONDS (from `fedAt`).
-- An answer about any item the board waits for builds that item again (patchWait, OnItemInfo),
-- never the whole fold: an arrival, and every opening with an unsure item, rebuilt all of it, a
-- 115-177 ms frame each time (owner's client, 2026-12-09, diag/ah-open-lag); before that, every 5 s
-- while anything was outstanding (2026-11-13, diag/deals-stutter-probe).
local unsureItems, backlog, fedAt = {}, {}, 0
-- bought: units the player bought from a row that took less than it found, per item, kept with the
-- entry the row came from (as `dropped`). A rebuild makes new row objects from the same fold, and
-- a count kept on the old row was lost: the next rebuild showed the whole row again, at its whole
-- profit (review, 2026-11-07).
local bought = {}
-- live: gear the browse between scans saw under the vendor price (Core/ForeverGearLoop.lua), per
-- row (rowKey): { itemID, unit, qty, vendor, at }. Its row is on the Items board whatever the fold
-- says of the item, through every rebuild, until a round no longer sees the lot or its Check finds
-- it gone.
-- refused: the price a live row's Check found nothing at, and when: the same lot is not put back
-- for LIVE_REFUSED_SECONDS, a different price is news at once.
local live, refused = {}, {}
-- liveUnder: the sightings the ITEMS minimum alone turned away, per row, asked again at every
-- build (board), so a lower minimum shows them at once; until a round no longer sees the lot.
local liveUnder = {}
-- heldBought: units "Under market" item rows bought this session, per item, or per version for a row
-- priced for one (GC.ForeverDeals.Room).
local heldBought = {}

-- The versions of a piece ("of the Monkey", "of the Bear") are goods of their own: each is priced
-- for itself, listed under a key of its own and sold to its own buyers. So an "Under market" row
-- priced for a version is named by the item and the version, and an item has as many of them as it
-- has versions worth buying (2026-12-17; until then the one that made the most stood for them all, and
-- hid them when its Check refused it). Every other row is named by its item, one an item. `l`: a
-- sighting, or the row made of one.
local function rowKey(itemID, l)
  local version = l.version
  if version ~= nil and (l.kind or l.forever) == "market" then return itemID .. ":" .. version end
  return itemID
end

-- A row's own name on the board: its item, or its item and version (`slot`). What a Check, a verdict
-- or a purchase is told of a row it asks this board about by this name (CeilingFor, LiveRow,
-- Found, Checked).
function GC.ForeverDeals.KeyOf(row)
  return row.slot or row.itemID
end

-- The live view between full scans: what the browse passes saw since the fold was saved
-- (GC.ForeverDeals.OnBrowsePass), read over the fold's entries by every build of the board and by
-- nothing else. The fold, the saved prices and every figure the tooltip or Sell reads stay the
-- full scan's own; a new fold (its own `at`, `itemCount`, `rev`) starts the view anew.
-- items: itemID -> the entry the board reads (GC.ForeverFold.Overlay), false for an item a whole
-- pass no longer lists, or { floor, qty } as the pass read it, made an entry where it is first
-- read (entryOf): on the board clock, never in the pass's own event. An entry changes only with
-- the floor: the units alone move the row's `avail`, never the row, so a row bought from keeps
-- what it bought.
local view = { items = {} }
-- passRows: itemID -> the book's row as the last pass ended (Core/BookPass.lua makes a new row
-- table each time it reads an item, so a row that is not the one kept was read by this pass).
-- inClasses: items a "classes" pass has listed this session: the ones its end may call gone.
local passRows, inClasses = {}, {}
-- passView: the view the last pass moved; a row's floor read again is news only against another.
local passView
-- dirty: items whose entry changed in a way that can add, drop or reprice a row, for the board
-- clock's next patch. unitsDue: items whose units alone changed. patchWait: itemID -> until when
-- the board waits for the client's answer about it (vendor price, item key, deposit), asked by the
-- last build or a patch since.
local dirty, unitsDue, patchWait = {}, {}, {}
-- copies: a build's row -> the copy of it the board shows, and the units bought from it then.
local copies = setmetatable({}, { __mode = "k" })
-- found: what DEALS' AUTO readout knows of each item on the board (Core/AutoReadout.lua):
-- "owed" a find whose first Check has not answered, "checked" one whose has, "seen" a row of the
-- first look, never a find. An item leaves it when its row leaves the board, so it counts again
-- when it comes back. `looked`: the board has been looked at since it last had no fold.
local found, looked = {}, false
-- passFinds: the finds since the last browse pass ended, the rows it put on the board (they land
-- on the board clock, after the pass). nil before the first pass.
local passFinds = nil

-- The items that appear on the board between two looks: those with a row in `after` and none in
-- `before` (itemID -> row maps), in item order. A row only repriced, or built again from the same
-- entries, is the same item; with no earlier look (`before` nil) nothing appeared.
function GC.ForeverDeals.Appeared(before, after)
  local out = {}
  if type(before) ~= "table" then return out end
  for itemID in pairs(after or {}) do
    if before[itemID] == nil then out[#out + 1] = itemID end
  end
  -- Items first, then the rows named by item and version.
  table.sort(out, function(a, b)
    if type(a) ~= type(b) then return type(a) == "number" end
    return a < b
  end)
  return out
end

-- A row (by its KeyOf) is new on the board: a find, once per appearance. True when it counted.
function GC.ForeverDeals.Found(key)
  if found[key] then return false end
  found[key] = "owed"
  if GC.AutoReadout then GC.AutoReadout.Note("finds") end
  return true
end

-- A live Check of the row (by its KeyOf) answered (the verify walk's, or the gear loop's own): the
-- first one of a find counts as checked. True when it counted.
function GC.ForeverDeals.Checked(key)
  if found[key] ~= "owed" then return false end
  found[key] = "checked"
  if GC.AutoReadout then GC.AutoReadout.Note("checked") end
  return true
end

-- A look at the board a build or a patch just made: what left it is forgotten, what came is a find.
local function settle(byKey)
  local fresh = GC.ForeverDeals.Appeared(looked and found or nil, byKey)
  for key in pairs(found) do
    if not byKey[key] then found[key] = nil end
  end
  if not looked then
    for key in pairs(byKey) do found[key] = found[key] or "seen" end
    looked = true
  end
  for _, key in ipairs(fresh) do
    if GC.ForeverDeals.Found(key) and passFinds then passFinds = passFinds + 1 end
  end
end

-- The new rows the last browse pass put on the board (passFinds), for DEALS' AUTO tooltip's
-- "Last lap". nil before the first pass.
function GC.ForeverDeals.LastPassFinds() return passFinds end

-- `at` alone used to tell every new fold apart, because every commit stamped driver.now(). Core/
-- ForeverScan.lua's merge path (final review I2b) now keeps a browse-topped-up fold's `at` pinned
-- to its dump's own honest stamp, so a top-up can add items while `at` does not move at all --
-- `itemCount` (bumped only when items were actually added) catches that case. A merge that only
-- overwrote entries moves neither, and the board never rebuilt for it (review, 2026-11-06):
-- `rev`, bumped on every write, does. A fold saved before `rev` existed has none, and the first
-- two still tell it apart.
local function groupsRev()
  return GC.GroupRules and GC.GroupRules.rev or 0
end

-- The lowest item quality the board was built for (settings.sniper.lowestQuality).
local function qualityFloor()
  return GC.DealMath.QualityFloor(GC.db and GC.db.settings and GC.db.settings.sniper)
end

-- Each board's minimum the board is built for (MinimumProfit), and as one key for foldChanged.
local function minimums(settings)
  return { commodities = GC.ForeverDeals.MinimumProfit(settings, "commodities"),
    items = GC.ForeverDeals.MinimumProfit(settings, "items") }
end

local function minimumsKey()
  local m = minimums(GC.db and GC.db.settings and GC.db.settings.sniper)
  return m.commodities .. ":" .. m.items
end

local function foldChanged(fold)
  return cache.at ~= fold.at or cache.itemCount ~= fold.itemCount or cache.rev ~= fold.rev
    -- A group followed or let go since: its items are marked, or measured against it, differently.
    or cache.groups ~= groupsRev()
    -- The lowest item quality changed in SETTINGS: the board is built again at once, not at the
    -- next scan.
    or cache.quality ~= qualityFloor()
    -- Either board's minimum changed in SETTINGS: the same, at once.
    or cache.minimums ~= minimumsKey()
    -- A kind ticked or unticked on ITEMS: the same, at once.
    or cache.kinds ~= select(2, kindsNow())
end

-- A dropped row stays off while the fold still holds the very entry it was built from, under the
-- same `at`. Keyed to `at` alone, a row stayed off through a merge that brought the item a newer
-- entry, since a merge keeps `at` (review, 2026-11-06); keyed to every write, a browse-only top-up
-- that kept the item's saved entry would put a lead the player just bought straight back.
-- Whether an encoded entry is gear's (its flags, read off the string's head).
local function isGear(entry)
  local flags = type(entry) == "string" and entry:match("^%d+,%d+,%d*,(%a*);") or ""
  return flags:find("g", 1, true) ~= nil
end

-- The view of `fold`, started anew when it is another fold's.
local function viewOf(fold)
  if view.base ~= fold or view.at ~= fold.at or view.itemCount ~= fold.itemCount or view.rev ~= fold.rev then
    view = { base = fold, at = fold.at, itemCount = fold.itemCount, rev = fold.rev, items = {} }
    dirty, unitsDue = {}, {}
  end
  return view
end

-- The entry the board reads for an item: the live view's, else the fold's; nil when there is none
-- or a whole pass no longer lists it.
local function entryOf(fold, itemID)
  if view.base == fold and view.at == fold.at and view.rev == fold.rev and view.itemCount == fold.itemCount then
    local o = view.items[itemID]
    if type(o) == "table" then
      local committed = fold.items[itemID]
      o = GC.ForeverFold.Overlay(committed, o.floor, o.qty)
      if o == committed then o = nil end
      view.items[itemID] = o
    end
    if o ~= nil then return o or nil end
  end
  return fold.items[itemID]
end

local function isDropped(fold, itemID)
  local d = dropped[itemID]
  return d ~= nil and d.at == fold.at and d.entry == entryOf(fold, itemID)
end

-- Units already bought from this item's row, while the board still reads the entry it came from.
local function boughtFrom(fold, itemID)
  local b = bought[itemID]
  if b ~= nil and b.at == fold.at and b.entry == entryOf(fold, itemID) then return b.qty end
  return 0
end

-- What is left of a row once `taken` of its units are bought: the units, and the cost and profit
-- in proportion. An estimate, as the row itself is: it is `stale`, and its next click Checks.
local function shrink(row, taken)
  local left = row.qty - taken
  local share = left / row.qty
  row.qty = left
  row.capTotal = math.floor(row.capTotal * share + 0.5)
  row.profit = math.floor(row.profit * share + 0.5)
  row.estProfit = row.profit
  if row.targetProfit then row.targetProfit = math.floor(row.targetProfit * share + 0.5) end
end

-- A live sighting as a board row: one lot at `unit`, a "vendor" lead like the fold's (WATCH,
-- "Check", never buyable by itself), admitted by the minimum profit of one buy. An Items-board buy
-- is one lot, so the row is one unit whatever `qty` says is up at that price or above.
--
-- Kind "market" (ClickUp 1an60dzy9nt, GC.ForeverDeals.LiveMarket): the lot far under what its
-- version sells for, an "Under market" lead priced as the fold's item rows are (itemUnderMarket),
-- resold at 90% of the version's median with no lot after it known yet: its Check reads them.
--
-- Kind "gearflip" (GC.ForeverDeals.LiveGearFlip, Core/ForeverGearFlips.lua): a piece goldcap.gg's
-- gear flips buy, at or under the buy line and at or over 5% of the usual price, any version. Its
-- own lead, by none of a market row's rules (sales a week, the 10g reference, the 40% share, the
-- 90% exit): what it makes is the strategy's post after the 5% cut, less the lot and one 24-hour
-- deposit. No row while a piece is held, asked again at every build.
--
-- A live row is always on ITEMS, so `admit` carries the ITEMS minimum. nil and what the sighting would
-- make when that minimum alone turned it away (the count under the minimum, UnderMinimum).
function GC.ForeverDeals._LiveRow(itemID, l, admit)
  -- A kind unticked on ITEMS (`admit.kinds`): no row, and no count under the minimum.
  if not kindShown(itemID, admit.kinds, admit.kindOf, admit.watchPins) then return nil end
  if l.kind == "gearflip" then
    local F = GC.ForeverGearFlips
    if not F then return nil end
    local read = GC.ForeverValue and GC.ForeverValue.CachedQuality
    if not GC.DealMath.QualityAdmits({ itemID = itemID }, read and read(itemID) or nil, admit) then return nil end
    if F.HeldNow(itemID) then return nil end
    local profit = F.Profit(l.post, l.unit, l.deposit)
    if profit <= 0 then return nil end
    if not GC.DealMath.BoardAdmits({ itemID = itemID, estProfit = profit }, admit) then return nil, profit end
    local row = lead(itemID, { ladder = { { l.unit, 1 } }, qty = l.qty }, "gearflip", l.buy, l.usual, 1, l.unit, profit)
    row.floorUnit, row.postUnit, row.exitUnit, row.depositUnit = l.floor, l.post, l.post, l.deposit
    row.holdDays, row.maxUnits = l.holdDays, 1
    -- The key its Check searches: the one the round saw the lot under (UI/SniperGearLoop_Camelot.lua's nameFrom).
    row.keyLevel, row.keySuffix = l.keyLevel, l.keySuffix
    row.isCommodity, row.board, row.live = false, "items", true
    return row
  end
  if l.kind == "market" then
    local IM = GC.ForeverItemMarket
    if not IM then return nil end
    local read = GC.ForeverValue and GC.ForeverValue.CachedQuality
    if not GC.DealMath.QualityAdmits({ itemID = itemID }, read and read(itemID) or nil, admit) then return nil end
    local room = GC.ForeverDeals.Room(itemID, l.ref.perDay, l.version)
    local plan = IM.Plan(l.ref, { l.unit }, IM.Deposit(l.vendor), room)
    if not plan or plan.profit <= 0 then return nil end
    if not GC.DealMath.BoardAdmits({ itemID = itemID, estProfit = plan.firstProfit }, admit) then
      return nil, plan.firstProfit
    end
    local row = lead(itemID, { ladder = { { l.unit, 1 } }, qty = l.qty }, "market", l.ref.ceiling, l.ref.ref,
      1, l.unit, plan.profit)
    row.exitUnit, row.depositUnit, row.firstProfit = plan.exit, plan.deposit, plan.firstProfit
    row.refSource, row.soldPerDay, row.maxUnits, row.item, row.version = "sold", l.ref.perDay, room, true, l.version
    row.resaleUnit = l.ref.resale
    if l.version ~= nil then row.slot = rowKey(itemID, l) end
    -- The key its Check searches: the version's own (UI/SniperGearLoop_Camelot.lua's nameFrom).
    row.keyLevel, row.keySuffix = l.keyLevel, l.keySuffix
    row.isCommodity, row.board, row.live = false, "items", true
    return row
  end
  local row = belowVendor(itemID, { ladder = { { l.unit, 1 } }, qty = l.qty }, l.vendor)
  if not row then return nil end
  if not GC.DealMath.BoardAdmits(row, admit) then return nil, row.estProfit end
  row.isCommodity, row.board, row.live = false, "items", true
  return row
end

-- The admit rule of a live row: the ITEMS minimum (a live row is always on ITEMS).
local function liveAdmit()
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  return { minimumProfitCopper = GC.ForeverDeals.MinimumProfit(settings, "items"), watchPins = settings.watchPins,
    lowestQuality = settings.lowestQuality, kinds = (kindsNow()), kindOf = realKindOf }
end

-- The item's row among `rows`: of several versions, the one that makes the most.
local function bestRow(itemID, rows)
  local best
  for _, row in ipairs(rows) do
    if row.itemID == itemID and (not best or (row.profit or 0) > (best.profit or 0)) then best = row end
  end
  return best
end

-- Takes the row of that name off the board.
local function unlist(key)
  local row = cache.byKey[key]
  cache.byKey[key] = nil
  for i = #cache.rows, 1, -1 do
    if GC.ForeverDeals.KeyOf(cache.rows[i]) == key then table.remove(cache.rows, i) end
  end
  local itemID = row and row.itemID or key
  cache.byItem[itemID] = bestRow(itemID, cache.rows)
end

local function enlist(row)
  cache.rows[#cache.rows + 1] = row
  cache.byKey[GC.ForeverDeals.KeyOf(row)] = row
  cache.byItem[row.itemID] = bestRow(row.itemID, cache.rows)
end

-- Whether a Check found nothing at this row's price a moment ago.
local function wasRefused(key, unit, now)
  local r = refused[key]
  return r ~= nil and r.unit == unit and now - r.at < C.LIVE_REFUSED_SECONDS
end

-- A live sighting `l` taken onto the board (Live, LiveMarket): "same" for the lot the row already
-- shows (what is up refreshed), "new" and the row when it is one now, nil when it makes none. A
-- version's row stands beside the item's other versions, and any other row of the item alone. Until
-- the round has read every key (`settled`), a sighting replaces a row it cannot stand beside only
-- when it makes more: a dearer key of the same version, another kind, waits for the round's end.
local function liveTake(itemID, l, now, settled)
  now = now or time()
  l.at, l.itemID = now, itemID
  local key = rowKey(itemID, l)
  if wasRefused(key, l.unit, now) then return nil end
  refused[key] = nil
  local prior = live[key]
  local shown = cache.byKey[key]
  if prior and prior.unit == l.unit and prior.sig == l.sig and shown and shown.live then
    prior.qty, prior.at = l.qty, now
    shown.avail = l.qty
    return "same"
  end
  local row, below = GC.ForeverDeals._LiveRow(itemID, l, liveAdmit())
  if not row then
    -- The latest sighting says whether the minimum is what keeps the item off.
    l.under = below
    local up = key == itemID and cache.byItem[itemID] or shown
    if not (up and up.live) then liveUnder[key] = below and l or nil end
    return nil
  end
  local out = {}
  for other, o in pairs(live) do
    if o.itemID == itemID and (other == key or other == itemID or key == itemID) then
      local stands = cache.byKey[other]
      if not settled and stands and stands.live and (row.profit or 0) <= (stands.profit or 0) then return nil end
      out[#out + 1] = other
    end
  end
  for _, other in ipairs(out) do
    live[other] = nil
    unlist(other)
    if other ~= key then found[other] = nil end
  end
  unlist(itemID) -- the fold's own row of it
  live[key], liveUnder[key] = l, nil
  enlist(row)
  return "new", row
end

-- What a build asks the client, and how: the ctx GC.ForeverDeals.Build takes, the items the
-- client would not quote a deposit for (filled as it runs), whether an answer is kept, the
-- items whose kept vendor price would make a "Below vendor" row and wait for the client's own
-- (filled as it runs), and whether the build asked the client about an item (its answer is on
-- its way: GET_ITEM_INFO_RECEIVED).
local function context(fold, settings)
  local value = GC.ForeverValue
  local known = value.Known or function() return false end
  -- Whether this build may ask the client about an item: never about one whose answer is kept (it
  -- is read without asking), and about at most ASKS_PER_BUILD of the rest. `confirm`: a kept
  -- answer the client has not given this session, for a row it would make, on the same budget.
  local budget, asks = C.ASKS_PER_BUILD, {}
  local function ask(itemID, confirm)
    if known(itemID) and not confirm then return false end
    local may = asks[itemID]
    if may == nil then
      may = budget > 0
      if may then budget = budget - 1 end
      asks[itemID] = may
    end
    return may
  end
  -- A commodity buy the client would not quote a deposit for has no row; its item is waited for,
  -- as one with no vendor price is.
  local noDeposit = {}
  local depositOf = value.CommodityDeposit
  local unconfirmed = {}
  local confirmedOf = value.ConfirmedVendorUnit
  return {
    vendorFor = function(itemID) return value.VendorUnit(itemID, ask(itemID)) end,
    -- The vendor price the client gave this session: read for free first, then asked within the
    -- budget. An item it has not answered for is waited for.
    confirmedVendorFor = confirmedOf and function(itemID)
      local vendor, sure = confirmedOf(itemID, false)
      if not sure and ask(itemID, true) then vendor, sure = confirmedOf(itemID) end
      if not sure then unconfirmed[itemID] = true end
      return vendor
    end or nil,
    -- Whether a merchant buys the item, as the client says: an item it cannot say for yet is waited
    -- for, as one whose vendor price it has not given.
    merchantBuys = value.MerchantBuys and function(itemID)
      local buys = value.MerchantBuys(itemID)
      if buys == nil then unconfirmed[itemID] = true end
      return buys
    end or nil,
    qualityFor = value.Quality and function(itemID) return value.Quality(itemID, ask(itemID)) end or nil,
    salesFor = GC.Data and GC.Data.ForeverSales,
    roomFor = GC.ForeverDeals.Room,
    heldOf = GC.Holdings and GC.Holdings.Reader() or nil,
    isCommodity = realIsCommodity,
    -- Asked only once isCommodity said yes (underMarket), so any commodity the scan holds has
    -- its deposit -- not only those the Sell tab once saw in the bags (final review I2). The
    -- deposit for one post of the units a buy takes.
    depositFor = depositOf and function(itemID, units)
      local deposit = depositOf(itemID, units)
      if type(deposit) ~= "number" then noDeposit[itemID] = true end
      return deposit
    end or nil,
    -- The followed groups the player follows on goldcap.gg (Core/GroupRules.lua).
    groupFor = GC.GroupRules and GC.GroupRules.Followed or nil,
    minimumProfit = minimums(settings),
    watchPins = settings.watchPins,
    lowestQuality = settings.lowestQuality,
    -- The kinds ticked on ITEMS: nil while nothing is unticked.
    kinds = (kindsNow()),
    kindOf = realKindOf,
    referenceFor = function(itemID, e)
      if GC.Data and GC.Data.ForeverReference then
        -- A floor-only entry's own figure is only its floor, so the crowd's is taken however the
        -- two compare in time; underMarket bounds how much older it may be.
        return GC.Data.ForeverReference(itemID, e.floorOnly and 0 or fold.at, e.value, e.p50)
      end
      return { value = e.value, p50 = e.p50, source = "own" }
    end,
  }, noDeposit, known, unconfirmed, function(itemID) return asks[itemID] == true end
end

-- The board from the capped `rows`: a row bought out or dropped stays off, one bought from shows
-- what is left, and the live rows go over whatever the fold made of their items: a lot seen
-- seconds ago against one the scan saw minutes ago. Each row is a copy: the build's own rows stay
-- whole for the next patch, which shrinks them again from `bought`. A row a patch did not build
-- again is the one the board already shows, while nothing was bought from it since.
local function board(fold, rows)
  local kept, byItem = {}, {}
  for _, cand in ipairs(rows) do
    local itemID = cand.itemID
    local taken = boughtFrom(fold, itemID)
    if not isDropped(fold, itemID) and taken < cand.qty then
      local made = copies[cand]
      local row = made and made.taken == taken and cache.byItem[itemID] == made.row and made.row or nil
      if not row then
        row = {}
        for k, v in pairs(cand) do row[k] = v end
        if taken > 0 then shrink(row, taken) end
        copies[cand] = { row = row, taken = taken }
      end
      kept[#kept + 1] = row
      byItem[itemID] = row
    end
  end
  -- The live rows go over whatever the fold made of their items: a lot seen seconds ago against
  -- one the scan saw minutes ago. A sighting the minimum turned away is asked again too: a minimum
  -- lowered since shows it now.
  local admit = liveAdmit()
  for key, l in pairs(liveUnder) do
    if not live[key] then live[key], liveUnder[key] = l, nil end
  end
  local made, versions = {}, {} -- name -> row, and the item's versions' best
  for key, l in pairs(live) do
    local row, below = GC.ForeverDeals._LiveRow(l.itemID, l, admit)
    if row then
      made[key] = row
      if key ~= l.itemID and not (versions[l.itemID] and versions[l.itemID].profit >= row.profit) then
        versions[l.itemID] = row
      end
    else
      live[key], l.under = nil, below
      if below then liveUnder[key] = l end
    end
  end
  -- A row of the item alone and rows of its versions do not stand together: the one that makes more
  -- does, as a sighting's does (liveTake).
  for key, row in pairs(made) do
    local alone, best = made[row.itemID], versions[row.itemID]
    if alone and best and (key == row.itemID) == (best.profit > alone.profit) then live[key] = nil end
  end
  for i = #kept, 1, -1 do
    local itemID = kept[i].itemID
    if made[itemID] or versions[itemID] then table.remove(kept, i) end
  end
  for key, row in pairs(made) do
    if live[key] then
      kept[#kept + 1] = row
      local best = byItem[row.itemID]
      if not (best and best.live and best.profit >= row.profit) then byItem[row.itemID] = row end
    end
  end
  local byKey = {}
  for _, row in ipairs(kept) do byKey[GC.ForeverDeals.KeyOf(row)] = row end
  return kept, byItem, byKey
end

-- Ask the client about items whose vendor price it has not loaded, once each: the answer
-- (GET_ITEM_INFO_RECEIVED) fills C_Item.GetItemInfo, and the patch it brings reads it. Each item
-- waited for goes to `waitFor`: an item the client was asked about (a request, or the build's own
-- question, `asked`) waits until REQUEST_WAIT_SECONDS after the latest request or now; one past
-- both budgets goes to the backlog, which the board clock asks about later. An item still unpriced
-- after its wait has no vendor price. A kept answer with no vendor price in it is an answer: such
-- an item is not waited for. An item key the client had not cached: asking was the request
-- (GetItemKeyInfo), and its answer (ITEM_KEY_ITEM_INFO_RECEIVED) is read inside the same wait. Past
-- it, the item has no row until the next fold, or the auction house opening, asks again.
-- `unconfirmed`: items whose kept vendor price would make a row, waited for until the client gives
-- its own (GC.ForeverValue.ConfirmedVendorUnit).
local function waitFor(itemID, untilAt, coming)
  if coming then patchWait[itemID] = untilAt else backlog[itemID] = true end
end

local function await(missing, noDeposit, unconfirmed, unsure, known, asked, now)
  local item, sent = _G.C_Item, 0
  local function request(itemID)
    if requested[itemID] == nil and sent < C.REQUEST_PER_BUILD
        and item and type(item.RequestLoadItemDataByID) == "function" then
      requested[itemID] = now
      sent = sent + 1
      pcall(item.RequestLoadItemDataByID, itemID)
    end
    waitFor(itemID, (requested[itemID] or now) + C.REQUEST_WAIT_SECONDS,
      requested[itemID] ~= nil or asked(itemID))
  end
  for _, itemID in ipairs(missing) do
    if not known(itemID) then request(itemID) end
  end
  for itemID in pairs(noDeposit) do request(itemID) end
  for itemID in pairs(unconfirmed) do request(itemID) end
  for _, itemID in ipairs(unsure) do
    keyAsked[itemID] = keyAsked[itemID] or now
    waitFor(itemID, keyAsked[itemID] + C.REQUEST_WAIT_SECONDS, true)
  end
end

local function currentFold()
  if not (GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled()) then return nil end
  return GC.ForeverScan.Fold and GC.ForeverScan.Fold() or nil
end

-- Everything foldChanged compares, as one key: a build under way is for the fold and the settings
-- it began with.
local function foldKey(fold)
  return table.concat({ tostring(fold.at), tostring(fold.itemCount), tostring(fold.rev), tostring(groupsRev()),
    tostring(qualityFloor()), minimumsKey(), select(2, kindsNow()) }, "|")
end

-- The build of the board under way, a slice a frame (rebuild); nil while none is.
local job

-- A build every item of which is built goes on the board in one step: the rows, the waits, the
-- figures the readout reads, all at once, so nothing reads the board half old and half new. What
-- a pass moved or an answer brought while it ran stays in `dirty`, for the next patch.
local function finish(j)
  job = nil
  local fold, now = j.fold, j.now
  local rows, missing, unsure, floorOnly, cands, under = buildRows(j.b)
  patchWait, backlog, unsureItems = {}, {}, {}
  local kept, byItem, byKey = board(fold, rows)
  await(missing, j.noDeposit, j.unconfirmed, unsure, j.known, j.asked, now)
  for _, itemID in ipairs(unsure) do
    unsureItems[itemID] = true
    -- The auction house opened while the build ran: what it asked before then went nowhere.
    if j.reask then backlog[itemID] = true end
  end
  fedAt = j.reask and 0 or now + C.FEED_SECONDS
  cache.at, cache.itemCount, cache.rev, cache.from = fold.at, fold.itemCount, fold.rev, fold
  cache.groups, cache.quality, cache.minimums = groupsRev(), qualityFloor(), minimumsKey()
  cache.kinds = select(2, kindsNow())
  cache.rows, cache.byItem, cache.byKey, cache.cands = kept, byItem, byKey, cands
  cache.under = under
  local entries = fold.itemCount
  if type(entries) ~= "number" then
    entries = 0
    for _ in pairs(fold.items) do entries = entries + 1 end
  end
  cache.floorOnly, cache.entries = floorOnly or 0, entries
  settle(byKey)
end

local step

-- Builds the board for `fold` again, every item of it. On the client (its clock,
-- debugprofilestop, and C_Timer) a slice a frame, BUILD_BUDGET_MS each, from the next frame on,
-- the board showing its last rows until the new ones replace them in one step (finish), which
-- repaints it (GC.Sniper.OnForeverFold): in one go, 5,800 items were one 128-177 ms frame at every
-- new scan and at the first opening of a session (owner's client, 2026-12-09, diag/ah-open-lag).
-- Every slice runs on a timer of its own, never in the caller's execution: the deal tables the
-- board writes are what a Buy click reads, and a render asking for the rows may run inside the
-- auction house ticker (3c taint fix). Without the client's clock, all at once, as before. A build
-- for the same fold and settings already under way is left to finish. True when the board changed
-- now.
local function rebuild(fold, now)
  local key = foldKey(fold)
  if job and job.fold == fold and job.key == key then return false end
  -- Each fold waits for its own unsure items. A stamp kept from an earlier fold (once a session,
  -- 2026-11-06 and before) gave a new fold's items no wait at all when the first ask had run out
  -- long ago, and their Under market rows never came for that fold.
  if foldChanged(fold) then keyAsked = {} end
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  local ctx, noDeposit, known, unconfirmed, asked = context(fold, settings)
  -- One context for the whole build: its ask budget is the build's, however many slices it takes.
  local v = viewOf(fold)
  -- The build reads every entry of the view as it goes: what moves from here on is patched after.
  dirty, unitsDue = {}, {}
  local j = { fold = fold, key = key, now = now, noDeposit = noDeposit, known = known,
    unconfirmed = unconfirmed, asked = asked,
    b = newBuild(fold, ctx, v.items, function(itemID) return entryOf(fold, itemID) end) }
  job = j
  local timer = _G.C_Timer
  if type(_G.debugprofilestop) == "function" and type(timer) == "table" and type(timer.After) == "function" then
    timer.After(0, function() step(j) end)
    return false
  end
  buildStep(j.b)
  finish(j)
  return true
end

-- One slice of the build `j`, while it is still the one under way, and once every item is built,
-- in a frame of its own, the swap and the repaint. A fold or a setting that changed since it began
-- starts the build again for what the board is now.
step = function(j)
  if job ~= j then return end
  local fold = currentFold()
  if fold ~= j.fold or foldKey(fold) ~= j.key then
    job = nil
    if fold then rebuild(fold, time()) end
    return
  end
  if not j.built then
    local clock = _G.debugprofilestop
    local started, n = clock(), 0
    j.built = buildStep(j.b, function()
      n = n + 1
      return n % C.BUILD_CLOCK_EVERY == 0 and clock() - started >= C.BUILD_BUDGET_MS
    end)
    _G.C_Timer.After(0, function() step(j) end)
    return
  end
  finish(j)
  if GC.Sniper and GC.Sniper.OnForeverFold then GC.Sniper.OnForeverFold(true) end
end

-- The board clock's answer to a browse pass, an answer the board waited for, or the backlog's
-- turn: the rows of the items in `dirty` built again, every other row as it stands. The client is
-- asked only about those items, within the same budgets a whole build has; an answer that comes
-- about one of them makes it dirty again (GC.ForeverDeals.OnItemInfo), never the whole fold.
local function patch(fold, now)
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  local ctx, noDeposit, known, unconfirmed, asked = context(fold, settings)
  local admits = boardAdmits(ctx.minimumProfit, ctx)
  local cands, under, missing, unsure = cache.cands, cache.under, {}, {}
  local items = dirty
  dirty = {}
  for itemID in pairs(items) do
    cands.commodities[itemID], cands.items[itemID] = nil, nil
    under.commodities[itemID], under.items[itemID] = nil, nil
    patchWait[itemID], backlog[itemID], unsureItems[itemID] = nil, nil, nil
    local e = decodeEntry(entryOf(fold, itemID), fold.at)
    if e then
      local row, noVendor, notSure, below, most = itemLead(itemID, e, ctx, admits)
      if row then cands[row.board][itemID] = row end
      if below then under[below][itemID] = most end
      if noVendor then missing[#missing + 1] = itemID end
      if notSure then unsure[#unsure + 1] = itemID end
    end
  end
  cache.rows, cache.byItem, cache.byKey = board(fold, capped(cands))
  settle(cache.byKey)
  await(missing, noDeposit, unconfirmed, unsure, known, asked, now)
  for _, itemID in ipairs(unsure) do unsureItems[itemID] = true end
end

-- The backlog's next ASKS_PER_BUILD items, made dirty for a patch, once every FEED_SECONDS: a
-- patch asks about as many as a build may.
local function feed(now)
  if next(backlog) == nil or now < fedAt then return end
  fedAt = now + C.FEED_SECONDS
  local n = 0
  for itemID in pairs(backlog) do
    if n >= C.ASKS_PER_BUILD then break end
    dirty[itemID] = true
    n = n + 1
  end
end

-- The units now up of items whose floor did not move, on their rows as they stand.
local function applyUnits()
  for itemID, qty in pairs(unitsDue) do
    local shown = cache.byItem[itemID]
    if shown and not shown.live then shown.avail = qty end
    local cand = cache.cands.commodities[itemID] or cache.cands.items[itemID]
    if cand then cand.avail = qty end
  end
  unitsDue = {}
end

-- Whether the board is not built for its fold and settings yet: the board clock's next Refresh
-- builds it whole, unless that build is already under way (rebuild).
function GC.ForeverDeals.Due()
  local fold = currentFold()
  if not fold then return cache.at ~= nil end
  return foldChanged(fold) or not cache.cands
end

-- The client handed over an item (GET_ITEM_INFO_RECEIVED, ITEM_KEY_ITEM_INFO_RECEIVED; Core/Init.lua).
-- One the board waits for is built again at the board clock's next Refresh (a patch of it alone);
-- its vendor price and quality are kept now, while the client still holds them. The patch itself
-- stays the board clock's (UI/SniperFrame.lua): it writes the deal tables a Buy click reads.
function GC.ForeverDeals.OnItemInfo(itemID)
  -- An item the board waited on for whether a merchant buys it has its answer now
  -- (GC.ForeverValue.OnItemInfo): a fold item is built again, however its wait stands.
  local answered = GC.ForeverValue and GC.ForeverValue.OnItemInfo and GC.ForeverValue.OnItemInfo(itemID) == true
  if answered then
    local fold = currentFold()
    if not (fold and entryOf(fold, itemID)) then answered = false end
  end
  local untilAt, behind = patchWait[itemID], backlog[itemID]
  if not (untilAt or behind) then
    if answered then dirty[itemID] = true end
    return
  end
  patchWait[itemID], backlog[itemID] = nil, nil
  if answered or behind or time() < untilAt then dirty[itemID] = true end
  if GC.ForeverValue and GC.ForeverValue.Quality then GC.ForeverValue.Quality(itemID) end
end

-- The board's rows, as last built. A fold it has not built yet starts its build here -- the scan
-- that landed it repaints straight away (Core/ForeverScan.lua) -- which on the client runs a slice
-- a frame on timers of its own and repaints the board when it is done (rebuild); without the
-- client's clock it builds at once, in the scan's own execution. The patches that pick up vendor
-- prices as they load are GC.ForeverDeals.Refresh's, on the board's own clock (UI/SniperFrame.lua,
-- OnAuctionHouseShow). Not in whatever render asks first: the deal tables this makes are what a
-- Buy click reads, and a render also runs inside the auction house ticker, whose execution WoW:
-- Forever's beta caught tainted (3c taint fix).
function GC.ForeverDeals.Rows(now)
  now = now or time()
  local fold = currentFold()
  if not fold then
    job = nil
    cache.at, cache.itemCount, cache.rev, cache.from = nil, nil, nil, nil
    cache.rows, cache.byItem, cache.byKey, cache.under = {}, {}, {}, nil
    unsureItems, backlog, patchWait = {}, {}, {}
    found, looked, liveUnder = {}, false, {}
    return cache.rows
  end
  if foldChanged(fold) then rebuild(fold, now) end
  return cache.rows
end

-- Rebuilds when due (a new fold or setting); else builds again the rows of the items a browse
-- pass moved, an answer came for, or the backlog's turn brings (patch), or puts the units a pass
-- saw on their rows. True when the board changed, so the caller repaints.
function GC.ForeverDeals.Refresh(now)
  now = now or time()
  local fold = currentFold()
  if not fold then return false end
  -- While a build is under way nothing is patched: its rows replace the board in one step, and
  -- what moved meanwhile is patched after.
  if GC.ForeverDeals.Due() then return rebuild(fold, now) end
  feed(now)
  if next(dirty) ~= nil then
    patch(fold, now)
    return true
  end
  if next(unitsDue) ~= nil then
    applyUnits()
    return true
  end
  return false
end

-- A browse pass between full scans ended (Core/ForeverScan.lua's OnBrowsePassDone, `whole`) or was
-- given up (OnBrowsePassAbandoned): every item it read takes the floor it read into the live
-- view. `book` is Core/BookPass.lua's (itemID -> { floor, qty, kind, variants }), which keeps the
-- rows of earlier passes too: a row this pass read is one that is not the table the last pass
-- left. A pass ended whole says more: an item it would have listed and did not is gone -- any item
-- for a "wide" pass, one a "classes" pass has listed before for a "classes" pass (the book does not
-- say an item's class). A pass given up, or one whose rows are of two kinds (a pass started over
-- another), says nothing of what it did not read. A variant row (gear by item level, a caged pet)
-- is one version, not the item's floor: the item is listed, its floor stays as it is.
-- Only tables are written here; the rows are built on the board clock (Refresh). Answers how
-- many items' entries moved.
-- `own`: the full scan's own pass (Core/ForeverScan.lua's toBoard), whose fold lands a few frames
-- later and is built whole. The view still takes what it read, but no row is built again on the
-- fold it replaces: a patch of every item the pass moved, thrown away 0.3 s later, was 59 ms at the
-- end of a scan (owner's client, 2026-12-09, diag/ah-open-lag).
function GC.ForeverDeals.OnBrowsePass(book, whole, own)
  local fold = currentFold()
  if not (fold and type(book) == "table") then return 0 end
  -- A pass given up is no lap: what its rows bring counts with the last whole one.
  if whole then passFinds = 0 end
  local v = viewOf(fold)
  local cands = cache.cands
  local function shown(itemID)
    return cands ~= nil and (cands.commodities[itemID] ~= nil or cands.items[itemID] ~= nil)
  end
  local fresh, kind, mixed, moved = {}, nil, false, 0
  -- A floor that went up, or an item gone, matters only to a row; a cheaper floor can make one.
  local function set(itemID, entry, fromFloor, toFloor)
    v.items[itemID] = entry
    moved = moved + 1
    if own then return end
    -- While a build is under way `shown` reads the board it replaces: every moved item is patched.
    if job or shown(itemID) or (toFloor and (not fromFloor or toFloor < fromFloor)) then dirty[itemID] = true end
  end
  for itemID, row in pairs(book) do
    local prev = passRows[itemID]
    if type(row) == "table" and prev ~= row then
      passRows[itemID] = row
      fresh[itemID] = true
      if kind == nil then kind = row.kind elseif kind ~= row.kind then mixed = true end
      if row.kind == "classes" then inClasses[itemID] = true end
      local floor = row.floor
      -- The floor the last pass read, against this same view, is already the item's.
      if not row.variants and type(floor) == "number"
          and not (prev and prev.floor == floor and passView == v and v.items[itemID] ~= false) then
        local o = v.items[itemID]
        local was
        if type(o) == "table" then
          was = o.floor
        else
          local entry = o == nil and fold.items[itemID] or o or nil
          was = entry and tonumber(entry:match("^(%d+),"))
          -- Gear's floor is one version's: not the item's (GC.ForeverFold.Overlay).
          if isGear(entry) then was = floor end
        end
        if was ~= floor then set(itemID, { floor = floor, qty = row.qty }, was, floor) end
      end
      -- A variant's units, or gear's, are one version's too.
      if not own and not row.variants and type(row.qty) == "number" and (not prev or prev.qty ~= row.qty)
          and (job or shown(itemID)) and not isGear(fold.items[itemID]) then
        unitsDue[itemID] = row.qty
      end
    end
  end
  for itemID in pairs(passRows) do
    if book[itemID] == nil then passRows[itemID] = nil end
  end
  passView = v
  if whole and kind and not mixed then
    local function gone(itemID)
      if fresh[itemID] then return end
      local o = v.items[itemID]
      if o or (o == nil and fold.items[itemID] ~= nil) then set(itemID, false) end
    end
    if kind == "wide" then
      for itemID in pairs(fold.items) do gone(itemID) end
      for itemID in pairs(v.items) do gone(itemID) end
    else
      for itemID in pairs(inClasses) do gone(itemID) end
    end
  end
  return moved
end

-- The auction house opened (Core/Init.lua, beside GC.ForeverScan.OnAuctionHouseShow). Away from
-- it GetItemKeyInfo sends the server nothing (Core/Init.lua's commodityByItem note), so a build
-- made there -- the window opened from the minimap, or the fold a scan committed as the auction
-- house closed -- waited 30 s on a question nobody was asked. At the next visit, with the same
-- fold, nothing was due, and the board had no Under market row the whole visit (review,
-- 2026-11-06). The items the board left unsure get a wait of their own now, asked at the board
-- clock's next Refresh (UI/SniperFrame.lua), never here: that patch writes the deal tables a Buy
-- click reads. Those items alone, through the backlog: the whole board built again at every
-- opening with one item unsure was a 140-177 ms frame (owner's client, 2026-12-09).
function GC.ForeverDeals.OnAuctionHouseShow()
  -- A build under way asks again, once it is done, about what it leaves unsure (finish).
  if job then job.reask = true end
  if next(unsureItems) == nil or not currentFold() then return end
  keyAsked = {}
  for itemID in pairs(unsureItems) do backlog[itemID] = true end
  fedAt = 0
end

-- The rows as last built, never building: for what the auction house ticker paints (the ITEMS
-- chip's count), which must not write the deal tables a Buy click reads (3c taint fix; review
-- 2026-11-06).
-- Whether the board's last build had only lowest prices for at least half the scan's items: the
-- server cut the full dump short, and the readout says so instead of a bare "deals 0". Reads the
-- last build only, never builds.
function GC.ForeverDeals.MostlyFloors()
  return cache.entries > 0 and cache.floorOnly * 2 >= cache.entries
end

function GC.ForeverDeals.Built()
  if not currentFold() then return {} end
  return cache.rows
end

-- `key`: a row's own name (KeyOf), whose version then is what answers, or an item, whose row does.
function GC.ForeverDeals.CeilingFor(key)
  if not currentFold() then return nil end
  local row = cache.byKey[key] or cache.byItem[key]
  if not row then return nil end
  local itemID = row.itemID
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  -- A row held to its sales takes what the account holds off them as the Check reads it, not as
  -- the board's build did: a buy a moment ago counts once it is in the bags or listed.
  local maxUnits = row.maxUnits
  if row.soldMax and GC.Holdings then maxUnits = GC.Holdings.Limit(row.soldMax, GC.Holdings.Of(itemID)) end
  -- The player's "Min discount %" (GC.SniperDecision.PlayerFilters) lowers the ceiling to that far
  -- under the price the row's discount is measured on, so the Check buys nothing nearer the market
  -- than the board would show. Not under a vendor price, whose profit is exact, and not a followed
  -- group's row: the board keeps both whatever the discount (GC.DealMath.FiltersAdmit).
  local ceiling = row.ceiling
  local minDiscount = GC.SniperDecision and GC.SniperDecision.PlayerFilters
    and select(2, GC.SniperDecision.PlayerFilters(settings)) or nil
  if minDiscount and row.forever ~= "vendor" and row.refSource ~= "group"
      and type(row.refUnit) == "number" and row.refUnit > 0 and type(ceiling) == "number" then
    -- Never under a copper: nil here would hand the item to retail's Check (UI/SniperFrame.lua's
    -- evaluateLive), and 0 is no ceiling the Check takes.
    ceiling = math.max(1, math.min(ceiling, math.floor(row.refUnit * (1 - minDiscount) + 1e-9)))
  end
  local out = { ceilingUnit = ceiling, kind = row.forever, exitUnit = row.refUnit,
    depositUnit = row.depositUnit, minimumProfit = GC.ForeverDeals.MinimumProfit(settings, row.board),
    maxUnits = maxUnits }
  -- A gear flip (Core/ForeverGearFlips.lua): the window's floor, the post, the usual price, and
  -- read now its 24-hour deposit (the vendor price the client gave this session, asking it nothing,
  -- else the row's, which such a price made) and whether a piece is held, so a buy a moment ago
  -- counts.
  if row.forever == "gearflip" and GC.ForeverGearFlips then
    local F = GC.ForeverGearFlips
    local vendor = F.ConfirmedVendorUnit(itemID, false)
    out.flip = { floorUnit = row.floorUnit, postUnit = row.postUnit, refUnit = row.refUnit,
      depositUnit = vendor and F.Deposit(vendor) or row.depositUnit, held = F.HeldNow(itemID) }
  end
  -- An item under what it sells for (ClickUp 1an60dzy9nt): the median the Check sells against,
  -- the version it was priced for (gear), its sales a day, which the room is worked out from, and
  -- what it is resold at where that is not the median's share (what is no gear).
  if row.item then
    out.resaleUnit = row.resaleUnit
    out.item, out.refUnit, out.version, out.perDay = true, row.refUnit, row.version, row.soldPerDay
  end
  return out
end

-- How many of the item's pieces in the bags are of a version that is not `version`, by their links.
local function otherVersions(itemID, version)
  local bags, gear = _G.C_Container, GC.ForeverGear
  if not (bags and bags.GetContainerNumSlots and bags.GetContainerItemInfo and gear and gear.BonusKey) then return 0 end
  local n = 0
  for bag = 0, _G.NUM_TOTAL_EQUIPPED_BAG_SLOTS or _G.NUM_BAG_SLOTS or 4 do
    local ok, slots = pcall(bags.GetContainerNumSlots, bag)
    for slot = 1, ok and type(slots) == "number" and slots or 0 do
      local got, info = pcall(bags.GetContainerItemInfo, bag, slot)
      if got and type(info) == "table" and info.itemID == itemID then
        local key = gear.BonusKey(info.hyperlink)
        if key ~= nil and key ~= version then n = n + (info.stackCount or 1) end
      end
    end
  end
  return n
end

-- How many more of an item the player should take from "Under market" rows (ClickUp 1an60dzy9nt):
-- half a day of its sales (GC.ForeverItemMarket.HeldCap), less what the bags hold and what such
-- rows bought this session (a purchase comes by mail, so the bags do not see it yet). Never under 0.
-- With `version` the sales are that version's, so what is held of it alone counts: a bag's piece whose
-- link names another version takes none of its room, and one whose link says nothing does.
function GC.ForeverDeals.Room(itemID, perDay, version)
  local IM = GC.ForeverItemMarket
  if not IM then return 0 end
  local held = 0
  local item = _G.C_Item
  local count = item and item.GetItemCount or _G.GetItemCount
  if type(count) == "function" then
    local ok, n = pcall(count, itemID)
    if ok and type(n) == "number" and n > 0 then held = n end
  end
  if held > 0 and version ~= nil then held = math.max(0, held - otherVersions(itemID, version)) end
  local room = IM.HeldCap(perDay) - held - (heldBought[version and itemID .. ":" .. version or itemID] or 0)
  return room > 0 and room or 0
end

-- A buy from the row that took `qty` units: the row stays with what is left, through every
-- rebuild from the same fold entry, and leaves the board once nothing is (as Drop). `deal`: the row
-- bought from, as the buy took it; without it, the item's row.
function GC.ForeverDeals.Bought(itemID, qty, deal)
  local from = cache.from
  local row = cache.byItem[itemID]
  if deal and deal.slot then row = cache.byKey[deal.slot] or deal end
  local key = row and GC.ForeverDeals.KeyOf(row) or itemID
  if row and row.item and type(qty) == "number" and qty > 0 then
    heldBought[key] = (heldBought[key] or 0) + qty
  end
  -- A live row's lot is bought: the row goes, and the next round puts it back if more are up at
  -- the price. The item's other versions stay.
  if live[key] then
    live[key] = nil
    unlist(key)
    found[key] = nil
    return
  end
  if key ~= itemID then return end
  if from == nil or row == nil or type(qty) ~= "number" or qty <= 0 then
    GC.ForeverDeals.Drop(itemID)
    return
  end
  local entry = entryOf(from, itemID)
  local prior = bought[itemID]
  local before = (prior and prior.at == from.at and prior.entry == entry) and prior.qty or 0
  bought[itemID] = { at = from.at, entry = entry, qty = before + qty }
  if qty >= row.qty then
    GC.ForeverDeals.Drop(itemID)
  else
    shrink(row, qty)
  end
end

-- `deal`: the row that leaves; without it, the item's row.
function GC.ForeverDeals.Drop(itemID, deal)
  local key = GC.ForeverDeals.KeyOf(deal and deal.slot and deal or cache.byItem[itemID] or { itemID = itemID })
  local l = live[key]
  if l then
    refused[key] = { unit = l.unit, at = time() }
    live[key] = nil
  end
  local from = cache.from
  if from == nil then return end
  dropped[itemID] = { at = from.at, entry = entryOf(from, itemID) }
  unlist(key)
  found[key] = nil
end

-- Whether a merchant buys the item, as the client says (GC.ForeverValue.MerchantBuys): a gear lot
-- under its vendor price makes a "Below vendor" row only then. False while the client cannot say;
-- the next round asks again. Without the answer (a spec's stub) every item is bought, as before.
local function merchantBuys(itemID)
  local value = GC.ForeverValue
  if not (value and value.MerchantBuys) then return true end
  return value.MerchantBuys(itemID) == true
end

-- Gear the browse between scans saw listed at `unit`, under the `vendor` price
-- (UI/SniperGearLoop_Camelot.lua). Answers "new" when the Items board took it as a row or its
-- price moved, "same" for the lot it already shows, nil when it makes no row: no scan to stand
-- on, under the minimum profit, the price a Check just found nothing at, or an item no merchant
-- buys, as the client says (GC.ForeverValue.MerchantBuys; while it cannot say, the next round asks
-- again).
-- `settled`: the round has read every key of the item and `unit` is its cheapest. Until then a
-- dearer key of an item already shown (another suffix, a later page) does not move its row.
function GC.ForeverDeals.Live(itemID, unit, qty, vendor, now, settled)
  if not currentFold() then return nil end
  local function count(n) return type(n) == "number" and n > 0 and n == math.floor(n) end
  if not (count(itemID) and count(unit) and count(qty) and count(vendor) and unit < vendor) then return nil end
  if not merchantBuys(itemID) then return nil end
  return liveTake(itemID, { unit = unit, qty = qty, vendor = vendor, sig = "v" .. vendor }, now, settled)
end

-- A key the gear loop saw far under what its own version sells for (ClickUp 1an60dzy9nt): `info`
-- is { ref = GC.ForeverItemMarket.Reference's answer, version = its bonus key, vendor = what a
-- vendor pays, for the deposit }. Answers as Live does.
function GC.ForeverDeals.LiveMarket(itemID, unit, qty, info, now, settled)
  if not currentFold() then return nil end
  local function count(n) return type(n) == "number" and n > 0 and n == math.floor(n) end
  if not (count(itemID) and count(unit) and count(qty) and type(info) == "table" and type(info.ref) == "table"
      and count(info.ref.ref) and count(info.ref.ceiling) and unit <= info.ref.ceiling) then
    return nil
  end
  local key = type(info.key) == "table" and info.key or {}
  return liveTake(itemID, { kind = "market", unit = unit, qty = qty, ref = info.ref, version = info.version,
    vendor = info.vendor, keyLevel = key.itemLevel, keySuffix = key.itemSuffix,
    sig = "m" .. info.ref.ref .. ":" .. tostring(info.version) }, now, settled)
end

-- A gear flip sighting (Core/ForeverGearFlips.lua's Sighting, with the key it was seen under) at
-- `unit` as a live row's sighting, or nil when its figures are not whole or the lot is outside the
-- window.
-- The deposit is one of the figures checked and part of the signature: never 0 (a vendor price
-- nobody knows makes no sighting, Core/ForeverGearFlips.lua), and a vendor price learnt since makes a
-- new row.
local function gearFlipAnswer(unit, qty, info)
  local function count(n) return type(n) == "number" and n > 0 and n == math.floor(n) end
  if not (count(unit) and count(qty) and type(info) == "table" and count(info.usual) and count(info.buy)
      and count(info.floor) and count(info.post) and count(info.deposit)
      and unit >= info.floor and unit <= info.buy) then
    return nil
  end
  local key = type(info.key) == "table" and info.key or {}
  return { kind = "gearflip", unit = unit, qty = qty, usual = info.usual, buy = info.buy, floor = info.floor,
    post = info.post, deposit = info.deposit, holdDays = info.holdDays, keyLevel = key.itemLevel,
    keySuffix = key.itemSuffix, sig = "g" .. info.post .. ":" .. info.buy .. ":" .. info.deposit }
end

-- A key the gear loop saw in the window of goldcap.gg's gear flips (Core/ForeverGearFlips.lua):
-- `info` is Sighting's answer with the key, { itemLevel, itemSuffix }. Answers as Live does.
function GC.ForeverDeals.LiveGearFlip(itemID, unit, qty, info, now, settled)
  if not currentFold() then return nil end
  local answer = gearFlipAnswer(unit, qty, info)
  if not answer then return nil end
  return liveTake(itemID, answer, now, settled)
end

-- A round read every key: of the item's sightings -- { unit, qty, vendor } under a vendor price,
-- { kind = "market", unit, qty, info } under its version's median (LiveMarket's `info`),
-- { kind = "gearflip", unit, qty, info } in the window of the gear flips (LiveGearFlip's) -- the
-- one whose row makes the most is the item's row, whatever showed before; when that is a version's,
-- every other version with a row has its own beside it, at the price that makes the most. A lot a
-- Check just found gone stands aside for the next. Answers as Live does, "new" when any row is, and
-- the new rows.
function GC.ForeverDeals.LiveBest(itemID, sightings, now)
  now = now or time()
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  local admit = { minimumProfitCopper = GC.ForeverDeals.MinimumProfit(settings, "items"), watchPins = settings.watchPins,
    kinds = (kindsNow()), kindOf = realKindOf }
  local picks, below = {}, {} -- name -> { answer, profit }, and the sightings the minimum turned away
  local best, bestProfit
  for _, s in ipairs(type(sightings) == "table" and sightings or {}) do
    local answer
    if s.kind == "market" then
      local key = type(s.info) == "table" and type(s.info.key) == "table" and s.info.key or {}
      answer = type(s.info) == "table" and type(s.info.ref) == "table" and { kind = "market", unit = s.unit, qty = s.qty,
        ref = s.info.ref, version = s.info.version, vendor = s.info.vendor, keyLevel = key.itemLevel,
        keySuffix = key.itemSuffix, sig = "m" .. tostring(s.info.ref.ref) .. ":" .. tostring(s.info.version) } or nil
    elseif s.kind == "gearflip" then
      answer = gearFlipAnswer(s.unit, s.qty, s.info)
    elseif type(s.vendor) == "number" and type(s.unit) == "number" and s.unit < s.vendor and merchantBuys(itemID) then
      answer = { unit = s.unit, qty = s.qty, vendor = s.vendor, sig = "v" .. s.vendor }
    end
    local name = answer and rowKey(itemID, answer)
    if answer and not wasRefused(name, answer.unit, now) then
      local row, under = GC.ForeverDeals._LiveRow(itemID, answer, admit)
      if row then
        local pick = picks[name]
        if not pick or row.profit > pick.profit then picks[name] = { answer = answer, profit = row.profit } end
        if not bestProfit or row.profit > bestProfit then best, bestProfit = name, row.profit end
      end
      if under and not below[name] then below[name] = answer end
    end
  end
  if not currentFold() then return nil end
  -- The round read every key: a version it made no row of is off the board, and no sighting of the item
  -- but this round's is under the minimum any more.
  if best == itemID then picks = { [itemID] = picks[itemID] } else picks[itemID] = nil end
  for key, l in pairs(live) do
    if l.itemID == itemID and key ~= itemID and not picks[key] then
      live[key] = nil
      unlist(key)
      found[key] = nil
    end
  end
  for key, l in pairs(liveUnder) do
    if l.itemID == itemID then liveUnder[key] = nil end
  end
  for key, answer in pairs(below) do
    -- Beside a row that is the item's alone, or for the item beside its versions: not shown either way.
    if not picks[key] and best ~= itemID and not (best and key == itemID) then liveTake(itemID, answer, now, true) end
  end
  local answer, fresh = nil, {}
  for _, pick in pairs(picks) do
    local took, row = liveTake(itemID, pick.answer, now, true)
    if took == "new" then fresh[#fresh + 1] = row end
    answer = (took == "new" or answer == "new") and "new" or took or answer
  end
  return answer, fresh
end

-- A round read all gear: a live row of an item not in `seen` (item id -> anything) is of a lot
-- that is gone. Answers how many rows left the board.
function GC.ForeverDeals.LiveKeep(seen)
  local gone = 0
  for key, l in pairs(liveUnder) do
    if not (type(seen) == "table" and seen[l.itemID]) then liveUnder[key] = nil end
  end
  for key, l in pairs(live) do
    if not (type(seen) == "table" and seen[l.itemID]) then
      live[key] = nil
      if cache.byKey[key] and cache.byKey[key].live then
        unlist(key)
        found[key] = nil
        gone = gone + 1
      end
    end
  end
  return gone
end

-- How many items `board` ("commodities" or "items") would show but for its minimum, and that
-- minimum (ClickUp 1an60e0029v: 40s for gear emptied COMMODITIES with not a word why, 2026-12-01).
-- Counted by item, from the last build and the patches since, so a patch never moves the figure a
-- build would not; ITEMS counts the live sightings the minimum turned away too, since nearly every
-- ITEMS row is live. An item with a row on either board is not counted, and neither is one past
-- ROW_CAP or a pin (a pin always has its row). Reads the last build, never builds. 0 without a scan.
-- With `from`, only the items that make that much: the ones a minimum of `from` would show.
function GC.ForeverDeals.UnderMinimum(boardName, from)
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper
  local minimum = GC.ForeverDeals.MinimumProfit(settings, boardName)
  if not (currentFold() and cache.under) then return 0, minimum end
  from = from or 0
  local sightings = boardName == "items" and liveUnder or {}
  local under = cache.under[boardName]
  local n, counted = 0, {}
  for key, l in pairs(sightings) do
    -- A version beside the item's others is a row of its own.
    local up = key == l.itemID and cache.byItem[key] or cache.byKey[key]
    if not up and l.under >= from then
      n = n + 1
      counted[l.itemID] = true
    end
  end
  for itemID, most in pairs(under) do
    if not counted[itemID] and not cache.byItem[itemID] and most >= from then n = n + 1 end
  end
  return n, minimum
end

-- The minimum to bring `boardName` down to so that it shows something its own minimum keeps off now:
-- C.LOWER_MINIMUM's, else the built-in one; nil when neither would show anything.
function GC.ForeverDeals.LowerMinimum(boardName)
  local _, minimum = GC.ForeverDeals.UnderMinimum(boardName)
  local lower = C.LOWER_MINIMUM[boardName]
  if lower and lower < minimum and GC.ForeverDeals.UnderMinimum(boardName, lower) > 0 then return lower end
  local least = C.MIN_PROFIT_COPPER
  if least < minimum and GC.ForeverDeals.UnderMinimum(boardName, least) > 0 then return least end
  return nil
end

-- Whether the board shows a row of the item, of either kind. Reads the last build, never builds.
function GC.ForeverDeals.Listed(itemID)
  return cache.byItem[itemID] ~= nil
end

-- The live row of that name (KeyOf), or of an item, while the board shows one.
function GC.ForeverDeals.LiveRow(key)
  local row = cache.byKey[key] or cache.byItem[key]
  return row and row.live and row or nil
end

-- Decision 5 of plan 3c (controller ruling 2026-09-26). Wraps GC.SniperDecision.BuyLimits with
-- the Forever-specific carve-out: a small per-buy share leaves nothing to buy at low level.
-- At 5% (WIDE_FROM_CAPITAL_SHARE) or above, a "vendor" row (its profit locked in by the vendor price the
-- live Check re-reads) gets half the wallet, and a "market" row a quarter (owner, 2026-11-06),
-- or the player's own share where that is the larger. Only 5% itself, then the default, used to
-- qualify, so a player who RAISED the share to 10% got 10%, less than the default gave (review,
-- 2026-11-06). A player who went under it keeps their own value. Max units per buy (maxQuantity) is
-- untouched for both kinds. A "gearflip" row, the same way, may spend the whole wallet. The
-- player's "Max gold per buy" (`cap`) still holds over the wider share: it is a sum of gold, which
-- no share of the wallet raises.
function GC.ForeverDeals.BuyLimits(config, walletCopper, kind)
  local limits = GC.SniperDecision.BuyLimits(config, walletCopper)
  if not limits then return nil end
  local wide = kind == "vendor" and C.VENDOR_CAPITAL_SHARE or kind == "market" and C.MARKET_CAPITAL_SHARE
    or kind == "gearflip" and C.GEARFLIP_CAPITAL_SHARE or nil
  if wide and limits.share >= C.WIDE_FROM_CAPITAL_SHARE and wide > limits.share then
    local budget = math.floor(walletCopper * wide)
    local capBinds = limits.cap ~= nil and limits.cap < budget
    return { maxQuantity = limits.maxQuantity, budget = capBinds and limits.cap or budget, share = wide,
      cap = limits.cap, capped = capBinds or nil }
  end
  return limits
end
