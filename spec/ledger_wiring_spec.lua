require("spec.spec_helper") -- side effect: seeds _G.time for load-time use

-- Loads the whole TOC the way loadorder_spec does, but keeps hold of the event
-- handler Init.lua installs so the ledger's four events can actually be fired.
-- Without this, a typo in a global name (GetInboxNumItems, GetMoney) would sit
-- undetected until someone opened a mailbox in the live game.
describe("Ledger event wiring", function()
  local GC, onEvent, registered

  local function stubFrame()
    local f
    f = {
      RegisterEvent = function(_, event) registered[event] = true end,
      UnregisterEvent = function() end,
      SetScript = function(_, which, fn) if which == "OnEvent" then onEvent = fn end end,
      SetSize = function() end, SetPoint = function() end, SetMovable = function() end,
      EnableMouse = function() end, RegisterForDrag = function() end,
      Show = function() end, Hide = function() end, IsShown = function() return false end,
      SetText = function() end, SetTexture = function() end, SetTextColor = function() end,
      SetJustifyH = function() end, SetWidth = function() end, SetScrollChild = function() end,
      StartMoving = function() end, StopMovingOrSizing = function() end,
      CreateFontString = function() return stubFrame() end,
      CreateTexture = function() return stubFrame() end,
      TitleText = { SetText = function() end },
      EnableMouseWheel = function() end, SetVerticalScroll = function() end,
      GetVerticalScroll = function() return 0 end, GetVerticalScrollRange = function() return 0 end,
      SetWordWrap = function() end, SetMaxLines = function() end,
      Enable = function() end, Disable = function() end,
      GetFontString = function() return nil end,
      SetResizable = function() end, SetResizeBounds = function() end,
      StartSizing = function() end, ClearAllPoints = function() end,
      GetPoint = function() return nil end, GetHeight = function() return 0 end,
      GetFrameLevel = function() return 1 end, SetFrameLevel = function() end,
      SetColorTexture = function() end, SetAllPoints = function() end,
      SetFont = function() return true end,
      SetHeight = function() end,
    }
    return f
  end

  before_each(function()
    onEvent, registered = nil, {}
    _G.CreateFrame = function() return stubFrame() end
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.GoldCapDB = nil
    -- Sniper v3 §3: MAIL_SHOW/MAIL_CLOSED now also forward into GC.Sniper.OnMailShow/
    -- OnMailClosed (Auto's mail pause reason), which calls GetTime() via feedAuto -- this
    -- spec fires onEvent(nil, "MAIL_SHOW"/"MAIL_CLOSED") directly (a real dispatch, not an
    -- inert closure), so unlike loadorder_spec's stub the call genuinely happens.
    _G.GetTime = function() return 0 end

    GC = {}
    local toc = assert(io.open("GoldCap/GoldCap.toc", "r"))
    local files = {}
    for rawLine in toc:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then files[#files + 1] = line end
    end
    toc:close()
    for _, rel in ipairs(files) do
      local chunk = assert(loadfile("GoldCap/" .. rel:gsub("\\", "/")))
      chunk("GoldCap", GC)
    end
    -- ADDON_LOADED is what creates GoldCapDB and calls every module's Init.
    onEvent(nil, "ADDON_LOADED", "GoldCap")
  end)

  after_each(function()
    _G.CreateFrame, _G.UISpecialFrames, _G.SlashCmdList = nil, nil, nil
    _G.C_AddOns, _G.GoldCapDB, _G.GoldCap_MarketData = nil, nil, nil
    _G.SLASH_GOLDCAP1 = nil
    _G.GetInboxNumItems, _G.GetInboxHeaderInfo = nil, nil
    _G.GetInboxInvoiceInfo, _G.GetInboxItem = nil, nil
    _G.GetMoney, _G.GetCoinTextureString, _G.UnitName, _G.GetRealmName = nil, nil, nil, nil
    _G.GetTime = nil
  end)

  it("registers every event the ledger depends on", function()
    assert.is_true(registered.MAIL_SHOW)
    assert.is_true(registered.MAIL_INBOX_UPDATE)
    assert.is_true(registered.PLAYER_MONEY)
    assert.is_true(registered.PLAYER_LOGOUT)
  end)

  -- Every consumer of this event reads a field off the payload, and this one handler is shared
  -- by the ledger, the mail scan, the Sniper and the auction house tab -- so a client firing it
  -- with nothing attached would take all of them down together with an index-a-nil error.
  it("survives a search-results event with no item key attached", function()
    assert.is_true(pcall(onEvent, nil, "ITEM_SEARCH_RESULTS_UPDATED", nil))
    assert.is_true(pcall(onEvent, nil, "ITEM_SEARCH_RESULTS_UPDATED", {}))
  end)

  -- Caps fixes 5b: a drill of one item-level variant is answered for that variant's key alone,
  -- and routed by itemID the Sniper took an answer to another key of the same item as its own.
  it("hands the Sniper's waiters the key a search result answers, not only its item", function()
    local calls = {}
    GC.Sniper.scanner = { OnItemResults = function(_, itemID, key) calls[#calls + 1] = { "scan", itemID, key } end }
    GC.Sniper.OnItemSearchResults = function(itemID, key) calls[#calls + 1] = { "sniper", itemID, key } end
    GC.Sell.OnItemSearchResults = function() end
    GC.PurchaseCapture.OnItemSearchResults = function() end
    local key = { itemID = 159840, itemLevel = 66, itemSuffix = 0, battlePetSpeciesID = 0 }

    onEvent(nil, "ITEM_SEARCH_RESULTS_UPDATED", key)

    assert.same({ { "scan", 159840, key }, { "sniper", 159840, key } }, calls)
  end)

  it("initialises the ledger tables on ADDON_LOADED", function()
    assert.is_table(_G.GoldCapDB.ledger)
    assert.is_table(_G.GoldCapDB.gold)
  end)

  -- Client passport (spec 2026-09-24-wow-forever-design.md §0): nothing else checks that
  -- ADDON_LOADED actually calls GC.Game.Passport() and writes the result into GoldCapDB.client
  -- -- a typo in either global name would sit undetected until the companion silently stopped
  -- sending the header.
  it("stamps the client passport on ADDON_LOADED", function()
    local realGetBuildInfo, realGetCurrentRegion = _G.GetBuildInfo, _G.GetCurrentRegion
    _G.GetBuildInfo = function() return "1.60.1", "69977", "Sep 23 2026", 16001 end
    _G.GetCurrentRegion = function() return 90 end

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.same({ interface = 16001, build = "1.60.1.69977", regionId = 90 }, _G.GoldCapDB.client)

    _G.GetBuildInfo, _G.GetCurrentRegion = realGetBuildInfo, realGetCurrentRegion
  end)

  it("migrates the old implicit 100g sniper floor to the new 5g default once", function()
    _G.GoldCapDB = { settings = { sniper = { minimumProfitCopper = 1000000 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(50000, _G.GoldCapDB.settings.sniper.minimumProfitCopper)
    assert.equal(1, _G.GoldCapDB.settings.sniper.profitFloorVersion)
  end)

  it("moves the shipped 10% dump-trend cap to 30% once, and keeps a typed one", function()
    _G.GoldCapDB = { settings = { sniper = { dumpTrendPct = 10 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(30, _G.GoldCapDB.settings.sniper.dumpTrendPct)
    assert.equal(1, _G.GoldCapDB.settings.sniper.dumpTrendVersion)

    _G.GoldCapDB = { settings = { sniper = { dumpTrendPct = 15 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(15, _G.GoldCapDB.settings.sniper.dumpTrendPct)

    -- Typed back to 10 after the move: the stamp keeps it.
    _G.GoldCapDB = { settings = { sniper = { dumpTrendPct = 10, dumpTrendVersion = 1 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(10, _G.GoldCapDB.settings.sniper.dumpTrendPct)
  end)

  it("moves the shipped 2% daily-demand share to 5% once, and keeps a hand-set one", function()
    _G.GoldCapDB = { settings = { sniper = { maxDailyDemandShare = 0.02 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.05, _G.GoldCapDB.settings.sniper.maxDailyDemandShare)
    assert.equal(1, _G.GoldCapDB.settings.sniper.demandShareVersion)

    _G.GoldCapDB = { settings = { sniper = { maxDailyDemandShare = 0.01 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.01, _G.GoldCapDB.settings.sniper.maxDailyDemandShare)

    _G.GoldCapDB = { settings = { sniper = { maxDailyDemandShare = 0.02, demandShareVersion = 1 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.02, _G.GoldCapDB.settings.sniper.maxDailyDemandShare)
  end)

  it("moves the shipped 5% wallet share to 15% once, and keeps a hand-set one", function()
    _G.GoldCapDB = { settings = { sniper = { maxCapitalShare = 0.05 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.15, _G.GoldCapDB.settings.sniper.maxCapitalShare)
    assert.equal(1, _G.GoldCapDB.settings.sniper.walletShareVersion)

    _G.GoldCapDB = { settings = { sniper = { maxCapitalShare = 0.4 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.4, _G.GoldCapDB.settings.sniper.maxCapitalShare)

    -- Typed back to 5 after the move: the stamp keeps it.
    _G.GoldCapDB = { settings = { sniper = { maxCapitalShare = 0.05, walletShareVersion = 1 } } }
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.05, _G.GoldCapDB.settings.sniper.maxCapitalShare)

    -- A new player starts there.
    _G.GoldCapDB = nil
    onEvent(nil, "ADDON_LOADED", "GoldCap")
    assert.equal(0.15, _G.GoldCapDB.settings.sniper.maxCapitalShare)
  end)

  it("preserves a custom sniper profit floor while versioning the setting", function()
    _G.GoldCapDB = { settings = { sniper = { minimumProfitCopper = 2500000 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(2500000, _G.GoldCapDB.settings.sniper.minimumProfitCopper)
    assert.equal(1, _G.GoldCapDB.settings.sniper.profitFloorVersion)
  end)

  -- WoW: Forever, 0.43.0: the one minimum profit became one a board. The old key stays ITEMS', and
  -- COMMODITIES takes it up to the built-in 20c, once (Core/Init.lua's migrateForeverMinimumSplit).
  describe("splitting Forever's minimum profit", function()
    local function load(sniper)
      _G.GoldCapDB = { settings = { sniper = sniper } }
      onEvent(nil, "ADDON_LOADED", "GoldCap")
      return _G.GoldCapDB.settings.sniper
    end

    it("keeps 40s for ITEMS and gives COMMODITIES the built-in 20c", function()
      local s = load({ foreverMinimumProfitCopper = 4000 })
      assert.equal(4000, s.foreverMinimumProfitCopper)
      assert.equal(20, s.foreverCommodityMinimumProfitCopper)
      assert.equal(GC.ForeverDeals.C.MIN_PROFIT_COPPER, s.foreverCommodityMinimumProfitCopper)
      assert.equal(1, s.foreverMinimumSplitVersion)
    end)

    it("keeps a minimum lowered under 20c for both", function()
      local s = load({ foreverMinimumProfitCopper = 10 })
      assert.equal(10, s.foreverMinimumProfitCopper)
      assert.equal(10, s.foreverCommodityMinimumProfitCopper)
      s = load({ foreverMinimumProfitCopper = 0 })
      assert.equal(0, s.foreverCommodityMinimumProfitCopper)
    end)

    it("leaves both unset where none was set: the built-in 20c each", function()
      local s = load({ minimumProfitCopper = 30000 })
      assert.is_nil(s.foreverMinimumProfitCopper)
      assert.is_nil(s.foreverCommodityMinimumProfitCopper)
      assert.equal(1, s.foreverMinimumSplitVersion)
      assert.equal(30000, s.minimumProfitCopper)        -- retail's own, untouched
    end)

    it("runs once: a second load, or a COMMODITIES minimum already there, changes nothing", function()
      local s = load({ foreverMinimumProfitCopper = 4000 })
      s.foreverCommodityMinimumProfitCopper = 300       -- the player's own, typed since
      s.foreverMinimumProfitCopper = 5               -- lowered since
      onEvent(nil, "ADDON_LOADED", "GoldCap")
      assert.equal(300, _G.GoldCapDB.settings.sniper.foreverCommodityMinimumProfitCopper)
      s = load({ foreverMinimumProfitCopper = 4000, foreverCommodityMinimumProfitCopper = 900 })
      assert.equal(900, s.foreverCommodityMinimumProfitCopper)
    end)

    it("never migrates a new save, which is stamped at once, and never puts either minimum in DEFAULTS", function()
      _G.GoldCapDB = {}
      onEvent(nil, "ADDON_LOADED", "GoldCap")
      local s = _G.GoldCapDB.settings.sniper
      assert.equal(1, s.foreverMinimumSplitVersion)
      s.foreverMinimumProfitCopper = 4000
      onEvent(nil, "ADDON_LOADED", "GoldCap")
      assert.is_nil(_G.GoldCapDB.settings.sniper.foreverCommodityMinimumProfitCopper)
      assert.is_nil(GC.DEFAULTS.settings.sniper.foreverMinimumProfitCopper)
      assert.is_nil(GC.DEFAULTS.settings.sniper.foreverCommodityMinimumProfitCopper)
    end)
  end)

  -- The tier floors were sized for a lot of up to 200 units. Discovery now proposes what
  -- SniperDecision.DemandCap would approve, usually single digits, so 500g per lot became
  -- unreachable and the board would have gone uniformly WATCH -- see migrateSniperTierProfit.
  it("cuts the legacy tier profit floors tenfold once", function()
    _G.GoldCapDB = { settings = { sniper = { hotProfit = 5000000, goodProfit = 1000000 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(500000, _G.GoldCapDB.settings.sniper.hotProfit)
    assert.equal(100000, _G.GoldCapDB.settings.sniper.goodProfit)
    assert.equal(1, _G.GoldCapDB.settings.sniper.tierProfitVersion)
  end)

  -- Neither field has ever had a settings control, so a value that is not the legacy default
  -- was typed into SavedVariables on purpose and must survive the migration untouched.
  it("preserves hand-edited tier profit floors while versioning them", function()
    _G.GoldCapDB = { settings = { sniper = { hotProfit = 3000000, goodProfit = 100 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(3000000, _G.GoldCapDB.settings.sniper.hotProfit)
    assert.equal(100, _G.GoldCapDB.settings.sniper.goodProfit)
    assert.equal(1, _G.GoldCapDB.settings.sniper.tierProfitVersion)
  end)

  -- Already-stamped saves must not be cut a second time down to 50g/10g.
  it("never runs the tier migration twice", function()
    _G.GoldCapDB = { settings = { sniper = {
      hotProfit = 500000, goodProfit = 100000, tierProfitVersion = 1 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(500000, _G.GoldCapDB.settings.sniper.hotProfit)
    assert.equal(100000, _G.GoldCapDB.settings.sniper.goodProfit)
  end)

  it("stamps a fresh database with the new tier floors and their version", function()
    _G.GoldCapDB = {}

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(500000, _G.GoldCapDB.settings.sniper.hotProfit)
    assert.equal(100000, _G.GoldCapDB.settings.sniper.goodProfit)
    assert.equal(1, _G.GoldCapDB.settings.sniper.tierProfitVersion)
  end)

  it("widens a saved window width by the rail width once", function()
    -- The rail (76px) consumes part of every pre-rail saved width; hand it back one time.
    _G.GoldCapDB = { settings = { sniper = { window = { point = "CENTER", x = 0, y = 0, width = 800, height = 520 } } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(876, _G.GoldCapDB.settings.sniper.window.width)
    assert.equal(1, _G.GoldCapDB.settings.sniper.windowWidthVersion)

    onEvent(nil, "ADDON_LOADED", "GoldCap") -- a second load must not widen again

    assert.equal(876, _G.GoldCapDB.settings.sniper.window.width)
  end)

  it("clamps the migrated width to the resize maximum", function()
    _G.GoldCapDB = { settings = { sniper = { window = { point = "CENTER", x = 0, y = 0, width = 1090, height = 520 } } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(1100, _G.GoldCapDB.settings.sniper.window.width)
  end)

  it("stamps the width version even with no saved window", function()
    _G.GoldCapDB = { settings = { sniper = {} } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(1, _G.GoldCapDB.settings.sniper.windowWidthVersion)
  end)

  -- C1: a brand-new install has no `sniper` table at all, so migrateSniperWindowWidth never
  -- even runs -- ApplyDefaults must be the one to stamp windowWidthVersion, straight from
  -- GC.DEFAULTS, or a player's very first post-rail resize looks identical to an untouched
  -- pre-rail save and gets silently widened by 76px on their next login.
  it("stamps windowWidthVersion from defaults on a fresh install, so a later resize is never re-migrated", function()
    _G.GoldCapDB = {}

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(1, _G.GoldCapDB.settings.sniper.windowWidthVersion)

    _G.GoldCapDB.settings.sniper.window = { point = "CENTER", x = 0, y = 0, width = 900, height = 520 }
    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.equal(900, _G.GoldCapDB.settings.sniper.window.width)
  end)

  -- Check-panel-v2 fix wave: earlier builds seeded dialogDetailsOpen = false from the dialog's
  -- own construction (a boot value, not a player choice), so every save written before the
  -- open-by-default landed with a plain, unversioned false -- ApplyDefaults never touches it
  -- (dst[k] == nil is false), so those saves would stay closed forever without this one-time
  -- reset. Same shape as migrateSniperWindowWidth above.
  it("opens dialogDetailsOpen once for a save that predates the open-by-default", function()
    _G.GoldCapDB = { settings = { sniper = { dialogDetailsOpen = false } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.is_true(_G.GoldCapDB.settings.sniper.dialogDetailsOpen)
    assert.equal(1, _G.GoldCapDB.settings.sniper.dialogDetailsOpenVersion)
  end)

  -- Item 10 (addon polish batch): explicit two-login proof, same shape as "a second load must
  -- not widen again" above -- a player who turns the grid back off after the one-time migration
  -- opened it must not be silently re-opened on their very next login.
  it("does not flip a pre-rail save back open on a second login after the player closes it again", function()
    _G.GoldCapDB = { settings = { sniper = { dialogDetailsOpen = false } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap") -- migrates: false -> true, versioned
    assert.is_true(_G.GoldCapDB.settings.sniper.dialogDetailsOpen)

    _G.GoldCapDB.settings.sniper.dialogDetailsOpen = false -- the player's own real toggle-off
    onEvent(nil, "ADDON_LOADED", "GoldCap") -- a second login must not re-open it

    assert.is_false(_G.GoldCapDB.settings.sniper.dialogDetailsOpen)
    assert.equal(1, _G.GoldCapDB.settings.sniper.dialogDetailsOpenVersion)
  end)

  -- Once versioned, a player's own "off" choice (the toggle's real write) must survive --
  -- exactly the "never runs the tier migration twice" contract above, applied here.
  it("never re-opens a versioned dialogDetailsOpen, even if it is false", function()
    _G.GoldCapDB = { settings = { sniper = { dialogDetailsOpen = false, dialogDetailsOpenVersion = 1 } } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.is_false(_G.GoldCapDB.settings.sniper.dialogDetailsOpen)
    assert.equal(1, _G.GoldCapDB.settings.sniper.dialogDetailsOpenVersion)
  end)

  -- Same C1 shape as windowWidthVersion: a fresh install must carry the version from
  -- GC.DEFAULTS immediately, or its first real toggle-off would look like a pre-migration save.
  it("stamps dialogDetailsOpenVersion from defaults on a fresh install", function()
    _G.GoldCapDB = {}

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.is_true(_G.GoldCapDB.settings.sniper.dialogDetailsOpen)
    assert.equal(1, _G.GoldCapDB.settings.sniper.dialogDetailsOpenVersion)
  end)

  it("migrates raw persisted flips and stored buyer mail during ADDON_LOADED", function()
    local flip = { itemID = 42, qty = 2, paidUnit = 100, paidTotal = 201,
      boughtAt = 500, targetUnit = 180 }
    local mail = { key = "mail:42", kind = "buy", source = "mail", itemID = 42,
      qty = 2, total = 201, at = 600, char = "Belarsa-Dentarg", region = "eu" }
    _G.GoldCapDB = { flips = { flip }, ledger = { mail } }

    onEvent(nil, "ADDON_LOADED", "GoldCap")

    assert.same(flip, _G.GoldCapDB.flips[1])
    assert.same(mail, _G.GoldCapDB.ledger[1])
    assert.equal(1, _G.GoldCapDB.acquisitionVersion)
    assert.equal(1, #GC.Acquisitions.GetAll())
    assert.is_true(GC.Acquisitions.GetAll()[1].evidenceKeys["mail:42"])
  end)

  it("records a sale when the mailbox opens", function()
    _G.UnitName = function() return "Belarsa" end
    _G.GetRealmName = function() return "Dentarg" end
    _G.GetInboxNumItems = function() return 1 end
    _G.GetInboxHeaderInfo = function()
      return nil, nil, "Auction House", "Auction successful", 0, 0, 30
    end
    _G.GetInboxInvoiceInfo = function()
      return "seller", "Ironclaw Ore", "Buyerguy", 500000, 500000, 1000, 25000, 0, 0, 0, 20, true
    end
    _G.GetInboxItem = function() return nil end

    onEvent(nil, "MAIL_SHOW")

    local entries = GC.Ledger.GetEntries()
    assert.equal(1, #entries)
    assert.equal("sale", entries[1].kind)
    assert.equal(500000, entries[1].total)
    assert.equal("Belarsa-Dentarg", entries[1].char)

    -- The inbox refresh that always follows must not fork the row.
    onEvent(nil, "MAIL_INBOX_UPDATE")
    assert.equal(1, #GC.Ledger.GetEntries())
  end)

  it("reconciles the stored seller row only when its pending mailbox update becomes paid", function()
    GC.Ledger.Context = function() return { char = "Belarsa-Dentarg", region = "eu" } end
    local batch = GC.Acquisitions.Record({ source = "auction_house", itemID = 42,
      positionKey = "commodity:42", itemName = "Ironclaw Ore", quantity = 20, total = 400000,
      acquiredAt = 900, evidenceKey = "buy:1", character = "Belarsa-Dentarg", region = "eu" })
    GC.Acquisitions.RecordPost("commodity:42", 42, "Ironclaw Ore", "Belarsa-Dentarg", "eu", 20, 950)
    local pending = true
    _G.GetInboxNumItems = function() return 1 end
    _G.GetInboxHeaderInfo = function()
      return nil, nil, "Auction House", "Auction successful", 0, 0, 30
    end
    _G.GetInboxInvoiceInfo = function()
      return pending and "seller_temp_invoice" or "seller", "Ironclaw Ore", "Buyerguy",
        500000, 500000, 1000, 25000, 500000, 1, 0, 20, true
    end
    _G.GetInboxItem = function() return nil end

    onEvent(nil, "MAIL_SHOW")
    assert.equal(20, batch.remainingQty)
    pending = false
    onEvent(nil, "MAIL_INBOX_UPDATE")

    assert.equal(0, batch.remainingQty)
    assert.equal(1, #GC.Acquisitions.GetRealized({ char = "Belarsa-Dentarg", region = "eu" }))
  end)

  it("does not blow up on a mailbox the API refuses to describe", function()
    _G.GetInboxNumItems = function() error("throttled") end
    assert.has_no.errors(function() onEvent(nil, "MAIL_SHOW") end)
  end)

  it("records gold on PLAYER_MONEY and forces a final reading on logout", function()
    _G.UnitName = function() return "Belarsa" end
    _G.GetRealmName = function() return "Dentarg" end

    _G.GetMoney = function() return 111 end
    onEvent(nil, "PLAYER_MONEY")
    assert.equal(1, #GC.Ledger.GetGold())

    -- Well inside the debounce window: only the forced logout reading lands.
    _G.GetMoney = function() return 222 end
    onEvent(nil, "PLAYER_MONEY")
    assert.equal(1, #GC.Ledger.GetGold())

    onEvent(nil, "PLAYER_LOGOUT")
    local points = GC.Ledger.GetGold()
    assert.equal(2, #points)
    assert.equal(222, points[2].copper)
  end)

  -- The Deals board's "not enough gold" line reads the wallet, so gold arriving or leaving has
  -- to reach it without waiting for anything on the board to move.
  it("hands PLAYER_MONEY to the Sniper as well as the ledger", function()
    _G.UnitName = function() return "Belarsa" end
    _G.GetRealmName = function() return "Dentarg" end
    _G.GetMoney = function() return 111 end
    local told = 0
    GC.Sniper.OnPlayerMoney = function() told = told + 1 end
    onEvent(nil, "PLAYER_MONEY")
    assert.equal(1, told)
  end)

  it("registers a /goldcap ledger recap that runs without erroring", function()
    assert.is_function(GC.slashHandlers.ledger)

    _G.GetCoinTextureString = function(amount) return tostring(amount) .. "c" end
    local printed
    local realPrint = _G.print
    _G.print = function(msg) printed = msg end
    GC.slashHandlers.ledger()
    _G.print = realPrint

    assert.is_string(printed)
    assert.truthy(printed:find("last 24h"))
  end)

  -- Damaged purchase records disable cost tracking and nothing else. The addon used to return
  -- from ADDON_LOADED before GC.db was ever published and unregister the event on the way out:
  -- no window, no slash commands, no tooltips, and not one word about why -- a player whose
  -- saved variables had one bad row simply had no addon.
  local function assertMalformedLoadedStartupFailsClosed(acquisitions, mailKey)
    local database = { acquisitions = acquisitions }
    local originalAcquisitions = database.acquisitions
    _G.GoldCapDB = database
    local said
    local realPrint = _G.print
    _G.print = function(msg) said = msg end
    local loadedOK = pcall(onEvent, nil, "ADDON_LOADED", "GoldCap")
    _G.print = realPrint

    assert.is_true(loadedOK)
    assert.equal(database, _G.GoldCapDB)
    -- The rest of the addon came up, and the player was told which part did not.
    assert.equal(database, GC.db)
    assert.is_string(said)
    assert.truthy(said:find("Cost tracking is off"))
    -- The damaged store itself is left exactly as found -- never migrated, never repaired,
    -- never half-rewritten by the very code that could not read it.
    assert.equal(originalAcquisitions, database.acquisitions)
    -- None of the acquisitions bookkeeping was built over it either: these two are created by
    -- GC.Acquisitions.Init alone (the empty ones GC.DEFAULTS carries are just defaults).
    assert.is_nil(database.acquisitionRepairGroups)
    assert.is_nil(database.acquisitionConsumptionEvidence)
    for _, row in pairs(acquisitions) do
      if type(row) == "table" then
        assert.is_nil(row.evidenceKeys)
        assert.is_nil(row.consumedEvidenceKeys)
      end
    end

    local reconcileOK, matched, isNew = pcall(GC.Acquisitions.ReconcileBuy, {
      key = mailKey, kind = "buy", source = "mail", itemID = 42,
      itemName = "Copper Ore", qty = 5, total = 500, at = 102,
      char = "A-R", region = "eu",
    })
    assert.is_true(reconcileOK)
    assert.is_nil(matched)
    assert.is_false(isNew)
  end

  it("[WAVE3 I1 fix5] keeps cost tracking off, and the addon on, for a dense non-table acquisition row", function()
    assertMalformedLoadedStartupFailsClosed({ true }, "mail:fix5-loaded-non-table")
  end)

  it("[WAVE3 I1 fix5] keeps cost tracking off, and the addon on, for a sparse acquisition store", function()
    assertMalformedLoadedStartupFailsClosed({ [2] = {
      id = "acq:2", repairedPendingID = "pending:fix5-loaded-sparse",
    } }, "mail:fix5-loaded-sparse")
  end)

  it("[WAVE3 I1 fix5] keeps cost tracking off, and the addon on, for a dictionary acquisition store", function()
    assertMalformedLoadedStartupFailsClosed({ ["dictionary-orphan"] = {
      id = "acq:2", repairEvidenceKey = "repair:fix5-loaded-dictionary",
    } }, "mail:fix5-loaded-dictionary")
  end)
end)
