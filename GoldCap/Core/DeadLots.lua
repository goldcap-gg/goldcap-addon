local _, GC = ...

-- WoW: Forever: lots the auction house answered "The item was not found." (Enum.AuctionHouseError
-- .ItemNotFound) to a buyout, from GoldCap's buy window or Blizzard's own.
--
-- A player and then the owner bought a gear lot DEALS had checked a second earlier, and the bid
-- came back "The item was not found."; Blizzard's own Browse still listed the lot at that price,
-- and its Buyout got the same answer (Discord #help and the owner's client, 2026-12-07). Nothing
-- remembered the lot, so the next Check picked it again and the board kept offering it. The
-- refusal names no auction, so the last bid made, if it was made a moment before, is the one it
-- answers. An auctionID is never given to another auction, so a lot refused once stays refused.
--
-- Pure: the session's set and the save's record. It reads no clock but the one it is handed and
-- calls nothing of the client's (UI/SniperFrame_Camelot.lua does both).
GC.DeadLots = GC.DeadLots or {}
local M = GC.DeadLots

M.C = {
  -- A refusal this long after the last bid at most is taken as its answer; a later one is left
  -- unlinked, and no lot is marked for it.
  BID_SECONDS = 5,
  -- The save keeps the latest lots refused.
  KEEP = 40,
}

local function whole(n)
  return type(n) == "number" and n == n and n > 0 and n == math.floor(n)
end

--- The session's lots. `Bid` is told every bid as it is made, with what the last search showed of
--- its lot (`lot`: { key, itemID, buyout }, or nil when no search showed it); `Refused` is told each
--- ItemNotFound, and marks the lot of the bid it answers.
function M.New()
  local obj = {}
  local dead = {} -- auctionID -> true
  local last = nil -- { auctionID, at, lot }

  function obj:Mark(auctionID)
    if whole(auctionID) then dead[auctionID] = true end
  end

  function obj:IsDead(auctionID)
    return auctionID ~= nil and dead[auctionID] == true
  end

  function obj:Bid(auctionID, now, lot)
    if not (whole(auctionID) and type(now) == "number") then return end
    last = { auctionID = auctionID, at = now, lot = type(lot) == "table" and lot or nil }
  end

  --- An ItemNotFound at `now`. Answers the auctionID it marks and what was shown of its lot, or nil
  --- when no bid was made in the BID_SECONDS before it. A bid is answered once.
  function obj:Refused(now)
    local b = last
    if not (b and type(now) == "number") then return nil end
    last = nil
    if now < b.at or now - b.at > M.C.BID_SECONDS then return nil end
    obj:Mark(b.auctionID)
    return b.auctionID, b.lot
  end

  return obj
end

--- The save's record (GoldCapDB.foreverDeadLots, made by the first lot refused, only on Forever):
--- the latest KEEP lots, oldest first, each
---   { id = auctionID, at = epoch seconds, key = "item/level/suffix", buyout = copper,
---     looks = later answers to a search of the key, listed = how many of them still listed the
---     lot, lastListed = epoch seconds of the last that did }
--- `key` and `buyout` are what the last search showed of the lot, nil when none had. Whether a lot
--- the server refused is still listed a moment later or for minutes: `listed` against `looks`, and
--- `lastListed` against `at`.
function M.Record(root, create)
  if type(root) ~= "table" then return nil end
  local r = root.foreverDeadLots
  if r == nil and create then
    r = { v = 1, lots = {} }
    root.foreverDeadLots = r
  end
  if type(r) ~= "table" or r.v ~= 1 or type(r.lots) ~= "table" then return nil end
  return r
end

function M.Note(root, at, auctionID, key, buyout)
  if not whole(auctionID) then return end
  local r = M.Record(root, true)
  if not r then return end
  r.lots[#r.lots + 1] = { id = auctionID, at = at, key = type(key) == "string" and key or nil,
    buyout = whole(buyout) and buyout or nil, looks = 0, listed = 0 }
  while #r.lots > M.C.KEEP do table.remove(r.lots, 1) end
end

--- Whether the record follows a lot of `key`: only then is an answer to its search read through.
function M.Watching(root, key)
  local r = M.Record(root, false)
  if not (r and type(key) == "string") then return false end
  for _, lot in ipairs(r.lots) do
    if lot.key == key then return true end
  end
  return false
end

--- An answer to a search of `key` at `at`; `listed`: the auctionIDs it holds (a set).
function M.Searched(root, at, key, listed)
  local r = M.Record(root, false)
  if not (r and type(key) == "string" and type(listed) == "table") then return end
  for _, lot in ipairs(r.lots) do
    if lot.key == key then
      lot.looks = (tonumber(lot.looks) or 0) + 1
      if listed[lot.id] then
        lot.listed = (tonumber(lot.listed) or 0) + 1
        lot.lastListed = at
      end
    end
  end
end
