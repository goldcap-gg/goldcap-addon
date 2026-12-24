local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not, so nothing here
-- runs on retail, whose ledger has no row for a lot that came back. How many times an item was put
-- up and how each time ended, for SELL's post panel and its row's tooltip (UI/SellPace_Camelot.lua;
-- a player on Discord, 2026-12-18).
--
-- Nothing is counted as it happens and nothing is saved: a lot that sold and a lot that came back
-- each have their row in the ledger (a sale mail; "expired", Core/ForeverDeposits.lua), so the
-- count is there from the first day for every lot the ledger still holds, whoever posted it. The
-- lots up now are the position's own.
--
-- A cancelled lot is no listing here, as it is no round in Core/SellRounds.lua: the player took it
-- down, so it says nothing of whether the item sells. And its rows are not to be counted: the client
-- answers AUCTION_CANCELED for lots that stay up too (owner's save, 2026-12-22: 438 such rows in
-- two weeks, 37 cancelled lots back by mail).
--
-- By name as well as by item: every "of the Tiger" shares its itemID with every "of the Bear", and
-- the run of returns SELL's pace reads (GC.ForeverDeposits.Streak) knows the itemID alone, so
-- Core/ForeverPace.lua leaves such gear out of it. A returned lot no post record named has the
-- item's plain name, and is counted for no version of it.
--
-- One piece at a time only: a commodity's lot sells in many mails, so its rows do not count lots.
GC.ForeverListings = GC.ForeverListings or {}
local M = GC.ForeverListings

local ENDED = { sale = "sold", expired = "unsold" }

-- Copies of an item that came back within this of the last return counted are one return: they were
-- up together and are fetched in one visit to the mailbox (Core/SellRounds.lua's own gap).
M.ROUND_GAP_SECONDS = 3600

-- The ledger's rows summed by character, region, item and name, and the ledger they were read from.
local sums, mark

local function keyOf(char, region, itemID, name)
  return table.concat({ tostring(char), tostring(region), tostring(itemID), name }, "\1")
end

local function named(v) return type(v) == "string" and v ~= "" end

local function whole(v) return type(v) == "number" and v > 0 and v == math.floor(v) end

-- A row is only ever added at the end, and past the ledger's cap an old one goes as a new one comes,
-- so its length and its last row say whether it was added to. A row changed in place (a pending sale
-- paid) is the same sale.
local function markOf(entries)
  local last = entries[#entries]
  return table.concat({ tostring(entries), #entries, tostring(last and last.key) }, "\1")
end

local function read(entries)
  local now = markOf(entries)
  if sums and mark == now then return sums end
  sums, mark = {}, now
  for _, entry in ipairs(entries) do
    local field = ENDED[entry.kind]
    if field and entry.itemID and named(entry.itemName) then
      local key = keyOf(entry.char, entry.region, entry.itemID, entry.itemName)
      local sum = sums[key]
      if not sum then
        sum = { sold = 0, unsold = 0, soldAt = 0, returnedAt = {} }
        sums[key] = sum
      end
      sum[field] = sum[field] + (whole(entry.qty) and entry.qty or 1)
      if type(entry.at) == "number" then
        if field == "sold" then
          sum.soldAt = math.max(sum.soldAt, entry.at)
        else
          sum.returnedAt[#sum.returnedAt + 1] = entry.at
        end
      end
    end
  end
  return sums
end

-- The ledger's sum for the item of `position` on its character. nil for a commodity, for an item with
-- no name to tell its version by, and for one none of whose lots has sold or come back yet.
local function sumOf(position)
  if type(position) ~= "table" or not position.itemID or not named(position.itemName) then return nil end
  if type(position.positionKey) == "string" and position.positionKey:find("^commodity:") then return nil end
  if not (GC.Ledger and GC.Ledger.GetEntries) then return nil end
  return read(GC.Ledger.GetEntries())[keyOf(position.character, position.region, position.itemID, position.itemName)]
end

--- How often the item of `position` (GC.SellPositions') was put up on its character, as { listed,
--- sold, unsold, up }: `up` is the lots on the auction house now and `listed` the three together.
--- nil for a commodity, and for an item none of whose lots has sold or come back yet.
function M.Of(position)
  local sum = sumOf(position)
  if not sum then return nil end
  local up = 0
  for _, lot in ipairs(type(position.ownedLots) == "table" and position.ownedLots or {}) do
    up = up + (whole(lot.quantity) and lot.quantity or 1)
  end
  return { sold = sum.sold, unsold = sum.unsold, up = up, listed = sum.sold + sum.unsold + up }
end

--- How many times in a row the item of `position` came back unsold: since its last sale, copies that
--- came back together counted once. 0 where M.Of says nothing, and for returns with no time.
function M.Returns(position)
  local sum = sumOf(position)
  if not sum then return 0 end
  if not sum.returns then
    table.sort(sum.returnedAt)
    local count, last = 0, nil
    for _, at in ipairs(sum.returnedAt) do
      -- One stamped in the same second as the sale is after it, as Core/SellRounds.lua counts.
      if at >= sum.soldAt and not (last and at < last + M.ROUND_GAP_SECONDS) then
        count, last = count + 1, at
      end
    end
    sum.returns = count
  end
  return sum.returns
end
