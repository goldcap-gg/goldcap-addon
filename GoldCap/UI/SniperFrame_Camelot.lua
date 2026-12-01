local _, GC = ...

-- WoW: Forever's Deals Check. Loaded by GoldCap_Camelot.toc alone, right after UI/SniperFrame.lua,
-- whose functions it replaces where Forever differs. Retail never loads it.
--
-- An item that is not a commodity has its variant keys learnt by its name before it is searched
-- (GC.Sniper._SendNaming). Forever files an item with random suffixes under one key per suffix and
-- answers its bare key with no lots: every Carving Knife and Birchwood Maul deal came back "listing
-- gone" while hundreds were up (probe 08.11). A browse by the name names each suffix's key; the
-- search then asks the cheapest one's. An item the polls or a recent browse already know is not
-- asked again, and a commodity has one key and needs none of this.
function GC.Sniper._VariantsOwed(itemID)
  if GC.Sniper._IsCommodityId(itemID) then return false end
  if GC.Sniper._PolledEntry(itemID) or GC.Sniper._NamedFresh(itemID) then return false end
  return GC.Sniper._NameOf(itemID) ~= nil
end

-- Forever bids only on a lot its current item results hold (GC.Sniper._bidNeedsItsSearch): the
-- window armed on a lot keeps the search, and a lot pushed out all the same is searched again.
GC.Sniper._bidNeedsItsSearch = true

-- BUY in the DEALS list bids at once on a lot a hover has just checked (GC.Sniper._OneClick), and
-- only while that lot's search is still the client's last: every search that replaces the client's
-- results is counted here -- an item's, a browse's (a new class or name empties them, /gcprobe pages
-- 01.12.2026), a keys batch's. A page of the browse already open leaves them, and is not counted.
-- The player's switch, "Buy from the list in one click", is on until turned off.
GC.Sniper._oneClickRows = true
GC.Sniper._searchSeq = 0
function GC.Sniper._OneClickOn()
  local s = GC.db and GC.db.settings and GC.db.settings.sniper
  return not (s and s.oneClickBuy == false)
end
function GC.Sniper._PrewarmLatest(prewarm)
  return type(prewarm) == "table" and prewarm.seq ~= nil and prewarm.seq == GC.Sniper._searchSeq
end
if type(hooksecurefunc) == "function" and C_AuctionHouse then
  for _, name in ipairs({ "SendSearchQuery", "SendSellSearchQuery", "SendBrowseQuery", "SearchForItemKeys",
      "SearchForFavorites" }) do
    if type(C_AuctionHouse[name]) == "function" then
      pcall(hooksecurefunc, C_AuctionHouse, name, function() GC.Sniper._searchSeq = GC.Sniper._searchSeq + 1 end)
    end
  end
end
-- Nothing on Forever measures an item's price trend (GCF1 carries no trend; GC.Data.GetItemValue
-- reads one only from retail's region data), so the board leaves the TREND column out. SELLS takes
-- its place: units a day and how many lots sell (GC.Sniper._SellsCell).
GC.Sniper._noColumns = { trend = true }
-- The buy window's line under the name in the plain face (UI/SniperInspector.lua's Build): the gear
-- line "Plate Feet · item level 52 · requires 47" holds one line there, where the caps face ran it
-- onto a second (owner, 2026-12-01).
if GC.SniperInspector then GC.SniperInspector._plainKind = true end

-- The ITEMS board's rows say one thing under the name, all alike: the item's kind, its item level
-- and how many of its version are up (Core/DealWeek.lua's UnderName), then its collection mark. How
-- many are up leaves the name ("x1 of 6"), and how often a lot sells is the SELLS column's. Every
-- other row keeps its line.
function GC.Sniper._UpInNotes(deal)
  return GC.Sniper._Board() == "items" and type(deal) == "table" and not deal.pinPlaceholder
end

-- `bare`: the short form GC.Sniper._FitRowName falls back to when the name and the whole line take
-- more than two lines (the buy window open narrows the list): the item level and how many are up,
-- without the kind (owner's screenshot, 2026-12-01: no line at all under any row).
local baseNotes = GC.Sniper._RowNotes
function GC.Sniper._RowNotes(deal, bare)
  if not (deal and deal.itemID and GC.Sniper._UpInNotes(deal)) then return baseNotes(deal, bare) end
  local info = C_Item and C_Item.GetItemInfo and GC.DealWeek.Info(C_Item.GetItemInfo(deal.itemID)) or nil
  if bare and info then info = { level = info.level } end
  return GC.Sniper._UnderName(GC.DealWeek.UnderName(info, deal.avail or deal.qty), deal.itemID)
end

-- A gear row priced for one version of the piece (GC.ForeverDeals._LiveRow's "Under market" row:
-- `version` is the bonus key of the lots it was measured against) is named, shown and linked as
-- that version. Named for the bare item, an Aboriginal Sash row at 3s50 against a 49s median did
-- not say which of the nine versions on the browse, 3s50 to 99s99, it meant (owner, 2026-11-25).
-- The item string is the HERO tab's (GC.ForeverGear.ItemString), whose name and stats are the full
-- link's (HERO probe P2, 13.11). "0", a version with no bonus, is the bare item.
function GC.Sniper._DealItemString(deal)
  local version = type(deal) == "table" and deal.version or nil
  if type(version) ~= "string" or version == "0" or not version:find("^%d[%d%.]*$")
      or type(deal.itemID) ~= "number" or not (GC.ForeverGear and GC.ForeverGear.ItemString) then
    return nil
  end
  return GC.ForeverGear.ItemString(deal.itemID, { bonus = version })
end
