local _, GC = ...

-- WoW: Forever: DEALS' BLACKWATER board, the flips through the neutral goblin auction house in Booty
-- Bay, Gadgetzan and Everlook (Core/ForeverFlips.lua says what a flip is; ClickUp 1an60dzy5r4 has
-- the owner's approved picture). Loaded by GoldCap_Camelot.toc alone, after the other Forever DEALS
-- files; retail never loads it, and UI/SniperFrame.lua calls in only where GC.Blackwater exists.
--
-- A third chip beside COMMODITIES and ITEMS. On it the board below the chips is this file's own:
-- one big figure (what all the rows make), the flips best first with what one costs there (on average, of
-- those to buy) and how many to take, what it really sells for here and what is listed here now, what they
-- all make after the cut, how many the home house buys a day, a box to take it (none is taken until the
-- player ticks it; the box over the column takes them all or none), and one button that writes the checked
-- ones to BUY as the list "Blackwater flips", each line capped where the flip ends. A hovered row says the
-- same on GoldCap's card, step by step. Buying is BUY's: one lot a click, at the auctioneer there. Nothing
-- here asks the auction house anything: Blackwater's prices are goldcap.gg's, from Blizzard's hourly
-- snapshot or another player's newer scan, or this player's own newer scan of it (Core/ForeverScan.lua),
-- and home's are what the home house sold for.
local S, Flips = GC.Sniper, GC.ForeverFlips
if not (S and Flips) then return end

local BW = {}
GC.Blackwater = BW

local Theme
-- Everything here that holds words is measured as it is painted: a language's words and the player's text
-- size say how wide a column is, and how many lines the banner, a name or the dock's note takes.
local LY = {
  -- The banner: at least BANNER_H high; the big figure's middle, and the highest the words beside it start.
  BANNER_H = 58, BANNER_MID = 37, BANNER_TOP = 23, BANNER_X = 59,
  HEAD_H = 18, ICON = 28,
  -- A row is ROW_H high and grows with its texts, ROW_PAD over and under them; the names start at NAME_X.
  ROW_H = 42, ROW_GAP = 3, ROW_PAD = 7, NAME_X = 44, NAME_MIN = 60,
  COL_TAKE = 26, COL_GAP = 18, STACK = 6, STACK_ICON = 24,
  -- The dock: DOCK_TOP down to its rule at least, and DOCK_NOTE under it besides the note's own lines.
  DOCK_TOP = 46, DOCK_NOTE = 12, DOCK_PAD = 10,
  -- The goblin of Booty Bay, or, where the client has no such file, the coin HERO already shows.
  GOBLIN = "Interface\\Icons\\Achievement_Goblinhead", COIN = "Interface\\Icons\\INV_Misc_Coin_01",
  BOX = 16, BOX_GLYPH = 12,
}
-- Blackwater's own colour, its banner and the line over it: the skin's blue (the token of what is
-- yours), which every skin sets, the paper ones too, where a pale sea green would not read.
local function sea(a) return GC.Kit.Tokens.alpha("yours", a or 1) end

-- `list` is what is on screen; `missing` the items with no name yet, `waits` those the client has not
-- said enough of to judge.
local state = { active = false, view = "deals", checked = {}, rows = {}, list = nil, missing = {}, waits = {} }
local ui = {}
BW._ui = ui -- what is on screen, for the spec (spec/blackwater_board_spec.lua)

local function setColor(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

-- How wide a text draws on one line, and how high in the width it was given, in whole pixels.
local function wide(fs) return math.ceil(fs:GetUnboundedStringWidth() or 0) end
local function high(fs) return math.ceil(fs:GetStringHeight() or 0) end

local function putRight(fs, parent, x, y)
  fs:ClearAllPoints()
  fs:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -x, y)
end

local function prefs()
  return GC.ForeverScan and GC.ForeverScan.Prefs and GC.ForeverScan.Prefs() or nil
end

-- The BUY list: the player's own list "Blackwater flips" (prefs.blackwaterList), made once and
-- written again on every press, as HERO keeps its Upgrades list.
local function bwRun()
  local p = prefs()
  local run = p and p.blackwaterList and GC.AppRuns and GC.AppRuns.Get(p.blackwaterList) or nil
  return type(run) == "table" and run.origin == "game" and run or nil
end

-- ---------------------------------------------------------------------------------------------
-- What the rows are worked out from (Core/ForeverFlips.lua's `facts`).

-- The payload's sales, or nil where it has none to go by: under a day of them, or days old.
local function salesOf(payload)
  local hours = payload and payload.salesHours
  if type(hours) ~= "number" or hours < GC.Data.FOREVER_SALES_MIN_HOURS then return nil end
  if time() - payload.ts > GC.Data.FOREVER_REAL_STALE_HOURS * 3600 then return nil end
  return payload.sales
end

-- What an item sold for and its last days, kept with the payload they were read from: a scan of
-- Blackwater asks about thousands of items, and the list is worked out again after every scan of home.
local kept = {}
local function keptWith(payload)
  if kept.payload ~= payload then kept.payload, kept.sold, kept.days = payload, {}, {} end
  return kept
end

-- Whether an item is a commodity, nil while nobody can say, and how many of it a bag slot holds. What the
-- client said once is kept: it lets an item go within seconds (Core/ForeverValue.lua), and a press of ADD
-- would then write other counts than the rows show. A recipe, a piece of gear or a pet is no commodity
-- whether or not the client holds it: ten a day sold, and the board said to buy two (owner, 2026-12-26).
local stacks = {}
local function stackOf(itemID)
  local stack = stacks[itemID] or (_G.C_Item and GC.Util.Ask(_G.C_Item.GetItemMaxStackSizeByID, itemID))
  if type(stack) ~= "number" or stack < 1 then stack = nil end
  stacks[itemID] = stack
  local commodity = (GC.db and GC.db.commodityByItem or {})[itemID]
  if commodity == nil and stack then commodity = stack > 1 end
  if commodity == nil and GC.ForeverDeals.KindOf(itemID) ~= "other" then commodity = false end
  return commodity, stack
end

-- What the account bought at an auction house, by item: on this board's list, on DEALS or in Blizzard's own
-- window (Core/Acquisitions.lua's sources). All of it comes by mail.
local BY_MAIL = { goldcap = true, goldcap_buy = true, auction_house = true }
local function purchases()
  local out = {}
  for _, batch in ipairs(GC.Acquisitions.GetAll()) do
    if BY_MAIL[batch.source] then
      out[batch.itemID] = out[batch.itemID] or {}
      table.insert(out[batch.itemID], batch)
    end
  end
  return out
end

-- The units of `batches` bought after `at`, by `char` alone where one is given.
local function unitsAfter(batches, at, char)
  local units = 0
  for _, batch in ipairs(batches or {}) do
    if batch.acquiredAt > at and (char == nil or batch.character == char) then units = units + batch.originalQty end
  end
  return units
end

-- How many of an item the player has: in the bags and the banks, in the mailbox when it was last looked
-- into and bought since (nothing counts the mail here, and a purchase is in it within seconds), and up at
-- home. The saved readings (Core/HoldingsRecord.lua) outlive a /reload, and a visit to Blackwater, whose
-- own list the SELL tab then holds.
local function heldReader(bought)
  local CC, HR = GC.CraftClient, GC.HoldingsRecord
  local char = CC.Char()
  local places = HR.Places(char) or {}
  -- No lot is up longer than the longest auction.
  local up = places.auctions and time() - places.auctions.at < GC.GroupRules.FOREVER_HOURS[3] * 3600
  local function seen(place, itemID) return places[place] and places[place].items[itemID] or 0 end
  return function(itemID)
    return CC.CountOf(itemID, char)
      + (HR.bankOpened and 0 or seen("bank", itemID))   -- the client counts a bank once it has been opened
      + seen("mail", itemID) + unitsAfter(bought[itemID], places.mail and places.mail.at or 0, char)
      + (up and seen("auctions", itemID) or 0)
  end
end

-- `fold` is the player's own scan of the home house.
local function factsFrom(payload, sales, fold)
  local known = keptWith(payload)
  local whole = fold and not fold.partial and (fold.source == "replicate" or fold.source == "replicate+browse")
  local bought = purchases()
  local facts = { held = heldReader(bought) }
  function facts.bought(itemID, at) return unitsAfter(bought[itemID], at) end
  function facts.sold(itemID)
    if not (sales and sales[itemID]) then return nil end
    if known.sold[itemID] == nil then
      -- The versions of a piece of gear have a price each, and none together.
      known.sold[itemID] = not GC.Data.ForeverHasVersions(itemID) and GC.Data.ForeverSales(itemID) or false
    end
    return known.sold[itemID] or nil
  end
  function facts.days(itemID)
    if known.days[itemID] == nil then
      local week, out = GC.Data.ForeverWeek(itemID), {}
      for i = 1, week and Flips.LAST_DAYS or 0 do
        out[i] = week.prices[GC.ForeverWeek.DAYS - Flips.LAST_DAYS + i]
      end
      known.days[itemID] = week and out or false
    end
    return known.days[itemID] or nil
  end
  function facts.home(itemID)
    local v = GC.Data.ForeverValueFor(itemID)
    if not (v and v.min) then return nil end
    -- The player's own whole list of the house, taken since, has none.
    if whole and fold.at > v.ts and not fold.items[itemID] then return nil end
    return v.min, v.ts
  end
  function facts.stack(itemID)
    local commodity, stack = stackOf(itemID)
    if commodity == nil or (commodity and not stack) then
      state.waits[itemID] = true
      if _G.C_Item then GC.Util.Ask(_G.C_Item.RequestLoadItemDataByID, itemID) end
    end
    return commodity, stack
  end
  function facts.vendor(itemID)
    local unit = GC.ForeverValue.VendorUnit(itemID)
    if not GC.ForeverValue.Known(itemID) then state.waits[itemID] = true end
    return unit
  end
  return facts
end

-- The list, worked out again when either side, the sales, the player's own scan of home or the purchases
-- change, and when `fresh` says so (the bags change with no word of it): the chips are painted on DEALS'
-- own clock, four times a second. A list worked out again is another table.
local cache = {}
local function readList(fresh)
  local payload = GC.Data and GC.Data.ForeverPayload and GC.Data.ForeverPayload() or nil
  local scan, fold, sales = GC.ForeverScan.Blackwater(), GC.ForeverScan.Fold(), salesOf(payload)
  local writes = GC.Acquisitions.Writes()
  if fresh or cache.payload ~= payload or cache.scan ~= scan or cache.fold ~= fold or cache.sales ~= sales
      or cache.writes ~= writes then
    cache.payload, cache.scan, cache.fold, cache.sales, cache.writes = payload, scan, fold, sales, writes
    state.waits = {}
    cache.list = Flips.Rows(payload and payload.blackwater, scan, factsFrom(payload, sales, fold))
  end
  return cache.list
end

-- An item's name once anybody can say it (GC.Util.ItemName: seen in the game 2026-11-22, with a
-- scan loading items beside the board the names came and went), else nil.
local itemName = GC.Util.ItemName

local function itemIcon(itemID)
  local api = _G.C_Item
  return api and api.GetItemIconByID and api.GetItemIconByID(itemID) or 134400
end

local function checkedSet()
  local set = {}
  for _, r in ipairs(state.rows) do
    if state.checked[r.itemID] then set[r.itemID] = true end
  end
  return set
end

-- How many of the rows on the board are ticked: "all", "some" or "none".
local function tickedShare()
  local n = 0
  for _, r in ipairs(state.rows) do
    if state.checked[r.itemID] then n = n + 1 end
  end
  if n == 0 then return "none" end
  return n == #state.rows and "all" or "some"
end

-- ---------------------------------------------------------------------------------------------
-- The checked rows to BUY.

local paint

local function ensureRun()
  local run = bwRun()
  if run or not (GC.AppRuns and GC.AppRuns.NewList) then return run end
  run = GC.AppRuns.NewList(GC.L["Blackwater flips"], {})
  local p = prefs()
  if run and p then p.blackwaterList = run.code end
  return run
end

-- Every press writes the list anew. What was bought on it is held, wherever it is now, so a line asks
-- for what its row says over that (`h`), and its own count starts at nothing.
function BW.AddToBuy()
  paint(true)
  local lines, caps = Flips.Lines(state.rows, checkedSet())
  if #lines == 0 then return false end
  local run = ensureRun()
  if not run then return false end
  if GC.Buy and GC.Buy.StartOver then GC.Buy.StartOver(run.code) end
  if not GC.AppRuns.SetLines(run.code, lines, true) then return false end
  if GC.Buy and GC.Buy._SetLineCap then
    for itemID, cap in pairs(caps) do GC.Buy._SetLineCap(run.code, itemID, cap) end
  end
  GC.AppRuns.SetArchived(run.code, false)
  if GC.Buy and GC.Buy.SelectRun then GC.Buy.SelectRun(run.code) end
  if S.ShowView then S.ShowView("buy") end
  return true
end

-- ---------------------------------------------------------------------------------------------
-- Rows.

local function money(copper) return GC.Util.Money(copper) end

-- How many a day the home house buys of a row's item, a whole number and at least one. Cut down, as the
-- count to buy is, which is half of it.
local function perDay(r) return GC.Util.Grouped(math.max(1, math.floor(r.perDay))) end

-- What GoldCap says of a row: what to do at each house, and what that goes by. On the card docked under
-- the item's own tooltip, as on the other boards (UI/DealCard.lua): as lines at that tooltip's foot, under
-- the game's and other addons', it did not read (seen in the game 2026-12-26).
local function cardOf(r)
  local notes, facts = {}, {}
  local function note(text) notes[#notes + 1] = { text = text, tone = "plain" } end
  local function head(text) facts[#facts + 1] = { left = text, tone = "head" } end
  local function fact(label, value) facts[#facts + 1] = { left = label, right = value, tone = "plain" } end
  local function each(copper) return GC.L["%s each"]:format(money(copper)) end
  if r.why == "sales" then
    note(GC.L["Only %d: home buys about %s a day, and others sell there too."]:format(r.take, perDay(r)))
  elseif r.why == "bags" then
    note(GC.L["Only %d: GoldCap stops at %d bag slots of one item."]:format(r.take, Flips.COMMODITY_SLOTS))
  end
  if r.held > 0 then note(GC.L["You already hold %d"]:format(r.held)) end
  head(GC.L["AT BLACKWATER"])
  fact(GC.L["You spend"], money(r.spend))
  fact(GC.L["Pay at most"], each(r.cap))
  head(GC.L["AT HOME"])
  fact(GC.L["Sells for"], each(r.price))
  fact(GC.L["Cheapest now"], r.home and money(r.home) or GC.L["none listed now"])
  fact(GC.L["Sold in %d days"]:format(math.max(1, math.floor(r.hours / 24 + 0.5))), GC.Util.Grouped(r.units))
  local chance = GC.Data.SellChance and GC.Data.SellChance(r.itemID)
  if chance then fact(GC.L["Listings that sell"], ("%d%%"):format(chance)) end
  return {
    pill = { tone = "safe", text = GC.L["buy %d of %d"]:format(r.take, r.avail) },
    big = { label = GC.L["Profit"], text = "+" .. money(r.make), tone = "profit",
      sub = { label = GC.L["for %d, after the 5%% cut"]:format(r.take), text = ("+%d%%"):format(r.pct), tone = "profit" } },
    notes = notes, facts = facts,
  }
end

local function showItemTip(row)
  local r = row.flip
  if not r or not _G.GameTooltip then return end
  S._ShowItemTooltip(row, r.itemID, showItemTip)
  _G.GameTooltip:Show()
  GC.DealCardUI.Show(row, cardOf(r), ui.frame)
end

-- HERO's box (UI/HeroFrame.lua): a ring, and a green fill with a check while taken; a plus while
-- left out. The box over the column shows a minus while only some rows are taken.
local function createBox(parent, w, h)
  local take = CreateFrame("Button", nil, parent)
  take:SetSize(w, h)
  local dim = Theme.color.fgDim
  take.box = Theme.ShapeTexture(take, "ARTWORK", "chip", { dim[1], dim[2], dim[3], 0.9 }, true)
  take.box:SetSize(LY.BOX, LY.BOX)
  take.box:SetPoint("CENTER", take, "CENTER", 0, 0)
  take.fill = Theme.ShapeTexture(take, "ARTWORK", "chip", Theme.color.green)
  take.fill:SetAllPoints(take.box)
  take.mark = take:CreateTexture(nil, "OVERLAY")
  take.mark:SetSize(LY.BOX_GLYPH, LY.BOX_GLYPH)
  take.mark:SetPoint("CENTER", take.box, "CENTER", 0, 0)
  return take
end

local function paintBox(take, share)
  if share == "none" then
    Theme.SetIcon(take.mark, "plus", Theme.color.fg)
  else
    Theme.SetIcon(take.mark, share == "all" and "check" or "minus", GC.Kit.Tokens.color.onGold)
  end
  take.fill:SetShown(share ~= "none")
end

local function createRow(parent)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(LY.ROW_H)
  row.plate = Theme.ShapeTexture(row, "BACKGROUND", "control", Theme.color.zebra)
  row.plate:SetPoint("TOPLEFT", 0, -1)
  row.plate:SetPoint("BOTTOMRIGHT", 0, 1)
  -- Under the cursor as every row of the tab is: a gold edge over a faint gold ground.
  local gold = Theme.color.gold
  row.highlight = Theme.ShapeTexture(row, "BACKGROUND", "control", { gold[1], gold[2], gold[3], 0.09 })
  row.highlight:SetDrawLayer("BACKGROUND", 1)
  row.highlight:SetAllPoints(row.plate)
  row.highlight:Hide()
  row.ring = Theme.ShapeTexture(row, "BORDER", "control", { gold[1], gold[2], gold[3], 0.55 }, true)
  row.ring:SetAllPoints(row.plate)
  row.ring:Hide()
  row:EnableMouse(true)
  row.goldcapOwnLines = true   -- UI/Tooltip.lua's block stands aside: it names other prices for the item
  row:SetScript("OnEnter", function(self) self.highlight:Show() self.ring:Show() showItemTip(self) end)
  row:SetScript("OnLeave", function(self)
    self.highlight:Hide(); self.ring:Hide()
    if _G.GameTooltip then _G.GameTooltip:Hide() end
  end)
  -- A row hidden from under a resting pointer (a shorter list, another board, the window closing) need not
  -- get its OnLeave.
  row:SetScript("OnHide", function(self)
    self.highlight:Hide(); self.ring:Hide()
    local tip = _G.GameTooltip
    if tip and tip:GetOwner() == self then tip:Hide() end
  end)

  row.iconEdge = row:CreateTexture(nil, "BORDER")
  row.iconEdge:SetSize(LY.ICON + 2, LY.ICON + 2)
  row.iconEdge:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(LY.ICON, LY.ICON)
  row.icon:SetPoint("CENTER", row.iconEdge, "CENTER")
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  -- The name and the line under it take as many lines as they need, and the row grows with them.
  row.name = Theme.Label(row, 12)
  row.name:SetPoint("TOPLEFT", row, "TOPLEFT", LY.NAME_X, -LY.ROW_PAD)
  row.sub = Theme.Label(row, 10)
  row.sub:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
  for _, fs in ipairs({ row.name, row.sub }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(true)
    fs:SetNonSpaceWrap(true)
  end
  setColor(row.sub, Theme.color.fgDim)

  row.take = createBox(row, LY.COL_TAKE, LY.ROW_H)
  row.take:SetPoint("RIGHT", row, "RIGHT", 0, 0)
  row.take:SetScript("OnClick", function(self)
    local id = self:GetParent().itemID
    if not id then return end
    state.checked[id] = not state.checked[id] or nil
    paint()
  end)

  -- The three figures and what stands under each; `place` puts them in their columns.
  row.make = Theme.Num(row, 12, true)
  setColor(row.make, Theme.color.green)
  row.pct = Theme.Label(row, 10)
  row.pct:SetPoint("TOPRIGHT", row.make, "BOTTOMRIGHT", 0, -2)
  setColor(row.pct, Theme.color.fgDim)
  -- Under what one costs there, how many to take of how many; under what it sells for here, what is
  -- listed here now.
  row.home = Theme.Num(row, 12, true)
  setColor(row.home, Theme.color.fg)
  row.homeQty = Theme.Label(row, 10)
  row.homeQty:SetPoint("TOPRIGHT", row.home, "BOTTOMRIGHT", 0, -2)
  setColor(row.homeQty, Theme.color.fgDim)
  row.bw = Theme.Num(row, 12, true)
  setColor(row.bw, Theme.color.fg)
  row.bwQty = Theme.Label(row, 10)
  row.bwQty:SetPoint("TOPRIGHT", row.bw, "BOTTOMRIGHT", 0, -2)
  setColor(row.bwQty, GC.Kit.Tokens.color.goldText)
  return row
end

-- The line under the name: how many a day the home house buys, and how often one listing sells there
-- while that fits beside the prices (the row's card says it either way).
local function paintSub(row, r, room)
  local text = GC.L["home buys about %s a day"]:format(perDay(r))
  if r.new then text = GC.Util.Colored(GC.Kit.Tokens.color.goldText, GC.L["NEW"]) .. " " .. text end
  local chance = GC.Util.SellChanceText(GC.Data.SellChance and GC.Data.SellChance(r.itemID), true)
  if chance then
    row.sub:SetText(text .. " · " .. chance)
    if wide(row.sub) <= room then return end
  end
  row.sub:SetText(text)
end

-- What the item is listed for at home now, in letters, and cut where the price above it is (GC.Util.Money):
-- cut shorter, a listing a copper dearer than that price read cheaper.
local function listedText(r)
  return GC.Util.PlainMoney(r.home >= 10000 and r.home - r.home % 100 or r.home)
end

local function paintFigures(row, r)
  local held, tip = row.flip, _G.GameTooltip
  row.itemID, row.flip = r.itemID, r
  -- A new list under a pointer at rest: the tooltip and its card are of what the row held.
  if held and held ~= r and tip and tip:IsShown() and tip:GetOwner() == row then showItemTip(row) end
  row.bw:SetText(money(math.floor(r.spend / r.take)))
  row.bwQty:SetText(GC.L["buy %d of %d"]:format(r.take, r.avail))
  row.home:SetText(money(r.price))
  row.homeQty:SetText(r.home and GC.L["now from %s"]:format(listedText(r)) or GC.L["none listed now"])
  row.make:SetText("+" .. money(r.make))
  row.pct:SetText(GC.L["for %d"]:format(r.take) .. (" · +%d%%"):format(r.pct))
end

-- Where each column ends, from the right edge: a column is as wide as the widest thing in it on `n` rows,
-- and `name` is where the names must stop.
local function columnsOf(n)
  local function widest(label, a, b)
    local w = wide(label)
    for i = 1, n do w = math.max(w, wide(ui.rows[i][a]), wide(ui.rows[i][b])) end
    return w + LY.COL_GAP
  end
  local at = { make = LY.COL_TAKE + 6 }
  at.home = at.make + widest(ui.head.make, "make", "pct")
  at.bw = at.home + widest(ui.head.home, "home", "homeQty")
  at.name = at.bw + widest(ui.head.bw, "bw", "bwQty")
  return at
end

-- Paints the rest of the row, `width` wide with its columns at `at`, and answers its height.
local function place(row, r, width, at)
  row:SetWidth(width)
  row.icon:SetTexture(itemIcon(r.itemID))
  -- The edge in the item's quality colour as the skin draws it, as on the Sold rows. The quality kept with
  -- the account first: the client lets an item go, and the name went white.
  Theme.KnowQuality(r.itemID, GC.ForeverValue.CachedQuality(r.itemID))
  local q = Theme.QualityColor(r.itemID, false)
  local edge = q and { q.r, q.g, q.b, 0.6 } or GC.Kit.Tokens.ink(0.16)
  row.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], edge[4])
  for _, key in ipairs({ "make", "home", "bw" }) do putRight(row[key], row, at[key], -LY.ROW_PAD) end
  local name = itemName(r.itemID)
  if not name then state.missing[r.itemID] = true end
  local room = math.max(LY.NAME_MIN, width - LY.NAME_X - at.name)
  row.name:SetWidth(room)
  row.sub:SetWidth(room)
  row.name:SetText(Theme.WithQuality(name or GC.L["item %d"]:format(r.itemID), r.itemID, 12))
  paintSub(row, r, room)
  paintBox(row.take, state.checked[r.itemID] and "all" or "none")
  local height = math.max(LY.ROW_H, 2 * LY.ROW_PAD + high(row.name) + 2 + high(row.sub))
  row:SetHeight(height)
  row:Show()
  return height
end

-- ---------------------------------------------------------------------------------------------
-- The board.

local function header(parent, text)
  local fs = Theme.Num(parent, 9, true)
  fs:SetText(text)
  setColor(fs, Theme.color.fgDim)
  return fs
end

local function build(container)
  -- The banner: Blackwater's goblin, one big figure, what it takes.
  local banner = CreateFrame("Frame", nil, container)
  banner:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
  banner:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
  banner:SetHeight(LY.BANNER_H)
  banner.fill = Theme.ShapeTexture(banner, "BACKGROUND", "control", sea(0.07))
  banner.fill:SetAllPoints()
  banner.ring = Theme.ShapeTexture(banner, "BORDER", "control", sea(0.4), true)
  banner.ring:SetAllPoints()
  banner.goblin = banner:CreateTexture(nil, "ARTWORK")
  banner.goblin:SetSize(40, 40)
  banner.goblin:SetPoint("TOPLEFT", banner, "TOPLEFT", 9, -9)
  banner.goblin:SetTexture(LY.GOBLIN)
  -- SetTexture answers true for a file the client lacks; GetTextureFileID says nil for it.
  if banner.goblin.GetTextureFileID and not banner.goblin:GetTextureFileID() then banner.goblin:SetTexture(LY.COIN) end
  banner.goblin:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  banner.over = Theme.Num(banner, 9, true)
  banner.over:SetJustifyH("LEFT")
  banner.over:SetPoint("TOPLEFT", banner.goblin, "TOPRIGHT", 10, -1)
  setColor(banner.over, sea())
  banner.big = Theme.Num(banner, 20, true)
  banner.big:SetJustifyH("LEFT")
  banner.big:SetPoint("BOTTOMLEFT", banner.goblin, "BOTTOMRIGHT", 10, -1)
  setColor(banner.big, Theme.color.goldHi)
  banner.what = Theme.Label(banner, 11)
  banner.what:SetJustifyH("LEFT")
  banner.what:SetWordWrap(true)
  banner.what:SetNonSpaceWrap(true)
  setColor(banner.what, Theme.color.fgMuted)
  banner.cost = Theme.Label(banner, 10)
  banner.cost:SetJustifyH("RIGHT")
  banner.cost:SetPoint("RIGHT", banner, "RIGHT", -12, 0)
  setColor(banner.cost, Theme.color.fgMuted)
  ui.banner = banner

  -- The headings.
  local head = CreateFrame("Frame", nil, container)
  head:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, -6)
  head:SetPoint("TOPRIGHT", banner, "BOTTOMRIGHT", 0, -6)
  head:SetHeight(LY.HEAD_H)
  local item = Theme.Num(head, 9, true)
  item:SetText(GC.L["ITEM"])
  setColor(item, Theme.color.fgDim)
  item:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 8, 2)
  head.make = header(head, GC.L["YOU MAKE"])
  head.home = header(head, GC.L["SELLS FOR"])
  head.bw = header(head, GC.L["BLACKWATER"])
  -- Over the rows' boxes, one that ticks them all, or, when all are ticked, none.
  local all = createBox(head, LY.COL_TAKE, LY.HEAD_H)
  all:SetPoint("RIGHT", head, "RIGHT", 0, 0)
  all:SetScript("OnClick", function()
    local none = tickedShare() == "all"
    state.checked = {}
    if not none then
      for _, r in ipairs(state.rows) do state.checked[r.itemID] = true end
    end
    paint()
  end)
  all:SetScript("OnEnter", function(self)
    if not _G.GameTooltip then return end
    _G.GameTooltip:SetOwner(self, Theme.TooltipAnchor and Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
    _G.GameTooltip:SetText(GC.Util.ClientText(tickedShare() == "all" and GC.L["Untick all"] or GC.L["Tick all"]),
      1, 1, 1, 1, true)
    _G.GameTooltip:Show()
  end)
  all:SetScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
  head.all = all
  ui.head = head

  -- The dock: what the checked rows take and make, and the one button.
  local dock = CreateFrame("Frame", nil, container)
  dock:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
  dock:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
  dock:SetHeight(LY.DOCK_TOP + LY.DOCK_NOTE * 2)
  -- The card is a frame of its own over the dock: what the dock says is drawn on the card, or the
  -- card's fill covers it (seen in the game 2026-11-22: only the button showed).
  dock.card = Theme.Card(dock, nil, nil, true)
  dock.card:SetAllPoints()
  local face = dock.card
  dock.stack = {}
  for i = 1, LY.STACK do
    local t = face:CreateTexture(nil, "ARTWORK", nil, LY.STACK - i)
    t:SetSize(LY.STACK_ICON, LY.STACK_ICON)
    t:SetPoint("TOPLEFT", dock, "TOPLEFT", 10 + (i - 1) * (LY.STACK_ICON - 7), -9)
    t:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    dock.stack[i] = t
  end
  dock.button = Theme.Button(dock, "primary", "plaque")
  dock.button:SetSize(132, 30)
  dock.button:FitLabels({ GC.L["ADD %d TO BUY"]:format(99) }, 132)
  dock.button:SetPoint("TOPRIGHT", dock, "TOPRIGHT", -10, -6)
  dock.button:SetScript("OnClick", function() BW.AddToBuy() end)
  dock.button:SetFrameLevel(face:GetFrameLevel() + 2)
  dock.makeLabel = Theme.Num(face, 9, true)
  dock.makeLabel:SetPoint("TOPRIGHT", dock.button, "TOPLEFT", -14, -1)
  dock.makeLabel:SetText(GC.L["YOU MAKE"])
  setColor(dock.makeLabel, Theme.color.fgDim)
  dock.make = Theme.Num(face, 12, true)
  dock.make:SetPoint("TOPRIGHT", dock.makeLabel, "BOTTOMRIGHT", 0, -3)
  setColor(dock.make, Theme.color.green)
  dock.spendLabel = Theme.Num(face, 9, true)
  dock.spendLabel:SetText(GC.L["YOU SPEND"])
  setColor(dock.spendLabel, Theme.color.fgDim)
  dock.spend = Theme.Num(face, 12, true)
  dock.spend:SetPoint("TOPRIGHT", dock.spendLabel, "BOTTOMRIGHT", 0, -3)
  setColor(dock.spend, Theme.color.fg)
  dock.title = Theme.Label(face, 12)
  dock.title:SetJustifyH("LEFT")
  dock.title:SetWordWrap(true)
  dock.title:SetNonSpaceWrap(true)
  setColor(dock.title, Theme.color.fg)
  dock.sub = Theme.Label(face, 10)
  dock.sub:SetJustifyH("LEFT")
  dock.sub:SetPoint("TOPLEFT", dock.title, "BOTTOMLEFT", 0, -3)
  setColor(dock.sub, Theme.color.fgDim)
  dock.rule = Theme.Solid(face, "ARTWORK", Theme.color.border)
  dock.rule:SetHeight(1)
  dock.note = Theme.Label(face, 10)
  dock.note:SetJustifyH("LEFT")
  dock.note:SetWordWrap(true)
  dock.note:SetNonSpaceWrap(true)
  dock.note:SetPoint("TOPLEFT", dock.rule, "BOTTOMLEFT", 0, -5)
  setColor(dock.note, Theme.color.fgDim)
  dock.homeAge = Theme.Label(face, 10)
  dock.homeAge:SetJustifyH("RIGHT")
  dock.homeAge:SetPoint("TOPRIGHT", dock.rule, "BOTTOMRIGHT", 0, -5)
  setColor(dock.homeAge, Theme.color.fgDim)
  ui.dock = dock

  -- The list between them.
  local scroll = CreateFrame("ScrollFrame", nil, container, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end
  scroll:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
  scroll:SetPoint("BOTTOMRIGHT", dock, "TOPRIGHT", 0, 6)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(1, 1)
  scroll:SetScrollChild(content)
  ui.scroll, ui.content, ui.rows = scroll, content, {}

  -- What the board says when it has no rows.
  local empty = Theme.Label(container, 12)
  empty:SetPoint("TOP", head, "BOTTOM", 0, -40)
  empty:SetPoint("LEFT", container, "LEFT", 40, 0)
  empty:SetPoint("RIGHT", container, "RIGHT", -40, 0)
  empty:SetJustifyH("CENTER")
  empty:SetWordWrap(true)
  empty:SetNonSpaceWrap(true)
  setColor(empty, Theme.color.fgMuted)
  ui.empty = empty
end

local function noteText(list)
  local now = time()
  if Flips.Stale(list, now) then
    return GC.L["These prices are %s old. The Companion brings new ones from goldcap.gg."]:format(
      GC.Util.FormatAge(now - list.at))
  end
  if not list.mine then
    return GC.L["Blackwater prices as of %s. /reload loads the newest."]:format(date("%H:%M", list.at))
  end
  local ago = GC.Util.FormatElapsedWords(math.max(0, now - list.at))
  -- An hour of the day says when only while it is today's.
  if not list.since or now - list.since >= 12 * 3600 then
    return GC.L["Your scan of Blackwater, %s ago."]:format(ago)
  end
  return GC.L["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."]:format(
    ago, list.fresh, list.gone, date("%H:%M", list.since))
end

local function minuteNow() return math.floor(time() / 60) end

-- How old Blackwater's prices are, and, where both fit on one line, how old home's are.
local function paintNote(list)
  local dock, room = ui.dock, ui.container:GetWidth() - 2 * LY.DOCK_PAD
  state.minute = minuteNow()
  dock.note:SetWidth(room)
  dock.note:SetText(noteText(list))
  dock.homeAge:SetText(list.homeAt and GC.L["Home prices up to %s old"]:format(
    GC.Util.FormatElapsedWords(math.max(0, time() - list.homeAt))) or "")
  if wide(dock.note) + 12 + wide(dock.homeAge) > room then dock.homeAge:SetText("") end
  dock:SetHeight(dock.top + LY.DOCK_NOTE + high(dock.note))
end

-- What the checked rows cost and make, beside the button, and the words left of them: with the rows' icons
-- while there are any and the words fit beside those on a line, and with where they go while that fits too.
local function paintDock(list)
  local dock = ui.dock
  local n, spend, make = Flips.Totals(state.rows, checkedSet())
  dock.title:SetText(n > 0 and GC.L["%d ticked"]:format(n) or GC.L["Tick the flips to buy"])
  dock.sub:SetText(GC.L["They go to BUY as the list %s"]:format(GC.L["Blackwater flips"]))
  dock.spend:SetText(money(spend))
  dock.make:SetText("+" .. money(make))
  dock.button:SetLabel(GC.L["ADD %d TO BUY"]:format(n))
  if n > 0 then dock.button:Enable() else dock.button:Disable() end

  local makeWide = math.max(wide(dock.makeLabel), wide(dock.make))
  putRight(dock.spendLabel, dock.makeLabel, makeWide + LY.COL_GAP, 0)
  local ends = ui.container:GetWidth() - LY.DOCK_PAD - dock.button:GetWidth() - 14 - makeWide - LY.COL_GAP
    - math.max(wide(dock.spendLabel), wide(dock.spend)) - 12
  local left = LY.DOCK_PAD + LY.STACK * (LY.STACK_ICON - 7) + 14
  local icons = n > 0 and wide(dock.title) <= ends - left
  if not icons then left = LY.DOCK_PAD end
  dock.title:ClearAllPoints()
  dock.title:SetPoint("TOPLEFT", dock, "TOPLEFT", left, -8)
  dock.title:SetWidth(icons and ends - left or math.max(LY.NAME_MIN, ends - left))
  local whereTo = wide(dock.sub) <= ends - left
  dock.sub:SetShown(whereTo)
  dock.top = math.max(LY.DOCK_TOP, 8 + high(dock.title) + (whereTo and 3 + high(dock.sub) or 0) + 6)
  dock.rule:ClearAllPoints()
  dock.rule:SetPoint("TOPLEFT", dock, "TOPLEFT", LY.DOCK_PAD, -dock.top)
  dock.rule:SetPoint("TOPRIGHT", dock, "TOPRIGHT", -LY.DOCK_PAD, -dock.top)

  local shown = 0
  for _, r in ipairs(state.rows) do
    if not icons or shown >= LY.STACK then break end
    if state.checked[r.itemID] then
      shown = shown + 1
      dock.stack[shown]:SetTexture(itemIcon(r.itemID))
      dock.stack[shown]:Show()
    end
  end
  for i = shown + 1, LY.STACK do dock.stack[i]:Hide() end
  paintNote(list)
end

-- What all the rows make and cost. The words beside the figure stand level with it, and the banner grows
-- once they need more lines than it is high. Its top line gives up the towns where it has no room for them.
local function paintBanner()
  local banner, _, spend, make = ui.banner, Flips.Totals(state.rows)
  local over = GC.L["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"]
  banner.over:SetText(over)
  if LY.BANNER_X + wide(banner.over) + 12 > ui.container:GetWidth() then
    banner.over:SetText(over:match("^(.-) · ") or over)
  end
  banner.big:SetText("+" .. money(make))
  banner.cost:SetText(GC.L["to buy it all: %s"]:format(money(spend)))
  banner.what:SetText(GC.L["after the 5%% cut, at the price each item really sells for at home"]:format())
  local x = LY.BANNER_X + wide(banner.big) + 10
  banner.what:SetWidth(math.max(LY.NAME_MIN, ui.container:GetWidth() - x - 10 - wide(banner.cost) - 12))
  local top = math.max(LY.BANNER_TOP, LY.BANNER_MID - high(banner.what) / 2)
  banner.what:ClearAllPoints()
  banner.what:SetPoint("TOPLEFT", banner, "TOPLEFT", x, -top)
  banner:SetHeight(math.max(LY.BANNER_H, top + high(banner.what) + 8))
end

local function paintRows()
  local width, n = ui.scroll:GetWidth(), #state.rows
  if not width or width <= 0 then width = ui.container:GetWidth() end
  for i, r in ipairs(state.rows) do
    ui.rows[i] = ui.rows[i] or createRow(ui.content)
    paintFigures(ui.rows[i], r)
  end
  local at, y = columnsOf(n), 0
  -- No room left for the names: the listings stand without their words, which the rows' cards say too.
  if width - LY.NAME_X - at.name < LY.NAME_MIN then
    for i, r in ipairs(state.rows) do
      if r.home then ui.rows[i].homeQty:SetText(listedText(r)) end
    end
    at = columnsOf(n)
  end
  for _, key in ipairs({ "make", "home", "bw" }) do
    ui.head[key]:ClearAllPoints()
    ui.head[key]:SetPoint("BOTTOMRIGHT", ui.head, "BOTTOMRIGHT", -at[key], 2)
  end
  for i, r in ipairs(state.rows) do
    local row = ui.rows[i]
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", ui.content, "TOPLEFT", 0, -y)
    y = y + place(row, r, width, at) + LY.ROW_GAP
  end
  for i = n + 1, #ui.rows do ui.rows[i]:Hide() end
  ui.content:SetWidth(width)
  ui.content:SetHeight(math.max(1, y))
end

-- Why the board has no rows.
local function emptyText(list)
  if not cache.sales then
    return GC.L["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."]
  end
  if not list then
    return GC.L["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."]
  end
  return GC.L["Nothing at Blackwater is worth carrying home right now."] .. "\n\n" .. noteText(list)
end

local function paintEmpty(list)
  state.minute = minuteNow()
  ui.empty:SetText(emptyText(list))
end

paint = function(fresh)
  if not ui.container then return end
  local list = readList(fresh)
  state.list, state.rows, state.missing = list, list and list.rows or {}, {}
  paintRows()
  local has = #state.rows > 0
  ui.banner:SetShown(has)
  ui.head:SetShown(has)
  ui.dock:SetShown(has)
  ui.empty:SetShown(not has)
  if has then
    paintBox(ui.head.all, tickedShare())
    paintBanner()
    paintDock(list)
  else
    paintEmpty(list)
  end
  if S._PaintBoardChips then S._PaintBoardChips() end
end
BW.Paint = function() paint() end

-- ---------------------------------------------------------------------------------------------
-- The chip, and the board's place among the others.

local function showBoard()
  local f, on = ui.frame, state.active and state.view == "deals"
  if not f then return end
  if on then
    f.scroll:Hide()
    f.headerRow:Hide()
    ui.container:Show()
    paint(true)
  else
    ui.container:Hide()
    if state.view == "deals" then
      f.scroll:Show()
      f.headerRow:Show()
    end
  end
end

function BW.SetActive(on)
  state.active = on and true or false
  if ui.frame and ui.frame.scroll then ui.frame.scroll:SetVerticalScroll(0) end
  showBoard()
  if S._PaintBoardChips then S._PaintBoardChips() end
end

function BW.Active() return state.active end

-- setView's last word (UI/SniperFrame.lua): the board follows the rail.
function BW.OnView(v)
  state.view = v
  showBoard()
end

-- COMMODITIES and ITEMS take the board back.
local setBoard = S._SetBoard
S._SetBoard = function(id)
  if state.active then
    state.active = false
    showBoard()
  end
  return setBoard(id)
end

-- The chips' paint: ours lit while the board is up, and the other two dark then.
local paintChips = S._PaintBoardChips
S._PaintBoardChips = function(target)
  paintChips(target)
  local owner = target or ui.frame
  local chips = owner and owner.boardChips
  local chip = chips and chips.blackwater
  if not chip then return end
  local list = readList()
  chip:SetCount(list and #list.rows or 0)
  chip:SetVariant(state.active and "active" or "ghost")
  -- The board that is up follows new prices and scans, and says how old they are by the minute.
  if ui.container and ui.container:IsShown() then
    if list ~= state.list then paint()
    elseif state.minute ~= minuteNow() then
      if #state.rows > 0 then paintNote(list) else paintEmpty(list) end
    end
  end
  if not state.active then return end
  for id, c in pairs(chips) do
    if id ~= "blackwater" then c:SetVariant("ghost") end
  end
  -- "Only what I lack" is the Items board's, and the Items board is not the one up.
  if owner.lackToggle and owner.lackToggle:IsShown() then
    owner.lackToggle:Hide()
    S._LayoutBoardRow(owner)
  end
end

-- The gold line starts after the last chip, which is now ours.
local layoutRow = S._LayoutBoardRow
S._LayoutBoardRow = function(target)
  layoutRow(target)
  local owner = target or ui.frame
  local chip = owner and owner.boardChips and owner.boardChips.blackwater
  if chip and owner.goldLine then owner.goldLine:SetPoint("LEFT", chip, "RIGHT", Theme.pad.m, 0) end
end

-- UI/SniperFrame.lua's createFrame, after the other tabs attach: `geo.top` is the headings' row,
-- the board below the chips.
function BW.Attach(f, geo)
  Theme = GC.Theme
  ui.frame = f
  local items = f.boardChips and f.boardChips.items
  if items then
    -- A tab like the other two (Theme.BoardTab): Blackwater's goblin, its name, what it is for.
    local chip = Theme.BoardTab(f, LY.GOBLIN, "bank")
    chip:SetLabel(GC.L["BLACKWATER"])
    chip:SetSub(GC.L["buy there, sell here"])
    chip:Fit()
    chip:SetPoint("LEFT", items, "RIGHT", Theme.pad.xs, 0)
    chip:SetScript("OnClick", function() BW.SetActive(not state.active) end)
    -- HookScript: the kit's button keeps its own hover on OnEnter and OnLeave.
    chip:HookScript("OnEnter", function(self)
      if not _G.GameTooltip then return end
      _G.GameTooltip:SetOwner(self, Theme.TooltipAnchor and Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
      _G.GameTooltip:SetText(GC.Util.ClientText(GC.L["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."]), 1, 1, 1, 1, true)
      _G.GameTooltip:Show()
    end)
    chip:HookScript("OnLeave", function() if _G.GameTooltip then _G.GameTooltip:Hide() end end)
    f.boardChips.blackwater = chip
    if type(f.dealsChrome) == "table" then f.dealsChrome[#f.dealsChrome + 1] = chip end
    f._boardRowLayout = nil
    S._LayoutBoardRow(f)
  end
  local container = CreateFrame("Frame", nil, f)
  container:SetPoint("TOPLEFT", f, "TOPLEFT", geo.panelLeft, geo.top)
  container:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -geo.panelRightInset, geo.bottom)
  container:SetFrameLevel((f.scroll and f.scroll:GetFrameLevel() or f:GetFrameLevel()) + 5)
  container:Hide()
  ui.container = container
  build(container)
  container:HookScript("OnSizeChanged", function() if container:IsShown() then paint() end end)
  if Theme.OnRescale then Theme.OnRescale(function() if container:IsShown() then paint() end end) end
  S._PaintBoardChips(f)
end

-- An item the client has loaded: its name, or what the list was waiting to judge it by. Once a beat, and
-- only for one of those: a scan beside the board loads thousands of others.
local events = CreateFrame("Frame")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local due, judge = false, false
events:SetScript("OnEvent", function(_, _, itemID, loaded)
  if loaded == false or not (state.missing[itemID] or state.waits[itemID]) then return end
  judge = judge or state.waits[itemID] == true
  if judge then stackOf(itemID) end   -- now: by the beat the client may have let it go
  if due then return end
  due = true
  C_Timer.After(0.3, function()
    due = false
    if judge then readList(true) end
    judge = false
    if ui.container and ui.container:IsShown() then paint() end
  end)
end)
