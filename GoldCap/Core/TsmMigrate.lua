local _, GC = ...

-- Moving from TradeSkillMaster in one step, as plain data: TSM's groups, the items in them and their
-- operations in; BUY lists and a snapshot of each group's selling rule out. No client call and no
-- TSM call lives here. Services/TsmMove.lua reads TSM's saved table, evaluates TSM prices, spreads
-- the work over frames and stores what this module builds; spec/tsm_migrate_spec.lua pins every
-- rule below. The shapes were read in TSM 4.15.10's own source:
--
--   groups      profile.userData.groups: [path] = { [Module] = { "name", ..., override = true|nil } }.
--               A path's levels are joined by a backtick, the root is "". A group without `override`
--               for a module runs its parent's operations (GroupOperation.lua,
--               InheritParentOperations); the root always runs its own.
--   items       profile.userData.items: [itemString] = path. An item string is `i:<id>`, with bonus
--               ids or at an item level (`i:<id>::i<level>`), or `p:<species>...` for a battle pet
--               (Core/ListStrings.lua's Token reads all of them).
--   operations  [Module][name] = settings. Every price and quantity in them is a TSM custom string
--               ("80% dbmarket", "5"), never copper. `relationships[key] = other` makes one setting
--               another operation's, followed to the end of the chain (Operation.lua,
--               UpdateFromRelationship); `ignorePlayer[characterKey]` and
--               `ignoreFactionrealm[factionrealm]` switch an operation off for a character
--               (Operation.IsIgnored). `who` names this character in TSM's own words.
--
-- What comes across:
--   BUY lists   one per group that holds items, named after its path ("Herbs: Midnight"). A line per
--               item: `q` the Shopping operation's restock quantity (1 without one), `cc` its maximum
--               price for one unit, or the Sniper operation's for a group with no Shopping operation,
--               `minIlvl` the level TSM keeps the item at, `ver` with `snap.keepVersions` (WoW: Forever,
--               Services/TsmMove.lua asks UI/BuyFrame_Camelot.lua) the random suffixes the group keeps
--               of it (Core/ListStrings.lua's header): none when it keeps the item itself, as TSM's
--               base string means any. A price TSM cannot work out is no `cc`: the
--               BUY tab's own limit applies, never a ceiling of nothing. A Shopping price with no
--               value does not fall back to the Sniper's: TSM's max() skips a missing source, so
--               without TSM's price data the default Sniper price is the vendor price
--               (CustomString CodeGen.lua's min/max template), a ceiling nothing on sale is under.
--   Snapshot    per group: its path, its items ("2589,190395:610", an id or id:level), and the
--               first Auctioning operation as a rule: `d` the duration index (1 to 3, the same index
--               on both games, whose hours differ), `pc` the post cap and `q = 1` when it is one,
--               `keep` the quantity kept back, `fp`/`fs` the minimum price as a percent of one price
--               source when it is written that simply. `skip` names what did not come across.
GC.TsmMigrate = {}
local M = GC.TsmMigrate

local LIM = { RESTOCK_MAX = 50000, RELATION_DEPTH = 32 }
-- The operations that come across, and so are not "left in TSM".
local MAPPED = { Shopping = true, Sniper = true, Auctioning = true }
-- TSM's duration setting: an index, or the 12/24/48 hours it was before (AuctioningOperation.lua,
-- SanitizeDuration).
local DURATION = { [1] = 1, [2] = 2, [3] = 3, [12] = 1, [24] = 2, [48] = 3 }

local function num(v)
  if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
  return v
end

--- A whole number written as a custom string ("5", " 10 ") or as a number, or nil for a formula.
function M.Whole(expr)
  local n = num(expr)
  if n then return (n >= 0 and n == math.floor(n)) and n or nil end
  if type(expr) ~= "string" then return nil end
  local digits = expr:match("^%s*(%d+)%s*$")
  return digits and #digits <= 9 and tonumber(digits) or nil
end

local function tidy(pct)
  pct = num(pct)
  if not pct or pct <= 0 then return nil end
  return math.floor(pct * 100 + 0.5) / 100
end

--- A price written as a percent of one price source, or as that source alone: "80% dbmarket",
--- "0.8 * DBMarket", "dbmarket * 0.8", "dbmarket". Answers the percent and the source in lower case,
--- or nil for anything else (a formula, a fixed amount).
function M.PercentOf(expr)
  if type(expr) ~= "string" then return nil end
  local s = expr:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  local word = "([%a_][%w_]*)"
  local source = s:match("^" .. word .. "$")
  if source then return 100, source end
  local pct
  pct, source = s:match("^(%d+%.?%d*) ?%% ?" .. word .. "$")
  if pct then
    pct = tidy(tonumber(pct))
    if pct then return pct, source end
    return nil
  end
  local factor
  factor, source = s:match("^(%d*%.?%d+) ?%* ?" .. word .. "$")
  if not factor then source, factor = s:match("^" .. word .. " ?%* ?(%d*%.?%d+)$") end
  pct = factor and tidy(tonumber(factor) and tonumber(factor) * 100)
  if pct then return pct, source end
  return nil
end

local function parentOf(path)
  if path == "" then return nil end
  return path:match("^(.*)`[^`]*$") or ""
end

--- The names of the operations of `module` that group `path` runs: its own when it overrides (the
--- root always does), else its parent's, up the tree.
function M.GroupOperations(groups, path, module)
  local at = path
  while at do
    local group = type(groups) == "table" and groups[at] or nil
    local ops = type(group) == "table" and group[module] or nil
    if type(ops) == "table" and (ops.override or at == "") then
      local names = {}
      for _, name in ipairs(ops) do
        if type(name) == "string" and name ~= "" then names[#names + 1] = name end
      end
      return names
    end
    at = parentOf(at)
  end
  return {}
end

-- One setting of an operation, through its relationships: the operation it points at for that key,
-- and that one's, to the end of the chain. A missing target ends the chain; so does a loop.
local function setting(op, key)
  local source, seen = op.settings, { [op.name] = true }
  for _ = 1, LIM.RELATION_DEPTH do
    local links = source.relationships
    local target = type(links) == "table" and links[key] or nil
    local nextOne = type(target) == "string" and op.ops[target] or nil
    if type(nextOne) ~= "table" or seen[target] then break end
    seen[target] = true
    source = nextOne
  end
  return source[key]
end

local function ignored(settings, who)
  if type(who) ~= "table" then return false end
  local byChar, byRealm = settings.ignorePlayer, settings.ignoreFactionrealm
  if type(byChar) == "table" and who.char ~= nil and byChar[who.char] then return true end
  if type(byRealm) == "table" and who.factionrealm ~= nil and byRealm[who.factionrealm] then return true end
  return false
end

--- The operations of `module` group `path` runs for this character, in TSM's order: each
--- { name, settings, ops } for one that exists and is not switched off for `snap.who`.
function M.Usable(snap, path, module)
  local ops = type(snap.operations) == "table" and snap.operations[module] or nil
  local out = {}
  if type(ops) ~= "table" then return out end
  for _, name in ipairs(M.GroupOperations(snap.groups, path, module)) do
    local settings = ops[name]
    if type(settings) == "table" and not ignored(settings, snap.who) then
      out[#out + 1] = { name = name, settings = settings, ops = ops }
    end
  end
  return out
end

--- The first Auctioning operation as a selling rule (the file header's Snapshot), and the codes of
--- what in it did not come across.
function M.SellRule(op)
  local rule, skip = { op = op.name }, {}
  rule.d = DURATION[num(setting(op, "duration")) or 0]
  local capText = setting(op, "postCap")
  local cap = M.Whole(capText)
  if cap then
    rule.pc = cap
    if cap == 1 then rule.q = 1 end
  elseif capText ~= nil then
    skip[#skip + 1] = "post_cap"
  end
  local keepText = setting(op, "keepQuantity")
  local keep = M.Whole(keepText)
  if keep then
    if keep > 0 then rule.keep = keep end
  elseif keepText ~= nil then
    skip[#skip + 1] = "keep"
  end
  local floorText = setting(op, "minPrice")
  local fp, fs = M.PercentOf(floorText)
  if fp then
    rule.fp, rule.fs = fp, fs
  elseif floorText ~= nil then
    skip[#skip + 1] = "min_price"
  end
  return rule, skip
end

--- A group's name as a list is called: its path's levels joined by ": ".
function M.ListName(path)
  local steps = {}
  for step in (path .. "`"):gmatch("([^`]*)`") do
    if step ~= "" then steps[#steps + 1] = step end
  end
  return table.concat(steps, ": ")
end

-- The order TSM lists groups in (Group.GetSortableString): a parent before its children.
local function sortKey(path) return (path:gsub("`", "\1"):lower()) end

local function sortedKeys(t)
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return keys
end

local function lowerLevel(a, b)
  if a == nil or b == nil then return nil end
  return math.min(a, b)
end

local KEEP = { keepVersions = true }

-- The versions one item of a group buys, over every string TSM keeps of it in that group (sorted,
-- so a list too long for a line keeps the same ones each time): the bonus ids of each, joined by
-- Core/AppRuns.lua's JoinVer; nil, any version, as soon as one string is the item itself.
local function versionsOf(strings)
  local ver
  for i, itemString in ipairs(strings) do
    local t = GC.ListStrings.Token(itemString, KEEP)
    local bonus = t and t.bonus
    if not bonus then return nil end
    ver = i == 1 and bonus or GC.AppRuns.JoinVer(ver, bonus)
    if not ver then return nil end
  end
  return ver
end

--- Reads a snapshot { groups, items, operations, who?, keepVersions? } into what the preview shows
--- and the move uses: { groups = { { path, name, items = { { id, minIlvl?, strings, ver? } }, pets,
--- shopping?, sniper?, sell?, skip } } in TSM's order, counts = { groups, items, operations, pets,
--- unreadable, extraAuctioning, floors, modules = { { module, count } } }, notMoved }. `ver` only
--- with keepVersions: the versions the group keeps of the item (versionsOf).
function M.Plan(snap)
  local groups = type(snap.groups) == "table" and snap.groups or {}
  local keepVersions = snap.keepVersions == true
  local byPath, pets, unreadable = {}, {}, 0
  for itemString, path in pairs(type(snap.items) == "table" and snap.items or {}) do
    -- An item of the root or of a group that is gone is no group's (TSM drops it the same way).
    if type(itemString) == "string" and type(path) == "string" and path ~= "" and type(groups[path]) == "table" then
      local t = GC.ListStrings.Token(itemString)
      if t and t.id then
        local items = byPath[path] or {}
        byPath[path] = items
        local item = items[t.id]
        if item then
          item.minIlvl = lowerLevel(item.minIlvl, t.minIlvl)
          item.strings[#item.strings + 1] = itemString
        else
          items[t.id] = { id = t.id, minIlvl = t.minIlvl, strings = { itemString } }
        end
      elseif t and t.pet then
        pets[path] = (pets[path] or 0) + 1
      else
        unreadable = unreadable + 1
      end
    end
  end

  local paths = {}
  for path in pairs(byPath) do paths[#paths + 1] = path end
  for path in pairs(pets) do
    if not byPath[path] then paths[#paths + 1] = path end
  end
  table.sort(paths, function(a, b)
    local ka, kb = sortKey(a), sortKey(b)
    if ka ~= kb then return ka < kb end
    return a < b
  end)

  local modules = sortedKeys(type(snap.operations) == "table" and snap.operations or {})
  local opsSeen, notMovedByModule, extraSeen, floorSeen = {}, {}, {}, {}
  local plan = { groups = {}, counts = { items = 0, pets = 0, unreadable = unreadable } }
  for _, path in ipairs(paths) do
    local items = {}
    for _, id in ipairs(sortedKeys(byPath[path] or {})) do
      local item = byPath[path][id]
      table.sort(item.strings)
      if keepVersions then item.ver = versionsOf(item.strings) end
      items[#items + 1] = item
    end
    local group = { path = path, name = M.ListName(path), items = items, pets = pets[path] or 0, skip = {} }
    plan.counts.pets = plan.counts.pets + group.pets
    if #items > 0 then
      for _, module in ipairs(modules) do
        local usable = M.Usable(snap, path, module)
        for i, op in ipairs(usable) do
          opsSeen[module .. "\0" .. op.name] = true
          if not MAPPED[module] then
            notMovedByModule[module] = notMovedByModule[module] or {}
            notMovedByModule[module][op.name] = true
          elseif module == "Auctioning" and i > 1 then
            extraSeen[op.name] = true
          end
        end
        if module == "Shopping" then group.shopping = usable[1] end
        if module == "Sniper" then group.sniper = usable[1] end
        if module == "Auctioning" and usable[1] then
          local skip
          group.sell, skip = M.SellRule(usable[1])
          for _, code in ipairs(skip) do
            group.skip[#group.skip + 1] = code
            if code == "min_price" then floorSeen[usable[1].name] = true end
          end
          if #usable > 1 then group.skip[#group.skip + 1] = "more_auctioning" end
        end
        if not MAPPED[module] and #usable > 0 then group.skip[#group.skip + 1] = module:lower() end
      end
      plan.groups[#plan.groups + 1] = group
      plan.counts.items = plan.counts.items + #items
    end
  end

  local counts = plan.counts
  counts.groups = #plan.groups
  counts.operations = #sortedKeys(opsSeen)
  counts.extraAuctioning = #sortedKeys(extraSeen)
  counts.floors = #sortedKeys(floorSeen)
  counts.modules = {}
  local notMoved = counts.pets + counts.unreadable + counts.extraAuctioning + counts.floors
  for _, module in ipairs(sortedKeys(notMovedByModule)) do
    local n = #sortedKeys(notMovedByModule[module])
    counts.modules[#counts.modules + 1] = { module = module, count = n }
    notMoved = notMoved + n
  end
  counts.notMoved = notMoved
  return plan
end

-- A quantity written in a custom string: a whole number as written, else the evaluator's answer.
-- Nil or zero is no restock.
local function quantity(expr, itemString, eval)
  local n = M.Whole(expr)
  if n == nil and type(expr) == "string" and expr ~= "" then n = num(eval(expr, itemString)) end
  if not n or n < 1 then return nil end
  return math.min(math.floor(n), LIM.RESTOCK_MAX)
end

-- A price in copper for one unit, or nil: TSM had no value, or the setting is not there.
local function price(expr, itemString, eval)
  if type(expr) ~= "string" or expr == "" then return nil end
  local v = num(eval(expr, itemString))
  if not v or v < 1 then return nil end
  return math.floor(v)
end

-- One BUY line for one item of a group, over every variant TSM keeps of it: the most any variant
-- restocks to, the lowest price any variant may be bought at, and the versions Plan kept (nil, any).
local function lineFor(group, item, eval)
  local q, cc = 1, nil
  for _, itemString in ipairs(item.strings) do
    local ceiling
    if group.shopping then
      local restock = quantity(setting(group.shopping, "restockQuantity"), itemString, eval)
      if restock and restock > q then q = restock end
      ceiling = price(setting(group.shopping, "maxPrice"), itemString, eval)
    elseif group.sniper then
      ceiling = price(setting(group.sniper, "belowPrice"), itemString, eval)
    end
    if ceiling and (not cc or ceiling < cc) then cc = ceiling end
  end
  return { i = item.id, q = q, cc = cc, minIlvl = item.minIlvl, ver = item.ver }
end

--- The move's BUY lines, worked out a few items at a time: `eval(expr, itemString)` answers TSM's
--- value of a custom string for an item (copper, a count) or nil, and `clock()` milliseconds. Step
--- (maxItems, budgetMs) works out at least one item, at most `maxItems` (all when nil), and stops
--- once `budgetMs` have gone by on `clock`; it answers true when every item is done. Result() is
--- { lists = { { path, name, lines } }, noPrice = items with no `cc` }.
function M.NewJob(plan, eval, clock)
  local work = {}
  for _, group in ipairs(plan.groups) do
    group.lines = {}
    for _, item in ipairs(group.items) do work[#work + 1] = { group = group, item = item } end
  end
  local job = { done = 0, total = #work, noPrice = 0 }
  function job:Step(maxItems, budgetMs)
    local started = clock and clock() or nil
    local stepped = 0
    while self.done < self.total do
      local w = work[self.done + 1]
      local line = lineFor(w.group, w.item, eval)
      if not line.cc then self.noPrice = self.noPrice + 1 end
      w.group.lines[#w.group.lines + 1] = line
      self.done = self.done + 1
      stepped = stepped + 1
      if maxItems and stepped >= maxItems then break end
      if budgetMs and started and clock() - started >= budgetMs then break end
    end
    return self.done >= self.total
  end
  function job:Result()
    local lists = {}
    for _, group in ipairs(plan.groups) do
      if #group.lines > 0 then lists[#lists + 1] = { path = group.path, name = group.name, lines = group.lines } end
    end
    return { lists = lists, noPrice = self.noPrice }
  end
  return job
end

--- What is kept for goldcap.gg (the file header's Snapshot), stamped with `meta` (at, game, profile).
function M.Snapshot(plan, meta)
  meta = meta or {}
  local groups = {}
  for _, group in ipairs(plan.groups) do
    local tokens = {}
    for _, item in ipairs(group.items) do
      tokens[#tokens + 1] = item.minIlvl and (item.id .. ":" .. math.floor(item.minIlvl)) or tostring(item.id)
    end
    local entry = { path = group.path, n = #group.items, items = table.concat(tokens, ","), sell = group.sell }
    if group.pets > 0 then entry.pets = group.pets end
    if #group.skip > 0 then entry.skip = group.skip end
    groups[#groups + 1] = entry
  end
  return {
    v = 1, at = meta.at, game = meta.game, profile = meta.profile,
    groups = groups, pets = plan.counts.pets, unreadable = plan.counts.unreadable,
  }
end
