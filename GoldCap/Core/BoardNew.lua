local _, GC = ...

-- DEALS: which rows are new to the player, and when each came onto the board (Discord, 2026-11-30:
-- watching the board between the profit and discount filters, a player wanted the new deals on top,
-- to look at the top alone and decide). Pure: the board hands it the rows it holds and the time, and
-- whether the player is looking at it.
--
-- A row is its item on one board ("commodities" or "items"): a row only repriced is the same row,
-- as GC.ForeverDeals.Appeared counts finds. It came onto the board when a Note first held its item,
-- and leaves when a Note no longer does; one that comes back is new again.
--
-- NEW: a row that came onto the board after the board's first rows of the auction house visit
-- (Reset), until it has been on the player's screen for SHOWN_SECONDS. The first Note that holds
-- any row sets what is not new: a WoW: Forever board built from the saved scan, what a scan left
-- from before, or the first scan of the session landing in one go. A board that fills a batch at a
-- time (the Items board's key poll) marks the batches after its first. Time on screen, not time:
-- a row that came while the player was on SELL, or had the window closed, is still new when they
-- come back, and one that came while they watched loses the mark after they have had a minute to
-- see it. The board can be left open for hours, and a mark kept until the player looked away would
-- end on every row. The screen time is counted by Look, on a clock of its own: a quiet board can
-- go a long while between renders.
--
-- The order "newest first" (Since) sorts by when each row came onto the board, newest first; rows
-- that came together keep the board's usual order among them (the caller's tiebreak).
GC.BoardNew = GC.BoardNew or {}

local C = {
  SHOWN_SECONDS = 60, -- on the player's screen this long, a row is no longer new
  -- At most this much screen time per Look: a board looked at again after a while away must not
  -- count the time away as time on screen. Look runs once a second; this allows a slow frame.
  STEP_SECONDS = 2,
}
GC.BoardNew.C = C

-- board -> { since = { [itemID] = time }, shown = { [itemID] = seconds }, old = { [itemID] = true },
-- based = true once a Note has held a row this visit, lookAt = the last Look's time while looking }
local boards = {}

local function boardOf(name)
  local b = boards[name]
  if not b then
    b = { since = {}, shown = {}, old = {} }
    boards[name] = b
  end
  return b
end

-- A new visit to the auction house: each board's first rows are not new.
function GC.BoardNew.Reset()
  boards = {}
end

-- The rows `board` holds now (`itemIDs`, a list), at `now` (seconds, any steady clock).
function GC.BoardNew.Note(board, itemIDs, now)
  local b = boardOf(board)
  now = tonumber(now) or 0
  local held, first = {}, not b.based
  for _, itemID in ipairs(itemIDs or {}) do
    held[itemID] = true
    if b.since[itemID] == nil then
      b.since[itemID] = now
      if first then b.old[itemID] = true end
    end
  end
  for itemID in pairs(b.since) do
    if not held[itemID] then b.since[itemID], b.shown[itemID], b.old[itemID] = nil, nil, nil end
  end
  if next(held) ~= nil then b.based = true end
end

-- The player's screen at `now`: whether they are looking at `board` (the window shown, on DEALS,
-- this board). Counts the time since the last Look on each of its rows, and stops counting on
-- every other board. True when a row's NEW mark has just come off, so the board is drawn again.
function GC.BoardNew.Look(board, now, looking)
  now = tonumber(now) or 0
  for name, other in pairs(boards) do
    if name ~= board then other.lookAt = nil end
  end
  local b = boards[board]
  if not b then return false end
  if not looking then
    b.lookAt = nil
    return false
  end
  local ended = false
  if b.lookAt then
    local step = math.min(C.STEP_SECONDS, math.max(0, now - b.lookAt))
    if step > 0 then
      for itemID in pairs(b.since) do
        local before = b.shown[itemID] or 0
        b.shown[itemID] = before + step
        if not b.old[itemID] and before < C.SHOWN_SECONDS and before + step >= C.SHOWN_SECONDS then
          ended = true
        end
      end
    end
  end
  b.lookAt = now
  return ended
end

-- Whether the row of `itemID` on `board` is new to the player.
function GC.BoardNew.IsNew(board, itemID)
  local b = boards[board]
  if not (b and b.since[itemID] ~= nil) or b.old[itemID] then return false end
  return (b.shown[itemID] or 0) < C.SHOWN_SECONDS
end

-- When the row of `itemID` came onto `board`; 0 for one the board was not told of.
function GC.BoardNew.Since(board, itemID)
  local b = boards[board]
  return b and b.since[itemID] or 0
end

-- The board's header sort after a click on ITEM: "newest first" on, or off again (the usual order).
-- `current` is the sort in force ({ key, desc } or nil).
function GC.BoardNew.ToggleSort(current)
  if type(current) == "table" and current.key == "new" then return nil end
  return { key = "new", desc = true }
end

-- Whether `sort` is "newest first", which the board keeps across sessions (settings.sniper.newestFirst).
function GC.BoardNew.IsNewestFirst(sort)
  return type(sort) == "table" and sort.key == "new"
end
