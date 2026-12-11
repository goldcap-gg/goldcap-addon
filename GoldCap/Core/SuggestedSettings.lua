-- DEALS settings goldcap.gg suggests for this character's market, from its sales there. The
-- Companion writes them into this install's GoldCap_AppData.suggestedSettings (WoW: Forever only):
--   { v = 1, at = <unix>, markets = { ["<realm>|<faction>"] = { settings = { ... }, why = { ... } } } }
-- The settings screen offers them on a card of their own (UI/SettingsFrame.lua), and nothing
-- changes until the player applies them. Read into memory at load, never written to the save.
local _, GC = ...

local Suggested = { markets = {} }
GC.SuggestedSettings = Suggested

-- The settings a suggestion may carry, in the order the card shows them.
Suggested.KEYS = { "foreverCommodityMinimumProfitCopper", "foreverMinimumProfitCopper", "maxCapitalShare",
  "maxQuantity", "postDuration" }
-- Why a value is suggested; the card words each one (UI/SettingsFrame.lua).
Suggested.REASONS = { raise_floor_losses = true, lower_floor_fast_market = true, wallet_band = true,
  duration_24h = true, duration_8h = true, quantity_cap = true }

local KNOWN = {}
for _, key in ipairs(Suggested.KEYS) do KNOWN[key] = true end

local function number(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end

local function parsed(m)
  if type(m) ~= "table" or type(m.settings) ~= "table" then return nil end
  local settings, why, any = {}, {}, false
  for key, value in pairs(m.settings) do
    if KNOWN[key] and number(value) then settings[key], any = value, true end
  end
  if not any then return nil end
  for key, code in pairs(type(m.why) == "table" and m.why or {}) do
    if settings[key] ~= nil and Suggested.REASONS[code] then why[key] = code end
  end
  return { settings = settings, why = why }
end

--- `raw` (GoldCap_AppData.suggestedSettings) as { [marketKey] = { settings, why } }. Anything but
--- version 1 is none; a market with no setting it can use is dropped alone.
function Suggested.Parse(raw)
  local out = {}
  if type(raw) ~= "table" or raw.v ~= 1 or type(raw.markets) ~= "table" then return out end
  for key, m in pairs(raw.markets) do
    if type(key) == "string" then out[key] = parsed(m) end
  end
  return out
end

--- At load: this install's suggestions, from `appData` (_G.GoldCap_AppData). No key, none.
function Suggested.Adopt(appData)
  Suggested.markets = Suggested.Parse(type(appData) == "table" and appData.suggestedSettings or nil)
end

--- The suggestion for the character's market (GC.StopList.MarketKey), or nil.
function Suggested.ForCurrent()
  if next(Suggested.markets) == nil then return nil end
  local key = GC.StopList and GC.StopList.MarketKey()
  return key and Suggested.markets[key] or nil
end
