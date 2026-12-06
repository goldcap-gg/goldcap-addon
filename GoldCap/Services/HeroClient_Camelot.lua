-- GoldCap/Services/HeroClient_Camelot.lua: HERO's side of the WoW: Forever client
-- (GoldCap_Camelot.toc only). The reads the engine (Core/HeroEngine.lua) weighs through, what the
-- session keeps of them, the character's context (class, level, weights, style, Forever Leveling
-- BiS), GC.ForeverUpgrades.Current's answer, and the tooltip's upgrade line. Core/ForeverUpgrades.lua
-- keeps the rules and the public names, each reaching this file when called: retail never loads it.
local _, GC = ...

GC.HeroClient = GC.HeroClient or {}
local HC = GC.HeroClient

GC.HeroProf = GC.HeroProf or { on = false }
local Prof = GC.HeroProf

local function itemIdOf(link)
  return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

local function enabled()
  return GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() or false
end

local function statsCall()
  local item = _G.C_Item
  if type(item) == "table" and type(item.GetItemStats) == "function" then return item.GetItemStats end
  if type(_G.GetItemStats) == "function" then return _G.GetItemStats end
  return nil
end

local function classFile()
  local ok, _, file = pcall(_G.UnitClass, "player")
  return ok and type(file) == "string" and file or nil
end

-- What the client said about each item string, for the session: a piece's level requirement, link
-- and stats do not change, and the client's item cache does not hold every lot a scan lists. Asked
-- about all of them on every repaint (~1170 on the owner's realm, 2026-11-13, recorded), it held
-- about half, dropped the other half to load the rest, and the two halves swapped places on each
-- repaint: the window's rows came and went every half second, a rebuild of ~60 ms each time. Kept,
-- a piece is asked about until it answers once. Build only reads the stats it is handed.
--
-- keptUsable: the tooltip's verdict on a piece, the priciest read here, per piece and character
-- level, so a level-up asks again (a red "Requires Level" line is gone then). A skill trained
-- mid-session shows on the next level or /reload. Only a yes or a no is kept: "cannot tell"
-- (nothing loaded yet, still loading, no colours) is asked again next time.
-- keptSpeed: a weapon's speed per itemID, only once the tooltip has said it. A random suffix
-- changes a weapon's stats and damage, never its speed, so every version and the worn piece share
-- one read (kept per item string until 13.11, two versions of one dagger cost two).
local keptInfo, keptStats, keptUsable, keptSpeed = {}, {}, {}, {}
-- keptFlb: Forever Leveling BiS's score of a piece (ScoreItem), per item string, hand and level,
-- once it gave one; flbApi, the table it came from. Its scores read the client's item cache, which
-- holds only part of a scan, so asked again on every build its "still loading" moved from one half
-- of the lots to the other: the count of items left jumped 108, 89, 107, 87 and back (owner's
-- probe, 2026-12-01). Dropped whenever it says its spec, level, weights or worn gear changed
-- (OnChanged, hookFlb), and with another table.
local keptFlb, flbApi = {}, nil
-- What each kept read is filed under: a link's item string, never the whole link. A link carries the
-- item's name and colour, and the client gives a worn piece it has dropped from its cache a link with
-- an empty name ("[]"): filed under the whole link, the kept read was not found, the client could not
-- answer yet, and every slot it dropped read as "Still reading what you wear" for a moment, the
-- choices there gone, about once a second (owner's probe, 2026-12-01).
local function keptKey(s)
  return type(s) == "string" and s:match("item:[%-%d:]+") or s
end
-- keptChar: the character's numbers (char() below) as last read whole, and at what level. Each of
-- the reads is SecretWhenUnitStatsRestricted in Forever (1.60.1 docs): where the client keeps unit
-- stats secret it answers with a value addon code cannot count with, and the tab would then lose
-- its DPS figures and rank by other weights until it can read again. Those moments use the last
-- numbers instead, at the same level.
local keptChar = nil

local function playerLevel()
  local ok, l = pcall(_G.UnitLevel, "player")
  return ok and tonumber(l) or 1
end

-- The client, for the engine. Every read guarded: a missing API reads as "not answered", never an
-- error. One for the session (realDriver): each read looks the client's call up when it runs, so a
-- call that comes or goes later is read as it is then.
local function newDriver()
  local function item() return _G.C_Item or {} end
  local d
  d = {
    level = playerLevel,
    classFile = classFile,
    equipped = function(slot)
      local ok, link = pcall(_G.GetInventoryItemLink, "player", slot)
      return ok and type(link) == "string" and link or nil
    end,
    instant = function(itemID)
      if Prof.on then Prof.Count("instant") end
      local ok, _, _, _, equipLoc, _, classID, subclassID = pcall(item().GetItemInfoInstant, itemID)
      if ok then return equipLoc, classID, subclassID end
      return nil
    end,
    info = function(itemString)
      local key = keptKey(itemString)
      local kept = keptInfo[key]
      if kept then return kept[1], kept[2] end
      if Prof.on then
        Prof.Count("infoMiss")
        Prof.Push("client")
      end
      local ok, name, link, _, _, minLevel = pcall(item().GetItemInfo, itemString)
      if Prof.on then Prof.Pop() end
      if not (ok and name) then return nil end
      kept = { tonumber(minLevel) or 0, link }
      keptInfo[key] = kept
      return kept[1], kept[2]
    end,
    stats = function(s)
      local key = keptKey(s)
      local kept = keptStats[key]
      if kept then return kept end
      if Prof.on then
        Prof.Count("statsMiss")
        Prof.Push("client")
      end
      local getStats = statsCall()
      if not getStats then
        if Prof.on then Prof.Pop() end
        return nil
      end
      local ok, t = pcall(getStats, s)
      if Prof.on then
        Prof.Pop()
        if ok and type(t) == "table" and next(t) == nil then Prof.Count("statsEmpty") end
      end
      if not (ok and type(t) == "table") then return nil end
      keptStats[key] = t
      return t
    end,
    usable = function(s)
      local key = keptKey(s) .. "@" .. playerLevel()
      local kept = keptUsable[key]
      if kept ~= nil then return kept end
      if Prof.on then
        Prof.Count("usableRead")
        Prof.Push("tooltip")
      end
      local u = GC.ForeverUpgrades.TooltipUsable(s)
      if Prof.on then
        Prof.Pop()
        if u == nil then Prof.Count("usableUnsure") end
      end
      if u ~= nil then keptUsable[key] = u end
      return u
    end,
    -- A weapon's speed, for DpsFactor (TooltipSpeed), by its itemID: the bare "item:<id>" read,
    -- the worn piece's too. read false: only what is kept, never a tooltip read (Build spends its
    -- SPEED_READS on true). Kept once the tooltip said it; asked again while it says nothing.
    speed = function(itemID, read)
      itemID = tonumber(itemID)
      if not itemID then return nil end
      local kept = keptSpeed[itemID]
      if kept or not read then return kept end
      if Prof.on then
        Prof.Count("speedRead")
        Prof.Push("tooltip")
      end
      local v, loaded = GC.ForeverUpgrades.TooltipSpeed(("item:%d"):format(itemID))
      if Prof.on then Prof.Pop() end
      if not v and loaded then v = GC.ForeverUpgrades.C.REF_SPEED end
      if v then keptSpeed[itemID] = v end
      return v
    end,
    requestLoad = function(itemID) pcall(item().RequestLoadItemDataByID, itemID) end,
    money = function()
      local ok, m = pcall(_G.GetMoney)
      return ok and tonumber(m) or nil
    end,
    -- I1: the client's own answer, when it has the call; Build falls back to Classic's rule
    -- (rogue always, warrior/hunter from level 20) when this is absent or errors.
    canDualWield = function()
      local ok, v = pcall(_G.CanDualWield)
      if ok and type(v) == "boolean" then return v end
      return nil
    end,
    -- The class's name in the player's language, as the client writes it (TooltipVerdict's words).
    className = function()
      local ok, name = pcall(_G.UnitClass, "player")
      return ok and type(name) == "string" and name or nil
    end,
    -- The character's numbers for its DPS model (DpsModel), as Camelot's character sheet reads
    -- them (PaperDollFrameStats.lua): its attack power and ranged attack power with their buffs,
    -- its crit chance (GetCritChance is a percent, kept as a fraction), and what ten more points of
    -- strength (1) or agility (2) give at the character's own, a point's worth (GetCritChanceFromStat
    -- is a fraction already). nil when any of it does not answer: no model, the weights as before.
    -- A client without one of the calls has no model; one that has them all but keeps an answer
    -- secret (or errors) for now gives keptChar, at the level it was read.
    char = function()
      local absent = false
      local function secret(v)
        local is = _G.issecretvalue
        if type(is) ~= "function" then return false end
        local ok, yes = pcall(is, v)
        return ok and yes == true
      end
      local function call(fn, ...)
        if type(fn) ~= "function" then
          absent = true
          return nil
        end
        local ok, a, b, c = pcall(fn, ...)
        if not ok or secret(a) or secret(b) or secret(c) then return nil end
        return a, b, c
      end
      local function total(fn)
        local base, pos, neg = call(fn, "player")
        if type(base) ~= "number" then return nil end
        return base + (tonumber(pos) or 0) + (tonumber(neg) or 0)
      end
      local function per(fn, stat)
        local _, eff = call(_G.UnitStat, "player", stat)
        if type(eff) ~= "number" then return nil end
        local now, more = call(fn, stat, eff), call(fn, stat, eff + 10)
        if type(now) ~= "number" or type(more) ~= "number" then return nil end
        return (more - now) / 10
      end
      local crit = call(_G.GetCritChance)
      local out = { ap = total(_G.UnitAttackPower), rap = total(_G.UnitRangedAttackPower),
        crit = type(crit) == "number" and crit / 100 or nil,
        apPer = { STR = per(_G.GetAttackPowerForStat, 1), AGI = per(_G.GetAttackPowerForStat, 2) },
        rapPer = { AGI = per(_G.GetRangedAttackPowerForStat, 2) },
        critPer = { AGI = per(_G.GetCritChanceFromStat, 2) } }
      if not (out.ap and out.rap and out.crit and out.apPer.STR and out.apPer.AGI and out.rapPer.AGI
          and out.critPer.AGI) then
        if absent or not keptChar or keptChar.level ~= playerLevel() then return nil end
        return keptChar.out
      end
      keptChar = { level = playerLevel(), out = out }
      return out
    end,
    -- Forever Leveling BiS's ScoreItem for an item string or a link, by its full link (info): its
    -- score, and true while the client or the addon still loads the item. nil alone for a piece it
    -- does not score, and when there is no such call or it errors.
    score = function(s, offHand)
      local api = _G.ForeverLevelingBiS_API
      if type(api) ~= "table" or type(api.ScoreItem) ~= "function" then return nil end
      if api ~= flbApi then
        if Prof.on and flbApi then Prof.FlbChanged(next(keptFlb) ~= nil) end
        keptFlb, flbApi = {}, api
      end
      local key = ("%s|%s|%d"):format(tostring(keptKey(s)), offHand == true and "off" or "main", playerLevel())
      local kept = keptFlb[key]
      if kept then
        if Prof.on then Prof.Count("flbCached") end
        return kept
      end
      local minLevel, link = d.info(s)
      if minLevel == nil or type(link) ~= "string" then return nil, true end
      if Prof.on then
        Prof.Count("flbCall")
        Prof.Push("flbis")
      end
      local ok, v, wait = pcall(api.ScoreItem, link, offHand == true)
      if Prof.on then
        Prof.Pop()
        if ok and wait == true then Prof.Count("flbWait") end
      end
      if not ok then return nil end
      if wait ~= true and type(v) == "number" and v == v and math.abs(v) ~= math.huge then keptFlb[key] = v end
      return v, wait == true
    end,
  }
  return d
end
local sessionDriver = nil
local function realDriver()
  sessionDriver = sessionDriver or newDriver()
  return sessionDriver
end

-- The engine's key for Forever Leveling BiS (its opts.flbKey): a number that moves whenever its
-- scores may, so the engine weighs by them again. It moves on its OnChanged and with another table.
local flbEpoch, flbSeen = 0, nil
local function flbKey()
  local api = _G.ForeverLevelingBiS_API
  if api ~= flbSeen then flbSeen, flbEpoch = api, flbEpoch + 1 end
  return flbEpoch
end

-- Forever Leveling BiS's OnChanged, joined once (its spec, level, weights or worn gear changed):
-- the scores kept go, the key moves, and the HERO tab weighs again through its single path
-- (GC.Hero.OnFlbChanged, the live service's Request), never inside a build, and only while it
-- weighs by it. While the tab is hidden that only marks it to weigh again.
local flbHooked = false
local function hookFlb()
  if flbHooked then return end
  local api = _G.ForeverLevelingBiS_API
  if type(api) ~= "table" or type(api.OnChanged) ~= "function" then return end
  flbHooked = pcall(api.OnChanged, function()
    if Prof.on then Prof.FlbChanged(next(keptFlb) ~= nil) end
    keptFlb = {}
    flbEpoch = flbEpoch + 1
    local hero, scan = GC.Hero, GC.ForeverScan
    if not (hero and hero.OnFlbChanged and scan and scan.Prefs) then return end
    if GC.ForeverUpgrades.WeightSource(scan.Prefs()) == "flbis" then hero.OnFlbChanged() end
  end)
end

-- How a rogue uses its main hand (StyleFor), from the weapon it wears there unless it chose.
local function wornStyle(driver, prefs, class)
  local mainID = itemIdOf(driver.equipped(16))
  local mainSub = mainID and select(3, driver.instant(mainID)) or nil
  return GC.ForeverUpgrades.StyleFor(prefs, class, mainSub)
end

-- The session's engine (Core/HeroEngine.lua): one, over the session's driver, keeping what it
-- weighed between builds. Its clock is the client's debugprofilestop where there is one (a budget
-- in milliseconds, and how long a verdict the tooltip could not give is kept); a client or a spec
-- without it counts work instead.
local engine = nil
local function sessionEngine()
  if not engine then
    local clock = type(_G.debugprofilestop) == "function" and _G.debugprofilestop or nil
    engine = GC.HeroEngine.New(realDriver(), { clock = clock })
  end
  return engine
end

-- What HERO weighs now, as Current answers it: p.r, a finished answer (no scan, no stats call),
-- or the engine's arguments (p.gear, p.weights, p.skip, p.opts) with what the answer carries
-- besides (p.at, p.weights, p.style, p.model, p.source, p.spec). p.flb: weighed by Forever
-- Leveling BiS; noFlb: by GoldCap's weights whatever is chosen, after Forever Leveling BiS failed.
local function plan(skipUsable, noFlb)
  hookFlb()
  local U = GC.ForeverUpgrades
  local gear, fold = GC.ForeverScan.Gear()
  local class, prefs = classFile(), GC.ForeverScan.Prefs()
  local driver = statsCall() and realDriver() or nil
  local source, spec = U.WeightSource(prefs)
  if noFlb then source = "goldcap" end
  local p = { source = source, spec = spec, skip = skipUsable }
  if source == "flbis" and gear and driver then
    -- GoldCap's defaults name the stats each choice lists, never the player's own weights.
    p.weights, p.style = U.WeightsFor(nil, class), wornStyle(driver, prefs, class)
    p.opts = { style = p.style, share = U.Share(prefs), flb = true, flbKey = flbKey() }
    p.gear, p.at, p.flb = gear, fold.at, true
    return p
  end
  local model = driver and source ~= "flbis" and U.ModelFor(driver, class, not skipUsable) or nil
  if not gear then
    p.r = { slots = {}, loading = 0, noScan = true, model = model }
  elseif not driver then
    p.r = { slots = {}, loading = 0, noStats = true }
  else
    p.weights, p.style, p.model = U.WeightsFor(prefs, class, model), wornStyle(driver, prefs, class), model
    p.opts = { style = p.style, model = model, share = U.Share(prefs) }
    p.gear, p.at = gear, fold.at
  end
  return p
end

-- The engine's answer with what the plan says besides it; a finished answer with its source.
local function decorate(r, p)
  if not p.r then r.at, r.weights, r.style, r.model = p.at, p.weights, p.style, p.model end
  r.source, r.flbSpec = p.source, p.spec
  return r
end

-- skipUsable, threaded straight through to the engine: nil/false keeps the tooltip check.
--
-- r.style: the rogue's style the engine was given (StyleFor), from the main hand it wears unless
-- the player chose one; nil for every other class. r.model: the character's DPS model (ModelFor),
-- or nil; its worn main hand's speed read once off the count-only path. Read before a scan is
-- there too: with none, the weights panel still shows and saves the weights in force (review,
-- 14.11).
--
-- r.source: "flbis" when Forever Leveling BiS weighed it (WeightSource; GoldCap's own weights
-- then change nothing), else "goldcap", also for a build it failed (the engine's flbFailed),
-- weighed again by GoldCap's. r.flbSpec: its spec while it can weigh, whichever source is in force.
--
-- The session's engine run to the end, at once: it weighs again only what moved since it last
-- weighed (and asks again for what its last answer waits on). The HERO tab does not wait for this:
-- its rebuilds go through the live service below, a few milliseconds a frame.
function HC.Current(skipUsable)
  if not enabled() then return nil end
  if Prof.on then Prof.BuildStart() end
  local p = plan(skipUsable)
  local e = sessionEngine()
  local function weigh()
    e:Sync(p.gear, p.weights, p.skip, p.opts)
    e:Advance(nil)
    return e:Result()
  end
  local r = p.r or weigh()
  if p.flb and r.flbFailed then
    p = plan(skipUsable, true)
    r = p.r or weigh()
  end
  decorate(r, p)
  if Prof.on then Prof.BuildEnd(r) end
  return r
end

-- The session's kept client answers, for the dev build's profiler alone (GoldCap/Dev/HeroProf.lua
-- counts them): info, stats, usable, speed and Forever Leveling BiS's scores.
function HC.Kept()
  return keptInfo, keptStats, keptUsable, keptSpeed, keptFlb
end

-- The session's driver, for /gc weights (GC.ForeverUpgrades.SlashWeights): nil on a client that
-- reports no item stats.
function HC.Driver()
  return statsCall() and realDriver() or nil
end

-- The character's class file (UnitClass's second answer), or nil.
HC.ClassFile = classFile

-- GC.ForeverUpgrades.TooltipVerdict on the client's own reads and the character's own weights:
-- the item's kind first, and only for gear the weights, the style and the model. By Forever
-- Leveling BiS when HERO weighs by it, and by GoldCap's weights when it failed the piece.
function HC.TooltipVerdict(link)
  if not enabled() or not statsCall() then return nil end
  local d = realDriver()
  local itemID = itemIdOf(link)
  if not itemID then return nil end
  local U = GC.ForeverUpgrades
  local equipLoc = d.instant(itemID)
  if not (U.GROUP_OF[equipLoc] or U.SECOND_OF[equipLoc]) then return nil end
  local class, prefs = classFile(), GC.ForeverScan.Prefs()
  local style = wornStyle(d, prefs, class)
  if U.WeightSource(prefs) == "flbis" then
    local lines, failed = U.TooltipVerdict(link, d, U.WeightsFor(nil, class), { style = style, flb = true })
    if not failed then return lines end
  end
  local model = U.ModelFor(d, class, false)
  return (U.TooltipVerdict(link, d, U.WeightsFor(prefs, class, model), { style = style, model = model }))
end
