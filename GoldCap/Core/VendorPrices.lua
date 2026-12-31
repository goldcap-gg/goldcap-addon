local _, GC = ...

-- What a merchant charges for an item, as the player saw it at that merchant. Thread, vials, flux,
-- dyes and salt are sold by vendors and rarely or never listed on the auction house, or listed there
-- above what the vendor asks. The merchant window is the honest source: the client's own item data
-- carries a nominal buy price that is no proof a vendor sells the item at all (ItemSparse's BuyPrice
-- is set on cloth and ore nobody sells), and four times the sell price is a guess. So GoldCap keeps
-- the price the merchant asked, per item, the last one seen. For the everyday goods of a merchant the
-- player has not opened yet, a short checked list stands in (GC.VendorGoods: Data/VendorGoods.lua, on
-- WoW: Forever Data/ForeverVendorGoods.lua).
--
-- Pure: the caller reads the merchant (Services/MerchantPrices.lua) and hands over what
-- GC.BuyVendor.Offers answers, which leaves out anything sold out, sold for a currency or items, or
-- not purchasable.
--
-- Saved shape (GoldCapDB.vendorPrices, made by the first merchant visit):
--   { v = 1, items = { [itemID] = { u = <copper for one>, at = <epoch seconds>, l = true | nil } } }
-- `u` is whole copper: a merchant's price buys a stack (`price` for `stack` units, the 2026-10-01
-- probe in Core/BuyVendor.lua), and a price that does not split evenly is rounded up, so a cost
-- said is never under the cost paid. `l`: the merchant held a counted few, which another player can
-- buy out first. The store is the account's (GoldCapDB), not one character's: the newest visit wins,
-- whichever character made it, at the price that character was asked (reputation can lower it).
-- WoW: Forever kept it as `foreverVendor` up to 0.69, crafting reagents alone and without `l`: taken
-- over with `o` on each entry, stock never noted, until the next visit that sees the item says.
GC.VendorPrices = GC.VendorPrices or {}
local V = GC.VendorPrices

V.VERSION = 1

local function wholeUnit(offer)
  local price, stack = tonumber(offer.price), tonumber(offer.stack)
  if not (price and stack) or price <= 0 or stack < 1 then return nil end
  local unit = math.ceil(price / stack - 1e-9)
  return unit >= 1 and unit or nil
end

local function wholeCopper(u)
  return type(u) == "number" and u >= 1 and u == math.floor(u) and u or nil
end

--- The store under `root` (GoldCapDB), made when `create` and missing. nil for a store a newer
--- GoldCap wrote (its `v` above VERSION) or of another shape: that one is never read or written.
function V.Store(root, create)
  if type(root) ~= "table" then return nil end
  if root.vendorPrices == nil and root.foreverVendor ~= nil then
    root.vendorPrices, root.foreverVendor = root.foreverVendor, nil
    local old = root.vendorPrices
    for _, e in pairs(type(old) == "table" and old.v == V.VERSION and type(old.items) == "table" and old.items or {}) do
      if type(e) == "table" then e.o = true end
    end
  end
  local s = root.vendorPrices
  if s == nil and create then
    s = { v = V.VERSION, items = {} }
    root.vendorPrices = s
  end
  if type(s) ~= "table" or s.v ~= V.VERSION or type(s.items) ~= "table" then return nil end
  return s
end

--- Keeps what one merchant asks for each item among `offers` (GC.BuyVendor.Offers' answer, by item
--- id) at `now`. A counted few never replace the price of a merchant who always has the item.
--- Answers how many items it wrote, and for how many of them the price or the stock is news.
function V.Record(root, offers, now)
  if type(offers) ~= "table" or type(now) ~= "number" then return 0, 0 end
  local s
  local n, news = 0, 0
  for itemID, offer in pairs(offers) do
    local unit = type(itemID) == "number" and type(offer) == "table" and wholeUnit(offer) or nil
    if unit then
      s = s or V.Store(root, true)
      if not s then return n, news end
      local limited = offer.available ~= nil or nil
      local kept = s.items[itemID]
      local known = type(kept) == "table" and wholeCopper(kept.u) or nil
      if not (limited and known and not kept.l and not kept.o) then
        s.items[itemID] = { u = unit, at = now, l = limited }
        n = n + 1
        if known ~= unit or kept.l ~= limited then news = news + 1 end
      end
    end
  end
  return n, news
end

local function keptFor(root, itemID)
  local s = V.Store(root, false)
  local e = s and type(itemID) == "number" and s.items[itemID] or nil
  local u = type(e) == "table" and wholeCopper(e.u) or nil
  return u, u and e.l or nil
end

--- What a merchant asked for one of `itemID`, in copper, when the player has seen one sell it.
function V.UnitFor(root, itemID)
  return (keptFor(root, itemID))
end

--- What a vendor asks for one of `itemID`, for a BUY list to weigh against the auction house: what
--- the player was asked, else what the list itself carries (`listed`), else the checked list. A
--- counted few are not a price to send anyone for. nil: no vendor is known to sell it.
function V.BuyUnit(root, itemID, listed)
  local unit, limited = keptFor(root, itemID)
  if unit and not limited then return unit end
  if wholeCopper(listed) then return listed end
  local goods = type(GC.VendorGoods) == "table" and GC.VendorGoods.units or nil
  return type(goods) == "table" and wholeCopper(goods[itemID]) or nil
end
