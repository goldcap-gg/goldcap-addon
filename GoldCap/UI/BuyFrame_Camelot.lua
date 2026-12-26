local _, GC = ...

-- WoW: Forever's BUY. Loaded by GoldCap_Camelot.toc alone, right after UI/BuyFrame.lua, whose
-- functions it replaces where Forever differs. Retail never loads it.
--
-- A gear line (anything the client will not sell as a commodity: recipes, book pages, gear) reads
-- its lots with a buy search on the item's key. Forever's server takes a sell search for an item
-- and answers it with nothing: no rows and no ITEM_SEARCH_RESULTS_UPDATED, so the line never got a
-- price and nothing on a list could be bought. In game, with the item's details loaded each time,
-- two sell searches for a Shredder Operating Manual page went unanswered and two buy searches for
-- it were answered at once (probe 08.11). A buy search answers for that one key's lots, so an item
-- listed in several variants (a random suffix) is read for the variant its bare key names.
-- Being a buy search, it is also the one a press bids on when the lot is filed under that very key
-- (GC.Buy._ReadArmed), so plain gear takes one search, not two.
function GC.Buy._SendLotRead(key, sorts)
  C_AuctionHouse.SendSearchQuery(key, sorts, true)
  return true
end

-- What a unit of the versions a line buys goes for: the cheapest lot of them in the player's own scan
-- (Core/ForeverGear.lua), or nil when it holds none. The item's own price is the plain piece's: a list
-- said "market price" 19s 25c for a Rigid Tunic of Agility whose one lot was 3g 85s (owner, 22.12).
function GC.Buy._VersionUnit(itemID, version)
  local gear = GC.ForeverScan and GC.ForeverScan.Gear and GC.ForeverScan.Gear() or nil
  local best = nil
  for _, lot in ipairs(gear and GC.ForeverGear.Decode(gear.items[itemID]) or {}) do
    if lot.bonus and version[lot.bonus] and (best == nil or lot.unit < best) then best = lot.unit end
  end
  return best
end

-- A gear line whose bare key answered no rows may be gear with random suffixes ("... of the
-- Eagle"), which Forever files under one key per suffix: the bare key answers none of their lots.
-- A Carving Knife's 2140/11/0/0 answered rows=0 while 2140/11/14300/0 held 13 lots, and a browse by
-- its name listed 24 variants with lots up (probe 08.11). The read goes on by the item's name
-- (GC.Buy._StepByName, UI/BuyFrame.lua).
function GC.Buy._ReadByName()
  return GC.Sniper ~= nil and GC.Sniper._SendNaming ~= nil
end

-- The items known to be filed that way are browsed by name at once (GC.Buy._ReadFirstByName): by what a
-- browse of this session named, else by the player's own scan. The scan keeps a lot's bonus IDs, and a
-- random suffix is one: the six items the owner's journal of 22.12 named variants of had a bonus on
-- every lot, and none of the scan's 4056 items had both a plain lot and one with a bonus.
function GC.Buy._NameFirst(line)
  if not GC.Buy._ReadByName() then return false end
  local learnt = GC.Buy._bySuffix[line.itemID]
  if learnt ~= nil then return learnt end
  local gear = GC.ForeverScan and GC.ForeverScan.Gear and GC.ForeverScan.Gear() or nil
  for _, lot in ipairs(gear and GC.ForeverGear.Decode(gear.items[line.itemID]) or {}) do
    if lot.bonus and lot.bonus ~= "0" then return true end
  end
  return false
end

-- A browse variant's version, for a line that names its versions (GC.Buy._StepByName): the bonus
-- key of the key's sample link. The HERO probe (P3, 13.11) read GetItemKeySampleLink for every one
-- of 53 variants right after the browse, each a key made with MakeItemKey from the variant's level
-- and suffix, and its bonus ID agreed with the rows the key's own search returned; after that
-- search it was sometimes nil (Carving Knife). Then the session's own record of the key's rows
-- answers (GC.Buy._KnownVersion: every searched key held one version, 9 of 9), which keeps each
-- sample answer too: the browse is reused for a minute, and a read after a search would otherwise
-- arm every cheaper variant again to learn it is another version. The key's suffix is no fixed
-- offset from the bonus ID (14308 is 12728, 14315 is 12920), so neither is worked out.
function GC.Buy._VersionOfKey(itemID, lot)
  local ah = C_AuctionHouse
  local bonusKey = GC.ForeverGear and GC.ForeverGear.BonusKey
  if bonusKey and type(ah) == "table" and type(ah.GetItemKeySampleLink) == "function"
      and type(ah.MakeItemKey) == "function" then
    local ok, key = pcall(ah.MakeItemKey, itemID, lot.itemLevel or 0, lot.itemSuffix or 0, lot.species or 0)
    if ok and type(key) == "table" then
      local read, link = pcall(ah.GetItemKeySampleLink, key)
      local ver = read and bonusKey(link) or nil
      if ver then
        GC.Buy._keyVersions[GC.Buy._VersionKey(itemID, lot)] = ver
        return ver
      end
    end
  end
  return GC.Buy._KnownVersion(itemID, lot)
end

-- A list keeps the version of an item it is given (UI/BuyFrame.lua's stub says why retail does not):
-- on WoW: Forever a random suffix ("... of the Bear") is one bonus id, so a TSM group of suffixed
-- greens imports as lines that buy those suffixes alone (Core/ListStrings.lua, Core/TsmMigrate.lua),
-- where the base item bought any suffix under its cap.
function GC.Buy._KeepsVersions() return true end

-- The list DEALS' BLACKWATER board writes (UI/SniperBlackwater_Camelot.lua): a unit over its line's cap
-- brings home less than the trip is worth, or loses. The player may still type a cap of their own.
function GC.Buy._KeepsCap(code)
  local prefs = GC.ForeverScan and GC.ForeverScan.Prefs and GC.ForeverScan.Prefs() or nil
  return prefs ~= nil and code ~= nil and prefs.blackwaterList == code
end

-- The item string of the one version a line buys, or nil for a line of any version, of several,
-- or of the plain item ("0").
local function oneVersionString(line)
  local set = type(line) == "table" and line.version or nil
  if type(set) ~= "table" or type(line.itemID) ~= "number" then return nil end
  local only
  for key in pairs(set) do
    if only ~= nil then return nil end
    only = key
  end
  if type(only) ~= "string" or only == "0" or not only:match("^%d[%d%.]*$") then return nil end
  return GC.ForeverGear.ItemString(line.itemID, { bonus = only })
end

-- A line that buys one version of its item, by the client's own full name for that version
-- ("Soldier's Shield of the Bear", in the client's language): C_Item.GetItemInfo on the item string
-- GC.ForeverGear.ItemString makes of the id and its bonus ids, the form HERO probe P2 (13.11) read
-- the full link's name and stats from in all 9 reads, and the one DEALS names a version by
-- (GC.Sniper._DealItemString). A line that buys several is the item's name and how many versions,
-- in every language without cutting it short. Nil for a line of any version, and for one that buys
-- only the plain item ("0"), which is the item's own name. A version the client has not loaded
-- answers nil now, and the row shows the item's name until GET_ITEM_INFO_RECEIVED
-- (GC.Buy.OnItemInfo) paints it again; a name once given is kept for the session, as the item's is.
function GC.Buy._VersionName(line, itemName)
  local set = type(line) == "table" and line.version or nil
  if type(set) ~= "table" then return nil end
  local count = 0
  for _ in pairs(set) do count = count + 1 end
  if count > 1 then return (GC.L["%s (%d versions)"]):format(itemName(line), count) end
  local itemString = oneVersionString(line)
  if not itemString then return nil end
  local names = GC.Buy._versionNames
  if C_Item and C_Item.GetItemInfo then
    local ok, name = pcall(C_Item.GetItemInfo, itemString)
    if ok and type(name) == "string" and name ~= "" then
      names[itemString] = name
      return name
    end
  end
  if type(names[itemString]) == "string" then return names[itemString] end
  GC.Buy._versionsDue[line.itemID] = true
  return nil
end

-- The full link of the one version a line buys, so its row's tooltip shows the stats the row names
-- ("Raider Shortsword of Intellect", not the bare Raider Shortsword) while no lot of the item is in
-- view: the client's own link for the item string, as DEALS shows a version (GC.Sniper._DealVersion).
-- Nil for any other line, and while the client has not loaded the version: the row then shows the
-- item's own tooltip, as before.
function GC.Buy._VersionLink(line)
  local itemString = oneVersionString(line)
  if not (itemString and C_Item and C_Item.GetItemInfo) then return nil end
  local ok, name, link = pcall(C_Item.GetItemInfo, itemString)
  if ok and type(name) == "string" and name ~= "" and type(link) == "string" and link ~= "" then return link end
  return nil
end
