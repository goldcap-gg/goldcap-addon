local _, GC = ...

-- WoW: Forever's "where should this go" arithmetic: what a vendor pays, what the auction house
-- deposit is, and the verdict the tooltip prints. Pure except for the two client reads, both
-- guarded.
GC.ForeverValue = GC.ForeverValue or {}

-- What the player keeps of an auction house sale: the 5% cut, the same factor Core/DealMath.lua
-- and Core/Trigger.lua apply.
local KEEP = 0.95
GC.ForeverValue.KEEP = KEEP

-- The client forgets. On WoW: Forever (owner's client, 2026-11-10, a probe of 56 board builds from
-- one unchanged scan) C_Item.GetItemInfo answered for an item at one build and not at the next,
-- five seconds on: the items with a quality went 138 to 184 and back, the Deals board's rows 2 to
-- 8 and back, and 2,740 of 4,710 items had none whenever they were asked. So the last answer is
-- kept with the account (GoldCapDB.foreverItemInfo, [itemID] = sellPrice * 8 + quality) and stands
-- in while the client has none.
--
-- ...and read first. Asking again cost more than the answer is worth: the board asked the client
-- about every item of the scan, 5,800, at every build, every five seconds after a scan, and the
-- client loaded again every item it had dropped since, ~3,800 GET_ITEM_INFO_RECEIVED a build, with
-- two or three frames of 130-200 ms after each one, the camera stuttering (owner's client,
-- 2026-11-13, diag/deals-stutter-probe). The client is asked only about an item with no kept
-- answer, and not at all when the caller says `ask == false` (the board's build, which asks a
-- bounded number itself).
--
-- A kept answer is not the item's for good: a hotfix may reprice an item at a vendor with the game
-- version unchanged. Maker's Spark (273128) was kept at 2g50s on 1.60.1 while the client and a
-- merchant paid 50s, and DEALS listed it "Below vendor" at 60s (a player and the owner,
-- 2026-12-08). So once a session the kept answer is read against the client's own, for free
-- whenever the client holds the item (C_Item.IsItemDataCachedByID, no request), and the client's
-- wins. A buy waits for that (ConfirmedVendorUnit): the kept answer alone never makes one.
--
-- Kept per game version (GoldCapDB.foreverItemInfoVersion, GetBuildInfo's first answer): a patch
-- may reprice an item at a vendor. Answers kept before the version was stamped are this version's.
local versionChecked = false
local function keptAnswers()
  local db = GC.db
  if type(db) ~= "table" then return nil end
  if not versionChecked then
    versionChecked = true
    local version = type(_G.GetBuildInfo) == "function" and (_G.GetBuildInfo()) or nil
    if type(version) == "string" then
      if db.foreverItemInfoVersion ~= nil and db.foreverItemInfoVersion ~= version then db.foreverItemInfo = nil end
      db.foreverItemInfoVersion = version
    end
  end
  return type(db.foreverItemInfo) == "table" and db.foreverItemInfo or nil
end

-- The items whose answer the client gave this session (true), and those it held and still gave none
-- for (false): each is read for free once a session, not at every board build. Not saved.
local compared = {}

-- Whether the client holds the item, asking nothing. A client without the call holds nothing.
local function holds(itemID)
  local item = _G.C_Item
  if type(item) ~= "table" or type(item.IsItemDataCachedByID) ~= "function" then return false end
  local ok, cached = pcall(item.IsItemDataCachedByID, itemID)
  return ok and cached == true
end

-- The client's own answer, kept in place of any earlier one. For an item the client does not hold,
-- the call is a request: it answers nothing now and GET_ITEM_INFO_RECEIVED follows.
local function clientInfo(itemID, answers)
  local item = _G.C_Item
  if type(item) ~= "table" or type(item.GetItemInfo) ~= "function" then return nil end
  local ok, _, _, quality, _, _, _, _, _, _, _, sellPrice = pcall(item.GetItemInfo, itemID)
  if ok and type(quality) == "number" and quality >= 0 and quality < 8 then
    sellPrice = type(sellPrice) == "number" and sellPrice > 0 and math.floor(sellPrice) or 0
    compared[itemID] = true
    if GC.db then
      GC.db.foreverItemInfo = answers or {}
      GC.db.foreverItemInfo[itemID] = sellPrice * 8 + quality
    end
    return quality, sellPrice
  end
  if ok and type(sellPrice) == "number" and sellPrice > 0 then return nil, sellPrice end
  return nil
end

-- `confirm`: a kept answer the client has not given this session is asked for too, unless
-- `ask == false` (ConfirmedVendorUnit).
local function itemInfo(itemID, ask, confirm)
  if type(itemID) ~= "number" then return nil end
  local answers = keptAnswers()
  local kept = answers and answers[itemID]
  if type(kept) == "number" then
    local held = compared[itemID] == nil and holds(itemID)
    if held or (confirm and ask ~= false and compared[itemID] ~= true) then
      local quality, sellPrice = clientInfo(itemID, answers)
      if quality then return quality, sellPrice end
      if held then compared[itemID] = false end
    end
    return kept % 8, math.floor(kept / 8)
  end
  if ask == false then return nil end
  return clientInfo(itemID, answers)
end

-- Whether an answer about the item is kept: its vendor price (none at all included) and quality
-- are known without asking the client.
function GC.ForeverValue.Known(itemID)
  local answers = keptAnswers()
  return answers ~= nil and type(answers[itemID]) == "number"
end

-- Items no merchant buys though the client answers a sell price for them (Data/ForeverNoVendor.lua,
-- the game's own NO_VENDOR_VALUE flag; for what that list cannot see, the client's own answer,
-- MerchantBuys below). Blinding Powder answers 125 and a merchant refuses it: the "Below vendor"
-- board offered stacks of it under 1s25 that nobody could sell back (a player and the owner,
-- 2026-12-05). Filtered here, where the price is read, and not in the kept answers: those were
-- already saved with 125, and an item without one would be asked about again at every build.
-- Retail loads neither file, and nothing there changes.
local noVendor
local function listed(itemID)
  if not noVendor then
    noVendor = {}
    local data = GC.ForeverNoVendor
    if type(data) == "table" and type(data.ids) == "table" then
      for _, id in ipairs(data.ids) do noVendor[id] = true end
    end
  end
  return noVendor[itemID] == true
end

-- What the client said this session of whether a merchant buys an item (MerchantBuys): true or
-- false, once it could say. Not saved.
local merchantBuys = {}

-- Items MerchantBuys could not answer for because the client did not hold them: it asked the client
-- to load them, and reads the answer the moment one arrives (GC.ForeverValue.OnItemInfo), while the
-- client holds it. The client forgets an item within seconds (the top of this file), so a read at
-- the next build could find it gone again, and the item would never make its row.
local merchantWaits = {}

local function vendorRefuses(itemID)
  return listed(itemID) or merchantBuys[itemID] == false
end

--- Whether a merchant buys the item: false for one the list names, else the client's own answer
--- (Core/ForeverNoVendorClient.lua, WoW: Forever only: a tooltip read, once a session an item), nil
--- while the client cannot say. Read only for an item about to make a "Below vendor" row, never for
--- every item a board reads. Once it says no, VendorUnit and ConfirmedVendorUnit have no price for
--- the item for the rest of the session. Without the client's reader (retail) only the list answers.
function GC.ForeverValue.MerchantBuys(itemID)
  if type(itemID) ~= "number" then return nil end
  if listed(itemID) then return false end
  local known = merchantBuys[itemID]
  if known ~= nil then return known end
  local client = GC.ForeverNoVendorClient
  if type(client) ~= "table" or type(client.Buys) ~= "function" then return true end
  local buys = client.Buys(itemID)
  if buys ~= nil then merchantBuys[itemID] = buys else merchantWaits[itemID] = true end
  return buys
end

--- GET_ITEM_INFO_RECEIVED, through GC.ForeverDeals.OnItemInfo: an item MerchantBuys waits for is
--- read now, asking the client nothing more. True when that gave its answer, so the board builds
--- the item again.
function GC.ForeverValue.OnItemInfo(itemID)
  if not merchantWaits[itemID] then return false end
  local client, buys = GC.ForeverNoVendorClient, nil
  if type(client) == "table" and type(client.Buys) == "function" then buys = client.Buys(itemID, false) end
  if buys == nil then return false end
  merchantWaits[itemID] = nil
  merchantBuys[itemID] = buys
  return true
end

local function vendorPrice(itemID, sellPrice)
  if type(sellPrice) == "number" and sellPrice > 0 and not vendorRefuses(itemID) then return sellPrice end
  return nil
end

-- `ask` (optional): false never asks the client: a kept answer, read against the client's own
-- while it holds the item, or nil.
function GC.ForeverValue.VendorUnit(itemID, ask)
  local _, sellPrice = itemInfo(itemID, ask)
  return vendorPrice(itemID, sellPrice)
end

-- What a vendor pays for one, for a buy: only once the client has given its own answer this
-- session, never on a kept answer alone. Until then the client is asked (for an item it does not
-- hold, a request: a caller with a budget passes `ask == false` past it) and the price is nil.
-- The second answer says whether the client has answered: true with no price is an item no
-- merchant buys, which is not waited for.
function GC.ForeverValue.ConfirmedVendorUnit(itemID, ask)
  local _, sellPrice = itemInfo(itemID, ask, true)
  if compared[itemID] ~= true then return nil, false end
  return vendorPrice(itemID, sellPrice), true
end

-- The item's quality (0 poor, 1 common, ...) from the same C_Item.GetItemInfo answer VendorUnit
-- reads, so an item with a vendor price has a quality too. nil while the client has not loaded it.
function GC.ForeverValue.Quality(itemID, ask)
  return (itemInfo(itemID, ask))
end

-- The item's quality without a request of any kind, for the boards' lowest-quality filter: the kept
-- answer, read as it is (no version stamp: retail keeps no such table and must not grow one), else
-- the client's own, only while it already holds the item. nil when neither knows.
function GC.ForeverValue.CachedQuality(itemID)
  if type(itemID) ~= "number" then return nil end
  local kept = type(GC.db) == "table" and type(GC.db.foreverItemInfo) == "table" and GC.db.foreverItemInfo[itemID]
  if type(kept) == "number" then return kept % 8 end
  local item = _G.C_Item
  if type(item) ~= "table" or type(item.IsItemDataCachedByID) ~= "function"
      or type(item.GetItemQualityByID) ~= "function" then
    return nil
  end
  local ok, cached = pcall(item.IsItemDataCachedByID, itemID)
  if not (ok and cached) then return nil end
  local read, quality = pcall(item.GetItemQualityByID, itemID)
  return read and type(quality) == "number" and quality or nil
end

-- One unit's deposit for a commodity, as the client quotes it from the item alone
-- (C_AuctionHouse.CalculateCommodityDeposit): the caller has already been told the item IS a
-- commodity. nil when the client does not answer.
function GC.ForeverValue.CommodityDepositUnit(itemID)
  local ok, deposit = pcall(GC.Flips.CommodityDeposit, itemID, 1)
  if ok and type(deposit) == "number" and deposit >= 0 then return deposit end
  return nil
end

-- The client's deposit quotes, per item and "duration:quantity", for this session. The client
-- forgets these as it forgets an item's own figures (itemInfo above): on the owner's client
-- (2026-11-10), from one scan and with every other answer steady, it quoted 45 of 53 asks at one
-- board build and 5 of 28 at the next, and the board's commodity rows went 8, 0, 8, 0. The last
-- quote the client gave stands in when it gives none. Not saved: a patch may change the rule. The
-- Post and Buy clicks ask the client themselves (Core/Flips.lua) and never read this.
local depositQuotes = {}

-- The deposit for one post of `quantity` units of a commodity, as the client quotes it. On WoW:
-- Forever a post pays at least 1s whatever its size, and about a fifth of the vendor price a unit
-- above that (owner's client, 2026-11-07: Linen Cloth 1s for 1 unit, 1s for 10, 2s for 100), so
-- the 1-unit quote is a post's floor, never a unit's share of a bigger one. nil when the client
-- does not answer.
function GC.ForeverValue.CommodityDeposit(itemID, quantity)
  -- The duration Core/Flips.lua's CommodityDeposit will quote at, for the key alone.
  local duration = GC.GroupRules and GC.GroupRules.durationByItem and GC.GroupRules.durationByItem[itemID]
  if duration ~= 1 and duration ~= 2 and duration ~= 3 then duration = GC.Flips.PostDurationIndex() end
  local key = duration .. ":" .. tostring(quantity)
  local ok, deposit = pcall(GC.Flips.CommodityDeposit, itemID, quantity)
  if ok and type(deposit) == "number" and deposit >= 0 then
    local quotes = depositQuotes[itemID]
    if not quotes then quotes = {}; depositQuotes[itemID] = quotes end
    quotes[key] = deposit
    return deposit
  end
  return depositQuotes[itemID] and depositQuotes[itemID][key] or nil
end

-- The tooltip's deposit: only for an item the Sell tab has seen is a commodity
-- (GC.db.commodityByItem, learned at the auction house). An item needs an ItemLocation the
-- tooltip does not reliably carry, so it gets nil and its verdict says the deposit is not counted.
-- A unit's share of the deposit for one post of the units the player holds: a post pays its floor
-- once (CommodityDeposit above), so a stack's units carry a fraction of what a single unit posted
-- alone would. With none held, or no count to read, the 1-unit quote, as before.
function GC.ForeverValue.DepositUnit(itemID)
  local known = GC.db and GC.db.commodityByItem and GC.db.commodityByItem[itemID]
  if known ~= true then return nil end
  local count = _G.C_Item and _G.C_Item.GetItemCount
  local ok, held = pcall(function() return count(itemID) end)
  if ok and type(held) == "number" and held > 1 then
    local deposit = GC.ForeverValue.CommodityDeposit(itemID, held)
    if deposit then return deposit / held end
  end
  return GC.ForeverValue.CommodityDepositUnit(itemID)
end

-- `perDay` (optional): the units a day the house sells of the item (GC.Data.ForeverSales). A slow
-- seller's post comes back unsold several times for each time it sells, so its gain is held to
-- that many deposits, as the Sell tab's queue holds it (Core/PostQueue.lua's below_deposit): the
-- tooltip must not say "Sell it on the AH" of a post the queue holds back.
function GC.ForeverValue.Verdict(ahUnit, vendorUnit, depositUnit, gear, perDay)
  if type(ahUnit) ~= "number" or ahUnit <= 0 then return nil end
  local vendor = (type(vendorUnit) == "number" and vendorUnit > 0) and vendorUnit or 0
  local gain = math.floor(ahUnit * KEEP) - vendor
  if gain <= 0 then
    -- Gear's figure is its cheapest version's; the one in the bags may be worth more.
    if vendor == 0 or gear then return nil end
    return "vendor"
  end
  if type(depositUnit) ~= "number" then return "ah_nodeposit" end
  -- The deposit is lost when the lot does not sell; a gain that does not cover it is a bet
  -- the vendor never asks the player to make.
  local unsoldX2 = GC.PostQueue and GC.PostQueue.UnsoldPerSaleX2 and GC.PostQueue.UnsoldPerSaleX2(perDay) or 2
  if gain * 2 <= depositUnit * unsoldX2 then return "deposit" end
  return "ah"
end

-- What the tooltip may say about selling now or waiting (a player's ask, 30.11.2026), from the
-- cheapest lot up and what the item sold for lately: GC.Data.ForeverSales' median, the lowest of
-- the site's week, last-day and last-6-hours medians. Measured on 30.11.2026 over the hourly books
-- of 24 markets, 6 to 28.11:
--   * with the cheapest lot at 95% of that price or more, a day later it was still there 71 to 82%
--     of the time, at a median 0.99 to 1.00 of today's: waiting gets nothing, so "now";
--   * 10% or more under it, no rule brought the price back 7 times in 10 (the best, items selling
--     20 or more a day, 68%; a dip already 6 hours old, 38%), so the tooltip says how far under
--     and forecasts nothing;
--   * under 5 sold a day, a dip came back 15 to 34% of the time: neither line holds, so nothing;
--   * gear: the sales median pools every version of a piece, so a "dip" is mostly a cheaper
--     version always on the shelf: nothing.
-- nil: say nothing; { kind = "now" }; { kind = "under", pct = whole percent under }.
local TIMING_MIN_PER_DAY = 5
local TIMING_NOW_SHARE = 0.95
local TIMING_UNDER_PCT = 10

function GC.ForeverValue.SellTiming(cheapest, usual, perDay, gear)
  if gear then return nil end
  if type(cheapest) ~= "number" or cheapest <= 0 or type(usual) ~= "number" or usual <= 0 then return nil end
  if type(perDay) ~= "number" or perDay < TIMING_MIN_PER_DAY then return nil end
  if cheapest >= usual * TIMING_NOW_SHARE then return { kind = "now" } end
  -- Whole copper times 100 first: (1 - 900 / 1000) * 100 is 9.999... in floating point.
  local under = math.floor((usual - cheapest) * 100 / usual)
  if under >= TIMING_UNDER_PCT then return { kind = "under", pct = under } end
  return nil
end

-- The bags GoldCap counts: Services/Sell/Bags.lua's SELL_BAGS (bag 5 is the reagent bag; a bag the
-- client does not have reports no slots).
GC.ForeverValue.BAGS = { 0, 1, 2, 3, 4, 5 }

-- What `units` of an item fetch: at a vendor (`vendorUnit` a unit, nil or 0 when no merchant buys
-- it) and on the auction house after its cut (`mv`, its AH value, a unit). A `bound` stack only a
-- vendor takes. Answers the vendor's total (0 for none) and the auction house's, nil when it has
-- no price for the item or the stack is bound. The bags' totals below and the farm session
-- (Core/ForeverFarm.lua) price a stack through here alone.
-- The auction house's cut a stack is priced after, in percent (WoW: Forever's FARM tab says it).
function GC.ForeverValue.CutPercent() return math.floor((1 - KEEP) * 100 + 0.5) end

function GC.ForeverValue.StackValue(units, vendorUnit, mv, bound)
  local vendorTotal = (type(vendorUnit) == "number" and vendorUnit > 0) and vendorUnit * units or 0
  if bound or type(mv) ~= "number" or mv <= 0 then return vendorTotal, nil end
  return vendorTotal, math.floor(mv * KEEP) * units
end

-- vendor/ah/priced/unpriced: /gc bags and the scan's chat line. best: each stack at the better of
-- a vendor and the AH after its cut -- Road to 40's "bags" (Core/ForeverRoad.lua); a soulbound
-- stack counts at a vendor only. gain/gainItems: what the AH adds over a vendor, where both pay.
function GC.ForeverValue.BagTotals(driver, valueFor, vendorFor)
  local t = { vendor = 0, ah = 0, priced = 0, unpriced = 0, best = 0, gain = 0, gainItems = 0 }
  local gainSeen = {}
  for _, bag in ipairs(GC.ForeverValue.BAGS) do
    for slot = 1, driver.numSlots(bag) or 0 do
      local info = driver.itemInfo(bag, slot)
      local id, n = info and info.itemID, info and info.stackCount
      if type(id) == "number" and type(n) == "number" and n > 0 then
        local vendor = not info.hasNoValue and vendorFor(id) or nil
        local value = not info.isBound and valueFor(id) or nil
        local vendorTotal, ahTotal = GC.ForeverValue.StackValue(n, vendor,
          type(value) == "table" and value.mv or nil, info.isBound)
        t.vendor = t.vendor + vendorTotal
        if not info.isBound then
          if ahTotal then
            t.ah = t.ah + ahTotal
            t.priced = t.priced + 1
          else
            t.unpriced = t.unpriced + 1
          end
        end
        ahTotal = ahTotal or 0
        t.best = t.best + math.max(vendorTotal, ahTotal)
        if vendorTotal > 0 and ahTotal > vendorTotal then
          t.gain = t.gain + (ahTotal - vendorTotal)
          if not gainSeen[id] then
            gainSeen[id] = true
            t.gainItems = t.gainItems + 1
          end
        end
      end
    end
  end
  return t
end

local function realBags()
  local c = _G.C_Container
  return {
    numSlots = function(bag)
      local ok, n = pcall(c.GetContainerNumSlots, bag)
      return ok and tonumber(n) or 0
    end,
    itemInfo = function(bag, slot)
      local ok, info = pcall(c.GetContainerItemInfo, bag, slot)
      return ok and type(info) == "table" and info or nil
    end,
  }
end

-- The client's own bags, priced the way the tooltip prices them. `valueFor` (optional) answers an
-- item's value table, as GC.Data.GetItemValue does when it is left out: the vendor note
-- (UI/MerchantNote.lua) hands in the tooltip's own figure, which on retail is an imported realm
-- item's region price rather than its realm median.
function GC.ForeverValue.RealBagTotals(valueFor)
  return GC.ForeverValue.BagTotals(realBags(), valueFor or GC.Data.GetItemValue, GC.ForeverValue.VendorUnit)
end

-- "your bags: X at a vendor, Y on the AH" (spec §3 Bag value), in chat: after every saved scan
-- and on /gc bags. The way to post the AH half is the Sell tab's POST queue, which in Forever
-- holds back anything a vendor pays more for (GC.Sell._QueueOpts).
--
-- `said`, when given (the scan's summary passes it), is the session's record of what chat already
-- has: the bags line is skipped while it reads the same as last time, and the POST hint prints
-- once. Without it (`/gc bags`) everything prints.
function GC.ForeverValue.PrintBags(driver, said)
  local t = driver and GC.ForeverValue.BagTotals(driver, GC.Data.GetItemValue, GC.ForeverValue.VendorUnit)
    or GC.ForeverValue.RealBagTotals()
  local line, hint
  if t.priced > 0 then
    line = GC.L["Your bags: %s at a vendor, %s on the AH after its cut"]:format(
      GC.Util.CoinText(t.vendor), GC.Util.CoinText(t.ah))
    hint = GC.L["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."]
  else
    line = GC.L["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."]
      :format(GC.Util.CoinText(t.vendor))
  end
  if not said or said.bags ~= line then GC.Print(line) end
  if said then said.bags = line end
  if hint and not (said and said.postHint) then
    GC.Print(hint)
    if said then said.postHint = true end
  end
  return t
end
