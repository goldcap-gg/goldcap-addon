-- GoldCap/Core/HeroIndex.lua: the auction house's gear, read once per scan for HERO's engine
-- (Core/HeroEngine.lua). WoW: Forever only (GoldCap_Camelot.toc).
--
-- One index per scan, known by the gear table itself and its `at`: the scan writes a new table on
-- every save and after the late-link pass, with the same `at`, and a browse top-up restamps `at` in
-- place, so neither alone says the items are the same. Items go in a fixed order (their ids,
-- sorted). Each item's kind is read once (driver.instant: GetItemInfoInstant), and each lot of a
-- kind HERO weighs is decoded into an entry with its item string, kept per unit: a slot group, or
-- both hands, or both fingers, whose lots share item strings (one sword is the same piece in either
-- hand). What the client answers for an entry (driver.info, driver.stats) the engine reads and keeps
-- on it. What a character wants and the scores are not kept here: they move with the character.
local _, GC = ...

GC.HeroIndex = GC.HeroIndex or {}
local I = GC.HeroIndex

GC.HeroProf = GC.HeroProf or { on = false }
local Prof = GC.HeroProf

-- The unit a slot group is weighed in: the off hand with the main hand, the second finger with the
-- first, every other group alone.
local UNIT = { OFFHAND = "MAINHAND", FINGER2 = "FINGER1" }
function I.UnitOf(group) return UNIT[group] or group end

local Index = {}
Index.__index = Index

-- A new index of `gear` (the scan's { v, at, items }), read through `driver` (its instant), with
-- nothing read yet: Step reads it.
function I.New(gear, driver)
  local ids = {}
  for id in pairs(gear.items) do ids[#ids + 1] = id end
  table.sort(ids)
  return setmetatable({ gear = gear, at = gear.at, driver = driver, ids = ids, nextAt = 1, items = {},
    units = {}, unitItems = {}, groups = {}, lots = 0 }, Index)
end

-- Whether this index is `gear`'s: the same table, at the same `at`.
function Index:For(gear) return self.gear == gear and self.at == gear.at end

-- Whether every item is read, and how many are not yet.
function Index:Done() return self.nextAt > #self.ids end
function Index:Left() return #self.ids - self.nextAt + 1 end

-- How many items the scan holds.
function Index:Count() return #self.ids end

-- How many items of `unit` are read so far.
function Index:ItemsOf(unit) return self.unitItems[unit] or 0 end

-- Reads items in order until all are read or stop(n), asked after each item with its work (one,
-- and one per lot decoded), says to stop. stop nil: to the end. True once every item is read.
function Index:Step(stop)
  local U, Gear = GC.ForeverUpgrades, GC.ForeverGear
  while self.nextAt <= #self.ids do
    local id = self.ids[self.nextAt]
    self.nextAt = self.nextAt + 1
    local equipLoc, classID, subclassID = self.driver.instant(id)
    local first, second = U.GROUP_OF[equipLoc], U.SECOND_OF[equipLoc]
    local n = 0
    if first or second then
      local unit = I.UnitOf(first or second)
      local item = { id = id, equipLoc = equipLoc, unit = unit, entries = {} }
      local lots = Gear.Decode(self.gear.items[id])
      n = #lots
      self.units[unit] = self.units[unit] or {}
      for _, lot in ipairs(lots) do
        local e = { id = id, equipLoc = equipLoc, classID = classID, subclassID = subclassID, lot = lot,
          str = Gear.ItemString(id, lot), first = first, second = second, unit = unit }
        item.entries[#item.entries + 1] = e
        local list = self.units[unit]
        list[#list + 1] = e
        for _, g in ipairs({ first, second }) do
          self.groups[g] = self.groups[g] or {}
          self.groups[g][#self.groups[g] + 1] = e
        end
      end
      self.items[id] = item
      self.unitItems[unit] = (self.unitItems[unit] or 0) + 1
      self.lots = self.lots + n
      if Prof.on then Prof.Count("lots", n) end
    end
    if stop and stop(1 + n) then break end
  end
  return self:Done()
end
