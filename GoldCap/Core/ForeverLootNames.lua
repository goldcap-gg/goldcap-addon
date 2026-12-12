local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc): what the loot recorder's sources are called, and which
-- instance they were met in. Core/ForeverLoot.lua's rows hold ids alone and their readers are
-- strict, so the names have a table of their own (Core/ForeverNames.lua's foreverNames is the items'):
--   GoldCapDB.foreverSourceNames = { v = 1, locale = "enUS",
--     names = { ["c:3100"] = "Elder Mottled Boar", ["o:1618"] = "Peacebloom" },
--     at = { ["c:10508"] = 289 },                              -- the instance it was looted in
--     instances = { [289] = { n = "Scholomance", size = 5 } } } -- its name, the most players it takes
-- The companion reads these fields. Another client language starts the table again. /gc loot off
-- stops this with the recorder, and /gc loot clear removes it.
--
-- A creature's name is its tooltip's first line, asked by GUID, once an id a session. Measured in
-- the game 2026-12-12 (build 71346): right at once in 14 of 14, nothing secret. An object has no
-- such tooltip to count on: its name is the target of the player's own cast, and only of the cast
-- that opened the window. What the client does not answer, or hands as a secret, is not written.
-- Never a player's or a pet's name: only a Creature, Vehicle or GameObject GUID is named, and a
-- cast aimed at any unit is dropped.
GC.ForeverLootNames = GC.ForeverLootNames or {}
local LN = GC.ForeverLootNames

LN.C = {
  MAX = 3000,        -- names kept, and as many places
  CAST_WINDOW = 0.5, -- seconds from the cast's end to the window it opened (the recorder's SPELL_WINDOW)
}

local ask = GC.Util.Ask
local asked = {} -- creatures asked this session
local cast       -- the player's last cast: { target, guid, done = when it succeeded }

local function plain(v)
  local secret = _G.issecretvalue
  if type(v) == "nil" or type(secret) ~= "function" then return v end
  local ok, yes = pcall(secret, v)
  if ok and not yes then return v end
  return nil
end

local function aName(v)
  v = plain(v)
  if type(v) ~= "string" or v == "" or v == _G.UNKNOWNOBJECT or v == _G.UNKNOWN then return nil end
  return v
end

local function clock() return plain(ask(_G.GetTime)) or time() end

--- The instance the player is in: its id, name and the most players it takes; nil outside one, or
--- when the client does not say.
function LN.Instance()
  if plain(ask(_G.IsInInstance)) ~= true then return nil end
  local out = { pcall(_G.GetInstanceInfo) }
  local id = out[1] and plain(out[9]) or nil
  if type(id) ~= "number" then return nil end
  local size = plain(out[6])
  return id, aName(out[2]), (type(size) == "number" and size > 0) and size or nil
end

local function creatureName(guid)
  local info = _G.C_TooltipInfo
  local ok, name = pcall(function()
    local data = plain(info.GetHyperlink("unit:" .. guid))
    local lines = data and plain(data.lines)
    local first = lines and plain(lines[1])
    return first and aName(first.leftText)
  end)
  return ok and name or nil
end

local function add(t, key, value)
  if t[key] ~= nil then return end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  if n < LN.C.MAX then t[key] = value end
end

-- The save's table for the client's language, made on first use.
local function store()
  local root, locale = GC.ForeverScan.Root(), plain(ask(_G.GetLocale))
  if not root or type(locale) ~= "string" then return nil end
  local s = root.foreverSourceNames
  if type(s) ~= "table" or s.v ~= 1 or s.locale ~= locale or type(s.names) ~= "table" then
    s, asked = { v = 1, locale = locale, names = {}, at = {}, instances = {} }, {}
    root.foreverSourceNames = s
  end
  if type(s.at) ~= "table" then s.at = {} end
  if type(s.instances) ~= "table" then s.instances = {} end
  return s
end

-- Every unit a cast can be aimed at. An object is none of them, so a cast whose target is called as
-- one of them was no herb, vein or chest (softinteract is left out: it can be the object itself);
-- with a unit the client will not name, nobody can tell.
local UNITS = { "player", "pet", "target", "mouseover", "focus", "softenemy", "softfriend" }
for i = 1, 4 do
  UNITS[#UNITS + 1] = "party" .. i
  UNITS[#UNITS + 1] = "partypet" .. i
end
for i = 1, 40 do
  UNITS[#UNITS + 1] = "raid" .. i
  UNITS[#UNITS + 1] = "raidpet" .. i
end

-- Forever's names have a surname and a server can follow: the first word is what both have.
local function firstWord(s) return s:match("^[^%s%-]+") end

local function aimedAtUnit(target)
  for _, unit in ipairs(UNITS) do
    if plain(ask(_G.UnitExists, unit)) then
      local name = plain(ask(_G.UnitName, unit))
      if type(name) ~= "string" or name == target or firstWord(name) == firstWord(target) then return true end
    end
  end
  return false
end

--- UNIT_SPELLCAST_SENT (player): a cast begins.
function LN.OnCastSent(target, castGUID)
  cast = nil
  target, castGUID = aName(target), plain(castGUID)
  if not target or type(castGUID) ~= "string" or aimedAtUnit(target) then return end
  cast = { target = target, guid = castGUID }
end

--- UNIT_SPELLCAST_SUCCEEDED (player): that cast ended as it should.
function LN.OnCastSucceeded(castGUID)
  castGUID = plain(castGUID)
  if cast and type(castGUID) == "string" and castGUID == cast.guid then cast.done = clock() end
end

--- A loot window the recorder has read (GC.ForeverLoot.ReadWindow). Called only while it records.
function LN.OnWindow(window)
  if type(window) ~= "table" or window.fishing then return end
  local s = store()
  if not s then return end
  local found, objects, last = {}, 0, nil
  for _, slot in ipairs(window.slots) do
    for _, source in ipairs(slot.sources) do
      local guid = plain(source[1])
      local kind, id = GC.ForeverLoot.Source(guid)
      local key = kind and ("%s:%d"):format(kind, id) or nil
      if key and not found[guid] then
        found[guid] = key
        if kind == "o" then objects, last = objects + 1, key end
        if kind == "c" and not s.names[key] and not asked[key] then
          asked[key] = true
          local name = creatureName(guid)
          if name then add(s.names, key, name) end
        end
      end
    end
  end
  -- One object, opened by the cast that has just ended: with two, nobody can tell which it was.
  if objects == 1 and cast and cast.done and clock() - cast.done <= LN.C.CAST_WINDOW then
    add(s.names, last, cast.target)
  end
  if next(found) == nil then return end
  local id, name, size = LN.Instance()
  if not id then return end
  for _, key in pairs(found) do add(s.at, key, id) end
  if name and not s.instances[id] then s.instances[id] = { n = name, size = size } end
end

--- /gc loot clear.
function LN.Clear(root)
  asked = {}
  if type(root) == "table" then root.foreverSourceNames = nil end
end
