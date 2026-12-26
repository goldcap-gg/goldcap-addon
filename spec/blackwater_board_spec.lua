local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/SniperBlackwater_Camelot.lua: WoW: Forever's BLACKWATER board on DEALS (ClickUp 1an60dzy5r4,
-- 1an60e046c2). The real Theme and kit, the Companion's payload read and adopted by the real
-- Core/ImportString.lua and Core/Data.lua, the real flip rule (Core/ForeverFlips.lua), the player's own
-- scans in the real store (Core/ForeverScan.lua), the real stores of what was bought and what is held
-- (Core/Acquisitions.lua, Core/HoldingsRecord.lua) and the real BUY lists (Core/AppRuns.lua); the window's
-- chips, rows and headings are frames built here the way UI/SniperFrame.lua builds them, and
-- GC.Sniper's board functions are doubles that remember what they were asked. With the real BUY tab:
-- spec/blackwater_trip_spec.lua.
describe("Blackwater board", function()
  local GC, BW, restore, saved, views, selected, boards, held, host, tip, timers, events, vendor, asked, clock
  local startedOver, loads
  local KEYS = { "C_Item", "C_Timer", "GameTooltip", "ITEM_QUALITY_COLORS", "time", "date", "GetLocale", "GetBuildInfo" }
  local AT = 1795371900
  local NOW = AT + 60
  local ELIXIR, WRAPS, HERB = 13493, 9433, 8846
  local ME, ALT = "Me Myself-6949", "Alt-6949"
  local NAMES = { [ELIXIR] = "Recipe: Greater Arcane Elixir", [WRAPS] = "Forgotten Wraps", [HERB] = "Gromsblood" }

  local function plain(text) return helper.plain(text) end
  local function textOf(fs) return plain(W.state(fs).text or "") end
  local function shown(widget) return W.state(widget).shown and true or false end
  local function press(widget) W.state(widget).scripts.OnClick(widget, "LeftButton", false) end
  local function ui() return BW._ui end
  local function money(copper) return plain(GC.Util.Money(copper)) end
  local function rowsShown()
    local out = {}
    for _, row in ipairs(ui().rows) do
      if shown(row) then out[#out + 1] = row.itemID end
    end
    return out
  end
  local function rowOf(itemID)
    for _, row in ipairs(ui().rows) do
      if shown(row) and row.itemID == itemID then return row end
    end
  end
  local function open() press(host.boardChips.blackwater) end

  -- What the Companion wrote, as the site makes it: the elixir listed at home for more than it sells
  -- for, the wraps by nobody, the herb a copper over what it counts on. The suit has versions.
  local SECTIONS = {
    I = "13493=1500000=1500000===10=0=34,8846=1901=1901===900=0=12,10164=90000=90000===3=0=5",
    H = "168", S = "13493=42=42=1300000=1300000,9433=14=14=100000=100000,8846=4200=60=2000=2000,10164=70=70=90000=90000",
    V = "10164=12753=70=70=90000=90000",
    B = AT .. ",13493=500000=3=1300000=10,9433=25000=3=90000=0,8846=1000=500=1900=900",
    L = "13493=1x500000/2x900000,9433=3x25000,8846=500x1000,10164=1x1000",
  }
  local function adopt(over, ts)
    local parts = { "GCF1;s;90;Forever;Horde;" .. (ts or AT) }
    for _, k in ipairs({ "I", "H", "S", "V", "T", "B", "L" }) do
      local body = SECTIONS[k]
      if over and over[k] ~= nil then body = over[k] end
      if body then parts[#parts + 1] = k .. ":" .. body end
    end
    assert.is_truthy(GC.Data.AdoptForeverPayload(table.concat(parts, ";"),
      { region = 90, realm = "Forever", faction = "Horde" }))
  end
  -- The player's own read of Blackwater, and their own whole list of the home house.
  local function scanned(at, items)
    GC.ForeverScan.Store().blackwater = { v = 2, region = 90, realm = "Forever", server = "6949", faction = "Horde",
      at = at, source = "browse", itemCount = 3, items = items }
  end
  local function homeScan(at, items, over)
    local fold = { v = 2, region = 90, realm = "Forever", faction = "Horde", at = at, source = "replicate+browse",
      itemCount = 1, items = items }
    for k, v in pairs(over or {}) do fold[k] = v end
    GC.ForeverScan.Store().fold = fold
  end

  -- The window's chips, as UI/SniperFrame.lua's createFrame leaves them, and the board on them.
  local function attach()
    host = CreateFrame("Frame")
    host:SetSize(720, 540)
    host.boardChips = {}
    for _, id in ipairs({ "commodities", "items" }) do
      local chip = GC.Theme.BoardTab(host, "Interface\\Icons\\INV_Misc_Bag_10", "bag")
      chip:SetLabel(id == "commodities" and "COMMODITIES" or "ITEMS")
      host.boardChips[id] = chip
    end
    host.scroll = CreateFrame("ScrollFrame", nil, host)
    host.headerRow = CreateFrame("Frame", nil, host)
    host.dealsChrome = { host.boardChips.commodities, host.boardChips.items }
    local board = "commodities"
    GC.Sniper = {
      ShowView = function(v) views[#views + 1] = v end,
      _SetBoard = function(id) boards[#boards + 1] = id; board = id end,
      _PaintBoardChips = function(target)
        for id, chip in pairs((target or host).boardChips) do chip:SetVariant(board == id and "active" or "ghost") end
      end,
      _LayoutBoardRow = function() end,
      -- The game's own tooltip of the item, drawn again by `draw` when its data comes late.
      _ShowItemTooltip = function(owner, itemID, draw)
        _G.GameTooltip:SetOwner(owner)
        tip, owner.drawAgain = { "item " .. itemID }, draw
      end,
    }
    local create = _G.CreateFrame
    _G.CreateFrame = function(...)
      local f = create(...)
      events[#events + 1] = f
      return f
    end
    helper.loadModule("UI/SniperBlackwater_Camelot.lua", GC)
    _G.CreateFrame = create
    BW = GC.Blackwater
    BW.Attach(host, { panelLeft = 20, panelRightInset = 20, top = -120, bottom = 12 })
    ui().container:SetSize(680, 400)
    ui().scroll:SetSize(680, 250)
    -- Which way each chip was last painted (the kit's button keeps it in its own upvalues).
    for _, chip in pairs(host.boardChips) do
      local set = chip.SetVariant
      function chip.SetVariant(self, name) self.variant = name; return set(self, name) end
    end
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    restore = W.install()
    W.CLIENT_METRICS = true   -- the board is laid out by how wide its words draw
    timers, events, tip, clock, startedOver, loads = {}, {}, {}, NOW, {}, {}
    _G.C_Timer = { After = function(s, fn) timers[#timers + 1] = { s = s, fn = fn } end }
    _G.time = function() return clock end
    _G.date = os.date
    _G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 2026", 16001 end
    vendor, asked = { [ELIXIR] = 0, [WRAPS] = 2000, [HERB] = 100 }, {}
    _G.C_Item = {
      GetItemIconByID = function(id) return 100000 + id end,
      GetItemNameByID = function(id) return NAMES[id] end,
      GetItemQualityByID = function() return 2 end,
      -- C_Item.GetItemInfo: the quality is the third value, what a vendor pays the eleventh.
      GetItemInfo = function(id)
        asked[#asked + 1] = id
        if vendor[id] == nil then return nil end
        return NAMES[id], "link", 2, 1, 0, "", "", 1, "", 0, vendor[id]
      end,
      GetItemMaxStackSizeByID = function(id) return ({ [ELIXIR] = 1, [WRAPS] = 1, [HERB] = 20 })[id] end,
      RequestLoadItemDataByID = function(id) loads[#loads + 1] = id end,
    }
    _G.ITEM_QUALITY_COLORS = { [2] = { r = 0.12, g = 1, b = 0, hex = "|cff1eff00" } }
    -- The game's tooltip: a frame, for the row's card docks on it (the real UI/DealCard.lua).
    _G.GameTooltip = W.CreateFrame("GameTooltip")
    _G.GameTooltip:SetSize(240, 300)
    local owner
    function _G.GameTooltip.SetOwner(_, frame) owner = frame end
    function _G.GameTooltip.GetOwner() return owner end
    function _G.GameTooltip.GetBottom() return 400 end
    function _G.GameTooltip.GetTop() return 700 end
    function _G.GameTooltip.GetLeft() return 900 end
    function _G.GameTooltip.SetText(_, text) tip = { plain(text) } end
    function _G.GameTooltip.AddLine(_, text) tip[#tip + 1] = plain(text) end

    GC = helper.loadModule("UI/Theme.lua", {})
    GC.db = { runs = {} }
    for _, module in ipairs({ "Core/Game.lua", "Core/ImportString.lua", "Core/Data.lua", "Core/ForeverFold.lua",
      "Core/ForeverWeek.lua", "Core/ForeverScan.lua", "Core/ForeverValue.lua", "Core/ForeverItemMarket.lua",
      "Core/ForeverFlips.lua", "Core/ForeverDeals.lua", "Core/ForeverGearLoop.lua", "Core/ForeverKinds.lua",
      "Core/ForeverNames.lua", "Core/AppRuns.lua", "Core/Acquisitions.lua",
      "Core/GroupRules.lua", "Core/HoldingsRecord.lua", "Core/DealCard.lua", "UI/DealCard.lua" }) do
      helper.loadModule(module, GC)
    end
    GC.Ledger = { Context = function() return { char = ME, region = "eu" } end }
    GC.Acquisitions.Init(GC.db)
    GC.ForeverScan.Init(GC.db, { now = function() return clock end, passport = function()
      return { interface = 16001, build = "1.60.1.71619", region = 90, realm = "Forever", server = "6949", faction = "Horde" }
    end })
    adopt()
    views, boards, held = {}, {}, {}
    -- What the character has of an item, in the bags and the bank (Services/CraftClient.lua).
    GC.CraftClient = { Char = function() return ME end, CountOf = function(itemID) return held[itemID] or 0 end }
    GC.Buy = {
      _SetLineCap = function(code, itemID, copper)
        GC.db.runLineCaps = GC.db.runLineCaps or {}
        GC.db.runLineCaps[code] = GC.db.runLineCaps[code] or {}
        GC.db.runLineCaps[code][itemID] = copper
      end,
      SelectRun = function(code) selected = code end,
      StartOver = function(code) startedOver[#startedOver + 1] = code end,
    }
    attach()
  end)

  after_each(function()
    W.CLIENT_METRICS = false
    restore()
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  -- DEALS' own clock, four times a second.
  local function beat() GC.Sniper._PaintBoardChips() end
  -- A purchase at an auction house, on this board's list or anywhere else.
  local function bought(itemID, n, at, who, source)
    assert.is_truthy(GC.Acquisitions.Record({ source = source or "goldcap_buy", itemID = itemID, quantity = n,
      total = n, acquiredAt = at or clock, character = who or ME, region = "eu" }))
  end
  -- The last reading of the character's bank, mailbox or listed lots.
  local function read(place, items, at)
    assert.is_true(GC.HoldingsRecord.Record(ME, "eu", place, items, true, at or clock))
  end
  -- `after`: what comes between the client's word and the board's next beat.
  local function itemInfo(itemID, after)
    for _, f in ipairs(events) do
      local on = W.state(f).scripts and W.state(f).scripts.OnEvent
      if on then on(f, "GET_ITEM_INFO_RECEIVED", itemID, true) end
    end
    if after then after() end
    for _, t in ipairs(timers) do if t.s == 0.3 then t.fn() end end
    timers = {}
  end

  it("adds a third tab after ITEMS, the goblin's, that counts the rows", function()
    local chip = host.boardChips.blackwater
    assert.is_truthy(chip)
    assert.equal("BLACKWATER", plain(chip.label))
    assert.equal(3, chip.countValue)
    assert.equal("buy there, sell here", textOf(chip.sub))
    assert.equal("Interface\\Icons\\Achievement_Goblinhead", W.state(chip.icon).file)
    assert.same({ "LEFT", host.boardChips.items, "RIGHT" }, { W.state(chip).points[1][1], W.state(chip).points[1][2],
      W.state(chip).points[1][3] })
    -- setView shows and hides it with the rest of the Deals chrome.
    assert.equal(chip, host.dealsChrome[#host.dealsChrome])
  end)

  it("puts its own board over the rows while it is chosen, what makes the most first", function()
    open()
    assert.is_true(BW.Active())
    assert.is_true(shown(ui().container))
    assert.is_false(shown(host.scroll))
    assert.is_false(shown(host.headerRow))
    -- The suit has versions, and no one price.
    assert.same({ ELIXIR, HERB, WRAPS }, rowsShown())
    assert.same({ "BLACKWATER", "SELLS FOR", "YOU MAKE" },
      { textOf(ui().head.bw), textOf(ui().head.home), textOf(ui().head.make) })
    -- 1405000 + 80500 + 60500 after the cut, for 2300000 + 100000 + 25000.
    assert.equal("+" .. money(1546000), textOf(ui().banner.big))
    assert.equal("after the 5% cut, at the price each item really sells for at home", textOf(ui().banner.what))
    assert.equal("to buy it all: " .. money(2425000), textOf(ui().banner.cost))
    -- The other chips go dark under it, and come back as they were when it is let go.
    assert.equal("active", host.boardChips.blackwater.variant)
    assert.equal("ghost", host.boardChips.commodities.variant)
  end)

  it("says of a row what a unit costs, how many to take, what it sells for and what they all make", function()
    open()
    local cells = {
      -- One at 50g and two at 90g: 76g each, and so the row adds up. 130g by its sales, listed at home from 150g.
      { ELIXIR, "Recipe: Greater Arcane Elixir", money(766666), "buy 3 of 3", money(1300000), "now from 150g",
        "+" .. money(1405000), "for 3 · +61%", "home buys about 6 a day" },
      -- A quarter of a day is 150 of it, five bag slots 100.
      { HERB, "Gromsblood", money(1000), "buy 100 of 500", money(1900), "now from 19s 1c", "+" .. money(80500),
        "for 100 · +80%", "home buys about 600 a day" },
      -- 14 a week: ten percent under its median, and one at a time.
      { WRAPS, "Forgotten Wraps", money(25000), "buy 1 of 3", money(90000), "none listed now", "+" .. money(60500),
        "for 1 · +242%", "home buys about 2 a day" },
    }
    for _, c in ipairs(cells) do
      local row = rowOf(c[1])
      assert.same({ c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9] },
        { textOf(row.name), textOf(row.bw), textOf(row.bwQty), textOf(row.home), textOf(row.homeQty), textOf(row.make),
          textOf(row.pct), textOf(row.sub) })
    end
  end)

  -- What the card under a hovered row's tooltip says, from the top: a fact as { label, value }.
  local function hover(itemID)
    W.state(rowOf(itemID)).scripts.OnEnter(rowOf(itemID))
    local card = GC.DealCardUI._Frame()
    local out = { textOf(card.pill.text), { textOf(card.bigLabel), textOf(card.bigValue) },
      { textOf(card.subLabel), textOf(card.subValue) } }
    for _, note in ipairs(card.notes) do if shown(note) then out[#out + 1] = textOf(note) end end
    for _, fact in ipairs(card.facts) do
      if shown(fact.left) then out[#out + 1] = { textOf(fact.left), textOf(fact.right) } end
    end
    return out
  end

  it("says on a row's card what to do at each house, and what that goes by", function()
    open()
    assert.same({ "buy 3 of 3", { "Profit", "+" .. money(1405000) }, { "for 3, after the 5% cut", "+61%" },
      { "AT BLACKWATER", "" }, { "You spend", money(2300000) }, { "Pay at most", money(1073913) .. " each" },
      { "AT HOME", "" }, { "Sells for", money(1300000) .. " each" }, { "Cheapest now", money(1500000) },
      { "Sold in 7 days", "42" } }, hover(ELIXIR))
    -- The item's own tooltip keeps the game's lines, and GoldCap's block under every item's stands aside:
    -- it names other prices for the same item (UI/Tooltip.lua).
    assert.same({ "item 13493" }, tip)
    assert.is_true(rowOf(ELIXIR).goldcapOwnLines)
    assert.same({ "buy 1 of 3", { "Profit", "+" .. money(60500) }, { "for 1, after the 5% cut", "+242%" },
      "Only 1: home buys about 2 a day, and others sell there too.",
      { "AT BLACKWATER", "" }, { "You spend", money(25000) }, { "Pay at most", money(74347) .. " each" },
      { "AT HOME", "" }, { "Sells for", money(90000) .. " each" }, { "Cheapest now", "none listed now" },
      { "Sold in 7 days", "14" } }, hover(WRAPS))
    -- The herb's 60 buyers took 4,200 of it: the row says 600 a day, and so does this.
    local herb = hover(HERB)
    assert.same({ "buy 100 of 500", "Only 100: GoldCap stops at 5 bag slots of one item.", { "Sold in 7 days", "4,200" } },
      { herb[1], herb[4], herb[#herb] })
    -- Forty of them are in the bags already.
    held[HERB] = 40
    BW.OnView("deals")
    herb = hover(HERB)
    assert.same({ "buy 60 of 500", "Only 60: GoldCap stops at 5 bag slots of one item.", "You already hold 40" },
      { herb[1], herb[4], herb[5] })
    -- The item's data comes after the hover: the whole tooltip is drawn again, its card too.
    GC.DealCardUI.Hide()
    rowOf(HERB).drawAgain(rowOf(HERB))
    assert.is_true(shown(GC.DealCardUI._Frame()))
  end)

  it("draws the card again when a new list puts another item, or other figures, under the pointer", function()
    open()
    hover(ELIXIR)
    local row, card = rowOf(ELIXIR), GC.DealCardUI._Frame()
    clock = NOW + 600
    scanned(NOW + 480, { [HERB] = "1000,500,,b;", [WRAPS] = "25000,3,,b;" })
    beat()
    assert.equal(HERB, row.itemID)
    assert.equal(textOf(row.bwQty), textOf(card.pill.text))
    assert.same({ "item 8846" }, tip)
    W.state(card).scripts.OnUpdate(card, 1)   -- the card's own refresh: it stays while the tooltip is this row's
    assert.is_true(shown(card))
    -- Nothing drawn for a row nobody points at.
    _G.GameTooltip:Hide()
    tip = {}
    clock = NOW + 900
    scanned(NOW + 800, { [HERB] = "900,400,,b;", [WRAPS] = "25000,3,,b;" })
    beat()
    assert.same({}, tip)
  end)

  -- The client lets an item go within seconds, and its name stays known without it.
  it("keeps a name in its quality's colour while the client has dropped the item", function()
    _G.C_Item.GetItemQualityByID = function() return nil end
    _G.ITEM_QUALITY_COLORS[3] = { r = 0, g = 0.44, b = 0.87, hex = "|cff0070dd" }
    GC.db.foreverItemInfo = { [WRAPS] = 2000 * 8 + 3 }
    open()
    local row = rowOf(WRAPS)
    assert.is_truthy(W.state(row.name).text:find("|cff0070dd", 1, true))
  end)

  -- The client need not send OnLeave to a row that goes from under a resting pointer.
  it("takes the tooltip and the light with a row that leaves the board", function()
    open()
    local row = rowOf(WRAPS)
    for _, going in ipairs({ row, rowOf(ELIXIR) }) do
      hover(going.itemID)
      assert.is_true(shown(going.highlight))
      W.state(going).scripts.OnHide(going)
      assert.is_false(shown(going.highlight))
      assert.is_false(shown(_G.GameTooltip))
    end
    -- Another row's tooltip is not this one's to close.
    hover(ELIXIR)
    W.state(row).scripts.OnHide(row)
    assert.is_true(shown(_G.GameTooltip))
  end)

  -- A row has no room for it in a narrow window.
  it("says on the card how often one listing sells at home, while anybody knows", function()
    GC.Data.SellChance = function(id) return ({ [ELIXIR] = 42 })[id] end
    open()
    local elixir, wraps = hover(ELIXIR), hover(WRAPS)
    assert.same({ "Listings that sell", "42%" }, elixir[#elixir])
    assert.same({ "Sold in 7 days", "14" }, wraps[#wraps])
  end)

  it("says to buy half of what it says home buys a day", function()
    -- 27 a week is 3.86 a day: "about 4" beside one to buy.
    adopt({ S = SECTIONS.S:gsub("9433=14=14=", "9433=27=27=") })
    open()
    assert.same({ "home buys about 3 a day", "buy 1 of 3" }, { textOf(rowOf(WRAPS).sub), textOf(rowOf(WRAPS).bwQty) })
  end)

  -- The player's own read of Blackwater: newer than the payload's, it says what is there now.
  it("goes by the player's own scan once it is newer, marks what is new and says what is gone", function()
    adopt({ L = "13493=1x500000/2x900000,9433=3x25000", B = AT .. ",13493=500000=3=1300000=10,9433=25000=3=90000=0" })
    open()
    assert.same({ ELIXIR, WRAPS }, rowsShown())
    -- The cheapest elixir and the wraps are bought, and a herb nobody had seen is listed.
    clock = NOW + 600
    scanned(NOW + 480, { [ELIXIR] = "900000,2,,b;", [HERB] = "900,1,,b;", [HERB + 1] = "5,1,,b;" })
    assert.same({ ELIXIR, WRAPS }, rowsShown())
    beat()                                     -- no click: the board follows the scan
    assert.same({ ELIXIR }, rowsShown())
    assert.equal("buy 2 of 2", textOf(rowOf(ELIXIR).bwQty))
    assert.equal("Your scan of Blackwater, 2m ago: 0 new, 1 bought out since " .. os.date("%H:%M", AT) .. ".",
      textOf(ui().dock.note))
    -- A unit of the herb makes too little; ten times dearer, one of it is worth a line, and is new.
    adopt({ S = SECTIONS.S:gsub("8846=4200=60=2000=2000", "8846=70=70=20000=20000"), I = "13493=1500000=1500000===10=0=34",
      L = "13493=1x500000/2x900000", B = AT .. ",13493=500000=3=1300000=10" })
    beat()
    assert.same({ ELIXIR, HERB }, rowsShown())
    assert.equal("NEW home buys about 10 a day", textOf(rowOf(HERB).sub))
    assert.equal(2, host.boardChips.blackwater.countValue)
    -- goldcap.gg's next prices are newer again.
    adopt({ B = (NOW + 500) .. SECTIONS.B:sub(#tostring(AT) + 1) }, NOW + 500)
    beat()
    assert.same({ ELIXIR, HERB, WRAPS }, rowsShown())
    assert.equal("home buys about 600 a day", textOf(rowOf(HERB).sub))
  end)

  -- goldcap.gg's side may be a day or two old by then, and an hour alone would read as today's.
  it("names the hour something was bought out since only while that was today", function()
    adopt({ B = AT .. ",13493=500000=3=1300000=10,9433=25000=3=90000=0" })
    open()
    for _, c in ipairs({ { 11 * 3600, "Your scan of Blackwater, 0s ago: 0 new, 1 bought out since " .. os.date("%H:%M", AT) .. "." },
        { 12 * 3600, "Your scan of Blackwater, 0s ago." } }) do
      clock = AT + c[1]
      scanned(clock, { [ELIXIR] = "500000,1,,b;", [HERB] = "1000,500,,b;" })
      beat()
      assert.equal(c[2], textOf(ui().dock.note))
    end
  end)

  it("reads the player's scan with no Blackwater prices from goldcap.gg", function()
    adopt({ B = false, L = false })
    scanned(NOW, { [ELIXIR] = "500000,1,,b;" })
    open()
    assert.same({ ELIXIR }, rowsShown())
    assert.equal("Your scan of Blackwater, 0s ago.", textOf(ui().dock.note))
  end)

  -- DEALS paints its chips four times a second, and a scan of Blackwater lists thousands of items.
  it("works the list out once for what there is, and only its age goes on", function()
    scanned(NOW, { [ELIXIR] = "500000,1,,b;" })
    open()
    local rows, works = GC.ForeverFlips.Rows, 0
    GC.ForeverFlips.Rows = function(...) works = works + 1; return rows(...) end
    clock = NOW + 300
    for _ = 1, 5 do beat() end
    assert.equal(0, works)
    assert.is_truthy(textOf(ui().dock.note):find("^Your scan of Blackwater, 5m ago:"))
    scanned(clock, { [ELIXIR] = "900000,1,,b;" })
    for _ = 1, 5 do beat() end
    assert.equal(1, works)
    assert.is_truthy(textOf(ui().dock.note):find("^Your scan of Blackwater, 0s ago:"))
  end)

  -- The player's own look at home is the freshest there is, and moves the rows at once.
  it("holds the price under the cheapest listing of the player's own home scan", function()
    homeScan(NOW, { [ELIXIR] = "1000000,4,2,;0x1000000", [WRAPS] = "80000,1,1,;0x80000" })
    open()
    assert.equal(money(999999), textOf(rowOf(ELIXIR).home))
    assert.equal("now from 100g", textOf(rowOf(ELIXIR).homeQty))
    assert.equal("now from 8g", textOf(rowOf(WRAPS).homeQty))
    -- That scan was whole and lists no herb: nobody sells one now, and the old listing holds nothing.
    assert.equal("none listed now", textOf(rowOf(HERB).homeQty))
    assert.equal(money(1900), textOf(rowOf(HERB).home))   -- goldcap.gg's own price: no days of it came
    -- One cut short says nothing of what it lacks.
    homeScan(NOW, { [ELIXIR] = "1000000,4,2,;0x1000000" }, { partial = true })
    beat()
    assert.equal("now from 19s 1c", textOf(rowOf(HERB).homeQty))
  end)

  -- A price is held a copper under the cheapest listing: cut shorter than that price, the listing read cheaper
  -- than what stands over it ("13s 74c", "now from 13s").
  it("never writes what is listed at home lower than the price it holds down", function()
    homeScan(NOW, { [ELIXIR] = "1012345,4,2,;0x1012345", [HERB] = "1375,900,9,;0x1375" })
    open()
    local function says(itemID) return { textOf(rowOf(itemID).home), textOf(rowOf(itemID).homeQty) } end
    assert.same({ money(1012344), "now from 101g 23s" }, says(ELIXIR))
    assert.same({ money(1374), "now from 13s 75c" }, says(HERB))
  end)

  it("says how old both houses' prices are, and drops the home one where there is no room for both", function()
    open()
    assert.equal(("Blackwater prices as of %s. /reload loads the newest."):format(os.date("%H:%M", AT)),
      textOf(ui().dock.note))
    -- The elixir was seen at home 34 minutes before the payload was made, a minute ago.
    assert.equal("Home prices up to 35m old", textOf(ui().dock.homeAge))
    ui().container:SetSize(400, 400)
    BW.Paint()
    assert.equal("", textOf(ui().dock.homeAge))
  end)

  it("says so once the prices are old", function()
    clock = AT + 4 * 3600
    open()
    assert.equal("These prices are 4h old. The Companion brings new ones from goldcap.gg.", textOf(ui().dock.note))
  end)

  -- How often one listing sells at home (GC.Data.SellChance), after how fast it sells; 0% too, and
  -- nothing without a figure.
  it("says under a row's name how often one listing sells at home, while it fits on the line", function()
    local chances = { [ELIXIR] = 42, [WRAPS] = 0 }
    GC.Data.SellChance = function(id) return chances[id] end
    ui().container:SetSize(900, 400)
    ui().scroll:SetSize(900, 250)
    open()
    assert.equal("home buys about 6 a day · 42% of listings sell", textOf(rowOf(ELIXIR).sub))
    assert.equal("home buys about 2 a day · 0% of listings sell", textOf(rowOf(WRAPS).sub))
    assert.equal("home buys about 600 a day", textOf(rowOf(HERB).sub))
    ui().scroll:SetSize(560, 250)
    BW.Paint()
    assert.equal("home buys about 6 a day", textOf(rowOf(ELIXIR).sub))
  end)

  -- Nothing on a row is cut short: a name or a line too long for its room takes a second one.
  it("grows a row whose name needs two lines, and moves the ones under it", function()
    open()
    local before = W.state(rowOf(HERB)).points[1][5]
    NAMES[ELIXIR] = "Recipe: Greater Arcane Elixir of the Very Long Name Indeed, Second Edition"
    ui().scroll:SetSize(560, 250)
    BW.Paint()
    assert.is_true(rowOf(ELIXIR):GetHeight() > 42)
    assert.is_true(W.state(rowOf(HERB)).points[1][5] < before)
    NAMES[ELIXIR] = "Recipe: Greater Arcane Elixir"
  end)

  -- Every language and text size: what a column, the banner or the dock holds says how big it is.
  describe("in a narrow window", function()
    -- How far from its row's right edge a figure ends, and how wide it draws.
    local function ends(fs) return -W.state(fs).points[1][4] end
    local function narrow(w)
      ui().container:SetSize(w, 400)
      ui().scroll:SetSize(w, 250)
      BW.Paint()
    end

    -- What stands in the board, against what stands beside it: nothing over anything else, nothing cut.
    local function check(what, width)
      local function fits(ok, where) assert.is_true(ok, what .. ": " .. where) end
      local function wide(fs) return fs:GetUnboundedStringWidth() end
      for _, itemID in ipairs({ ELIXIR, HERB, WRAPS }) do
        local row = rowOf(itemID)
        for _, c in ipairs({ { "bw", row.home, row.homeQty }, { "home", row.make, row.pct } }) do
          local right = c[1] == "bw" and row.home or row.make
          fits(ends(row[c[1]]) >= ends(right) + math.max(wide(c[2]), wide(c[3])), c[1])
        end
        local stop = width - W.state(row.name).points[1][4] - W.state(row.name).width
        fits(stop >= ends(row.bw) + math.max(wide(row.bw), wide(row.bwQty)), "name")
        fits(row:GetHeight() >= 14 + row.name:GetStringHeight() + row.sub:GetStringHeight(), "row")
        for _, key in ipairs({ "bw", "home", "make" }) do assert.equal(ends(row[key]), ends(ui().head[key])) end
      end
      for _, pair in ipairs({ { "bw", "home" }, { "home", "make" } }) do
        fits(ends(ui().head[pair[1]]) >= ends(ui().head[pair[2]]) + wide(ui().head[pair[2]]), "heading " .. pair[2])
      end
      local banner, dock = ui().banner, ui().dock
      local x, top = W.state(banner.what).points[1][4], -W.state(banner.what).points[1][5]
      fits(x + W.state(banner.what).width + 10 + wide(banner.cost) + 12 <= width, "banner")
      fits(x - 10 - wide(banner.big) + wide(banner.over) + 12 <= width, "banner's top line")
      fits(banner:GetHeight() >= top + banner.what:GetStringHeight(), "banner's height")
      local spend = 10 + dock.button:GetWidth() + 14 - W.state(dock.spendLabel).points[1][4]
      fits(-W.state(dock.spendLabel).points[1][4] >= math.max(wide(dock.make), wide(dock.makeLabel)), "you make")
      fits(W.state(dock.title).points[1][4] + W.state(dock.title).width
        <= width - spend - math.max(wide(dock.spend), wide(dock.spendLabel)), "ticked")
      fits(not shown(dock.sub) or wide(dock.sub) <= W.state(dock.title).width, "where they go")
      fits(dock.top >= 8 + dock.title:GetStringHeight(), "rule")
      fits(dock:GetHeight() >= dock.top + dock.note:GetStringHeight(), "note")
    end

    it("keeps its words apart and whole in every language, at the usual text size and the largest", function()
      for _, code in ipairs(helper.localeCodes()) do
        helper.loadModule("Locale/" .. code .. ".lua", GC)
        GC.ActivateLocale(code)
        for _, scale in ipairs({ 1, 1.3 }) do
          GC.Theme.SetScale(scale)
          attach()
          open()
          press(ui().head.all)
          narrow(524)
          check(code .. " at " .. scale, 524)
          press(ui().head.all)
          check(code .. " at " .. scale .. ", nothing ticked", 524)
          for _, itemID in ipairs({ ELIXIR, HERB, WRAPS }) do
            hover(itemID)
            for _, fact in ipairs(GC.DealCardUI._Frame().facts) do
              assert.is_true(fact.left:GetUnboundedStringWidth() <= W.state(fact.left).width,
                code .. " at " .. scale .. ", on the card: " .. textOf(fact.left))
            end
          end
        end
      end
      GC.Theme.SetScale(1)
      GC.ActivateLocale("enUS")
    end)

    it("is as it was drawn where there is room, and drops only what can be spared where there is none", function()
      open()
      press(ui().head.all)
      assert.equal(58, ui().banner:GetHeight())
      assert.equal(42, rowOf(HERB):GetHeight())
      assert.is_true(shown(ui().dock.stack[1]))
      assert.is_true(shown(ui().dock.sub))
      assert.equal("BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK", textOf(ui().banner.over))
      narrow(300)
      assert.equal("BLACKWATER AUCTION HOUSE", textOf(ui().banner.over))
      narrow(400)
      assert.is_true(ui().banner:GetHeight() > 58)
      assert.is_false(shown(ui().dock.sub))
      assert.equal("3 ticked", textOf(ui().dock.title))
      assert.equal("19s 1c", textOf(rowOf(HERB).homeQty))
      check("400 wide", 400)
    end)
  end)

  it("gives the board back to COMMODITIES or ITEMS when one of them is chosen", function()
    open()
    GC.Sniper._SetBoard("items")
    assert.same({ "items" }, boards)
    assert.is_false(BW.Active())
    assert.is_false(shown(ui().container))
    assert.is_true(shown(host.scroll))
    assert.is_true(shown(host.headerRow))
  end)

  it("follows the rail: gone on SELL, back on DEALS while it is still chosen", function()
    open()
    BW.OnView("sell")
    assert.is_false(shown(ui().container))
    -- A purchase meanwhile: the list is worked out anew as it comes up.
    held[WRAPS] = 1
    BW.OnView("deals")
    assert.is_true(shown(ui().container))
    assert.is_false(shown(host.scroll))
    assert.same({ ELIXIR, HERB }, rowsShown())
  end)

  local function glyph(take) return W.state(take.mark).texCoord end
  local function coords(name) return { GC.Theme.IconCoords(name) } end

  -- Seen in the game 2026-11-22: the owner wants nothing taken until ticked, and all or none at once.
  it("ticks nothing until the player does, and counts only the ticked rows in the dock and on the button", function()
    open()
    assert.equal("ADD 0 TO BUY", plain(ui().dock.button.label))
    assert.is_false(W.state(ui().dock.button).enabled)
    assert.equal("Tick the flips to buy", textOf(ui().dock.title))
    -- No icons to keep room for: the words start at the dock's edge, as its note does.
    local function starts(fs) return W.state(fs).points[1][4] end
    assert.equal(starts(ui().dock.rule), starts(ui().dock.title))
    for i = 1, 3 do assert.same(coords("plus"), glyph(ui().rows[i].take)) end
    assert.same(coords("plus"), glyph(ui().head.all))
    press(ui().rows[1].take)
    press(ui().rows[3].take)
    assert.equal("ADD 2 TO BUY", plain(ui().dock.button.label))
    assert.is_true(W.state(ui().dock.button).enabled)
    assert.equal("2 ticked", textOf(ui().dock.title))
    assert.is_true(starts(ui().dock.title) > starts(ui().dock.rule) + ui().dock.stack[1]:GetWidth())
    assert.equal(money(2325000), textOf(ui().dock.spend))
    assert.equal("+" .. money(1465500), textOf(ui().dock.make))
    assert.is_false(shown(ui().rows[2].take.fill))
    assert.same(coords("plus"), glyph(ui().rows[2].take))
    assert.same(coords("check"), glyph(ui().rows[1].take))
    assert.same(coords("minus"), glyph(ui().head.all))
  end)

  it("ticks every row with the box over the column, and none with it once all are ticked", function()
    open()
    press(ui().rows[2].take)
    press(ui().head.all)
    assert.equal("ADD 3 TO BUY", plain(ui().dock.button.label))
    for i = 1, 3 do assert.same(coords("check"), glyph(ui().rows[i].take)) end
    assert.same(coords("check"), glyph(ui().head.all))
    press(ui().head.all)
    assert.equal("ADD 0 TO BUY", plain(ui().dock.button.label))
    for i = 1, 3 do assert.is_false(shown(ui().rows[i].take.fill)) end
    assert.same(coords("plus"), glyph(ui().head.all))
  end)

  -- Held is all the player has, wherever it is: `want` is what home takes at once. The elixir's is three,
  -- the herb's a hundred.
  describe("what the player has already", function()
    local function counts()
      open()
      BW.OnView("deals")
      return rowOf(ELIXIR) and textOf(rowOf(ELIXIR).bwQty), rowOf(HERB) and textOf(rowOf(HERB).bwQty)
    end
    local HOUR = 3600
    local cases = {
      { "in the bags", function() held[ELIXIR], held[HERB] = 1, 40 end, "buy 2 of 3", "buy 60 of 500" },
      { "enough of it", function() held[ELIXIR], held[HERB] = 3, 100 end },
      { "in the bank, which this session has not opened", function() read("bank", { [ELIXIR] = 1, [HERB] = 40 }) end,
        "buy 2 of 3", "buy 60 of 500" },
      { "in the bank, which the client counts itself by now", function()
        read("bank", { [ELIXIR] = 1, [HERB] = 40 })
        GC.HoldingsRecord.bankOpened, held[ELIXIR], held[HERB] = true, 1, 40
      end, "buy 2 of 3", "buy 60 of 500" },
      { "in the mailbox", function() read("mail", { [ELIXIR] = 1, [HERB] = 40 }) end, "buy 2 of 3", "buy 60 of 500" },
      { "up at home", function() read("auctions", { [ELIXIR] = 1, [HERB] = 40 }, NOW - 23 * HOUR) end,
        "buy 2 of 3", "buy 60 of 500" },
      { "up at home a day ago: no auction is that long", function()
        read("auctions", { [ELIXIR] = 1, [HERB] = 40 }, NOW - 24 * HOUR)
      end, "buy 3 of 3", "buy 100 of 500" },
      -- Before the prices were read, so Blackwater's own count is right without them.
      { "bought since the mailbox was last opened", function()
        read("mail", {}, AT - 9 * HOUR)
        bought(ELIXIR, 1, AT - 8 * HOUR)
        bought(HERB, 40, AT - 60, nil, "auction_house")
      end, "buy 2 of 3", "buy 60 of 500" },
      { "bought with no mailbox ever opened", function() bought(ELIXIR, 1, AT - 60) end, "buy 2 of 3", "buy 100 of 500" },
      { "bought before it, and taken out", function()
        bought(ELIXIR, 1, AT - 8 * HOUR)
        read("mail", {}, AT - 7 * HOUR)
      end, "buy 3 of 3", "buy 100 of 500" },
      { "made, or bought from a vendor: nothing on its way", function()
        bought(HERB, 40, AT - 60, nil, "craft")
        bought(HERB, 40, AT - 60, nil, "vendor")
      end, "buy 3 of 3", "buy 100 of 500" },
      { "bought by another character", function() bought(ELIXIR, 1, AT - 60, ALT) end, "buy 3 of 3", "buy 100 of 500" },
      { "here and there", function()
        held[HERB] = 10
        read("mail", { [HERB] = 20 }, AT - 9 * HOUR)
        read("auctions", { [HERB] = 30 }, AT - 9 * HOUR)
        bought(HERB, 15, AT - 60)
      end, "buy 3 of 3", "buy 25 of 500" },
    }
    for _, c in ipairs(cases) do
      it("comes off how many to buy: " .. c[1], function()
        c[2]()
        assert.same({ c[3], c[4] }, { counts() })
      end)
    end
  end)

  -- 46 of the 149 rows of 2026-12-26 had fewer there than home would take, and came back once bought.
  it("leaves out what was bought there since its prices were read, whoever of the account bought it", function()
    adopt({ L = "13493=1x500000,9433=3x25000,8846=60x1000" })
    open()
    assert.same({ ELIXIR, WRAPS, HERB }, rowsShown())
    clock = NOW + 60
    bought(ELIXIR, 1)
    bought(HERB, 55, nil, ALT, "auction_house")
    beat()                             -- no click: the board follows the purchase
    assert.same({ WRAPS }, rowsShown())   -- five herbs are left there, and make too little
    -- A scan made since: what it lists is there.
    clock = NOW + 600
    scanned(clock, { [ELIXIR] = "500000,1,,b;", [WRAPS] = "25000,3,,b;" })
    beat()
    assert.same({ ELIXIR, WRAPS }, rowsShown())
    assert.equal("Your scan of Blackwater, 0s ago: 1 new, 0 bought out since " .. os.date("%H:%M", AT) .. ".",
      textOf(ui().dock.note))
    clock = NOW + 660
    bought(ELIXIR, 1)
    beat()
    assert.same({ WRAPS }, rowsShown())
  end)

  -- The client keeps what it knows of an item for seconds: a press of ADD wrote 150 herbs for the 100 the
  -- row had shown, and one elixir for three.
  it("keeps what the client said of an item's stack, and asks for one it does not hold", function()
    open()
    press(ui().head.all)
    local item = _G.C_Item
    local says = item.GetItemMaxStackSizeByID
    item.GetItemMaxStackSizeByID = function() return nil end
    press(ui().dock.button)
    local lines = {}
    for _, line in ipairs(GC.AppRuns.Get(GC.ForeverScan.Prefs().blackwaterList).lines) do lines[line.i] = line.q end
    assert.same({ [ELIXIR] = 3, [HERB] = 100, [WRAPS] = 1 }, lines)
    assert.same({}, loads)
    -- A session in which it has said nothing: no more than one to a slot, till it answers.
    attach()
    open()
    assert.equal("buy 1 of 3", textOf(rowOf(ELIXIR).bwQty))
    assert.is_nil(rowOf(HERB))
    local asks = {}
    for _, id in ipairs(loads) do asks[id] = true end
    assert.same({ [HERB] = true, [WRAPS] = true, [ELIXIR] = true }, asks)
    item.GetItemMaxStackSizeByID = says
    itemInfo(HERB)
    assert.equal("buy 3 of 3", textOf(rowOf(ELIXIR).bwQty))
    assert.equal("buy 100 of 500", textOf(rowOf(HERB).bwQty))
  end)

  -- The owner's client, 2026-12-26: "buy 2 of 45" of a formula ten of which sell a day, as of a commodity.
  it("takes a recipe for no commodity while the client says nothing of its stack", function()
    local item = _G.C_Item
    item.GetItemMaxStackSizeByID = function() return nil end
    item.GetItemInfoInstant = function(id)
      return id, "", "", "", 1, id == ELIXIR and 9 or 7, 0
    end
    attach()
    open()
    assert.equal("buy 3 of 3", textOf(rowOf(ELIXIR).bwQty))
    for _, id in ipairs(loads) do assert.not_equal(ELIXIR, id) end
  end)

  -- It lets the item go again before the list is worked out anew.
  it("reads the stack in the moment the client has the item", function()
    local here
    _G.C_Item.GetItemMaxStackSizeByID = function(id) return id == here and 20 or nil end
    attach()
    open()
    assert.is_nil(rowOf(HERB))
    here = HERB
    itemInfo(HERB, function() here = nil end)
    assert.equal("buy 100 of 500", textOf(rowOf(HERB).bwQty))
  end)

  describe("ADD TO BUY", function()
    local function run() return GC.AppRuns.Get(GC.ForeverScan.Prefs().blackwaterList) end
    local function lines()
      local out = {}
      for _, line in ipairs(run().lines) do out[line.i] = { q = line.q, h = line.h } end
      return out
    end

    it("writes the ticked rows to BUY as one list, each as many as its row says, capped where it stops paying", function()
      open()
      held[ELIXIR] = 1
      press(ui().head.all)
      press(ui().rows[2].take)       -- not the herb
      press(ui().dock.button)
      assert.equal("Blackwater flips", run().name)
      -- Three wanted and one in the bags: two more than it holds.
      assert.same({ [ELIXIR] = { q = 2, h = 1 }, [WRAPS] = { q = 1, h = 0 } }, lines())
      assert.same({ [ELIXIR] = 1073913, [WRAPS] = GC.ForeverFlips.Cap(90000) }, GC.db.runLineCaps[run().code])
      assert.same({ run().code }, startedOver)
      assert.equal(run().code, selected)
      assert.same({ "buy" }, views)
    end)

    it("writes the same list anew at every press, over what is held by then", function()
      open()
      press(ui().head.all)
      press(ui().dock.button)
      local code = run().code
      assert.same({ [ELIXIR] = { q = 3, h = 0 }, [WRAPS] = { q = 1, h = 0 }, [HERB] = { q = 100, h = 0 } }, lines())
      -- One elixir and the wraps are bought: they come by mail, and the bags do not show them.
      clock = NOW + 300
      bought(ELIXIR, 1)
      bought(WRAPS, 1)
      clock = NOW + 400
      scanned(clock, { [ELIXIR] = "900000,2,,b;", [WRAPS] = "25000,2,,b;", [HERB] = "1000,500,,b;" })
      beat()
      assert.same({ ELIXIR, HERB }, rowsShown())
      assert.equal("buy 2 of 2", textOf(rowOf(ELIXIR).bwQty))
      press(rowOf(HERB).take)        -- let go of the herb
      press(ui().dock.button)
      assert.equal(code, run().code)
      assert.same({ [ELIXIR] = { q = 2, h = 1 } }, lines())
      assert.same({ code, code }, startedOver)
      -- Fetched from the mailbox: the same two are still to buy.
      clock = NOW + 500
      held[ELIXIR], held[WRAPS] = 1, 1
      read("mail", {})
      press(ui().dock.button)
      assert.same({ [ELIXIR] = { q = 2, h = 1 } }, lines())
      -- The next day, all of it sold: the same rows again, ticked as they were.
      held[ELIXIR], held[WRAPS] = nil, nil
      clock = NOW + 20 * 3600
      adopt({ B = (clock - 60) .. SECTIONS.B:sub(#tostring(AT) + 1) }, clock - 60)
      press(ui().dock.button)
      assert.same({ [ELIXIR] = { q = 3, h = 0 }, [WRAPS] = { q = 1, h = 0 } }, lines())
    end)

    it("makes another list once the player has deleted it, with nothing bought on it forgotten", function()
      open()
      press(rowOf(ELIXIR).take)
      press(ui().dock.button)
      local code = run().code
      clock = NOW + 300
      bought(ELIXIR, 1)
      GC.AppRuns.Remove(code)
      BW.OnView("deals")
      -- The one at 50g is bought: two at 90g are left, and two are what home still takes.
      assert.equal("buy 2 of 2", textOf(rowOf(ELIXIR).bwQty))
      press(ui().dock.button)
      assert.is_truthy(run())
      assert.same({ [ELIXIR] = { q = 2, h = 1 } }, lines())
    end)
  end)

  it("says why it is empty: no prices of Blackwater yet, no sales to go by, or nothing worth it", function()
    local cases = {
      { { B = false, L = false }, "No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync." },
      { { H = "12" }, "This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion." },
      { { B = false, L = false, H = false, S = false },
        "This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion." },
      { { B = tostring(AT), L = false },
        ("Nothing at Blackwater is worth carrying home right now.\n\nBlackwater prices as of %s. /reload loads the newest."):format(os.date("%H:%M", AT)) },
    }
    open()
    for _, c in ipairs(cases) do
      adopt(c[1])
      BW.Paint()
      assert.is_true(shown(ui().empty))
      assert.equal(c[2], textOf(ui().empty))
      assert.is_false(shown(ui().dock))
      assert.is_nil(host.boardChips.blackwater.countValue)
    end
    -- How old the prices are that say so, by the minute.
    clock = AT + 5 * 3600
    beat()
    assert.equal("Nothing at Blackwater is worth carrying home right now.\n\nThese prices are 5h old. The Companion brings new ones from goldcap.gg.",
      textOf(ui().empty))
    clock = NOW
    -- Sales three days old say nothing of today.
    adopt(nil, AT - 73 * 3600)
    BW.Paint()
    assert.equal(cases[2][2], textOf(ui().empty))
  end)

  -- The vendor price decides the deposit a row has to stand, and the stack how many fit the bags: an
  -- item the client has not loaded is judged again when it has.
  it("works the list out again when the client says what a vendor pays for an item it waited for", function()
    -- Nor said earlier, when the board was made (GC.ForeverValue keeps an answer).
    vendor[WRAPS], GC.db.foreverItemInfo = nil, nil
    open()
    assert.same({ ELIXIR, HERB, WRAPS }, rowsShown())
    vendor[WRAPS] = 300000           -- a deposit of 6g against a profit of 6g05s
    itemInfo(WRAPS)
    assert.same({ ELIXIR, HERB }, rowsShown())
    asked = {}
    itemInfo(4306)                   -- an item no row waits for
    assert.same({}, asked)
  end)

  it("shows the coin where the client has no goblin icon", function()
    assert.equal("Interface\\Icons\\Achievement_Goblinhead", W.state(ui().banner.goblin).file)
    W.missingTextures["Interface\\Icons\\Achievement_Goblinhead"] = true
    restore()
    restore = W.install()
    W.missingTextures["Interface\\Icons\\Achievement_Goblinhead"] = true
    local again = CreateFrame("Frame")
    again.boardChips = { items = GC.Theme.Button(again, "ghost", "plaque") }
    again.scroll, again.headerRow, again.dealsChrome = CreateFrame("Frame", nil, again), CreateFrame("Frame", nil, again), {}
    helper.loadModule("UI/SniperBlackwater_Camelot.lua", GC)
    GC.Blackwater.Attach(again, { panelLeft = 20, panelRightInset = 20, top = -120, bottom = 12 })
    assert.equal("Interface\\Icons\\INV_Misc_Coin_01", W.state(GC.Blackwater._ui.banner.goblin).file)
    W.missingTextures["Interface\\Icons\\Achievement_Goblinhead"] = nil
  end)

  -- Seen in the game 2026-11-22: with a scan loading items beside the board, the names came and went.
  it("keeps a name once the client said it, and reads the scan's kept name when the client has none", function()
    local known = { [ELIXIR] = "Recipe: Greater Arcane Elixir" }
    loads = {}
    _G.C_Item.GetItemNameByID = function(id) return known[id] end
    _G.C_Item.RequestLoadItemDataByID = function(id) loads[#loads + 1] = id end
    _G.GetLocale = function() return "enUS" end
    GC.db.foreverNames = { v = 1, locale = "enUS", names = { [HERB] = "Gromsblood" } }
    open()
    assert.equal("Recipe: Greater Arcane Elixir", textOf(rowOf(ELIXIR).name))
    assert.equal("Gromsblood", textOf(rowOf(HERB).name))
    assert.equal("item 9433", textOf(rowOf(WRAPS).name))
    assert.same({ WRAPS }, loads)
    -- The client lets the elixir go: the board keeps it, and the scan's store now has it too.
    known[ELIXIR] = nil
    BW.Paint()
    assert.equal("Recipe: Greater Arcane Elixir", textOf(rowOf(ELIXIR).name))
    assert.equal("Recipe: Greater Arcane Elixir", GC.db.foreverNames.names[ELIXIR])
  end)
end)
