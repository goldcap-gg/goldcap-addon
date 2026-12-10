local _, GC = ...

-- GoldCap's public API: the one way other addons may read GoldCap's prices. GoldCapDB and the GC
-- namespace are internal and change between releases; these functions do not. Another author's
-- addon calls them, so what one returns is never changed: a new answer takes a new function.
-- Documented for addon authors in the README; spec/public_api_spec.lua holds them to it.
--
-- A table another addon made first under this name is kept, so `GoldCap = GoldCap or {}` in an
-- addon that loads before GoldCap costs nothing.
local API = type(_G.GoldCap) == "table" and _G.GoldCap or {}
_G.GoldCap = API

-- GoldCap's prices for one item (an item ID or an item link), in copper:
--   value    the price GoldCap's tooltip leads with (GC.Tooltip.Headline), except an imported
--            realm item's own median, which the tooltip prints only under a label saying it is
--            unverified;
--   cheapest the cheapest lot: what the auction house showed this session (GC.Sniper.LiveFloor),
--            else a WoW: Forever scan's (GC.Tooltip.ScanCheapest), as the tooltip's "Cheapest";
--   seenAt   when `value` was measured, else `cheapest`, in epoch seconds (time()).
-- Nothing when GoldCap has no price for the item, or before it has loaded its data.
function API.GetValue(item)
  if not GC.db then return nil end
  local itemID = item
  if type(item) == "string" then itemID = C_Item.GetItemInfoInstant(item) end
  if type(itemID) ~= "number" then return nil end
  local now = time()
  local v = GC.Data.GetItemValue(itemID)
  local live = GC.Sniper and GC.Sniper.LiveFloor and GC.Sniper.LiveFloor(itemID, now) or nil
  local floor = type(live) == "table" and type(live.floor) == "number" and live.floor > 0 and live.floor or nil
  local value, kind = GC.Tooltip.Headline(v)
  if kind == "median" then value = nil end
  local cheapest = floor or GC.Tooltip.ScanCheapest(v)
  if not value and not cheapest then return nil end
  local seenAt
  if value or not floor then
    seenAt = type(v.ts) == "number" and v.ts or nil
  else
    seenAt = now - math.max(0, tonumber(live.age) or 0)
  end
  return value, cheapest, seenAt
end

-- Whether GoldCap adds its lines to item tooltips: the player's own setting. An addon that prints
-- its own auction-or-vendor line can leave it out while this is true and GetValue has a price.
function API.IsTooltipShown()
  return GC.db ~= nil and type(GC.db.settings) == "table" and GC.db.settings.tooltip == true
end
