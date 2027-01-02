local function read(path)
  local f = assert(io.open(path, "r"))
  local lines = {}
  for line in f:lines() do lines[#lines + 1] = (line:gsub("\r$", "")) end
  f:close()
  return lines
end

-- The TOC as a release ships it: the packager removes a #@debug@ block whole, so the files in one
-- (a dev build's, GoldCap/Dev) are no file of the TOC here.
local function split(lines)
  local directives, files, debug = {}, {}, false
  for _, l in ipairs(lines) do
    local key, value = l:match("^##%s*([^:]+):%s*(.*)$")
    if l:match("^#@debug@") then debug = true
    elseif l:match("^#@end%-debug@") then debug = false
    elseif key then directives[key] = value
    elseif l:match("%S") and not l:match("^#") and not debug then files[#files + 1] = l end
  end
  return directives, files
end

-- A dev build's files (GoldCap/Dev: probes, the HERO profiler) load from a raw checkout alone: each
-- TOC line naming one sits in a #@debug@ block, which the packager removes from a release, and the
-- packager leaves the folder out of the zip.
describe("the dev build's files", function()
  for _, toc in ipairs({ "GoldCap/GoldCap.toc", "GoldCap/GoldCap_Camelot.toc" }) do
    it("sit only inside a #@debug@ block, in " .. toc, function()
      local debug, opened = false, 0
      for _, l in ipairs(read(toc)) do
        if l:match("^#@debug@") then
          assert.is_false(debug, "a block inside a block")
          debug, opened = true, opened + 1
        elseif l:match("^#@end%-debug@") then
          assert.is_true(debug, "an end without a start")
          debug = false
        elseif l:match("^Dev/") then
          assert.is_true(debug, l)
        end
      end
      assert.is_false(debug, "a block left open")
    end)
  end

  it("are left out of the package", function()
    local f = assert(io.open(".pkgmeta", "r"))
    local meta = f:read("*a")
    f:close()
    assert.is_truthy(meta:find("\n%s*%-%s*GoldCap/Dev\n"))
  end)
end)

describe("GoldCap_Camelot.toc (WoW: Forever)", function()
  it("loads the followed groups' rules, their unsold rounds, the returns log and the cancel run, but not the mail tools", function()
    local _, files = split(read("GoldCap/GoldCap_Camelot.toc"))
    local at = {}
    for i, f in ipairs(files) do at[f] = i end
    assert.is_not_nil(at["Core/GroupRules.lua"])
    assert.is_true(at["Core/Caps.lua"] < at["Core/GroupRules.lua"])
    assert.equal(at["Core/Ledger.lua"] + 1, at["Core/MailReturns.lua"])
    assert.equal(at["Core/GroupRules.lua"] + 1, at["Core/SellRounds.lua"])
    assert.equal(at["Core/CancelQueue.lua"] + 1, at["Core/CancelRun.lua"])
    for _, f in ipairs({ "Core/Hoard.lua",
      "Core/BankGroups.lua", "Core/MailGroups.lua", "Core/Alts.lua" }) do
      assert.is_nil(at[f], f)
    end
  end)

  local retailD, retailF = split(read("GoldCap/GoldCap.toc"))
  local foreverD, foreverF = split(read("GoldCap/GoldCap_Camelot.toc"))

  it("declares the Forever interface", function()
    assert.equal("16001", foreverD["Interface"])
  end)

  -- Forever Leveling BiS loads first when it is there, so HERO finds its API; retail has no such addon.
  it("loads after Forever Leveling BiS on Forever only", function()
    assert.equal("GoldCap_AppData, ForeverLevelingBiS", foreverD["OptionalDeps"])
    assert.equal("GoldCap_AppData", retailD["OptionalDeps"])
  end)

  -- The Companion reads the line to know which form of the site's Forever prices this build takes
  -- (Core/ImportString.lua ParseForever, its K section); retail's prices have one form.
  it("says which form of the Companion's prices it reads, on Forever only", function()
    assert.equal("2", foreverD["X-GoldCap-Data"])
    assert.is_nil(retailD["X-GoldCap-Data"])
    -- The Companion writes the prices of the player's other auction houses (foreverOthers) only for
    -- an addon that says it looks through them.
    assert.equal("1", foreverD["X-GoldCap-Markets"])
    assert.is_nil(retailD["X-GoldCap-Markets"])
  end)

  it("carries every other directive of the retail TOC unchanged", function()
    for key, value in pairs(retailD) do
      if key ~= "Interface" and key ~= "OptionalDeps" then assert.equal(value, foreverD[key], key) end
    end
    for key in pairs(foreverD) do
      if key ~= "X-GoldCap-Data" and key ~= "X-GoldCap-Markets" then assert.is_not_nil(retailD[key], "extra directive " .. key) end
    end
  end)

  -- Minus retail's price snapshot, and the carry list at the Warband Bank (UI/BankRoute.lua):
  -- goldcap.gg works out where flips sell for retail realms alone. The followed groups' selling
  -- rules (Core/GroupRules.lua), their unsold rounds (Core/SellRounds.lua) and the returns log
  -- (Core/MailReturns.lua) load in both games: both are pure, and every caller asks first. So does
  -- the reader of one inbox row (Core/MailClassify.lua), which the holdings record
  -- (Core/HoldingsRecord.lua, both games) reads the mailbox with, and the CANCEL button's run
  -- (Core/CancelRun.lua). The bank and Hoard files, the other mail files (Core/MailStock.lua, ...) and the vendor sell files stay
  -- retail only. Crafting in the profession window loads in both games, with Forever's
  -- differences in files of its own (FOREVER_ONLY below).
  local RETAIL_ONLY = { ["Data/MarketData.lua"] = true, ["UI/BankRoute.lua"] = true,
    ["Core/MailStock.lua"] = true,
    ["Core/VendorSelect.lua"] = true, ["Data/NoDisenchant.lua"] = true, ["Core/Disenchant.lua"] = true,
    ["Core/VendorPress.lua"] = true,
    ["Services/VendorBags.lua"] = true, ["UI/VendorSellCard.lua"] = true }
  -- The Hoard: the followed groups at a bank are retail only, and so is the bank route they move
  -- through.
  RETAIL_ONLY["Core/BankGroups.lua"] = true
  RETAIL_ONLY["Data/VendorGoods.lua"] = true
  RETAIL_ONLY["Core/Alts.lua"] = true
  RETAIL_ONLY["Core/MailGroups.lua"] = true
  RETAIL_ONLY["Core/MailPress.lua"] = true
  RETAIL_ONLY["Core/Hoard.lua"] = true
  RETAIL_ONLY["UI/HoardFrame.lua"] = true
  RETAIL_ONLY["UI/HoardRow.lua"] = true
  RETAIL_ONLY["UI/HoardList.lua"] = true
  RETAIL_ONLY["UI/HoardTiles.lua"] = true
  RETAIL_ONLY["UI/HoardCarry.lua"] = true
  RETAIL_ONLY["UI/HoardFooter.lua"] = true
  -- Send to alts beside the mailbox: retail only, as the Hoard it is built from.
  RETAIL_ONLY["UI/MailAltsFrame.lua"] = true
  -- The Disenchant window beside the bags: retail only, as the Hoard it is drawn with.
  RETAIL_ONLY["UI/DisenchantFrame.lua"] = true
  RETAIL_ONLY["UI/DisenchantMarks.lua"] = true
  -- Worth crafting for items sold per piece, priced by version: retail only, as the region payload
  -- whose X it reads. Forever's panel has its own groups (UI/CraftPanel_Camelot.lua).
  RETAIL_ONLY["UI/CraftPanel_Retail.lua"] = true

  -- WoW: Forever's own files, each loaded right after the file whose functions it replaces where
  -- Forever differs (or, for a pure module, beside the files that use it). Retail never loads them.
  local FOREVER_ONLY = {
    -- The items no merchant buys though the client gives them a sell price: beside the vendor
    -- price that reads it.
    ["Data/ForeverNoVendor.lua"] = "Core/ForeverValue.lua",
    -- Whether a merchant buys an item, as the client's own tooltip says: beside that list.
    ["Core/ForeverNoVendorClient.lua"] = "Data/ForeverNoVendor.lua",
    -- What everyday vendor goods cost, beside the merchant prices that read it: each game has its own.
    ["Data/ForeverVendorGoods.lua"] = "Core/VendorPrices.lua",
    ["Services/CraftClient_Camelot.lua"] = "Services/CraftClient.lua",
    ["UI/CraftPanel_Camelot.lua"] = "UI/CraftQueueView.lua",
    ["UI/BuyFrame_Camelot.lua"] = "UI/BuyFrame.lua",
    ["UI/SniperFrame_Camelot.lua"] = "UI/SniperFrame.lua",
    -- The names of the scan's items, for the BUY box with the auction house closed: beside the scan.
    ["Core/ForeverNames.lua"] = "Core/ForeverScan.lua",
    -- Sales to a merchant, read off the buyback list: beside the merchant purchases it mirrors.
    ["Core/VendorSales.lua"] = "Core/VendorBuys.lua",
    -- The sale pace SELL posts by, beside the unsold rounds it is read with.
    ["Core/ForeverPace.lua"] = "Core/SellRounds.lua",
    ["Core/ForeverListings.lua"] = "Core/ForeverPace.lua",
    -- The price of gear that keeps coming back, beside the count of its returns.
    ["Core/ForeverLowered.lua"] = "Core/ForeverListings.lua",
    -- The deposits lost to expired and cancelled lots, beside the returns log that feeds it.
    ["Core/ForeverDeposits.lua"] = "Core/MailReturns.lua",
    -- The lots the auction house answered "The item was not found." to: beside the capture whose
    -- bid hook tells it each bid.
    ["Core/DeadLots.lua"] = "Core/PurchaseCapture.lua",
    -- What SELL shows of the pace: the duration buttons, the lines, the 24 h mark.
    ["UI/SellPace_Camelot.lua"] = "UI/SoldFrame.lua",
    -- The HERO tab, with its rail entry: after BUY, the tab whose lists it writes.
    ["UI/HeroFrame.lua"] = "UI/BuyFrame_Camelot.lua",
    -- What trainers teach and merchants sell: the store beside the merchant prices, and the file
    -- that reads both windows beside the other one that reads every merchant.
    ["Core/ForeverSources.lua"] = "Core/CraftQueue.lua",
    ["Services/SourcesClient_Camelot.lua"] = "Services/CraftClient_Camelot.lua",
    -- The browse of all gear between scans: its rules beside the board it feeds, and the file that
    -- asks the auction house after the Deals Check it hands its finds to.
    ["Core/ForeverGearLoop.lua"] = "Core/ForeverDeals.lua",
    ["UI/SniperGearLoop_Camelot.lua"] = "UI/SniperFrame_Camelot.lua",
    -- DEALS' BLACKWATER board: after the other Forever DEALS file it sits beside.
    ["UI/SniperBlackwater_Camelot.lua"] = "UI/SniperGearLoop_Camelot.lua",
    -- The last 7 days' sale prices as columns: their sums beside what DEALS says about how an item
    -- sells, and what the buy window and SELL draw them with after the Sell tab's own block.
    ["Core/ForeverWeek.lua"] = "Core/DealWeek.lua",
    ["UI/ForeverWeek_Camelot.lua"] = "UI/SoldFarm_Camelot.lua",
    -- The kinds DEALS' ITEMS board is narrowed to: beside the gear loop whose parts they are.
    ["Core/ForeverKinds.lua"] = "Core/ForeverGearLoop.lua",
    -- What gear disenchants into, for the tooltip: with the other Forever value rules.
    ["Core/ForeverDisenchant.lua"] = "Core/ForeverKinds.lua",
    -- Flips through the neutral Blackwater house: with the other Forever value rules.
    ["Core/ForeverFlips.lua"] = "Core/ForeverDisenchant.lua",
    -- goldcap.gg's gear flips (GCF1's G): its rule, the record of the piece held and SELL's price
    -- for it, after the Blackwater flips.
    ["Core/ForeverGearFlips.lua"] = "Core/ForeverFlips.lua",
    -- The farm session: its rules beside the loot recorder whose window reader it shares, the file
    -- that reads the loot window beside the other Forever reader, the loot card after the deal
    -- sound it plays, and the Sold tab's farm card after the other Forever addition to that tab.
    -- What the recorder's sources are called, right after it, before the farm session that asks it
    -- for the instance.
    ["Core/ForeverLootNames.lua"] = "Core/ForeverLoot.lua",
    ["Core/ForeverFarm.lua"] = "Core/ForeverLootNames.lua",
    ["Services/FarmClient_Camelot.lua"] = "Services/SourcesClient_Camelot.lua",
    ["UI/LootCard_Camelot.lua"] = "UI/DealSound.lua",
    ["UI/SoldFarm_Camelot.lua"] = "UI/SellPace_Camelot.lua",
    -- The FARM tab: what it shows beside the farm session's rules, and the tab with its rail entry
    -- after HERO's, so the rail reads HERO then FARM.
    ["Core/FarmView.lua"] = "Core/ForeverFarm.lua",
    ["UI/FarmFrame.lua"] = "UI/HeroFrame.lua",
    -- The farm window over the game: after the FARM tab it opens, its Open FARM button.
    ["UI/FarmMini_Camelot.lua"] = "UI/FarmFrame.lua",
    -- HERO's engine: the scan's index of gear, then the engine that weighs it, after the rules.
    ["Core/HeroIndex.lua"] = "Core/ForeverUpgrades.lua",
    ["Core/HeroEngine.lua"] = "Core/HeroIndex.lua",
    -- When the engine works and how much of a frame it takes: after the engine.
    ["Core/HeroSchedule.lua"] = "Core/HeroEngine.lua",
    -- The spec and role HERO weighs for, from the talent trees: after the engine's files.
    ["Core/HeroSpec.lua"] = "Core/HeroSchedule.lua",
    -- GoldCap's own weights for a caster, a healer, a tank and a cat: after the spec they weigh for.
    ["Core/HeroModels.lua"] = "Core/HeroSpec.lua",
    -- What HERO's window shows, from the engine's overview and the Upgrades list: after the models.
    ["Core/HeroView.lua"] = "Core/HeroModels.lua",
    -- HERO's side of the client (its reads, the session's engine, the tab's live rebuilds): with the
    -- other Forever client services, before Core/Init.lua, whose event frame stays the last made.
    ["Services/HeroClient_Camelot.lua"] = "Services/FarmClient_Camelot.lua",
  }

  it("loads the same files in the same order, minus the retail-only files, plus its own", function()
    local expected, shared = {}, {}
    for _, f in ipairs(retailF) do
      if not RETAIL_ONLY[f] then expected[#expected + 1] = f end
    end
    for _, f in ipairs(foreverF) do
      if not FOREVER_ONLY[f] then shared[#shared + 1] = f end
    end
    assert.same(expected, shared)
  end)

  it("loads each of its own files right after the file it belongs with, and retail none of them", function()
    local at = {}
    for i, f in ipairs(foreverF) do at[f] = i end
    for file, after in pairs(FOREVER_ONLY) do
      assert.is_not_nil(at[file], file)
      assert.equal(at[after] + 1, at[file], file)
    end
    for _, f in ipairs(retailF) do assert.is_nil(FOREVER_ONLY[f], f) end
  end)

  -- 2026-12-08: a buy waits for the vendor price the client gives this session
  -- (GC.ForeverValue.ConfirmedVendorUnit). Of the files retail loads, only the one that defines it
  -- and the Deals board read it, and retail never builds that board (GC.ForeverScan.Enabled).
  it("reads the vendor price the client gives this session on retail nowhere but the board it never builds", function()
    local readers = {}
    for _, f in ipairs(retailF) do
      local h = assert(io.open("GoldCap/" .. f, "r"))
      local text = h:read("*a")
      h:close()
      if text:find("ConfirmedVendorUnit", 1, true) then readers[#readers + 1] = f end
    end
    table.sort(readers)
    assert.same({ "Core/ForeverDeals.lua", "Core/ForeverValue.lua" }, readers)
  end)

  -- The farm session counts what was looted and where (Services/FarmClient_Camelot.lua) through
  -- Core/ForeverLoot.lua, a file retail loads too: there nothing asks for it.
  it("asks on retail neither for the player's place on the map nor for a window's sources", function()
    for _, f in ipairs(retailF) do
      local h = assert(io.open("GoldCap/" .. f, "r"))
      local text = h:read("*a")
      h:close()
      assert.is_nil(text:find("GetPlayerMapPosition", 1, true), f)
      if f ~= "Core/ForeverLoot.lua" then
        assert.is_nil(text:find("ForeverLoot.Fresh", 1, true), f)
        assert.is_nil(text:find("ForeverLoot.WindowSpell", 1, true), f)
      end
    end
  end)
end)

-- The AddOns list groups by category: GoldCap sits under "Auctions" beside Auctionator, with
-- Auctionator's own word for it in each client language.
describe("the AddOns list category", function()
  local CATEGORY = {
    enUS = "Auctions", deDE = "Auktionen", esES = "Subastas", esMX = "Subastas", frFR = "Ventes",
    itIT = "Aste", koKR = "경매", ptBR = "Leilões", ruRU = "Лоты", zhCN = "拍卖", zhTW = "拍賣",
  }

  for _, toc in ipairs({ "GoldCap/GoldCap.toc", "GoldCap/GoldCap_Camelot.toc" }) do
    it("is Auctions in every language, in " .. toc, function()
      local directives = split(read(toc))
      for code, word in pairs(CATEGORY) do
        assert.equal(word, directives["Category-" .. code], code)
      end
    end)
  end
end)

-- The rail's tabs (UI/Theme.lua's RAIL_ORDER): the four both games have. A Forever-only tab adds
-- its own entry from its own file, which only GoldCap_Camelot.toc loads, so retail keeps these.
describe("the rail's tabs", function()
  local helper = require("spec.spec_helper")

  it("are DEALS, SELL, SOLD and BUY on retail", function()
    local GC = helper.loadModule("UI/Theme.lua", {})
    local keys = {}
    for i, item in ipairs(GC.Theme.RAIL_ORDER) do keys[i] = item.key end
    assert.same({ "deals", "sell", "sold", "buy" }, keys)
  end)

  it("gain HERO at the foot on WoW: Forever, from the tab's own file", function()
    local GC = helper.loadModule("UI/Theme.lua", {})
    helper.loadModule("UI/HeroFrame.lua", GC)
    local keys = {}
    for i, item in ipairs(GC.Theme.RAIL_ORDER) do keys[i] = item.key end
    assert.same({ "deals", "sell", "sold", "buy", "hero" }, keys)
    assert.same({ key = "hero", icon = "hero", label = "HERO" }, GC.Theme.RAIL_ORDER[5])
    assert.is_not_nil(GC.Kit.Icons.index.hero)
    assert.equal("Interface\\Icons\\INV_Sword_04", GC.Theme.CLASSIC.icons.hero)
  end)

  it("gain FARM after HERO on WoW: Forever, drawn with the kit's bag, a bag icon in the Classic skin", function()
    local GC = helper.loadModule("UI/Theme.lua", {})
    helper.loadModule("UI/HeroFrame.lua", GC)
    helper.loadModule("UI/FarmFrame.lua", GC)
    local keys = {}
    for i, item in ipairs(GC.Theme.RAIL_ORDER) do keys[i] = item.key end
    assert.same({ "deals", "sell", "sold", "buy", "hero", "farm" }, keys)
    assert.same({ key = "farm", icon = "bag", label = "FARM" }, GC.Theme.RAIL_ORDER[6])
    assert.is_not_nil(GC.Kit.Icons.index.bag)
    assert.equal("Interface\\Icons\\INV_Misc_Bag_08", GC.Theme.CLASSIC.icons.bag)
  end)

  -- The rail's buttons stack under the logo and SETTINGS sits at its foot: six of them clear it in the
  -- least window (UI/SniperFrame.lua's 470), and docked, under the host's portrait, in an Auction House
  -- shorter still. Docked in WoW: Forever's, SETTINGS sat over FARM (owner, 2026-12-28).
  it("leave SETTINGS clear with six tabs, in the least window and docked in a short Auction House", function()
    local W = require("spec.support.wow_frames")
    local restore = W.install()
    local GC = helper.loadModule("UI/Theme.lua", {})
    helper.loadModule("UI/HeroFrame.lua", GC)
    helper.loadModule("UI/FarmFrame.lua", GC)
    local rail = GC.Theme.Rail(CreateFrame("Frame"))
    -- A point's y: SetPoint(point, x, y) or SetPoint(point, relativeTo, relativePoint, x, y).
    local function y(widget)
      local p = W.state(widget).points[1]
      return p[5] or p[3]
    end
    -- Where the last tab ends, from the rail's top: the logo, while it shows, then the tabs.
    local function bottom()
      local at = W.state(rail.logo).shown and (-y(rail.logo) + W.state(rail.logo).height) or 0
      for _, item in ipairs(GC.Theme.RAIL_ORDER) do
        at = at - y(rail.buttons[item.key]) + W.state(rail.buttons[item.key]).height
      end
      return at
    end
    local gearTop = y(rail.gear) + W.state(rail.gear).height
    local function fits(height, inset)
      rail.frame:SetHeight(height)
      rail.SetTopInset(inset)
      local at = bottom()
      assert.is_true(at + 4 <= height - gearTop, ("%d tall, inset %d: tabs end at %d, SETTINGS starts at %d")
        :format(height, inset, at, height - gearTop))
    end
    fits(470, 0)
    assert.equal(44, W.state(rail.logo).height) -- the least window keeps the logo whole
    fits(600, 28)
    fits(470, 28)
    assert.is_true(W.state(rail.logo).shown) -- a smaller logo, still there
    fits(430, 28)
    assert.is_false(W.state(rail.logo).shown) -- shorter still, the logo goes
    -- Retail's four keep their 8px apart.
    local retail = helper.loadModule("UI/Theme.lua", {})
    local four = retail.Theme.Rail(CreateFrame("Frame"))
    four.frame:SetHeight(470)
    four.Fit()
    assert.equal(-8, y(four.buttons.sell))
    assert.equal(-8, y(four.buttons.buy))
    restore()
  end)
end)
