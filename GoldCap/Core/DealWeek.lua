local _, GC = ...

-- What WoW: Forever's DEALS board and buy window say about how an item sells: the SELLS column, the
-- line under a row's name, the window's header line, its sentence for a version priced on its own
-- sales, SOLD THIS WEEK (the price bar and its three figures) and ON THE AUCTION HOUSE NOW. Plain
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

local function money(copper) return GC.Util.FormatMoney(copper) end
local function count(n) return GC.DealCard.Count(n) end

-- The share of the bar past its largest figure: a dot at the very end reads as clipped.
DW.BAR_HEADROOM = 1.12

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

--- The buy window's caps line under the name, for a piece of gear: "ONE-HANDED SWORDS · ITEM LEVEL
-- 16 · REQUIRES 11". nil for an item that is no gear, or not loaded.
function DW.Header(info)
  if not (info and info.level) then return nil end
  local parts = {}
  if info.kind then parts[#parts + 1] = GC.Util.Upper(info.kind) end
  parts[#parts + 1] = (GC.L["ITEM LEVEL %d"]):format(info.level)
  if info.requires then parts[#parts + 1] = (GC.L["REQUIRES %d"]):format(info.requires) end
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

--- The last word of an item's name, in small letters: "shortsword" for "Raider Shortsword".
function DW.LastWord(name)
  local word = type(name) == "string" and name:match("(%S+)%s*$") or nil
  return word and word:lower() or nil
end

--- The window's sentence for a version priced on its own sales: what any of the item sells for,
-- then how often this version sold and for how much. `o`: { base (the item's name), whole (the item's
-- median), sales (this version's sales), median (this version's) }. nil without the version's figures.
function DW.Sentence(o)
  if type(o) ~= "table" or not (positive(o.sales) and positive(o.median)) then return nil end
  local out = {}
  if type(o.base) == "string" and positive(o.whole) then
    out[1] = (GC.L["Priced like any %s (%s in the middle this week)."]):format(o.base, money(o.whole))
  end
  if o.sales == 1 then
    out[#out + 1] = (GC.L["This version sold once, for %s."]):format(money(o.median))
  else
    out[#out + 1] = (GC.L["This version sold %s times, half of them for more than %s."]):format(
      count(o.sales), money(o.median))
  end
  return table.concat(out, " ")
end

--- SOLD THIS WEEK's bar: every position a share of its width (0..1), on a scale from 0 to the
-- largest of the median, the lot and the whole item's median, times BAR_HEADROOM. `o`: { median,
-- p25, lot (what one costs), whole (the whole item's median, for a version with a suffix), word
-- (the item's last word) }. { from, to, range (the label under the green part), pay, payLabel,
-- whole, wholeLabel }, a part nil without its figure; nil without a median.
function DW.Bar(o)
  if type(o) ~= "table" or not positive(o.median) then return nil end
  local top = math.max(o.median, positive(o.lot) and o.lot or 0, positive(o.whole) and o.whole or 0) * DW.BAR_HEADROOM
  local bar = { to = o.median / top }
  if positive(o.p25) and o.p25 < o.median then
    bar.from = o.p25 / top
    bar.range = (GC.L["half sold from %s to %s"]):format(money(o.p25), money(o.median))
  else
    bar.from = bar.to
    bar.range = (GC.L["half sold for more than %s"]):format(money(o.median))
  end
  if positive(o.lot) then
    bar.pay = o.lot / top
    bar.payLabel = (GC.L["YOU PAY %s"]):format(money(o.lot))
  end
  if positive(o.whole) then
    bar.whole = o.whole / top
    bar.wholeLabel = type(o.word) == "string"
      and (GC.L["any %s, middle %s"]):format(o.word, money(o.whole))
      or (GC.L["every version, middle %s"]):format(money(o.whole))
  end
  return bar
end

--- Where a label of `textW` pixels goes on a bar `width` wide, to stand over the point at share
-- `at`: centred on it, slid in to start at 0 or end at `width` where it would run off an edge.
function DW.Place(at, textW, width)
  local left = at * width - textW / 2
  return math.floor(math.max(0, math.min(width - textW, left)) + 0.5)
end

--- SOLD THIS WEEK's three figures, each { value, label }: how many sold in the tape's days, units a
-- day, and how many lots sell. A figure the payload lacks is left out.
function DW.Stats(sales, chance)
  local out = {}
  if type(sales) ~= "table" then return out end
  if type(sales.sales) == "number" then
    local days = math.max(1, math.floor((sales.hours or 168) / 24 + 0.5))
    out[#out + 1] = { value = count(sales.sales), label = (GC.L["sold in %d days"]):format(days) }
  end
  if type(sales.perDay) == "number" then
    out[#out + 1] = { value = sales.perDay < 1 and "<1" or "~" .. count(sales.perDay), label = GC.L["a day"] }
  end
  if type(chance) == "number" and chance >= 0 and chance <= 100 then
    out[#out + 1] = { value = ("%d%%"):format(math.floor(chance + 0.5)), label = GC.L["of listings sell"] }
  end
  return out
end

--- ON THE AUCTION HOUSE NOW's two lines: how many of this version are up, and, for a version with a
-- suffix, how many of the item in every version. `o`: { up (lots of this version), suffix ("of Power",
-- nil for none or unknown), suffixed, base (the item's name), total (every version's) }. Each nil
-- without its figure.
function DW.UpLines(o)
  if type(o) ~= "table" or not positive(o.up) then return nil, nil end
  local first
  if o.up == 1 then
    first = o.suffix and (GC.L["One %s up, this one: after you buy, none is listed."]):format(o.suffix)
      or GC.L["One up, this one: after you buy, none is listed."]
  else
    first = o.suffix and (GC.L["%s %s up, this one the cheapest."]):format(count(o.up), o.suffix)
      or (GC.L["%s up, this one the cheapest."]):format(count(o.up))
  end
  local second = o.suffixed and type(o.base) == "string" and positive(o.total)
    and (GC.L["%s, every version: %s up."]):format(o.base, count(o.total)) or nil
  return first, second
end

--- What of the window fits `room` pixels over the blocks always shown (`fixed`): SOLD THIS WEEK
-- (`week` tall), ON THE AUCTION HOUSE NOW with its first line (`up`) and its second (`line2` more).
-- The second line goes first, then the block, then SOLD THIS WEEK. Answers (weekShown, upLines):
-- upLines 2, 1 or 0. A room not known yet (nil: the panel has no height) holds everything.
function DW.Fit(room, fixed, week, up, line2)
  week, up, line2 = week or 0, up or 0, line2 or 0
  local lines = up > 0 and (line2 > 0 and 2 or 1) or 0
  if type(room) ~= "number" then return true, lines end
  if fixed + week + up + line2 <= room then return true, lines end
  if lines > 0 and fixed + week + up <= room then return true, 1 end
  return fixed + week <= room, 0
end
