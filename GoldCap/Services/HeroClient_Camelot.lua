-- GoldCap/Services/HeroClient_Camelot.lua: HERO's side of the WoW: Forever client
-- (GoldCap_Camelot.toc only). The reads the engine (Core/HeroEngine.lua) weighs through, what the
-- session keeps of them, the character's context (class, level, weights, style, Forever Leveling
-- BiS: its scores kept in memory under its key, and HC.FlbSpec, the spec it scores for),
-- GC.ForeverUpgrades.Current's answer, and the tooltip's upgrade line. Core/ForeverUpgrades.lua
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

-- Whether the client handed a value addon code cannot count with (issecretvalue, WoW: Forever's
-- answer while unit stats are restricted). False on a client without the call.
local function isSecret(v)
  local is = _G.issecretvalue
  if type(is) ~= "function" then return false end
  local ok, yes = pcall(is, v)
  return ok and yes == true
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
-- once it gave one; never "still loading", "no score" or a call that errored. flbApi, the table it
-- came from. flbNil: the items it gave no score without saying it still loads them: it answers so
-- for a piece the game holds whose stats have not come yet (its Equipped.lua, GameItem), so they
-- are asked again on the live service's next re-poll (an open, a chase). Its scores read the client's item cache, which
-- holds only part of a scan, so asked again on every build its "still loading" moved from one half
-- of the lots to the other: the count of items left jumped 108, 89, 107, 87 and back (owner's
-- probe, 2026-12-01). Kept in this session's memory only, never in SavedVariables: its licence lets
-- an addon call it, not copy its data. Kept while its key stays (flbKey below), dropped when it
-- moves, and with another table.
local keptFlb, flbApi, flbNil = {}, nil, {}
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
-- keptSheet: the role models' numbers (sheet() below) as last read whole, and at what level.
local keptSheet = nil

local function playerLevel()
  local ok, l = pcall(_G.UnitLevel, "player")
  return ok and tonumber(l) or 1
end

-- When the character's numbers are read: once per level, talents and gear worn (measureKey), never
-- again for a buff, a debuff or a crit that moved. They used to be read on every weighing, and a
-- buff's attack power moved the DPS model, the weights from it and the engine's key, so every slot
-- was weighed again for a Battle Shout (the lag the owner felt, 06.12). A snapshot is filed under
-- the key it was read at and handed back while that key stands. The client settles a new level or
-- a piece put on a moment after its event (Core/Init.lua: PLAYER_LEVEL_UP fires before the level
-- settles), so the first read under a new key is read once more MEASURE_AGAIN_S later, and then
-- stands. A buff up at that moment stays in the numbers until the next level, talent or piece.
local MEASURE_AGAIN_S = 2
-- The client calls char() reads: a client without one has no DPS model, kept numbers or not.
local CHAR_CALLS = { "UnitAttackPower", "UnitRangedAttackPower", "GetCritChance", "UnitStat", "GetAttackPowerForStat",
  "GetRangedAttackPowerForStat", "GetCritChanceFromStat" }
-- Bumped by the talent events (below): what the talents are is read by the spec's own reads.
local talentEpoch = 0
local measured = {}    -- per read: { key, again = GetTime() for the read once more, or nil, out = the read }
-- Set by the live service (below): a first read under a new key asks for one more weighing once its
-- second read is due, so the numbers settle while the tab is up with nothing else moving.
local afterMeasure = nil

local function measureKey()
  local parts = { playerLevel(), talentEpoch }
  for slot = 1, 19 do
    local ok, link = pcall(_G.GetInventoryItemLink, "player", slot)
    parts[#parts + 1] = ok and type(link) == "string" and (link:match("item:[%-%d:]+") or link) or "-"
  end
  return table.concat(parts, "|")
end

local function clockNow()
  local getTime = _G.GetTime
  if type(getTime) ~= "function" then return nil end
  local ok, t = pcall(getTime)
  return ok and tonumber(t) or nil
end

-- A snapshot of read() (named `name`) under the key now: the one kept while its key stands and its
-- second read is not due, else read() again. A read that does not answer whole is never kept as a
-- snapshot: it is asked again on the next weighing (read() itself falls back to the last numbers).
local function snapshot(name, read)
  local key = measureKey()
  local t = clockNow()
  local m = measured[name]
  if m and m.key == key and not (m.again and t and t >= m.again) then return m.out end
  local out, whole = read()
  if whole then
    local first = not (m and m.key == key)
    m = { key = key, out = out, again = first and t and t + MEASURE_AGAIN_S or nil }
    measured[name] = m
    if m.again and afterMeasure then afterMeasure() end
  end
  return out
end

-- The talent trees as WoW: Forever's own talent frame reads them (Blizzard_PlayerSpells/Camelot/
-- ClassTalents/Blizzard_ClassTalentsFrame.lua, RefreshTreeHeaders): the active config
-- (C_ClassTalents.GetActiveConfigID), its tree (C_Traits.GetConfigInfo's treeIDs), the tree's groups,
-- one per talent tree with its skill line and its name in the player's language
-- (C_Traits.GetGroupDisplayInfoByTreeID), and the points spent in each (C_Traits.GetGroupCurrencyInfo,
-- currencyInfos[1].spent). A group the currency read leaves out shows 0 in that frame, and so it
-- does here; the 14.11 probe saw exactly that for a rogue's two empty trees. A list of
-- { line, spent, name, icon } (Core/HeroSpec.lua's read; icon the tree's own, as that frame draws
-- it), or nil while any step does not answer.
local function readTalents()
  local ct, tr = _G.C_ClassTalents, _G.C_Traits
  if type(ct) ~= "table" or type(tr) ~= "table" then return nil end
  local function ask(t, name, ...)
    if type(t[name]) ~= "function" then return nil end
    local ok, v = pcall(t[name], ...)
    if not ok or isSecret(v) then return nil end
    return v
  end
  local configID = ask(ct, "GetActiveConfigID")
  if type(configID) ~= "number" then return nil end
  local info = ask(tr, "GetConfigInfo", configID)
  local treeID = type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1] or nil
  if type(treeID) ~= "number" then return nil end
  local groups = ask(tr, "GetGroupDisplayInfoByTreeID", treeID)
  if type(groups) ~= "table" or #groups == 0 then return nil end
  local out, ids = {}, {}
  for _, g in ipairs(groups) do
    if type(g) == "table" and type(g.groupID) == "number" then
      out[#out + 1] = { group = g.groupID, line = g.skillLineID, spent = 0,
        name = type(g.displayName) == "string" and not isSecret(g.displayName) and g.displayName or nil,
        icon = type(g.icon) == "number" and not isSecret(g.icon) and g.icon or nil }
      ids[#ids + 1] = g.groupID
    end
  end
  local spent = ask(tr, "GetGroupCurrencyInfo", configID, ids)
  if type(spent) ~= "table" then return nil end
  for _, c in ipairs(spent) do
    local first = type(c) == "table" and type(c.currencyInfos) == "table" and c.currencyInfos[1] or nil
    local n = type(first) == "table" and first.spent or nil
    if type(n) == "number" and not isSecret(n) then
      for _, row in ipairs(out) do
        if row.group == c.traitNodeGroupID then row.spent = n end
      end
    end
  end
  return out
end

-- The trees as last read whole: read again after a talent event (talentEpoch moved) or until one
-- read answers. A read that does not answer keeps the last one, never counting as no points.
local talentsKept, talentsAt = nil, nil
local function talents()
  if talentsAt ~= talentEpoch then
    local read = readTalents()
    if read then talentsKept, talentsAt = read, talentEpoch end
  end
  return talentsKept
end

local function charKey()
  local game = GC.Game
  return game and type(game.CharacterKey) == "function" and game.CharacterKey() or nil
end

-- The spec and role HERO weighs this character's gear for (GC.HeroSpec.Resolve over the talent
-- trees and the player's own choice for the character), with r.char, its key. nil off WoW: Forever
-- or for a class GoldCap has no trees for.
function HC.Spec()
  local class, S = classFile(), GC.HeroSpec
  if not (class and S) then return nil end
  local key = charKey()
  local scan = GC.ForeverScan
  local prefs = scan and scan.Prefs and scan.Prefs() or nil
  local mine = GC.ForeverUpgrades.HeroChar(prefs, key)
  local r = S.Resolve(class, talents(), mine and { spec = mine.spec, role = mine.role } or nil)
  if r then r.char = key end
  return r
end

-- The talent trees as the spec reads them, for the dev build's probe (GoldCap/Dev/HeroProf.lua).
function HC.Talents() return talents() end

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
      -- Nothing at all from an item the client has not loaded is no answer yet, not an item without
      -- stats: kept, it would leave the piece out of every sum for the session.
      if next(t) == nil and d.info(s) == nil then return nil end
      t = GC.ForeverUpgrades.InPercent(t)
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
    -- secret (or errors) for now gives keptChar, at the level it was read. Read once per level,
    -- talents and gear worn (snapshot above), never for a buff.
    char = function()
      for _, name in ipairs(CHAR_CALLS) do
        if type(_G[name]) ~= "function" then return nil end
      end
      return snapshot("char", d.readChar)
    end,
    -- The reads themselves, and whether they answered whole.
    readChar = function()
      local absent = false
      local function call(fn, ...)
        if type(fn) ~= "function" then
          absent = true
          return nil
        end
        local ok, a, b, c = pcall(fn, ...)
        if not ok or isSecret(a) or isSecret(b) or isSecret(c) then return nil end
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
        if absent or not keptChar or keptChar.level ~= playerLevel() then return nil, false end
        return keptChar.out, false
      end
      keptChar = { level = playerLevel(), out = out }
      return out, true
    end,
    -- The numbers the role models weigh by (Core/HeroModels.lua), each as WoW: Forever's character
    -- sheet reads it (Camelot's PaperDollFrameStats.lua, PaperDollFrame.lua and
    -- PaperDollFrameConstants.lua). Read once per level, talents and gear worn (snapshot), never for
    -- a buff. A field whose call the client lacks is left out (the role's default); one it keeps
    -- secret or that errors is the last one read whole at the same level (keptSheet), or left out.
    sheet = function() return snapshot("sheet", d.readSheet) end,
    readSheet = function()
      local missed = false
      local function pack(...) return { n = select("#", ...), ... } end
      local function call(fn, ...)
        if type(fn) ~= "function" then return nil end
        local res = pack(pcall(fn, ...))
        if not res[1] then missed = true return nil end
        for i = 2, res.n do
          if isSecret(res[i]) then missed = true return nil end
        end
        return unpack(res, 2, res.n)
      end
      local function num(v) return type(v) == "number" and v or nil end
      local L = playerLevel()
      local out = { level = L }
      local function stat(i)
        local _, eff = call(_G.UnitStat, "player", i)
        return num(eff)
      end
      local agi, int, spi = stat(2), stat(4), stat(5)
      out.int, out.spi = int, spi
      -- Spell power per school (holy 2 to arcane 7, as PaperDollFrame_SetSpellPower reads it), healing,
      -- spell crit (a percent, kept as a fraction) and what ten more intellect add to it (the sheet's
      -- GetSpellCritChanceFromStat, a fraction), spell hit (GetSpellHitModifier and the hit rating's
      -- bonus, as PaperDollFrame_SetHitChance adds them).
      if type(_G.GetSpellBonusDamage) == "function" then
        out.sp = {}
        for school = 2, 7 do out.sp[school] = num(call(_G.GetSpellBonusDamage, school)) end
      end
      out.heal = num(call(_G.GetSpellBonusHealing))
      local crit = num(call(_G.GetSpellCritChance))
      out.spellCrit = crit and crit / 100 or nil
      if int then
        local a, b = num(call(_G.GetSpellCritChanceFromStat, 4, int)), num(call(_G.GetSpellCritChanceFromStat, 4, int + 10))
        if a and b then out.spellCritPerInt = (b - a) / 10 end
        -- The mana ten more intellect give, as the sheet's intellect line counts it: the first
        -- INTELLECT_BREAK points one each, every point past them MANA_PER_INTELLECT.
        local per, brk = num(_G.MANA_PER_INTELLECT), num(_G.INTELLECT_BREAK)
        if per and brk then
          local function bonus(v) return math.min(brk, v) + (math.max(brk, v) - brk) * per end
          out.manaPerInt = (bonus(int + 10) - bonus(int)) / 10
        end
      end
      local function hitOf(modifier, rating, index)
        local mod = num(call(modifier))
        if not mod then return nil end
        return mod + (num(call(_G.GetCombatRatingBonus, num(_G[rating]) or index)) or 0)
      end
      out.spellHit = hitOf(_G.GetSpellHitModifier, "CR_HIT_SPELL", 8)
      out.rangedHit = hitOf(_G.GetRangedHitModifier, "CR_HIT_RANGED", 7)
      out.meleeHit = hitOf(_G.GetHitModifier, "CR_HIT_MELEE", 6)
      -- Mana (the power type 0 pool), its regen per second out of casting and while casting
      -- (GetManaRegen), and what a point of spirit gives out of casting (GetManaRegenFromSpirit, over
      -- the spirit it is for: a share, as the client has no read at ten more).
      out.mana = num(call(_G.UnitPowerMax, "player", 0))
      local base, casting = call(_G.GetManaRegen)
      out.regenBase, out.regenCast = num(base), num(casting)
      local fromSpirit = num((call(_G.GetManaRegenFromSpirit)))
      if fromSpirit and spi and spi > 0 then out.regenSpiritPer = fromSpirit / spi end
      -- A tank's: health and health per stamina, armour and what it cuts from a same-level hit and
      -- what 100 more would (C_PaperDollInfo.GetArmorEffectiveness, a fraction), a shield in the off
      -- hand, the chances to dodge, parry and block (percents), the shield's block value, the dodge a
      -- point of agility gives (GetDodgeChanceFromAttribute, a fraction, over the agility), the
      -- defense skill with its bonus.
      out.hp = num(call(_G.UnitHealthMax, "player"))
      out.hpPerSta = num(call(_G.UnitHPPerStamina, "player"))
      local _, armor = call(_G.UnitArmor, "player")
      out.armor = num(armor)
      local pd = _G.C_PaperDollInfo
      if type(pd) == "table" then
        if out.armor then
          local a = num(call(pd.GetArmorEffectiveness, out.armor, L))
          local b = num(call(pd.GetArmorEffectiveness, out.armor + 100, L))
          if a and b then out.armorDR, out.armorDRPer = a, (b - a) / 100 end
        end
        local shield = call(pd.OffhandHasShield)
        if type(shield) == "boolean" then out.shield = shield end
      end
      out.dodge, out.parry = num(call(_G.GetDodgeChance)), num(call(_G.GetParryChance))
      out.block, out.blockValue = num(call(_G.GetBlockChance)), num(call(_G.GetShieldBlock))
      local fromAgi = num(call(_G.GetDodgeChanceFromAttribute))
      if fromAgi and agi and agi > 0 then out.dodgePerAgi = fromAgi * 100 / agi end
      local skill, bonus = call(_G.UnitDefenseSkill, "player")
      if num(skill) then out.defense = skill + (num(bonus) or 0) end
      if not missed then
        keptSheet = { level = L, out = out }
        return out, true
      end
      -- Kept numbers stand in for a read held back, at the same level.
      if keptSheet and keptSheet.level == L then
        for k, v in pairs(keptSheet.out) do
          if out[k] == nil then out[k] = v end
        end
      end
      return out, false
    end,
    -- Forever Leveling BiS's ScoreItem for an item string or a link, by its full link (info): its
    -- score, and true while the client or the addon still loads the item. nil alone for a piece it
    -- does not score, and when there is no such call or it errors.
    score = function(s, offHand)
      local api = _G.ForeverLevelingBiS_API
      if type(api) ~= "table" or type(api.ScoreItem) ~= "function" then return nil end
      if api ~= flbApi then
        if Prof.on and next(keptFlb) ~= nil then Prof.FlbWiped() end
        keptFlb, flbApi, flbNil = {}, api, {}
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
      if wait ~= true then
        if type(v) == "number" and v == v and math.abs(v) ~= math.huge then
          keptFlb[key] = v
        else
          local id = itemIdOf(link)
          if id then flbNil[id] = true end
        end
      end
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

-- Forever Leveling BiS's key ---------------------------------------------------------------------
--
-- What its ScoreItem answers by (its API, version 4): the spec, the weapon setup and the class it
-- scores for (GetSpec), its weights (GetWeights, the player's profile or its own, by level), the
-- character's level, and only where hit counts against caps (GetHit answers: level 60, not a
-- healer) the hit the character has and the gear worn, since a piece's hit then counts on top of
-- the hit without the piece it replaces. Read again only after its OnChanged said something may
-- have moved: the same key keeps every score (it fires as item data loads too, and then only the
-- pieces still loading are asked again), another one drops them all and the engine weighs again.
-- Its weights are folded into a number and never kept: its licence does not allow copying them.

-- A number made of a table's keys and values, sorted, a few levels down: it moves when they do and
-- holds nothing of them. Plain arithmetic under 2^32.
local function hashOf(t, h, depth)
  h, depth = h or 7, depth or 0
  local function mix(v)
    local s = tostring(v)
    for i = 1, #s do h = (h * 31 + s:byte(i)) % 4294967296 end
    h = (h * 31 + 59) % 4294967296
  end
  if depth > 3 then return h end
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, k in ipairs(keys) do
    mix(k)
    local v = t[k]
    if type(v) == "table" then h = hashOf(v, h, depth + 1) elseif type(v) ~= "function" then mix(v) end
  end
  return h
end

-- What the UI says of the spec it scores for (FlbSpec): its key, its setup, its name (its first spec
-- line's label as its tooltips show it, else the key as words) and where its weights come from
-- (GetWeights' info.source: "model", or the name of the player's profile).
local function specOf(api, spec, setup, info)
  local name
  if type(api.GetSpecLines) == "function" then
    local ok, lines = pcall(api.GetSpecLines)
    local line = ok and type(lines) == "table" and lines[1] or nil
    if type(line) == "table" and type(line.label) == "string" and line.label ~= "" then name = line.label end
  end
  return { key = spec, setup = setup, name = name or GC.ForeverUpgrades.SpecName(spec),
    source = type(info) == "table" and info.source or nil }
end

-- The key as a string (nothing of its weights in it but their number), and the spec for the UI.
-- nil key: it names no spec yet (before PLAYER_LOGIN). false key: its weights cannot be read now,
-- so nothing can tell whether they moved.
local function flbSignature(api)
  local ok, spec, setup, class = pcall(api.GetSpec)
  if not (ok and type(spec) == "string" and spec ~= "") then return nil, nil end
  local okW, weights, info = pcall(api.GetWeights)
  local about = specOf(api, spec, setup, okW and info or nil)
  if not (okW and type(weights) == "table") then return false, about end
  local h = hashOf(weights)
  if type(info) == "table" and type(info.hitCaps) == "table" then h = hashOf(info.hitCaps, h) end
  local parts = { spec, tostring(setup), tostring(class), playerLevel(), h }
  if type(api.GetHit) == "function" then
    local okH, hit = pcall(api.GetHit)
    if not okH or hit ~= nil then
      parts[#parts + 1] = okH and type(hit) == "table" and hashOf(hit) or "?"
      -- Every slot worn, trinkets too: hit on any of them counts.
      for slot = 1, 19 do
        local okL, link = pcall(_G.GetInventoryItemLink, "player", slot)
        parts[#parts + 1] = okL and type(link) == "string" and keptKey(link) or "-"
      end
    end
  end
  return table.concat(parts, "|"), about
end

-- flbEpoch: the engine's key for it (its opts.flbKey), a number that moves whenever its scores may.
-- flbSeen: the table the key was read from; flbSig: the key as last read; flbSpec: its spec for
-- the UI; flbDirty: its OnChanged fired since (or nothing was read yet).
local flbEpoch, flbSeen, flbSig, flbSpec, flbDirty = 0, nil, nil, nil, true
local flbHookedTo = nil

-- The kept scores go, and the engine's key moves.
local function flbWipe()
  if Prof.on and next(keptFlb) ~= nil then Prof.FlbWiped() end
  keptFlb, flbNil = {}, {}
  flbEpoch = flbEpoch + 1
end

-- The engine's key, its signature read again first when its OnChanged fired (or it could not be
-- joined, and then every time). Another table: a new key. A table without GetWeights cannot be
-- told apart this way: its OnChanged drops the scores itself (hookFlb), as before version 2.
local function flbKey()
  local api = _G.ForeverLevelingBiS_API
  if api ~= flbSeen then
    flbSeen, flbSig, flbSpec, flbDirty = api, nil, nil, true
    flbWipe()
  end
  if not flbDirty and flbHookedTo == api then return flbEpoch end
  if type(api) ~= "table" or type(api.GetSpec) ~= "function" then
    flbDirty = false
    return flbEpoch
  end
  if type(api.GetWeights) ~= "function" then
    local ok, spec, setup = pcall(api.GetSpec)
    if ok and type(spec) == "string" and spec ~= "" then
      flbSpec, flbDirty = specOf(api, spec, setup, nil), false
    end
    return flbEpoch
  end
  local sig, about = flbSignature(api)
  if sig == nil then return flbEpoch end            -- no spec yet: read again next time
  flbSpec, flbDirty = about, false
  -- Weights it could not read leave the key unknown (false): the scores go now, and again once it
  -- can be read, since nothing tells what they were asked under.
  if sig == false or sig ~= flbSig then
    if sig == false or flbSig ~= nil then flbWipe() end
    flbSig = sig
  end
  return flbEpoch
end

-- Forever Leveling BiS's OnChanged, joined once per table of its (its spec, level, weights, gear,
-- item data or spec lines may have changed). With GetWeights it only marks the key to read again,
-- at the next build or tooltip; without, the scores go at once. And the HERO tab is told through
-- its single path (GC.Hero.OnFlbChanged, the live service), never inside a build, and only while it
-- weighs by it: while the tab is hidden that only marks it to weigh again.
local function hookFlb()
  local api = _G.ForeverLevelingBiS_API
  if api == flbHookedTo then return end
  if type(api) ~= "table" or type(api.OnChanged) ~= "function" then return end
  local joined = pcall(api.OnChanged, function()
    if _G.ForeverLevelingBiS_API ~= api then return end
    if type(api.GetWeights) == "function" then
      flbDirty = true
      if Prof.on then Prof.FlbChanged(false) end
    else
      if Prof.on then Prof.FlbChanged(next(keptFlb) ~= nil) end
      keptFlb, flbNil = {}, {}
      flbEpoch = flbEpoch + 1
      flbDirty = true
    end
    local hero, scan = GC.Hero, GC.ForeverScan
    if not (hero and hero.OnFlbChanged and scan and scan.Prefs) then return end
    local U = GC.ForeverUpgrades
    if U.WeightSource(scan.Prefs(), U.WeightsCtx(HC.Spec())) == "flbis" then hero.OnFlbChanged() end
  end)
  if joined then flbHookedTo = api end
end

-- Which spec Forever Leveling BiS scores for, for the UI: { key, setup, name, source } (specOf), or
-- nil while it is not there or names none.
function HC.FlbSpec()
  hookFlb()
  flbKey()
  return flbSpec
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

-- GoldCap's weights for the character (GC.ForeverUpgrades.Weigh) on the session's reads: the
-- role models' numbers (sheet()) only for a role that weighs by them, a melee class's DPS model by
-- char() alone. read: the DPS model's one tooltip read for the worn main hand's speed.
local function weighBy(prefs, class, driver, spec, read)
  local role = spec and spec.role or nil
  local sheet = nil
  if type(driver) == "table" and type(driver.sheet) == "function" and (role ~= "melee" or class == "DRUID") then
    sheet = driver.sheet()
  end
  return GC.ForeverUpgrades.Weigh(prefs, class, driver, { read = read, spec = spec, sheet = sheet })
end

-- The role a character's gear is for while Forever Leveling BiS weighs it: of the spec it scores for,
-- `flb`, where GoldCap knows that tree, else of the character's own (HC.Spec's answer).
local function flbRole(class, flb, spec)
  local S = GC.HeroSpec
  local tree = S and S.TreeOf(class, flb) or spec
  return tree and tree.role or nil
end

-- Where Forever Leveling BiS last scored no piece at all (the engine's flbFailed): its key, the
-- scan and the level. Until one of them moves, HERO weighs by GoldCap's weights at once instead of
-- weighing every piece twice on each change of gold or gear.
local flbFailedAt = nil

-- What HERO weighs now, as Current answers it: p.r, a finished answer (no scan, no stats call),
-- or the engine's arguments (p.gear, p.weights, p.skip, p.opts) with what the answer carries
-- besides (p.at, p.weights, p.style, p.model, p.source, p.spec). p.flb: weighed by Forever
-- Leveling BiS (p.flbAt, where); noFlb: by GoldCap's weights whatever is chosen, after Forever
-- Leveling BiS failed.
local function plan(skipUsable, noFlb)
  hookFlb()
  local U = GC.ForeverUpgrades
  local gear, fold = GC.ForeverScan.Gear()
  local class, prefs = classFile(), GC.ForeverScan.Prefs()
  local driver = statsCall() and realDriver() or nil
  local heroSpec = HC.Spec()
  local source, spec = U.WeightSource(prefs, U.WeightsCtx(heroSpec))
  if noFlb then source = "goldcap" end
  local p = { source = source, spec = spec, skip = skipUsable, heroSpec = heroSpec }
  if source == "flbis" and gear and driver then
    local at = table.concat({ flbKey(), tostring(gear), tostring(gear.at), playerLevel() }, "|")
    if at == flbFailedAt then
      source, p.source = "goldcap", "goldcap"
    else
      -- GoldCap's defaults name the stats each choice lists, never the player's own weights.
      p.weights, p.style = U.WeightsFor(nil, class), wornStyle(driver, prefs, class)
      p.opts = { style = p.style, role = flbRole(class, spec, heroSpec), share = U.Share(prefs), flb = true,
        flbKey = flbKey() }
      p.gear, p.at, p.flb, p.flbAt = gear, fold.at, true, at
      return p
    end
  end
  local w = source ~= "flbis" and weighBy(prefs, class, driver, p.heroSpec, not skipUsable) or {}
  if not gear then
    p.r = { slots = {}, loading = 0, noScan = true, model = w.model, weightsFrom = w.from, role = w.role,
      weightsCtx = w.ctx }
  elseif not driver then
    p.r = { slots = {}, loading = 0, noStats = true }
  else
    p.weights, p.style, p.model = w.weights, wornStyle(driver, prefs, class), w.model
    p.weightsFrom, p.role, p.weightsCtx = w.from, w.role, w.ctx
    -- The engine weighs by the DPS model alone; a role model's weights are its whole answer.
    p.opts = { style = p.style, role = w.role, model = w.dps, share = U.Share(prefs) }
    p.gear, p.at = gear, fold.at
  end
  return p
end

-- The engine's answer with what the plan says besides it; a finished answer with its source.
local function decorate(r, p)
  if not p.r then
    r.at, r.weights, r.style, r.model = p.at, p.weights, p.style, p.model
    r.weightsFrom, r.role, r.weightsCtx = p.weightsFrom, p.role, p.weightsCtx
  end
  r.source, r.flbSpec, r.heroSpec = p.source, p.spec, p.heroSpec
  if p.spec then flbKey() end
  r.flbInfo = p.spec and flbSpec or nil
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
-- weighed again by GoldCap's. r.flbSpec: its spec while it can weigh, whichever source is in force;
-- r.flbInfo, the same as HC.FlbSpec says it ({ key, setup, name, source }).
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
    flbFailedAt = p.flbAt
    p = plan(skipUsable, true)
    r = p.r or weigh()
  end
  decorate(r, p)
  -- The engine's answer is the live service's too: not its marks of a job under way.
  r.working, r.polling, r.partial = nil, nil, nil
  if Prof.on then Prof.BuildEnd(r) end
  return r
end

-- The session's kept client answers, for the dev build's profiler alone (GoldCap/Dev/HeroProf.lua
-- counts them): info, stats, usable, speed and Forever Leveling BiS's scores.
function HC.Kept()
  return keptInfo, keptStats, keptUsable, keptSpeed, keptFlb
end

-- GoldCap's weights for the character now (GC.ForeverUpgrades.Weigh's answer), for /gc weights: nil
-- on a client that reports no item stats.
function HC.Weigh()
  local driver = statsCall() and realDriver() or nil
  if not driver then return nil end
  return weighBy(GC.ForeverScan.Prefs(), classFile(), driver, HC.Spec(), false)
end

-- The session's driver, for /gc weights (GC.ForeverUpgrades.SlashWeights): nil on a client that
-- reports no item stats.
function HC.Driver()
  return statsCall() and realDriver() or nil
end

-- The character's class file (UnitClass's second answer), or nil.
HC.ClassFile = classFile

-- The live service ----------------------------------------------------------------------------
--
-- What the HERO tab (UI/HeroFrame.lua) weighs through, on the session's engine, a few milliseconds
-- a frame (Core/HeroSchedule.lua): Open() hands back what is known now and starts the work,
-- Close() stops it, Request(why) says something moved (gold, gear, a weight, the style, the
-- source, a riding cost), OnItemInfo(itemID) an item's information arrived, OnScan(kind) a scan
-- was saved ("late": its late links), OnFlbChanged() Forever Leveling BiS's answers moved. Each
-- answer goes to GC.Hero.Render as it comes, r.working while the engine weighs or is about to and
-- r.polling while it will ask the client again in a moment. While the tab is hidden nothing is
-- weighed: a change only marks it, and the next Open weighs at once. And r.partial while a job
-- runs: the answer is mid-way, its set may still be the last answer's.

-- Bumped by every change HERO is told of (HC.Request, Forever Leveling BiS): the tooltip's kept
-- verdicts are of an older one past it.
local changes = 0

local live = nil   -- the session's schedule, made on the first Open
local shown = false
local job = nil    -- the plan the schedule's job weighs (plan above)
local last = nil   -- the last answer handed out

-- The links of what the bags hold (bags 0 to 4), for the engine's bag pieces (its Overview's
-- "in_bags"). Read on an Open and on BAG_UPDATE_DELAYED while the tab is up, never on a paint.
local function bagLinks()
  local c = _G.C_Container
  if type(c) ~= "table" or type(c.GetContainerNumSlots) ~= "function" or type(c.GetContainerItemLink) ~= "function" then
    return {}
  end
  if Prof.on then Prof.Push("bags") end
  local out = {}
  for bag = 0, 4 do
    local ok, n = pcall(c.GetContainerNumSlots, bag)
    for slot = 1, ok and tonumber(n) or 0 do
      local okL, link = pcall(c.GetContainerItemLink, bag, slot)
      if okL and type(link) == "string" then out[#out + 1] = link end
    end
  end
  if Prof.on then Prof.Pop() end
  return out
end

-- BAG_UPDATE_DELAYED while the tab is up: its gold toward a mount counts the bags, and the engine
-- weighs what they hold again when that changed. And always, the talent events (WoW: Forever's
-- talent frame, Blizzard_ClassTalentsFrame.lua, and the 14.11 talent probe read the trees through
-- C_Traits; dual specs swap with ACTIVE_TALENT_GROUP_CHANGED) and a level up: the character's
-- numbers and its spec are read again, and the tab weighs again while it is up.
local TALENT_EVENTS = { TRAIT_CONFIG_UPDATED = true, PLAYER_TALENT_UPDATE = true, ACTIVE_TALENT_GROUP_CHANGED = true,
  ACTIVE_COMBAT_CONFIG_CHANGED = true }
function HC.OnCharacterEvent(event)
  if TALENT_EVENTS[event] then talentEpoch = talentEpoch + 1 end
  HC.Request(TALENT_EVENTS[event] and "talents" or "level")
end

local events = nil
if type(CreateFrame) == "function" then
  events = CreateFrame("Frame")
  events:SetScript("OnEvent", function(_, event)
    if TALENT_EVENTS[event] or event == "PLAYER_LEVEL_UP" then return HC.OnCharacterEvent(event) end
    if event ~= "BAG_UPDATE_DELAYED" or not shown then return end
    if GC.Hero and GC.Hero.OnBags then GC.Hero.OnBags() end
    if engine and engine:SetBags(bagLinks()) and live then live:Request("bags") end
  end)
  for event in pairs(TALENT_EVENTS) do pcall(events.RegisterEvent, events, event) end
  pcall(events.RegisterEvent, events, "PLAYER_LEVEL_UP")
  HC._events = events
end

-- One more weighing once a first read's second read is due, while the tab is up.
afterMeasure = function()
  local timer = _G.C_Timer
  if not (shown and live and type(timer) == "table" and type(timer.After) == "function") then return end
  timer.After(MEASURE_AGAIN_S, function() if live then live:Request("measure") end end)
end

-- The job's answer as it stands: the engine's with what its plan says besides, or the plan's own
-- finished answer; nil before the first job.
local function answer()
  if not job then return nil end
  if job.r then return decorate(job.r, job) end
  return decorate(sessionEngine():Result(), job)
end

local function stamped(r)
  if not r then return nil end
  r.working = live ~= nil and live:Busy() or nil
  r.polling = live ~= nil and live:Polling() or nil
  r.partial = live ~= nil and live:Running() or nil
  last = r
  return r
end

-- The schedule's host: the client's timer and clocks, and the job on the session's engine.
local function host()
  return {
    after = function(seconds, fn) _G.C_Timer.After(seconds, fn) end,
    clock = type(_G.debugprofilestop) == "function" and _G.debugprofilestop or nil,
    now = type(_G.GetTime) == "function" and _G.GetTime or nil,
    start = function(_, repoll)
      job = plan(false)
      if job.r then return end
      local e = sessionEngine()
      e:Sync(job.gear, job.weights, job.skip, job.opts)
      if repoll then
        e:Repoll()
        -- And the pieces Forever Leveling BiS gave no score: asked again on an open and a chase,
        -- so the give-up rule bounds them (they move no count of items loading).
        if job.flb and next(flbNil) ~= nil then
          local ids = flbNil
          flbNil = {}
          e:Recheck(ids)
        end
      end
    end,
    step = function(budgetMs)
      if job.r then return true end
      local e = sessionEngine()
      if not e:Advance(budgetMs) then return false end
      -- Forever Leveling BiS scored no piece: the same job goes on by GoldCap's weights, and only
      -- that answer is shown as its end.
      if job.flb and e:Result().flbFailed then
        flbFailedAt = job.flbAt
        job = plan(false, true)
        if job.r then return true end
        e:Sync(job.gear, job.weights, job.skip, job.opts)
        return false
      end
      return true
    end,
    result = function() return answer() or { slots = {}, loading = 0 } end,
    render = function(r)
      local hero = GC.Hero
      if hero and hero.Render then hero.Render(stamped(r), time()) end
    end,
    -- After a scan the tab was up for, the chat line with the count, as it was said before.
    finish = function(r, whys)
      if whys.scan or whys.late then GC.ForeverUpgrades.PrintCount(r, GC.ForeverScan._said) end
    end,
    unsure = function() return sessionEngine():Unsure() end,
  }
end

-- The tab came up: what is known now (the first frame's work done), the rest on its way.
function HC.Open()
  if not enabled() then return nil end
  local timer = _G.C_Timer
  if not (GC.HeroSchedule and type(timer) == "table" and type(timer.After) == "function") then
    return HC.Current()
  end
  shown = true
  if events then pcall(events.RegisterEvent, events, "BAG_UPDATE_DELAYED") end
  sessionEngine():SetBags(bagLinks())
  live = live or GC.HeroSchedule.New(host())
  live:Show()
  return stamped(answer())
end

function HC.Close()
  shown = false
  if events then pcall(events.UnregisterEvent, events, "BAG_UPDATE_DELAYED") end
  if live then live:Hide() end
end

-- What the tab shows now, as last weighed.
function HC.Result() return stamped(answer()) end

-- The window's overview (Core/HeroEngine.lua's Overview: every slot's offer within the budget, or
-- why it has none, and the set's totals) as the session's engine holds it now, with the source it
-- weighed by and Forever Leveling BiS's spec; nil before the first job, and where no engine weighed.
function HC.Overview()
  if not (engine and job) or job.r then return nil end
  local ov = engine:Overview()
  ov.source, ov.flbInfo = job.source, job.spec and flbSpec or nil
  return ov
end

-- Something HERO weighs by moved. Hidden: marked, nothing weighed.
function HC.Request(why)
  changes = changes + 1
  if live then live:Request(why or "change") end
end

-- GET_ITEM_INFO_RECEIVED: the engine marks the item, and only an item the last answer waits on
-- asks for a job, under the give-up rule.
function HC.OnItemInfo(itemID)
  if engine and engine:OnItemInfo(itemID) and live then live:Chase("iteminfo") end
end

-- A scan was saved, or its late links read: the tab weighs it while it is up, and says the count
-- in chat after; hidden, it is only marked (no build, no chat line). Its items are new to read, so
-- the give-up rule starts over.
function HC.OnScan(kind)
  if live then live:Request(kind == "late" and "late" or "scan", { fresh = true }) end
end

-- Forever Leveling BiS's answers moved (its OnChanged, through GC.Hero.OnFlbChanged). It fires as
-- item data loads too: while the last answer waits for items, under the give-up rule. Each job for
-- it asks again for what the last answer waits on: where its key stays, nothing else is weighed
-- again, and the pieces it still loaded are the ones that may have moved.
function HC.OnFlbChanged()
  changes = changes + 1
  if not live then return end
  if (last and (tonumber(last.loading) or 0) > 0) or next(flbNil) ~= nil then
    if live:Chase("flb", true) or not shown then return end
    -- The give-up rule stopped chasing: a key that moved (its spec, weights, level) still weighs
    -- everything again, once, as a plain request.
    local before = flbEpoch
    if flbKey() ~= before then live:Request("flb", { repoll = true }) end
  else
    live:Request("flb", { repoll = true })
  end
end

-- The tooltip's verdict ------------------------------------------------------------------------
--
-- An item's tooltip is drawn again every 0.2 s while the cursor rests on a bag slot
-- (UI/Tooltip.lua), and each verdict weighs the piece against what is worn. A verdict is kept
-- VERDICT_S (the DPS model reads the character's buffed attack power and crit), only when every
-- read it made had answered, and only while nothing it weighs by moved: the level, Forever Leveling
-- BiS's key, and the changes HERO is told of (gold, gear, weights, style, source). Without
-- GetTime nothing is kept.
local VERDICT_S, VERDICT_CAP = 1.5, 500
local NOTHING = {}
local verdicts, verdictsAt, verdictsN = {}, nil, 0

-- The session's driver as one verdict reads it, and whether every read answered.
local function watched(d)
  local missed = false
  local w = setmetatable({}, { __index = d })
  w.info = function(s)
    local minLevel, link = d.info(s)
    if minLevel == nil then missed = true end
    return minLevel, link
  end
  w.stats = function(s)
    local t = d.stats(s)
    if t == nil then missed = true end
    return t
  end
  w.score = function(s, offHand)
    local v, wait = d.score(s, offHand)
    if wait then missed = true end
    return v, wait
  end
  return w, function() return not missed end
end

-- By Forever Leveling BiS when HERO weighs by it, and by GoldCap's weights when it failed the piece.
local function verdict(link, d)
  local U = GC.ForeverUpgrades
  local class, prefs = classFile(), GC.ForeverScan.Prefs()
  local style, heroSpec = wornStyle(d, prefs, class), HC.Spec()
  local source, spec = U.WeightSource(prefs, U.WeightsCtx(heroSpec))
  if source == "flbis" then
    local lines, failed = U.TooltipVerdict(link, d, U.WeightsFor(nil, class),
      { style = style, role = flbRole(class, spec, heroSpec), flb = true })
    if not failed then return lines end
  end
  local w = weighBy(prefs, class, d, heroSpec, false)
  return (U.TooltipVerdict(link, d, w.weights, { style = style, role = w.role, model = w.dps }))
end

-- GC.ForeverUpgrades.TooltipVerdict on the client's own reads and the character's own weights:
-- the item's kind first, and only for gear the weights, the style and the model.
function HC.TooltipVerdict(link)
  if not enabled() or not statsCall() then return nil end
  local d = realDriver()
  local itemID = itemIdOf(link)
  if not itemID then return nil end
  local U = GC.ForeverUpgrades
  local equipLoc = d.instant(itemID)
  if not (U.GROUP_OF[equipLoc] or U.SECOND_OF[equipLoc]) then return nil end
  hookFlb()
  local getTime = _G.GetTime
  if type(getTime) ~= "function" then return verdict(link, d) end
  local now = getTime()
  local epoch = table.concat({ changes, flbKey(), playerLevel() }, ":")
  if epoch ~= verdictsAt then verdicts, verdictsAt, verdictsN = {}, epoch, 0 end
  local key = keptKey(link)
  local kept = verdicts[key]
  if kept and now >= kept.at and now - kept.at < VERDICT_S then
    if kept.lines == NOTHING then return nil end
    return kept.lines
  end
  local w, sure = watched(d)
  local lines = verdict(link, w)
  if sure() then
    if verdictsN >= VERDICT_CAP then verdicts, verdictsN = {}, 0 end
    if not verdicts[key] then verdictsN = verdictsN + 1 end
    verdicts[key] = { at = now, lines = lines or NOTHING }
  end
  return lines
end
