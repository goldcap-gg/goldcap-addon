-- Items goldcap.gg says this character's market keeps losing on or cannot sell. The Companion
-- writes them into this install's GoldCap_AppData.stopList (WoW: Forever only):
--   { v = 1, at = <unix>, markets = { ["<realm>|<faction>"] = { { i, r, g, n, t }, ... } } }
-- `i` the item, `r` "losing" or "stuck", `g` the copper lost, `n` the lots, `t` when the newest of
-- them was listed. A trap (`r` "trap") is a price, not the item: lots bought at `p` copper a unit or
-- more came back for `n` GoldCap players, and at `g` they mostly sold; it hides a row only at `p` and
-- up. DEALS hides such an item the way it hides one the player hid (UI/SniperFrame.lua
-- GC.Sniper._ItemHidden) until the player shows it again from its check panel, which holds for as
-- long as the entry keeps the same `t` (settings.sniper.stopListShown[itemID] = t). Read into
-- memory at load, never written to the save.
local _, GC = ...

local StopList = { markets = {} }
GC.StopList = StopList

local REASONS = { losing = true, stuck = true, trap = true }
local FACTIONS = { Alliance = true, Horde = true }

local function whole(v) return type(v) == "number" and v == math.floor(v) and v >= 0 and v < 2 ^ 53 end

local function parsed(e)
  if type(e) ~= "table" or not (whole(e.i) and e.i > 0 and REASONS[e.r] and whole(e.g) and whole(e.n)
      and e.n > 0 and whole(e.t)) then
    return nil
  end
  if e.r == "trap" and not (whole(e.p) and e.p > 0) then return nil end
  return { itemID = e.i, reason = e.r, copper = e.g, lots = e.n, listedAt = e.t,
    from = e.r == "trap" and e.p or nil }
end

--- `raw` (GoldCap_AppData.stopList) as { [marketKey] = { [itemID] = entry } }. Anything but
--- version 1 is none; a malformed entry is dropped alone.
function StopList.Parse(raw)
  local out = {}
  if type(raw) ~= "table" or raw.v ~= 1 or type(raw.markets) ~= "table" then return out end
  for key, list in pairs(raw.markets) do
    if type(key) == "string" and type(list) == "table" then
      local items = {}
      for _, e in ipairs(list) do
        local entry = parsed(e)
        -- One entry an item: the first, but a trap gives way to an entry that hides at any price.
        local held = entry and items[entry.itemID]
        if entry and (not held or held.reason == "trap" and entry.reason ~= "trap") then items[entry.itemID] = entry end
      end
      out[key] = items
    end
  end
  return out
end

--- At load: this install's stop list, from `appData` (_G.GoldCap_AppData). No key, no list.
function StopList.Adopt(appData)
  StopList.markets = StopList.Parse(type(appData) == "table" and appData.stopList or nil)
  StopList._key = nil
end

--- "<realm>|<faction>" of the character at the keyboard, or nil while the client cannot say. The
--- realm is what follows the last "-" of the key the ledger writes (GC.Game.CharacterKey). Only
--- an answer is remembered: the character does not change within a session.
function StopList.MarketKey()
  if StopList._key then return StopList._key end
  if not GC.Game.IsForever(GC.Game.Passport()) then return nil end
  local char = GC.Game.CharacterKey()
  local realm = type(char) == "string" and char:match("%-([^%-]+)$")
  local faction = GC.Util.Ask(_G.UnitFactionGroup, "player")
  if not (realm and FACTIONS[faction]) then return nil end
  StopList._key = realm .. "|" .. faction
  return StopList._key
end

--- The current market's entries by itemID, or nil.
function StopList.ForCurrent()
  if next(StopList.markets) == nil then return nil end
  local key = StopList.MarketKey()
  return key and StopList.markets[key] or nil
end

local function shownTable()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return cfg, cfg and cfg.stopListShown
end

--- The entry that keeps `itemID` bought at `unitPrice` copper a unit off the board now, or nil: none
--- for this market, a trap above that price (or with no price), or the player showed it again since
--- that entry was listed.
function StopList.Hiding(itemID, unitPrice)
  local list = StopList.ForCurrent()
  local entry = list and list[itemID]
  if not entry then return nil end
  if entry.from and not (type(unitPrice) == "number" and unitPrice >= entry.from) then return nil end
  local _, shown = shownTable()
  if shown and shown[itemID] == entry.listedAt then return nil end
  return entry
end

--- The player shows `itemID` (at `unitPrice`) again, until goldcap.gg lists it anew.
function StopList.Show(itemID, unitPrice)
  local entry = StopList.Hiding(itemID, unitPrice)
  local cfg = shownTable()
  if not (entry and cfg) then return end
  cfg.stopListShown = cfg.stopListShown or {}
  cfg.stopListShown[itemID] = entry.listedAt
end

--- Why `itemID` at `unitPrice` is off the board, in a sentence, or nil.
function StopList.Reason(itemID, unitPrice)
  local entry = StopList.Hiding(itemID, unitPrice)
  if not entry then return nil end
  if entry.reason == "trap" then
    return GC.L["%d GoldCap players' lots at %s or more came back; at %s they sell"]:format(entry.lots,
      GC.Util.Money(entry.from), GC.Util.Money(entry.copper))
  end
  if entry.reason == "losing" then
    return GC.L["goldcap.gg: you lost %s on %d lots of this item"]:format(GC.Util.Money(entry.copper), entry.lots)
  end
  return GC.L["%d lots unsold for 14 days"]:format(entry.lots)
end
