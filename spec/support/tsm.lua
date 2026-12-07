-- TradeSkillMaster as GoldCap reads it, for specs: the three TSM_API functions Services/TsmMove.lua
-- calls and TSM's saved table. Only what TSM 4.15.10 has (App/API.lua and the settings schema): each
-- function raises where the real one does (a colon call, a result that is not a table, an item
-- string that is not `i:`/`p:`), and GetCustomPriceValue answers nil for no value or zero, as
-- TSM's CustomString.GetValue does without allowZero.
local tsm = {}

-- `profiles` = { [name] = { groups, items, operations } }; `opts` = { active, shared (operations
-- for every profile, "global operations" on), legacyShared (the same under its name before
-- settings version 121), lastCharacter, prices = { [expr] = value or { [itemString] = value } or
-- function(itemString) } }. Installs _G.TSM_API and _G.TradeSkillMasterDB and answers both, plus a
-- log of the price calls.
function tsm.install(profiles, opts)
  opts = opts or {}
  local db = { _version = 155, _currentProfile = {}, _scopeKeys = { profile = {} } }
  for name, p in pairs(profiles) do
    table.insert(db._scopeKeys.profile, name)
    db["p@" .. name .. "@userData@groups"] = p.groups
    db["p@" .. name .. "@userData@items"] = p.items
    db["p@" .. name .. "@userData@operations"] = p.operations
  end
  table.sort(db._scopeKeys.profile)
  if opts.shared or opts.legacyShared then
    db["g@ @coreOptions@globalOperations"] = true
    if opts.shared then db["g@ @userData@sharedOperations"] = opts.shared end
    if opts.legacyShared then db["g@ @userData@operations"] = opts.legacyShared end
  end
  db["g@ @internalData@lastCharacter"] = opts.lastCharacter or "???"

  local calls = {}
  local api = {}
  local function check(first)
    if first == api then error("Invalid usage of colon operator to call TSM_API function", 3) end
  end
  function api.GetActiveProfile()
    if opts.notReady then error("attempt to index a nil value", 2) end
    return opts.active or "Default"
  end
  function api.GetProfiles(result)
    check(result)
    if type(result) ~= "table" then error("Invalid 'result' argument type (must be a table)", 2) end
    for _, name in ipairs(db._scopeKeys.profile) do table.insert(result, name) end
    return result
  end
  function api.GetCustomPriceValue(customPriceStr, itemString)
    check(customPriceStr)
    if type(customPriceStr) ~= "string" then error("Invalid 'customPriceStr' argument type", 2) end
    if type(itemString) ~= "string" or not itemString:match("^[ip]:%d+") then
      error("Invalid 'itemString' argument type (must be a TSM item string): " .. tostring(itemString), 3)
    end
    calls[#calls + 1] = customPriceStr .. "|" .. itemString
    local price = (opts.prices or {})[customPriceStr]
    local value
    if type(price) == "function" then
      value = price(itemString)
    elseif type(price) == "table" then
      value = price[itemString]
    else
      value = price
    end
    if not value or value == 0 then return nil, "No value." end
    return value
  end
  _G.TSM_API = api
  _G.TradeSkillMasterDB = db
  return api, db, calls
end

function tsm.uninstall()
  _G.TSM_API = nil
  _G.TradeSkillMasterDB = nil
end

-- An operation's settings with TSM's three common keys.
function tsm.op(fields)
  fields.ignorePlayer = fields.ignorePlayer or {}
  fields.ignoreFactionrealm = fields.ignoreFactionrealm or {}
  fields.relationships = fields.relationships or {}
  return fields
end

-- A profile as TSM saves one by default: the root runs "#Default" for Shopping, Sniper, Auctioning
-- and Crafting, each group a copy of its parent's list; `items` = { [itemString] = path }.
function tsm.profile(paths, items)
  local function inherits()
    return { Auctioning = { "#Default" }, Shopping = { "#Default" }, Sniper = { "#Default" }, Crafting = { "#Default" },
      Mailing = {}, Vendoring = {}, Warehousing = {} }
  end
  local groups = {
    [""] = { Auctioning = { "#Default", override = true }, Shopping = { "#Default", override = true },
      Sniper = { "#Default", override = true }, Crafting = { "#Default", override = true },
      Mailing = { override = true }, Vendoring = { override = true }, Warehousing = { override = true } },
  }
  for _, path in ipairs(paths) do groups[path] = inherits() end
  return {
    groups = groups,
    items = items or {},
    operations = {
      Auctioning = { ["#Default"] = tsm.op({ duration = 2, postCap = "5", keepQuantity = "0", minPrice = "check(dbmarket, 0.25*dbmarket)" }) },
      Shopping = { ["#Default"] = tsm.op({ restockQuantity = "0", maxPrice = "dbmarket" }) },
      Sniper = { ["#Default"] = tsm.op({ belowPrice = "0.5*DBRegionMarketAvg" }) },
      Crafting = { ["#Default"] = tsm.op({ minRestock = "1", maxRestock = "3" }) },
      Mailing = {}, Vendoring = {}, Warehousing = {},
    },
  }
end

return tsm
