local _, GC = ...

-- WoW: Forever: the kinds of item DEALS' ITEMS board is narrowed to. A player asked for a list of
-- weapons, armor, recipes and so on, several at once, where the board only says ITEMS (Discord,
-- 09.12.2026); the owner chose that the sniper reads only what is ticked, and that the gear flips
-- follow the ticks too: «на доске ровно то, что выбрано».
--
-- Weapons, the four armor kinds and pets (Miscellaneous / CompanionPet, 15/2: 92 items so filed on
-- build 1.60.1.71309, the Cat Carriers among them) are the gear loop's parts (Core/ForeverGearLoop.lua's
-- C.PARTS, by name), so a choice of them is what the loop reads between scans; its ring of blue and
-- purple gear reads the gear among them. Recipes (class 9) and other items only reach the board
-- through the full scan, so their ticks only hide rows.
--
-- The save (GoldCapDB.forever.itemsKinds, Forever only, account-wide) keeps an unticked kind as
-- false and nothing else: no key is a tick, so a new kind arrives ticked. A choice that ticks
-- nothing, which the menu never writes, reads as everything ticked.
--
-- Pure: no client call, no clock.
GC.ForeverKinds = GC.ForeverKinds or {}
local K = GC.ForeverKinds
local Loop = GC.ForeverGearLoop

-- The menu's order. The first five and pets are C.PARTS' names.
K.LIST = { "weapons", "cloth", "leather", "mail", "rest", "recipes", "pets", "other" }

local KNOWN = {}
for _, kind in ipairs(K.LIST) do KNOWN[kind] = true end

--- The kind of an item of `classID` and `subClassID` (C_Item.GetItemInfoInstant's).
function K.Of(classID, subClassID)
  local part = Loop.PartOf(classID, subClassID)
  if part then return Loop.C.PARTS[part].name end
  if classID == 9 then return "recipes" end
  return "other"
end

--- The kinds `prefs` (GC.ForeverScan.Prefs()) ticks, as a set.
function K.Ticked(prefs)
  local saved = type(prefs) == "table" and prefs.itemsKinds or nil
  if type(saved) ~= "table" then saved = {} end
  local ticked, any = {}, false
  for _, kind in ipairs(K.LIST) do
    if saved[kind] ~= false then
      ticked[kind] = true
      any = true
    end
  end
  if any then return ticked end
  for _, kind in ipairs(K.LIST) do ticked[kind] = true end
  return ticked
end

--- Whether some kind is unticked.
function K.Narrowed(ticked)
  for _, kind in ipairs(K.LIST) do
    if not ticked[kind] then return true end
  end
  return false
end

--- The ticked kinds as one string, for telling one choice from another.
function K.Key(ticked)
  local out = {}
  for _, kind in ipairs(K.LIST) do
    if ticked[kind] then out[#out + 1] = kind end
  end
  return table.concat(out, ",")
end

--- Ticks or unticks `kind` in `prefs`. False, writing nothing, for a kind it does not know and for
--- the last one ticked.
function K.Toggle(prefs, kind)
  if type(prefs) ~= "table" or not KNOWN[kind] then return false end
  -- Written again whole from what is read, so a save that ticked nothing (read as everything)
  -- loses one kind, as it shows.
  local ticked = K.Ticked(prefs)
  if ticked[kind] then
    ticked[kind] = nil
    if next(ticked) == nil then return false end
  else
    ticked[kind] = true
  end
  local saved = {}
  for _, k in ipairs(K.LIST) do
    if not ticked[k] then saved[k] = false end
  end
  prefs.itemsKinds = next(saved) ~= nil and saved or nil
  return true
end

function K.TickAll(prefs)
  if type(prefs) == "table" then prefs.itemsKinds = nil end
end

--- The next part of C.PARTS after `after` (0 for the first) the choice reads, nil for none.
function K.NextPart(ticked, after)
  for i = (after or 0) + 1, #Loop.C.PARTS do
    if ticked[Loop.C.PARTS[i].name] then return i end
  end
  return nil
end

--- The ring the choice reads: today's (C.RING) with all gear ticked, the ticked parts' classes and
--- subclasses with its qualities otherwise, nil with no gear ticked.
function K.Ring(ticked)
  local filters, all = {}, true
  for _, part in ipairs(Loop.C.PARTS) do
    if not part.notGear then
      if ticked[part.name] then
        for _, f in ipairs(part.itemClassFilters) do filters[#filters + 1] = f end
      else
        all = false
      end
    end
  end
  if all then return Loop.C.RING end
  if #filters == 0 then return nil end
  return { name = "ring", itemClassFilters = filters, filters = Loop.C.RING.filters }
end

--- What the menu's face says: "all", the one kind ticked, or how many are.
function K.Face(ticked)
  local n, one = 0, nil
  for _, kind in ipairs(K.LIST) do
    if ticked[kind] then n, one = n + 1, kind end
  end
  if n == #K.LIST then return "all" end
  if n == 1 then return one end
  return n
end
