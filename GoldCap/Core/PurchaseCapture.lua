local _, GC = ...

GC.PurchaseCapture = {}

local api
local contextFn
local attemptNumber = 0
local sessionStartedAt = 0
local hooksInstalled = false
local commodityAttempt
-- Whether the client's one commodity purchase on the server is now somebody else's: the last
-- StartCommoditiesPurchase was made by Blizzard's own buy window or another addon, not by the
-- Deals window or the BUY tab. A Start replaces whatever purchase was there before, so until one
-- of ours starts again every quote that comes answers theirs (GC.PurchaseCapture.SessionIsForeign).
local foreignSession = false
local itemResults = {}
local itemAttempts = {}

local MAX_EXACT = 9007199254740991

local function isExactInteger(value)
  return type(value) == "number" and value == value and value ~= math.huge
    and value ~= -math.huge and value == math.floor(value) and value >= 0 and value <= MAX_EXACT
end

local function isPositiveInteger(value)
  return isExactInteger(value) and value > 0
end

local function currentTime()
  return api and api.time and api.time() or 0
end

local function currentContext()
  return contextFn and contextFn() or nil
end

local function nextAttemptID()
  attemptNumber = attemptNumber + 1
  local context = currentContext()
  local character = context and context.char or "unknown"
  return ("normal-ah:%s:%s:%d"):format(character, tostring(sessionStartedAt), attemptNumber)
end

local function recordPending(attempt, reason)
  if not attempt or not isPositiveInteger(attempt.itemID) then
    return
  end
  local context = attempt.context or currentContext()
  GC.Acquisitions.RecordPending({
    itemID = attempt.itemID,
    positionKey = attempt.positionKey,
    quantity = attempt.quantity,
    completedAt = currentTime(),
    character = context and context.char or nil,
    region = context and context.region or nil,
    reason = reason,
    evidenceKey = attempt.attemptID,
  })
end

local function recordExact(attempt)
  local context = attempt.context or currentContext()
  GC.Acquisitions.Record({
    source = "auction_house",
    itemID = attempt.itemID,
    positionKey = attempt.positionKey,
    quantity = attempt.quantity,
    total = attempt.finalTotal,
    acquiredAt = currentTime(),
    character = context and context.char or nil,
    region = context and context.region or nil,
    evidenceKey = attempt.attemptID,
  })
end

-- A purchase that succeeded is on its way to the mailbox, where retail delivers every one: BUY and
-- the craft queue count it as held from now on (Core/MailStock.lua, retail only).
local function toMailbox(attempt)
  if not GC.MailStock then return end
  local context = attempt.context or currentContext()
  GC.MailStock.Bought(context and context.char, attempt.itemID, attempt.quantity)
end

local function hasCompleteItemIdentity(itemKey)
  return type(itemKey) == "table" and isPositiveInteger(itemKey.itemID)
    and isExactInteger(itemKey.itemLevel) and isExactInteger(itemKey.itemSuffix)
    and isExactInteger(itemKey.battlePetSpeciesID)
end

-- Both windows that can start a commodity purchase of their own are asked. Each records its own
-- purchase exactly (the Sniper through the ledger, the BUY tab as a `goldcap_buy` acquisition),
-- so a capture here would be the same gold counted twice in the Sell tab's cost basis.
local function ownsCommodity(itemID, quantity)
  if GC.Sniper and GC.Sniper.OwnsCommodityPurchase
      and GC.Sniper.OwnsCommodityPurchase(itemID, quantity) then return true end
  return (GC.Buy and GC.Buy.OwnsCommodityPurchase
    and GC.Buy.OwnsCommodityPurchase(itemID, quantity)) or false
end

-- Both windows that bid on a lot of their own are asked, for the same reason (BUY 2.0 week 2).
local function ownsAuction(auctionID)
  if GC.Sniper and GC.Sniper.OwnsAuctionPurchase and GC.Sniper.OwnsAuctionPurchase(auctionID) then return true end
  return (GC.Buy and GC.Buy.OwnsAuctionPurchase and GC.Buy.OwnsAuctionPurchase(auctionID)) or false
end

local function onCommodityStart(itemID, quantity)
  if ownsCommodity(itemID, quantity) then
    commodityAttempt = nil
    foreignSession = false
    return
  end
  foreignSession = true
  if not isPositiveInteger(itemID) or not isPositiveInteger(quantity) then
    return
  end
  local attempt = {
    attemptID = nextAttemptID(), itemID = itemID, quantity = quantity,
    positionKey = GC.Acquisitions.PositionKey(itemID, nil, true),
    startedAt = currentTime(), context = currentContext(), confirmed = false,
  }
  commodityAttempt = attempt
  if api.after then
    api.after(15, function()
      if commodityAttempt and commodityAttempt.attemptID == attempt.attemptID then commodityAttempt = nil end
    end)
  end
end

local function onCommodityConfirm(itemID, quantity)
  if ownsCommodity(itemID, quantity) then
    commodityAttempt = nil
    return
  end
  local attempt = commodityAttempt
  if not attempt then return end
  if attempt.itemID ~= itemID or attempt.quantity ~= quantity then
    commodityAttempt = nil
    return
  end
  attempt.confirmed = true
end

local function onPlaceBid(auctionID, total)
  -- Every bid, whoever made it, first: an ItemNotFound that answers it marks its lot gone
  -- (GC.Sniper._LotBid, WoW: Forever's UI/SniperFrame_Camelot.lua; nothing on retail).
  if GC.Sniper and GC.Sniper._LotBid then GC.Sniper._LotBid(auctionID) end
  if ownsAuction(auctionID) then return end
  local result = itemResults[auctionID]
  if not result or not isPositiveInteger(result.itemID) then return end
  local exact = result.identityComplete and isPositiveInteger(result.quantity)
    and isPositiveInteger(result.total) and result.total == total
  local attempt = {
    attemptID = nextAttemptID(), auctionID = auctionID, itemID = result.itemID,
    quantity = result.quantity, positionKey = result.positionKey,
    finalTotal = exact and total or nil, exact = exact,
    startedAt = currentTime(), context = currentContext(),
  }
  itemAttempts[auctionID] = attempt
  if api.after then
    api.after(15, function()
      if itemAttempts[auctionID] == attempt then itemAttempts[auctionID] = nil end
    end)
  end
end

function GC.PurchaseCapture.Init(newApi, newContextFn)
  if hooksInstalled then return end
  api = newApi
  contextFn = newContextFn
  sessionStartedAt = currentTime()
  api.hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", onCommodityStart)
  api.hooksecurefunc(C_AuctionHouse, "ConfirmCommoditiesPurchase", onCommodityConfirm)
  api.hooksecurefunc(C_AuctionHouse, "PlaceBid", onPlaceBid)
  hooksInstalled = true
end

function GC.PurchaseCapture.OnItemSearchResults(itemKey)
  if not api or not api.getNumItemSearchResults or not api.getItemSearchResultInfo
      or type(itemKey) ~= "table" or not isPositiveInteger(itemKey.itemID) then return end
  local count = api.getNumItemSearchResults(itemKey) or 0
  for index = 1, count do
    local info = api.getItemSearchResultInfo(itemKey, index)
    if type(info) == "table" and isPositiveInteger(info.auctionID) then
      local identityComplete = hasCompleteItemIdentity(itemKey)
      itemResults[info.auctionID] = {
        auctionID = info.auctionID,
        itemID = itemKey.itemID,
        positionKey = identityComplete and GC.Acquisitions.PositionKey(itemKey.itemID, itemKey, false) or nil,
        -- One: PlaceBid buys the one auction it names, for its buyoutAmount. The row's quantity
        -- counts the identical auctions grouped into it -- recorded as the purchase, one bag at
        -- 1,800g went into the ledger as 150 at 12g. A row that states no quantity at all still
        -- stays pending evidence, as before.
        quantity = isPositiveInteger(info.quantity) and 1 or nil,
        total = info.buyoutAmount,
        identityComplete = identityComplete,
      }
    end
  end
end

function GC.PurchaseCapture.OnPurchaseCompleted(auctionID)
  local attempt = itemAttempts[auctionID]
  if not attempt then return end
  itemAttempts[auctionID] = nil
  if attempt.exact and isPositiveInteger(attempt.finalTotal) and attempt.positionKey then
    recordExact(attempt)
  else
    recordPending(attempt, "item purchase exact evidence unavailable")
  end
  toMailbox(attempt)
end

-- After Confirm, a price update is the server re-quoting: nothing was bought, Blizzard's own buy
-- dialog shows the new price and asks for Buy Now again (Blizzard_AuctionHouseBuyDialog.lua keeps
-- COMMODITY_PRICE_UPDATED live through BuyState.Purchasing; UI/SniperFrame.lua reads it the same
-- way). The new total is the one a second Confirm pays. Kept frozen at the old one, a purchase
-- confirmed again at 22g was booked at 20g, and its mail -- 22g, so no match -- booked the same
-- units a second time (review).
function GC.PurchaseCapture.OnCommodityPriceUpdated(_, totalPrice)
  local attempt = commodityAttempt
  if not attempt or not isPositiveInteger(totalPrice) then return end
  if attempt.confirmed then attempt.confirmed, attempt.requoted = false, true end
  attempt.finalTotal = totalPrice
end

function GC.PurchaseCapture.OnCommodityPriceUnavailable()
  local attempt = commodityAttempt
  commodityAttempt = nil
  if attempt and attempt.confirmed then
    recordPending(attempt, "commodity purchase price unavailable")
  end
end

function GC.PurchaseCapture.OnCommodityPurchaseSucceeded()
  local attempt = commodityAttempt
  commodityAttempt = nil
  if not attempt then return end
  if not attempt.confirmed then
    -- Re-quoted after Confirm and not confirmed again, yet something went through: which price
    -- it paid is not known, so the mail settles it.
    if attempt.requoted then
      recordPending(attempt, "commodity purchase re-quoted after confirm")
      toMailbox(attempt)
    end
    return
  end
  if isPositiveInteger(attempt.finalTotal) then
    recordExact(attempt)
  else
    recordPending(attempt, "commodity purchase exact total unavailable")
  end
  toMailbox(attempt)
end

function GC.PurchaseCapture.OnCommodityPurchaseFailed()
  commodityAttempt = nil
end

--- True while the last commodity Start this auction house visit was not GoldCap's (see
--- `foreignSession`): Core/Init.lua then keeps the quotes that come from both purchase windows,
--- which would read them as answers to their own Start and Cancel them, and tells each window to
--- drop what it was still waiting on there.
function GC.PurchaseCapture.SessionIsForeign()
  return foreignSession
end

function GC.PurchaseCapture.Reset()
  foreignSession = false
  commodityAttempt = nil
  itemResults = {}
  itemAttempts = {}
end
