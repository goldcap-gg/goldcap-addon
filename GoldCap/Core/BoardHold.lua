local _, GC = ...

-- The deals the live check has just refused, still in their places on DEALS.
--
-- Each used to leave the board the moment its answer came. AUTO asks about a deal a second, most answers
-- are a refusal, and every one of them pulled the rest of the list up a row: in a recording of the board
-- 50 of 73 moves were one refused row going (owner, 2026-12-28: "it all jumps while it scans"). A refused
-- row stays now, pale, where it stood, and they leave together: once everything on the screen has its
-- answer, but no sooner than MIN_SECONDS, for the eye to see which ones go, and no later than MAX_SECONDS,
-- however slow the answers are.
--
-- `Of(key)` is what the row was ordered by before its refusal, so that it stays where it was: `stood`, the
-- answer it showed, and `last`, the answer before that (GC.BoardRows.Compare).
GC.BoardHold = {}
local Hold = GC.BoardHold

Hold.MIN_SECONDS, Hold.MAX_SECONDS = 5, 30

local held, since = {}, nil

function Hold.Put(key, now, stood, last)
  held[key] = { stood = stood, last = last }
  since = since or now
end

function Hold.Of(key) return held[key] end

function Hold.Any() return since ~= nil end

function Hold.Drop(key)
  held[key] = nil
  if next(held) == nil then since = nil end
end

function Hold.Clear() held, since = {}, nil end

-- Whether they leave now; `waiting`: a deal on the screen still has no answer.
function Hold.Due(now, waiting)
  if not since then return false end
  local age = now - since
  return age >= Hold.MAX_SECONDS or (age >= Hold.MIN_SECONDS and not waiting)
end
