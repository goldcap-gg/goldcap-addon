local _, GC = ...

-- What WoW: Forever's DEALS board and buy window say about how an item sells: the SELLS column, the
-- line under a row's name, the window's header line and its receipt (THE PRICE, HOW IT SELLS). Plain
-- data and finished text from the figures GC.Data hands over (ForeverSales, ForeverVersionSales,
-- ForeverSellChance, ForeverValueFor) and the client's item info; nothing here touches a frame.
-- Retail has none of those figures, so none of this shows there.
--
-- Text is looked up through GC.L when a function runs, never while this file loads.
GC.DealWeek = {}
local DW = GC.DealWeek

local function positive(v)
  return type(v) == "number" and v == v and v > 0 and v ~= math.huge
end

local function count(n) return GC.DealCard.Count(n) end

--- Whether a row's version key names a version with a suffix ("0" is the plain one).
function DW.Suffixed(version)
  return type(version) == "string" and version ~= "" and version ~= "0"
end

--- The sales a row is measured by: its version's when it has one (ForeverVersionSales), else the
-- whole item's (ForeverSales). nil when that one has no figures.
function DW.Sales(version, versionSales, itemSales)
  if type(version) == "string" then return versionSales end
  return itemSales
end

--- Units a day in words: "~8 a day", "under 1 a day"; nil without a figure.
function DW.PerDayText(perDay)
  if type(perDay) ~= "number" or perDay < 0 then return nil end
  if perDay < 1 then return GC.L["under 1 a day"] end
  return (GC.L["~%s a day"]):format(count(perDay))
end

--- The SELLS cell's two lines: units a day, and how many lots sell ("44% of lots sell"). nil for
-- a line with no figure; both nil, and the cell is a dim "-".
function DW.SellsCell(perDay, chance)
  local lots = type(chance) == "number" and chance >= 0 and chance <= 100
    and (GC.L["%d%% of lots sell"]):format(math.floor(chance + 0.5)) or nil
  return DW.PerDayText(perDay), lots
end

-- Weapon slots read slot first ("Two-Hand Staves"), armour material first ("Cloth Waist").
local WEAPON_SLOTS = {
  INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true, INVTYPE_WEAPONOFFHAND = true,
  INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true, INVTYPE_SHIELD = true,
  INVTYPE_HOLDABLE = true, INVTYPE_RELIC = true,
}

--- The item's kind as the client names it: its subtype and its slot (the client's own string for
-- the equip location, `slots[equipLoc]`, _G by default). A subtype that already says the slot
-- ("One-Handed Swords" for "One-Hand") is said alone; armour of no material (class 4, subclass 0,
-- "Miscellaneous") is its slot alone. nil when the client gave neither.
function DW.Kind(subType, equipLoc, classID, subclassID, slots)
  slots = slots or _G
  local slot = type(equipLoc) == "string" and equipLoc ~= "" and slots[equipLoc] or nil
  if type(slot) ~= "string" or slot == "" then slot = nil end
  if type(subType) ~= "string" or subType == "" or (classID == 4 and subclassID == 0 and slot) then
    subType = nil
  end
  if not (slot and subType) then return slot or subType end
  if subType:lower():find(slot:lower(), 1, true) then return subType end
  if WEAPON_SLOTS[equipLoc] then return slot .. " " .. subType end
  return subType .. " " .. slot
end

--- C_Item.GetItemInfo's answer as what the board and the window say of an item: { name, kind,
-- level (item level, gear only), requires (a required level over 1), icon }. nil while the client
-- has not loaded the item.
function DW.Info(name, _, _, itemLevel, minLevel, _, subType, _, equipLoc, icon, _, classID, subclassID)
  if type(name) ~= "string" or name == "" then return nil end
  local gear = type(equipLoc) == "string" and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
  return {
    name = name, kind = DW.Kind(subType, equipLoc, classID, subclassID), icon = icon,
    level = gear and positive(itemLevel) and itemLevel or nil,
    requires = gear and type(minLevel) == "number" and minLevel > 1 and minLevel or nil,
  }
end

--- The line under a Forever ITEMS row's name: "One-Handed Swords · item level 16 · 1 up". `info`
-- is DW.Info's (nil while the item loads: the line says how many are up alone); `up` how many lots
-- of the row's version are listed. nil with nothing to say.
function DW.UnderName(info, up)
  local parts = {}
  if info and info.kind then parts[#parts + 1] = info.kind end
  if info and info.level then parts[#parts + 1] = (GC.L["item level %d"]):format(info.level) end
  if positive(up) then parts[#parts + 1] = (GC.L["%s up"]):format(count(up)) end
  if #parts == 0 then return nil end
  return table.concat(parts, " · ")
end

--- The buy window's line under the name, for a piece of gear: "One-Handed Swords · item level 16 ·
-- requires 11", in the plain face, so it stays one line (the caps line ran "REQUIRES 47" onto a
-- second, owner 2026-12-01). nil for an item that is no gear, or not loaded.
function DW.Header(info)
  if not (info and info.level) then return nil end
  local parts = {}
  if info.kind then parts[#parts + 1] = info.kind end
  parts[#parts + 1] = (GC.L["item level %d"]):format(info.level)
  if info.requires then parts[#parts + 1] = (GC.L["requires %d"]):format(info.requires) end
  return table.concat(parts, " · ")
end

--- A version's suffix ("of Power") from its full name and the item's: nil when the version's name
-- does not start with the item's.
function DW.Suffix(versionName, baseName)
  if type(versionName) ~= "string" or type(baseName) ~= "string" or baseName == "" then return nil end
  if #versionName <= #baseName + 1 or versionName:sub(1, #baseName + 1) ~= baseName .. " " then return nil end
  local suffix = versionName:sub(#baseName + 2):match("^%s*(.-)%s*$")
  return suffix ~= "" and suffix or nil
end

-- The receipt's own icons; a row about the item itself draws the item's ("item", "itemDim").
DW.ICONS = {
  pay = "Interface\\Icons\\INV_Misc_Coin_02",
  vendor = "Interface\\Icons\\INV_Misc_Bag_10",
  sold = "Interface\\Icons\\INV_Misc_PocketWatch_01",
  chance = "Interface\\Icons\\INV_Scroll_03",
}

--- The buy window's receipt (owner, 2026-12-01: "everything is there but not where I would want
-- it"; of three layouts he took the receipt): every figure once, one row each in one grid, the icon,
-- what it is (and a line under it), the amount on the right. Two sections, THE PRICE and HOW IT
-- SELLS, each left out when it has no row. `o`:
--   state    DealCard's state ("buy", "warn", "refuse"); only a buy says what you pay
--   pay      what the buy costs in all, copper;  qty  how many it buys (1 when unknown)
--   ref      what one sells for: the AH value, or what a vendor pays when `kind` is "vendor"
--   kind     the row's Forever kind ("market", "vendor", ...)
--   vendorUnit  what a vendor pays for one
--   sales    { sales, median, perDay, hours } the row's sales (its version's, else the item's)
--   chance   the share of listings that sell, 0..100
--   suffixed, base, whole   a version with a suffix, the item's name, and any version's median
--   single, up, total       a single lot, how many of its version are up, and of every version
-- Each row { key, icon (a path, or "item"/"itemDim"), label, sub, value, tone ("gold", "profit",
-- "dim" or nil) }; amounts in the game's coins (GC.Util.Money).
function DW.Receipt(o)
  if type(o) ~= "table" then return {} end
  local Money, I = GC.Util.Money, DW.ICONS
  local qty = positive(o.qty) and o.qty or 1
  local buy = o.state == "buy"
  local sales = type(o.sales) == "table" and o.sales or nil
  local price, sells = {}, {}
  if buy and positive(o.pay) then
    price[#price + 1] = { key = "pay", icon = I.pay, label = GC.L["You pay"], value = Money(o.pay), tone = "gold",
      sub = qty > 1 and (GC.L["%d units"]):format(qty) or nil }
  end
  if o.kind ~= "vendor" and positive(o.ref) then
    -- The week's sales say where the price comes from only when it is their middle.
    local sub
    if sales and positive(sales.sales) and sales.median == o.ref then
      sub = sales.sales == 1 and GC.L["its one sale this week"]
        or (GC.L["half of its %s sales this week went higher"]):format(count(sales.sales))
    end
    if qty > 1 then sub = sub and (GC.L["each"] .. " · " .. sub) or GC.L["each"] end
    price[#price + 1] = { key = "sells", icon = "item", sub = sub, value = Money(o.ref), tone = buy and "profit" or nil,
      label = o.suffixed and GC.L["This version sells for"] or GC.L["Sells for"] }
  end
  if o.suffixed and positive(o.whole) and type(o.base) == "string" and o.base ~= "" then
    price[#price + 1] = { key = "whole", icon = "itemDim", label = (GC.L["%s (any)"]):format(o.base),
      sub = GC.L["every version, middle of the week"], value = Money(o.whole), tone = "dim" }
  end
  local vendorUnit = o.kind == "vendor" and o.ref or o.vendorUnit
  if positive(vendorUnit) then
    local pays = vendorUnit * qty
    price[#price + 1] = { key = "vendor", icon = I.vendor, label = GC.L["A vendor pays"], value = Money(pays),
      sub = o.kind ~= "vendor" and GC.L["if it does not sell"] or nil,
      tone = positive(o.pay) and pays >= o.pay and "profit" or "dim" }
  end
  if sales and type(sales.sales) == "number" then
    local days = math.max(1, math.floor((sales.hours or 168) / 24 + 0.5))
    sells[#sells + 1] = { key = "sold", icon = I.sold, value = count(sales.sales), sub = DW.PerDayText(sales.perDay),
      label = days == 7 and GC.L["Sold this week"] or (GC.L["Sold in %d days"]):format(days) }
  end
  if type(o.chance) == "number" and o.chance >= 0 and o.chance <= 100 then
    sells[#sells + 1] = { key = "chance", icon = I.chance, label = GC.L["Listings that sell"],
      value = ("%d%%"):format(math.floor(o.chance + 0.5)) }
  end
  if o.single and positive(o.up) then
    local parts = { o.up == 1 and GC.L["this is the only one"] or GC.L["this one is the cheapest"] }
    if o.suffixed and positive(o.total) then parts[2] = (GC.L["%s listed across all versions"]):format(count(o.total)) end
    sells[#sells + 1] = { key = "up", icon = "item", label = GC.L["Listed now"], value = count(o.up),
      sub = table.concat(parts, " · ") }
  end
  local out = {}
  if #price > 0 then out[#out + 1] = { title = GC.L["THE PRICE"], rows = price } end
  if #sells > 0 then out[#out + 1] = { title = GC.L["HOW IT SELLS"], rows = sells } end
  return out
end
