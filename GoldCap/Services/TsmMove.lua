local _, GC = ...

-- Moving from TradeSkillMaster: the part that reads the client. Core/TsmMigrate.lua decides what
-- comes across; this file reads TSM for it, asks TSM its prices, spreads that over frames, and
-- stores the result: the BUY lists through Core/AppRuns.lua, and the snapshot for goldcap.gg in
-- `GoldCapDB.tsmMove`. UI/TsmMoveDialog.lua shows it. Nothing here is protected or touches the
-- auction house, and TSM's own data is only read, never written.
--
-- What it reads (TSM 4.15.10, the same on retail and WoW: Forever):
--   TSM_API             GetActiveProfile, GetProfiles and GetCustomPriceValue (App/API.lua), each
--                       called with dot syntax inside a pcall: they raise on anything they do not
--                       like, and before TSM has loaded its settings.
--   TradeSkillMasterDB  TSM's saved table, which is also the one it runs on (Settings DB.lua takes
--                       _G[name]), keyed "<scope>@<scope key>@<namespace>@<key>": a profile's
--                       groups and items at "p@<profile>@userData@groups|items", its operations at
--                       "p@<profile>@userData@operations", or at "g@ @userData@sharedOperations"
--                       ("g@ @userData@operations" before TSM's settings version 121) while
--                       "g@ @coreOptions@globalOperations" is on. "g@ @internalData@lastCharacter"
--                       is this character as TSM names it ("<name> - <realm>"), which with the
--                       faction names the operations switched off for it.
--
-- GoldCapDB.tsmMove (written at the next /reload, like all SavedVariables), for GoldCap Companion to
-- take to goldcap.gg: { v = 1, at, game = "retail"|"forever", profile, pets, unreadable, groups =
-- { { path, n, items, sell?, pets?, skip? } }, lists = { [path] = BUY list code } }; the group
-- fields are Core/TsmMigrate.lua's Snapshot. `lists` is how a second move updates the lists the
-- first one made rather than making them twice.
GC.TsmMove = {}
local M = GC.TsmMove

-- Milliseconds of price work per frame, and the items per frame where the client has no clock.
local LIM = { BUDGET_MS = 8, ITEMS_PER_FRAME = 25 }
M.LIM = LIM

local function api()
  local t = _G.TSM_API
  return type(t) == "table" and t or nil
end

local function tsmDB()
  local t = _G.TradeSkillMasterDB
  return type(t) == "table" and t or nil
end

local function call(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return value end
  return nil
end

--- Whether TSM is loaded far enough to move from: its API and its saved table are there.
function M.Available()
  local a = api()
  return a ~= nil and type(a.GetCustomPriceValue) == "function" and tsmDB() ~= nil
end

--- TSM's profile in use, or nil.
function M.ActiveProfile()
  local a = api()
  local name = a and call(a.GetActiveProfile) or nil
  return type(name) == "string" and name ~= "" and name or nil
end

--- Every TSM profile by name, sorted.
function M.Profiles()
  local a = api()
  local names = a and call(a.GetProfiles, {}) or nil
  local out = {}
  for _, name in ipairs(type(names) == "table" and names or {}) do
    if type(name) == "string" and name ~= "" then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end

local function key(scope, scopeKey, namespace, name)
  return scope .. "@" .. scopeKey .. "@" .. namespace .. "@" .. name
end

-- This character as TSM's operations name it (LibTSMApp's GroupOperationConfig): "<name> - <faction>
-- - <realm>", and "<faction> - <realm>". TSM's own name for the character and the realm (on WoW:
-- Forever a surname and the ruleset, not the client's realm) comes from what TSM saved at login.
local function who(db)
  local last = db[key("g", " ", "internalData", "lastCharacter")]
  local faction = GC.Util.Ask(_G.UnitFactionGroup, "player")
  if type(last) ~= "string" or type(faction) ~= "string" then return nil end
  local char, realm = last:match("^(.-) %- (.+)$")
  if not char or char == "" then return nil end
  return { char = char .. " - " .. faction .. " - " .. realm, factionrealm = faction .. " - " .. realm }
end

--- TSM's groups, items and operations for `profile` (the one in use when nil), as
--- Core/TsmMigrate.lua's Plan reads them, and the profile's name. Nil and why: "no_tsm" (not
--- loaded), "no_profile" (TSM has not said which, or has no such profile).
function M.Read(profile)
  local db = tsmDB()
  if not (M.Available() and db) then return nil, "no_tsm" end
  profile = profile or M.ActiveProfile()
  if type(profile) ~= "string" then return nil, "no_profile" end
  local groups = db[key("p", profile, "userData", "groups")]
  if type(groups) ~= "table" then return nil, "no_profile" end
  local operations
  if db[key("g", " ", "coreOptions", "globalOperations")] == true then
    operations = db[key("g", " ", "userData", "sharedOperations")] or db[key("g", " ", "userData", "operations")]
  else
    operations = db[key("p", profile, "userData", "operations")]
  end
  return {
    groups = groups,
    items = db[key("p", profile, "userData", "items")],
    operations = type(operations) == "table" and operations or {},
    who = who(db),
  }, profile
end

-- The BUY lists an earlier move made, by group path.
local function recorded()
  local store = type(GC.db) == "table" and GC.db.tsmMove or nil
  return type(store) == "table" and type(store.lists) == "table" and store.lists or {}
end

local function liveList(code)
  local run = code and GC.AppRuns.Get(code) or nil
  return (type(run) == "table" and run.origin == "game") and run or nil
end

--- What the dialog shows before anything moves: Core/TsmMigrate.lua's Plan for `profile`, its
--- profile's name, and how many of its lists an earlier move already made (those are updated).
--- Nil and why when TSM cannot be read (Read).
function M.Preview(profile)
  local snap, name = M.Read(profile)
  if not snap then return nil, name end
  -- On WoW: Forever a green kept in a group by its random suffix comes across as that suffix
  -- (UI/BuyFrame_Camelot.lua answers true); on retail every string is the item, as before.
  local buy = GC.Buy
  snap.keepVersions = buy ~= nil and buy._KeepsVersions ~= nil and buy._KeepsVersions() == true
  local plan = GC.TsmMigrate.Plan(snap)
  plan.profile = name
  local lists, updates = recorded(), 0
  for _, group in ipairs(plan.groups) do
    if liveList(lists[group.path]) then updates = updates + 1 end
  end
  plan.counts.updates = updates
  return plan
end

-- TSM's value of a custom string for one item: copper for a price, a count for a quantity.
local function evaluate(expr, itemString)
  local a = api()
  local value = a and call(a.GetCustomPriceValue, expr, itemString) or nil
  return type(value) == "number" and value or nil
end

--- Makes or updates the BUY lists of a finished move and keeps the snapshot: one list per group
--- with items, the one an earlier move made for that path when it is still there (its bought counts
--- stay; put away in Archived, it comes back, as a list added to does), a new one otherwise. Answers
--- { made, updated, items, noPrice, first = the first list's code }.
function M.Apply(plan, result)
  local db = GC.db
  local lists = recorded()
  local done = { made = 0, updated = 0, items = 0, noPrice = result.noPrice or 0 }
  for _, list in ipairs(result.lists) do
    local run = liveList(lists[list.path])
    if run then
      GC.AppRuns.SetLines(run.code, list.lines, true)
      done.updated = done.updated + 1
    else
      run = GC.AppRuns.NewList(list.name, list.lines)
      done.made = done.made + 1
    end
    if run then
      GC.AppRuns.SetArchived(run.code, false)
      lists[list.path] = run.code
      done.first = done.first or run.code
      done.items = done.items + #list.lines
    end
  end
  local passport = GC.Game and GC.Game.Passport and GC.Game.Passport() or nil
  local snapshot = GC.TsmMigrate.Snapshot(plan, {
    at = time(), profile = plan.profile,
    game = (passport and GC.Game.IsForever(passport)) and "forever" or "retail",
  })
  snapshot.lists = lists
  if type(db) == "table" then db.tsmMove = snapshot end
  return done
end

local running

--- Whether a move is working out its prices now.
function M.Running() return running ~= nil end

--- Moves `plan` (Preview's): asks TSM the price of each item a few at a time, one batch a frame,
--- calling onProgress(done, total) after each, then Apply and onDone(Apply's answer). One move at a
--- time: answers false while another one runs.
function M.Start(plan, onProgress, onDone)
  if running or type(plan) ~= "table" then return false end
  local clock = type(_G.debugprofilestop) == "function" and _G.debugprofilestop or nil
  local job = GC.TsmMigrate.NewJob(plan, evaluate, clock)
  -- With a clock, as much as fits in the frame's budget; without one, a fixed batch.
  local maxItems, budget = nil, LIM.BUDGET_MS
  if not clock then maxItems, budget = LIM.ITEMS_PER_FRAME, nil end
  running = job
  local function tick()
    -- A step that raises must not leave the move marked running, or no move could start again
    -- until /reload: the mark comes off first, then the error goes on to the client as before.
    local ok, finished = pcall(job.Step, job, maxItems, budget)
    if not ok then
      running = nil
      error(finished, 0)
    end
    if onProgress then onProgress(job.done, job.total) end
    if not finished then
      C_Timer.After(0, tick)
      return
    end
    running = nil
    local done = M.Apply(plan, job:Result())
    if onDone then onDone(done) end
  end
  C_Timer.After(0, tick)
  return true
end
