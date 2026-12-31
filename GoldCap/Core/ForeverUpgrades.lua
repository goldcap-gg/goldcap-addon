local _, GC = ...

-- WoW: Forever's AH Upgrade Finder (plan 3e, growth spec D8; the HERO tab, 2026-11-13): for each
-- equipment slot, the piece in the player's last full scan (Core/ForeverGear.lua's lots) that this
-- character can use now and that beats what it wears by the most, whatever it costs (one over the
-- gold carried is marked overGold, not hidden); one a level or two ahead when nothing usable now
-- does. Beside it, up to ALTS others: the piece the best set for the gold carried puts there
-- (BestSet), a stronger piece a level or two ahead, and cheaper ones on the price frontier. It used
-- to be the cheapest piece that beat the worn one at all, which on the owner's save (2026-11-06)
-- offered "+1 armour" for 1s in every slot while greens with agility sat a silver or two dearer;
-- then the strongest the gold carried paid for, which at 0 gold showed one line saying everything
-- costs more and never the piece itself (owner's scan, 2026-11-13).
--
-- A score is the piece's own stats -- the client's GetItemStats, never a guess -- times the
-- class's stat weights, which the player sees in the window and changes with /gc weights. A piece
-- the client has not answered for (level or stats not loaded) is counted as loading and asked for;
-- effects GetItemStats does not list are not counted, and the window says what is.
--
-- Usable: judged for the character looking, never at scan time (the fold is account-wide). The
-- tooltip first -- a red line is the client saying no (armour or weapon skill, class, profession)
-- -- then Classic's class rules below when the tooltip cannot tell. Pure over an injected driver;
-- the client's is Services/HeroClient_Camelot.lua's realDriver.
GC.ForeverUpgrades = GC.ForeverUpgrades or {}

-- The HERO profiler's hooks. A dev build's GoldCap/Dev/HeroProf.lua fills this very table in place
-- and turns `on`; in a release `on` stays false, and each hook site costs one field read. Phases
-- nest (Push, Pop), each counted once: a tooltip read inside a score is the tooltip's time. The
-- hook sites are in Core/HeroIndex.lua, Core/HeroEngine.lua, Core/HeroSchedule.lua and
-- Services/HeroClient_Camelot.lua.
GC.HeroProf = GC.HeroProf or { on = false }

local C = {
  LEVEL_AHEAD = 2,         -- "for later": a required level up to this many above the character's
  MIN_GAIN_SHARE = 0.05,   -- an upgrade beats the worn piece by at least 5% of its score
  -- ...and by at least this many points of the character's top primary stat (its largest weight
  -- among STR/AGI/STA/INT/SPI): +1 agility for a rogue, +2 strength, +100 armour. A white piece
  -- worn has almost no score, so 5% of it let "+3 armour" for 6s through (owner's save, 2026-11-06).
  MIN_GAIN_POINTS = 1,
  -- With the stats the player picked and weapon damage not among them (Picks): the hand the class
  -- fights with keeps its weapon unless the new one swings for at least this share of it.
  KEEP_SWING = 0.95,
  FIGHTING_HAND = 0.5,     -- the least HANDS share of a hand the class fights with
  TOOLTIP_CHECKS = 5,      -- tooltip reads per slot and per pass, strongest first
  ALTS = 3,                -- other choices shown beside a slot's strongest piece
  -- Each cheaper choice costs at most this share of the one shown before it (the first, of the
  -- strongest): 100, 90, 80 would be three lines saying the same thing.
  ALT_PRICE_STEP = 0.8,
  FRONTIER_CHECKS = 8,     -- tooltip reads per slot for its cheaper choices, and again for its set choices
  SET_STATES = 400,        -- the best set's partial sets kept after each group (BestSet)
  REQUEST_PER_BUILD = 100, -- item-data requests per build
  -- Weapon-speed tooltip reads per build (Build's speedOfItem). A rogue's first build read one for
  -- every main-hand lot it weighed, several hundred C_TooltipInfo.GetHyperlink calls in one frame
  -- (13.11); the rest wait for the next build, strongest first.
  SPEED_READS = 40,
  -- The seconds between a class's weapon-swing abilities, for a class whose main hand is weighed by
  -- its speed (DpsFactor): a rogue's Sinister Strike costs 45 energy and energy comes back at 10 a
  -- second, so one lands about every 4.5 s.
  ABILITY_EVERY = { ROGUE = 4.5 },
  REF_SPEED = 2.0,         -- the weapon speed DpsFactor scores at 1: slower counts more, faster less
  -- The attack power one point of weapon DPS is worth: Camelot's ATTACK_POWER_MAGIC_NUMBER, its
  -- character sheet's damage from attack power (PaperDollFrameStats.lua).
  AP_PER_DPS = 14,
  -- The white damage left while a weapon swings in each hand: Classic's white hits miss 24% of the
  -- time instead of 5% when dual-wielding, (1 - 0.24) / (1 - 0.05). Abilities (Sinister Strike)
  -- miss as before. A Classic rule, not yet measured in WoW: Forever.
  DUAL_WIELD_WHITE = 0.8,
}
GC.ForeverUpgrades.C = C

-- WoW: Forever's GetItemStats keys and the GoldCap stats (the tokens /gc weights takes) each one
-- counts for, in order: the one data table every weight reads an item through. The keys are the
-- client's own GlobalStrings names (WoW: Forever 1.60.1.71037's GlobalStrings table, wago.tools),
-- and the words on screen are those globals (_G[key]), in the player's language.
--   Seen in a real GetItemStats answer on WoW: Forever (the owner's save, HERO probe 13.11): the five
--   primaries, armour, weapon DPS, ITEM_MOD_SPELL_POWER_SHORT ("of Magic"),
--   ITEM_MOD_SPELL_DAMAGE_DONE_SHORT and ITEM_MOD_SPELL_HEALING_DONE_SHORT ("of Healing": 9 healing
--   and 3 damage), ITEM_MOD_DEFENSE_SKILL_RATING_SHORT, and an Equip line's crit and parry (22.12). Every
--   other key below is a name the client's strings have, never yet seen in an answer.
-- Spell power raises damage and healing alike, so it counts for both: an item's score adds each
-- weighted stat it counts for, and its parts list the key once (Score).
GC.ForeverUpgrades.STAT_KEYS = {
  { "ITEM_MOD_STRENGTH_SHORT", "STR" }, { "ITEM_MOD_AGILITY_SHORT", "AGI" },
  { "ITEM_MOD_STAMINA_SHORT", "STA" }, { "ITEM_MOD_INTELLECT_SHORT", "INT" },
  { "ITEM_MOD_SPIRIT_SHORT", "SPI" }, { "RESISTANCE0_NAME", "ARMOR" },
  { "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", "DPS" }, { "ITEM_MOD_ATTACK_POWER_SHORT", "AP" },
  { "ITEM_MOD_SPELL_POWER_SHORT", "SP", "HEAL" }, { "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", "SP" },
  { "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "HEAL" },
  { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "RAP" }, { "ITEM_MOD_FERAL_ATTACK_POWER_SHORT", "FERALAP" },
  { "ITEM_MOD_CRIT_RATING_SHORT", "CRIT" }, { "ITEM_MOD_CRIT_MELEE_RATING_SHORT", "CRIT" },
  { "ITEM_MOD_CRIT_RANGED_RATING_SHORT", "CRIT" },
  { "ITEM_MOD_HIT_RATING_SHORT", "HIT" }, { "ITEM_MOD_HIT_MELEE_RATING_SHORT", "HIT" },
  { "ITEM_MOD_HIT_RANGED_RATING_SHORT", "HIT" },
  { "ITEM_MOD_CRIT_SPELL_RATING_SHORT", "SPELLCRIT" }, { "ITEM_MOD_HIT_SPELL_RATING_SHORT", "SPELLHIT" },
  { "ITEM_MOD_MANA_REGENERATION_SHORT", "MP5" }, { "ITEM_MOD_POWER_REGEN0_SHORT", "MP5" },
  { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "DEF" }, { "ITEM_MOD_DODGE_RATING_SHORT", "DODGE" },
  { "ITEM_MOD_PARRY_RATING_SHORT", "PARRY" }, { "ITEM_MOD_BLOCK_RATING_SHORT", "BLOCK" },
  { "ITEM_MOD_BLOCK_VALUE_SHORT", "BLOCKVALUE" },
  { "ITEM_MOD_HOLY_DAMAGE_DONE_SHORT", "HOLY" }, { "ITEM_MOD_FIRE_DAMAGE_DONE_SHORT", "FIRE" },
  { "ITEM_MOD_NATURE_DAMAGE_DONE_SHORT", "NATURE" }, { "ITEM_MOD_FROST_DAMAGE_DONE_SHORT", "FROST" },
  { "ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT", "SHADOW" }, { "ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT", "ARCANE" },
}
-- The stats in the order the window and /gc weights list them.
GC.ForeverUpgrades.TOKEN_ORDER = { "STR", "AGI", "STA", "INT", "SPI", "ARMOR", "DPS", "AP", "SP", "HEAL", "RAP",
  "FERALAP", "CRIT", "HIT", "SPELLCRIT", "SPELLHIT", "MP5", "DEF", "DODGE", "PARRY", "BLOCK", "BLOCKVALUE", "HOLY",
  "FIRE", "NATURE", "FROST", "SHADOW", "ARCANE" }
-- Each stat's keys, from STAT_KEYS (spell power under both SP and HEAL), and the key whose words
-- name the stat on screen: its first, but for healing its own.
GC.ForeverUpgrades.TOKENS = {}
for _, row in ipairs(GC.ForeverUpgrades.STAT_KEYS) do
  for i = 2, #row do
    local keys = GC.ForeverUpgrades.TOKENS[row[i]] or {}
    keys[#keys + 1] = row[1]
    GC.ForeverUpgrades.TOKENS[row[i]] = keys
  end
end
-- GetItemStats answers a chance (crit, hit, dodge, parry, block) in combat rating, while the item's
-- tooltip, the character sheet and every weight here speak of percents: Fletcher's Gloves answer 14
-- crit and -15 parry, and their tooltip says "critical strike by 1.0%" and "Parry an attack by 1.0%"
-- (level 20, 22.12). The rating 1% takes, from WoW: Forever's own gametables/combatratings.txt
-- (1.60.1.71346), the same at every level. Defense is there too, one rating a point: nothing to do.
GC.ForeverUpgrades.RATING_PER_PERCENT = { CRIT = 14, SPELLCRIT = 14, HIT = 10, SPELLHIT = 10, DODGE = 12,
  PARRY = 15, BLOCK = 5 }

-- An item's stats as the client answers them, its chances in percent: what every read of
-- GetItemStats goes through before it is weighed or shown. A new table when it has any, the
-- client's own left as it was. To 1/1024 of a percent, so sums over a set of gear come out exact and
-- a stat that comes off one piece and on another leaves nothing behind.
function GC.ForeverUpgrades.InPercent(stats)
  local out = nil
  for token, per in pairs(GC.ForeverUpgrades.RATING_PER_PERCENT) do
    for _, key in ipairs(GC.ForeverUpgrades.TOKENS[token]) do
      local v = stats[key]
      if type(v) == "number" then
        if not out then
          out = {}
          for k, n in pairs(stats) do out[k] = n end
        end
        out[key] = math.floor(v / per * 1024 + 0.5) / 1024
      end
    end
  end
  return out or stats
end

-- What a point of each stat is worth beside the others when the player picks the stats (Picks): a
-- point of every primary the same, so "stamina and spirit" buys the most points of the two together.
-- Attack power is half a point of strength and weapon damage 14 attack power, as everywhere here;
-- armour, crit, hit, mana regen and the defensive chances (1% of each) are what Core/HeroModels.lua's
-- roles make of them at its typical character. Spell power is worth intellect, as in DEFAULT_WEIGHTS,
-- and healing half of it. The panel offers each at PICK_SHARES of its number, never the number itself:
-- "7" beside damage per second told a player nothing (owner, 22.12). /gc weights takes any number.
GC.ForeverUpgrades.PICK_WEIGHTS = { STR = 1, AGI = 1, STA = 1, INT = 1, SPI = 1, ARMOR = 0.035, DPS = 7, AP = 0.5,
  SP = 1, HEAL = 0.5, RAP = 0.5, FERALAP = 0.5, CRIT = 3.4, HIT = 3.8, SPELLCRIT = 0.9, SPELLHIT = 1.9, MP5 = 0.6,
  DEF = 0.3, DODGE = 2.3, PARRY = 2.3, BLOCK = 0.7, BLOCKVALUE = 0.15, HOLY = 1, FIRE = 1, NATURE = 1, FROST = 1,
  SHADOW = 1, ARCANE = 1 }
GC.ForeverUpgrades.PICK_SHARES = { 0.5, 1, 2, 3 }
local NAME_KEY = { HEAL = "ITEM_MOD_SPELL_HEALING_DONE_SHORT" }
function GC.ForeverUpgrades.TokenKey(token)
  local keys = GC.ForeverUpgrades.TOKENS[token]
  return NAME_KEY[token] or (keys and keys[1]) or nil
end

-- Starting weights per class: which stats a levelling character of the class wants, roughly. Shown
-- in the window and changed with /gc weights -- a scoring choice the player can see, never a stat.
-- In Classic one point of weapon DPS is worth 14 attack power (HERO plan, Finding 3, 2026-11-13), so
-- a class's DPS weight is 14 times its AP weight, for the weapon it fights with (HANDS below says
-- which hand that is): the melee classes' 7 (AP 0.5), the hunter's 5.6 (AP 0.4, the bow). A
-- shaman's strength is two attack power, so its AP is half its STR, 0.3, and its DPS 14 times that,
-- 4.2; a druid's 0.3 AP is the attack power on gear its forms fight with. A caster's weapon DPS is
-- its wand's: 2, as much as its top stat for a few points of DPS, the most its wand adds while it
-- levels. A player's own /gc weights stay as they were saved (migrateWeights below).
GC.ForeverUpgrades.DEFAULT_WEIGHTS = {
  WARRIOR = { STR = 1, AGI = 0.5, STA = 0.5, AP = 0.5, DPS = 7, ARMOR = 0.01 },
  PALADIN = { STR = 1, INT = 0.4, STA = 0.5, AGI = 0.3, AP = 0.5, DPS = 7, ARMOR = 0.01 },
  ROGUE = { AGI = 1, STR = 0.5, STA = 0.4, AP = 0.5, DPS = 7, ARMOR = 0.01 },
  HUNTER = { AGI = 1, INT = 0.3, STA = 0.4, AP = 0.4, DPS = 5.6, ARMOR = 0.01 },
  SHAMAN = { INT = 0.8, STR = 0.6, AGI = 0.4, STA = 0.5, SPI = 0.2, SP = 0.8, AP = 0.3, DPS = 4.2, ARMOR = 0.01 },
  DRUID = { INT = 0.8, STR = 0.6, AGI = 0.6, STA = 0.5, SPI = 0.3, SP = 0.8, AP = 0.3, ARMOR = 0.01 },
  MAGE = { INT = 1, SPI = 0.4, STA = 0.5, SP = 1, DPS = 2, ARMOR = 0.005 },
  PRIEST = { INT = 1, SPI = 0.6, STA = 0.5, SP = 1, DPS = 2, ARMOR = 0.005 },
  WARLOCK = { INT = 1, SPI = 0.4, STA = 0.6, SP = 1, DPS = 2, ARMOR = 0.005 },
}

-- Slot groups in display order; labelKey is the client's own slot name global (INVTYPE_*).
GC.ForeverUpgrades.GROUPS = {
  { key = "HEAD", slots = { 1 }, labelKey = "INVTYPE_HEAD" },
  { key = "NECK", slots = { 2 }, labelKey = "INVTYPE_NECK" },
  { key = "SHOULDER", slots = { 3 }, labelKey = "INVTYPE_SHOULDER" },
  { key = "BACK", slots = { 15 }, labelKey = "INVTYPE_CLOAK" },
  { key = "CHEST", slots = { 5 }, labelKey = "INVTYPE_CHEST" },
  { key = "WRIST", slots = { 9 }, labelKey = "INVTYPE_WRIST" },
  { key = "HANDS", slots = { 10 }, labelKey = "INVTYPE_HAND" },
  { key = "WAIST", slots = { 6 }, labelKey = "INVTYPE_WAIST" },
  { key = "LEGS", slots = { 7 }, labelKey = "INVTYPE_LEGS" },
  { key = "FEET", slots = { 8 }, labelKey = "INVTYPE_FEET" },
  -- Each finger its own group, weighed against the ring worn on it: the HERO tab shows each ring
  -- slot's own choices, and the set fills both (never with one item, BestSet).
  { key = "FINGER1", slots = { 11 }, labelKey = "INVTYPE_FINGER" },
  { key = "FINGER2", slots = { 12 }, labelKey = "INVTYPE_FINGER" },
  { key = "MAINHAND", slots = { 16 }, labelKey = "INVTYPE_WEAPONMAINHAND" },
  { key = "OFFHAND", slots = { 17 }, labelKey = "INVTYPE_WEAPONOFFHAND" },
  { key = "RANGED", slots = { 18 }, labelKey = "INVTYPE_RANGED" },
}

-- equipLoc -> group. Trinkets, relics, shirts, tabards, bags and ammo are not compared: their
-- worth is mostly effects GetItemStats does not list. A piece that goes in either of two slots is a
-- candidate for both (SECOND_OF): a one-hand weapon for the off hand too, the HERO plan's Finding 2
-- (a rogue was never offered one for the off hand), and a ring for the second finger.
local GROUP_OF = {
  INVTYPE_HEAD = "HEAD", INVTYPE_NECK = "NECK", INVTYPE_SHOULDER = "SHOULDER", INVTYPE_CLOAK = "BACK",
  INVTYPE_CHEST = "CHEST", INVTYPE_ROBE = "CHEST", INVTYPE_WRIST = "WRIST", INVTYPE_HAND = "HANDS",
  INVTYPE_WAIST = "WAIST", INVTYPE_LEGS = "LEGS", INVTYPE_FEET = "FEET", INVTYPE_FINGER = "FINGER1",
  INVTYPE_WEAPON = "MAINHAND", INVTYPE_WEAPONMAINHAND = "MAINHAND", INVTYPE_2HWEAPON = "MAINHAND",
  INVTYPE_WEAPONOFFHAND = "OFFHAND", INVTYPE_SHIELD = "OFFHAND", INVTYPE_HOLDABLE = "OFFHAND",
  INVTYPE_RANGED = "RANGED", INVTYPE_RANGEDRIGHT = "RANGED", INVTYPE_THROWN = "RANGED",
}
local SECOND_OF = { INVTYPE_WEAPON = "OFFHAND", INVTYPE_FINGER = "FINGER2" }
-- The groups that fill two slots of one kind, each other's pair: the set never puts one item in
-- both, and a piece only one stronger, cheaper piece beats stays among their set choices, since
-- that one may be in the other slot.
local PAIR_OF = { MAINHAND = "OFFHAND", OFFHAND = "MAINHAND", FINGER1 = "FINGER2", FINGER2 = "FINGER1" }
-- A weapon in the off hand, not a shield or a held item: it needs dual-wield (I1 below).
local OFFHAND_WEAPON = { INVTYPE_WEAPON = true, INVTYPE_WEAPONOFFHAND = true }

local function set(list)
  local out = {}
  for _, v in ipairs(list) do out[v] = true end
  return out
end

-- Classic's rules: the fallback when the tooltip cannot tell, and for a piece a few levels ahead
-- the judge at the level it will be worn at (TooltipUsable passes over its red level line).
-- Armour subclass -> the level the class may wear it from (0 misc, 1 cloth, 2 leather, 3 mail, 4
-- plate, 6 shield). Weapon subclass -> the class can learn it (0/1 axe, 2 bow, 3 gun, 4/5 mace, 6
-- polearm, 7/8 sword, 10 staff, 13 fist, 15 dagger, 16 thrown, 18 crossbow, 19 wand). A class not
-- listed has no fallback. WoW: Forever lets a rogue use one-hand axes, as Classic does not (Pawn
-- 2.14.4's ScaleTemplates.lua records it); two-hand axes stay out, as every two-hander does.
local ARMOR = {
  WARRIOR = { [0] = 1, [1] = 1, [2] = 1, [3] = 1, [4] = 40, [6] = 1 },
  PALADIN = { [0] = 1, [1] = 1, [2] = 1, [3] = 1, [4] = 40, [6] = 1 },
  HUNTER = { [0] = 1, [1] = 1, [2] = 1, [3] = 40 },
  SHAMAN = { [0] = 1, [1] = 1, [2] = 1, [3] = 40, [6] = 1 },
  ROGUE = { [0] = 1, [1] = 1, [2] = 1 },
  DRUID = { [0] = 1, [1] = 1, [2] = 1 },
  MAGE = { [0] = 1, [1] = 1 },
  PRIEST = { [0] = 1, [1] = 1 },
  WARLOCK = { [0] = 1, [1] = 1 },
}
local WEAPON = {
  WARRIOR = set({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }),
  PALADIN = set({ 0, 1, 4, 5, 6, 7, 8 }),
  HUNTER = set({ 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }),
  ROGUE = set({ 0, 2, 3, 4, 7, 13, 15, 16, 18 }),
  DRUID = set({ 4, 5, 10, 13, 15 }),
  SHAMAN = set({ 0, 1, 4, 5, 10, 13, 15 }),
  MAGE = set({ 7, 10, 15, 19 }),
  PRIEST = set({ 4, 10, 15, 19 }),
  WARLOCK = set({ 7, 10, 15, 19 }),
}

-- Final review I1: dual-wield is not a red tooltip line (a mage's off-hand dagger tooltip shows
-- white), so it must be checked separately from ClassAllows. The client's own CanDualWield() is
-- authoritative when it exists; the Classic fallback below is only for a client or spec driver
-- that lacks it. Rogues always can; warriors and hunters from level 20; nobody else, a shaman
-- neither, on WoW: Forever as in Classic (Pawn 2.14.4 records the same).
local DUAL_WIELD_FROM = { WARRIOR = 20, HUNTER = 20 }
local function classCanDualWield(classFile, level)
  if classFile == "ROGUE" then return true end
  local from = DUAL_WIELD_FROM[classFile]
  return from ~= nil and (level or 0) >= from
end

function GC.ForeverUpgrades.ClassAllows(classFile, classID, subclassID, level)
  if classID == 4 then
    local t = ARMOR[classFile]
    if not t then return nil end
    local from = t[subclassID]
    return from ~= nil and (level or 0) >= from
  elseif classID == 2 then
    local t = WEAPON[classFile]
    if not t then return nil end
    return t[subclassID] == true
  end
  return false
end

-- Whether a character wants a kind of piece it can wear (ClassAllows says whether it can). A rogue, a
-- warrior or a hunter fights in leather or mail, and cloth (armour subclass 1) is never one of its
-- choices: the owner's rogue was offered cloth robes "of the Tiger", one as GoldCap's pick, over his
-- leather tunic (14.11). A cloak is cloth for every class and stays. A paladin, a shaman or a druid
-- goes by `role`, what its gear is weighed for (Core/HeroSpec.lua): fighting, it wants none either (a
-- player's enhancement shaman was offered mostly cloth, 23.12); casting, healing or with no role said it
-- keeps cloth, and the casters wear it.
local NO_CLOTH = { ROGUE = true, WARRIOR = true, HUNTER = true }
local FIGHTS = { melee = true, ranged = true, tank = true }
function GC.ForeverUpgrades.Wants(classFile, equipLoc, classID, subclassID, role)
  if classID == 4 and subclassID == 1 and equipLoc ~= "INVTYPE_CLOAK" and (NO_CLOTH[classFile] or FIGHTS[role]) then
    return false
  end
  return true
end

-- What a point of weapon DPS is worth in each hand, per class (HERO plan, Finding 3), the hand the
-- class fights with at 1: the off hand swings for half in Classic. A rogue's or warrior's bow, gun,
-- crossbow or thrown weapon only pulls, so its damage counts for nothing and the piece for its
-- stats alone, as GearQuest Forever weighs it (its score.py, 14.11; a seventh until then).
-- Paladins and shamans swing the main hand and shoot nothing (their off hand is a shield or a held
-- piece); a hunter fights with the bow, gun or crossbow, its melee weapon a tenth of that; a mage's,
-- priest's or warlock's weapon DPS is the wand's, a staff's or a dagger's counting for its stats
-- alone; a druid's forms fight without the weapon. A class or a group not listed counts as 1.
GC.ForeverUpgrades.HANDS = {
  ROGUE = { MAINHAND = 1, OFFHAND = 0.5, RANGED = 0 },
  WARRIOR = { MAINHAND = 1, OFFHAND = 0.5, RANGED = 0 },
  PALADIN = { MAINHAND = 1, OFFHAND = 0.5, RANGED = 0 },
  SHAMAN = { MAINHAND = 1, OFFHAND = 0.5, RANGED = 0 },
  HUNTER = { MAINHAND = 0.1, OFFHAND = 0.05, RANGED = 1 },
  MAGE = { MAINHAND = 0, OFFHAND = 0, RANGED = 1 },
  PRIEST = { MAINHAND = 0, OFFHAND = 0, RANGED = 1 },
  WARLOCK = { MAINHAND = 0, OFFHAND = 0, RANGED = 1 },
  DRUID = { MAINHAND = 0, OFFHAND = 0, RANGED = 0 },
}

-- The factor Score puts on a piece's DPS in that group. A class with an ABILITY_EVERY swings its
-- main hand once more with every such ability (Sinister Strike adds a weapon swing), and that swing
-- hits for speed x DPS: per second the main hand then does DPS x (1 + speed / E), so at the same
-- DPS a slower weapon gives more. Scaled to REF_SPEED, so a 2.0 weapon counts as before. A speed
-- the client has not told counts as REF_SPEED.
function GC.ForeverUpgrades.DpsFactor(classFile, group, speed)
  local hands = GC.ForeverUpgrades.HANDS[classFile]
  local f = hands and hands[group] or 1
  local every = C.ABILITY_EVERY[classFile]
  if group == "MAINHAND" and every and type(speed) == "number" and speed > 0 then
    f = f * (1 + speed / every) / (1 + C.REF_SPEED / every)
  end
  return f
end

-- How a rogue uses its main hand: "backstab" wants a dagger there (Backstab needs one), "sinister"
-- takes any weapon it can use. The player's own choice wins (prefs.heroStyle); otherwise the
-- weapon it wears says, a dagger (subclass 15) meaning Backstab. nil for every other class.
function GC.ForeverUpgrades.StyleFor(prefs, classFile, wornMainSubclass)
  if classFile ~= "ROGUE" then return nil end
  local own = type(prefs) == "table" and prefs.heroStyle or nil
  if own == "backstab" or own == "sinister" then return own end
  return wornMainSubclass == 15 and "backstab" or "sinister"
end

-- dpsFactor: DpsFactor's answer for the hand the piece goes in, 1 when not given. Only the DPS
-- token's share is scaled; parts stay the piece's own numbers, for Diff and the words on screen,
-- but a DPS that counts for nothing in that hand (a priest's staff) is not among them.
function GC.ForeverUpgrades.Score(stats, weights, dpsFactor)
  local score, parts = 0, {}
  if type(stats) ~= "table" then return score, parts end
  local dps = tonumber(dpsFactor) or 1
  for token, w in pairs(weights or {}) do
    local keys = GC.ForeverUpgrades.TOKENS[token]
    local f = token == "DPS" and dps or 1
    if keys and type(w) == "number" and w ~= 0 and f ~= 0 then
      for _, key in ipairs(keys) do
        local v = stats[key]
        if type(v) == "number" then
          score = score + w * v * f
          parts[key] = v
        end
      end
    end
  end
  return score, parts
end

-- Whether a piece's stats carry weapon DPS: the only share a weapon's speed scales (DpsFactor).
local function hasDps(stats)
  for _, key in ipairs(GC.ForeverUpgrades.TOKENS.DPS) do
    local v = stats[key]
    if type(v) == "number" and v ~= 0 then return true end
  end
  return false
end

function GC.ForeverUpgrades.Diff(parts, base)
  local out = {}
  for key, v in pairs(parts or {}) do out[key] = v - ((base or {})[key] or 0) end
  for key, v in pairs(base or {}) do
    if out[key] == nil then out[key] = -v end
  end
  for key, v in pairs(out) do
    if v == 0 then out[key] = nil end
  end
  return out
end

local function signed(v, percent)
  local unit = percent and "%" or ""
  if v == math.floor(v) then return ("%+d"):format(v) .. unit end
  return ("%+.1f"):format(v) .. unit
end

-- A diff in words, part by part in TOKEN_ORDER: { text = "+3 Strength", loss = the stat goes down,
-- token, key (the stat's client key), value (the change), name (the client's word for it), percent
-- (the value is one: InPercent) }, for a
-- caller that colours a loss, leaves some tokens out or lays the parts out itself (the HERO tab and
-- its card, the tooltip).
-- A key two stats count (spell power) is said once, under the first.
function GC.ForeverUpgrades.DiffParts(diffs)
  local parts, said = {}, {}
  for _, token in ipairs(GC.ForeverUpgrades.TOKEN_ORDER) do
    for _, key in ipairs(GC.ForeverUpgrades.TOKENS[token]) do
      local v = (diffs or {})[key]
      if v and not said[key] then
        said[key] = true
        local percent = GC.ForeverUpgrades.RATING_PER_PERCENT[token] ~= nil
        parts[#parts + 1] = { text = ("%s %s"):format(signed(v, percent), _G[key] or token), loss = v < 0,
          token = token, key = key, value = v, name = _G[key] or token, percent = percent or nil }
      end
    end
  end
  return parts
end

local function isRed(c)
  return type(c) == "table" and (c.r or 0) > 0.9 and (c.g or 1) < 0.25 and (c.b or 1) < 0.25
end

-- A client string as a Lua pattern that matches it literally.
local function literal(text)
  return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- The tooltip's own text for a line, turned into a pattern: every "%d" (or "%1$d") a number, the
-- rest literal. nil without the client's string, or with one that holds no number.
local function formatPattern(fmt)
  if type(fmt) ~= "string" or fmt == "" then return nil end
  local out, pos, numbers = {}, 1, 0
  while true do
    local from, to = fmt:find("%%%d*%$?d", pos)
    if not from then break end
    out[#out + 1] = literal(fmt:sub(pos, from - 1))
    out[#out + 1] = "%d+"
    numbers, pos = numbers + 1, to + 1
  end
  if numbers == 0 then return nil end
  out[#out + 1] = literal(fmt:sub(pos))
  return "^" .. table.concat(out) .. "$"
end

-- The client's tooltip for a link or an item string, as data, or nil.
local function tooltipLines(itemString, api)
  if api == nil then api = _G.C_TooltipInfo end
  if type(api) ~= "table" or type(api.GetHyperlink) ~= "function" then return nil end
  local ok, data = pcall(api.GetHyperlink, itemString)
  if not ok or type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
  return data.lines
end

-- A weapon's speed, from its tooltip's damage line: the right text is the client's SPEED and the
-- seconds (HERO probe P4, 13.11: "Speed 1.50" on worn Hook Daggers, "Speed 1.80" on Jagged
-- Knives). A comma reads as the decimal point, as some languages write it. nil for a piece with no
-- such line, a tooltip not answered, or a client without the string. Works on a full link too (the
-- probe read the worn weapons' tooltips by their links). The second value says the tooltip itself
-- had loaded (a name on its first line, not the client's "retrieving" text): a nil speed from a
-- loaded tooltip will not change on a second read, and the driver keeps it as the reference speed
-- rather than reading the same tooltip again on every build.
function GC.ForeverUpgrades.TooltipSpeed(itemString, api)
  local word = _G.SPEED
  if type(word) ~= "string" or word == "" then return nil end
  local lines = tooltipLines(itemString, api)
  if not lines then return nil end
  local pattern = "^" .. literal(word) .. "%s*([%d%.,]+)$"
  for _, line in ipairs(lines) do
    local text = type(line) == "table" and line.rightText or nil
    local n = type(text) == "string" and text:match(pattern) or nil
    if n then
      local v = tonumber((n:gsub(",", ".")))
      if v and v > 0 then return v, true end
    end
  end
  local first = type(lines[1]) == "table" and lines[1].leftText or nil
  local loading = _G.RETRIEVING_ITEM_INFO
  return nil, type(first) == "string" and first ~= "" and first ~= loading
end

-- The client's tooltip for the piece, as data: false on any red line, true when it drew coloured
-- lines and none was red, nil when it cannot tell (no client call, nothing loaded, still loading,
-- no colours). One red line is not a "no": the level the piece requires, which the client draws red until the
-- character reaches it (HERO probe P5, 13.11: Feet of the Lynx at level 17, "Requires Level 19" in
-- 1.00/0.13/0.13, line type 43). Every level-ahead piece used to fail here, so the "at level N"
-- picks never showed. Type 43 is every usage requirement, class and skill included, so the line is
-- known by its text, the client's ITEM_MIN_LEVEL, never by its type.
function GC.ForeverUpgrades.TooltipUsable(itemString, api)
  local lines = tooltipLines(itemString, api)
  if not lines then return nil end
  -- A tooltip still loading says so in red (the client's RETRIEVING_ITEM_INFO, which Blizzard's
  -- own frames draw in RED_FONT_COLOR): that is "cannot tell", never a "no" to keep for the session.
  local loading = _G.RETRIEVING_ITEM_INFO
  if type(loading) == "string" and loading ~= "" then
    for _, line in ipairs(lines) do
      if type(line) == "table" and (line.leftText == loading or line.rightText == loading) then return nil end
    end
  end
  local levelLine = formatPattern(_G.ITEM_MIN_LEVEL)
  local sawColour = false
  for _, line in ipairs(lines) do
    if type(line) == "table" then
      if line.leftColor or line.rightColor then sawColour = true end
      local leftRed = isRed(line.leftColor)
      if leftRed and levelLine and type(line.leftText) == "string" and line.leftText:match(levelLine) then
        leftRed = false
      end
      if leftRed or isRed(line.rightColor) then return false end
    end
  end
  return sawColour or nil
end

local SLOT_OF, GROUP_AT = {}, {}
for _, g in ipairs(GC.ForeverUpgrades.GROUPS) do
  SLOT_OF[g.key] = g.slots[1]
  for _, slot in ipairs(g.slots) do GROUP_AT[slot] = g.key end
end
-- The slot maps and the DPS test, for the engine that builds the upgrades (Core/HeroEngine.lua) and
-- its index (Core/HeroIndex.lua).
GC.ForeverUpgrades.GROUP_OF, GC.ForeverUpgrades.SECOND_OF, GC.ForeverUpgrades.PAIR_OF = GROUP_OF, SECOND_OF, PAIR_OF
GC.ForeverUpgrades.SLOT_OF, GC.ForeverUpgrades.GROUP_AT = SLOT_OF, GROUP_AT
GC.ForeverUpgrades.HasDps = hasDps

local function itemIdOf(link)
  return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

local function merged(a, b)
  local out = {}
  for k, v in pairs(a or {}) do out[k] = v end
  for k, v in pairs(b or {}) do out[k] = (out[k] or 0) + v end
  return out
end

-- The character's damage per second, as the game counts it (owner, 14.11: "count DPS" instead of
-- making the player add up -4 Agility and +14 Attack Power). For the classes that fight with their
-- weapons; a caster's or a druid's damage is not its weapon's, and it keeps its weights.
local NO_MODEL = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true }
-- The tokens the model counts: on screen a piece's DPS figure stands for them. PER_ORDER: those it
-- prices a point of (per), in one order, so each build sums them the same way.
GC.ForeverUpgrades.MODELLED = { STR = true, AGI = true, AP = true, DPS = true }
local PER_ORDER = { "STR", "AGI", "AP" }

-- The white part of DpsFactor in `group`: the hand's own swings, without those an ABILITY_EVERY
-- adds, at REF_SPEED's scale (the two parts of a 2.0 weapon still make 1). All of it for a class
-- without one.
local function whiteFactor(classFile, group)
  local hands = GC.ForeverUpgrades.HANDS[classFile]
  local f = hands and hands[group] or 1
  local every = group == "MAINHAND" and C.ABILITY_EVERY[classFile] or nil
  if every then return f / (1 + C.REF_SPEED / every) end
  return f
end

-- What the character does per second before crits, for attack power ap and ranged attack power
-- rap, with weapons of mh DPS in the main hand (0 bare: it still hits) at mhSpeed, and of oh and r
-- DPS in the off hand and the ranged slot (nil: none there, that hand does nothing). Each hand hits
-- for its weapon's DPS and one more for every AP_PER_DPS attack power, in its DpsFactor; while a
-- weapon swings in the off hand, both hands' white hits keep DUAL_WIELD_WHITE of their damage.
-- Its other return values: the factor each hand hit for, main hand, off hand and ranged slot.
local function baseOf(classFile, ap, rap, mh, mhSpeed, oh, r)
  local DpsFactor, M = GC.ForeverUpgrades.DpsFactor, C.AP_PER_DPS
  local hands = GC.ForeverUpgrades.HANDS[classFile]
  local hMH = DpsFactor(classFile, "MAINHAND", mhSpeed)
  local hOH = 0
  if oh then
    hMH = hMH - (1 - C.DUAL_WIELD_WHITE) * whiteFactor(classFile, "MAINHAND")
    hOH = DpsFactor(classFile, "OFFHAND") * C.DUAL_WIELD_WHITE
  end
  local hR = r and (hands and hands.RANGED or 0) or 0
  return hMH * (mh + ap / M) + hOH * ((oh or 0) + ap / M) + hR * ((r or 0) + rap / M), hMH, hOH, hR
end

-- classFile's DPS model from char (the driver's char(): attack power, ranged attack power, crit as a
-- fraction, and what one more point of a stat adds to each, read from the client) and the weapons
-- worn ({ MAINHAND = { dps, speed }, OFFHAND = { dps }, RANGED = { dps } }, the off hand only for a
-- weapon there), or nil for a class above or a char missing a number:
--   base: what the character does per second now, before crits (baseOf); a crit doubles a hit, so
--         its DPS is base (1 + crit)
--   per.AP = (hMH + hOH + hR') / 14 (1 + crit): Classic's attack power on gear is melee and ranged
--   per.STR, per.AGI: the attack power the game says a point gives, in the hands it reaches, and
--   for agility the crit a point gives times base
--   char, worn: the numbers it was made from, for what a piece changes (swapDps)
-- per is what one more point adds, at baseOf's hand factors, for the weights the window shows
-- (WeightsFor); a piece's own figure is counted whole (swapDps). hR' is hR, or for a class that
-- fights with the ranged hand (a hunter, HANDS' RANGED 1) that hand's whole factor even with
-- nothing in it: its agility is its ranged attack power, between bows too.
-- K is the class's default DPS weight, the points one DPS is worth on the scale every other weight
-- sits on (WeightsFor).
function GC.ForeverUpgrades.DpsModel(classFile, char, worn)
  if type(char) ~= "table" or NO_MODEL[classFile] then return nil end
  local defaults, hands = GC.ForeverUpgrades.DEFAULT_WEIGHTS[classFile], GC.ForeverUpgrades.HANDS[classFile]
  local K = defaults and tonumber(defaults.DPS)
  if not (hands and K and K > 0) then return nil end
  local function num(t, k) return type(t) == "table" and type(t[k]) == "number" and t[k] or nil end
  local ap, rap, c = num(char, "ap"), num(char, "rap"), num(char, "crit")
  local apSTR, apAGI = num(char.apPer, "STR"), num(char.apPer, "AGI")
  local rapAGI, critAGI = num(char.rapPer, "AGI"), num(char.critPer, "AGI")
  if not (ap and rap and c and apSTR and apAGI and rapAGI and critAGI) then return nil end
  worn = type(worn) == "table" and worn or {}
  local function dpsAt(group) return worn[group] and (num(worn[group], "dps") or 0) or nil end
  local mh, mhSpeed, oh, r = dpsAt("MAINHAND") or 0, num(worn.MAINHAND, "speed"), dpsAt("OFFHAND"), dpsAt("RANGED")
  local base, hMH, hOH, hR = baseOf(classFile, ap, rap, mh, mhSpeed, oh, r)
  local M = C.AP_PER_DPS
  local melee = hMH + hOH
  local hRper = (hands.RANGED or 0) >= 1 and hands.RANGED or hR
  return {
    K = K, crit = c, base = base, class = classFile,
    per = {
      AP = (melee + hRper) / M * (1 + c),
      STR = apSTR * melee / M * (1 + c),
      AGI = (apAGI * melee + rapAGI * hRper) / M * (1 + c) + critAGI * base,
    },
    char = { ap = ap, rap = rap, apSTR = apSTR, apAGI = apAGI, rapAGI = rapAGI, critAGI = critAGI },
    worn = { mh = mh, mhSpeed = mhSpeed, oh = oh, r = r },
  }
end

-- A token's numbers in a piece's stats, summed (0 for none).
local function statOf(stats, token)
  local v = 0
  for _, key in ipairs(GC.ForeverUpgrades.TOKENS[token]) do
    local n = stats[key]
    if type(n) == "number" then v = v + n end
  end
  return v
end

-- What wearing a piece with `stats` (an `equipLoc`) in `group` (at `speed`) instead of what it
-- replaces changes the model's DPS by, `off` the strength, agility and attack power that comes off
-- ({ STR, AGI, AP }: the piece worn there's; both hands', for a two-hander over a pair; none for an
-- empty slot): the character's DPS after, less its DPS now, each base (1 + crit). After, its attack
-- power, ranged attack power and crit move by what the stats given and taken off add to each
-- (char's apPer, rapPer, critPer), and the piece swings in its hand: a two-hander empties the off
-- hand, a shield or a held piece leaves it without a swing, any piece not for a hand leaves the
-- weapons as they are. Counted whole, never a point at a time: a two-hander's strength reaches one
-- hand, not the two its per counted (review, 14.11). A main hand whose speed is not known (speed
-- nil) swings at the worn one's: its speed counts once it is read. stats nil: nothing in its place,
-- the slot left empty (both hands, with equipLoc INVTYPE_2HWEAPON), a bare main hand still hitting.
local NOTHING = {}
local function swapDps(model, stats, group, speed, equipLoc, off)
  local put = stats or NOTHING
  local dSTR, dAGI, dAP = statOf(put, "STR") - off.STR, statOf(put, "AGI") - off.AGI,
    statOf(put, "AP") - off.AP
  local w, ch = model.worn, model.char
  local mh, mhSpeed, oh, r = w.mh, w.mhSpeed, w.oh, w.r
  if group == "MAINHAND" then
    if stats then
      mh, mhSpeed = statOf(stats, "DPS"), speed or w.mhSpeed
    else
      mh, mhSpeed = 0, nil
    end
    if equipLoc == "INVTYPE_2HWEAPON" then oh = nil end
  elseif group == "OFFHAND" then
    oh = stats and OFFHAND_WEAPON[equipLoc] and statOf(stats, "DPS") or nil
  elseif group == "RANGED" then
    r = stats and statOf(stats, "DPS") or nil
  end
  local ap = ch.ap + dAP + dSTR * ch.apSTR + dAGI * ch.apAGI
  local rap = ch.rap + dAP + dAGI * ch.rapAGI
  local c = model.crit + dAGI * ch.critAGI
  return baseOf(model.class, ap, rap, mh, mhSpeed, oh, r) * (1 + c) - model.base * (1 + model.crit)
end

-- The stats the model counts on a piece in `group` ({ key = n }, none zero): its strength, agility
-- and attack power, and its weapon DPS where that hand weighs something (DpsFactor).
local COUNTED = { "STR", "AGI", "AP", "DPS" }
local function modelledOf(classFile, stats, group)
  local out = {}
  for _, token in ipairs(COUNTED) do
    if token ~= "DPS" or GC.ForeverUpgrades.DpsFactor(classFile, group) ~= 0 then
      for _, key in ipairs(GC.ForeverUpgrades.TOKENS[token]) do
        local n = stats[key]
        if type(n) == "number" and n ~= 0 then out[key] = n end
      end
    end
  end
  return out
end

-- A change in DPS as the HERO tab and the tooltip write it: signed, to one decimal, and "0.0" for
-- less than 0.05 either way; and its sign (1, -1 or 0).
function GC.ForeverUpgrades.DpsFigure(v)
  if type(v) ~= "number" or math.abs(v) < 0.05 then return "0.0", 0 end
  return ("%+.1f"):format(v), v > 0 and 1 or -1
end

-- Whether `m` is a DPS model (DpsModel's), by which HERO writes a piece's figure as the DPS it adds;
-- nil and a role's model (a caster, a healer, a tank, a cat) are not.
function GC.ForeverUpgrades.IsDpsModel(m)
  return type(m) == "table" and m.kind ~= "role" and type(m.base) == "number" and type(m.crit) == "number"
end

-- The model from a driver: its char() and the weapons it wears, the main hand's speed (for a class
-- whose main hand counts it) as the driver keeps it; `read`: one tooltip read when it keeps none,
-- never inside a tooltip. nil without char(), for a class with no model, or when char() says nil.
function GC.ForeverUpgrades.ModelFor(driver, classFile, read)
  if type(driver) ~= "table" or type(driver.char) ~= "function" or NO_MODEL[classFile] then return nil end
  local ok, char = pcall(driver.char)
  if not (ok and type(char) == "table") then return nil end
  local worn = {}
  for _, group in ipairs({ "MAINHAND", "OFFHAND", "RANGED" }) do
    local link = driver.equipped(SLOT_OF[group])
    local id = itemIdOf(link)
    if id and (group ~= "OFFHAND" or OFFHAND_WEAPON[(driver.instant(id))]) then
      local stats = driver.stats(link)
      local speed
      if group == "MAINHAND" and C.ABILITY_EVERY[classFile] and type(driver.speed) == "function" then
        local v = driver.speed(id, read == true)
        speed = type(v) == "number" and v > 0 and v or nil
      end
      worn[group] = { dps = type(stats) == "table" and tonumber(stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT) or 0,
        speed = speed }
    end
  end
  return GC.ForeverUpgrades.DpsModel(classFile, char, worn)
end

-- The weights WeightsFor set from a DPS model, as keys: never a table of the player's own, nor the
-- copy a typed weight goes into (ApplyWeights), which ranks by its numbers.
local DERIVED = setmetatable({}, { __mode = "k" })
-- Whether `weights` are such a table: two tables with the same numbers can weigh apart (newBench),
-- so the engine's signature of what it weighed by says which it was.
function GC.ForeverUpgrades.Derived(weights) return DERIVED[weights] ~= nil end
-- The tables that are the stats the player picked (Picks), as keys, marked as they are read: HERO
-- then says a gain in those stats, and keeps the weapon the class fights with (newBench).
local PICKED = setmetatable({}, { __mode = "k" })
function GC.ForeverUpgrades.Picked(weights) return weights ~= nil and PICKED[weights] ~= nil end
-- The stats that do something for a spell alone.
local SPELLS = { SP = true, HEAL = true, SPELLCRIT = true, SPELLHIT = true, MP5 = true, HOLY = true, FIRE = true,
  NATURE = true, FROST = true, SHADOW = true, ARCANE = true }

-- Forever Leveling BiS, an addon of its own (README of its API, version 4): its weights for the
-- spec the player picked there (/bis) and the character's level, read only through its public
-- table, ForeverLevelingBiS_API, while the game runs. Nothing of it is copied or kept here.
GC.ForeverUpgrades.FLB_NAME = "Forever Leveling BiS"

-- The API and the spec it scores for, when HERO can weigh by it: the table there, version 2 or
-- later, and GetSpec naming a spec. nil otherwise. Asked on every call: before PLAYER_LOGIN
-- GetSpec answers nil.
function GC.ForeverUpgrades.Flb()
  local api = _G.ForeverLevelingBiS_API
  if type(api) ~= "table" or (tonumber(api.version) or 1) < 2 then return nil end
  if type(api.GetSpec) ~= "function" or type(api.ScoreItem) ~= "function" then return nil end
  local ok, spec = pcall(api.GetSpec)
  if not (ok and type(spec) == "string" and spec ~= "") then return nil end
  return api, spec
end

-- Where HERO's weights come from: "flbis" while Forever Leveling BiS can weigh (Flb) and the player
-- has not chosen GoldCap's (prefs.heroWeights = "goldcap"), else "goldcap"; and Flb's spec, or nil.
-- The stats the player picked for the character in ctx (WeightsCtx) win over both: they are GoldCap's
-- to weigh.
function GC.ForeverUpgrades.WeightSource(prefs, ctx)
  local _, spec = GC.ForeverUpgrades.Flb()
  if GC.ForeverUpgrades.PicksInForce(prefs, ctx) then return "goldcap", spec end
  local own = type(prefs) == "table" and prefs.heroWeights or nil
  return spec and own ~= "goldcap" and "flbis" or "goldcap", spec
end

-- The player's choice: "goldcap" is saved, Forever Leveling BiS is no choice at all (its default).
function GC.ForeverUpgrades.SetWeightSource(prefs, source)
  if type(prefs) == "table" then prefs.heroWeights = source == "goldcap" and "goldcap" or nil end
end

-- A spec key of Forever Leveling BiS's ("fury", "beastmastery") as words.
local SPEC_WORDS = { beastmastery = "Beast Mastery", survivalmelee = "Survival (melee)" }
function GC.ForeverUpgrades.SpecName(spec)
  if type(spec) ~= "string" then return nil end
  return SPEC_WORDS[spec] or (spec:gsub("^%l", string.upper))
end

-- The character's side of every comparison, for Build and TooltipVerdict alike, so an item's
-- tooltip never says what the HERO tab does not: what it wears per slot, scored in that slot's
-- hand; the piece a candidate replaces (the ring on that finger; both hands, for a two-hander while
-- a one-hander is worn); which kinds of piece a group takes; and how much more a piece must score.
-- wornSpeed(itemID): the worn main hand's speed, or nil (REF_SPEED); a main-hand candidate's speed
-- not read yet is that one too, so speed counts nothing until it is known. loading: where the ids
-- of worn pieces whose stats have not answered go. model: the character's DPS model (DpsModel), or
-- nil. With weights set from it (WeightsFor), a candidate gains K times the DPS it adds over what
-- it replaces (swapDps) and the other stats' worth; with weights of the player's own, the weighted
-- sum as before the model, its DPS said all the same (bench.dps).
-- flb: every score is Forever Leveling BiS's (driver.score, its ScoreItem), a weapon in the off
-- hand scored as one; weights then only say which stats a piece's parts list (Diff), and model is
-- nil. A piece it still loads is loading like one without stats. A piece it gives no score (its API:
-- "nil for an item that isn't gear"), or whose call errors, is worth nothing to it worn and is no
-- choice offered. One such piece used to send the whole build back to GoldCap's weights: while items
-- loaded, builds by its scores and by GoldCap's took turns, the list and its count jumping (owner's
-- rogue, 2026-12-01). The caller weighs again by GoldCap's weights (bench.flbGaveUp) only when not
-- one answer was a score and none still loads: it cannot score at all.
-- role: what the gear is weighed for (Weigh), nil when nobody said: which armour the character wants (Wants).
local DPS_ALONE = { DPS = 1 }
local function newBench(driver, weights, class, level, style, wornSpeed, loading, model, flb, role)
  local Score, DpsFactor = GC.ForeverUpgrades.Score, GC.ForeverUpgrades.DpsFactor
  local bench = {}
  local topPrimary = 0
  for _, token in ipairs({ "STR", "AGI", "STA", "INT", "SPI" }) do
    local w = weights[token]
    if type(w) == "number" and w > topPrimary then topPrimary = w end
  end
  -- By Forever Leveling BiS's scores, a point of its score.
  local minGain = C.MIN_GAIN_POINTS * (flb and 1 or topPrimary)

  -- Forever Leveling BiS's score for a link or an item string (id: the item's, counted as loading
  -- while it loads), or nil: loading, or an offered piece it does not score. worn: a piece worn,
  -- which it does not score is worth 0. bench.scored, bench.waited and bench.unscored count its
  -- answers: a score, still loading, anything else.
  bench.scored, bench.waited, bench.unscored = 0, 0, 0
  local function flbScore(link, offHand, id, worn)
    local v, wait = driver.score(link, offHand == true)
    if wait == true then
      bench.waited = bench.waited + 1
      if id then loading[id] = true end
      return nil
    end
    if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then
      bench.unscored = bench.unscored + 1
      return worn and 0 or nil
    end
    bench.scored = bench.scored + 1
    return v
  end
  -- Forever Leveling BiS cannot score at all: not one answer a score, none still loading.
  function bench.flbGaveUp()
    return bench.unscored > 0 and bench.scored == 0 and bench.waited == 0
  end

  -- The weights of the stats the model does not count, with weights set from the model; nil otherwise.
  local rest
  if model and DERIVED[weights] then
    rest = {}
    for token, w in pairs(weights) do
      if not GC.ForeverUpgrades.MODELLED[token] then rest[token] = w end
    end
  end

  -- With the stats the player picked and weapon damage not among them, nothing here counts what a
  -- weapon hits for, and a tank picking stamina would be handed a dagger off the vendor's shelf for its
  -- +9. So a hand the class fights with keeps its weapon until one that swings about as hard
  -- (KEEP_SWING) brings more of the picked stats. swing: what a piece's weapon does in that hand.
  local keepsWeapon = PICKED[weights] ~= nil and weights.DPS == nil
  local function swing(stats, group, speed)
    local hands = GC.ForeverUpgrades.HANDS[class]
    if not hands or (hands[group] or 0) < C.FIGHTING_HAND then return 0 end
    return (Score(stats, DPS_ALONE, DpsFactor(class, group, speed)))
  end
  local function weaker(stats, group, speed, b)
    local theirs = 0
    for _, w in ipairs(b.pair or { b }) do theirs = theirs + swing(w.stats, w.group, w.speed) end
    return theirs > 0 and swing(stats, group, speed) < C.KEEP_SWING * theirs
  end

  -- What the character wears, per slot, scored in that slot's hand. false: worn, but its stats not
  -- answered yet -- the group is skipped rather than compared against a guess.
  local worn = {}
  local function wornAt(slot)
    if worn[slot] == nil then
      local link = driver.equipped(slot)
      local group = GROUP_AT[slot]
      if not link then
        worn[slot] = { score = 0, parts = {}, stats = {}, group = group }
      else
        local stats = driver.stats(link)
        if stats == nil then
          worn[slot] = false
          local id = itemIdOf(link)
          if id then loading[id] = true end
        else
          local speed = group == "MAINHAND" and wornSpeed and wornSpeed(itemIdOf(link)) or nil
          local s, p = Score(stats, weights, DpsFactor(class, group, speed))
          if flb then
            local id = itemIdOf(link)
            s = flbScore(link, group == "OFFHAND" and OFFHAND_WEAPON[(driver.instant(id or 0))], id, true)
          end
          worn[slot] = s ~= nil and { score = s, parts = p, link = link, stats = stats, group = group, speed = speed }
            or false
        end
      end
    end
    return worn[slot]
  end
  local twoHandWorn = driver.instant(itemIdOf(driver.equipped(16)) or 0) == "INVTYPE_2HWEAPON"

  local dualWield
  local function canDualWield()
    if dualWield == nil then
      if type(driver.canDualWield) == "function" then
        local ok, v = pcall(driver.canDualWield)
        if ok and type(v) == "boolean" then
          dualWield = v
        else
          dualWield = classCanDualWield(class, level)
        end
      else
        dualWield = classCanDualWield(class, level)
      end
    end
    return dualWield
  end

  -- What a candidate in `group` (an `equipLoc`) is weighed against: what is worn there, or both
  -- hands for a two-hander while a one-hander is worn (made once). nil while one has not answered.
  local pairBase
  local function base(group, equipLoc)
    if group == "MAINHAND" and equipLoc == "INVTYPE_2HWEAPON" and not twoHandWorn then
      if not pairBase then
        local m, o = wornAt(16), wornAt(17)
        if not (m and o) then return nil end
        pairBase = { score = m.score + o.score, parts = merged(m.parts, o.parts), link = m.link,
          pair = { m, o } }
      end
      return pairBase
    end
    return wornAt(SLOT_OF[group]) or nil
  end

  -- Whether a kind of piece goes in the group at all, before any lot of it is read: one the class
  -- wants (Wants), and in the off hand and a Backstab rogue's main hand one that hand takes. Only
  -- for a candidate: what is worn is weighed against whatever it is.
  local function wanted(group, equipLoc, classID, subclassID)
    if not GC.ForeverUpgrades.Wants(class, equipLoc, classID, subclassID, role) then return false end
    if group == "OFFHAND" then
      -- Under a two-hander there is no off hand to fill. I1 (final review): an off-hand WEAPON (not
      -- a shield or a held item) needs dual-wield, which is not a red tooltip line -- ClassAllows
      -- alone would offer a mage an off-hand dagger it cannot equip. With nothing in the main hand,
      -- a weapon goes there first: no off-hand weapon is offered, nor put in the set (review,
      -- 14.11: the set put the only sword in the off hand). With the DPS model, so a build without
      -- the character's numbers reads as before it.
      if OFFHAND_WEAPON[equipLoc] and model and not driver.equipped(16) then return false end
      return not twoHandWorn and not (OFFHAND_WEAPON[equipLoc] and not canDualWield())
    end
    if group == "MAINHAND" and style == "backstab" then return classID == 2 and subclassID == 15 end
    return true
  end

  -- A candidate's speed in `group` for its score: its own, or in the main hand while it is not read
  -- the worn main hand's (nil, REF_SPEED, with nothing there or its speed not read either), as the
  -- model's figure does with its own (swapDps). Review, 14.11: at REF_SPEED a worn 1.5 dagger
  -- credited every weapon not read yet with 7.7% of its DPS.
  local function speedIn(group, speed)
    if speed or group ~= "MAINHAND" then return speed end
    local w = wornAt(16)
    return w and w.speed or nil
  end

  -- What a candidate takes off, b (both hands, for a pair): its strength, agility and attack power
  -- (swapDps's `off`), and what the stats the model does not count are worth (rest). With weights
  -- set from the model, also b's worth on the scale of a gain (worth): K times the DPS it adds now,
  -- the DPS with it worn less with its slot empty (both hands, for a pair), and those stats' worth.
  -- Once per b.
  local function offOf(b)
    if not b.off then
      b.off, b.restScore = { STR = 0, AGI = 0, AP = 0 }, 0
      for _, w in ipairs(b.pair or { b }) do
        for _, token in ipairs(PER_ORDER) do b.off[token] = b.off[token] + statOf(w.stats, token) end
        if rest then b.restScore = b.restScore + (Score(w.stats, rest)) end
      end
      if rest then
        local empty = -swapDps(model, nil, b.pair and "MAINHAND" or b.group, nil,
          b.pair and "INVTYPE_2HWEAPON" or nil, b.off)
        b.worth = model.K * empty + b.restScore
      end
    end
    return b.off
  end

  -- The gain over b that makes an upgrade, or nil: a score above nothing, gaining (gain: score less
  -- b's, unless the caller says) at least MIN_GAIN_SHARE of b's worth and minGain. b's worth is its
  -- score, or with weights set from the model its worth on the gain's scale (offOf). Review, 14.11:
  -- 5% of the score, which does not count a pair's missed white hits, asked a dual-wielder's weapon
  -- for 6.25%.
  -- What b (base()'s answer, or a piece worn) is worth on the scale of a gain: its score (by the
  -- weights, or Forever Leveling BiS's), or with weights set from the model K times the DPS it adds
  -- now and the other stats' worth (offOf).
  local function worth(b)
    if rest then
      offOf(b)
      return b.worth
    end
    return b.score
  end

  local function beats(score, b, gain)
    gain = gain or score - b.score
    local bar = math.max(C.MIN_GAIN_SHARE * worth(b), minGain)
    if score > 0 and gain > 0 and gain >= bar then return gain end
    return nil
  end

  -- A candidate with `stats` (an `equipLoc`) in `group` (at `speed`) over b, base()'s answer: its
  -- score (Score, its DPS in the hand's DpsFactor), its parts, and what it gains over b. With weights
  -- set from the model, that gain is K times the DPS it adds (swapDps) and what the stats the model
  -- does not count add at their weights; otherwise its score less b's. For Build and the tooltip.
  -- flb: its score is Forever Leveling BiS's for `link` (an item string or a link, `id` its item),
  -- nil while that loads or fails. nil too for a weaker weapon while the player's picks leave weapon
  -- damage out (weaker).
  local function over(stats, group, equipLoc, speed, b, link, id)
    if keepsWeapon and weaker(stats, group, speedIn(group, speed), b) then return nil end
    local s, p = Score(stats, weights, DpsFactor(class, group, speedIn(group, speed)))
    if flb then
      s = flbScore(link, group == "OFFHAND" and OFFHAND_WEAPON[equipLoc], id)
      if s == nil then return nil end
    end
    if not rest then return s, p, s - b.score end
    local gain = model.K * swapDps(model, stats, group, speed, equipLoc, offOf(b))
    return s, p, gain + (Score(stats, rest)) - b.restScore
  end

  -- What a candidate adds to the character's DPS over b by the model (swapDps), and the stats the
  -- model counted on each side, as a diff (Diff). nil without a model, and when neither side has a
  -- stat the model counts. From the stats themselves, not Score's parts: a player's own weights
  -- without attack power still see what it adds.
  local function dps(stats, group, equipLoc, speed, b)
    if not model then return nil end
    local mine, theirs = modelledOf(class, stats, group), {}
    for _, w in ipairs(b.pair or { b }) do theirs = merged(theirs, modelledOf(class, w.stats, w.group)) end
    if next(mine) == nil and next(theirs) == nil then return nil end
    return swapDps(model, stats, group, speed, equipLoc, offOf(b)), GC.ForeverUpgrades.Diff(mine, theirs)
  end

  bench.wornAt, bench.base, bench.wanted, bench.beats, bench.dps = wornAt, base, wanted, beats, dps
  bench.over, bench.worth = over, worth
  bench.twoHandWorn = twoHandWorn
  return bench
end
-- The bench, for the engine that builds the upgrades (Core/HeroEngine.lua) and for TooltipVerdict.
GC.ForeverUpgrades.Bench = newBench

local function byCost(a, b)
  if a.cost ~= b.cost then return a.cost < b.cost end
  if a.gain ~= b.gain then return a.gain > b.gain end
  return a.seq < b.seq
end

-- The entries no cheaper one matches in gain, cheapest first; on a tie in both, the one made first.
local function paretoFront(list)
  table.sort(list, byCost)
  local out = {}
  for _, e in ipairs(list) do
    if #out == 0 or e.gain > out[#out].gain then out[#out + 1] = e end
  end
  return out
end

-- At most `cap` of a front's states, spread evenly over it by index: always its cheapest (the
-- empty set, which every later group builds on) and its strongest. Keeping only the cheapest made
-- a rich character's set spend less than it could: every partial set that had bought the dearer
-- pieces was gone before the last groups were weighed.
local function thinned(front, cap)
  local n = #front
  cap = math.max(2, math.floor(tonumber(cap) or 2))
  if n <= cap then return front end
  local out = {}
  for j = 1, cap do
    out[j] = front[math.floor(1 + (j - 1) * (n - 1) / (cap - 1) + 0.5)]
  end
  return out
end

-- The strongest set the gold carried pays for (HERO plan, 2026-11-13): at most one piece per group,
-- the most gain whose prices add up to no more than money. options[group]: the group's choices, as
-- Build makes them (itemID, unit, gain, diffs, itemString, twoHand). The two hands are one step:
-- nothing, either hand alone, both, or a two-hander alone; the two fingers too, either or both.
-- Never one item in both slots of a pair: one lot cannot fill two, and a BUY line buys one version
-- of an item at a time (GC.ForeverUpgrades.ListAdd), so two versions of it could not both be bought. A multiple-choice knapsack over Pareto states: after each group only the
-- partial sets no cheaper one matches in gain are kept, SET_STATES of them at most (thinned).
-- nil without a money read; otherwise { picks = { [group] = cand }, list (the picks in GROUPS
-- order), cost, gain, left = money - cost, diffs (the picks' summed) }.
function GC.ForeverUpgrades.BestSet(options, money)
  money = tonumber(money)
  if money == nil then return nil end
  if type(options) ~= "table" then options = {} end
  local steps = {}
  for _, g in ipairs(GC.ForeverUpgrades.GROUPS) do
    local raw = {}
    local function offer(...)
      local cands, cost, gain = { ... }, 0, 0
      for _, c in ipairs(cands) do cost, gain = cost + c.unit, gain + c.gain end
      if cost <= money then raw[#raw + 1] = { cost = cost, gain = gain, seq = #raw + 1, cands = cands } end
    end
    if g.key == "MAINHAND" or g.key == "FINGER1" then
      local seconds = options[PAIR_OF[g.key]] or {}
      for _, m in ipairs(options[g.key] or {}) do
        offer(m)
        if not m.twoHand then
          for _, o in ipairs(seconds) do
            if o.itemID ~= m.itemID then offer(m, o) end
          end
        end
      end
      for _, o in ipairs(seconds) do offer(o) end
    elseif g.key ~= "OFFHAND" and g.key ~= "FINGER2" then
      for _, c in ipairs(options[g.key] or {}) do offer(c) end
    end
    -- A choice another one of the group beats for no more gold is never part of the best set.
    if #raw > 0 then steps[#steps + 1] = paretoFront(raw) end
  end

  local seq = 0
  local states = { { cost = 0, gain = 0, seq = 0 } }
  for _, choices in ipairs(steps) do
    local grown = {}
    for _, st in ipairs(states) do
      grown[#grown + 1] = st
      for _, ch in ipairs(choices) do
        local cost = st.cost + ch.cost
        if cost <= money then
          seq = seq + 1
          grown[#grown + 1] = { cost = cost, gain = st.gain + ch.gain, seq = seq, up = st, take = ch.cands }
        end
      end
    end
    states = thinned(paretoFront(grown), C.SET_STATES)
  end

  -- The front's gain only grows with its cost: its last state is the strongest, and the cheapest
  -- of the strongest.
  local top = states[#states]
  local picks, st = {}, top
  while st.up do
    for _, c in ipairs(st.take) do picks[c.group] = c end
    st = st.up
  end
  local list, diffs = {}, {}
  for _, g in ipairs(GC.ForeverUpgrades.GROUPS) do
    local c = picks[g.key]
    if c then
      list[#list + 1] = c
      for k, v in pairs(c.diffs or {}) do diffs[k] = (diffs[k] or 0) + v end
    end
  end
  for k, v in pairs(diffs) do
    if v == 0 then diffs[k] = nil end
  end
  return { picks = picks, list = list, cost = top.cost, gain = top.gain, left = money - top.cost, diffs = diffs }
end

-- The shares of the gold carried the best set may spend, in percent: HERO's "Spend" button, saved
-- as prefs.heroShare (Discord, 2026-11-30: the best gear for 20% of the gold, to level and make gold
-- at once). 100 is the whole purse, as the set always spent.
GC.ForeverUpgrades.SHARES = { 100, 50, 20, 10 }

-- The share the player chose (prefs.heroShare) when it is one of SHARES; else 100.
function GC.ForeverUpgrades.Share(prefs)
  local pct = type(prefs) == "table" and tonumber(prefs.heroShare) or nil
  for _, s in ipairs(GC.ForeverUpgrades.SHARES) do
    if s == pct then return s end
  end
  return 100
end

-- The gold the best set may spend: `pct` percent of `money` (nil or 100: all of it), whole copper.
-- nil without a money read.
function GC.ForeverUpgrades.Budget(money, pct)
  money = tonumber(money)
  if money == nil then return nil end
  pct = tonumber(pct)
  if pct == nil or pct >= 100 then return money end
  return math.floor(money * math.max(0, pct) / 100)
end

-- skipUsable (final review 2026-09-27): the count-only path (the upgrades window is closed, so
-- nothing will render its rows) skips driver.usable's tooltip read entirely -- up to ~140
-- C_TooltipInfo.GetHyperlink calls, the priciest primitive here -- and picks straight off
-- known, the same class armour/weapon table and CanDualWield check every candidate already passed
-- to reach byGroup. The window's own render always passes false (the default): a picked row must
-- still clear the tooltip's red-line check, exactly as before. Nor does it read a weapon's speed,
-- a tooltip read too: every weapon there swings at the worn main hand's speed, or REF_SPEED.
--
-- opts.style: StyleFor's answer. "backstab" keeps the main hand to daggers; nil filters nothing.
-- opts.role: what the gear is weighed for (Weigh's role); fighting, no cloth is offered (Wants).
-- opts.share: the percent of the gold carried the set may spend (Share; nil: all of it). A piece over
-- it is still a choice, and overGold still reads the whole purse.
--
-- The answer: { slots, set, loading, loadingIds, stale?, waiting?, noWeights?, noScan? }
--   slots[i]     in GROUPS order, only the groups with a pick: { group, labelKey, best, alts, worn,
--                invSlot }, worn the link of the piece the slot is weighed against, or nil, and
--                invSlot that piece's inventory slot (11 and 12 for the two fingers).
--   a candidate  { group, itemID, itemString, link, unit, gain, diffs, later, overGold, inSet,
--                version, twoHand }: version the lot's bonus (nil for a lot saved without one),
--                overGold true when the gold carried is below unit, twoHand for INVTYPE_2HWEAPON.
--   set          BestSet's answer, its picks marked inSet; nil without a money read, and on the
--                count-only path, which only counts slots.
--   speedPending the main-hand items (the worn one included) still without a speed after this
--                build's SPEED_READS, each weighed at the worn main hand's speed (the worn one at
--                REF_SPEED) until a later build reads it; absent when there are none.
--   stale        gear saved before suffix versions (v1): every version there reads as its base.
--   waiting      { [group] = true } for each group with a piece to weigh that a worn piece's
--                unanswered stats left unweighed; the group is not in slots until a later build
--                reads it. Its ids are among loadingIds. Absent when none.
--   flbFailed    opts.flb, and Forever Leveling BiS answered a piece with no score: weigh again
--                without it. Absent otherwise.
--
-- opts.flb: weigh by Forever Leveling BiS (driver.score(link, offHand): its ScoreItem, an item
-- string read as its full link), weights only saying which stats each choice lists. A piece it
-- still loads waits as one whose stats have not answered.
-- The engine (Core/HeroEngine.lua) walks and picks: a new one, run to the end. Forever only: retail
-- never loads the engine, nor asks for a build.
function GC.ForeverUpgrades.Build(gear, driver, weights, skipUsable, opts)
  if not GC.HeroEngine then return { slots = {}, loading = 0 } end
  local e = GC.HeroEngine.New(driver)
  e:Sync(gear, weights, skipUsable, opts)
  e:Advance(nil)
  return e:Result()
end

-- Every /gc weights call saves the class's whole table, its defaults included, so a saved default
-- is not the player's choice and moves with the defaults, once, for every class in the account's
-- prefs at the same time; prefs.weightsV says how far that has gone, so a number the player types
-- later stays. 2: the three melee classes' DPS was 2 until the HERO plan (Finding 3, 13.11). 3
-- (14.11): the other classes' DPS was the old number below (a druid had none), and a shaman's or a
-- druid's table had no AP. 4 (14.11): a table equal to its class's defaults in every token goes, after
-- the moves above: it was never the player's choice, and without it a class with a DPS model takes
-- its weights from the character (WeightsFor).
local MELEE_DPS_MOVED = { "WARRIOR", "PALADIN", "ROGUE" }
local OLD_DPS = { HUNTER = 2, SHAMAN = 1.5, MAGE = 0.5, PRIEST = 0.5, WARLOCK = 0.5 }
local AP_ADDED = { "SHAMAN", "DRUID" }
local function sameWeights(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  for k, v in pairs(a) do
    if b[k] ~= v then return false end
  end
  for k, v in pairs(b) do
    if a[k] ~= v then return false end
  end
  return true
end
local function migrateWeights(prefs)
  if type(prefs) ~= "table" then return end
  local v = tonumber(prefs.weightsV) or 0
  if v >= 4 then return end
  local saved = type(prefs.weights) == "table" and prefs.weights or {}
  local defaults = GC.ForeverUpgrades.DEFAULT_WEIGHTS
  if v < 2 then
    for _, class in ipairs(MELEE_DPS_MOVED) do
      local own = saved[class]
      if type(own) == "table" and own.DPS == 2 then own.DPS = defaults[class].DPS end
    end
  end
  if v < 3 then
    for class, old in pairs(OLD_DPS) do
      local own = saved[class]
      if type(own) == "table" and own.DPS == old then own.DPS = defaults[class].DPS end
    end
    for _, class in ipairs(AP_ADDED) do
      local own = saved[class]
      if type(own) == "table" and own.AP == nil then own.AP = defaults[class].AP end
    end
  end
  for class, own in pairs(saved) do
    if sameWeights(own, defaults[class]) then saved[class] = nil end
  end
  prefs.weightsV = 4
end

-- One character's own HERO choices, under the key the addon files a WoW: Forever character by
-- (GC.Game.CharacterKey: "Name Surname-<server>", moved with the character's other tables when the
-- key changes, GC.Game.CHAR_TABLES): GoldCapDB.forever.heroChars[key] =
--   { spec?, role?   the player's own spec and role for it (Core/HeroSpec.lua's override)
--     sets?          { [spec] = weights }: the player's own weights in force for each spec
--     named?         { [spec] = name }: the saved set (prefs.heroSets) each spec's weights came from
--     picks?         { w = { [stat] = weight }, on? }: the stats the player picked, whatever the spec (Picks)
--     seeded? }      true once the class's account-wide weights (prefs.weights) were copied in
-- nil without a key (the client has not said who this is yet) or, unless `create`, before the first
-- choice. Nothing is ever written under a missing key.
function GC.ForeverUpgrades.HeroChar(prefs, charKey, create)
  if type(prefs) ~= "table" or type(charKey) ~= "string" or charKey == "" then return nil end
  if type(prefs.heroChars) ~= "table" then
    if not create then return nil end
    prefs.heroChars = {}
  end
  local c = prefs.heroChars[charKey]
  if type(c) ~= "table" then
    if not create then return nil end
    c = {}
    prefs.heroChars[charKey] = c
  end
  return c
end

-- Where the player's own weights are kept and read (ctx, WeightsCtx below: the character's key and
-- spec). Per character and per spec: GoldCapDB.forever.heroChars[key].sets[spec] (HeroChar). Before
-- 0.49.0 they were one table per class for the whole account, prefs.weights[class]; that table stays
-- in the save, and each character of the class starts from a copy of it once (`seeded`): for the spec
-- its talents give it when they first name a tree (a ctx `settled`), or for the spec in force when the
-- player first changes a weight, whichever comes first. Until then the class's table is read, never
-- written. Only with no key at all (the client names no character) is it written, as before 0.49.0.
local function copyOf(t)
  local out = {}
  for k, v in pairs(t) do out[k] = v end
  return out
end
local function perCharacter(prefs, classFile, ctx, writing)
  if not (type(ctx) == "table" and ctx.char and ctx.spec) then return nil end
  migrateWeights(prefs)
  local c = GC.ForeverUpgrades.HeroChar(prefs, ctx.char)
  if c and c.seeded then return c end
  if not (ctx.settled or writing) then return nil end
  c = GC.ForeverUpgrades.HeroChar(prefs, ctx.char, true)
  c.seeded = true
  local old = type(prefs.weights) == "table" and prefs.weights[classFile] or nil
  if type(old) == "table" then
    c.sets = type(c.sets) == "table" and c.sets or {}
    c.sets[ctx.spec] = c.sets[ctx.spec] or copyOf(old)
  end
  return c
end

-- The stats a player picks for a character (a tank shaman asked for stamina and spirit while it
-- levels, not damage: 22.12): heroChars[key].picks. HERO then weighs by them alone, each at its
-- PICK_WEIGHTS number or the player's. One choice a character, not one a spec: what the player wants
-- of its gear does not move with a talent point. Off, they are kept beside the spec's own weights,
-- which they never touch.
-- Answers the picks as { [stat] = weight } (empty for none; not to be written to) and whether the
-- player weighs by them.
function GC.ForeverUpgrades.Picks(prefs, ctx)
  local c = type(ctx) == "table" and GC.ForeverUpgrades.HeroChar(prefs, ctx.char) or nil
  local p = c and type(c.picks) == "table" and c.picks or nil
  return p and type(p.w) == "table" and p.w or {}, p ~= nil and p.on == true
end

-- The picks HERO weighs by now, or nil: none until the first stat is picked, so a player who has
-- just turned to them still sees what its spec wants.
function GC.ForeverUpgrades.PicksInForce(prefs, ctx)
  local w, on = GC.ForeverUpgrades.Picks(prefs, ctx)
  if not on or next(w) == nil then return nil end
  PICKED[w] = true
  return w
end

-- Keeps `w` as the character's picks, in force when `on`. False, and nothing written, while the
-- client has not said who the character is.
function GC.ForeverUpgrades.SetPicks(prefs, ctx, w, on)
  local c = type(ctx) == "table" and GC.ForeverUpgrades.HeroChar(prefs, ctx.char, true) or nil
  if not c then return false end
  local kept = {}
  for token, v in pairs(w or {}) do
    if GC.ForeverUpgrades.TOKENS[token] and type(v) == "number" and v > 0 then kept[token] = v end
  end
  c.picks = (on or next(kept) ~= nil) and { w = kept, on = on and true or nil } or nil
  return true
end

-- A click on a stat: picked at its PICK_WEIGHTS number, or no longer; with `share`, picked at that
-- many times the number (PICK_SHARES). The picks in force either way.
function GC.ForeverUpgrades.PickStat(prefs, ctx, token, share)
  local w = copyOf((GC.ForeverUpgrades.Picks(prefs, ctx)))
  if w[token] and not share then
    w[token] = nil
  else
    w[token] = GC.ForeverUpgrades.PICK_WEIGHTS[token] * (share or 1)
  end
  return GC.ForeverUpgrades.SetPicks(prefs, ctx, w, true)
end

-- The stats the panel offers a class to pick, in TOKEN_ORDER: the primaries, armour and what its
-- DEFAULT_WEIGHTS name, with whatever is picked already; `all`: every stat that does something for the
-- class. A druid's forms leave its weapon's damage out, the two attack powers of one class are for it
-- alone, and a class without mana casts nothing.
local PICK_FIRST = { STR = true, AGI = true, STA = true, INT = true, SPI = true, ARMOR = true }
local ONLY_FOR = { FERALAP = "DRUID", RAP = "HUNTER" }
local NO_MANA = { WARRIOR = true, ROGUE = true }
function GC.ForeverUpgrades.PickTokens(classFile, picked, all)
  local out, defaults = {}, GC.ForeverUpgrades.DEFAULT_WEIGHTS[classFile] or {}
  for _, token in ipairs(GC.ForeverUpgrades.TOKEN_ORDER) do
    local fits = not (ONLY_FOR[token] and ONLY_FOR[token] ~= classFile) and not (SPELLS[token] and NO_MANA[classFile])
      and not (token == "DPS" and classFile == "DRUID")
    if (picked or {})[token] or (fits and (all or PICK_FIRST[token] or defaults[token])) then out[#out + 1] = token end
  end
  return out
end

-- Whether the class fights with a weapon it holds or shoots, so its picks keep that weapon (newBench).
function GC.ForeverUpgrades.FightsWithWeapon(classFile)
  for _, share in pairs(GC.ForeverUpgrades.HANDS[classFile] or {}) do
    if share >= C.FIGHTING_HAND then return true end
  end
  return false
end

-- The player's own weights in force for the character and spec in ctx, or nil (GoldCap's).
local function ownWeights(prefs, classFile, ctx)
  if type(prefs) ~= "table" then return nil end
  local picks = GC.ForeverUpgrades.PicksInForce(prefs, ctx)
  if picks then return picks end
  local c = perCharacter(prefs, classFile, ctx)
  if c then
    local own = type(c.sets) == "table" and c.sets[ctx.spec] or nil
    return type(own) == "table" and own or nil
  end
  local own = type(prefs.weights) == "table" and prefs.weights[classFile] or nil
  return type(own) == "table" and own or nil
end

-- Whether `own`, the weights of a player whose spec fights, are for spells after all: a spell stat in them
-- counts for more than anything a fighter wants, each by what a point of it is worth (PICK_WEIGHTS). Among
-- typed ones, one no higher than GoldCap has it for the class says nothing: an enhancement shaman's numbers
-- hold spell power before any is typed.
local ANYBODYS = { STA = true, INT = true, SPI = true }
local function forSpells(own, classFile)
  local defaults = GC.ForeverUpgrades.DEFAULT_WEIGHTS[classFile] or {}
  local spells, fights = 0, 0
  for token, w in pairs(own) do
    w = tonumber(w) or 0
    local worth = w / (GC.ForeverUpgrades.PICK_WEIGHTS[token] or 1)
    if SPELLS[token] then
      if PICKED[own] or w > (defaults[token] or 0) then spells = math.max(spells, worth) end
    elseif not ANYBODYS[token] then
      fights = math.max(fights, worth)
    end
  end
  return spells > fights
end

-- Where a character's weights are kept, from its spec (Core/HeroSpec.lua's Resolve answer, with
-- its key in .char): { char, spec, settled }, settled once the talents name a tree (points spent) or
-- the player chose the spec. No point spent is not settled: the talents may not have loaded yet at
-- login, and the account's old weights must not be carried to a spec the character is not. nil
-- without a spec.
function GC.ForeverUpgrades.WeightsCtx(spec)
  if type(spec) ~= "table" or not spec.spec then return nil end
  return { char = spec.char, spec = spec.spec, settled = spec.source == "talents" or spec.source == "chosen" }
end

-- The player's own weights for the character and spec in ctx: `weights` (a table, kept as handed)
-- or nil (back to GoldCap's). With no character key, the class's account-wide table, as before.
-- `name`: the saved set (SaveSet) they came from, or nil. While the player weighs by picked stats
-- (Picks), a number typed is a pick's; a saved set takes their place, and a reset clears them.
function GC.ForeverUpgrades.SetWeights(prefs, classFile, ctx, weights, name)
  if type(prefs) ~= "table" or not classFile then return end
  if weights == nil then
    if select(2, GC.ForeverUpgrades.Picks(prefs, ctx)) then GC.ForeverUpgrades.SetPicks(prefs, ctx, nil, false) end
  elseif name == nil and GC.ForeverUpgrades.PicksInForce(prefs, ctx) then
    GC.ForeverUpgrades.SetPicks(prefs, ctx, weights, true)
    return
  elseif select(2, GC.ForeverUpgrades.Picks(prefs, ctx)) then
    GC.ForeverUpgrades.SetPicks(prefs, ctx, (GC.ForeverUpgrades.Picks(prefs, ctx)), false)
  end
  local c = perCharacter(prefs, classFile, ctx, true)
  if not c then
    prefs.weights = type(prefs.weights) == "table" and prefs.weights or {}
    prefs.weights[classFile] = weights
    return
  end
  c.sets = type(c.sets) == "table" and c.sets or {}
  c.sets[ctx.spec] = weights
  c.named = type(c.named) == "table" and c.named or {}
  c.named[ctx.spec] = weights and name or nil
  if next(c.sets) == nil then c.sets = nil end
  if next(c.named) == nil then c.named = nil end
end

-- Named sets of weights a player keeps, per class, for every character of it and any spec:
-- prefs.heroSets[class][name] = weights. Names as typed.
function GC.ForeverUpgrades.SaveSet(prefs, classFile, ctx, name, weights)
  if type(prefs) ~= "table" or not classFile or type(name) ~= "string" or name == "" then return false end
  prefs.heroSets = type(prefs.heroSets) == "table" and prefs.heroSets or {}
  prefs.heroSets[classFile] = type(prefs.heroSets[classFile]) == "table" and prefs.heroSets[classFile] or {}
  prefs.heroSets[classFile][name] = copyOf(weights or {})
  local c = perCharacter(prefs, classFile, ctx)
  if c then
    c.named = type(c.named) == "table" and c.named or {}
    c.named[ctx.spec] = name
  end
  return true
end

-- The saved set `name` of the class (its name matched case aside), made the character's weights for
-- the spec in ctx: the weights put in force, or nil when there is no such set.
function GC.ForeverUpgrades.UseSet(prefs, classFile, ctx, name)
  local sets = type(prefs) == "table" and type(prefs.heroSets) == "table" and prefs.heroSets[classFile] or nil
  if type(sets) ~= "table" or type(name) ~= "string" then return nil end
  local found = sets[name] and name or nil
  if not found then
    for k in pairs(sets) do
      if type(k) == "string" and k:lower() == name:lower() then found = k end
    end
  end
  if not found or type(sets[found]) ~= "table" then return nil end
  local weights = copyOf(sets[found])
  GC.ForeverUpgrades.SetWeights(prefs, classFile, ctx, weights, found)
  return weights, found
end

-- The class's saved sets' names, sorted.
function GC.ForeverUpgrades.SetNames(prefs, classFile)
  local sets = type(prefs) == "table" and type(prefs.heroSets) == "table" and prefs.heroSets[classFile] or nil
  local out = {}
  for k, v in pairs(type(sets) == "table" and sets or {}) do
    if type(k) == "string" and type(v) == "table" then out[#out + 1] = k end
  end
  table.sort(out)
  return out
end

-- Stat weights: the player's own (ownWeights: for the character and spec in ctx, else the class's),
-- else a copy of the class's default, else none.
-- With a DPS model (ModelFor) and no table of the player's own, the class's default with the stats
-- the model counts set from the character, for the window to show: STR, AGI and AP at K x per, and
-- weapon DPS at K (1 + crit), and a hunter's ranged attack power, crit and hit (model.extra,
-- Core/HeroModels.lua's RangedExtra). A piece is ranked by K times the DPS it adds, counted whole,
-- and what the other stats are worth (newBench). With a role's model (Core/HeroModels.lua: a
-- caster, a healer, a tank, a cat) its weights, ranked by their weighted sum. Second return value:
-- true for those (the window says so).
function GC.ForeverUpgrades.WeightsFor(prefs, classFile, model, ctx)
  migrateWeights(prefs)
  local own = ownWeights(prefs, classFile, ctx)
  if own then return own end
  local copy = {}
  if type(model) == "table" and model.kind == "role" then
    for k, v in pairs(model.weights) do copy[k] = v end
    DERIVED[copy] = true
    return copy, true
  end
  for k, v in pairs(GC.ForeverUpgrades.DEFAULT_WEIGHTS[classFile] or {}) do copy[k] = v end
  if type(model) ~= "table" then return copy end
  for _, token in ipairs(PER_ORDER) do copy[token] = model.K * model.per[token] end
  copy.DPS = model.K * (1 + model.crit)
  for token, v in pairs(type(model.extra) == "table" and model.extra or {}) do copy[token] = v end
  DERIVED[copy] = true
  return copy, true
end

-- The stats a model sets from the character (the rest are the class's defaults): the DPS model's
-- MODELLED and its extras, a role model's own.
local function computed(model)
  if type(model) ~= "table" then return {} end
  if model.kind == "role" then return model.computed or {} end
  local out = {}
  for token in pairs(GC.ForeverUpgrades.MODELLED) do out[token] = true end
  for token in pairs(type(model.extra) == "table" and model.extra or {}) do out[token] = true end
  return out
end
GC.ForeverUpgrades.Computed = computed

-- The table a weight the player types goes into (/gc weights and the HERO tab's panel save it whole):
-- the weights in force, those from the character at the two decimals the panel shows.
function GC.ForeverUpgrades.EditWeights(prefs, classFile, model, ctx)
  local weights, derived = GC.ForeverUpgrades.WeightsFor(prefs, classFile, model, ctx)
  if not derived then return weights end
  for token in pairs(computed(model)) do
    local w = weights[token]
    if w then weights[token] = math.floor(w * 100 + 0.5) / 100 end
  end
  return weights
end

-- What HERO weighs this character's gear by: the one place the client's plan, the tooltip,
-- /gc weights and the window ask. o: { read (ModelFor's one tooltip read), spec (Core/HeroSpec.lua's
-- Resolve answer; nil reads as the class's levelling spec), sheet (the client's numbers for the role
-- models, Services/HeroClient_Camelot.lua's sheet(); nil: none) }.
--   melee, ranged  the DPS model (ModelFor) as before the roles, a hunter's ranged attack power,
--                  crit and hit beside it; a druid in cat form a role model of its own ("feral")
--   caster, healer, tank  Core/HeroModels.lua's, a tank's threat from the class's melee weights
-- Answers { role, weights, derived, model (the role's: the DPS model or a role model, for the
-- window), dps (the DPS model the engine weighs by, or nil), from = { token = "measured" |
-- "default" } for the stats set from the character or its role's defaults, ctx (WeightsCtx: where
-- the player's own weights for it are kept) }. The player's own weights win, per character and spec, and
-- role is nil where they are for spells and the spec fights (forSpells): it says which armour is offered.
function GC.ForeverUpgrades.Weigh(prefs, classFile, driver, o)
  o = type(o) == "table" and o or {}
  local spec = o.spec
  local S, Mo = GC.HeroSpec, GC.HeroModels
  if spec == nil and S then spec = S.Resolve(classFile, nil, nil) end
  local role = spec and spec.role or nil
  local sheet = type(o.sheet) == "table" and o.sheet or nil
  local out = { role = role, from = {} }
  local function dpsModel()
    if type(driver) ~= "table" then return nil end
    return GC.ForeverUpgrades.ModelFor(driver, classFile, o.read)
  end
  -- A cat's numbers, from the DPS model's reads (char()) and the sheet's melee hit.
  local function feral()
    local ok, char = false, nil
    if type(driver) == "table" and type(driver.char) == "function" then ok, char = pcall(driver.char) end
    local x = { level = type(driver) == "table" and tonumber(driver.level()) or nil }
    if ok and type(char) == "table" then
      x.ap, x.crit = char.ap, char.crit
      x.apPerStr = type(char.apPer) == "table" and char.apPer.STR or nil
      x.critPerAgi = type(char.critPer) == "table" and char.critPer.AGI or nil
    end
    x.meleeHit = sheet and sheet.meleeHit or nil
    return Mo.Weigh("feral", classFile, spec, x)
  end
  if Mo and classFile == "DRUID" and (role == "melee" or role == "tank") then
    local cat = feral()
    out.model = role == "melee" and cat or Mo.Weigh("tank", classFile, spec, sheet, cat.weights)
  elseif Mo and (role == "caster" or role == "healer") then
    out.model = Mo.Weigh(role, classFile, spec, sheet)
  elseif Mo and role == "tank" then
    local dps = dpsModel()
    out.model = Mo.Weigh("tank", classFile, spec, sheet, dps and (GC.ForeverUpgrades.WeightsFor(nil, classFile, dps)) or nil)
  else
    out.dps = dpsModel()
    if out.dps and role == "ranged" and Mo then
      local extra = Mo.RangedExtra(out.dps, classFile, sheet)
      out.dps.extra = extra.weights
      for token, f in pairs(extra.from) do out.from[token] = f end
    end
    out.model = out.dps
    if out.dps then
      for token in pairs(GC.ForeverUpgrades.MODELLED) do out.from[token] = "measured" end
    end
  end
  if type(out.model) == "table" and out.model.kind == "role" then
    for token, f in pairs(out.model.from) do out.from[token] = f end
  end
  out.ctx = GC.ForeverUpgrades.WeightsCtx(spec)
  out.weights, out.derived = GC.ForeverUpgrades.WeightsFor(prefs, classFile, out.model, out.ctx)
  if not out.derived then out.from = {} end
  local own = FIGHTS[role] and ownWeights(prefs, classFile, out.ctx) or nil
  if own and forSpells(own, classFile) then out.role = nil end
  return out
end

-- "STR 2 DPS 0": each token set to its number, 0 removes it. nil and the offending text on a token
-- it does not know or a number it cannot read -- then nothing is changed.
-- Third return value: "novalue" only when a recognized token is the LAST word typed, nothing
-- after it at all -- SlashWeights uses that to tell a real stat missing its number apart from a
-- genuinely unrecognized word. A recognized token followed by a word that still is not a number
-- ("STR lots") is not this case: `bad` there carries both words, same as an unknown token does,
-- because a trailing word that parses as neither a stat nor a number is closer to nonsense than
-- to "forgot the number".
function GC.ForeverUpgrades.ApplyWeights(weights, rest)
  local words = {}
  for w in (rest or ""):gmatch("%S+") do words[#words + 1] = w end
  local new = {}
  for k, v in pairs(weights or {}) do new[k] = v end
  for i = 1, #words, 2 do
    local token, value = words[i]:upper(), tonumber(words[i + 1] or "")
    if not GC.ForeverUpgrades.TOKENS[token] then return nil, words[i] end
    if value == nil then
      if words[i + 1] == nil then return nil, words[i], "novalue" end
      return nil, words[i] .. " " .. words[i + 1]
    end
    new[token] = value ~= 0 and value or nil
  end
  return new
end

-- The stats a table weighs, by the client's names, in TOKEN_ORDER: "Stamina, Spirit".
function GC.ForeverUpgrades.StatNames(weights)
  local names = {}
  for _, token in ipairs(GC.ForeverUpgrades.TOKEN_ORDER) do
    if (weights or {})[token] then names[#names + 1] = _G[GC.ForeverUpgrades.TokenKey(token)] or token end
  end
  return table.concat(names, ", ")
end

function GC.ForeverUpgrades.WeightsText(weights)
  local parts = {}
  for _, token in ipairs(GC.ForeverUpgrades.TOKEN_ORDER) do
    local w = (weights or {})[token]
    if type(w) == "number" and w ~= 0 then
      parts[#parts + 1] = ("%s %g"):format(_G[GC.ForeverUpgrades.TokenKey(token)] or token, w)
    end
  end
  return table.concat(parts, ", ")
end

-- The client's side of HERO lives in Services/HeroClient_Camelot.lua (WoW: Forever only): the
-- reads, what the session keeps of them, the session's engine and the tab's live rebuilds. The
-- names below stay here and reach it when called, so this file still loads alone on retail, where
-- each answers nothing.

-- The upgrades for the character looking, Build's answer with what the HERO tab reads besides
-- (Services/HeroClient_Camelot.lua's Current): r.at, r.weights, r.style, r.model, r.source,
-- r.flbSpec. skipUsable: Build's, the tooltip pass skipped. nil where HERO does not run.
function GC.ForeverUpgrades.Current(skipUsable)
  local client = GC.HeroClient
  if not (client and client.Current) then return nil end
  return client.Current(skipUsable)
end

-- The session's kept client answers, for the dev build's profiler alone (GoldCap/Dev/HeroProf.lua
-- counts them): info, stats, usable, speed and Forever Leveling BiS's scores. Nothing on retail.
function GC.ForeverUpgrades._Kept()
  local client = GC.HeroClient
  if client and client.Kept then return client.Kept() end
end

-- A loss on the game's tooltip, in the client's own red (its "Requires Level" line's): the line
-- itself is green, and a gain keeps that.
local function lossRed(text)
  local c = _G.RED_FONT_COLOR
  local rgb = type(c) == "table" and type(c.r) == "number" and { c.r, c.g, c.b } or { 1, 0.1, 0.1 }
  return GC.Util.Colored(rgb, text)
end

-- An item's tooltip on WoW: Forever (UI/Tooltip.lua, the HERO plan's Task 9): whether the piece is
-- an upgrade for the character looking, by the HERO tab's own rules (newBench: the weaker ring, a
-- two-hander against both hands, dual-wield for an off-hand weapon, the Backstab rogue's dagger,
-- Build's threshold), so the two never disagree. Lines for BuildLines, { kind = "verdict", tone,
-- text }, or nil to say nothing.
--   An upgrade: "Upgrade: <what changes> over your <worn piece>", good, and for a piece above the
--   character's level how many levels until it can wear it, dim. A one-hand weapon is weighed for
--   either hand and a ring for either finger, and the larger gain is said, with that slot's piece:
--   for a ring, the weaker ring worn. A piece more than LEVEL_AHEAD levels ahead is no upgrade
--   yet, as the HERO tab never offers it.
--   Nothing the class weighs: "Not an upgrade for your <class>: nothing here you use", dim.
--   Otherwise nil: a weaker piece, the piece worn, one ClassAllows refuses (the client's own red
--   line says so), a slot the groups leave out (trinkets, bags), a link the client has not
--   answered for, and never a bare item id, which scores a suffix version by its base stats.
-- No tooltip read inside a tooltip: usable is ClassAllows alone, and a weapon's speed is one the
-- driver already keeps from Build's reads; one not kept is the worn main hand's, as in Build.
-- driver, weights, opts: as Build's, for a spec; with no driver, the client's and the character's
-- own, and only on WoW: Forever. By Forever Leveling BiS when HERO weighs by it (opts.flb, as in
-- Build): its score decides, and a piece whose listed stats do not change says by how much of it.
-- Second return value: true when Forever Leveling BiS failed it, and the client's own call says
-- again by GoldCap's weights.
function GC.ForeverUpgrades.TooltipVerdict(link, driver, weights, opts)
  if driver == nil then
    local client = GC.HeroClient
    if not (client and client.TooltipVerdict) then return nil end
    return client.TooltipVerdict(link)
  end
  local itemID = itemIdOf(link)
  if not itemID then return nil end
  local equipLoc, classID, subclassID = driver.instant(itemID)
  local groups = { GROUP_OF[equipLoc], SECOND_OF[equipLoc] }
  if not groups[1] then return nil end
  if type(weights) ~= "table" or next(weights) == nil then return nil end
  local flb = type(opts) == "table" and opts.flb == true and type(driver.score) == "function"
  local level, class = tonumber(driver.level()) or 1, driver.classFile()
  local minLevel = driver.info(link)
  if minLevel == nil then return nil end
  if GC.ForeverUpgrades.ClassAllows(class, classID, subclassID, math.max(level, minLevel)) ~= true then return nil end
  local stats = driver.stats(link)
  if stats == nil then return nil end

  -- The piece worn in a slot it could go in says nothing: the stronger of two rings would read as
  -- an upgrade over the weaker, and a one-hander in the main hand as one over the off hand.
  local inGroup = {}
  for _, g in ipairs(groups) do inGroup[g] = true end
  local suffix, unique, bonus = GC.ForeverGear.Variant(link)
  for slot, g in pairs(GROUP_AT) do
    local other = inGroup[g] and driver.equipped(slot) or nil
    if other and itemIdOf(other) == itemID then
      local otherSuffix, otherUnique, otherBonus = GC.ForeverGear.Variant(other)
      if otherSuffix == suffix and otherUnique == unique and otherBonus == bonus then return nil end
    end
  end

  -- Speeds as kept: a weapon not read yet swings at the worn main hand's (newBench), and with the
  -- worn one's not kept neither counts. A worn 1.50 dagger kept (about 0.92) against REF_SPEED
  -- (1) would call an equal weapon an upgrade.
  local mine, theirs
  if not flb and C.ABILITY_EVERY[class] and type(driver.speed) == "function" and type(weights.DPS) == "number"
      and weights.DPS ~= 0 then
    local function kept(id)
      local v = id and driver.speed(id, false) or nil
      return type(v) == "number" and v > 0 and v or nil
    end
    local wornMain = itemIdOf(driver.equipped(16))
    mine, theirs = kept(itemID), kept(wornMain)
    if wornMain and not theirs then mine = nil end
  end

  local Score = GC.ForeverUpgrades.Score
  local style = type(opts) == "table" and opts.style or nil
  local model = not flb and type(opts) == "table" and opts.model or nil
  local bench = newBench(driver, weights, class, level, style, function() return theirs end, {}, model, flb,
    type(opts) == "table" and opts.role or nil)
  local best, goes = nil, false
  for _, g in ipairs(groups) do
    if bench.wanted(g, equipLoc, classID, subclassID) then
      goes = true
      local b = bench.base(g, equipLoc)
      if b then
        local score, parts, raw = bench.over(stats, g, equipLoc, g == "MAINHAND" and mine or nil, b, link, itemID)
        local gain = score ~= nil and bench.beats(score, b, raw) or nil
        if gain and (best == nil or gain > best.gain) then best = { gain = gain, group = g, base = b, parts = parts } end
      end
    end
  end
  if bench.flbGaveUp() then return nil, true end
  if not goes then return nil end
  local _, parts = Score(stats, weights)
  local picked = PICKED[weights] ~= nil
  if picked and next(parts) == nil then
    return { { kind = "verdict", tone = "dim", text = GC.L["Not an upgrade: none of the stats you picked"] } }
  end
  if not flb and next(parts) == nil then
    local name = type(driver.className) == "function" and driver.className() or class
    if type(name) ~= "string" then return nil end
    return { { kind = "verdict", tone = "dim",
      text = GC.L["Not an upgrade for your %s: nothing here you use"]:format(name) } }
  end
  if not best or minLevel > level + C.LEVEL_AHEAD then return nil end

  -- What changes, each loss in the client's red: with a model, first what the piece adds to the
  -- character's DPS (Build's `dps`, by the same bench) and what makes it in brackets, then the
  -- other stats; without one, every stat. In the brackets, for a main hand whose speed the figure
  -- counts (ABILITY_EVERY), the worn speed and the piece's when both were read and they differ:
  -- most of a rogue's slower dagger's figure is there (owner, 14.11: +1.9 DPS from -1 Agility and
  -- +0.9 DPS), red when the new speed costs DPS.
  local U = GC.ForeverUpgrades
  local function said(diffs, skip)
    local out = {}
    for _, part in ipairs(U.DiffParts(diffs)) do
      if not (skip and skip[part.token]) then out[#out + 1] = part.loss and lossRed(part.text) or part.text end
    end
    return table.concat(out, ", ")
  end
  local diff = U.Diff(best.parts, best.base.parts)
  local dps, counted = bench.dps(stats, best.group, equipLoc, best.group == "MAINHAND" and mine or nil, best.base)
  local what
  if dps then
    local figure, sign = U.DpsFigure(dps)
    what = GC.L["%s DPS"]:format(figure)
    if sign < 0 then what = lossRed(what) end
    local inside = said(counted)
    local swings = best.group == "MAINHAND" and C.ABILITY_EVERY[class] ~= nil
    if swings and mine and theirs and math.abs(mine - theirs) >= 0.05 then
      local swing = GC.L["Speed %s to %s"]:format(("%.2f"):format(theirs), ("%.2f"):format(mine))
      if U.DpsFactor(class, "MAINHAND", mine) < U.DpsFactor(class, "MAINHAND", theirs) then
        swing = lossRed(swing)
      end
      inside = inside ~= "" and inside .. ", " .. swing or swing
    end
    if inside ~= "" then what = GC.L["%s (%s)"]:format(what, inside) end
    local rest = said(diff, U.MODELLED)
    -- The stats the player picked lead: they are why it is an upgrade, the DPS what it costs or adds.
    if rest ~= "" then what = picked and rest .. ", " .. what or what .. ", " .. rest end
  else
    what = said(diff)
    if what == "" and flb then
      -- Forever Leveling BiS counts what the stats here leave out (crit, hit, a weapon's speed).
      what = GC.L["%s Forever Leveling BiS score"]:format(("%+.1f"):format(best.gain))
    elseif what == "" then
      -- Nothing changes but the swing: the same stats at a slower speed, both speeds kept (above).
      if not (mine and theirs and type(_G.SPEED) == "string" and _G.SPEED ~= "") then return nil end
      what = ("%+.2f %s"):format(mine - theirs, _G.SPEED)
    end
  end
  -- The worn piece by its own name, both hands' for a two-hander over a one-hander and what the
  -- off hand holds. One the client names nowhere yet goes by its slot's name, never as nothing.
  local names = {}
  local function name(worn, group)
    local text = worn and worn.link
    if type(text) ~= "string" then return end
    local n = text:match("%[(.-)%]")
    if not n then
      local _, full = driver.info(text)
      n = type(full) == "string" and full:match("%[(.-)%]") or nil
    end
    if not n then
      for _, g in ipairs(GC.ForeverUpgrades.GROUPS) do
        if g.key == group then n = _G[g.labelKey] or g.labelKey end
      end
    end
    names[#names + 1] = n
  end
  if best.group == "MAINHAND" and equipLoc == "INVTYPE_2HWEAPON" and not bench.twoHandWorn then
    name(bench.wornAt(16), "MAINHAND"); name(bench.wornAt(17), "OFFHAND")
  else
    name(best.base, best.group)
  end
  local text
  if #names == 2 then
    text = GC.L["Upgrade: %s over your %s"]:format(what, GC.L["%s and %s"]:format(names[1], names[2]))
  elseif #names == 1 then
    text = GC.L["Upgrade: %s over your %s"]:format(what, names[1])
  else
    text = GC.L["Upgrade: %s, nothing worn there"]:format(what)
  end
  local lines = { { kind = "verdict", tone = "good", text = text } }
  if minLevel > level then
    local n = minLevel - level
    lines[2] = { kind = "verdict", tone = "dim",
      text = n == 1 and GC.L["You can wear it next level"] or GC.L["You can wear it in %d levels"]:format(n) }
  end
  return lines
end

-- The HERO tab's shopping list: the player's Upgrades list in BUY (prefs.heroList), read and
-- changed here as plain data, so its rules live in one place. `lines` are the list's own ({ i, q,
-- ver, ... }), `bought` what this character bought on it ({ [itemID] = n }), `c` a candidate of
-- Build's. A line buys one version of its item at a time, `ver` the candidate's (nil, a lot from a
-- scan saved before versions, buys any): BUY never bids on another (Core/BuyLots.lua), and a line
-- with a version counts only what it bought, never what the bags hold (Core/BuyRun.lua). Each
-- answer is a new list; the lines handed in are left as they are.

-- The item's own line: one added beside it in BUY (another suffix, `id`, Core/AppRuns.lua's AddLines)
-- has its own count and cap there, and is left alone here.
local function lineOf(lines, itemID)
  for i, line in ipairs(lines or {}) do
    if line.i == itemID and not line.id then return line, i end
  end
  return nil, nil
end

local function boughtOf(bought, itemID)
  local n = type(bought) == "table" and tonumber(bought[itemID]) or nil
  return n and n > 0 and math.floor(n) or 0
end

-- Whether a line's versions take candidate version `version`: any, the same, or one of a list
-- (two lines of one item joined in BUY buy the versions of both: Core/AppRuns.lua's joinVer).
local function holds(ver, version)
  if ver == nil or ver == version then return true end
  if type(ver) ~= "string" or type(version) ~= "string" then return false end
  return ("," .. ver .. ","):find("," .. version .. ",", 1, true) ~= nil
end

local function copied(lines)
  local out = {}
  for i, line in ipairs(lines or {}) do
    local copy = {}
    for k, v in pairs(line) do copy[k] = v end
    out[i] = copy
  end
  return out
end

--- "listed" while the list still buys `c` (its item's line has need left, q over what was bought,
--- and takes c's version); "bought" once that line has none left and bought some; else nil.
function GC.ForeverUpgrades.ListState(lines, bought, c)
  local line = type(c) == "table" and lineOf(lines, c.itemID) or nil
  if not (line and holds(line.ver, c.version)) then return nil end
  local got = boughtOf(bought, c.itemID)
  if (tonumber(line.q) or 0) > got then return "listed" end
  return got > 0 and "bought" or nil
end

--- One more `c` on the list: a new line of one past what was bought; on a line with nothing left to
--- buy, one more of c's version alone; on one still buying c's version, one more of it; on one
--- buying another version, one of c's instead (one item, one version at a time). Answers the new
--- lines, and whether c joined pieces of its own version already wanted.
function GC.ForeverUpgrades.ListAdd(lines, bought, c)
  local out = copied(lines)
  local line = lineOf(out, c.itemID)
  local got = boughtOf(bought, c.itemID)
  if not line then
    out[#out + 1] = { i = c.itemID, q = got + 1, ver = c.version }
    return out, false
  end
  if (tonumber(line.q) or 0) > got and line.ver == c.version then
    line.q = line.q + 1
    return out, true
  end
  line.q, line.ver = got + 1, c.version
  return out, false
end

--- One `c` fewer: its line asks for one less, never less than was bought; a line left with nothing
--- bought and nothing to buy goes. A line that does not take c's version stays as it is.
function GC.ForeverUpgrades.ListRemove(lines, bought, c)
  local out = copied(lines)
  local line, at = lineOf(out, c.itemID)
  if not (line and holds(line.ver, c.version)) then return out end
  local got = boughtOf(bought, c.itemID)
  line.q = math.max(got, (tonumber(line.q) or 0) - 1)
  if line.q == 0 then table.remove(out, at) end
  return out
end

--- The cap BUY holds a piece's line to: its lot's price and 5% (copper), the player's own line cap
--- BUY ranks first (GC.Buy._SetLineCap).
function GC.ForeverUpgrades.LineCap(c)
  return math.floor((tonumber(c.unit) or 0) * 105 / 100)
end

-- After every saved scan (Core/ForeverScan.lua's _QueueUpgradesUpdate): one line, only when there
-- is something. r: the scan's own already-built result, when the caller has one -- the deferred
-- post-scan update builds once and hands the same result to this and to the window's own render,
-- rather than each building its own. A direct call (a test, /gc upgrades' own paths) with no r
-- still gets a correct count from its own Current().
--
-- `said` (the scan's session record) keeps the line from repeating while the count is unchanged.
-- The count is of slots: one whose strongest piece costs more than the gold carried counts too.
function GC.ForeverUpgrades.PrintCount(r, said)
  r = r or GC.ForeverUpgrades.Current()
  local n = r and type(r.slots) == "table" and #r.slots or 0
  if n > 0 then
    if said then
      if said.upgrades == n then return end
      said.upgrades = n
    end
    GC.Print(GC.L["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."]:format(n))
  end
end

-- The spec and role HERO weighs for, said in chat: the client's own name for the spec's tree (else
-- GoldCap's key for it), the role in the player's language, and why.
local function saySpec(spec)
  local words = GC.HeroSpec and GC.HeroSpec.ROLE_WORDS or {}
  local name, role = spec.name or spec.spec, GC.L[words[spec.role] or spec.role]
  if spec.source == "chosen" or spec.roleChosen then
    GC.Print(GC.L["Weighing gear for %s, as %s, your choice."]:format(name, role))
  elseif spec.source == "levelling" then
    GC.Print(GC.L["Weighing gear for %s, as %s: no talent points spent yet."]:format(name, role))
  else
    GC.Print(GC.L["Weighing gear for %s, as %s, from your talents."]:format(name, role))
  end
end

-- /gc weights spec [<spec> | auto] and /gc weights role [<role> | auto]: the player's own spec or role
-- for this character (Core/HeroSpec.lua's override, kept per character: HeroChar), "auto" back to
-- the talents. A spec by GoldCap's key or the client's name for its tree; a role by its key or its
-- word in the player's language. With nothing after it, says what HERO weighs for now.
local function slashSpec(client, prefs, class, verb, arg)
  local S = GC.HeroSpec
  local spec = client.Spec and client.Spec() or nil
  if not (S and spec) then return end
  if arg ~= "" then
    -- Kept per character: before the client says who this is, nothing is chosen, only said.
    local c = GC.ForeverUpgrades.HeroChar(prefs, spec.char, true)
    if not c then return saySpec(spec) end
    local auto = arg:lower() == "auto"
    if verb == "spec" then
      local key = not auto and S.SpecNamed(class, arg, spec.names) or nil
      if not auto and not key then
        local names = {}
        for i, t in ipairs(S.TREES[class] or {}) do names[#names + 1] = spec.names[i] or t.spec end
        GC.Print(GC.L["Unknown spec %s. Use one of: %s"]:format(arg, table.concat(names, ", ")))
        return
      end
      c.spec = key
    else
      local found = nil
      for _, r in ipairs(S.RolesOf(class)) do
        if not auto and (arg:lower() == r or arg:lower() == GC.L[S.ROLE_WORDS[r]]:lower()) then found = r end
      end
      if not auto and not found then
        local words = {}
        for _, r in ipairs(S.RolesOf(class)) do words[#words + 1] = GC.L[S.ROLE_WORDS[r]] end
        GC.Print(GC.L["Unknown role %s. Use one of: %s"]:format(arg, table.concat(words, ", ")))
        return
      end
      c.role = found
    end
    if client.Request then client.Request(verb) end
    spec = client.Spec() or spec
  end
  saySpec(spec)
end

-- /gc weights save <name>, use <name>, sets: the class's named sets (SaveSet, UseSet).
local function saySets(prefs, class)
  local names = GC.ForeverUpgrades.SetNames(prefs, class)
  if #names == 0 then
    GC.Print(GC.L["No saved weights yet. Save these with /gc weights save <name>"])
  else
    GC.Print(GC.L["Saved weights: %s"]:format(table.concat(names, ", ")))
  end
end

-- /gc weights only <TOKEN> ...: exactly these stats picked (Picks). A word that is no stat changes
-- nothing; with none named, the picks kept from before come back. True when something changed.
local function slashOnly(prefs, class, ctx, arg)
  local U = GC.ForeverUpgrades
  local w = {}
  for word in arg:gmatch("[^%s,+]+") do
    local token = word:upper()
    if not U.TOKENS[token] then
      GC.Print(GC.L["Unknown stat %s. Use one of: %s"]:format(word, table.concat(U.TOKEN_ORDER, ", ")))
      return false
    end
    w[token] = U.PICK_WEIGHTS[token]
  end
  if next(w) == nil then w = U.Picks(prefs, ctx) end
  if next(w) == nil then
    GC.Print(GC.L["Name the stats you want, for example /gc weights only STA SPI"])
    return false
  end
  -- Before the client names the character, the class's own table: the same weights, kept as typed ones.
  if not U.SetPicks(prefs, ctx, w, true) then U.SetWeights(prefs, class, ctx, w) end
  GC.Print(GC.L["HERO now looks for: %s"]:format(U.StatNames(w)))
  return true
end

-- /gc weights [<TOKEN> <number> ... | only <TOKEN> ... | reset | spec [<spec>] | role [<role>] | save <name> |
-- use <name> | sets]
-- The weights in force are the character's for its spec (WeightsCtx); a number typed, a reset or a
-- set used changes those alone.
function GC.ForeverUpgrades.SlashWeights(rest)
  local client = GC.HeroClient
  if not (client and client.ClassFile and client.Driver) then return end
  local prefs = GC.ForeverScan and GC.ForeverScan.Prefs and GC.ForeverScan.Prefs()
  local class = client.ClassFile()
  if not prefs or not class then return end
  rest = type(rest) == "string" and rest or ""
  local verb, arg = rest:match("^%s*(%S+)%s*(.-)%s*$")
  verb = verb and verb:lower() or ""
  if verb == "spec" or verb == "role" then return slashSpec(client, prefs, class, verb, arg) end
  -- The weights in force, those from the character as the panel shows them (EditWeights).
  local w = client.Weigh and client.Weigh() or nil
  local model, ctx = w and w.model or nil, w and w.ctx or nil
  if verb == "only" then
    if slashOnly(prefs, class, ctx, arg) and GC.Hero and GC.Hero.RefreshIfShown then
      GC.Hero.RefreshIfShown(true, "weights")
    end
    return
  end
  local weights = GC.ForeverUpgrades.EditWeights(prefs, class, model, ctx)
  if verb == "sets" and arg == "" then
    return saySets(prefs, class)
  elseif verb == "save" and arg ~= "" then
    GC.ForeverUpgrades.SaveSet(prefs, class, ctx, arg, weights)
    GC.Print(GC.L["Saved these weights as %s."]:format(arg))
    return
  elseif verb == "use" and arg ~= "" then
    local used, name = GC.ForeverUpgrades.UseSet(prefs, class, ctx, arg)
    if not used then
      GC.Print(GC.L["No saved weights named %s."]:format(arg))
      return saySets(prefs, class)
    end
    GC.Print(GC.L["Using your weights %s."]:format(name))
    weights = used
  elseif rest:lower() == "reset" then
    GC.ForeverUpgrades.SetWeights(prefs, class, ctx, nil)
    weights = GC.ForeverUpgrades.EditWeights(prefs, class, model, ctx)
  elseif rest ~= "" then
    local new, bad, reason = GC.ForeverUpgrades.ApplyWeights(weights, rest)
    if not new then
      if reason == "novalue" then
        GC.Print(GC.L["%s needs a number, for example /gc weights %s 1.5"]:format(bad, bad))
        return
      end
      GC.Print(GC.L["Unknown stat %s. Use one of: %s"]:format(bad,
        table.concat(GC.ForeverUpgrades.TOKEN_ORDER, ", ")))
      return
    end
    GC.ForeverUpgrades.SetWeights(prefs, class, ctx, new)
    weights = new
  end
  if next(weights) == nil then
    GC.Print(GC.L["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"])
  else
    GC.Print(GC.L["Stat weights: %s"]:format(GC.ForeverUpgrades.WeightsText(weights)))
  end
  if GC.Hero and GC.Hero.RefreshIfShown then GC.Hero.RefreshIfShown(true, "weights") end
end
