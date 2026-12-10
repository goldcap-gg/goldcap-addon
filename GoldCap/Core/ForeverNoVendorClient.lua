local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc, right after Data/ForeverNoVendor.lua): whether a merchant
-- buys an item, as the client itself says. C_Item.GetItemInfo answers a sell price for an item no
-- merchant buys, but the client's own tooltip data carries no sell price line for it (owner's
-- client, 2026-12-11, C_TooltipInfo.GetItemByID): Blinding Powder (5530, answers 125) and Sebacious
-- Poison (217345) came back without one; Linen Cloth (13), Flash Powder (6), Dust of Decay (5) and
-- Brawler Gloves (1070, an item the client gets from the server, which no shipped list can see)
-- with one; an item the client did not hold came back as one error line, "Retrieving item
-- information". So this covers what Data/ForeverNoVendor.lua cannot: items the game sends at
-- runtime, hotfixes, and a patch the list was not rebuilt for.
--
-- A tooltip read is dear (Core/ForeverUpgrades.lua's SPEED_READS): read only for an item about to
-- make a "Below vendor" row (GC.ForeverValue.MerchantBuys), never for every item a board reads.
GC.ForeverNoVendorClient = GC.ForeverNoVendorClient or {}
local M = GC.ForeverNoVendorClient

-- Enum.TooltipDataLineType's values (TooltipInfoSharedDocumentation.lua, both games), for a client
-- whose Enum lacks them.
local function lineType(name, fallback)
  local enum = _G.Enum and _G.Enum.TooltipDataLineType
  if type(enum) == "table" and type(enum[name]) == "number" then return enum[name] end
  return fallback
end

--- true when the client's tooltip of `itemID` has a sell price line (a merchant buys it), false
--- when it is the item's own (its name line first) and has none, nil when the client cannot say
--- yet: it does not hold the item (it is asked to load it, unless `ask == false`, and a later read
--- answers) or the tooltip is still its error line. Any other answer was never measured: a client
--- without the calls, a read that fails, or a tooltip of another shape answers true, so the
--- shipped list alone decides, as before this reader, rather than no "Below vendor" row ever.
function M.Buys(itemID, ask)
  if type(itemID) ~= "number" then return nil end
  local item, tooltip = _G.C_Item, _G.C_TooltipInfo
  if type(item) ~= "table" or type(item.IsItemDataCachedByID) ~= "function"
      or type(tooltip) ~= "table" or type(tooltip.GetItemByID) ~= "function" then
    return true
  end
  local okHeld, held = pcall(item.IsItemDataCachedByID, itemID)
  if not okHeld then return true end
  if held ~= true then
    if ask ~= false and type(item.RequestLoadItemDataByID) == "function" then
      pcall(item.RequestLoadItemDataByID, itemID)
    end
    return nil
  end
  local ok, data = pcall(tooltip.GetItemByID, itemID)
  local lines = ok and type(data) == "table" and data.lines or nil
  local first = type(lines) == "table" and lines[1] or nil
  if type(first) ~= "table" then return true end
  if first.type == lineType("ErrorLine", 41) then return nil end
  local sellPrice = lineType("SellPrice", 11)
  for _, line in ipairs(lines) do
    if type(line) == "table" and line.type == sellPrice then return true end
  end
  return first.type ~= lineType("ItemName", 22)
end
