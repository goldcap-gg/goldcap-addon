-- What MY LOTS says about the lots that sold: the sold rows the owned list still holds until their
-- gold is collected (GC.SellPositions.NormalizeOwnedLots' second list). A part-sold lot shows its
-- sold part on its own row; a lot sold out (a sold row with no live row of its auctionID) has a
-- SOLD OUT row of its own until the mail is taken; and a banner adds up what is waiting in the
-- mailbox, and what it makes over what the units cost where that is known. Pure: no API, no saved
-- data (the purchase batches come in as an argument). Both games; a client that returns no sold
-- rows shows none.
local _, GC = ...

local SoldLots = {}
GC.SoldLots = SoldLots

-- How long before a read the previous one may have been for the sale to be dated by it: a sold
-- row first seen by a read that came this soon after one without it sold in between, so "N min
-- ago" is at most this far off. A longer gap (the auction house shut for an hour) dates nothing.
SoldLots.DATED_GAP = 300

local function whole(value)
  return type(value) == "number" and value == value and value == math.floor(value) and value >= 0
    and value < math.huge
end

local function keyOf(row) return tostring(row.auctionID) .. ":" .. tostring(row.soldQty) end

--- When each sold row was first seen, kept in `memory` (the caller's, for the session) across
-- reads. `previousAt` is when the read before this one answered (nil for the first). A row first
-- seen by a read DATED_GAP or less after one is dated (`soldAt`); one that was already there at
-- the first read, or after a long gap, is not: when it sold is not known.
function SoldLots.Stamp(memory, sold, now, previousAt)
  if type(memory) ~= "table" or type(sold) ~= "table" or not whole(now) then return end
  local dated = whole(previousAt) and now - previousAt <= SoldLots.DATED_GAP
  for _, row in ipairs(sold) do
    local key = keyOf(row)
    if memory[key] == nil then memory[key] = dated and now or false end
    row.soldAt = memory[key] or nil
  end
end

--- What one sold row brings once the auction house has taken its 5% (GC.SellPositions.Net), nil
-- with no total from the client.
function SoldLots.Net(row)
  return type(row) == "table" and whole(row.soldTotal) and row.soldTotal > 0
    and GC.SellPositions.Net(1, row.soldTotal) or nil
end

--- Whether a sold row's gold is still on its way to the mailbox at `now`: its delivery countdown
-- (`deliverAt`, GC.SellPositions.NormalizeOwnedLots) had not run out. Until then the mailbox holds
-- the pending invoice, which GC.Acquisitions.ReconcileSale refuses, so the sale has taken nothing
-- from the purchase batches yet. A row with no countdown, or one past it, may have been booked.
function SoldLots.OnItsWay(row, now)
  return type(row) == "table" and whole(row.deliverAt) and whole(now) and row.deliverAt > now
end

--- Whole minutes until the gold of `deliverAt` is in the mailbox, at least 1; nil once it is there,
-- or with no countdown.
function SoldLots.Arrives(deliverAt, now)
  if not (whole(deliverAt) and whole(now)) or deliverAt <= now then return nil end
  return math.ceil((deliverAt - now) / 60)
end

--- What a position's sold units cost: the first `soldQty` of `batches` (its own open purchase
-- batches, this character's), oldest first, the allocation ReconcileSale books the sale with once
-- the mail is read (GC.Acquisitions.Allocate). nil unless every unit is covered.
function SoldLots.Cost(batches, soldQty)
  if not (GC.Acquisitions and GC.Acquisitions.Allocate) or type(batches) ~= "table" or #batches == 0 then return nil end
  local allocation = GC.Acquisitions.Allocate(batches, soldQty)
  if type(allocation) ~= "table" or allocation.coverage ~= "COMPLETE" or not whole(allocation.knownCost) then
    return nil
  end
  return allocation.knownCost
end

--- The sold side of MY LOTS from `sold` (NormalizeOwnedLots' second list) and `lots` (its first):
--   sales    how many sold rows there are,
--   net      what they bring after the cut, added row by row (nil when none says),
--   soldOut  the lots sold out, one per position in the order first seen: { positionKey, itemID,
--            soldQty, net, sales, soldAt (the latest dated sale), cost, profit },
--   byAuction  each live lot's sold part by auctionID: { net, sales, soldAt },
--   byPosition the sold rows of a position that is still listed under OTHER auctions, by position
--            key: { soldQty, net, sales, soldAt }. A commodity posted again is a new auction, so
--            its earlier lots sell out while the item is still on the auction house: that is no
--            SOLD OUT (owner's Shellfish, 2026-11-22: "all 25 sold" beside 106 still listed).
--   chips    up to two items by what they brought, most first: { positionKey, itemID, net },
--   more     how many items more brought something,
--   profit   what the sold rows make over what their units cost, net less cost in whole copper,
--            added over the positions whose cost is known (nil when none is),
--   profitSales  how many sold rows that profit counts,
--   profitCost   what the units of those rows cost (nil with no profit), for its percent.
-- `keep` (optional) narrows the rows counted, by position key (the GROUPS row's pick).
-- `costing` (optional) is { batches, now }: this character's open purchase batches
-- (GC.Acquisitions.GetActive) and the time. A position's cost is SoldLots.Cost of ALL its sold
-- units: every sold row of a position lands in one figure (a SOLD OUT row, or the live row's sold
-- part with its earlier lots), so FIFO hands each unit out once whatever order the mails are read
-- in. It is known only when every sold row of the position has a total and its gold still on its
-- way (SoldLots.OnItsWay), and the batches cover every unit; otherwise `cost` and `profit` are nil.
function SoldLots.Summary(sold, lots, keep, costing)
  local live, listedPosition = {}, {}
  for _, lot in ipairs(type(lots) == "table" and lots or {}) do
    if type(lot) == "table" and lot.auctionID ~= nil then live[lot.auctionID] = true end
    if type(lot) == "table" and type(lot.positionKey) == "string" then listedPosition[lot.positionKey] = true end
  end
  local out = { sales = 0, net = nil, soldOut = {}, byAuction = {}, byPosition = {}, chips = {}, more = 0,
    profit = nil, profitSales = 0, profitCost = nil, deliverAt = nil }
  local outByKey, itemNet, itemOrder = {}, {}, {}
  local now = type(costing) == "table" and costing.now or nil
  local positions, positionOrder = {}, {}
  for _, row in ipairs(type(sold) == "table" and sold or {}) do
    if type(row) == "table" and type(row.positionKey) == "string" and whole(row.soldQty)
        and (not keep or keep(row.positionKey)) then
      local net = SoldLots.Net(row)
      out.sales = out.sales + 1
      if net then out.net = (out.net or 0) + net end
      local position = positions[row.positionKey]
      if not position then
        position = { soldQty = 0, net = 0, sales = 0, priced = true }
        positions[row.positionKey] = position
        positionOrder[#positionOrder + 1] = row.positionKey
      end
      position.soldQty = position.soldQty + row.soldQty
      position.sales = position.sales + 1
      if net then position.net = position.net + net else position.priced = false end
      if not SoldLots.OnItsWay(row, now) then position.priced = false end
      local entry
      if live[row.auctionID] then
        entry = out.byAuction[row.auctionID] or { sales = 0 }
        out.byAuction[row.auctionID] = entry
      elseif listedPosition[row.positionKey] then
        entry = out.byPosition[row.positionKey] or { soldQty = 0, sales = 0 }
        out.byPosition[row.positionKey] = entry
        entry.soldQty = entry.soldQty + row.soldQty
      else
        entry = outByKey[row.positionKey]
        if not entry then
          entry = { positionKey = row.positionKey, itemID = row.itemID, soldQty = 0, sales = 0 }
          outByKey[row.positionKey] = entry
          out.soldOut[#out.soldOut + 1] = entry
        end
        entry.itemName = entry.itemName or row.itemName
        entry.soldQty = entry.soldQty + row.soldQty
      end
      entry.sales = entry.sales + 1
      -- The last of the gold: until it lands, not all of it is in the mailbox.
      if whole(row.deliverAt) then
        entry.deliverAt = math.max(entry.deliverAt or 0, row.deliverAt)
        out.deliverAt = math.max(out.deliverAt or 0, row.deliverAt)
      end
      if net then entry.net = (entry.net or 0) + net end
      if row.soldAt and (not entry.soldAt or row.soldAt > entry.soldAt) then entry.soldAt = row.soldAt end
      if net then
        if not itemNet[row.positionKey] then
          itemNet[row.positionKey] = { positionKey = row.positionKey, itemID = row.itemID, net = 0 }
          itemOrder[#itemOrder + 1] = itemNet[row.positionKey]
        end
        itemNet[row.positionKey].net = itemNet[row.positionKey].net + net
        itemNet[row.positionKey].itemName = itemNet[row.positionKey].itemName or row.itemName
      end
    end
  end
  local order = {}
  for index, item in ipairs(itemOrder) do order[item] = index end
  table.sort(itemOrder, function(a, b)
    if a.net ~= b.net then return a.net > b.net end
    return order[a] < order[b]
  end)
  for index, item in ipairs(itemOrder) do
    if index <= 2 then out.chips[#out.chips + 1] = item end
  end
  out.more = math.max(0, #itemOrder - 2)

  local held = {}
  for _, batch in ipairs(type(costing) == "table" and type(costing.batches) == "table" and costing.batches or {}) do
    if type(batch) == "table" and positions[batch.positionKey] then
      held[batch.positionKey] = held[batch.positionKey] or {}
      held[batch.positionKey][#held[batch.positionKey] + 1] = batch
    end
  end
  for _, key in ipairs(positionOrder) do
    local position = positions[key]
    local cost = position.priced and SoldLots.Cost(held[key], position.soldQty) or nil
    if cost then
      position.cost, position.profit = cost, position.net - cost
      out.profit = (out.profit or 0) + position.profit
      out.profitSales = out.profitSales + position.sales
      out.profitCost = (out.profitCost or 0) + cost
    end
  end
  for _, entry in ipairs(out.soldOut) do
    local position = positions[entry.positionKey]
    entry.cost, entry.profit = position.cost, position.profit
  end
  return out
end

--- pct, loss: what `net` makes over `cost` as a whole percent of the cost, to the nearest (283 for
-- 1g 53s on 40s, -15 for 17c on 20c), and whether it loses money at all: a loss under half a percent
-- rounds to 0 and still loses, as GC.SellPositions.Margin says it. nil unless both are whole and the
-- cost is above 0 (units that cost nothing make no percent).
function SoldLots.Percent(net, cost)
  if not (whole(net) and whole(cost) and cost > 0) then return nil end
  local over = net - cost
  return math.floor(over * 100 / cost + 0.5), over < 0
end

--- Minutes since `soldAt`, the words for it ("51 min ago", "3 h ago"), or nil when not dated.
function SoldLots.Ago(soldAt, now)
  if not (whole(soldAt) and whole(now)) then return nil end
  local minutes = math.max(0, math.floor((now - soldAt) / 60))
  if minutes < 60 then return (GC.L["%d min ago"]):format(minutes) end
  return (GC.L["%d h ago"]):format(math.floor(minutes / 60))
end
