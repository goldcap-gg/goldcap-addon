local _, GC = ...

-- WoW: Forever's HERO tab: the best buys for the player's gold on one screen (the owner's
-- "variant 2", 06.12). Top to bottom: who looks (the class, its spec and the stat weights), the gold
-- toward a mount and the share of the gold the set may spend; the plate, which says what GoldCap's
-- set for that budget adds and costs and puts it on the Upgrades list; the strip, every slot as the
-- character sheet reads it with what it wears and a word under it; and the list, a row per slot
-- with something to buy or a piece in the bags to put on, ticked while the Upgrades list holds it.
-- The list is the player's Upgrades list in BUY (prefs.heroList), never a copy: what it holds is
-- what the ticks show, and a line no row holds is listed under the rows so the list hides nothing.
-- The stat weights, the gold toward a mount and a guide to the tab open over its right side. Only
-- GoldCap_Camelot.toc loads this file, and it adds its own rail entry as it loads (with its
-- tooltip), so retail's rail keeps its four tabs.
--
-- What it shows comes from Core/HeroView.lua, worked out from the engine's overview
-- (Services/HeroClient_Camelot.lua's Overview, Core/HeroEngine.lua's): this file only paints it and
-- writes the list. The live service weighs a few milliseconds a frame and hands each answer to
-- Render as it comes; a paint reads the overview once, and nothing here runs while the tab is
-- hidden. Every widget is made once and kept (the rows in a pool); nothing is cut: names, reasons
-- and words wrap and their row or card grows, buttons are as wide as their words.
--
-- A tab of the GoldCap window as Sold is (UI/SoldFrame.lua): Attach builds its container over the
-- same region, Show and Hide follow the rail, RefreshIfShown repaints it while it is on screen, and
-- a re-show writes every string again (docs/addon/AGENTS.md "Text"). It never bids and makes no
-- auction-house call: a tick writes a line of a BUY list, and BUY's own press buys. Its one client
-- action is Equip, the player's own click putting on a piece from the bags.
GC.Hero = GC.Hero or {}
local Hero = GC.Hero

-- The rail's fifth tab (UI/Theme.lua's RAIL_ORDER) and its icon in the Classic skin, an item icon
-- both clients have (UI/Kit/Textures.lua's T.CLASSIC.icons).
GC.Theme.RAIL_ORDER[#GC.Theme.RAIL_ORDER + 1] = { key = "hero", icon = "hero", label = "HERO" }
GC.Theme.CLASSIC.icons.hero = "Interface\\Icons\\INV_Sword_04"

local HD = {
  GAP = 10, SMALL = 6, TINY = 3,
  -- The header: the class's icon, the name and level, the spec line; the mount chip; the budget.
  WHO_ICON = 38, WHO_GAP = 10, HELP = 18, CARET = 12,
  CHIP_ICON = 30, CHIP_PAD = 4, CHIP_TEXT = 8, CHIP_RIGHT = 9, CHIP_BAR = 4, CHIP_TEXT_MIN = 86,
  SEG_H = 24, SEG_PAD = 2, SEG_GAP = 2, SEG_MIN = 34,
  -- The plate.
  PLATE_PX = 14, PLATE_PY = 9, PLATE_GAP = 14, BIG = 24, PRIMARY_H = 30, SECOND_H = 26, BTN_MIN = 120, MID_MIN = 110,
  BAR_H = 6,
  -- What the set changes in all, under the plate's columns: a stat's icon, the room between two
  -- changes and between two lines, and how many lines of them the plate gives.
  CHANGE_ICON = 14, CHANGE_GAP = 12, CHANGE_LINE_GAP = 3, CHANGE_LINES = 2,
  -- The strip: a slot's square, its badge under it.
  SLOT = 32, SLOT_MIN_GAP = 2, BADGE = 10, BADGE_GAP = 3, BADGE_H = 13, RING = 2,
  -- The list: its heading row, a row's least height, its columns.
  HEAD_H = 27, ROW_MIN = 42, ROW_PX = 10, ROW_PY = 5, COL_GAP = 8, CHECK = 22, BOX = 20, BOX_GLYPH = 13,
  SLOT_COL = 66, SLOT_COL_NARROW = 58, GAIN_COL = 46, PRICE_COL = 86, PRICE_COL_NARROW = 78,
  WORN_ICON = 22, NEW_ICON = 28, ARROW = 11, PIECE_GAP = 7, STAR_W = 16, STAR_H = 14, STAR_GAP = 4,
  -- An open slot's group: an option's least height, the foot's, the radio and its dot, the gold edge,
  -- how far the rest of the list fades, and a tag's padding (Best set, Your pick).
  OPTION_MIN = 38, DONE_H = 34, RADIO = 14, RADIO_RING = 1.5, RADIO_DOT = 6, EDGE_W = 3, RING_W = 1, FADE = 0.4,
  TAG_PAD = 7,
  EQUIP_H = 24, STALE_ICON = 22,
  -- The panels over the tab's right side.
  PANEL_W = 340, PANEL_W_NARROW = 318, PANEL_PAD = 12, PANEL_HEAD_H = 58, PANEL_FOOT_H = 48, PANEL_GUTTER = 22,
  -- The stats to pick: a chip's least height, its icon and tick, the room round its words.
  PICK_H = 28, PICK_ICON = 18, PICK_CHECK = 11, PICK_PAD = 7, PICK_GAP = 6, PICK_SEG = 32,
  BOX_W = 62, COST_W = 92, PANEL_ICON = 26, LINE_ICON = 22, BTN_H = 26, TREE_ICON = 24, TREE_H = 58,
  GUIDE_ICON = 30, GUIDE_COL = 44, GUIDE_PAD = 8, GUIDE_GLYPH = 22,
  -- The container at the default window (720 x 600) until the client has laid it out: 720 less
  -- the rail and the left margin (88) and the scrollbar's gutter (32), 600 less the title bar
  -- and its gap (36) and the bottom margin (12). UI/SniperFrame.lua passes that geometry to Attach.
  WIDTH = 600, HEIGHT = 552,
  -- A tab narrower than this (the window at its least, 640 wide, leaves 520) takes the narrow
  -- columns and panels.
  NARROW = 560,
  TYPE_S = 0.4, -- a typed weight weighs again once the typing stops this long
  -- The hover's card: its width at the window's scale, padding, the piece's icon and what is worn's,
  -- the gap between its parts; its gap from the window. A stat line's arrow and caret, and the room
  -- between two stat lines.
  CARD_W = 320, CARD_PAD = 12, CARD_ICON = 36, CARD_SMALL = 20, CARD_GAP = 8, TIP_GAP = 8,
  CARD_ARROW = 11, CARD_CARET = 9, CARD_LINE_GAP = 6,
  -- The service's answers are painted at most this often (seconds); the player's own clicks at once.
  PACE_S = 1,
}
Hero.C = HD

-- Every widget the tab owns, and what it last painted: fields on GC.Hero so the module's own spec
-- reads them without reaching into upvalues; nothing else reads them. rects: where the last paint
-- put each block and part, from the container's top left (x right, y down), for the layout spec.
local view = { rects = {} }
Hero._view = view
-- The result painted (r), when (now), the view worked out from it (vm), the panel open ("weights",
-- "mount" or nil), whether the guide is up (guide), the list read this paint (lines, bought), the
-- road to a mount, and roadDirty: the gold toward a mount is read again at the next paint (a Show,
-- the bags, the gold, gear or a riding cost moved), never on every paint: it walks the bags.
local state = { lines = {}, bought = {} }
Hero._state = state

local Theme, KP

-- The HERO profiler's hooks (a dev build's GoldCap/Dev/HeroProf.lua): what asked, and what the
-- paint and the bag walk cost; why each build ran is the live service's. Off in a release: one
-- field read.
GC.HeroProf = GC.HeroProf or { on = false }
local Prof = GC.HeroProf

-- Real WoW icons for what the panels count: items and spells both clients have.
local ICON = {
  carry = "Interface\\Icons\\INV_Misc_Coin_01", bags = "Interface\\Icons\\INV_Misc_Bag_08",
  mount = "Interface\\Icons\\Ability_Mount_RidingHorse", boots = "Interface\\Icons\\INV_Boots_05",
}
local STAT_ICON = {
  STR = "Interface\\Icons\\Spell_Nature_Strength", AGI = "Interface\\Icons\\Spell_Holy_BlessingOfAgility",
  STA = "Interface\\Icons\\Spell_Holy_WordFortitude", INT = "Interface\\Icons\\Spell_Holy_MagicalSentry",
  SPI = "Interface\\Icons\\Spell_Holy_DivineSpirit", ARMOR = "Interface\\Icons\\INV_Shield_06",
  DPS = "Interface\\Icons\\Ability_MeleeDamage", AP = "Interface\\Icons\\Ability_Warrior_BattleShout",
  SP = "Interface\\Icons\\Spell_Fire_FlameBolt", HEAL = "Interface\\Icons\\Spell_Holy_FlashHeal",
  RAP = "Interface\\Icons\\INV_Weapon_Bow_07", FERALAP = "Interface\\Icons\\Ability_Druid_CatForm",
  CRIT = "Interface\\Icons\\Ability_CriticalStrike", HIT = "Interface\\Icons\\Ability_Marksmanship",
  SPELLCRIT = "Interface\\Icons\\Spell_Fire_Fireball02", SPELLHIT = "Interface\\Icons\\Spell_Arcane_StarFire",
  MP5 = "Interface\\Icons\\Spell_Nature_ManaRegenTotem", DEF = "Interface\\Icons\\Ability_Defend",
  DODGE = "Interface\\Icons\\Ability_Rogue_Feint", PARRY = "Interface\\Icons\\Ability_Parry",
  BLOCK = "Interface\\Icons\\INV_Shield_05", BLOCKVALUE = "Interface\\Icons\\INV_Shield_04",
  HOLY = "Interface\\Icons\\Spell_Holy_HolySmite", FIRE = "Interface\\Icons\\Spell_Fire_FireBolt02",
  NATURE = "Interface\\Icons\\Spell_Nature_Lightning", FROST = "Interface\\Icons\\Spell_Frost_FrostBolt02",
  SHADOW = "Interface\\Icons\\Spell_Shadow_ShadowBolt", ARCANE = "Interface\\Icons\\Spell_Nature_StarFall",
}

-- @localised-keys: literals in these tables ARE GC.L keys, looked up where they are read. Each table
-- closes with a `}` on its own line.
-- What each stat buys a levelling character, under its name in the weights panel.
local STAT_HINT = {
  STR = "Attack power", AGI = "Attack power, crit and dodge", STA = "Health while you level",
  INT = "Mana and spell crit", SPI = "Health and mana back between fights", ARMOR = "Less damage from hits",
  AP = "From Equip lines", SP = "Spell damage and healing", DPS = "The weapon's damage per second",
  HEAL = "Healing done by your spells", RAP = "Ranged attack power from Equip lines",
  FERALAP = "Attack power in cat and bear forms", CRIT = "Chance to crit with melee and ranged attacks",
  HIT = "Chance to hit with melee and ranged attacks", SPELLCRIT = "Chance to crit with spells",
  SPELLHIT = "Chance to hit with spells", MP5 = "Mana every 5 seconds, even while casting",
  DEF = "Fewer hits and crits taken, more dodges, parries and blocks", DODGE = "Chance to dodge an attack",
  PARRY = "Chance to parry an attack", BLOCK = "Chance to block with a shield",
  BLOCKVALUE = "Damage a shield block stops", HOLY = "Damage of spells of this school only",
  FIRE = "Damage of spells of this school only", NATURE = "Damage of spells of this school only",
  FROST = "Damage of spells of this school only", SHADOW = "Damage of spells of this school only",
  ARCANE = "Damage of spells of this school only",
}
-- @localised-keys: what weapon DPS is to each class, weighed per hand (GC.ForeverUpgrades.HANDS),
-- under DPS in place of STAT_HINT's.
local HANDS_HINT = {
  ROGUE = "Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only",
  WARRIOR = "Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only",
  PALADIN = "Main hand, about 14 attack power",
  SHAMAN = "Main hand, about 14 attack power",
  HUNTER = "The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count",
  MAGE = "The wand's damage per second. A staff or dagger counts for its stats only",
  PRIEST = "The wand's damage per second. A staff or dagger counts for its stats only",
  WARLOCK = "The wand's damage per second. A staff or dagger counts for its stats only",
  DRUID = "Cat and bear forms do not use it, so it counts for nothing",
}

-- Text ------------------------------------------------------------------------------------

-- Writes a FontString so the client draws it: SetText with the text a string already holds is a
-- no-op, and a string under a parent hidden and shown again can come back undrawn (docs: "Text",
-- measured in game) -- so it is cleared first, and on a re-show also hidden and shown again.
local function put(fs, text)
  fs:SetText("")
  fs:SetText(text or "")
  if view.restamp then fs:Hide() end
  fs:Show()
end

-- A Theme.Button's label, written the same way, and the button as wide as its words.
local function label(button, text, minW)
  button:SetLabel(text)
  put(button.text, button.uppercase and GC.Util.Upper(text) or text)
  if button.FitLabels then button:FitLabels({ text }, minW or 0) end
end

-- A string's own width on one line, rounded up with a pixel spare, as Sold measures it.
local function widthOf(fs)
  return fs.GetUnboundedStringWidth and math.ceil(fs:GetUnboundedStringWidth() or 0) + 1 or 0
end

local function heightOf(fs)
  return fs.GetStringHeight and math.ceil(fs:GetStringHeight() or 0) or 0
end

-- A line that wraps inside `width`, at word breaks and, for a word longer than the line, anywhere;
-- the height is read after the text is written again at the new width (Sold's wrapTo).
local function wrapTo(fs, width)
  fs:SetWidth(math.max(1, width))
  fs:SetWordWrap(true)
  if fs.SetMaxLines then fs:SetMaxLines(0) end
  if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  fs:SetHeight(0)
  local text = fs:GetText()
  fs:SetText("")
  fs:SetText(text or "")
  return heightOf(fs)
end

-- One line, exactly as wide as its text: nothing to cut.
local function hug(fs)
  fs:SetWordWrap(false)
  if fs.SetMaxLines then fs:SetMaxLines(1) end
  local w = widthOf(fs)
  fs:SetWidth(math.max(1, w))
  return w
end

-- Words that wrap inside `room` when they are wider, else one line as wide as they are: the width
-- they take and their height.
local function fitTo(fs, room)
  local w = hug(fs)
  if w <= room then return w, heightOf(fs) end
  return room, wrapTo(fs, room)
end

local function setColor(fs, c)
  if fs and c then fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
end

local function coins(copper) return GC.Util.CoinText(math.max(0, math.floor(tonumber(copper) or 0))) end

-- Money without its copper (the budget line, the chip), or without its silver too (`gold`): the
-- line says how much, the list says what each piece costs to the copper.
local function coinsShort(copper, gold)
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  local unit = gold and copper >= 10000 and 10000 or (copper >= 100 and 100 or 1)
  return coins(math.floor(copper / unit) * unit)
end

-- One of the kit's glyphs (UI/Kit/Icons.lua) inside a line of text, `size` high, in `c`.
local function glyph(name, size, c)
  local icons = GC.Kit.Icons
  local l, r, t, b = Theme.IconCoords(name)
  local n = icons.size
  return ("|T%s:%d:%d:0:0:%d:%d:%d:%d:%d:%d:%d:%d:%d|t"):format(icons.file, size, size, n, n,
    math.floor(l * n + 0.5), math.floor(r * n + 0.5), math.floor(t * n + 0.5), math.floor(b * n + 0.5),
    math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end

-- Where the last paint put something, from the container's top left: the layout spec reads it.
local function record(name, x, y, w, h)
  view.rects[name] = { x = x, y = y, w = w, h = h }
end

-- `region` at `x`, `y` (down) from `parent`'s top left, `w` by `h` when given.
local function at(region, parent, x, y, w, h)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  if w and h then region:SetSize(w, h) elseif w then region:SetWidth(w) end
end

-- The client ------------------------------------------------------------------------------

local function prefs()
  return GC.ForeverScan and GC.ForeverScan.Prefs and GC.ForeverScan.Prefs() or nil
end

-- The class's name in the player's language and its file name ("ROGUE").
local function classOf()
  local ok, name, file = pcall(_G.UnitClass, "player")
  if ok and type(file) == "string" then return name or file, file end
  return nil, nil
end

local function levelOf()
  local ok, level = pcall(_G.UnitLevel, "player")
  return ok and tonumber(level) or nil
end

local function moneyOf()
  local ok, m = pcall(_G.GetMoney)
  return ok and tonumber(m) or 0
end

local function itemIcon(item)
  local api = _G.C_Item
  if not (item and api and api.GetItemIconByID) then return nil end
  local ok, file = pcall(api.GetItemIconByID, item)
  return ok and file or nil
end

local function itemIdOf(link)
  return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- A piece's name as the auction house lists it, its suffix included ("... of the Monkey"): read off
-- its link; the client's name for the item while the link has none.
local function nameOf(link, itemID)
  local name = type(link) == "string" and link:match("|h%[(.-)%]|h") or nil
  if (not name or name == "") and _G.C_Item and _G.C_Item.GetItemNameByID and itemID then
    local ok, n = pcall(_G.C_Item.GetItemNameByID, itemID)
    if ok and type(n) == "string" and n ~= "" then name = n end
  end
  return (name and name ~= "") and name or GC.L["Unknown item"]
end


-- Whether the client has `itemID`'s data (its quality with it): a piece's name and icon edge take
-- their colour from it. One it has not (never seen, or dropped from its cache since the engine read
-- it) is asked for (C_Item.RequestLoadItemDataByID, both games) once until it comes, and
-- GET_ITEM_INFO_RECEIVED paints it again (Hero.OnItemInfo), which forgets the ask once the item is
-- in: one the cache drops again later is asked for again; one that never comes is not asked over
-- and over. Not "no colour": a common piece is loaded and white. Without IsItemDataCachedByID, no
-- quality at all is the client's "not yet".
local function cached(itemID)
  local item = _G.C_Item
  if not (itemID and item) then return true end
  local ok, yes
  if type(item.IsItemDataCachedByID) == "function" then
    ok, yes = pcall(item.IsItemDataCachedByID, itemID)
  elseif type(item.GetItemQualityByID) == "function" then
    local okQ, q = pcall(item.GetItemQualityByID, itemID)
    ok, yes = okQ, q ~= nil
  else
    return true
  end
  return not ok or yes == true
end

local function loaded(itemID)
  if cached(itemID) then return true end
  local item = _G.C_Item
  view.asked = view.asked or {}
  if not view.asked[itemID] and type(item.RequestLoadItemDataByID) == "function" then
    view.asked[itemID] = true
    pcall(item.RequestLoadItemDataByID, itemID)
  end
  return false
end

-- A piece's colour by its quality, from the first that knows it: the quality HERO already holds
-- (its link's, GC.HeroView's `quality`), the session's memo (Theme.KnownQuality), the client's
-- cache (Theme.QualityColor asks it); and whether one did. Only when none does is the item asked
-- for (loaded) and its row painted again when it comes. What a link says goes into the memo, so
-- the icon's edge (KP.PaintIcon) and every later paint read it while the client has dropped the
-- item (owner's probe, 2026-12-06: three of four pieces HERO had just drawn were out of the cache).
local function pieceColour(itemID, q)
  if itemID and q then Theme.KnowQuality(itemID, q) end
  q = q or Theme.KnownQuality(itemID)
  if q == nil then
    local c = Theme.QualityColor(itemID)
    if c then return { c.r, c.g, c.b }, true end
    q = Theme.KnownQuality(itemID)
    if q == nil then return Theme.color.fg, loaded(itemID) end
  end
  local c = q >= 2 and Theme.QualityColor(q, true) or nil
  return c and { c.r, c.g, c.b } or Theme.color.fg, true
end

-- The paper doll's empty-slot art for a slot, by its name ("HeadSlot"), or nil.
local function slotArt(name)
  local api = _G.C_PaperDollInfo
  local call = (api and api.GetInventorySlotInfo) or _G.GetInventorySlotInfo
  if type(call) ~= "function" or not name then return nil end
  local ok, _, texture = pcall(call, name)
  return ok and texture or nil
end

-- What is worn in a slot, where the overview did not say (no scan yet: the strip still shows it).
local function wornLink(slot)
  local ok, link = pcall(_G.GetInventoryItemLink, "player", slot)
  return ok and type(link) == "string" and link or nil
end

-- GoldCap's pick marked as the auction house marks a favourite: its own star atlas (Forever's
-- Blizzard_AuctionHouseSharedTemplates.xml, AuctionHouseFavoriteButtonBaseTemplate) in its own
-- colours; the kit's star in gold on a client without that atlas.
local FAVORITE = "auctionhouse-icon-favorite"
local function paintStar(tex)
  local api = _G.C_Texture
  if not (api and api.GetAtlasInfo) or api.GetAtlasInfo(FAVORITE) then
    tex:SetAtlas(FAVORITE)
  else
    Theme.SetIcon(tex, "star", Theme.color.gold)
  end
end

-- The class's own icon (GetClassAtlas, the atlas Forever's character creation draws), or nil where
-- the client has no such atlas.
local function classAtlas(file)
  if not file then return nil end
  local get = _G.GetClassAtlas
  local atlas = type(get) == "function" and get(file:lower()) or ("classicon-" .. file:lower())
  local tex = _G.C_Texture
  if tex and tex.GetAtlasInfo and not tex.GetAtlasInfo(atlas) then return nil end
  return atlas
end

local function classColour(file)
  local rc = file and _G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[file] or nil
  return rc and { rc.r, rc.g, rc.b } or Theme.color.goldHi
end

local function ageWords(r, now)
  local stamp = tonumber(r.at)
  if not stamp then return nil end
  return GC.Util.FormatElapsedWords(math.max(0, (now or stamp) - stamp))
end

-- The gold toward a mount (GC.ForeverRoad.Snapshot), read at a paint once state.roadDirty says
-- something it counts moved, not on every paint: it walks the bags.
local function readRoad()
  if Prof.on then Prof.Push("bags") end
  state.road = GC.ForeverRoad and GC.ForeverRoad.Snapshot and GC.ForeverRoad.Snapshot() or nil
  if Prof.on then Prof.Pop() end
  state.roadDirty = false
end

-- The live service (Services/HeroClient_Camelot.lua), which weighs what the tab shows.
local function service() return GC.HeroClient end

local function current()
  local L = service()
  local r = L and L.Result and L.Result() or nil
  return r or { slots = {}, loading = 0, noScan = true }
end

local function shown()
  return view.container ~= nil and view.top ~= nil and view.container:IsVisible() == true
end

-- Whether the tab is on screen.
function Hero.IsShown() return shown() end

-- Tooltips -------------------------------------------------------------------------------------
--
-- A piece under the cursor (a row, its slot in the strip, an option of an open group) shows a
-- card of GoldCap's own beside the window, a frame in the window's look (paintCard, below): the
-- piece, what it adds and costs, what it replaces, each stat it changes and why it is there.
-- Holding Shift swaps it for the whole pair: the piece's own item tooltip and what is worn in its
-- slot beside it (fillPair), and letting go brings the card back, on MODIFIER_STATE_CHANGED while
-- the hover lasts. The pair are GoldCap's own tooltips made from GameTooltipTemplate, which, unlike
-- GameTooltip, does not carry supportsItemComparison: the game never compares them
-- (TooltipDataRules.FinalizeItemTooltip), so neither Shift nor the alwaysCompareItems setting
-- opens its comparison over the list (owner's screenshot, 06.12); neither is one of UI/Tooltip.lua's
-- carriers. Each is drawn once a hover and placed once (placeHover); only the client's item data
-- arriving fills one in again, in place. GameTooltip keeps the text tips (a reason, Equip in a fight).

-- What is under the cursor: { owner, row, full (the pair is up), waits (item ids the card waits
-- on) }, or nil.
local function hideHover()
  if view.card then view.card.frame:Hide() end
  if view.setCard then view.setCard.frame:Hide() end
  for _, key in ipairs({ "itemTip", "wornTip" }) do
    if view[key] then view[key]:Hide() end
  end
  view.hover = nil
  local keys = view.keys
  if keys then pcall(keys.UnregisterEvent, keys, "MODIFIER_STATE_CHANGED") end
end

local function hideTip()
  if GameTooltip then GameTooltip:Hide() end
  hideHover()
end

-- Whether the compare modifier is held (Shift unless the player bound it elsewhere), as
-- DisenchantFrame.lua's comparing asks it. The alwaysCompareItems setting is not read: the pair
-- comes only while the player holds the key.
local function comparing()
  local click = _G.IsModifiedClick
  return type(click) == "function" and click("COMPAREITEMS") == true
end

-- One of the hover's tooltips, made once: `name`, clamped to the screen. The piece's and the worn
-- one fill themselves from the client's item data (TooltipDataHandler's accessors), and
-- GameTooltipTemplate only marks such a tooltip to be built again when that data arrives
-- (GameTooltipDataMixin:OnEvent on TOOLTIP_DATA_UPDATE, RefreshDataNextUpdate); the build happens
-- in GameTooltip_OnUpdate, which GameTooltip itself runs and the template does not. They run it
-- too, so "Retrieving item information" fills in while they are up; no owner of theirs has an
-- UpdateTooltip, so it only does that. The card is the hover's own lines: Hero.OnItemInfo writes it
-- again.
local function tipFrame(key, name, data)
  if view[key] then return view[key] end
  local tip = CreateFrame("GameTooltip", name, UIParent, "GameTooltipTemplate")
  tip:SetClampedToScreen(true)
  if data and type(_G.GameTooltip_OnUpdate) == "function" then tip:SetScript("OnUpdate", _G.GameTooltip_OnUpdate) end
  view[key] = tip
  return tip
end

-- What is worn, under a label over its top edge saying so: SetInventoryItem clears every line
-- before it fills the tooltip, so a header line would not survive it. The game's own comparison
-- marks the worn piece the same way (ShoppingTooltipTemplate's CompareHeader, Forever's
-- GameTooltip.xml:111-127: the same atlas, face and colour, 30 px wider than its words); the
-- template keeps room above the tooltip for it on the screen (SharedTooltip_OnLoad's clamp insets).
local function wornFrame()
  if view.wornTip then return view.wornTip end
  local tip = tipFrame("wornTip", "GoldCapHeroWornTooltip", true)
  local head = CreateFrame("Frame", nil, tip)
  head:SetSize(100, 22)
  head:SetPoint("BOTTOMLEFT", tip, "TOPLEFT", 0, -1)
  local ground = head:CreateTexture(nil, "BACKGROUND")
  ground:SetAllPoints()
  ground:SetAtlas("tooltip-compare-label")
  local words = Theme.ClientFont(head:CreateFontString(nil, "ARTWORK", "GameTooltipText"))
  words:SetPoint("CENTER")
  local c = GC.Kit.Tokens.blizzard.tipTitle
  words:SetTextColor(c[1], c[2], c[3], 1)
  view.wornHead, view.wornWords = head, words
  return tip
end

-- A line of words for what `owner` is, wrapping, on the side of it the screen has room on; with a
-- title over them when given.
local function textTip(owner, text, title)
  if not GameTooltip then return end
  hideHover()
  GameTooltip:SetOwner(owner, Theme.TooltipAnchor(owner))
  if title then
    GameTooltip:SetText(GC.Util.ClientText(title), 1, 1, 1, 1, true)
    local m = GC.Kit.Tokens.blizzard.tipBody
    GameTooltip:AddLine(GC.Util.ClientText(text), m[1], m[2], m[3], true)
  else
    GameTooltip:SetText(GC.Util.ClientText(text), 1, 1, 1, 1, true)
  end
  GameTooltip:Show()
end

-- The card ---------------------------------------------------------------------------------------
--
-- What a hovered piece is, in a frame of the window's own look (the side panels' surface, the
-- kit's icon edge, chip and glyphs, the client's faces through Theme.Label, Theme.Num and
-- Theme.Heading): never a GameTooltip, so nothing but its own parts is on it. Top to bottom:
--   the piece    its icon in its quality's edge, its name in the quality's colour (two lines, a
--                smaller face where two do not hold it, never cut), and under it where it goes and
--                its kind, or for a weapon its kind and damage per second;
--   the figure   what it adds, large and green, its unit under it; on the right its price in coins
--                and under that a chip: "Best set" for the set's pick, "Over budget" over it;
--   replaces     what is worn there, its small icon and name, or an empty slot;
--   the stats    one a line: the client's name for it, what is worn and what it brings where the
--                client has both (C_Item.GetItemStats), and the change right-aligned with the kit's
--                arrow, green up or red down; a weapon's damage per second first, then the gains
--                by size, then the losses;
--   the foot     why it is in the list, and two hints: a click on the row for its other choices
--                (only a row that has any) and Shift for the whole tooltips.
-- Fixed width at the window's own scale, as tall as what it holds; TOOLTIP strata, no mouse.

-- A card's frame, `name`d: the window's own look over everything, no mouse.
local function cardFrame(name)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetFrameStrata("TOOLTIP")
  f:EnableMouse(false)
  f:SetClampedToScreen(true)
  f:Hide()
  local clientPanel = Theme.ClientPanel and Theme.ClientPanel(f)
  if clientPanel then
    clientPanel:SetAllPoints(f)
  else
    local ipc = Theme.color.panelHi or Theme.color.panel
    Theme.ShapeTexture(f, "BACKGROUND", "panel", { ipc[1], ipc[2], ipc[3], 1 }):SetAllPoints(f)
    local bevel = Theme.PanelBevel and Theme.PanelBevel(f, "panel", f)
    if not bevel then
      local ibc = Theme.color.border
      Theme.ShapeTexture(f, "BORDER", "panel", GC.Kit.Tokens.ink((ibc[4] or 0.06) * 2), true):SetAllPoints(f)
    end
  end
  return f
end

-- `n` thin rules of a card, between its parts.
local function cardRules(f, n)
  local hr, rules = Theme.color.border, {}
  for i = 1, n do
    rules[i] = f:CreateTexture(nil, "ARTWORK")
    rules[i]:SetColorTexture(hr[1], hr[2], hr[3], (hr[4] or 0.06) * 1.5)
  end
  return rules
end

-- The hovered piece's card and its parts, made once.
local function newCard()
  local f = cardFrame("GoldCapHeroCard")
  local c = { frame = f, stats = {}, rects = {} }
  c.icon = KP.NewIcon(f, HD.CARD_ICON)
  c.name = Theme.Semibold(f, 16)
  c.nameSmall = Theme.Semibold(f, 14)
  c.sub = Theme.Label(f, 12)
  setColor(c.sub, Theme.color.fgDim)
  -- The level a piece for later asks for, in the game's words and red, as its own tooltip says it.
  c.req = Theme.Label(f, 12)
  setColor(c.req, Theme.color.red)
  c.rules = cardRules(f, 3)
  c.big = Theme.Num(f, 26, true)
  setColor(c.big, Theme.color.green)
  c.unit = Theme.Label(f, 12)
  setColor(c.unit, Theme.color.fgDim)
  c.price = Theme.Num(f, 15)
  setColor(c.price, Theme.color.fg)
  c.chip = Theme.Chip(f)
  c.worn = KP.NewIcon(f, HD.CARD_SMALL)
  c.replaces = Theme.Label(f, 13)
  setColor(c.replaces, Theme.color.fgMuted)
  c.why = Theme.Label(f, 13)
  setColor(c.why, Theme.color.fgMuted)
  c.hints = { Theme.Label(f, 12), Theme.Label(f, 12) }
  for _, h in ipairs(c.hints) do setColor(h, Theme.color.fgDim) end
  return c
end

-- A stat line of the card: its name; what is worn, the kit's caret and what it brings; the kit's
-- arrow and the change.
local function statLine(c, i)
  local s = c.stats[i]
  if s then return s end
  local f = c.frame
  s = { name = Theme.Label(f, 13), was = Theme.Num(f, 12), now = Theme.Num(f, 12), change = Theme.Num(f, 13, true),
    caret = f:CreateTexture(nil, "ARTWORK"), arrow = f:CreateTexture(nil, "ARTWORK") }
  setColor(s.was, Theme.color.fgDim)
  s.caret:SetSize(HD.CARD_CARET, HD.CARD_CARET)
  Theme.SetIcon(s.caret, "caretRight", Theme.color.fgDim)
  s.arrow:SetSize(HD.CARD_ARROW, HD.CARD_ARROW)
  c.stats[i] = s
  return s
end

-- A number as a stat line writes it: whole where it is, else one decimal; a chance with its percent.
local function statNumber(v, percent)
  v = math.abs(tonumber(v) or 0)
  local unit = percent and "%" or ""
  if math.abs(v - math.floor(v + 0.5)) < 0.05 then return tostring(math.floor(v + 0.5)) .. unit end
  return ("%.1f"):format(v) .. unit
end

-- An item's stats as the client gives them (C_Item.GetItemStats), its chances in percent, or nil.
local function itemStats(link)
  local item = _G.C_Item
  local get = (item and item.GetItemStats) or _G.GetItemStats
  if type(get) ~= "function" or type(link) ~= "string" then return nil end
  local ok, stats = pcall(get, link)
  return ok and type(stats) == "table" and GC.ForeverUpgrades.InPercent(stats) or nil
end

-- The stats a piece changes over what is worn (GC.ForeverUpgrades.DiffParts: the client's names),
-- in the card's order: damage per second first, then the gains by size, then the losses.
local function statsInOrder(diffs)
  local parts = GC.ForeverUpgrades.DiffParts(diffs)
  table.sort(parts, function(a, b)
    if (a.token == "DPS") ~= (b.token == "DPS") then return a.token == "DPS" end
    if a.loss ~= b.loss then return not a.loss end
    local x, y = math.abs(a.value or 0), math.abs(b.value or 0)
    if x ~= y then return x > y end
    return (a.key or "") < (b.key or "")
  end)
  return parts
end

-- The stat lines of a card `c` from `y` down, placed by `place`, one for each of `list`: { name,
-- change (nil: the stat stays as it is), loss, was, now, percent }. In columns: the name on the left; what is
-- worn, the caret and what it brings, each number right-aligned in its own column; the arrow, and
-- the change right-aligned at the edge. A stat that stays has its one number, dim. Every line
-- centred on its first line's height, a little apart. Answers where the next part starts.
local function paintStats(c, list, y, place)
  local P, W, B = HD.CARD_PAD, HD.CARD_W, Theme.color
  local lines = {}
  local wasCol, nowCol, changeCol = 0, 0, 0
  for i, e in ipairs(list) do
    local s = statLine(c, i)
    local l = { s = s }
    put(s.name, e.name or "")
    setColor(s.name, e.change and B.fgMuted or B.fgDim)
    setColor(s.now, e.change and B.fgMuted or B.fgDim)
    if e.change then
      local colour = e.loss and B.red or B.green
      put(s.change, statNumber(e.change, e.percent))
      setColor(s.change, colour)
      Theme.SetIcon(s.arrow, e.loss and "arrowDown" or "arrowUp", colour)
      s.arrow:Show()
      l.change = hug(s.change)
      changeCol = math.max(changeCol, l.change)
    else
      s.change:Hide()
      s.arrow:Hide()
    end
    if e.was then
      put(s.was, statNumber(e.was, e.percent))
      l.was = hug(s.was)
      wasCol = math.max(wasCol, l.was)
    else
      s.was:Hide()
    end
    if e.now then
      put(s.now, statNumber(e.now, e.percent))
      l.now = hug(s.now)
      nowCol = math.max(nowCol, l.now)
    else
      s.now:Hide()
    end
    s.caret:SetShown(l.was ~= nil and l.now ~= nil)
    lines[i] = l
  end
  local n = #lines
  -- The columns, from the right edge: the changes, the arrow, what it brings, the caret, what is worn.
  local A, K = HD.CARD_ARROW, HD.CARD_CARET
  local arrowX = W - P - changeCol - 3 - A
  local nowRight = arrowX - 2 * HD.CARD_GAP
  local caretX = nowRight - nowCol - 4 - K
  local wasRight = caretX - 4
  local nameEnd = wasCol > 0 and wasRight - wasCol or nowCol > 0 and nowRight - nowCol or arrowX
  local nameRoom = math.max(1, nameEnd - HD.CARD_GAP - P)
  for i, l in ipairs(lines) do
    local s = l.s
    local key = "stat" .. i .. "."
    hug(s.name)
    local nameOne = heightOf(s.name)
    local nw, nh = fitTo(s.name, nameRoom)
    local numH = heightOf(l.change and s.change or s.now)
    local tall = math.max(nameOne, numH, A)
    local function mid(h) return y + math.floor((tall - h) / 2) end
    place(s.name, key .. "name", P, mid(nameOne), nw, nh)
    if l.change then
      place(s.change, key .. "change", W - P - l.change, mid(numH), l.change, numH)
      place(s.arrow, key .. "arrow", arrowX, mid(A), A, A)
    end
    if l.was then
      local wh = heightOf(s.was)
      place(s.was, key .. "was", wasRight - l.was, mid(wh), l.was, wh)
      place(s.caret, key .. "caret", caretX, mid(K), K, K)
    end
    if l.now then
      local mh = heightOf(s.now)
      place(s.now, key .. "now", nowRight - l.now, mid(mh), l.now, mh)
    end
    y = y + math.max(tall, mid(nameOne) - y + nh) + HD.CARD_LINE_GAP
  end
  for i = n + 1, #c.stats do
    local s = c.stats[i]
    for _, part in ipairs({ s.name, s.was, s.caret, s.now, s.arrow, s.change }) do part:Hide() end
  end
  return n > 0 and y + HD.CARD_GAP - HD.CARD_LINE_GAP or y
end

-- A stat's icon inside a line of text, `size` high, its own black edge cut off; "" without one.
local function statIcon(token, size)
  local file = STAT_ICON[token]
  return file and ("|T%s:%d:%d:0:0:64:64:5:59:5:59|t "):format(file, size, size) or ""
end

-- The set's card, made once: the plate's hover. Its words, every stat of everything worn (now, with
-- the set on, the change), and what the numbers are.
local function newSetCard()
  local f = cardFrame("GoldCapHeroSetCard")
  local c = { frame = f, stats = {}, rects = {}, rules = cardRules(f, 2) }
  c.title = Theme.Semibold(f, 16)
  setColor(c.title, Theme.color.fg)
  c.sub, c.foot = Theme.Label(f, 12), Theme.Label(f, 12)
  setColor(c.sub, Theme.color.fgDim)
  setColor(c.foot, Theme.color.fgDim)
  return c
end

-- The set's card filled from the plate's stats (GC.HeroView.SetStats) and laid out, as tall as they are.
local function paintSetCard(c, stats)
  local f, P, W = c.frame, HD.CARD_PAD, HD.CARD_W
  local inner, y = W - 2 * P, P
  c.rects = {}
  local function place(region, name, x, top, w, h)
    at(region, f, x, top)
    c.rects[name] = { x = x, y = top, w = w, h = h }
  end
  local function words(fs, name, text, gap)
    put(fs, text)
    local h = wrapTo(fs, inner)
    place(fs, name, P, y, inner, h)
    y = y + h + gap
  end
  local function rule(i)
    place(c.rules[i], "rule" .. i, P, y, inner, 1)
    c.rules[i]:SetSize(inner, 1)
    y = y + 1 + HD.CARD_GAP
  end
  words(c.title, "title", GC.L["All your gear"], 2)
  words(c.sub, "sub", GC.L["Each stat now and with the set on"], HD.CARD_GAP)
  rule(1)
  local list = {}
  for i, s in ipairs(stats) do
    local moved = s.change ~= 0
    list[i] = { name = statIcon(s.token, HD.CHANGE_ICON) .. (s.name or ""), change = moved and s.change or nil,
      loss = s.loss, was = moved and s.now or nil, now = s.after, percent = s.percent }
  end
  y = paintStats(c, list, y, place)
  rule(2)
  words(c.foot, "foot", GC.L["What the gear itself gives, without talents and buffs."], 0)
  f:SetSize(W, y + P - 1)
end

-- The card filled for `row` and laid out, as tall as its parts; the items it still waits on (an id
-- the client has no name or quality for yet), asked for.
local function paintCard(c, row)
  local f, P, W = c.frame, HD.CARD_PAD, HD.CARD_W
  local o = row.offer
  local link, id = o.link or o.itemString, o.itemID
  local waits = {}
  c.rects = {}
  local function place(region, name, x, y, w, h)
    at(region, f, x, y)
    c.rects[name] = { x = x, y = y, w = w, h = h }
  end
  local inner = W - 2 * P

  -- The piece: its icon, its name (two lines, a smaller face before a third), where and what.
  local nameColour, known = pieceColour(id, row.quality)
  KP.PaintIcon(c.icon, id, itemIcon(id))
  place(c.icon.edge, "icon", P, P, HD.CARD_ICON, HD.CARD_ICON)
  local name = nameOf(link, id)
  if not known or (name == GC.L["Unknown item"] and not loaded(id)) then waits[id] = true end
  local nx = P + HD.CARD_ICON + HD.CARD_GAP
  local nw = W - nx - P
  local nameFs, other = c.name, c.nameSmall
  put(c.name, name)
  hug(c.name)
  local oneH = heightOf(c.name)
  local nh = wrapTo(c.name, nw)
  if nh > 2 * oneH + 1 then
    nameFs, other = c.nameSmall, c.name
    put(c.nameSmall, name)
    nh = wrapTo(c.nameSmall, nw)
  end
  other:Hide()
  setColor(nameFs, nameColour)
  place(nameFs, "name", nx, P, nw, nh)
  local item = _G.C_Item
  local okI, _, _, subType, equipLoc, _, classID = pcall(item and item.GetItemInfoInstant or error, link)
  local kindWords
  if okI then
    local dps = classID == 2 and tonumber((itemStats(link) or {}).ITEM_MOD_DAMAGE_PER_SECOND_SHORT) or nil
    if dps then
      kindWords = ("%s · %s"):format(subType or "", GC.L["%s DPS"]:format(("%.1f"):format(dps)))
    else
      local where = _G[equipLoc or ""]
      kindWords = where and subType and subType ~= "" and ("%s · %s"):format(where, subType) or where or subType
    end
  end
  local sh = 0
  if kindWords and kindWords ~= "" then
    put(c.sub, kindWords)
    sh = wrapTo(c.sub, nw)
    place(c.sub, "sub", nx, P + nh + 2, nw, sh)
  else
    c.sub:Hide()
  end
  local reqH = 0
  local later = row.kind ~= "bag" and tonumber(o.later) or nil
  if later then
    local words = type(_G.ITEM_MIN_LEVEL) == "string" and _G.ITEM_MIN_LEVEL or GC.L["Level %d"]
    put(c.req, words:format(later))
    reqH = wrapTo(c.req, nw)
    place(c.req, "req", nx, P + nh + 2 + (sh > 0 and sh + 2 or 0), nw, reqH)
  else
    c.req:Hide()
  end
  local textH = nh + (sh > 0 and 2 + sh or 0) + (reqH > 0 and 2 + reqH or 0)
  local y = P + math.max(HD.CARD_ICON, textH) + HD.CARD_GAP

  -- The figure, and the price with its chip.
  local function rule(i)
    place(c.rules[i], "rule" .. i, P, y, inner, 1)
    c.rules[i]:SetSize(inner, 1)
    c.rules[i]:Show()
    y = y + 1 + HD.CARD_GAP
  end
  rule(1)
  local kind = ((state.vm or {}).figure or {}).kind
  put(c.big, GC.HeroView.FigureText(row.figure or 0, kind))
  put(c.unit, GC.HeroView.FigureUnit(kind))
  local rightW = 0
  local priceH, chipH = 0, 0
  if row.kind ~= "bag" and o.price then
    put(c.price, coins(o.price))
    rightW = hug(c.price)
    priceH = heightOf(c.price)
  else
    c.price:Hide()
  end
  local chipWord, chipColour
  if row.star then
    chipWord, chipColour = GC.L["Best set"], Theme.color.goldHi
  elseif row.over then
    chipWord, chipColour = GC.L["Over budget"], Theme.color.amber
  end
  if chipWord then
    c.chip:SetLabel(chipWord, chipColour)
    put(c.chip.text, chipWord)
    c.chip.text:SetWordWrap(false)
    local cw = math.ceil((c.chip.text.GetUnboundedStringWidth and c.chip.text:GetUnboundedStringWidth()
      or c.chip.text:GetStringWidth() or 0)) + 14
    c.chip:SetWidth(cw)
    c.chip:Show()
    rightW = math.max(rightW, cw)
    chipH = c.chip:GetHeight() or 20
  else
    c.chip:Hide()
  end
  local leftW = math.max(1, inner - rightW - HD.CARD_GAP)
  local bw, bh = fitTo(c.big, leftW)
  place(c.big, "big", P, y, bw, bh)
  local uw, uh = fitTo(c.unit, leftW)
  place(c.unit, "unit", P, y + bh + 1, uw, uh)
  if priceH > 0 then place(c.price, "price", W - P - hug(c.price), y, hug(c.price), priceH) end
  if chipWord then
    local cw = c.chip:GetWidth()
    place(c.chip, "chip", W - P - cw, y + priceH + (priceH > 0 and 3 or 0), cw, chipH)
  end
  y = y + math.max(bh + 1 + uh, priceH + (priceH > 0 and chipH > 0 and 3 or 0) + chipH) + HD.CARD_GAP

  -- What it replaces.
  rule(2)
  local wornID = itemIdOf(row.worn)
  local textX = P
  if row.worn then
    local _, wornKnown = pieceColour(wornID, row.wornQuality)
    KP.PaintIcon(c.worn, wornID, itemIcon(wornID))
    KP.DimIcon(c.worn, 0.8)
    place(c.worn.edge, "wornIcon", P, y, HD.CARD_SMALL, HD.CARD_SMALL)
    textX = P + HD.CARD_SMALL + HD.CARD_GAP
    local wornName = nameOf(row.worn, wornID)
    if wornID and (not wornKnown or (wornName == GC.L["Unknown item"] and not loaded(wornID))) then
      waits[wornID] = true
    end
    put(c.replaces, GC.L["Replaces %s"]:format(wornName))
  else
    KP.HideIcon(c.worn)
    put(c.replaces, GC.L["Empty slot"])
  end
  local rh = wrapTo(c.replaces, W - P - textX)
  local lineH = math.max(rh, row.worn and HD.CARD_SMALL or 0)
  place(c.replaces, "replaces", textX, y + math.floor((lineH - rh) / 2), W - P - textX, rh)
  y = y + lineH + HD.CARD_GAP

  -- The stats: what is worn and what it brings, where something is worn and the client's numbers add
  -- up to the change (a pair of rings, both hands, a suffix the link does not carry: the engine's
  -- diff is the truth). Over an empty slot the change says it all.
  -- With weights of the player's own, the stats that count first and then all the rest it changes.
  local newStats, wornStats = itemStats(link), row.worn and itemStats(row.worn) or nil
  local list = {}
  local client = GC.HeroClient
  local parts = GC.HeroView.CardStats(row, (state.vm or {}).figure, client and client.Driver and client.Driver() or nil)
    or statsInOrder(o.diffs)
  for i, part in ipairs(parts) do
    local was, now = wornStats and tonumber(wornStats[part.key]), newStats and tonumber(newStats[part.key])
    local both = newStats ~= nil and wornStats ~= nil and (was ~= nil or now ~= nil)
      and math.abs((now or 0) - (was or 0) - (tonumber(part.value) or 0)) < 0.05
    list[i] = { name = part.name, change = part.value, loss = part.loss, was = both and (was or 0) or nil,
      now = both and (now or 0) or nil, percent = part.percent }
  end
  y = paintStats(c, list, y, place)

  -- The foot: why, and what the player can do.
  rule(3)
  local why = GC.HeroView.WhyText(row)
  if why then
    put(c.why, why)
    local wh = wrapTo(c.why, inner)
    place(c.why, "why", P, y, inner, wh)
    y = y + wh + HD.CARD_GAP
  else
    c.why:Hide()
  end
  local hints = {}
  if row.kind == "offer" and (row.others or 0) > 0 then hints[#hints + 1] = GC.L["Click the row for other choices"] end
  hints[#hints + 1] = GC.L["Shift: full tooltips"]
  for i, fs in ipairs(c.hints) do
    if hints[i] then
      put(fs, hints[i])
      local hh = wrapTo(fs, inner)
      place(fs, "hint" .. i, P, y, inner, hh)
      y = y + hh + 1
    else
      fs:Hide()
    end
  end
  f:SetSize(W, y + P - 1)
  return waits
end

-- The pair under Shift: the piece in its own item tooltip, and what is worn in its slot beside it
-- (the client's own call, as its equipment flyout makes it: Forever's
-- Camelot/EquipmentFlyout.lua:389), none for an empty slot. GoldCap's lines stay on the card: a
-- data refresh builds an item tooltip again from the client's data and would drop them.
local function fillPair(owner, row)
  local tips = {}
  local o = row.offer
  local link = o and (o.link or o.itemString)
  if link then
    local tip = tipFrame("itemTip", "GoldCapHeroItemTooltip", true)
    tip:SetOwner(owner, "ANCHOR_NONE")
    tip:SetHyperlink(link)
    tips[#tips + 1] = tip
  end
  if row.worn and type(row.slot) == "number" then
    local tip = wornFrame()
    tip:SetOwner(owner, "ANCHOR_NONE")
    view.wornWords:SetText(GC.L["You wear"])
    view.wornHead:SetWidth(view.wornWords:GetStringWidth() + 30)
    tip:SetInventoryItem("player", row.slot)
    tips[#tips + 1] = tip
  end
  return tips
end

-- A frame's edge in screen pixels (its own scale), or nil where the client has no geometry for it.
local function px(f, edge)
  local get = f and f["Get" .. edge]
  local v = type(get) == "function" and get(f) or nil
  if type(v) ~= "number" then return nil end
  local scale = f.GetEffectiveScale and f:GetEffectiveScale() or 1
  return v * (type(scale) == "number" and scale or 1)
end

-- `tips` (nearest the window first) placed for `owner` by GC.HeroView.Place's rule, measured as
-- they are now filled: outside the window, beside the row, tops level, the second beside the first
-- or under it; over the window only from its left and clear of the row and the piece column. The
-- client clamps them to the screen. Where a frame has no geometry yet, right of the window.
local function placeHover(owner, tips)
  local window = view.container and view.container:GetParent()
  local ui = UIParent
  local uiScale = ui and ui.GetEffectiveScale and ui:GetEffectiveScale() or 1
  local g = { screen = px(ui, "Right"), left = px(window, "Left"), right = px(window, "Right"), top = px(owner, "Top"),
    bottom = px(owner, "Bottom"), widths = {}, heights = {}, gap = HD.TIP_GAP }
  local list, cols = view.list, view.list and view.list.cols
  local listLeft = list and px(list.frame, "Left")
  g.main = listLeft and cols and listLeft + cols.mainX * ((list.frame.GetEffectiveScale and list.frame:GetEffectiveScale()) or 1)
    or g.left
  for i, tip in ipairs(tips) do
    tip:ClearAllPoints()
    g.widths[i], g.heights[i] = px(tip, "Width") or 0, px(tip, "Height") or 0
  end
  local first, second = tips[1], tips[2]
  if not first then return end
  local mode, top = "fallback", nil
  if g.screen and g.left and g.right and g.top and g.bottom and g.main then mode, top = GC.HeroView.Place(g) end
  -- Offsets are in the frame's own scale (the card follows the window's).
  local own = first.GetEffectiveScale and first:GetEffectiveScale() or uiScale
  if type(own) ~= "number" or own <= 0 then own = uiScale end
  local function onScreen(point, x, y) first:SetPoint(point, ui, "BOTTOMLEFT", x / own, y / own) end
  local gap = HD.TIP_GAP
  if mode == "right" or mode == "stackRight" then
    onScreen("TOPLEFT", g.right + gap, g.top)
  elseif mode == "left" or mode == "stackLeft" then
    onScreen("TOPRIGHT", g.left - gap, g.top)
  elseif mode == "over" then
    onScreen("TOPRIGHT", g.main - gap, top)
  else
    first:SetPoint("TOPLEFT", window, "TOPRIGHT", gap, 0)
  end
  if not second then return end
  if mode == "left" then
    second:SetPoint("TOPRIGHT", first, "TOPLEFT", 0, 0)
  elseif mode == "stackRight" then
    second:SetPoint("TOPLEFT", first, "BOTTOMLEFT", 0, 0)
  elseif mode == "stackLeft" or mode == "over" then
    second:SetPoint("TOPRIGHT", first, "BOTTOMRIGHT", 0, 0)
  else
    second:SetPoint("TOPLEFT", first, "TOPRIGHT", 0, 0)
  end
end

-- A card's frame at the window's own scale (Theme.SetScale), wherever it stands.
local function windowScale(f)
  local window = view.container:GetParent()
  local ws = window and window.GetEffectiveScale and window:GetEffectiveScale()
  local us = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
  if f.SetScale and type(ws) == "number" and type(us) == "number" and us > 0 then f:SetScale(ws / us) end
end

-- The hover drawn as it is now: the pair while Shift is held, else the card; placed once.
local function drawHover()
  local h = view.hover
  if not h then return end
  if view.card then view.card.frame:Hide() end
  for _, key in ipairs({ "itemTip", "wornTip" }) do
    if view[key] then view[key]:Hide() end
  end
  h.full, h.waits = comparing(), nil
  local tips
  if h.row.kind == "worn" then
    tips = fillPair(h.owner, { worn = h.row.worn, slot = h.row.slot })
  elseif h.full then
    tips = fillPair(h.owner, h.row)
  else
    view.card = view.card or newCard()
    local f = view.card.frame
    windowScale(f)
    h.waits = paintCard(view.card, h.row)
    f:Show()
    tips = { f }
  end
  placeHover(h.owner, tips)
end

-- `row` (a piece: an offer, a bag piece, an option; or { kind = "worn", worn, slot } for a slot of
-- the strip with nothing to buy) under the cursor, from `owner`.
local function hoverPiece(owner, row)
  if GameTooltip and GameTooltip.GetOwner and GameTooltip:GetOwner() == owner then GameTooltip:Hide() end
  hideHover()
  if not (row and view.container and (row.offer or row.kind == "worn")) then return end
  view.hover = { owner = owner, row = row }
  if not view.keys then
    view.keys = CreateFrame("Frame")
    view.keys:SetScript("OnEvent", function()
      local h = view.hover
      if h and h.row.kind ~= "worn" and comparing() ~= h.full then drawHover() end
    end)
  end
  pcall(view.keys.RegisterEvent, view.keys, "MODIFIER_STATE_CHANGED")
  drawHover()
end

-- The plate under the cursor: the set's card, every stat of everything worn. Nothing while the plate
-- has no stats to show (GC.HeroView.SetStats).
local function hoverSet(owner)
  hideHover()
  local pl = state.vm and state.vm.plate
  if not (pl and pl.stats) then return end
  view.hover = { owner = owner, row = { kind = "set" } }
  view.setCard = view.setCard or newSetCard()
  local f = view.setCard.frame
  windowScale(f)
  paintSetCard(view.setCard, pl.stats)
  f:Show()
  placeHover(owner, { f })
end

-- The card again, in place, once the client has an item it waited on: only while the same hover
-- still shows the card.
local function refillCard(itemID)
  local h = view.hover
  local card = view.card
  if not (h and not h.full and h.waits and h.waits[itemID] and card and card.frame:IsShown()) then return end
  h.waits = paintCard(card, h.row)
end

local paint -- forward: the whole tab from the last result (below)

-- The list -----------------------------------------------------------------------------------

-- The player's Upgrades list (prefs.heroList) while it is still one of their own made in the game,
-- or nil: one deleted in BUY, or a code a site's list holds, is not the tab's to write.
local function heroRun()
  local p = prefs()
  local run = p and p.heroList and GC.AppRuns and GC.AppRuns.Get(p.heroList) or nil
  return type(run) == "table" and run.origin == "game" and run or nil
end

-- ...or a new one, remembered there.
local function ensureRun()
  local run = heroRun()
  if run or not (GC.AppRuns and GC.AppRuns.NewList) then return run end
  run = GC.AppRuns.NewList(GC.L["Upgrades"], {})
  local p = prefs()
  if run and p then p.heroList = run.code end
  return run
end

-- What this character bought on list `code` (UI/BuyFrame.lua's GC.Buy.BoughtOn), { [itemID] = n }.
local function boughtOn(code)
  local B = GC.Buy
  return code and B and B.BoughtOn and B.BoughtOn(code) or {}
end

-- The list and what was bought on it, read once a paint.
local function readList()
  local run = heroRun()
  state.lines = run and run.lines or {}
  state.bought = boughtOn(run and run.code)
end

-- `piece` (GC.HeroView.Piece: an offer as the list writes it) on the list
-- (GC.ForeverUpgrades.ListAdd). The line keeps what was bought on it (GC.AppRuns.SetLines'
-- keepBought) and is capped at the lot's price and 5%, or at the cap a piece of its version already
-- wanted had when higher.
local function listAdd(piece)
  local U, run = GC.ForeverUpgrades, ensureRun()
  if not (run and piece) then return end
  local lines, joined = U.ListAdd(run.lines, boughtOn(run.code), piece)
  if not GC.AppRuns.SetLines(run.code, lines, true) then return end
  local B = GC.Buy
  if B and B._SetLineCap then
    local own = GC.db and type(GC.db.runLineCaps) == "table" and GC.db.runLineCaps[run.code] or nil
    local had = joined and type(own) == "table" and tonumber(own[piece.itemID]) or nil
    B._SetLineCap(run.code, piece.itemID, math.max(U.LineCap(piece), had or 0))
  end
  GC.AppRuns.SetArchived(run.code, false)
end

-- `piece` off the list `times` times (GC.ForeverUpgrades.ListRemove): its line asks for fewer,
-- never below what was bought.
local function listRemove(piece, times)
  local run = heroRun()
  if not (run and piece) then return end
  local U, bought, lines = GC.ForeverUpgrades, boughtOn(run.code), run.lines
  for _ = 1, times or 1 do lines = U.ListRemove(lines, bought, piece) end
  GC.AppRuns.SetLines(run.code, lines, true)
end

-- The slot's own row (its offer or bag piece), open or shut, from the last paint; or nil.
local function slotRow(slot)
  return state.vm and state.vm.bySlot and state.vm.bySlot[slot] or nil
end

-- The slot each piece the player put on the list by hand is for, { [slot] = itemString }: a list
-- line says no slot, and a ring or a one-hander can be the choice of either of its pair
-- (GC.HeroView.Build's opts.chosen). Kept beside the Upgrades list (GoldCapDB.forever).
local function chosenSlots()
  local p = prefs()
  if p then
    if type(p.heroChosen) ~= "table" then p.heroChosen = {} end
    return p.heroChosen
  end
  state.chosen = state.chosen or {}
  return state.chosen
end

-- A row's box: its piece on the list, or off it.
local function toggleRow(row)
  if not (row and row.piece) then return end
  if row.ticked then
    listRemove(row.piece, 1)
    chosenSlots()[row.slot] = nil
  else
    listAdd(row.piece)
    chosenSlots()[row.slot] = row.offer and row.offer.itemString or nil
  end
  paint()
end

-- An option's radio: the slot holds one piece on the list, so an empty one takes the slot's piece
-- off first (GoldCap's pick or another) and puts its own on; the filled one takes the slot off the
-- list. A ring or a one-hander comes off one unit, the other finger or hand keeping its own.
local function pickOption(data)
  if not (data and data.piece) then return end
  if data.ticked then
    listRemove(data.piece, 1)
    chosenSlots()[data.slot] = nil
  else
    local holder = slotRow(data.slot)
    if holder and holder.ticked and holder.piece then listRemove(holder.piece, 1) end
    listAdd(data.piece)
    chosenSlots()[data.slot] = data.offer and data.offer.itemString or nil
  end
  paint()
end

-- A slot opened as its group in its row's place, or shut again; one at a time, so opening another
-- moves it. Opening brings the whole group into sight (layoutList).
local function toggleOpen(slot)
  if state.open == slot then slot = nil end
  state.open = slot
  state.scrollGroup = slot ~= nil
  paint()
end

-- GoldCap's set on the list: each pick the list lacks and has not bought. The tab stays: the
-- player looks it over, takes off what they do not want, and opens BUY.
local function addSet()
  local vm = state.vm
  if not vm then return end
  local U = GC.ForeverUpgrades
  -- Each slot's pick once (GC.HeroView's setPick), never over a piece the player chose for it.
  for _, row in ipairs(vm.slotRows) do
    local p = row.setPick
    if p and not row.ticked and U.ListState(state.lines, state.bought, p.piece) ~= "bought" then
      listAdd(p.piece)
      readList()
    end
  end
  paint()
end

-- BUY, on the list.
local function openBuy()
  local run = heroRun()
  if not run then return end
  if GC.Buy and GC.Buy.SelectRun then GC.Buy.SelectRun(run.code) end
  if GC.Sniper and GC.Sniper.ShowView then GC.Sniper.ShowView("buy") end
end

-- What the list still buys, whatever slot it is for: how many pieces, and what they cost, a piece a
-- row holds at its lot's price and any other at the most BUY pays for it (its line cap,
-- GC.db.runLineCaps).
local function listTotals()
  local vm = state.vm or { rows = {}, stale = {} }
  local n, cost = 0, 0
  for _, row in ipairs(vm.rows) do
    if row.ticked then n, cost = n + 1, cost + (tonumber(row.piece and row.piece.unit) or 0) end
  end
  local run = heroRun()
  local caps = run and GC.db and type(GC.db.runLineCaps) == "table" and GC.db.runLineCaps[run.code] or nil
  for _, line in ipairs(vm.stale) do
    n = n + line.left
    cost = cost + line.left * (type(caps) == "table" and tonumber(caps[line.itemID]) or 0)
  end
  return n, cost
end

-- The share ---------------------------------------------------------------------------------------

-- The share of the gold carried GoldCap's set may spend (GC.ForeverUpgrades.Share, prefs.heroShare;
-- Discord, 2026-11-30): each of SHARES, lowest first, a segment of the budget switch. Choosing one
-- weighs the set again at once. 100 is saved as no choice at all.
local function shareOf() return GC.ForeverUpgrades.Share(prefs()) end

local function chooseShare(pct)
  local p = prefs()
  if not p then return end
  p.heroShare = pct ~= 100 and pct or nil
  Hero.RefreshIfShown(true, "share")
end

local function sharesLowFirst()
  local out = {}
  for _, pct in ipairs(GC.ForeverUpgrades.SHARES) do out[#out + 1] = pct end
  table.sort(out)
  return out
end

-- The header ------------------------------------------------------------------------------------

-- Who looks (the class's icon in its colour's frame, its name and level, its spec and the points
-- per tree, "Choose stats" and "?"), and at the right the gold toward a mount, a chip that opens its
-- panel, and the budget: the share of the gold the set may spend, and what that comes to.
local function createTop(container)
  local t = {}
  t.classEdge = container:CreateTexture(nil, "BORDER")
  t.classEdge:SetSize(HD.WHO_ICON, HD.WHO_ICON)
  t.classIcon = container:CreateTexture(nil, "ARTWORK")
  t.classIcon:SetPoint("TOPLEFT", t.classEdge, "TOPLEFT", 1, -1)
  t.classIcon:SetPoint("BOTTOMRIGHT", t.classEdge, "BOTTOMRIGHT", -1, 1)
  t.name = Theme.Label(container, 15)
  setColor(t.name, Theme.color.fgMuted)
  t.spec = Theme.Label(container, 12)
  setColor(t.spec, Theme.color.fgMuted)
  -- "Choose stats", or the stats the player picked, with the kit's caret after it: a quiet plate the
  -- whole words click.
  t.weights = KP.plate(container, nil, "badge")
  t.weights.text = Theme.Label(t.weights, 12)
  t.weights.text:SetPoint("LEFT", t.weights, "LEFT", 0, 0)
  setColor(t.weights.text, Theme.color.goldHi)
  t.weights:SetScript("OnClick", function() Hero.TogglePanel("weights") end)
  t.help = Theme.Button(container, "ghost", "badge")
  t.help:SetScript("OnClick", function() Hero.ToggleGuide() end)
  t.help:HookScript("OnEnter", function(self) textTip(self, GC.L["How HERO works"]) end)
  t.help:HookScript("OnLeave", hideTip)
  -- The mount chip: a quiet plate (the engine's wash under the cursor), its fill under it, the
  -- gold carried and in the bags of the riding cost, and a bar of the two.
  local m = { frame = KP.plate(container, Theme.color.border, "plaque") }
  local ph = Theme.color.panelHi or Theme.color.panel
  Theme.ShapeTexture(m.frame, "BACKGROUND", "control", { ph[1], ph[2], ph[3], 1 }):SetAllPoints(m.frame)
  m.icon = KP.NewIcon(m.frame, HD.CHIP_ICON)
  m.icon.edge:SetPoint("LEFT", m.frame, "LEFT", HD.CHIP_PAD, 0)
  m.label = Theme.Num(m.frame, 9, true)
  m.label:SetJustifyH("LEFT")
  setColor(m.label, Theme.color.fgDim)
  m.value = Theme.Num(m.frame, 12, true)
  m.value:SetJustifyH("LEFT")
  setColor(m.value, Theme.color.fg)
  m.bar = CreateFrame("Frame", nil, m.frame)
  Theme.SlicedTexture(m.bar, "BACKGROUND", Theme.MEDIA .. "bar.png", GC.Kit.Tokens.ink(0.09), 2):SetAllPoints()
  local gold = Theme.color.gold
  m.bar.gold = Theme.SlicedTexture(m.bar, "ARTWORK", Theme.MEDIA .. "bar.png", gold, 2)
  m.bar.gold:SetPoint("TOPLEFT")
  m.bar.gold:SetPoint("BOTTOMLEFT")
  m.bar.bags = Theme.SlicedTexture(m.bar, "ARTWORK", Theme.MEDIA .. "bar.png", { gold[1], gold[2], gold[3], 0.4 }, 2)
  m.bar.bags:SetPoint("TOPLEFT", m.bar.gold, "TOPRIGHT")
  m.bar.bags:SetPoint("BOTTOMLEFT", m.bar.gold, "BOTTOMRIGHT")
  m.frame:SetScript("OnClick", function() Hero.TogglePanel("mount") end)
  t.mount = m
  -- The budget: a segment per share in a sunken track, the one in force filled gold, and under it
  -- what it comes to of the gold carried.
  t.budget = CreateFrame("Frame", nil, container)
  KP.sunkenTrack(t.budget)
  t.shares = {}
  for i, pct in ipairs(sharesLowFirst()) do
    local b = Theme.Button(t.budget, "segment", "badge")
    if b.SetGlow then b:SetGlow(false) end
    b:SetHeight(HD.SEG_H)
    b.pct = pct
    b:SetScript("OnClick", function(self) chooseShare(self.pct) end)
    t.shares[i] = b
  end
  t.upto = Theme.Label(container, 11)
  setColor(t.upto, Theme.color.fgDim)
  return t
end

-- The chip's words, at full length or without the silver (`short`): its width and height.
local function paintChip(m, short)
  local road = state.road
  local have = road and (road.money or 0) + (road.bags or 0) or moneyOf()
  local cost = road and tonumber(road.cost) or nil
  KP.PaintIcon(m.icon, nil, ICON.mount)
  put(m.label, GC.Util.Upper(GC.L["Mount at 40"]))
  local haveText = short and coinsShort(have, true) or coinsShort(have)
  put(m.value, cost and cost > 0 and GC.L["%s of %s"]:format(haveText, coinsShort(cost, true)) or haveText)
  local textW = math.max(hug(m.label), hug(m.value), HD.CHIP_TEXT_MIN)
  local textX = HD.CHIP_PAD + HD.CHIP_ICON + HD.CHIP_TEXT
  local textH = heightOf(m.label) + 2 + heightOf(m.value) + 3 + HD.CHIP_BAR
  local h = math.max(HD.CHIP_ICON + 2 * HD.CHIP_PAD, textH + 2 * HD.CHIP_PAD)
  local top = math.floor((h - textH) / 2)
  at(m.label, m.frame, textX, top)
  at(m.value, m.frame, textX, top + heightOf(m.label) + 2)
  at(m.bar, m.frame, textX, top + textH - HD.CHIP_BAR, textW, HD.CHIP_BAR)
  local share = cost and cost > 0 and math.min(1, (road and road.money or moneyOf()) / cost) or 0
  local bagShare = cost and cost > 0 and math.min(1 - share, (road and road.bags or 0) / cost) or 0
  m.bar.gold:SetWidth(math.max(1, textW * share))
  m.bar.gold:SetShown(share > 0)
  m.bar.bags:SetWidth(math.max(1, textW * bagShare))
  m.bar.bags:SetShown(bagShare > 0)
  local gold = Theme.color.gold
  local ring = state.panel == "mount" and { gold[1], gold[2], gold[3], 0.6 } or Theme.color.border
  m.frame.ring:SetVertexColor(ring[1], ring[2], ring[3], ring[4] or 1)
  local w = textX + textW + HD.CHIP_RIGHT
  m.frame:SetSize(w, h)
  return w, h
end

-- The budget switch and the line under it: their width and height.
local function paintBudget(vm)
  local t = view.top
  local now = shareOf()
  local x = HD.SEG_PAD
  for _, b in ipairs(t.shares) do
    label(b, b.pct == 100 and GC.L["All"] or ("%d%%"):format(b.pct), HD.SEG_MIN)
    b:SetVariant(b.pct == now and "primary" or "segment")
    at(b, t.budget, x, HD.SEG_PAD)
    x = x + (b:GetWidth() or HD.SEG_MIN) + HD.SEG_GAP
  end
  local trackW, trackH = x - HD.SEG_GAP + HD.SEG_PAD, HD.SEG_H + 2 * HD.SEG_PAD
  t.budget:SetSize(trackW, trackH)
  local money = vm.money or moneyOf()
  local budget = vm.budget or GC.ForeverUpgrades.Budget(money, now) or money
  put(t.upto, GC.L["up to %s of %s"]:format(GC.Util.Colored(Theme.color.fg, coinsShort(budget)), coinsShort(money)))
  local uptoW = hug(t.upto)
  return math.max(trackW, uptoW), trackH + HD.TINY + heightOf(t.upto), trackW, uptoW
end

-- Where the character's weights and picks are kept (GC.ForeverUpgrades.WeightsCtx), whoever weighed the
-- answer on screen: Forever Leveling BiS's carries the spec, not the context.
local function weightsCtx()
  local r = state.r or {}
  return r.weightsCtx or GC.ForeverUpgrades.WeightsCtx(r.heroSpec)
end

-- The words that open the weights panel: "Choose stats", or while the player's picks are in force
-- how many they are, or (`names`) which.
local function linkWords(names)
  local U = GC.ForeverUpgrades
  local picks = U.PicksInForce(prefs(), weightsCtx())
  local words = GC.L["Choose stats"]
  if picks then
    local n = 0
    for _ in pairs(picks) do n = n + 1 end
    words = GC.L["Your stats: %s"]:format(names and U.StatNames(picks) or n)
  end
  return words .. " " .. glyph("caretRight", HD.CARET, Theme.color.goldHi), picks ~= nil
end

-- The header at `width`. Its right side keeps the budget and the mount chip; the left side what is
-- left: on one line each while they fit, the chip's silver and the points per tree dropped where
-- they do not (measured, in the player's language), the words wrapping after that. Answers its
-- height.
local function layoutTop(vm, r, width)
  local t = view.top
  local className, file = classOf()
  local colour = classColour(file)
  local atlas = classAtlas(file)
  if atlas then
    t.classIcon:SetAtlas(atlas)
    t.classEdge:SetColorTexture(colour[1], colour[2], colour[3], 1)
  end
  t.classIcon:SetShown(atlas ~= nil)
  t.classEdge:SetShown(atlas ~= nil)
  local level = levelOf()
  local who = className and GC.Util.Colored(colour, className) or ""
  put(t.name, level and GC.L["%s · level %d"]:format(who, level) or who)
  local words, picked = linkWords(false)
  put(t.weights.text, words)
  label(t.help, "?", 0)
  t.help:SetSize(HD.HELP, HD.HELP)
  t.help:SetVariant(state.guide and "active" or "ghost")
  local budgetW, budgetH, trackW = paintBudget(vm)
  local textX = atlas and HD.WHO_ICON + HD.WHO_GAP or 0
  local function need(short)
    local spec = GC.HeroView.SpecLine(r.heroSpec, short)
    if spec then put(t.spec, spec) else t.spec:Hide() end
    local chipW, chipH = paintChip(t.mount, short)
    local line2 = (spec and hug(t.spec) + HD.SMALL or 0) + hug(t.weights.text) + HD.SMALL + HD.HELP
    return textX + math.max(hug(t.name), line2) + HD.GAP + chipW + HD.GAP + budgetW, chipW, chipH
  end
  local want, chipW, chipH = need(false)
  local short = want > width
  if short then _, chipW, chipH = need(true) end
  t.short = short
  local room = math.max(1, width - budgetW - HD.GAP - chipW - HD.GAP - textX)
  -- The words: the name, then the spec, "Choose stats" and "?" on one line while they fit. The picked
  -- stats by name where the line has the room, else by their number.
  local nameW, nameH = fitTo(t.name, room)
  local specW, specH = 0, 0
  if t.spec:IsShown() then specW, specH = fitTo(t.spec, room) end
  if picked then
    put(t.weights.text, (linkWords(true)))
    if (specW > 0 and specW + HD.SMALL or 0) + hug(t.weights.text) + HD.SMALL + HD.HELP > room then
      put(t.weights.text, words)
    end
  end
  local linkW, linkH = hug(t.weights.text), heightOf(t.weights.text)
  t.weights:SetSize(linkW, math.max(linkH, HD.HELP))
  local beside = specW == 0 or specW + HD.SMALL + linkW + HD.SMALL + HD.HELP <= room
  local line2H = math.max(linkH, HD.HELP)
  local textH = nameH + 2 + (beside and math.max(specH, line2H) or specH + 2 + line2H)
  local band = math.max(atlas and HD.WHO_ICON or 0, textH, chipH, budgetH)
  local top = math.floor((band - textH) / 2)
  at(t.classEdge, view.container, 0, math.floor((band - HD.WHO_ICON) / 2))
  record("top.icon", 0, math.floor((band - HD.WHO_ICON) / 2), atlas and HD.WHO_ICON or 0, HD.WHO_ICON)
  at(t.name, view.container, textX, top)
  record("top.name", textX, top, nameW, nameH)
  local y2 = top + nameH + 2
  local x2 = textX
  if t.spec:IsShown() then
    at(t.spec, view.container, textX, y2 + (beside and math.floor((line2H - specH) / 2) or 0))
    record("top.spec", textX, y2, specW, specH)
    if beside then x2 = textX + specW + HD.SMALL else y2 = y2 + specH + 2 end
  end
  local linkY = y2 + math.floor((line2H - math.max(linkH, HD.HELP)) / 2)
  at(t.weights, view.container, x2, linkY)
  record("top.weights", x2, linkY, linkW, math.max(linkH, HD.HELP))
  at(t.help, view.container, x2 + linkW + HD.SMALL, y2 + math.floor((line2H - HD.HELP) / 2))
  record("top.help", x2 + linkW + HD.SMALL, y2, HD.HELP, HD.HELP)
  -- The right side: the budget at the edge, the chip before it.
  local bx = width - budgetW
  at(t.budget, view.container, width - trackW, math.floor((band - budgetH) / 2))
  record("top.budget", width - trackW, math.floor((band - budgetH) / 2), trackW, HD.SEG_H + 2 * HD.SEG_PAD)
  local uptoW = hug(t.upto)
  local uptoY = math.floor((band - budgetH) / 2) + HD.SEG_H + 2 * HD.SEG_PAD + HD.TINY
  at(t.upto, view.container, width - uptoW, uptoY)
  record("top.upto", width - uptoW, uptoY, uptoW, heightOf(t.upto))
  local cx = bx - HD.GAP - chipW
  at(t.mount.frame, view.container, cx, math.floor((band - chipH) / 2))
  record("top.chip", cx, math.floor((band - chipH) / 2), chipW, chipH)
  record("top", 0, 0, width, band)
  return band
end

-- The plate ---------------------------------------------------------------------------------------

-- The engine's set for the budget, in a gold frame: what it adds (in the figure), the character's
-- DPS before and after with the DPS model, how many pieces and what they cost, how many of them the
-- BUY list holds and what those cost, what is left of the budget; "Add N to BUY list" (its picks
-- the list lacks) and "Open BUY". Under them what the set changes in all, stat by stat (layoutChanges);
-- the cursor on the plate shows every stat of everything worn (hoverSet).
local function createPlate(container)
  local gold = Theme.color.gold
  local p = { frame = Theme.Card(container, { gold[1], gold[2], gold[3], 0.07 }, { gold[1], gold[2], gold[3], 0.55 }) }
  local f = p.frame
  f:EnableMouse(true)
  p.label = Theme.Num(f, 9, true)
  p.label:SetJustifyH("LEFT")
  setColor(p.label, Theme.color.goldHi)
  p.big = Theme.Heading(f, HD.BIG)
  p.big:SetJustifyH("LEFT")
  setColor(p.big, Theme.color.green)
  p.your = Theme.Label(f, 12)
  setColor(p.your, Theme.color.fgMuted)
  p.rule = f:CreateTexture(nil, "ARTWORK")
  p.rule:SetColorTexture(gold[1], gold[2], gold[3], 0.25)
  p.count = Theme.Label(f, 12)
  setColor(p.count, Theme.color.fgMuted)
  p.left = Theme.Label(f, 12)
  p.held = Theme.Label(f, 12)
  setColor(p.held, Theme.color.fgMuted)
  setColor(p.left, Theme.color.fgMuted)
  p.changes = {}
  p.changeRule = f:CreateTexture(nil, "ARTWORK")
  p.changeRule:SetColorTexture(gold[1], gold[2], gold[3], 0.25)
  p.more = Theme.Label(f, 12)
  setColor(p.more, Theme.color.fgDim)
  f:SetScript("OnEnter", hoverSet)
  f:SetScript("OnLeave", hideHover)
  p.note = Theme.Label(f, 11)
  setColor(p.note, Theme.color.amber)
  p.add = Theme.Button(f, "primary", "plaque")
  p.add:SetHeight(HD.PRIMARY_H)
  p.add:SetScript("OnClick", function() addSet() end)
  p.open = Theme.Button(f, "ghost", "plaque")
  p.open:SetHeight(HD.SECOND_H)
  p.open:SetScript("OnClick", function() openBuy() end)
  return p
end

-- What the set changes in all (`stats`, GC.HeroView.SetStats), under the plate's columns at `top`
-- of the plate, `y` its place in the tab: each stat that moves after its own icon, as many to a line
-- as fit `inner`, none broken, a loss in red. CHANGE_LINES lines at most, then how many more there
-- are: the plate's hover has them all. picks: the stats the plate's figure says already
-- (GC.HeroView.PlatePicks), not said twice. Answers the room it took, 0 with nothing to say.
local function layoutChanges(p, stats, inner, y, top, picks)
  local diffs = {}
  for _, s in ipairs(stats or {}) do diffs[s.key] = s.change ~= 0 and s.change or nil end
  for _, pick in ipairs(picks or {}) do
    if pick.key then diffs[pick.key] = nil end
  end
  local parts = GC.ForeverUpgrades.DiffParts(diffs)
  local gap, spots, x, line = HD.CHANGE_GAP, {}, 0, 1
  for i, part in ipairs(parts) do
    local fs = p.changes[i] or Theme.Label(p.frame, 12)
    p.changes[i] = fs
    put(fs, statIcon(part.token, HD.CHANGE_ICON)
      .. GC.Util.Colored(part.loss and Theme.color.red or Theme.color.green, part.text))
    local w = hug(fs)
    if x > 0 and x + w > inner then line, x = line + 1, 0 end
    if line > HD.CHANGE_LINES then break end
    spots[i] = { fs = fs, name = "plate.change" .. i, x = x, line = line, w = w }
    x = x + w + gap
  end
  local n = #spots
  if n < #parts then
    -- The last ones give way to the count until it fits after them.
    local w
    repeat
      put(p.more, #parts - n == 1 and GC.L["1 more stat"] or GC.L["%d more stats"]:format(#parts - n))
      w = hug(p.more)
      local last = spots[n]
      local after = last.line == HD.CHANGE_LINES and last.x + last.w + gap or 0
      if after + w <= inner then
        spots[n + 1] = { fs = p.more, name = "plate.more", x = after, line = HD.CHANGE_LINES, w = w }
        break
      end
      spots[n], n = nil, n - 1
    until n == 0
  else
    p.more:Hide()
  end
  for i = n + 1, #p.changes do p.changes[i]:Hide() end
  p.changeRule:SetShown(n > 0)
  if n == 0 then return 0 end
  local lineH = 0
  for _, s in ipairs(spots) do lineH = math.max(lineH, heightOf(s.fs)) end
  at(p.changeRule, p.frame, HD.PLATE_PX, top + HD.SMALL, inner, 1)
  local first = top + 2 * HD.SMALL + 1
  for _, s in ipairs(spots) do
    local sy = first + (s.line - 1) * (lineH + HD.CHANGE_LINE_GAP)
    at(s.fs, p.frame, HD.PLATE_PX + s.x, sy)
    record(s.name, HD.PLATE_PX + s.x, y + sy, s.w, lineH)
  end
  local lines = spots[#spots].line
  return 2 * HD.SMALL + 1 + lines * lineH + (lines - 1) * HD.CHANGE_LINE_GAP
end

-- What the set adds, the plate's figure: with picked stats those stats themselves ("+27 Stamina, +24
-- Spirit", one the set loses in red), else its points or DPS. The heading face draws the client's own
-- words only where it has them (as an open slot's head does): the points stand in where it does not.
local function gainWords(kind, pl)
  if not pl.picks or (Theme.FONT_LABEL == nil and not Theme.ClientFonts()) then
    return GC.HeroView.FigureWords(kind, pl.gain)
  end
  local out = {}
  for i, pick in ipairs(pl.picks) do
    out[i] = pick.loss and GC.Util.Colored(Theme.color.red, pick.text) or pick.text
  end
  return table.concat(out, ", "), true
end

-- The plate at `y`, `width` wide: three columns, the words in the first two wrapping where the tab
-- is narrow, what the set changes and the notes under them across the width. Answers its height.
local function layoutPlate(vm, width, y)
  local p, f = view.plate, view.plate.frame
  local pl = vm.plate
  put(p.label, GC.Util.Upper(pl.yours and GC.L["Your set"] or GC.L["Best set for your gold"]))
  local inner = width - 2 * HD.PLATE_PX
  -- The buttons, as wide as the wider of their words.
  if pl.nothing then
    p.add:Hide()
  else
    p.add:Show()
    if pl.missing > 0 then
      p.add:SetVariant("primary")
      label(p.add, GC.L["Add %d to BUY list"]:format(pl.missing), HD.BTN_MIN)
      p.add:Enable()
    else
      p.add:SetVariant("active")
      label(p.add, glyph("check", 14, Theme.color.green) .. " " .. GC.L["On your BUY list"], HD.BTN_MIN)
      p.add:Disable()
    end
  end
  label(p.open, GC.L["Open BUY"], HD.BTN_MIN)
  local n = listTotals()
  if n > 0 then p.open:Enable() else p.open:Disable() end
  local btnW = math.max(p.add:IsShown() and p.add:GetWidth() or 0, p.open:GetWidth() or 0)
  p.add:SetWidth(btnW)
  p.open:SetWidth(btnW)
  local btnH = (p.add:IsShown() and HD.PRIMARY_H + HD.SMALL or 0) + HD.SECOND_H
  -- The first column: the label, the gain, the DPS before and after.
  local kind = vm.figure.kind
  local saidPicks = false
  if pl.nothing then
    p.big:Hide()
    local share = vm.share or shareOf()
    put(p.your, share < 100 and GC.L["Nothing on the auction house fits %d%% of your gold yet."]:format(share)
      or GC.L["Nothing on the auction house fits the gold you carry yet."])
  else
    local gain, picks = gainWords(kind, pl)
    saidPicks = picks == true
    put(p.big, gain)
    if pl.now and pl.pct then
      local now, after = ("%.1f"):format(pl.now), ("%.1f"):format(pl.after)
      -- Weights of the player's own may cost DPS: the set says so.
      put(p.your, pl.pct < 0 and GC.L["Your DPS %s → %s (-%d%%)"]:format(now, after, -pl.pct)
        or GC.L["Your DPS %s → %s (+%d%%)"]:format(now, after, pl.pct))
    else
      p.your:Hide()
    end
  end
  local mid = not pl.nothing
  local leftMax = inner - btnW - HD.PLATE_GAP - (mid and (2 * HD.PLATE_GAP + 1 + HD.MID_MIN) or 0)
  local labelW, labelH = fitTo(p.label, leftMax)
  local bigW, bigH = 0, 0
  if p.big:IsShown() then
    hug(p.big)
    local line = heightOf(p.big)
    bigW, bigH = fitTo(p.big, leftMax)
    -- The picked stats by name take two lines at most: past that the points, and the names under them.
    if saidPicks and bigH > 2 * line + 1 then
      saidPicks = false
      put(p.big, GC.HeroView.FigureWords(kind, pl.gain))
      bigW, bigH = fitTo(p.big, leftMax)
    end
  end
  local yourW, yourH = 0, 0
  if p.your:IsShown() then yourW, yourH = fitTo(p.your, leftMax) end
  local leftW = math.max(labelW, bigW, yourW)
  local leftH = labelH + (bigH > 0 and 1 + bigH or 0) + (yourH > 0 and 2 + yourH or 0)
  -- The middle: how many pieces for what, how many of them the list holds for what (what the
  -- player has chosen to spend: owner, 06.12), and what is left.
  local midW, midH = 0, 0
  p.rule:SetShown(mid)
  if mid then
    put(p.count, (pl.count == 1 and GC.L["One upgrade for %s"]:format(GC.Util.Colored(Theme.color.fg, coins(pl.cost)))
      or GC.L["%d upgrades for %s"]:format(pl.count, GC.Util.Colored(Theme.color.fg, coins(pl.cost)))))
    if pl.left < 0 then
      put(p.left, GC.L["%s over the budget"]:format(coins(-pl.left)))
      setColor(p.left, Theme.color.amber)
    else
      put(p.left, GC.L["%s left of the budget"]:format(coins(pl.left)))
      setColor(p.left, Theme.color.fgMuted)
    end
    midW = inner - leftW - btnW - 3 * HD.PLATE_GAP - 1
    midH = wrapTo(p.count, midW) + 5 + wrapTo(p.left, midW)
    -- The slots the list already holds a piece for, GoldCap's or the player's, and what they cost;
    -- all of them: the line above already says what.
    local held = pl.held or 0
    if held > 0 then
      local spent = GC.Util.Colored(Theme.color.fg, coins(pl.heldCost or 0))
      put(p.held, held >= pl.count and GC.L["All of them on your BUY list"]
        or held == 1 and GC.L["One of them on your BUY list for %s"]:format(spent)
        or GC.L["%d of them on your BUY list for %s"]:format(held, spent))
      midH = midH + 5 + wrapTo(p.held, midW)
    else
      p.held:Hide()
    end
  else
    p.count:Hide()
    p.left:Hide()
    p.held:Hide()
  end
  -- The notes: a stale scan, items the service stopped asking for.
  local noteH = 0
  if #vm.notes > 0 then
    put(p.note, table.concat(vm.notes, " "))
    noteH = wrapTo(p.note, inner) + HD.SMALL
  else
    p.note:Hide()
  end
  local bodyH = math.max(leftH, midH, btnH)
  local changesH = layoutChanges(p, pl.stats, inner, y, HD.PLATE_PY + bodyH, saidPicks and pl.picks or nil)
  local h = 2 * HD.PLATE_PY + bodyH + changesH + noteH
  at(f, view.container, 0, y, width, h)
  record("plate", 0, y, width, h)
  local x = HD.PLATE_PX
  local ly = HD.PLATE_PY + math.floor((bodyH - leftH) / 2)
  at(p.label, f, x, ly)
  record("plate.label", x, y + ly, labelW, labelH)
  ly = ly + labelH + 1
  if p.big:IsShown() then
    at(p.big, f, x, ly)
    record("plate.big", x, y + ly, bigW, bigH)
    ly = ly + bigH + 2
  end
  if p.your:IsShown() then
    at(p.your, f, x, ly)
    record("plate.your", x, y + ly, yourW, yourH)
  end
  if mid then
    local rx = x + leftW + HD.PLATE_GAP
    at(p.rule, f, rx, HD.PLATE_PY, 1, bodyH)
    local mx = rx + 1 + HD.PLATE_GAP
    local my = HD.PLATE_PY + math.floor((bodyH - midH) / 2)
    at(p.count, f, mx, my)
    record("plate.count", mx, y + my, midW, heightOf(p.count))
    my = my + heightOf(p.count) + 5
    if p.held:IsShown() then
      at(p.held, f, mx, my)
      record("plate.held", mx, y + my, midW, heightOf(p.held))
      my = my + heightOf(p.held) + 5
    end
    at(p.left, f, mx, my)
    record("plate.left", mx, y + my, midW, heightOf(p.left))
  end
  local bx = width - HD.PLATE_PX - btnW
  local by = HD.PLATE_PY + math.floor((bodyH - btnH) / 2)
  if p.add:IsShown() then
    at(p.add, f, bx, by)
    record("plate.add", bx, y + by, btnW, HD.PRIMARY_H)
    by = by + HD.PRIMARY_H + HD.SMALL
  end
  at(p.open, f, bx, by)
  record("plate.open", bx, y + by, btnW, HD.SECOND_H)
  if p.note:IsShown() then
    local ny = HD.PLATE_PY + bodyH + changesH + HD.SMALL
    at(p.note, f, x, ny)
    record("plate.note", x, y + ny, inner, noteH - HD.SMALL)
  end
  f:Show()
  return h
end

-- While the service weighs: in the plate's place, how many slots are weighed, the scan's age and
-- size, a gold bar, and what is going on.
local function createWeigh(container)
  local w = { frame = Theme.Card(container, GC.Kit.Tokens.ink(0.03), GC.Kit.Tokens.ink(0.10)) }
  local f = w.frame
  w.title = Theme.Num(f, 9, true)
  w.title:SetJustifyH("LEFT")
  setColor(w.title, Theme.color.goldHi)
  w.count = Theme.Label(f, 12)
  setColor(w.count, Theme.color.fg)
  w.age = Theme.Label(f, 11)
  setColor(w.age, Theme.color.fgDim)
  w.bar = CreateFrame("Frame", nil, f)
  Theme.SlicedTexture(w.bar, "BACKGROUND", Theme.MEDIA .. "bar.png", GC.Kit.Tokens.ink(0.08), 2):SetAllPoints()
  w.bar.fill = Theme.SlicedTexture(w.bar, "ARTWORK", Theme.MEDIA .. "bar.png", Theme.color.gold, 2)
  w.bar.fill:SetPoint("TOPLEFT")
  w.bar.fill:SetPoint("BOTTOMLEFT")
  w.text = Theme.Label(f, 12)
  setColor(w.text, Theme.color.fgMuted)
  return w
end

local function layoutWeigh(vm, r, width, y)
  local w, f = view.weigh, view.weigh.frame
  local inner = width - 2 * HD.PLATE_PX
  local pr = vm.progress
  put(w.title, GC.Util.Upper(GC.L["Weighing the auction house"]))
  put(w.count, GC.L["%d of %d slots"]:format(pr.done, pr.total))
  local parts = {}
  local age = ageWords(r, state.now)
  if age then parts[#parts + 1] = GC.L["Scan %s ago"]:format(age) end
  if pr.items then parts[#parts + 1] = GC.L["%s items"]:format(GC.Util.Grouped(pr.items)) end
  if #parts > 0 then put(w.age, table.concat(parts, " · ")) else w.age:Hide() end
  put(w.text, GC.L["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."])
  local titleW, countW = hug(w.title), hug(w.count)
  local ageW, ageH = 0, 0
  if w.age:IsShown() then ageW, ageH = fitTo(w.age, inner) end
  local lineH = math.max(heightOf(w.title), heightOf(w.count))
  local beside = titleW + HD.GAP + countW + HD.GAP + ageW <= inner
  local headH = beside and math.max(lineH, ageH) or lineH + (ageH > 0 and 2 + ageH or 0)
  local textH = wrapTo(w.text, inner)
  local h = 2 * HD.PLATE_PY + headH + 8 + HD.BAR_H + 8 + textH
  at(f, view.container, 0, y, width, h)
  record("weigh", 0, y, width, h)
  local ty = HD.PLATE_PY
  at(w.title, f, HD.PLATE_PX, ty + math.floor((lineH - heightOf(w.title)) / 2))
  at(w.count, f, HD.PLATE_PX + titleW + HD.GAP, ty + math.floor((lineH - heightOf(w.count)) / 2))
  record("weigh.count", HD.PLATE_PX + titleW + HD.GAP, y + ty, countW, heightOf(w.count))
  if w.age:IsShown() then
    local ax = beside and width - HD.PLATE_PX - ageW or HD.PLATE_PX
    local ay = beside and ty or ty + lineH + 2
    at(w.age, f, ax, ay)
    record("weigh.age", ax, y + ay, ageW, ageH)
  end
  ty = ty + headH + 8
  at(w.bar, f, HD.PLATE_PX, ty, inner, HD.BAR_H)
  local share = pr.total > 0 and pr.done / pr.total or 0
  w.bar.fill:SetWidth(math.max(1, inner * share))
  w.bar.fill:SetShown(share > 0)
  ty = ty + HD.BAR_H + 8
  at(w.text, f, HD.PLATE_PX, ty)
  record("weigh.text", HD.PLATE_PX, y + ty, inner, textH)
  f:Show()
  return h
end

-- Why there is nothing to weigh: no scan, no stats call, no weights; in the plate's place.
local function createMessage(container)
  local m = { frame = Theme.Card(container, GC.Kit.Tokens.ink(0.03), GC.Kit.Tokens.ink(0.10)) }
  m.text = Theme.Label(m.frame, 12)
  m.text:SetJustifyH("CENTER")
  setColor(m.text, Theme.color.fgMuted)
  return m
end

-- @localised-keys: why there is nothing to weigh, by the view's state.
local MESSAGE = {
  noScan = "No scan with gear in it yet. Open the auction house and let GoldCap scan it.",
  noStats = "This client does not report item stats, so GoldCap cannot compare gear.",
  noWeights = "No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5",
}

local function layoutMessage(vm, width, y)
  local m = view.message
  put(m.text, GC.L[MESSAGE[vm.state]])
  local th = wrapTo(m.text, width - 2 * HD.PLATE_PX)
  local h = th + 2 * HD.PLATE_PY + 8
  at(m.frame, view.container, 0, y, width, h)
  at(m.text, m.frame, HD.PLATE_PX, HD.PLATE_PY + 4)
  record("message", 0, y, width, h)
  m.frame:Show()
  return h
end

-- The strip --------------------------------------------------------------------------------------

-- Lights a slot of the strip or a row of the list while the cursor is over the other: a ring of its
-- own, shown and hidden here (never the hovered thing's own look, which is the engine's HIGHLIGHT).
-- Every ring goes at each paint and with the tab.
local function lightOff()
  for _, b in ipairs(view.strip and view.strip.slots or {}) do b.light:Hide() end
  for _, row in ipairs(view.list and view.list.rows or {}) do row.light:Hide() end
end

local function lightSlot(slot)
  for _, b in ipairs(view.strip.slots) do
    if b.cell and b.cell.slot == slot then b.light:Show() end
  end
end

-- The list's row that stands for `slot` (its offer or bag piece, or its open group's head), as the
-- list shows it now, and its index; nil when the slot has no row there. Found by slot: a list held
-- under the cursor keeps the rows it shows while the strip already paints the newest answer.
local function listRowOf(slot)
  for i, row in ipairs(view.list and view.list.rows or {}) do
    local d = row:IsShown() and row.data or nil
    if d and d.slot == slot and (d.kind == "offer" or d.kind == "bag" or d.kind == "head") then return row, i end
  end
  return nil
end

-- The list's row `i` into sight, when the list scrolls.
local function scrollTo(i)
  local l = view.list
  local row = l.rows[i]
  if not (row and row:IsShown() and row.y) then return end
  local range = l.scroll.GetVerticalScrollRange and l.scroll:GetVerticalScrollRange() or 0
  l.scroll:SetVerticalScroll(math.max(0, math.min(range, row.y)))
end

-- A slot of the strip: what is worn there in its quality's edge (the client's own empty-slot art
-- when nothing is), a ring when its row is on the list, and its badge under it. Hover is the
-- engine's HIGHLIGHT; its tooltip compares its row's piece, or says why it has none; a click shows
-- its row, and a modified one is the client's (shift links what is worn, ctrl tries it on).
local function newSlot(parent)
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp")
  b:EnableMouse(true)
  b.isHeroPiece = true
  b.ring = b:CreateTexture(nil, "BACKGROUND")
  b.ring:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
  b.ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
  local gold = Theme.color.goldHi
  b.light = b:CreateTexture(nil, "BACKGROUND", nil, -1)
  b.light:SetColorTexture(gold[1], gold[2], gold[3], 0.85)
  b.light:SetPoint("TOPLEFT", b, "TOPLEFT", -HD.RING, HD.RING)
  b.light:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", HD.RING, -HD.RING)
  b.light:Hide()
  -- The slot whose group is open, for as long as it is.
  b.open = b:CreateTexture(nil, "BACKGROUND", nil, -2)
  b.open:SetColorTexture(gold[1], gold[2], gold[3], 0.85)
  b.open:SetPoint("TOPLEFT", b, "TOPLEFT", -HD.RING, HD.RING)
  b.open:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", HD.RING, -HD.RING)
  b.open:Hide()
  b.icon = KP.NewIcon(b, HD.SLOT)
  b.icon.edge:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  local hc = Theme.color.hover
  b.hover = b:CreateTexture(nil, "HIGHLIGHT")
  b.hover:SetAllPoints()
  b.hover:SetColorTexture(hc[1], hc[2], hc[3], hc[4] or 0.16)
  b.badge = Theme.Num(parent, HD.BADGE, true)
  b.badge:SetJustifyH("CENTER")
  b:SetScript("OnEnter", function(self)
    local cell = self.cell
    if not cell then return end
    -- The slot's own piece (the one its row shows shut, whether or not its group is open).
    local data = state.vm and state.vm.bySlot and state.vm.bySlot[cell.slot]
    if data then
      hoverPiece(self, data)
      local row = listRowOf(cell.slot)
      if row then row.light:Show() end
    elseif cell.tip then
      textTip(self, cell.tip, _G[cell.labelKey or ""] or nil)
    elseif self.tipLink then
      hoverPiece(self, { kind = "worn", worn = self.tipLink, slot = cell.slot })
    end
  end)
  b:SetScript("OnLeave", function()
    hideTip()
    lightOff()
  end)
  b:SetScript("OnClick", function(self)
    local handle = _G.HandleModifiedItemClick
    if self.tipLink and type(handle) == "function" and handle(self.tipLink) then return end
    if not (self.cell and self.cell.row) then return end
    -- A slot with other choices opens its group (or shuts it), brought into sight; any other shows
    -- its row.
    local data = slotRow(self.cell.slot)
    if data and data.kind == "offer" and (data.others or 0) > 0 then return toggleOpen(self.cell.slot) end
    local _, i = listRowOf(self.cell.slot)
    if i then scrollTo(i) end
  end)
  return b
end

local function createStrip(container)
  local s = { slots = {} }
  for i = 1, #GC.HeroView.STRIP do s.slots[i] = newSlot(container) end
  return s
end

-- The badge's colour: green on the list, grey off it, gold for the bags, amber for a level ahead.
local function badgeColour(kind)
  if kind == "on" then return Theme.color.green end
  if kind == "bags" then return Theme.color.goldHi end
  if kind == "level" then return Theme.color.amber end
  return Theme.color.fgMuted
end

-- The strip at `y`, `width` wide: the slots spread edge to edge, as large as SLOT while 17 of them
-- fit with SLOT_MIN_GAP between; each badge centred under its slot, wrapping in the slot's pitch.
-- Answers its height.
local function layoutStrip(vm, width, y)
  local s = view.strip
  local n = #s.slots
  local size = math.max(16, math.min(HD.SLOT, math.floor((width - (n - 1) * HD.SLOT_MIN_GAP) / n)))
  local pitch = (width - size) / (n - 1)
  local badgeH = HD.BADGE_H
  for i, b in ipairs(s.slots) do
    local cell = vm.strip[i]
    b.cell = cell
    local worn = cell.worn or wornLink(cell.slot)
    local id = itemIdOf(worn)
    b.tipLink = worn
    b.icon.edge:SetSize(size, size)
    KP.PaintIcon(b.icon, id, id and itemIcon(id) or slotArt(cell.art))
    KP.DimIcon(b.icon, cell.dim and 0.4 or (id and 1 or 0.7))
    local on = cell.badge and cell.badge.kind == "on"
    local ring = on and Theme.color.green or GC.Kit.Tokens.ink(0.14)
    b.ring:SetColorTexture(ring[1], ring[2], ring[3], on and 0.8 or (ring[4] or 1))
    b.ring:SetShown(on or not id)
    local opened = vm.open ~= nil and vm.open.slot == cell.slot
    b.open:SetShown(opened)
    if cell.badge then
      put(b.badge, cell.badge.text)
      setColor(b.badge, opened and Theme.color.goldHi or badgeColour(cell.badge.kind))
      local w = hug(b.badge)
      if w > pitch then
        wrapTo(b.badge, math.floor(pitch))
      end
      badgeH = math.max(badgeH, heightOf(b.badge))
    else
      b.badge:Hide()
    end
  end
  for i, b in ipairs(s.slots) do
    local x = math.floor((i - 1) * pitch + 0.5)
    at(b, view.container, x, y, size, size)
    record("strip." .. i, x, y, size, size)
    if b.badge:IsShown() then
      local w = math.min(math.ceil(b.badge:GetWidth() or 0), math.floor(pitch))
      local bx = math.max(0, math.min(width - w, x + math.floor((size - w) / 2)))
      at(b.badge, view.container, bx, y + size + HD.BADGE_GAP)
      record("strip.badge." .. i, bx, y + size + HD.BADGE_GAP, w, heightOf(b.badge))
    end
    b:Show()
  end
  local h = size + HD.BADGE_GAP + badgeH
  record("strip", 0, y, width, h)
  return h
end

-- The list ---------------------------------------------------------------------------------------

-- The list's card, its headings, the scroll the rows stand in, and the pools: rows, the lines of
-- the list no row holds, and their heading.
local function createList(container)
  local l = { frame = Theme.Card(container, GC.Kit.Tokens.ink(0.02), GC.Kit.Tokens.ink(0.075)), rows = {}, stale = {} }
  local f = l.frame
  l.heads = {}
  for i = 1, 4 do
    local h = Theme.Num(f, 9, true)
    h:SetJustifyH(i >= 3 and "RIGHT" or "LEFT")
    setColor(h, Theme.color.fgDim)
    l.heads[i] = h
  end
  l.headRule = f:CreateTexture(nil, "ARTWORK")
  local hr = Theme.color.border
  l.headRule:SetColorTexture(hr[1], hr[2], hr[3], hr[4] or 0.06)
  l.headRule:SetHeight(1)
  l.scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(l.scroll) end -- no Blizzard arrows beside a kit card
  l.content = CreateFrame("Frame", nil, l.scroll)
  l.content:SetSize(HD.WIDTH, 1)
  l.scroll:SetScrollChild(l.content)
  l.staleHead = Theme.Num(l.content, 9, true)
  l.staleHead:SetJustifyH("LEFT")
  setColor(l.staleHead, Theme.color.fgDim)
  return l
end

-- A box that puts a piece on the list or takes it off: a "+" in a ring, or a check on green.
local function newBox(parent)
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp")
  b:EnableMouse(true)
  b:SetSize(HD.BOX, HD.BOX)
  local dim, green = Theme.color.fgDim, Theme.color.green
  b.ring = Theme.ShapeTexture(b, "ARTWORK", "chip", { dim[1], dim[2], dim[3], 0.6 }, true)
  b.ring:SetAllPoints()
  b.fill = Theme.ShapeTexture(b, "BACKGROUND", "chip", { green[1], green[2], green[3], 0.14 })
  b.fill:SetAllPoints()
  b.onRing = Theme.ShapeTexture(b, "ARTWORK", "chip", { green[1], green[2], green[3], 0.55 }, true)
  b.onRing:SetAllPoints()
  b.glyph = b:CreateTexture(nil, "OVERLAY")
  b.glyph:SetSize(HD.BOX_GLYPH, HD.BOX_GLYPH)
  b.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
  local hc = Theme.color.hover
  b.hover = b:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(b.hover, "chip")
  b.hover:SetAllPoints()
  b.hover:SetVertexColor(hc[1], hc[2], hc[3], hc[4] or 0.16)
  return b
end

-- An option's radio: a ring (a disc of the ring's colour, the window's own dark inside it) and, when
-- its piece is the slot's on the list, a green dot; each cut round by the client's round mask (the
-- one Blizzard's round portraits use, both games), drawn from textures, never a character.
local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local function newRadio(parent)
  local b = CreateFrame("Button", nil, parent)
  b:RegisterForClicks("LeftButtonUp")
  b:EnableMouse(true)
  b:SetSize(HD.BOX, HD.BOX)
  local function disc(layer, sub, size)
    local t = b:CreateTexture(nil, layer, nil, sub)
    t:SetSize(size, size)
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    local mask = b:CreateMaskTexture()
    mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(t)
    t:AddMaskTexture(mask)
    return t
  end
  b.ring = disc("ARTWORK", 0, HD.RADIO)
  b.well = disc("ARTWORK", 1, HD.RADIO - 2 * HD.RADIO_RING)
  local well = GC.Kit.Tokens.color.windowBottom
  b.well:SetColorTexture(well[1], well[2], well[3], 1)
  b.dot = disc("OVERLAY", 0, HD.RADIO_DOT)
  local green = Theme.color.green
  b.dot:SetColorTexture(green[1], green[2], green[3], 1)
  local hc = Theme.color.hover
  b.hover = disc("HIGHLIGHT", 0, HD.RADIO + 4)
  b.hover:SetColorTexture(hc[1], hc[2], hc[3], hc[4] or 0.16)
  return b
end

local function paintRadio(b, on)
  b.ticked = on and true or false
  local c = on and Theme.color.green or GC.Kit.Tokens.color.text4
  b.ring:SetColorTexture(c[1], c[2], c[3], 1)
  b.dot:SetShown(on == true)
end

local function paintBox(b, on)
  b.ticked = on and true or false
  b.ring:SetShown(not on)
  b.fill:SetShown(on)
  b.onRing:SetShown(on)
  if on then Theme.SetIcon(b.glyph, "check", Theme.color.green) else Theme.SetIcon(b.glyph, "plus", Theme.color.fg) end
end

-- Whether a piece can be put on now: not in combat, where the game refuses it. A fight's start
-- (PLAYER_REGEN_DISABLED, state.fight) comes before InCombatLockdown says so, so its word counts too.
local function canEquip()
  local f = _G.InCombatLockdown
  return not (state.fight or (type(f) == "function" and f()))
end

-- A row of the list: one grid for every row (box | slot | worn icon, arrow, new icon, name and what
-- it adds | gain | price). A bag piece has a bag in the box's place and Equip in the price's; a
-- skeleton stands for a slot still weighed. Hover is the engine's HIGHLIGHT; the row's tooltip
-- compares its piece, and its slot in the strip lights up.
local function newRow(parent)
  local row = CreateFrame("Button", nil, parent)
  row:EnableMouse(true)
  row.isHeroPiece = true
  local hr = Theme.color.border
  row.rule = row:CreateTexture(nil, "ARTWORK")
  row.rule:SetColorTexture(hr[1], hr[2], hr[3], (hr[4] or 0.06) * 0.7)
  row.rule:SetHeight(1)
  row.rule:SetPoint("BOTTOMLEFT")
  row.rule:SetPoint("BOTTOMRIGHT")
  local green, gold = Theme.color.green, Theme.color.goldHi
  row.bagWash = Theme.Solid(row, "BACKGROUND", { green[1], green[2], green[3], 0.05 })
  row.bagWash:SetAllPoints()
  row.light = Theme.ShapeTexture(row, "BORDER", "control", { gold[1], gold[2], gold[3], 0.7 }, true)
  row.light:SetAllPoints()
  row.light:Hide()
  local hc = Theme.color.hover
  row.hover = row:CreateTexture(nil, "HIGHLIGHT")
  row.hover:SetAllPoints()
  row.hover:SetColorTexture(hc[1], hc[2], hc[3], (hc[4] or 0.16) * 0.6)
  row.box = newBox(row)
  row.box:SetScript("OnClick", function(self) toggleRow(self:GetParent().data) end)
  row.radio = newRadio(row)
  row.radio:SetScript("OnClick", function(self) pickOption(self:GetParent().data) end)
  -- An open group's head: the kit's caret up (a click shuts it), the slot's word in caps over
  -- "You wear".
  row.caret = row:CreateTexture(nil, "ARTWORK")
  row.caret:SetSize(HD.ARROW + 3, HD.ARROW + 3)
  Theme.SetIcon(row.caret, "caretUp", Theme.color.goldHi)
  row.wear = Theme.Label(row, 10)
  setColor(row.wear, Theme.color.fgDim)
  -- The slot's word in the heading face, gold, as the plate's own label reads (the board's head).
  row.headWord = Theme.Heading(row, 12)
  setColor(row.headWord, Theme.color.goldHi)
  row.headWord:SetJustifyH("LEFT")
  row.headWash = Theme.Solid(row, "BACKGROUND", GC.Kit.Tokens.ink(0.035))
  row.headWash:SetAllPoints()
  -- Tags after the name: GoldCap's pick in a group, the player's own piece on a shut row, the
  -- level a piece for later asks for.
  row.best = Theme.Chip(row)
  row.yours = Theme.Chip(row)
  row.level = Theme.Chip(row)
  -- The group's foot: how the radios work, and Done.
  row.hint = Theme.Label(row, 11)
  setColor(row.hint, Theme.color.fgDim)
  row.done = Theme.Button(row, "active", "badge")
  row.done:SetHeight(HD.EQUIP_H)
  row.done:SetScript("OnClick", function() toggleOpen(nil) end)
  row.bag = row:CreateTexture(nil, "ARTWORK")
  row.bag:SetSize(18, 18)
  row.slot = Theme.Label(row, 12)
  setColor(row.slot, Theme.color.fgMuted)
  -- Under the slot's word, when the slot has other choices: how many, and the kit's caret down; a
  -- click on the row opens them.
  row.opener = Theme.Label(row, 10)
  setColor(row.opener, Theme.color.goldHi)
  row.worn = KP.NewIcon(row, HD.WORN_ICON)
  row.arrow = row:CreateTexture(nil, "ARTWORK")
  row.arrow:SetSize(HD.ARROW, HD.ARROW)
  Theme.SetIcon(row.arrow, "caretRight", GC.Kit.Tokens.color.text4)
  row.new = KP.NewIcon(row, HD.NEW_ICON)
  row.star = CreateFrame("Frame", nil, row)
  row.star:SetSize(HD.STAR_W, HD.STAR_H)
  if row.star.SetMouseMotionEnabled then
    row.star:SetMouseMotionEnabled(true)
    row.star:SetMouseClickEnabled(false)
  end
  row.star.tex = row.star:CreateTexture(nil, "OVERLAY")
  row.star.tex:SetAllPoints()
  paintStar(row.star.tex)
  row.star:SetScript("OnEnter", function(self)
    textTip(self, GC.L["GoldCap's pick: part of the strongest mix your gold pays for"])
  end)
  row.star:SetScript("OnLeave", hideTip)
  -- A piece's name stronger than its line (the board's Fira Sans 600): Theme.Semibold.
  row.name = Theme.Semibold(row, 13)
  row.diffs = Theme.Label(row, 11)
  setColor(row.diffs, Theme.color.fgDim)
  row.gain = Theme.Num(row, 13, true)
  row.price = Theme.Num(row, 12)
  setColor(row.price, Theme.color.fg)
  row.over = Theme.Num(row, 9, true)
  setColor(row.over, Theme.color.amber)
  row.equip = Theme.Button(row, "active", "badge")
  row.equip:SetHeight(HD.EQUIP_H)
  -- The player's own click puts the bag piece on, in the row's own slot (a ring or a one-hander in
  -- the bags can be the pick of both slots of its pair): one call, nothing before it but reading the
  -- row (docs/addon: the skill's rule 3). A piece that binds when equipped asks the game's own
  -- question first, as the bags do.
  row.equip:SetScript("OnClick", function(self)
    local data = self:GetParent().data
    local equip = (_G.C_Item and _G.C_Item.EquipItemByName) or _G.EquipItemByName
    if data and data.offer and data.offer.link and type(equip) == "function" then equip(data.offer.link, data.slot) end
  end)
  -- Disabled in combat, it still says why under the cursor.
  if row.equip.SetMotionScriptsWhileDisabled then row.equip:SetMotionScriptsWhileDisabled(true) end
  row.equip:HookScript("OnEnter", function(self)
    if not canEquip() then textTip(self, GC.L["You cannot change gear in combat."]) end
  end)
  row.equip:HookScript("OnLeave", hideTip)
  -- Skeleton parts: a square and three bars, the window's ink.
  local ink = GC.Kit.Tokens.ink(0.06)
  row.skel = {}
  for i = 1, 4 do
    row.skel[i] = Theme.ShapeTexture(row, "ARTWORK", i == 1 and "control" or "chip", ink)
  end
  row:SetScript("OnEnter", function(self)
    local data = self.data
    if not data or data.kind == "skeleton" or data.kind == "done" then return end
    if data.kind == "head" then
      if data.worn then hoverPiece(self, { kind = "worn", worn = data.worn, slot = data.slot }) end
    else
      hoverPiece(self, data)
    end
    lightSlot(data.slot)
  end)
  -- A click on a row with other choices (not on its box or Equip) opens its slot's group, or moves
  -- the group there; on the group's head it shuts it; on an option it picks it, as its radio does.
  row:RegisterForClicks("LeftButtonUp")
  row:SetScript("OnClick", function(self)
    local data = self.data
    if not data then return end
    if data.kind == "head" then
      toggleOpen(nil)
    elseif data.kind == "option" then
      pickOption(data)
    elseif data.kind == "offer" and (data.others or 0) > 0 then
      toggleOpen(data.slot)
    end
  end)
  row:SetScript("OnLeave", function()
    hideTip()
    lightOff()
  end)
  return row
end

-- What a piece adds, in the client's own stat names (GC.ForeverUpgrades.DiffParts), each part green
-- or, where it gives something up, red.
local function diffText(diffs)
  local parts = {}
  for _, part in ipairs(GC.ForeverUpgrades.DiffParts(diffs)) do
    parts[#parts + 1] = GC.Util.Colored(part.loss and Theme.color.red or Theme.color.green, part.text)
  end
  return table.concat(parts, ", ")
end

-- A tag in the price column, as wide as its words: GoldCap's pick in a group, the player's own
-- piece on a shut row.
local function tag(chip, text, c)
  chip:SetLabel(text, c)
  put(chip.text, text) -- drawn again after the tab comes back (put)
  chip.text:SetWordWrap(false)
  chip:SetWidth(widthOf(chip.text) + 2 * HD.TAG_PAD)
  chip:Show()
end

-- What is worn, in its own words (its stats as the client gives them), dim: a group's head.
local function wornText(link)
  local parts = {}
  for _, part in ipairs(GC.ForeverUpgrades.DiffParts(itemStats(link))) do
    local plain = part.token == "ARMOR" or part.token == "DPS"
    parts[#parts + 1] = ("%s%s %s"):format(plain and "" or "+", statNumber(part.value, part.percent), part.name or "")
  end
  return table.concat(parts, ", ")
end

-- A row's words and marks for `data` (a row of the view), before it is laid out: a slot's row (an
-- offer, a bag piece, a skeleton), or an open group's head, option or foot. unit: the figure's kind.
local function paintRow(row, data, unit)
  row.data = data
  local kind = data.kind
  local skel = kind == "skeleton"
  for _, part in ipairs(row.skel) do part:SetShown(skel) end
  local labelKey = data.labelKey
  put(row.slot, labelKey and (_G[labelKey] or labelKey) or "")
  setColor(row.slot, skel and GC.Kit.Tokens.color.text4 or Theme.color.fgMuted)
  row:SetAlpha(data.faded and HD.FADE or (data.dim and 0.78 or 1))
  -- The bags' wash, and the same under the option the slot holds on the list.
  row.bagWash:SetShown(kind == "bag" or (kind == "option" and data.ticked == true))
  row.light:Hide()
  row.tipLink = nil
  row.headWash:SetShown(kind == "head")
  for _, part in ipairs({ row.box, row.radio, row.bag, row.caret, row.wear, row.headWord, row.star, row.arrow, row.name,
    row.diffs, row.gain, row.price, row.over, row.equip, row.best, row.yours, row.level, row.hint, row.done,
    row.opener }) do
    part:Hide()
  end
  KP.HideIcon(row.worn)
  KP.HideIcon(row.new)
  if skel then return end
  if kind == "done" then
    put(row.slot, "")
    local word = _G[labelKey or ""] or labelKey or ""
    put(row.hint, GC.L["One piece per slot goes on your BUY list. Click the filled one to take %s off."]:format(word))
    label(row.done, GC.L["Done"], 0)
    row.done:Show()
    return
  end
  if kind == "head" then
    -- The slot, not a piece: its word, what is worn there and what that gives. The word is the
    -- client's own: on a Korean or Chinese client in a Latin language only the label face draws it
    -- (Theme.FONT_LABEL nil, Kit/Fonts.lua), so there it stays in the label's.
    local word = GC.Util.Upper(_G[labelKey or ""] or labelKey or "")
    if Theme.FONT_LABEL == nil and not Theme.ClientFonts() then
      put(row.slot, word)
      setColor(row.slot, Theme.color.goldHi)
    else
      put(row.slot, "")
      put(row.headWord, word)
    end
    put(row.wear, GC.L["You wear"])
    row.caret:Show()
    local wornID = itemIdOf(data.worn)
    row.tipLink = data.worn
    if wornID then
      -- Its quality only edges the icon: the name is in the head's own neutral colour.
      local _, known = pieceColour(wornID, data.wornQuality)
      if not known then view.rowWaits[wornID] = true end
      KP.PaintIcon(row.new, wornID, itemIcon(wornID))
      put(row.name, nameOf(data.worn, wornID))
      setColor(row.name, Theme.color.fgMuted)
      local words = wornText(data.worn)
      if words ~= "" then put(row.diffs, words) end
    else
      KP.PaintIcon(row.new, nil, slotArt(data.art))
      KP.DimIcon(row.new, 0.7)
      put(row.name, GC.L["Empty slot"])
      setColor(row.name, Theme.color.fgDim)
    end
    return
  end
  if (data.others or 0) > 0 and kind == "offer" then
    put(row.opener, GC.L["%d more"]:format(data.others) .. " " .. glyph("caretDown", 10, Theme.color.goldHi))
  end
  local o = data.offer
  local option = kind == "option"
  if kind == "bag" then
    row.bag:Show()
    Theme.SetIcon(row.bag, "bag", Theme.color.goldHi)
  elseif option then
    paintRadio(row.radio, data.ticked)
    row.radio:Show()
  else
    paintBox(row.box, data.ticked)
    row.box:Show()
  end
  local wornID = itemIdOf(data.worn)
  local colour, known = pieceColour(o.itemID, data.quality)
  if not known then view.rowWaits[o.itemID] = true end
  if wornID and not option then
    local _, wornKnown = pieceColour(wornID, data.wornQuality)
    if not wornKnown then view.rowWaits[wornID] = true end
  end
  -- An option stands under its group's head, which says what is worn and the slot once.
  if option then
    put(row.slot, "")
  else
    if wornID then
      KP.PaintIcon(row.worn, wornID, itemIcon(wornID))
    else
      KP.PaintIcon(row.worn, nil, slotArt(data.art))
    end
    -- Quieter than the piece it would give way to, darkened (KP.DimIcon: never see-through).
    KP.DimIcon(row.worn, 0.6)
    row.arrow:Show()
  end
  KP.PaintIcon(row.new, o.itemID, itemIcon(o.itemID))
  row.star:SetShown(data.star == true)
  put(row.name, nameOf(o.link, o.itemID))
  setColor(row.name, colour)
  local diffs = diffText(o.diffs)
  if kind == "bag" then
    diffs = GC.Util.Colored(Theme.color.goldHi, GC.L["In your bags:"]) .. (diffs ~= "" and " " .. diffs or "")
  end
  if diffs ~= "" then put(row.diffs, diffs) end
  put(row.gain, GC.HeroView.FigureText(data.figure, unit))
  setColor(row.gain, (kind == "bag" or option or data.ticked or data.star) and Theme.color.green or Theme.color.fgMuted)
  if kind == "bag" then
    label(row.equip, GC.L["Equip"], 0)
    row.equip:Show()
    if canEquip() then row.equip:Enable() else row.equip:Disable() end
  else
    put(row.price, coins(o.price))
    if data.over then put(row.over, GC.Util.Upper(GC.L["Over budget"])) end
    if option and data.star then tag(row.best, GC.L["Best set"], Theme.color.goldHi) end
    if data.yours then tag(row.yours, GC.L["Your pick"], Theme.color.fgMuted) end
    if tonumber(o.later) then tag(row.level, GC.L["Level %d"]:format(o.later), Theme.color.red) end
  end
end

-- A row laid out in `cols` (the columns' x and widths): its words wrap in their columns, its height
-- is the tallest of them, at least ROW_MIN (an option OPTION_MIN, the group's foot DONE_H). Answers it.
local function layoutRow(row, cols)
  local data = row.data
  local kind = data.kind
  if kind == "done" then
    local bw = row.done:GetWidth() or 0
    local bx = cols.priceX + cols.priceW - bw
    local hintW = math.max(1, bx - HD.COL_GAP - cols.slotX)
    local hh = wrapTo(row.hint, hintW)
    local h = math.max(HD.DONE_H, 2 * HD.ROW_PY + hh)
    at(row.hint, row, cols.slotX, math.floor((h - hh) / 2))
    at(row.done, row, bx, math.floor((h - HD.EQUIP_H) / 2))
    return h
  end
  local slotH = wrapTo(row.slot, cols.slotW)
  if kind == "skeleton" then
    local h = HD.ROW_MIN
    local mid = math.floor(h / 2)
    at(row.slot, row, cols.slotX, mid - math.floor(slotH / 2))
    at(row.skel[1], row, cols.mainX, mid - 14, HD.NEW_ICON, HD.NEW_ICON)
    local barW = math.max(20, math.min(170, cols.mainW - HD.NEW_ICON - 8 - 20 * ((data.slot or 1) % 3)))
    at(row.skel[2], row, cols.mainX + HD.NEW_ICON + 8, mid - 5, barW, 10)
    at(row.skel[3], row, cols.gainX, mid - 5, cols.gainW, 10)
    at(row.skel[4], row, cols.priceX, mid - 5, cols.priceW, 10)
    return h
  end
  if kind == "head" then
    -- The slot's word over "You wear"; what is worn across the rest of the row.
    local word = row.headWord:IsShown() and row.headWord or row.slot
    slotH = wrapTo(word, cols.slotW)
    local wearH = wrapTo(row.wear, cols.slotW)
    local slotColH = slotH + 2 + wearH
    local textX = cols.mainX + HD.NEW_ICON + HD.PIECE_GAP
    local textW = math.max(1, cols.priceX + cols.priceW - textX)
    local nameH = wrapTo(row.name, textW)
    local diffsH = row.diffs:IsShown() and wrapTo(row.diffs, textW) or 0
    local textH = nameH + (diffsH > 0 and 1 + diffsH or 0)
    local h = math.max(HD.ROW_MIN, 2 * HD.ROW_PY + math.max(textH, slotColH, HD.NEW_ICON))
    local mid = math.floor(h / 2)
    local cs = HD.ARROW + 3
    at(row.caret, row, cols.checkX + math.floor((HD.CHECK - cs) / 2), mid - math.floor(cs / 2))
    at(word, row, cols.slotX, mid - math.floor(slotColH / 2))
    at(row.wear, row, cols.slotX, mid - math.floor(slotColH / 2) + slotH + 2)
    at(row.new.edge, row, cols.mainX, mid - math.floor(HD.NEW_ICON / 2))
    local ty = mid - math.floor(textH / 2)
    at(row.name, row, textX, ty)
    if diffsH > 0 then at(row.diffs, row, textX, ty + nameH + 1) end
    return h
  end
  local option = kind == "option"
  local textX = cols.mainX + HD.WORN_ICON + HD.PIECE_GAP + HD.ARROW + HD.PIECE_GAP + HD.NEW_ICON + HD.PIECE_GAP
  local textW = math.max(1, cols.mainX + cols.mainW - textX)
  local starW = row.star:IsShown() and HD.STAR_W + HD.STAR_GAP or 0
  -- Tags stand after the name on its first line, side by side: the name wraps short of them, never
  -- under them.
  local chips, chipW = {}, 0
  for _, chip in ipairs({ row.best, row.yours, row.level }) do
    if chip:IsShown() then
      chips[#chips + 1] = chip
      chipW = chipW + (chip:GetWidth() or 0) + HD.STAR_GAP
    end
  end
  local room = math.max(1, textW - starW - chipW)
  local nameH = wrapTo(row.name, room)
  local nameW = math.min(room, widthOf(row.name))
  local diffsH = row.diffs:IsShown() and wrapTo(row.diffs, textW) or 0
  local textH = nameH + (diffsH > 0 and 1 + diffsH or 0)
  -- The price column, top to bottom: the price and Over budget, or Equip.
  local stack = {}
  if kind == "bag" then
    stack[1] = { row.equip, HD.EQUIP_H, row.equip:GetWidth() or 0 }
  else
    stack[1] = { row.price, heightOf(row.price), hug(row.price) }
    if row.over:IsShown() then stack[#stack + 1] = { row.over, heightOf(row.over), hug(row.over) } end
  end
  local priceH = 0
  for i, e in ipairs(stack) do priceH = priceH + e[2] + (i > 1 and 2 or 0) end
  local openerH = 0
  if row.opener:IsShown() then
    hug(row.opener)
    openerH = heightOf(row.opener)
  end
  local slotColH = (option and 0 or slotH) + (openerH > 0 and 2 + openerH or 0)
  local h = math.max(option and HD.OPTION_MIN or HD.ROW_MIN,
    2 * HD.ROW_PY + math.max(textH, slotColH, HD.NEW_ICON, priceH))
  local mid = math.floor(h / 2)
  local control = option and row.radio or row.box
  at(control, row, cols.checkX + math.floor((HD.CHECK - HD.BOX) / 2), mid - math.floor(HD.BOX / 2))
  at(row.bag, row, cols.checkX + math.floor((HD.CHECK - 18) / 2), mid - 9)
  at(row.slot, row, cols.slotX, mid - math.floor(slotColH / 2))
  if openerH > 0 then at(row.opener, row, cols.slotX, mid - math.floor(slotColH / 2) + slotH + 2) end
  local x = cols.mainX
  at(row.worn.edge, row, x, mid - math.floor(HD.WORN_ICON / 2))
  x = x + HD.WORN_ICON + HD.PIECE_GAP
  at(row.arrow, row, x, mid - math.floor(HD.ARROW / 2))
  x = x + HD.ARROW + HD.PIECE_GAP
  at(row.new.edge, row, x, mid - math.floor(HD.NEW_ICON / 2))
  local ty = mid - math.floor(textH / 2)
  if starW > 0 then
    local lineH = row.name.GetLineHeight and row.name:GetLineHeight() or nameH
    at(row.star, row, textX, ty + math.floor((lineH - HD.STAR_H) / 2))
  end
  at(row.name, row, textX + starW, ty)
  local cx = textX + starW + nameW
  for _, chip in ipairs(chips) do
    local lineH = row.name.GetLineHeight and row.name:GetLineHeight() or nameH
    local ch = chip:GetHeight() or 20
    at(chip, row, cx + HD.STAR_GAP, ty + math.floor((lineH - ch) / 2))
    cx = cx + HD.STAR_GAP + (chip:GetWidth() or 0)
  end
  if diffsH > 0 then at(row.diffs, row, textX, ty + nameH + 1) end
  local gainW = hug(row.gain)
  at(row.gain, row, cols.gainX + cols.gainW - gainW, mid - math.floor(heightOf(row.gain) / 2))
  local py = mid - math.floor(priceH / 2)
  for _, e in ipairs(stack) do
    at(e[1], row, cols.priceX + cols.priceW - e[3], py)
    py = py + e[2] + 2
  end
  return h
end

-- A line of the list no row holds: its untick box (ticked), its icon, its name and how many.
local function newStale(parent)
  local s = CreateFrame("Frame", nil, parent)
  s.box = newBox(s)
  s.box:SetScript("OnClick", function(self)
    local entry = self:GetParent().entry
    if not entry then return end
    listRemove(GC.HeroView.LinePiece(entry), entry.left)
    paint()
  end)
  s.icon = KP.NewIcon(s, HD.STALE_ICON)
  s.name = Theme.Label(s, 12)
  local hr = Theme.color.border
  s.rule = s:CreateTexture(nil, "ARTWORK")
  s.rule:SetColorTexture(hr[1], hr[2], hr[3], (hr[4] or 0.06) * 0.7)
  s.rule:SetHeight(1)
  s.rule:SetPoint("BOTTOMLEFT")
  s.rule:SetPoint("BOTTOMRIGHT")
  return s
end

-- @localised-keys: the list's heading over the gain, by the figure's kind (Core/HeroView.lua).
local UNIT_HEAD = {
  dps = "DPS", flbis = "Score", points = "Points", picks = "Points",
}

-- The columns of the list at `width`: the slot and price columns narrower in a narrow tab, the
-- gain and price columns as wide as their widest words.
local function columns(width, rows, n)
  local narrow = width < HD.NARROW
  local cols = { checkX = HD.ROW_PX, slotW = narrow and HD.SLOT_COL_NARROW or HD.SLOT_COL }
  local gainW, priceW = HD.GAIN_COL, narrow and HD.PRICE_COL_NARROW or HD.PRICE_COL
  for i = 1, n do
    local row = rows[i]
    local kind = row.data.kind
    if kind == "done" then
      priceW = math.max(priceW, row.done:GetWidth() or 0)
    elseif kind ~= "skeleton" and kind ~= "head" then
      gainW = math.max(gainW, hug(row.gain))
      if row.opener:IsShown() then cols.slotW = math.max(cols.slotW, hug(row.opener)) end
      if row.price:IsShown() then priceW = math.max(priceW, hug(row.price)) end
      if row.over:IsShown() then priceW = math.max(priceW, hug(row.over)) end
      if row.equip:IsShown() then priceW = math.max(priceW, row.equip:GetWidth() or 0) end
    end
  end
  cols.slotX = cols.checkX + HD.CHECK + HD.COL_GAP
  cols.mainX = cols.slotX + cols.slotW + HD.COL_GAP
  cols.priceW, cols.gainW = priceW, gainW
  cols.priceX = width - HD.ROW_PX - priceW
  cols.gainX = cols.priceX - HD.COL_GAP - gainW
  cols.mainW = math.max(1, cols.gainX - HD.COL_GAP - cols.mainX)
  return cols
end

-- The list at `y`, `width` wide, down to `bottom`: the headings, then every row of the view, then
-- the list's lines no row holds under their heading. The rows scroll inside the card; the scroll's
-- bar stands in the window's gutter right of the tab, as the Deals list's does.
local function layoutList(vm, width, y, bottom)
  local l, f = view.list, view.list.frame
  local h = math.max(HD.HEAD_H + 1, bottom - y)
  at(f, view.container, 0, y, width, h)
  record("list", 0, y, width, h)
  local words = { GC.L["Slot"], GC.L["You wear → best buy"], GC.L[UNIT_HEAD[vm.figure.kind] or "Points"], GC.L["Price"] }
  for i, fs in ipairs(l.heads) do put(fs, GC.Util.Upper(words[i])) end
  -- The rows: painted, then measured once for the columns, then laid out.
  local content = l.content
  content:SetWidth(width)
  view.rowWaits = {}
  local n = #vm.rows
  for i = #l.rows + 1, n do l.rows[i] = newRow(content) end
  for i, data in ipairs(vm.rows) do
    paintRow(l.rows[i], data, vm.figure.kind)
    l.rows[i]:Show()
  end
  for i = n + 1, #l.rows do
    l.rows[i].data = nil
    l.rows[i]:Hide()
  end
  local cols = columns(width, l.rows, n)
  l.cols = cols
  local hy = math.floor((HD.HEAD_H - heightOf(l.heads[1])) / 2)
  at(l.heads[1], f, cols.slotX, hy)
  at(l.heads[2], f, cols.mainX, hy)
  local gw, pw = hug(l.heads[3]), hug(l.heads[4])
  at(l.heads[3], f, cols.gainX + cols.gainW - gw, hy)
  at(l.heads[4], f, cols.priceX + cols.priceW - pw, hy)
  at(l.headRule, f, 0, HD.HEAD_H - 1, width, 1)
  local ly = 0
  local listH = h - HD.HEAD_H
  local visible = 0
  for i = 1, n do
    local row = l.rows[i]
    local rh = layoutRow(row, cols)
    at(row, content, 0, ly, width, rh)
    row.y, row.h = ly, rh
    if ly + rh <= listH then visible = visible + 1 end
    ly = ly + rh
  end
  -- An open slot's group on a panel of its own, lighter than the list, a gold edge down its left.
  local g = vm.open
  -- The gold edge is a rounded box of gold under the panel's own rounded fill, which stands in from
  -- it EDGE_W on the left and the ring's width elsewhere (the board's border-left on a rounded box):
  -- the gold curves into the thin ring at both corners. Both in the window's rounded control shape.
  if not l.groupBg then
    local gold, raised = Theme.color.goldHi, Theme.color.panelHi or Theme.color.panel
    l.groupEdge = Theme.ShapeTexture(content, "BACKGROUND", "control", { gold[1], gold[2], gold[3], 0.9 })
    l.groupEdge:SetDrawLayer("BACKGROUND", -2)
    l.groupBg = Theme.ShapeTexture(content, "BACKGROUND", "control", { raised[1], raised[2], raised[3], 1 })
    l.groupBg:SetDrawLayer("BACKGROUND", -1)
    l.groupRing = Theme.ShapeTexture(content, "BORDER", "control", { gold[1], gold[2], gold[3], 0.35 }, true)
  end
  if g then
    local gTop = l.rows[g.first].y
    local gH = l.rows[g.last].y + l.rows[g.last].h - gTop
    at(l.groupEdge, content, 0, gTop, width, gH)
    at(l.groupBg, content, HD.EDGE_W, gTop + HD.RING_W, width - HD.EDGE_W - HD.RING_W, gH - 2 * HD.RING_W)
    at(l.groupRing, content, 0, gTop, width, gH)
    l.groupBg:Show()
    l.groupRing:Show()
    l.groupEdge:Show()
  else
    l.groupBg:Hide()
    l.groupRing:Hide()
    l.groupEdge:Hide()
  end
  -- The lines of the list no row holds, under their heading.
  local stale = vm.stale
  for i = #l.stale + 1, #stale do l.stale[i] = newStale(content) end
  if #stale > 0 then
    put(l.staleHead, GC.Util.Upper(GC.L["On your BUY list, not a pick now"]))
    local sh = wrapTo(l.staleHead, width - 2 * HD.ROW_PX)
    ly = ly + HD.GAP
    at(l.staleHead, content, HD.ROW_PX, ly)
    ly = ly + sh + HD.SMALL
  else
    l.staleHead:Hide()
  end
  for i, entry in ipairs(stale) do
    local s = l.stale[i]
    s.entry = entry
    paintBox(s.box, true)
    KP.PaintIcon(s.icon, entry.itemID, itemIcon(entry.itemID))
    local colour, known = pieceColour(entry.itemID, nil)
    if not known then view.rowWaits[entry.itemID] = true end
    local name = nameOf(nil, entry.itemID)
    put(s.name, entry.left > 1 and ("%s x%d"):format(name, entry.left) or name)
    setColor(s.name, colour)
    local textX = HD.ROW_PX + HD.CHECK + HD.COL_GAP + HD.STALE_ICON + HD.PIECE_GAP
    local nh = wrapTo(s.name, width - textX - HD.ROW_PX)
    local rh = math.max(HD.STALE_ICON, nh) + 2 * HD.ROW_PY
    at(s, content, 0, ly, width, rh)
    at(s.box, s, HD.ROW_PX + math.floor((HD.CHECK - HD.BOX) / 2), math.floor((rh - HD.BOX) / 2))
    at(s.icon.edge, s, HD.ROW_PX + HD.CHECK + HD.COL_GAP, math.floor((rh - HD.STALE_ICON) / 2))
    at(s.name, s, textX, math.floor((rh - nh) / 2))
    s:SetAlpha(vm.open and HD.FADE or 1)
    s:Show()
    ly = ly + rh
  end
  for i = #stale + 1, #l.stale do
    l.stale[i].entry = nil
    l.stale[i]:Hide()
  end
  content:SetHeight(math.max(1, ly))
  l.scroll:ClearAllPoints()
  l.scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -HD.HEAD_H)
  l.scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 1)
  -- A group just opened comes into sight whole where it fits, else its head at the top; measured
  -- from the heights laid out here (the client's scroll range can lag a frame behind the content).
  if state.scrollGroup and g then
    state.scrollGroup = false
    local gTop = l.rows[g.first].y
    local gEnd = l.rows[g.last].y + l.rows[g.last].h
    local range = math.max(0, ly - listH)
    local now = l.scroll.GetVerticalScroll and l.scroll:GetVerticalScroll() or 0
    local to = now
    if gEnd - gTop > listH or gTop < now then
      to = gTop
    elseif gEnd > now + listH then
      to = gEnd - listH
    end
    if l.scroll.UpdateScrollChildRect then l.scroll:UpdateScrollChildRect() end
    l.scroll:SetVerticalScroll(math.max(0, math.min(range, to)))
  end
  state.scrollGroup = false
  view.rowsVisible = visible
  record("list.rows", 0, y + HD.HEAD_H, width, listH)
  f:Show()
end

-- Combat puts Equip out of reach, and back: only the bag rows' buttons change.
local function paintEquip()
  for _, row in ipairs(view.list and view.list.rows or {}) do
    if row:IsShown() and row.equip:IsShown() then
      if canEquip() then row.equip:Enable() else row.equip:Disable() end
    end
  end
end

-- The panels -------------------------------------------------------------------------------------

local panelPaint = {} -- per panel key: function(p, width), set below

-- How wide a panel over the tab's right side is.
local function panelWidth()
  return (view.width or HD.WIDTH) < HD.NARROW and HD.PANEL_W_NARROW or HD.PANEL_W
end

-- Where an open panel lives: over the tab's right side, the whole height, `dx` px right of it while
-- it slides (Theme.Slide), as the Sell inspector does.
local function placePanel(p, dx)
  if dx then p.dx = dx end
  local c = view.container
  p:ClearAllPoints()
  p:SetPoint("TOPRIGHT", c, "TOPRIGHT", p.dx or 0, 0)
  p:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", p.dx or 0, 0)
end

-- A side panel, the Sell inspector's (UI/Sell/Inspector.lua): its fill and edge (the client's
-- tooltip border in Classic), a head with an icon, a title and a line under it, an X, a scrolling
-- body, and a foot with a button at each end. Escape shuts it, never the whole window.
local function newPanel()
  local container = view.container
  local p = CreateFrame("Frame", nil, container)
  p:SetFrameLevel((container:GetFrameLevel() or 0) + 20)
  p:EnableMouse(true)
  p:Hide()
  local clientPanel = Theme.ClientPanel and Theme.ClientPanel(p)
  local ibc = Theme.color.border
  if clientPanel then
    clientPanel:SetAllPoints(p)
  else
    local ipc = Theme.color.panelHi or Theme.color.panel
    Theme.ShapeTexture(p, "BACKGROUND", "panel", { ipc[1], ipc[2], ipc[3], 1 }):SetAllPoints(p)
    p.bevel = Theme.PanelBevel and Theme.PanelBevel(p, "panel", p)
    if not p.bevel then
      Theme.ShapeTexture(p, "BORDER", "panel", GC.Kit.Tokens.ink((ibc[4] or 0.06) * 2), true):SetAllPoints(p)
    end
  end
  p.iconEdge = p:CreateTexture(nil, "BORDER")
  p.iconEdge:SetSize(HD.WHO_ICON - 4, HD.WHO_ICON - 4)
  p.iconEdge:SetPoint("TOPLEFT", HD.PANEL_PAD + 3, -10)
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetPoint("TOPLEFT", p.iconEdge, "TOPLEFT", 1, -1)
  p.icon:SetPoint("BOTTOMRIGHT", p.iconEdge, "BOTTOMRIGHT", -1, 1)
  p.iconFrame = Theme.IconFrame and Theme.IconFrame(p.icon, p)
  p.title = Theme.Label(p, 15)
  p.title:SetJustifyH("LEFT")
  p.sub = Theme.Label(p, 11)
  p.sub:SetJustifyH("LEFT")
  setColor(p.sub, Theme.color.fgDim)
  p.close = Theme.Button(p, "ghost", "badge")
  p.close:SetSize(22, 20)
  p.close:SetPoint("TOPRIGHT", -HD.PANEL_PAD - 2, -18)
  p.close:SetLabel("X")
  p.close:SetScript("OnClick", function() Hero.TogglePanel(nil) end)
  -- Every key reaches the panel and goes straight on but Escape, which shuts it. Propagation is
  -- combat-protected and OnKeyDown stands down in combat, so it is on before any key comes (as the
  -- panel is made and each time it shows) and put back on each key's release, as BUY's own list
  -- does (UI/BuyFrame.lua): the panel never keeps the movement keys through a fight.
  if p.EnableKeyboard then p:EnableKeyboard(true) end
  local function passKeys(on)
    if p.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
      p:SetPropagateKeyboardInput(on)
    end
  end
  passKeys(true)
  p:HookScript("OnShow", function() passKeys(true) end)
  p:SetScript("OnKeyUp", function() passKeys(true) end)
  p:SetScript("OnKeyDown", function(_, key)
    if InCombatLockdown and InCombatLockdown() then return end
    if key ~= "ESCAPE" or (p.slider and p.slider:Leaving()) then passKeys(true) return end
    passKeys(false)
    Hero.TogglePanel(nil)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() passKeys(true) end) end
  end)
  if Theme.Slide then p.slider = Theme.Slide(p, function(dx) placePanel(p, dx) end) end
  p.headRule = p:CreateTexture(nil, "ARTWORK")
  p.headRule:SetColorTexture(ibc[1], ibc[2], ibc[3], ibc[4] or 0.06)
  p.headRule:SetHeight(1)
  p.footRule = p:CreateTexture(nil, "ARTWORK")
  p.footRule:SetColorTexture(ibc[1], ibc[2], ibc[3], ibc[4] or 0.06)
  p.footRule:SetHeight(1)
  p.footRule:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", HD.PANEL_PAD, HD.PANEL_FOOT_H)
  p.footRule:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -HD.PANEL_PAD, HD.PANEL_FOOT_H)
  p.scroll = CreateFrame("ScrollFrame", nil, p, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(p.scroll) end
  p.body = CreateFrame("Frame", nil, p.scroll)
  p.body:SetSize(HD.PANEL_W - 4 - HD.PANEL_GUTTER, 1)
  p.scroll:SetScrollChild(p.body)
  p.secondary = Theme.Button(p, "ghost", "plaque")
  p.secondary:SetHeight(30)
  p.secondary:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", HD.PANEL_PAD, 9)
  p.primary = Theme.Button(p, "primary", "plaque")
  p.primary:SetHeight(30)
  p.primary:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -HD.PANEL_PAD, 9)
  p.primary:SetScript("OnClick", function() Hero.TogglePanel(nil) end)
  return p
end

-- The panel's head (an icon in its frame's colour, the title and the line under it wrapping, as tall
-- as they come out) and its body's place under it. Answers the body's width.
local function paintHead(p, width, opts)
  if opts.atlas then p.icon:SetAtlas(opts.atlas) else p.icon:SetTexture(opts.file) end
  if p.icon.SetTexCoord and not opts.atlas then p.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
  local edge = opts.edge or Theme.color.border
  p.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], 1)
  put(p.title, opts.title)
  setColor(p.title, opts.titleColor or Theme.color.fg)
  if opts.sub and opts.sub ~= "" then put(p.sub, opts.sub) else p.sub:Hide() end
  local textX = HD.PANEL_PAD + 3 + HD.WHO_ICON - 4 + 10
  local textW = width - textX - (HD.PANEL_PAD + 2 + 22 + 6)
  local th = wrapTo(p.title, textW)
  local sh = p.sub:IsShown() and wrapTo(p.sub, textW) or 0
  p.title:ClearAllPoints()
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", textX, -12)
  p.sub:ClearAllPoints()
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -3)
  local head = math.max(HD.PANEL_HEAD_H, 12 + th + (sh > 0 and 3 + sh or 0) + 10)
  p.headRule:ClearAllPoints()
  p.headRule:SetPoint("TOPLEFT", p, "TOPLEFT", HD.PANEL_PAD, -head + 2)
  p.headRule:SetPoint("TOPRIGHT", p, "TOPRIGHT", -HD.PANEL_PAD, -head + 2)
  p.scroll:ClearAllPoints()
  p.scroll:SetPoint("TOPLEFT", p, "TOPLEFT", 4, -head)
  p.scroll:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -HD.PANEL_GUTTER, HD.PANEL_FOOT_H + 2)
  local bodyW = width - 4 - HD.PANEL_GUTTER
  p.body:SetWidth(bodyW)
  return bodyW
end

-- A number or amount box: an EditBox in a well, its edge red while what it holds cannot be read.
local function newWell(parent, width)
  local well = Theme.Card(parent, Theme.color.bg, GC.Kit.Tokens.ink(0.14), true)
  well:SetSize(width, 24)
  local box = CreateFrame("EditBox", nil, well)
  box:SetAutoFocus(false)
  box:SetPoint("TOPLEFT", well, "TOPLEFT", 6, -2)
  box:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", -6, 2)
  -- Guarded for busted; in the client a bare EditBox with no font draws no text at all.
  if box.SetFont then
    box:SetFont(Theme.FONT_UI, 11 * Theme.Scale(), "")
    box:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    if Theme.OnRescale then Theme.OnRescale(function(scale) box:SetFont(Theme.FONT_UI, 11 * scale, "") end) end
  end
  if box.SetJustifyH then box:SetJustifyH("RIGHT") end
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  well.box = box
  function well:SetBad(bad)
    well.bad = bad and true or nil
    well:SetTint(nil, bad and Theme.color.red or GC.Kit.Tokens.ink(0.14))
  end
  return well
end

-- The text a box shows: written only while the player is not typing in it.
local function fill(well, text)
  if not (well.box.HasFocus and well.box:HasFocus()) then well.box:SetText(text) end
end

local function trim(text) return ((text or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function rebuildSoon()
  if state.typeDue then return end
  local timer = _G.C_Timer
  if not (timer and timer.After) then Hero.RefreshIfShown(true, "weights") return end
  state.typeDue = true
  timer.After(HD.TYPE_S, function()
    state.typeDue = nil
    Hero.RefreshIfShown(true, "weights")
  end)
end

-- The weights panel ---------------------------------------------------------------------------

-- The stats the panel offers: every one the class's defaults name, DPS, and any the player's own
-- weights hold; all of them for a class with no defaults. The class's strongest primary stat and,
-- for a class whose defaults weigh its weapon's DPS (all but the druid), DPS lead, framed gold.
-- With a role's model in force (a caster, a healer, a tank, a cat: Core/HeroModels.lua) its stats
-- stand in for the class's defaults, the player's own weights or not: a shaman healing is offered no
-- strength.
local function weightTokens(class, weights, roleWeights)
  local U = GC.ForeverUpgrades
  local byRole = roleWeights ~= nil
  local defaults = roleWeights or U.DEFAULT_WEIGHTS[class] or {}
  local any = next(defaults) ~= nil
  local top, topW = nil, 0
  for _, token in ipairs({ "STR", "AGI", "STA", "INT", "SPI" }) do
    if (defaults[token] or 0) > topW then top, topW = token, defaults[token] end
  end
  local lead = {}
  if top then lead[#lead + 1] = top end
  if (defaults.DPS or 0) > 0 then lead[#lead + 1] = "DPS" end
  local out, seen = {}, {}
  local function add(token, isTop)
    if seen[token] then return end
    seen[token] = true
    out[#out + 1] = { token = token, top = isTop }
  end
  for _, token in ipairs(lead) do add(token, true) end
  for _, token in ipairs(U.TOKEN_ORDER) do
    if not any or defaults[token] ~= nil or weights[token] ~= nil or (token == "DPS" and not byRole) then
      add(token, false)
    end
  end
  return out
end

-- What ten points of a stat add to the character's DPS by its model (one point of weapon DPS), from
-- the weights the model sets (never a number the player typed): a stat's weight there is K times
-- what a point adds. nil for a stat the model does not set, and without the DPS model.
local function worthHint(token, model, modelWeights, inForce)
  if (state.r or {}).source == "flbis" or not (GC.ForeverUpgrades.IsDpsModel(model) and tonumber(model.K)) then return nil end
  local computed = GC.ForeverUpgrades.Computed(model)
  local w = modelWeights[token]
  if not (computed[token] and type(w) == "number") then return nil end
  -- A weight the player typed: its own number, not the model's (the panel shows two decimals).
  local own = inForce[token]
  if type(own) ~= "number" or (own ~= w and math.abs(own - math.floor(w * 100 + 0.5) / 100) > 0.0051) then
    return nil
  end
  local n = token == "DPS" and 1 or 10
  return ("%d = %s"):format(n, GC.HeroView.FigureWords("dps", n * w / model.K))
end

-- A weight typed in its box: read as /gc weights reads one (GC.ForeverUpgrades.ApplyWeights, a comma
-- taken for the decimal point), into a copy of the weights in force (EditWeights: those from the
-- character as the boxes show them), so a stat with no box here keeps its own; 0 takes the stat off.
-- What cannot be read turns the box red and changes nothing.
local function onWeight(token, text)
  local p, class = prefs(), select(2, classOf())
  local well = view.panels.weights.boxes[token]
  if not (p and class and well) then return end
  text = trim(text)
  if text == "" then well:SetBad(false) return end
  local U = GC.ForeverUpgrades
  local r, ctx = state.r or {}, weightsCtx()
  local new = U.ApplyWeights(U.EditWeights(p, class, r.model, ctx), token .. " " .. text:gsub(",", "."))
  if not new then well:SetBad(true) return end
  well:SetBad(false)
  U.SetWeights(p, class, ctx, new)
  rebuildSoon()
end

local function newWeightRow(p, token)
  local row = { frame = CreateFrame("Frame", nil, p.body), token = token }
  row.icon = KP.NewIcon(row.frame, HD.PANEL_ICON)
  row.icon.edge:SetPoint("LEFT", row.frame, "LEFT", 0, 0)
  row.name = Theme.Label(row.frame, 12)
  setColor(row.name, Theme.color.fg)
  row.hint = Theme.Label(row.frame, 10)
  setColor(row.hint, Theme.color.fgDim)
  row.worth = Theme.Label(row.frame, 11)
  setColor(row.worth, Theme.color.fgMuted)
  row.box = newWell(row.frame, HD.BOX_W)
  row.box:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
  row.box.box:SetScript("OnTextChanged", function(self, byUser)
    if byUser then onWeight(token, self:GetText()) end
  end)
  row.box.box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local rc = Theme.color.border
  row.rule = row.frame:CreateTexture(nil, "ARTWORK")
  row.rule:SetColorTexture(rc[1], rc[2], rc[3], rc[4] or 0.06)
  row.rule:SetHeight(1)
  row.rule:SetPoint("BOTTOMLEFT")
  row.rule:SetPoint("BOTTOMRIGHT")
  p.boxes[token] = row.box
  return row
end

local function setStyle(style)
  local p = prefs()
  if not p then return end
  p.heroStyle = style
  Hero.RefreshIfShown(true, "style")
end

-- What HERO looks for, the switch at the top of the weights panel: what the spec wants, by GoldCap or
-- while it is there by Forever Leveling BiS (GC.ForeverUpgrades.WeightSource, prefs.heroWeights), or
-- the stats the player picks for the character (GC.ForeverUpgrades.Picks). Choosing weighs again; the
-- picks are kept while something else weighs.
local function chooseSource(source)
  local p = prefs()
  if not p then return end
  local U, ctx = GC.ForeverUpgrades, weightsCtx()
  local w, on = U.Picks(p, ctx)
  if source == "picks" then
    U.SetPicks(p, ctx, w, true)
  else
    if on then U.SetPicks(p, ctx, w, false) end
    if (state.r or {}).flbSpec then U.SetWeightSource(p, source) end
  end
  Hero.RefreshIfShown(true, "source")
end

-- The stats to pick: chips in two columns, a click on and a second off; with two or more picked, how
-- much each matters beside the others.
local Pick = {}

-- A chip: a stat's icon and the client's name for it, lit gold with a tick while it is picked.
function Pick.chip(p, token)
  local b = p.chips[token]
  if b then return b end
  b = CreateFrame("Button", nil, p.body)
  b:RegisterForClicks("LeftButtonUp")
  b:EnableMouse(true)
  b.fill = Theme.ShapeTexture(b, "BACKGROUND", "control", GC.Kit.Tokens.ink(0.04))
  b.fill:SetAllPoints()
  b.ring = Theme.ShapeTexture(b, "BORDER", "control", GC.Kit.Tokens.ink(0.14), true)
  b.ring:SetAllPoints()
  local hc = Theme.color.hover
  b.hover = b:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(b.hover, "control")
  b.hover:SetAllPoints()
  b.hover:SetVertexColor(hc[1], hc[2], hc[3], hc[4] or 0.16)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(HD.PICK_ICON, HD.PICK_ICON)
  b.icon:SetPoint("LEFT", b, "LEFT", HD.PICK_PAD, 0)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.icon:SetTexture(STAT_ICON[token])
  b.name = Theme.Label(b, 12)
  b.name:SetJustifyH("LEFT")
  b.check = b:CreateTexture(nil, "OVERLAY")
  b.check:SetSize(HD.PICK_CHECK, HD.PICK_CHECK)
  b.check:SetPoint("RIGHT", b, "RIGHT", -HD.PICK_PAD, 0)
  Theme.SetIcon(b.check, "check", Theme.color.goldHi)
  b:SetScript("OnClick", function()
    if not GC.ForeverUpgrades.PickStat(prefs(), weightsCtx(), token) then return end
    -- Lit at once; the list weighs again when the clicking stops, as with a number typed.
    paint()
    rebuildSoon()
  end)
  b.token = token
  p.chips[token] = b
  return b
end

-- A picked stat's line: its name, and how much it matters beside the others as a switch, a segment for
-- each of PICK_SHARES ("×2").
function Pick.share(p, token)
  local row = p.shares[token]
  if row then return row end
  row = { frame = CreateFrame("Frame", nil, p.body), segs = {} }
  row.name = Theme.Label(row.frame, 12)
  row.name:SetJustifyH("LEFT")
  setColor(row.name, Theme.color.fg)
  row.track = CreateFrame("Frame", nil, row.frame)
  KP.sunkenTrack(row.track)
  local shares = GC.ForeverUpgrades.PICK_SHARES
  for i, share in ipairs(shares) do
    local b = Theme.Button(row.track, "segment", "badge")
    if b.SetGlow then b:SetGlow(false) end
    b:SetHeight(22)
    b:SetPoint("TOPLEFT", row.track, "TOPLEFT", HD.SEG_PAD + (i - 1) * (HD.PICK_SEG + HD.SEG_GAP), -HD.SEG_PAD)
    b:SetScript("OnClick", function()
      if not GC.ForeverUpgrades.PickStat(prefs(), weightsCtx(), token, share) then return end
      paint()
      rebuildSoon()
    end)
    row.segs[i] = b
  end
  row.track:SetSize(#shares * (HD.PICK_SEG + HD.SEG_GAP) - HD.SEG_GAP + 2 * HD.SEG_PAD, 22 + 2 * HD.SEG_PAD)
  row.track:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
  p.shares[token] = row
  return row
end

function Pick.hide(p)
  for _, b in pairs(p.chips) do b:Hide() end
  for _, row in pairs(p.shares) do row.frame:Hide() end
  for _, part in ipairs({ p.pickText, p.pickNone, p.pickCap, p.pickHint, p.pickWeapon, p.pickMore }) do part:Hide() end
end

-- The chips, their words and the picked stats' lines from `y` down, `inner` wide, w the stats picked.
-- Answers where the next part starts.
function Pick.paint(p, class, w, inner, y)
  local U, gold, ink = GC.ForeverUpgrades, Theme.color.gold, GC.Kit.Tokens.ink
  Pick.hide(p)
  local function words(fs, text, gap)
    put(fs, text)
    local h = wrapTo(fs, inner)
    at(fs, p.body, HD.PANEL_PAD, y)
    y = y + h + gap
  end
  words(p.pickText, GC.L["HERO spends your gold on the most of the stats you pick. Nothing else counts."], 8)
  local cellW = math.floor((inner - HD.PICK_GAP) / 2)
  local cells = {}
  for _, token in ipairs(U.PickTokens(class, w, state.allStats)) do
    local b, on = Pick.chip(p, token), w[token] ~= nil
    b.on = on
    b.fill:SetVertexColor(unpack(on and { gold[1], gold[2], gold[3], 0.14 } or ink(0.04)))
    b.ring:SetVertexColor(unpack(on and { gold[1], gold[2], gold[3], 0.7 } or ink(0.14)))
    b.check:SetShown(on)
    put(b.name, _G[U.TokenKey(token)] or token)
    setColor(b.name, on and Theme.color.goldHi or Theme.color.fgMuted)
    local nameX = HD.PICK_PAD + HD.PICK_ICON + HD.PICK_GAP
    local nameH = wrapTo(b.name, cellW - nameX - HD.PICK_PAD - HD.PICK_CHECK - HD.TINY)
    b.name:ClearAllPoints()
    b.name:SetPoint("LEFT", b, "LEFT", nameX, 0)
    cells[#cells + 1] = { frame = b, h = math.max(HD.PICK_H, nameH + 10) }
  end
  label(p.pickMore, state.allStats and GC.L["Fewer stats"] or GC.L["More stats"], 0)
  cells[#cells + 1] = { frame = p.pickMore, h = HD.PICK_H }
  for i = 1, #cells, 2 do
    local a, b = cells[i], cells[i + 1]
    local h = math.max(a.h, b and b.h or 0)
    at(a.frame, p.body, HD.PANEL_PAD, y, cellW, h)
    a.frame:Show()
    if b then
      at(b.frame, p.body, HD.PANEL_PAD + cellW + HD.PICK_GAP, y, cellW, h)
      b.frame:Show()
    end
    y = y + h + HD.PICK_GAP
  end
  y = y + 4
  local n = 0
  for _ in pairs(w) do n = n + 1 end
  if n == 0 then
    words(p.pickNone, GC.L["Pick at least one. Until then HERO looks for what your spec wants."], 6)
  elseif not w.DPS and U.FightsWithWeapon(class) then
    words(p.pickWeapon, GC.L["Your weapon gives way only to one that hits about as hard."], 6)
  end
  if n < 2 then return y end
  y = y + 4
  words(p.pickCap, GC.Util.Upper(GC.L["What matters more"]), 3)
  words(p.pickHint, GC.L["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."], 6)
  for _, token in ipairs(U.PickTokens(class, w, false)) do
    if w[token] then
      local row = Pick.share(p, token)
      for i, share in ipairs(U.PICK_SHARES) do
        -- A number of the player's own (/gc weights) between two of them lights none.
        local on = math.abs(w[token] / U.PICK_WEIGHTS[token] - share) < 0.001
        label(row.segs[i], ("×%g"):format(share), 0)
        row.segs[i]:SetWidth(HD.PICK_SEG)
        row.segs[i]:SetVariant(on and "primary" or "segment")
        row.segs[i].on = on
      end
      put(row.name, _G[U.TokenKey(token)] or token)
      local nameH = wrapTo(row.name, inner - (row.track:GetWidth() or 0) - HD.SMALL)
      row.name:ClearAllPoints()
      row.name:SetPoint("LEFT", row.frame, "LEFT", 0, 0)
      local h = math.max(row.track:GetHeight() or 0, nameH) + 6
      at(row.frame, p.body, HD.PANEL_PAD, y, inner, h)
      row.frame:Show()
      y = y + h
    end
  end
  return y
end

-- A talent tree as a small tab: its icon, its name and the points in it.
local function newTree(parent)
  local t = { frame = Theme.Card(parent, GC.Kit.Tokens.ink(0), GC.Kit.Tokens.ink(0.08), true) }
  t.icon = t.frame:CreateTexture(nil, "ARTWORK")
  t.icon:SetSize(HD.TREE_ICON, HD.TREE_ICON)
  t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  t.name = Theme.Label(t.frame, 11)
  t.name:SetJustifyH("CENTER")
  t.count = Theme.Num(t.frame, 10)
  t.count:SetJustifyH("CENTER")
  setColor(t.count, Theme.color.fgDim)
  return t
end

local function newWeights()
  local p = newPanel()
  p.rows, p.pool, p.boxes = {}, {}, {}
  p.trees = { newTree(p.body), newTree(p.body), newTree(p.body) }
  -- What HERO looks for, as a switch (chooseSource), and while Forever Leveling BiS weighs, the line
  -- that stands in for the stats.
  p.fromCap = Theme.Num(p.body, 9, true)
  p.fromCap:SetJustifyH("LEFT")
  setColor(p.fromCap, Theme.color.fgDim)
  p.source = CreateFrame("Frame", nil, p.body)
  KP.sunkenTrack(p.source)
  p.sources = {}
  for i, id in ipairs({ "goldcap", "flbis", "picks" }) do
    local b = Theme.Button(p.source, "segment", "badge")
    if b.SetGlow then b:SetGlow(false) end
    b:SetHeight(22)
    b:SetScript("OnClick", function() chooseSource(id) end)
    b.id = id
    p.sources[i] = b
  end
  p.flb = Theme.Label(p.body, 11)
  setColor(p.flb, Theme.color.fg)
  -- The stats the player picks (Pick): what they do, the chips, and the words under them.
  p.chips, p.shares = {}, {}
  p.pickText, p.pickNone, p.pickWeapon = Theme.Label(p.body, 11), Theme.Label(p.body, 11), Theme.Label(p.body, 10)
  p.pickHint = Theme.Label(p.body, 11)
  setColor(p.pickHint, Theme.color.fgMuted)
  setColor(p.pickText, Theme.color.fgMuted)
  setColor(p.pickNone, Theme.color.amber)
  setColor(p.pickWeapon, Theme.color.fgDim)
  p.pickCap = Theme.Num(p.body, 9, true)
  p.pickCap:SetJustifyH("LEFT")
  setColor(p.pickCap, Theme.color.fgDim)
  p.pickMore = Theme.Button(p.body, "ghost", "badge")
  p.pickMore:SetHeight(HD.PICK_H)
  p.pickMore:SetScript("OnClick", function()
    state.allStats = not state.allStats
    paint()
  end)
  -- A rogue's main hand: the two ways it is used, in the sunken track of a two-way switch
  -- (Theme.Parts.sunkenTrack), the one in force filled gold.
  p.style = { cap = Theme.Num(p.body, 9, true), hint = Theme.Label(p.body, 10) }
  setColor(p.style.cap, Theme.color.fgDim)
  setColor(p.style.hint, Theme.color.fgDim)
  -- Under the stats, when the character's DPS model set some of them (WeightsFor): where they come from.
  p.derived = Theme.Label(p.body, 10)
  setColor(p.derived, Theme.color.fgDim)
  p.style.switch = CreateFrame("Frame", nil, p.body)
  KP.sunkenTrack(p.style.switch)
  for _, id in ipairs({ "sinister", "backstab" }) do
    local b = Theme.Button(p.style.switch, "segment", "badge")
    if b.SetGlow then b:SetGlow(false) end
    b:SetHeight(22)
    b:SetScript("OnClick", function() setStyle(id) end)
    p.style[id] = b
  end
  p.secondary:SetScript("OnClick", function()
    local prefsNow, class = prefs(), select(2, classOf())
    if not (prefsNow and class) then return end
    GC.ForeverUpgrades.SetWeights(prefsNow, class, weightsCtx(), nil)
    prefsNow.heroStyle = nil
    for _, well in pairs(p.boxes) do
      well.box:ClearFocus()
      well:SetBad(false)
    end
    Hero.RefreshIfShown(true, "weights")
  end)
  return p
end

-- The talent trees, three small tabs across the body, the spec's framed gold: answers their height.
local function paintTrees(p, inner, y)
  local trees = GC.HeroView.Trees((state.r or {}).heroSpec, select(2, classOf()))
  if #trees == 0 then
    for _, t in ipairs(p.trees) do t.frame:Hide() end
    return 0
  end
  local w = math.floor((inner - 2 * HD.SMALL) / 3)
  local gold = Theme.color.gold
  local h = HD.TREE_H
  for i, t in ipairs(p.trees) do
    local tree = trees[i] or { name = "", spent = 0 }
    local on = tree.on
    if tree.icon then t.icon:SetTexture(tree.icon) else t.icon:SetTexture(134400) end
    if t.icon.SetDesaturated then t.icon:SetDesaturated(not on) end
    t.icon:SetAlpha(on and 1 or 0.45)
    put(t.name, tree.name)
    setColor(t.name, on and Theme.color.goldHi or Theme.color.fgDim)
    put(t.count, tree.spent == 1 and GC.L["1 point"] or GC.L["%d points"]:format(tree.spent))
    t.frame:SetTint(on and { gold[1], gold[2], gold[3], 0.08 } or GC.Kit.Tokens.ink(0),
      on and { gold[1], gold[2], gold[3], 0.7 } or GC.Kit.Tokens.ink(0.08))
    local nh = wrapTo(t.name, w - 8)
    local ph = heightOf(t.count)
    h = math.max(h, 7 + HD.TREE_ICON + 3 + nh + 2 + ph + 6)
  end
  for i, t in ipairs(p.trees) do
    at(t.frame, p.body, HD.PANEL_PAD + (i - 1) * (w + HD.SMALL), y, w, h)
    t.icon:ClearAllPoints()
    t.icon:SetPoint("TOP", t.frame, "TOP", 0, -7)
    at(t.name, t.frame, 4, 7 + HD.TREE_ICON + 3)
    t.count:ClearAllPoints()
    t.count:SetPoint("TOP", t.name, "BOTTOM", 0, -2)
    t.count:SetWidth(w - 8)
    t.frame:Show()
  end
  return h
end

-- The switch of what HERO looks for: its heading, then what the spec wants by GoldCap, by Forever
-- Leveling BiS while it can weigh (`flb`), and the stats the player picks (`picks`: the client names the
-- character, so they can be kept), the one in force (`chosen`) filled gold. Side by side while their
-- words fit, else one under the other. Answers its height.
local function paintSource(p, inner, y, chosen, flb, picks)
  put(p.fromCap, GC.Util.Upper(GC.L["HERO looks for"]))
  local capH = heightOf(p.fromCap)
  at(p.fromCap, p.body, HD.PANEL_PAD, y)
  local words = { goldcap = flb and "GoldCap" or GC.L["What my spec wants"], flbis = flb and GC.ForeverUpgrades.FLB_NAME or nil,
    picks = picks and GC.L["Stats I pick"] or nil }
  local on = {}
  for _, b in ipairs(p.sources) do
    b:SetShown(words[b.id] ~= nil)
    if words[b.id] then on[#on + 1] = b end
  end
  local part = math.floor((inner - 2 * HD.SEG_PAD - (#on - 1) * HD.SEG_GAP) / #on)
  local beside = true
  for _, b in ipairs(on) do
    label(b, words[b.id], 0)
    if (b:GetWidth() or 0) > part then beside = false end
  end
  local x, sy = HD.SEG_PAD, HD.SEG_PAD
  for _, b in ipairs(on) do
    b:SetVariant(chosen == b.id and "primary" or "segment")
    b:SetWidth(beside and part or inner - 2 * HD.SEG_PAD)
    at(b, p.source, x, sy)
    if beside then x = x + part + HD.SEG_GAP else sy = sy + 22 + HD.SEG_GAP end
  end
  local trackH = 2 * HD.SEG_PAD + (beside and 22 or #on * 22 + (#on - 1) * HD.SEG_GAP)
  at(p.source, p.body, HD.PANEL_PAD, y + capH + 4, inner, trackH)
  p.fromCap:Show()
  p.source:Show()
  return capH + 4 + trackH
end

panelPaint.weights = function(p, width)
  local className, class = classOf()
  local colour = classColour(class)
  local U, ctx = GC.ForeverUpgrades, weightsCtx()
  -- The stats the player picks, once they are what HERO looks for (picking), picked yet or not.
  local canPick = ctx ~= nil and ctx.char ~= nil and prefs() ~= nil
  local picked, picking = U.Picks(prefs(), ctx)
  picking = canPick and picking
  -- The class's own icon, as the header draws it; the strength icon where the client has no such atlas.
  local bodyW = paintHead(p, width, {
    atlas = classAtlas(class), file = STAT_ICON.STR, edge = colour, titleColor = colour,
    title = GC.L["What counts for a %s"]:format(className or ""),
    sub = picking and GC.L["The list changes as you click"]
      or (state.r or {}).source ~= "flbis" and GC.L["The list changes as you type"] or "" })
  local inner = bodyW - 2 * HD.PANEL_PAD
  -- The weights in force: with no table of the player's own, those the character's DPS model sets
  -- (derived), shown to two decimals.
  local weights, derived = {}, nil
  if class then
    weights, derived = U.WeightsFor(prefs() or {}, class, state.r and state.r.model, ctx)
  end
  local y = 4
  -- What HERO looks for, the switch. While Forever Leveling BiS weighs, its line and no stats. Chosen
  -- but no score came back (Current's fallback): the line says so above GoldCap's weights, which are
  -- the ones in force.
  local r = state.r or {}
  local flb = not picking and r.source == "flbis" and r.flbSpec ~= nil
  local chosen = not picking and r.flbSpec ~= nil and (U.WeightSource(prefs(), ctx)) == "flbis"
  if r.flbSpec or canPick then
    y = y + paintSource(p, inner, y, picking and "picks" or chosen and "flbis" or "goldcap", r.flbSpec ~= nil, canPick) + 10
  else
    p.fromCap:Hide()
    p.source:Hide()
  end
  -- The talent trees say whose weights the spec's are; picked stats are no spec's.
  if picking then
    for _, t in ipairs(p.trees) do t.frame:Hide() end
  else
    local th = paintTrees(p, inner, y)
    if th > 0 then y = y + th + 10 end
  end
  p.flb:SetShown(chosen)
  if chosen then
    put(p.flb, flb
      and GC.L["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"]:format(U.SpecName(r.flbSpec))
      or GC.L["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."])
    local fh = wrapTo(p.flb, inner)
    at(p.flb, p.body, HD.PANEL_PAD, y)
    y = y + fh + 6
  end
  -- A row per stat, kept by its stat (p.pool) and laid out in this paint's order (p.rows): every
  -- one hidden first, so a stat that moved up the list or dropped off it is never left showing.
  for _, row in pairs(p.pool) do row.frame:Hide() end
  p.rows = {}
  local model = state.r and state.r.model or nil
  local roleWeights = type(model) == "table" and model.kind == "role" and model.weights or nil
  local byRole = derived and roleWeights ~= nil
  local computed = derived and U.Computed(model) or {}
  local modelWeights = class and model and (U.WeightsFor(nil, class, model, nil)) or {}
  local entries = {}
  if picking then
    y = Pick.paint(p, class, picked, inner, y)
  else
    Pick.hide(p)
    if not flb then entries = weightTokens(class, weights, roleWeights) end
  end
  for i, entry in ipairs(entries) do
    local row = p.pool[entry.token] or newWeightRow(p, entry.token)
    p.pool[entry.token] = row
    p.rows[i] = row
    KP.PaintIcon(row.icon, nil, STAT_ICON[entry.token])
    local key = U.TokenKey(entry.token)
    put(row.name, _G[key] or entry.token)
    put(row.hint, GC.L[(entry.token == "DPS" and HANDS_HINT[class]) or STAT_HINT[entry.token]])
    -- While the player is not typing in it, the box holds the weight in force and is no longer red.
    local box = row.box
    if not (box.box.HasFocus and box.box:HasFocus()) then
      box.bad = nil
      local w = weights[entry.token]
      local shape = computed[entry.token] and "%.2f" or "%g"
      box.box:SetText(w and shape:format(w) or "0")
    end
    local gold = Theme.color.gold
    if not box.bad then
      box:SetTint(nil, entry.top and { gold[1], gold[2], gold[3], 0.65 } or GC.Kit.Tokens.ink(0.14))
    end
    local hint = worthHint(entry.token, model, modelWeights, weights)
    local worthW = 0
    if hint then
      put(row.worth, hint)
      worthW = hug(row.worth) + HD.SMALL
    else
      row.worth:Hide()
    end
    local textX = HD.PANEL_ICON + 9
    local textW = inner - textX - HD.BOX_W - HD.GAP - worthW
    local nh, hh = wrapTo(row.name, textW), wrapTo(row.hint, textW)
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", row.frame, "TOPLEFT", textX, -5)
    row.hint:ClearAllPoints()
    row.hint:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -1)
    row.worth:ClearAllPoints()
    row.worth:SetPoint("RIGHT", row.frame, "RIGHT", -(HD.BOX_W + HD.SMALL), 0)
    local h = math.max(HD.PANEL_ICON, nh + 1 + hh) + 10
    at(row.frame, p.body, HD.PANEL_PAD, y, inner, h)
    row.frame:Show()
    y = y + h
  end
  if derived and not flb and not picking then
    y = y + 8
    -- A role's model says which spec and role it weighs for, in the client's own name for the tree.
    local spec = (state.r or {}).heroSpec
    local role = spec and GC.HeroSpec and GC.HeroSpec.ROLE_WORDS[spec.role]
    if byRole and role and spec.name then
      put(p.derived, GC.L["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."]:format(spec.name, GC.L[role]))
    elseif byRole and role then
      put(p.derived, GC.L["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."]:format(GC.L[role]))
    else
      put(p.derived, GC.L["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."])
    end
    local dh = wrapTo(p.derived, inner)
    at(p.derived, p.body, HD.PANEL_PAD, y)
    y = y + dh
  else
    p.derived:Hide()
  end

  local st = p.style
  local style = state.r and state.r.style
  local rogue = class == "ROGUE"
  for _, part in ipairs({ st.cap, st.hint, st.switch }) do part:SetShown(rogue) end
  if rogue then
    y = y + 10
    put(st.cap, GC.Util.Upper(_G.INVTYPE_WEAPONMAINHAND or ""))
    at(st.cap, p.body, HD.PANEL_PAD, y)
    y = y + heightOf(st.cap) + 5
    label(st.sinister, GC.L["Sword, mace, fist"], 0)
    label(st.backstab, GC.L["Dagger"], 0)
    local half = math.floor((inner - 6) / 2)
    local beside = math.max(st.sinister:GetWidth() or 0, st.backstab:GetWidth() or 0) <= half
    st.sinister:ClearAllPoints()
    st.sinister:SetPoint("TOPLEFT", st.switch, "TOPLEFT", 2, -2)
    st.backstab:ClearAllPoints()
    if beside then
      st.backstab:SetPoint("LEFT", st.sinister, "RIGHT", 2, 0)
      st.switch:SetSize(inner, 26)
    else
      st.backstab:SetPoint("TOPLEFT", st.sinister, "BOTTOMLEFT", 0, -2)
      st.switch:SetSize(inner, 50)
    end
    for _, id in ipairs({ "sinister", "backstab" }) do
      st[id]:SetWidth(beside and half or inner - 4)
      st[id]:SetVariant((style or "sinister") == id and "primary" or "segment")
    end
    at(st.switch, p.body, HD.PANEL_PAD, y)
    y = y + (beside and 26 or 50) + 5
    put(st.hint, GC.L["From the weapon in your main hand. Backstab needs a dagger."])
    local hh = wrapTo(st.hint, inner)
    at(st.hint, p.body, HD.PANEL_PAD, y)
    y = y + hh
  end
  p.body:SetHeight(math.max(1, y + HD.PANEL_PAD))
  label(p.secondary, GC.L["Reset to %s"]:format(className or ""), 0)
  label(p.primary, GC.L["DONE"], 0)
end

-- The mount panel -----------------------------------------------------------------------------

-- The riding cost the player typed, taken as the box loses focus (Enter, Escape, a click away): an
-- empty box is the trainer's price again (GoldCapDB.forever.mountCost cleared, as /gc mount clear);
-- one that cannot be read stays red and changes nothing.
local function applyCost(well)
  local p = prefs()
  if not p then return end
  local text = trim(well.box:GetText())
  if text == "" then
    p.mountCost = nil
  else
    local copper = GC.ForeverRoad.ParseMoney(text)
    if not copper then well:SetBad(true) return end
    p.mountCost = copper
  end
  well:SetBad(false)
  state.roadDirty = true
  paint()
end

-- A line of the mount panel: an icon, its words with a smaller line under them, and at the right an
-- amount or a button.
local function newMountLine(body, file)
  local l = { frame = CreateFrame("Frame", nil, body) }
  l.icon = KP.NewIcon(l.frame, HD.LINE_ICON)
  l.icon.edge:SetPoint("LEFT", l.frame, "LEFT", 0, 0)
  l.file = file
  l.text = Theme.Label(l.frame, 12)
  setColor(l.text, Theme.color.fgMuted)
  l.small = Theme.Label(l.frame, 10)
  setColor(l.small, Theme.color.fgDim)
  l.amount = Theme.Num(l.frame, 12, true)
  setColor(l.amount, Theme.color.fg)
  local rc = Theme.color.border
  l.rule = l.frame:CreateTexture(nil, "ARTWORK")
  l.rule:SetColorTexture(rc[1], rc[2], rc[3], rc[4] or 0.06)
  l.rule:SetHeight(1)
  l.rule:SetPoint("BOTTOMLEFT")
  l.rule:SetPoint("BOTTOMRIGHT")
  return l
end

local function newMount()
  local p = newPanel()
  local b = p.body
  p.big = Theme.Num(b, 16, true)
  p.big:SetJustifyH("LEFT")
  setColor(p.big, Theme.color.fg)
  p.bar = CreateFrame("Frame", nil, b)
  local track = Theme.SlicedTexture(p.bar, "BACKGROUND", Theme.MEDIA .. "bar.png", GC.Kit.Tokens.ink(0.07), 2)
  track:SetAllPoints()
  local gold = Theme.color.gold
  p.bar.gold = Theme.SlicedTexture(p.bar, "ARTWORK", Theme.MEDIA .. "bar.png", gold, 2)
  p.bar.gold:SetPoint("TOPLEFT")
  p.bar.gold:SetPoint("BOTTOMLEFT")
  p.bar.bags = Theme.SlicedTexture(p.bar, "ARTWORK", Theme.MEDIA .. "bar.png", { gold[1], gold[2], gold[3], 0.5 }, 2)
  p.bar.bags:SetPoint("TOPLEFT", p.bar.gold, "TOPRIGHT")
  p.bar.bags:SetPoint("BOTTOMLEFT", p.bar.gold, "BOTTOMRIGHT")
  p.lines = { carry = newMountLine(b, ICON.carry), bags = newMountLine(b, ICON.bags), gain = newMountLine(b, ICON.bags) }
  p.sell = Theme.Button(p.lines.gain.frame, "ghost", "plaque")
  p.sell:SetHeight(HD.BTN_H)
  p.sell:SetPoint("RIGHT", p.lines.gain.frame, "RIGHT", 0, 0)
  p.sell:SetScript("OnClick", function() if GC.Sniper and GC.Sniper.ShowView then GC.Sniper.ShowView("sell") end end)
  p.pace = Theme.Card(b, Theme.color.panel, { gold[1], gold[2], gold[3], 0.3 }, true)
  p.pace:SetTint({ gold[1], gold[2], gold[3], 0.08 }, nil)
  p.pace.text = Theme.Label(p.pace, 12)
  setColor(p.pace.text, Theme.color.fgMuted)
  p.costLabel = Theme.Num(b, 9, true)
  p.costLabel:SetJustifyH("LEFT")
  setColor(p.costLabel, Theme.color.fgDim)
  p.costHint = Theme.Label(b, 10)
  setColor(p.costHint, Theme.color.fgDim)
  p.cost = newWell(b, HD.COST_W)
  p.cost.box:SetScript("OnTextChanged", function(self, byUser)
    if not byUser then return end
    local text = trim(self:GetText())
    p.cost:SetBad(text ~= "" and GC.ForeverRoad.ParseMoney(text) == nil)
  end)
  p.cost.box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  p.cost.box:SetScript("OnEditFocusLost", function() applyCost(p.cost) end)
  p.secondary:SetScript("OnClick", function() GC.ForeverRoad.Slash("share") end)
  return p
end

local function paintLine(l, width, text, small, amount)
  KP.PaintIcon(l.icon, nil, l.file)
  put(l.text, text)
  if small then put(l.small, small) else l.small:Hide() end
  local amountW = 0
  if amount then put(l.amount, amount); amountW = hug(l.amount) else l.amount:Hide() end
  local textX = HD.LINE_ICON + 8
  local textW = width - textX - amountW - HD.GAP
  local th = wrapTo(l.text, textW)
  local sh = small and wrapTo(l.small, textW) or 0
  l.text:ClearAllPoints()
  l.text:SetPoint("TOPLEFT", l.frame, "TOPLEFT", textX, -6)
  l.small:ClearAllPoints()
  l.small:SetPoint("TOPLEFT", l.text, "BOTTOMLEFT", 0, -1)
  l.amount:ClearAllPoints()
  l.amount:SetPoint("RIGHT", l.frame, "RIGHT", 0, 0)
  local h = math.max(HD.LINE_ICON, th + (sh > 0 and sh + 1 or 0)) + 12
  l.frame:SetSize(width, h)
  l.frame:Show()
  return h
end

panelPaint.mount = function(p, width)
  local s = state.road or {}
  local bodyW = paintHead(p, width, { file = ICON.mount, title = GC.L["Gold for your mount"],
    sub = GC.L["Riding at level 40"] })
  local inner = bodyW - 2 * HD.PANEL_PAD
  local money, bags = s.money or moneyOf(), s.bags or 0
  local have, cost = money + bags, tonumber(s.cost) or 0
  local y = 4
  put(p.big, GC.L["%s of %s"]:format(coins(have), coins(cost)))
  local bh = wrapTo(p.big, inner)
  at(p.big, p.body, HD.PANEL_PAD, y)
  y = y + bh + 8
  at(p.bar, p.body, HD.PANEL_PAD, y, inner, 8)
  local share = cost > 0 and math.min(1, money / cost) or 0
  local bagShare = cost > 0 and math.min(1 - share, bags / cost) or 0
  p.bar.gold:SetWidth(math.max(1, inner * share))
  p.bar.gold:SetShown(share > 0)
  p.bar.bags:SetWidth(math.max(1, inner * bagShare))
  p.bar.bags:SetShown(bagShare > 0)
  y = y + 8 + 6
  local lines = p.lines
  local function place(l, h)
    at(l.frame, p.body, HD.PANEL_PAD, y)
    y = y + h
  end
  place(lines.carry, paintLine(lines.carry, inner, GC.L["Gold you carry"], nil, coins(money)))
  place(lines.bags, paintLine(lines.bags, inner, GC.L["Your bags"],
    GC.L["Each stack at the better of a vendor and the AH"], coins(bags)))
  if (s.gainItems or 0) > 0 and (s.gain or 0) > 0 then
    label(p.sell, GC.L["OPEN SELL"], 0)
    local sellW = (p.sell:GetWidth() or 0) + HD.GAP
    local h = paintLine(lines.gain, inner - sellW, GC.L["%d items fetch more on the AH"]:format(s.gainItems),
      GC.L["%s more than a vendor pays"]:format(coins(s.gain)), nil)
    lines.gain.frame:SetSize(inner, h)
    place(lines.gain, h)
  else
    lines.gain.frame:Hide()
  end
  -- The pace: the forecast sentence of /gc mount (GC.ForeverRoad.Lines' second), and what the
  -- pieces on the list leave toward it.
  local words = {}
  local roadLines = s.cost and GC.ForeverRoad.Lines(s) or {}
  if roadLines[2] then words[#words + 1] = roadLines[2] end
  local n, spent = listTotals()
  if n == 1 then
    words[#words + 1] = GC.L["The upgrade on your list leaves %s toward it."]:format(coins(have - spent))
  elseif n > 1 then
    words[#words + 1] = GC.L["The %d upgrades on your list leave %s toward it."]:format(n, coins(have - spent))
  end
  if #words > 0 then
    y = y + 9
    put(p.pace.text, table.concat(words, " "))
    local ph = wrapTo(p.pace.text, inner - 18)
    at(p.pace.text, p.pace, 9, 8)
    at(p.pace, p.body, HD.PANEL_PAD, y, inner, ph + 16)
    p.pace:Show()
    y = y + ph + 16
  else
    p.pace:Hide()
  end
  y = y + 10
  put(p.costLabel, GC.Util.Upper(GC.L["Riding cost"]))
  put(p.costHint, GC.L["%s at the trainer. Type your own after a discount."]:format(coins(GC.ForeverRoad.C.RIDING_COST)))
  local textW = inner - HD.COST_W - HD.GAP
  local lh, hh = wrapTo(p.costLabel, textW), wrapTo(p.costHint, textW)
  at(p.costLabel, p.body, HD.PANEL_PAD, y)
  p.costHint:ClearAllPoints()
  p.costHint:SetPoint("TOPLEFT", p.costLabel, "BOTTOMLEFT", 0, -2)
  local rowH = math.max(24, lh + 2 + hh)
  p.cost:ClearAllPoints()
  p.cost:SetPoint("TOPRIGHT", p.body, "TOPRIGHT", -HD.PANEL_PAD, -(y + math.floor((rowH - 24) / 2)))
  -- The player's own cost, or nothing while the trainer's price stands (the line above names it).
  local own = (prefs() or {}).mountCost
  if not p.cost.bad then fill(p.cost, type(own) == "number" and own > 0 and GC.ForeverRoad.Plain(own) or "") end
  y = y + rowH
  p.body:SetHeight(math.max(1, y + HD.PANEL_PAD))
  label(p.secondary, GC.L["Share in chat"], 0)
  label(p.primary, GC.L["DONE"], 0)
end

local PANEL_NEW = { weights = newWeights, mount = newMount }

-- The open panel over the tab's right side; the others shut.
local function paintPanels()
  view.panels = view.panels or {}
  for key, p in pairs(view.panels) do
    if key ~= state.panel and p:IsShown() then
      if p.slider then p.slider:Shut() else p:Hide() end
    end
  end
  local key = state.panel
  if not key then return end
  local p = view.panels[key]
  if not p then
    p = PANEL_NEW[key]()
    view.panels[key] = p
  end
  local w = panelWidth()
  p:SetWidth(w)
  placePanel(p)
  panelPaint[key](p, w)
  record("panel", (view.width or HD.WIDTH) - w, 0, w, view.height or HD.HEIGHT)
  if p.slider then p.slider:Open() else p:Show() end
end

--- Opens the panel `key` ("weights" or "mount"), or shuts it when it is the one open; nil shuts
--- whichever is.
function Hero.TogglePanel(key)
  if key ~= nil and state.panel == key then key = nil end
  state.panel = key
  if key then state.guide = false end
  paint()
end

-- The guide ---------------------------------------------------------------------------------

-- How the tab works, over its right side in a side panel's look: up on every Show until the player
-- presses "Got it" (prefs.heroGuide, account-wide as the other Forever prefs), and from "?" in the
-- header after. Four steps, each with the picture of what it names: a slot of the strip with its
-- figure, a row's box and GoldCap's star, the gold carried, and BUY as the rail draws it.
local function newGuide()
  local p = newPanel()
  -- Under the side panels (newPanel's +20), over the list.
  p:SetFrameLevel((view.container:GetFrameLevel() or 0) + 10)
  -- It takes no keys: Escape stays the window's.
  if p.EnableKeyboard then p:EnableKeyboard(false) end
  p:SetScript("OnKeyDown", nil)
  p:SetScript("OnKeyUp", nil)
  p.close:Hide()
  p.secondary:Hide()
  p.primary:SetScript("OnClick", function() Hero.CloseGuide(true) end)
  local green, dim = Theme.color.green, Theme.color.fgDim
  local function step()
    local st = { frame = CreateFrame("Frame", nil, p.body) }
    st.art = CreateFrame("Frame", nil, st.frame)
    st.art:SetSize(HD.GUIDE_COL, HD.GUIDE_ICON + 2 * HD.RING)
    st.text = Theme.Label(st.frame, 12)
    st.text:SetJustifyH("LEFT")
    setColor(st.text, Theme.color.fgMuted)
    return st
  end
  local function icon(st)
    st.icon = KP.NewIcon(st.art, HD.GUIDE_ICON)
    st.icon.edge:SetPoint("LEFT", st.art, "LEFT", HD.RING, 0)
  end
  -- 1. A slot of the strip on the list: an item's art in a green ring.
  local slot = step()
  icon(slot)
  slot.ring = slot.art:CreateTexture(nil, "BORDER", nil, -2)
  slot.ring:SetColorTexture(green[1], green[2], green[3], 0.8)
  slot.ring:SetPoint("TOPLEFT", slot.icon.edge, "TOPLEFT", -1, 1)
  slot.ring:SetPoint("BOTTOMRIGHT", slot.icon.edge, "BOTTOMRIGHT", 1, -1)
  -- 2. A row's box, and GoldCap's star beside it.
  local plus = step()
  plus.box = Theme.ShapeTexture(plus.art, "ARTWORK", "chip", { dim[1], dim[2], dim[3], 0.9 }, true)
  plus.box:SetSize(HD.BOX - 4, HD.BOX - 4)
  plus.box:SetPoint("LEFT", plus.art, "LEFT", HD.RING, 0)
  plus.glyph = plus.art:CreateTexture(nil, "OVERLAY")
  plus.glyph:SetSize(HD.BOX_GLYPH - 1, HD.BOX_GLYPH - 1)
  plus.glyph:SetPoint("CENTER", plus.box, "CENTER", 0, 0)
  Theme.SetIcon(plus.glyph, "plus", Theme.color.fg)
  plus.star = plus.art:CreateTexture(nil, "OVERLAY")
  plus.star:SetSize(HD.STAR_W, HD.STAR_H)
  plus.star:SetPoint("LEFT", plus.box, "RIGHT", HD.STAR_GAP, 0)
  paintStar(plus.star)
  -- 3. The gold carried.
  local coin = step()
  icon(coin)
  -- 4. BUY as the rail draws it: the client's item icon in Classic, the kit's cart in the others.
  local buy = step()
  local plate = Theme.Plate and Theme.Plate()
  if plate and plate.client then
    icon(buy)
  else
    buy.glyph = buy.art:CreateTexture(nil, "ARTWORK")
    buy.glyph:SetSize(HD.GUIDE_GLYPH, HD.GUIDE_GLYPH)
    buy.glyph:SetPoint("LEFT", buy.art, "LEFT", HD.RING + 4, 0)
    Theme.SetIcon(buy.glyph, "buy", Theme.color.fg)
  end
  p.steps = { slot, plus, coin, buy }
  return p
end

-- The guide at `width`: its head, then the steps down its body, each as tall as its words or its
-- picture, the body scrolling when the panel is shorter than they are.
local function paintGuide(p, width)
  local bodyW = paintHead(p, width, { file = Theme.CLASSIC.icons.hero, edge = Theme.color.gold,
    titleColor = Theme.color.goldHi, title = GC.L["How HERO works"],
    sub = GC.L["HERO: gear upgrades for your character from the auction house"] })
  local steps = p.steps
  KP.PaintIcon(steps[1].icon, nil, ICON.boots)
  KP.PaintIcon(steps[3].icon, nil, ICON.carry)
  if steps[4].icon then KP.PaintIcon(steps[4].icon, nil, Theme.CLASSIC.icons.buy) end
  local words = {
    GC.L["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."],
    GC.L["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."],
    GC.L["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."],
    GC.L["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."],
  }
  local inner = bodyW - 2 * HD.PANEL_PAD
  local textX = HD.GUIDE_COL + HD.GAP
  local artH = HD.GUIDE_ICON + 2 * HD.RING
  local y = 4
  for i, st in ipairs(steps) do
    put(st.text, words[i])
    local th = wrapTo(st.text, inner - textX)
    local h = math.max(artH, th) + 2 * HD.GUIDE_PAD
    at(st.frame, p.body, HD.PANEL_PAD, y, inner, h)
    st.art:ClearAllPoints()
    st.art:SetPoint("LEFT", st.frame, "LEFT", 0, 0)
    at(st.text, st.frame, textX, math.floor((h - th) / 2))
    y = y + h
  end
  p.body:SetHeight(math.max(1, y + HD.PANEL_PAD))
  label(p.primary, GC.L["Got it"], 0)
end

-- The guide over the tab's right side while it is up; else away.
local function paintGuideIfUp()
  if not state.guide then
    if view.guide then view.guide:Hide() end
    return
  end
  view.guide = view.guide or newGuide()
  local w = panelWidth()
  view.guide:SetWidth(w)
  placePanel(view.guide)
  paintGuide(view.guide, w)
  view.guide:Show()
end

--- "?": the guide over the tab's right side, a side panel open shut so it is what the player sees;
--- or, while it is up, away again.
function Hero.ToggleGuide()
  state.guide = not state.guide
  if state.guide then state.panel = nil end
  paint()
end

--- The guide away; `learned` ("Got it") remembers that the player has read it, so it no longer comes
--- up by itself.
function Hero.CloseGuide(learned)
  local p = prefs()
  if learned and p then p.heroGuide = true end
  state.guide = false
  paint()
end

-- The whole tab -------------------------------------------------------------------------------

local function currentWidth()
  local w = view.container:GetWidth()
  if w and w > 0 then view.width = w end
  return view.width or HD.WIDTH
end

local function currentHeight()
  local h = view.container:GetHeight()
  if h and h > 0 then view.height = h end
  return view.height or HD.HEIGHT
end

-- The overview as the live service holds it now: read once a paint.
local function overview()
  local L = service()
  return L and L.Overview and L.Overview() or nil
end

-- The client's answers for what is worn and what each piece gives (the service's driver), or nil.
local function gearOf()
  local L = service()
  return L and L.Driver and L.Driver() or nil
end

-- What `owner` shows now: a row's piece (an option's too), or the piece of a slot of the strip.
local function pieceOf(owner)
  if owner.data then return owner.data end
  local cell = owner.cell
  return cell and state.vm and state.vm.bySlot and state.vm.bySlot[cell.slot] or nil
end

local function pieceKey(row)
  local o = row and row.offer
  return row and (row.kind or "") .. "|" .. tostring(o and (o.itemString or o.link) or row.worn) or nil
end

-- After a paint, the hover stays as it is while its owner shows the same piece, else it goes.
local function keepHover()
  local h = view.hover
  if not h then return end
  local owner = h.owner
  if not owner:IsVisible() then return hideHover() end
  if h.row.kind == "worn" then
    if owner.tipLink ~= h.row.worn or (owner.cell and owner.cell.row) then hideHover() end
    return
  end
  if h.row.kind == "set" then
    local pl = state.vm and state.vm.plate
    if pl and pl.stats then paintSetCard(view.setCard, pl.stats) else hideHover() end
    return
  end
  local now = pieceOf(owner)
  if now and pieceKey(now) == pieceKey(h.row) then h.row = now else hideHover() end
end

-- GetTime, or nil (no pacing without a clock).
local function clock()
  local t = _G.GetTime
  return type(t) == "function" and t() or nil
end

-- Whether the list shows the same rows as `vm` would: each row the same slot and the same piece, or a
-- skeleton the answer fills in place; the lines below them the same. Values may differ.
local function rowKey(d)
  local o = d.offer
  return (d.kind or "") .. "|" .. tostring(d.slot) .. "|" .. tostring(o and (o.itemString or o.link) or d.worn or "")
end

local function sameRows(was, now)
  if not (was and now) or #was.rows ~= #now.rows or #was.stale ~= #now.stale then return false end
  for i, a in ipairs(was.rows) do
    local b = now.rows[i]
    if a.kind == "skeleton" then
      if a.slot ~= b.slot then return false end
    elseif rowKey(a) ~= rowKey(b) then
      return false
    end
  end
  for i, a in ipairs(was.stale) do
    if a.itemID ~= now.stale[i].itemID then return false end
  end
  return true
end

-- The cursor is over the list's card (its rows, its headings).
local function listOver()
  local f = view.list and view.list.frame
  return f ~= nil and f.IsMouseOver ~= nil and f:IsMouseOver() == true
end

local watchList -- forward: paints a held list once the cursor leaves it (below)

-- The whole tab from the last answer. `mayHold` (an answer the player did not ask for): while the
-- cursor is over the list, a list that would show other rows (a row's piece changed, a row came or
-- went, an open slot's pieces moved) keeps the rows it shows, and is painted once the cursor leaves
-- it; the rest of the tab (the top, the plate or the weigh line, the strip) and a list that keeps
-- its rows (a skeleton filled, a figure or a price moved) are painted at once.
paint = function(mayHold)
  if not (view.container and view.top) then return end
  if Prof.on then Prof.Push("paint") end
  -- The newest answer the service handed over, whoever paints.
  if state.pending then
    state.r, state.now = state.pending.r, state.pending.now
    state.pending = nil
  end
  state.dirty, state.paintedAt = false, clock()
  view.paints = (view.paints or 0) + 1
  local r = state.r or { slots = {}, loading = 0 }
  local width, height = currentWidth(), currentHeight()
  view.rects = {}
  if state.roadDirty then readRoad() end
  readList()
  local vm = GC.HeroView.Build(overview(), { r = r, lines = state.lines, bought = state.bought, level = levelOf(),
    open = state.open, chosen = chosenSlots(), gear = gearOf() })
  state.vm = vm
  -- A piece the set's stats wait on is asked for; its data paints them (Hero.OnItemInfo).
  view.setWaits = vm.plate and vm.plate.statsWait or nil
  for id in pairs(view.setWaits or {}) do loaded(id) end
  local hold = mayHold == true and state.listVm ~= nil and listOver() and not sameRows(state.listVm, vm)
  lightOff()
  local y = layoutTop(vm, r, width) + HD.GAP
  local ready = vm.state == "ready"
  local weighing = vm.state == "loading"
  view.plate.frame:SetShown(ready)
  view.weigh.frame:SetShown(weighing)
  view.message.frame:SetShown(not ready and not weighing)
  if ready then
    y = y + layoutPlate(vm, width, y) + HD.GAP
  elseif weighing then
    y = y + layoutWeigh(vm, r, width, y) + HD.GAP
  else
    y = y + layoutMessage(vm, width, y) + HD.GAP
  end
  y = y + layoutStrip(vm, width, y) + HD.GAP
  -- A held list keeps its rows, under the strip wherever the strip now stands.
  if hold then
    state.dirty = true
    watchList()
    layoutList(state.listVm, width, y, height)
  else
    layoutList(vm, width, y, height)
    state.listVm = vm
  end
  paintGuideIfUp()
  paintPanels()
  -- A repaint under a still cursor (the player's own click) can hand the hovered row or slot another
  -- piece, or take it away: its tooltips go, and come back as the cursor moves. One that still shows
  -- the same piece keeps them as they are.
  local owner = GameTooltip and GameTooltip:IsShown() and GameTooltip.GetOwner and GameTooltip:GetOwner() or nil
  if type(owner) == "table" and owner.isHeroPiece then GameTooltip:Hide() end
  keepHover()
  if Prof.on then Prof.Pop() end
end

-- Nothing moves under the cursor. What the tab did not ask for (an answer of the live service, the
-- bags, an item's data arriving) is painted at most every PACE_S, the last one then, and its list
-- waits while the cursor is over it if it would show other rows (paint's `mayHold`); the client's
-- own IsMouseOver is asked every frame while one waits (a row's OnLeave alone misses a cursor
-- leaving through a panel, or the window closing under it). The player's own clicks, opening the
-- tab and its first paint paint at once and whole (paint()).
local requestPaint

watchList = function()
  if not view.watch then view.watch = CreateFrame("Frame", nil, view.container) end
  view.watch:SetScript("OnUpdate", function(self)
    if listOver() then return end
    self:SetScript("OnUpdate", nil)
    requestPaint()
  end)
end

requestPaint = function()
  if not (state.dirty and shown()) then return end
  if not state.vm then return paint() end
  local now, last = clock(), state.paintedAt
  local timer = _G.C_Timer
  if now and last and now - last < HD.PACE_S and type(timer) == "table" and type(timer.After) == "function" then
    if not state.paceDue then
      state.paceDue = true
      timer.After(HD.PACE_S - (now - last), function()
        state.paceDue = false
        requestPaint()
      end)
    end
    return
  end
  paint(true)
end

local function build()
  if view.top then return end
  local container = view.container
  view.top = createTop(container)
  view.plate = createPlate(container)
  view.weigh = createWeigh(container)
  view.message = createMessage(container)
  view.strip = createStrip(container)
  view.list = createList(container)
end

-- The tab contract --------------------------------------------------------------------------

-- Combat takes Equip out of reach and gives it back, while the tab is up.
local function listenCombat(on)
  local ev = view.events
  if not ev then return end
  for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
    if on then pcall(ev.RegisterEvent, ev, event) else pcall(ev.UnregisterEvent, ev, event) end
  end
end

-- The tab is up: the live service opens (what it knows now, the rest on its way), the gold toward
-- a mount is read again, and every string is drawn again after the hide (see put()).
local function open()
  state.roadDirty = true
  if Prof.on then Prof.Open() end
  state.fight = nil
  listenCombat(true)
  local L = service()
  local r = L and L.Open and L.Open() or nil
  view.restamp = true
  view.asked = {}
  state.pending = { r = r or current(), now = time() }
  paint()
  view.restamp = false
end

-- The tab went, or the window under it: the live service stops weighing.
local function close()
  if Prof.on then Prof.Close() end
  listenCombat(false)
  lightOff()
  hideHover()
  local L = service()
  if L and L.Close then L.Close() end
end

-- Builds the tab's container, hidden, over the same region the Deals list occupies -- geometry
-- passed through from the Sniper's createFrame, exactly as GC.Sold.Attach. Its blocks wait for the
-- first Show.
function Hero.Attach(f, geo)
  Theme, KP = GC.Theme, GC.Theme.Parts
  local container = CreateFrame("Frame", nil, f)
  container:SetPoint("TOPLEFT", f, "TOPLEFT", geo.panelLeft, geo.top)
  container:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -geo.panelRightInset, geo.bottom)
  container:Hide()
  view.container, view.width = container, geo.rowWidth
  -- The height the window gives the tab before the client has laid it out: the window's own, less
  -- the margins above and below the tab.
  local fh = f.GetHeight and f:GetHeight() or nil
  if type(fh) == "number" and fh > 0 then view.height = fh + (geo.top or 0) - (geo.bottom or 0) end
  -- A resize, a dock reparent or a font-scale change moves every measured width, so the tab is
  -- laid out again whole, from the result it holds. A frame resized while hidden does not reliably
  -- fire OnSizeChanged; Show() lays it out anyway.
  container:HookScript("OnSizeChanged", function(_, width, height)
    if width and width > 0 then view.width = width end
    if height and height > 0 then view.height = height end
    if shown() then paint() end
  end)
  if Theme.OnRescale then Theme.OnRescale(function() if shown() then paint() end end) end
  -- The GoldCap window closed while HERO is its view (the rail calls Hide only on another view):
  -- the live service stops weighing, and when the window comes back on HERO it opens again.
  container:HookScript("OnHide", close)
  container:HookScript("OnShow", function()
    if not state.showing and view.top then open() end
  end)
  view.events = CreateFrame("Frame")
  view.events:SetScript("OnEvent", function(_, event)
    state.fight = event == "PLAYER_REGEN_DISABLED"
    if shown() then paintEquip() end
  end)
  -- The rail's HERO tab says what the tab is for under the cursor. No other tab has a tooltip, and
  -- retail's rail has no HERO tab, so this is HERO's own.
  local tab = f.heroTab
  if tab and tab.HookScript then
    tab:HookScript("OnEnter", function(self)
      textTip(self, GC.L["HERO: gear upgrades for your character from the auction house"])
    end)
    tab:HookScript("OnLeave", hideTip)
  end
end

--- Paints `r` (the live service's answer, Services/HeroClient_Camelot.lua) as of `now`: the
--- service hands each answer here as it comes, and it is painted as requestPaint allows; Show
--- paints what it knows at once.
function Hero.Render(r, now)
  state.pending = { r = r or current(), now = now or time() }
  state.dirty = true
  requestPaint()
end

function Hero.Show()
  if not view.container then return end
  state.showing = true -- the container's OnShow below leaves this open to Show
  view.container:Show()
  state.showing = nil
  build()
  -- The guide comes up until the player has read it.
  state.guide = not (prefs() or {}).heroGuide
  open()
end

function Hero.Hide()
  if view.container then view.container:Hide() end
  close()
end

-- Something the tab weighs by moved (a weight, the style, the source, the share, a riding cost: the
-- player's own clicks, /gc weights, /gc mount): painted at once with the answer it has, and weighed
-- again by the live service, which paints its answer. The service weighs nothing while the tab is
-- hidden. notLoad: kept for the callers; why: what asked, for the dev build's profiler. Only a
-- riding cost ("mount") reads the gold toward a mount again: the rest leave the bags as they were.
function Hero.RefreshIfShown(_, why)
  if why == "mount" then state.roadDirty = true end
  if shown() then paint() end
  local L = service()
  if L and L.Request then L.Request(why or "change") end
end

-- GET_ITEM_INFO_RECEIVED: the card and the list fill in a piece they showed without its data, and
-- the live service marks the item, weighing again only for an item its last answer waits on, under
-- its give-up rule.
function Hero.OnItemInfo(itemID, why)
  if Prof.on then Prof.Trigger(why or "iteminfo") end
  refillCard(itemID)
  -- A piece the list shows without its data, or one the set's stats wait on: painted again, as any
  -- answer is (requestPaint).
  local row, set = view.rowWaits and view.rowWaits[itemID], view.setWaits and view.setWaits[itemID]
  if row or set then
    if row then view.rowWaits[itemID] = nil end
    if set then view.setWaits[itemID] = nil end
    state.dirty = true
    requestPaint()
  end
  if view.asked and view.asked[itemID] and cached(itemID) then view.asked[itemID] = nil end
  local L = service()
  if L and L.OnItemInfo then L.OnItemInfo(itemID) end
end

-- PLAYER_MONEY and PLAYER_EQUIPMENT_CHANGED: the gold carried or a worn piece moved, and the slots
-- are weighed against both. The live service weighs again a moment later, only while the tab is up.
function Hero.OnChange(why)
  if Prof.on then Prof.Trigger(why or "change") end
  state.roadDirty = true
  local L = service()
  if L and L.Request then L.Request(why or "change") end
end

-- Forever Leveling BiS's OnChanged (Services/HeroClient_Camelot.lua), while HERO weighs by it.
function Hero.OnFlbChanged()
  if Prof.on then Prof.Trigger("flb") end
  local L = service()
  if L and L.OnFlbChanged then L.OnFlbChanged() end
end

-- BAG_UPDATE_DELAYED while the tab is up (the live service's event frame): the gold toward a mount
-- counts the bags.
function Hero.OnBags()
  state.roadDirty = true
  state.dirty = true
  requestPaint()
end

--- /gc upgrades: the GoldCap window, shown if it is hidden, on HERO. Away from the auction house too.
function Hero.Open()
  local S = GC.Sniper
  if not (S and S.ShowView) then return end
  if S.IsWindowShown and not S.IsWindowShown() and S.Toggle then S.Toggle() end
  S.ShowView("hero")
end
