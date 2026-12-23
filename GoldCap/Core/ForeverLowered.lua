local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not. The price of a
-- suffixed piece of gear that keeps coming back unsold (a player on Discord, 2026-12-23: "Disciple's
-- Pants of Shadow Protection" at 3g, returned again and again, where players pay 2 to 4 silver).
--
-- POST lists at what the cheapest other lot asks, and for a version hardly anybody buys that lot can
-- stand far over any sale there ever was. SELL's own answer to an item that keeps coming back,
-- holding it out of POST, never reaches such gear: it counts by item, and every "of the Tiger" shares
-- its item with every "of the Bear".
--
-- Pure: GC.SellPositions asks it for each position (`loweredFor`, handed in by
-- Services/Sell/Compose.lua), after GoldCap's own price and the seller's default one.
GC.ForeverLowered = GC.ForeverLowered or {}
local M = GC.ForeverLowered

-- From this many returns in a row the price is halved, and halved again with each one after.
M.RETURNS = 3
-- ...only when it stands over this many times the most players were really paid. A price nearer to it
-- than that is one the piece may well sell at, and halving it loses gold.
M.OVER = 2

local function positive(v) return type(v) == "number" and v > 0 and v < math.huge end

--- What a piece that came back `o.returns` times in a row goes up at in place of `o.normal`: whole
--- silver, never under `o.real`, the most players were really paid for one, nor under `o.breakeven`
--- where its cost is known. nil when its price stands.
function M.Unit(o)
  if not (positive(o.returns) and positive(o.normal) and positive(o.real)) then return nil end
  if o.returns < M.RETURNS or o.normal <= M.OVER * o.real then return nil end
  local halved = o.normal / 2 ^ (o.returns - M.RETURNS + 1)
  local unit = GC.Flips.SilverUp(math.ceil(math.max(halved, o.real, o.breakeven or 0)), false)
  return unit and unit < o.normal and unit or nil
end

--- The same for a position of GC.SellPositions that would go up at `normal`: { unit, normal, real,
--- returns }, or nil. The version is read off the piece in the bags, or off a lot of it that is up.
function M.ForPosition(position, normal, breakeven)
  local stack = type(position.bagStacks) == "table" and position.bagStacks[1]
  local lot = type(position.ownedLots) == "table" and position.ownedLots[1]
  local link = type(stack) == "table" and stack.link or type(lot) == "table" and lot.itemLink
  if type(link) ~= "string" then return nil end
  local real = GC.Data.ForeverRealSale(position.itemID, GC.ForeverGear.BonusKey(link))
  if not real then return nil end
  local returns = GC.ForeverListings.Returns(position)
  local unit = M.Unit({ returns = returns, normal = normal, real = real, breakeven = breakeven })
  return unit and { unit = unit, normal = normal, real = real, returns = returns } or nil
end
