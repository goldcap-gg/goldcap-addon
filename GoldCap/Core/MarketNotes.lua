-- What goldcap.gg learned of this character's market from the deals of every GoldCap player. The
-- Companion writes it into this install's GoldCap_AppData.marketNotes (WoW: Forever only):
--   { v = 1, at = <unix>, markets = { ["<realm>|<faction>"] = { [itemID] = { crowd, pace, hot } } } }
-- `crowd` the GoldCap players with the item up now (3 and more), `pace` { { copper a unit, hours to
-- sell }, ... } cheapest first, `hot` that it sells out fast; each may be missing. DEALS says the
-- first and the last under a row's name (UI/SniperFrame.lua's _RowNotes), SELL the pace at the post's
-- price (UI/SellPace_Camelot.lua). Read into memory at load, never written to the save.
local _, GC = ...

local Notes = { markets = {} }
GC.MarketNotes = Notes

local function whole(v) return type(v) == "number" and v == math.floor(v) and v >= 0 and v < 2 ^ 53 end
local function positive(v) return type(v) == "number" and v == v and v > 0 and v < math.huge end

local function parsed(n)
  if type(n) ~= "table" then return nil end
  local out = { crowd = whole(n.crowd) and n.crowd >= 3 and n.crowd or nil, hot = n.hot == true or nil }
  local pace = {}
  for _, band in ipairs(type(n.pace) == "table" and n.pace or {}) do
    if type(band) == "table" and whole(band[1]) and band[1] > 0 and positive(band[2]) then
      pace[#pace + 1] = { price = band[1], hours = band[2] }
    end
  end
  table.sort(pace, function(a, b) return a.price < b.price end)
  out.pace = pace[1] and pace or nil
  return (out.crowd or out.hot or out.pace) and out or nil
end

--- `raw` (GoldCap_AppData.marketNotes) as { [marketKey] = { [itemID] = note } }. Anything but
--- version 1 is none; a note with nothing it can use is dropped alone.
function Notes.Parse(raw)
  local out = {}
  if type(raw) ~= "table" or raw.v ~= 1 or type(raw.markets) ~= "table" then return out end
  for key, items in pairs(raw.markets) do
    if type(key) == "string" and type(items) == "table" then
      local notes = {}
      for itemID, n in pairs(items) do
        if whole(itemID) and itemID > 0 then notes[itemID] = parsed(n) end
      end
      out[key] = notes
    end
  end
  return out
end

--- At load: this install's notes, from `appData` (_G.GoldCap_AppData). No key, none.
function Notes.Adopt(appData)
  Notes.markets = Notes.Parse(type(appData) == "table" and appData.marketNotes or nil)
end

--- The note on `itemID` for the character's market (GC.StopList.MarketKey), or nil.
function Notes.For(itemID)
  if next(Notes.markets) == nil then return nil end
  local key = GC.StopList and GC.StopList.MarketKey()
  local notes = key and Notes.markets[key]
  return notes and notes[itemID] or nil
end

--- What a DEALS row says of `itemID`: how many GoldCap players sell it here, that it sells out fast.
--- nil with neither.
function Notes.RowText(itemID)
  local n = Notes.For(itemID)
  if not n then return nil end
  local crowd = n.crowd and GC.L["%d GoldCap players are already selling this here"]:format(n.crowd)
  local hot = n.hot and GC.L["sells out fast"]
  if crowd and hot then return crowd .. " · " .. hot end
  return crowd or hot or nil
end

--- Hours as SELL says them: "6 h" under two days, "2 days" from there.
function Notes.HoursText(hours)
  local h = math.max(1, math.floor(hours + 0.5))
  if h < 48 then return GC.L["%d h"]:format(h) end
  return GC.L["%d days"]:format(math.floor(h / 24 + 0.5))
end

--- How long `itemID` takes to sell at `unitPrice` copper a unit, by the band nearest that price (the
--- cheaper of two as near), as SELL's sentence; nil without a pace or a price.
function Notes.PaceText(itemID, unitPrice)
  local n = Notes.For(itemID)
  if not (n and n.pace and type(unitPrice) == "number" and unitPrice > 0) then return nil end
  local best
  for _, band in ipairs(n.pace) do
    if not best or math.abs(band.price - unitPrice) < math.abs(best.price - unitPrice) then best = band end
  end
  return GC.L["about %s to sell at this price"]:format(Notes.HoursText(best.hours))
end
