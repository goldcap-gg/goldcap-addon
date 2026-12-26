local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- A trip through WoW: Forever's Blackwater (ClickUp 1an60e046c2): the real BLACKWATER board
-- (UI/SniperBlackwater_Camelot.lua), the real BUY tab with its lists, the real count of the bags
-- (Services/CraftClient.lua) and the real stores of what is held and what was bought. The client alone is a
-- double. The board says how many to buy over what the player has, and BUY counts that itself: whatever is
-- held, on its way or already bought, BUY must ask for what the row says.
describe("A trip to Blackwater", function()
  local GC, restore, saved, clock, bags, host
  local KEYS = { "C_Item", "C_Timer", "C_Container", "C_AuctionHouse", "GameTooltip", "ITEM_QUALITY_COLORS", "time", "date",
    "GetTime", "GetLocale", "GetBuildInfo" }
  local MODULES = { "Core/Game.lua", "Core/ImportString.lua", "Core/Data.lua", "Core/ForeverFold.lua", "Core/ForeverWeek.lua",
    "Core/ForeverScan.lua", "Core/ForeverValue.lua", "Core/ForeverItemMarket.lua", "Core/ForeverFlips.lua",
    "Core/ForeverNames.lua", "Core/Holdings.lua", "Core/AppRuns.lua", "Core/DealMath.lua", "Core/BagStock.lua",
    "Core/BuyRun.lua", "Core/NameMatch.lua", "Core/BuyView.lua", "Core/BuyDock.lua", "Core/BuyLots.lua",
    "Core/ListStrings.lua", "Core/BuyRecents.lua", "Core/Acquisitions.lua", "Core/GroupRules.lua",
    "Core/HoldingsRecord.lua", "Core/ForeverGear.lua", "Services/CraftClient.lua" }
  local AT = 1795371900
  local ELIXIR, WRAPS, HERB = 13493, 9433, 8846
  local STACK = { [ELIXIR] = 1, [WRAPS] = 1, [HERB] = 20 }
  local ME, ALT = "Me-6949", "Alt-6949"

  -- What the site made of both houses `at`, with `levels` on sale at Blackwater. Home takes three elixirs at
  -- once, a hundred herbs and one of the wraps.
  local function payload(at, levels)
    local text = table.concat({ "GCF1;s;90;Forever;Horde;" .. at, "I:13493=1500000=1500000===10=0=34,8846=1901=1901===900=0=12",
      "H:168", "S:13493=42=42=1300000=1300000,9433=14=14=100000=100000,8846=4200=60=2000=2000",
      "B:" .. at .. ",13493=500000=3=1300000=10,9433=25000=3=90000=0,8846=1000=500=1900=900",
      "L:" .. (levels or "13493=1x500000/2x900000,9433=3x25000,8846=500x1000") }, ";")
    assert.is_truthy(GC.Data.AdoptForeverPayload(text, { region = 90, realm = "Forever", faction = "Horde" }))
  end

  local function ui() return GC.Blackwater._ui end
  local function view(v)
    if v == "buy" then GC.Buy.Show() else GC.Buy.Hide() end
    GC.Blackwater.OnView(v)
  end

  -- The addon as `name` loads it: the save is the account's, everything else starts over.
  local function login(name, levels)
    local db = GC and GC.db or { runs = {}, settings = { sniper = {} } }
    GC = helper.loadModule("UI/Theme.lua", {})
    GC.db = db
    for _, module in ipairs(MODULES) do helper.loadModule(module, GC) end
    GC.Acquisitions.Init(db)
    GC.ForeverScan.Init(db, { now = function() return clock end, passport = function()
      return { interface = 16001, build = "1.60.1.71619", region = 90, realm = "Forever", server = "6949", faction = "Horde" }
    end })
    GC.Ledger = { Context = function() return { char = name, region = "eu" } end }
    host = CreateFrame("Frame")
    host:SetSize(720, 540)
    host.boardChips = {}
    for _, id in ipairs({ "commodities", "items" }) do host.boardChips[id] = GC.Theme.BoardTab(host, "icon", "bag") end
    host.scroll, host.headerRow = CreateFrame("ScrollFrame", nil, host), CreateFrame("Frame", nil, host)
    host.dealsChrome = {}
    local function nothing() end
    GC.Sniper = { ShowView = view, _SetBoard = nothing, _PaintBoardChips = nothing, _LayoutBoardRow = nothing }
    for _, module in ipairs({ "UI/SniperBlackwater_Camelot.lua", "UI/BuyFrame.lua", "UI/BuyFrame_Camelot.lua",
      "UI/BuyLists.lua", "UI/BuyAddBox.lua" }) do
      helper.loadModule(module, GC)
    end
    GC.Blackwater.Attach(host, { panelLeft = 20, panelRightInset = 20, top = -120, bottom = 12 })
    ui().container:SetSize(680, 400)
    ui().scroll:SetSize(680, 250)
    GC.Buy.Attach(host, { panelLeft = 88, panelRightInset = 32, top = -100, bottom = 34, rowWidth = 600, rowHeight = 28 })
    payload(AT, levels)
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    restore = W.install()
    W.CLIENT_METRICS = true
    clock, bags, GC = AT + 60, {}, nil
    _G.time, _G.GetTime, _G.date = function() return clock end, function() return clock end, os.date
    _G.GetLocale = function() return "enUS" end
    _G.GetBuildInfo = function() return "1.60.1", "71619", "Dec 2026", 16001 end
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.C_Item = {
      GetItemIconByID = function(id) return 100000 + id end,
      GetItemNameByID = function(id) return "Item " .. id end,
      GetItemQualityByID = function() return 2 end,
      GetItemInfo = function(id) return "Item " .. id, "link", 2, 1, 0, "", "", 1, "", 0, 100 end,
      GetItemInfoInstant = function(id) return id, "", "", "", 1, 0, 0 end,
      GetItemMaxStackSizeByID = function(id) return STACK[id] end,
      GetItemCount = function(id) return bags[id] or 0 end,
    }
    _G.C_Container = {
      GetContainerNumSlots = function(bag) return bag == 0 and 16 or 0 end,
      GetContainerItemInfo = function(bag, slot)
        local id = bag == 0 and ({ ELIXIR, WRAPS, HERB })[slot]
        return id and bags[id] and { itemID = id, stackCount = bags[id], hyperlink = "|Hitem:" .. id .. "|h" } or nil
      end,
      GetContainerItemLink = function() return nil end,
    }
    _G.C_AuctionHouse = {}
    _G.ITEM_QUALITY_COLORS = {}
    _G.GameTooltip = setmetatable({}, { __index = function() return function() end end })
    login(ME)
  end)

  after_each(function()
    W.CLIENT_METRICS = false
    restore()
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  -- The board on screen, and how many each of its rows says to buy.
  local function board()
    view("deals")
    if not GC.Blackwater.Active() then
      local chip = host.boardChips.blackwater
      W.state(chip).scripts.OnClick(chip, "LeftButton", false)
    end
    local says = {}
    for _, row in ipairs(ui().rows) do
      if W.state(row).shown then says[row.itemID] = row.flip.take end
    end
    return says
  end
  -- Every row ticked and written to BUY, which must ask for what the rows said. Answers that.
  local function add()
    local says = board()
    local head, button = ui().head.all, ui().dock.button
    if next(says) and W.state(button).enabled == false then W.state(head).scripts.OnClick(head, "LeftButton", false) end
    W.state(button).scripts.OnClick(button, "LeftButton", false)
    local asks = {}
    for _, line in ipairs(GC.Buy.CurrentRun():Lines()) do asks[line.itemID] = line.buy end
    assert.same(says, asks)
    return asks
  end
  local function asked(itemID)
    for _, line in ipairs(GC.Buy.CurrentRun():Lines()) do
      if line.itemID == itemID then return line.buy end
    end
  end
  -- What BUY writes of a purchase it made on the list: against the list, and with the account's purchases.
  -- It then asks for that many fewer.
  local function buy(itemID, n)
    local before = asked(itemID)
    clock = clock + 30
    GC.Buy.CurrentRun():RecordPurchase(itemID, n, n, clock)
    assert.is_truthy(GC.Acquisitions.Record({ source = "goldcap_buy", itemID = itemID, quantity = n, total = n,
      acquiredAt = clock, character = GC.Ledger.Context().char, region = "eu" }))
    GC.Buy.OnBagsChanged()
    assert.equal(before - n, asked(itemID))
  end
  local function read(place, items) assert.is_true(GC.HoldingsRecord.Record(ME, "eu", place, items, true, clock)) end

  it("asks in BUY for what the rows say, over what is in the bags", function()
    assert.same({ [ELIXIR] = 3, [WRAPS] = 1, [HERB] = 100 }, add())
    bags = { [ELIXIR] = 1, [HERB] = 40 }
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 60 }, add())
    -- BUY counts the bags while it is up: here it last saw them before they were posted.
    view("sell")
    bags = {}
    assert.same({ [ELIXIR] = 3, [WRAPS] = 1, [HERB] = 100 }, add())
  end)

  it("asks for it in a session in which BUY was never opened", function()
    bags = { [ELIXIR] = 1, [HERB] = 40 }
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 60 }, add())
  end)

  it("asks for the rest of what was begun, wherever the first part is by then", function()
    add()
    buy(ELIXIR, 1)
    buy(HERB, 60)
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 40 }, add())   -- in the mail
    bags = { [ELIXIR] = 1, [HERB] = 60 }
    clock = clock + 60
    read("mail", {})
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 40 }, add())   -- fetched
    bags = {}
    read("auctions", { [ELIXIR] = 1, [HERB] = 60 })
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 40 }, add())   -- up at home
    buy(ELIXIR, 2)
    buy(WRAPS, 1)
    buy(HERB, 40)
    assert.same({}, board())
  end)

  it("does not offer again what was there and is bought", function()
    login(ME, "13493=1x500000,8846=60x1000")
    assert.same({ [ELIXIR] = 1, [HERB] = 60 }, add())
    buy(ELIXIR, 1)
    buy(HERB, 60)
    assert.same({}, board())
  end)

  it("asks for all of it again the next day, with the last trip sold", function()
    add()
    buy(ELIXIR, 2)
    buy(HERB, 60)
    clock = AT + 20 * 3600
    read("mail", {})
    payload(clock - 60)
    assert.same({ [ELIXIR] = 3, [WRAPS] = 1, [HERB] = 100 }, add())
  end)

  it("starts a line anew that was skipped, and a list that was deleted", function()
    add()
    buy(ELIXIR, 1)
    local code = GC.Buy.CurrentRun():Code()
    GC.Buy._skipped[code] = { [ELIXIR] = true, [WRAPS] = true }
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 100 }, add())
    GC.AppRuns.Remove(code)
    GC.Buy.SelectRun(nil)
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 100 }, add())
  end)

  it("keeps each character's own count on the account's one list", function()
    add()
    buy(ELIXIR, 1)
    login(ALT)
    -- The alt holds nothing: the one at 50g is gone from Blackwater, two are left for whoever comes.
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 100 }, add())
    buy(HERB, 100)
    login(ME)
    assert.same({ [ELIXIR] = 2, [WRAPS] = 1, [HERB] = 100 }, add())
  end)
end)
