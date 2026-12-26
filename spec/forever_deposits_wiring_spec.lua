local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")
local Mailbox = require("spec.support.mail_inbox")

-- WoW: Forever's lost deposits (Core/ForeverDeposits.lua) fed from where they happen: a post
-- certain to be ours (GC.Sell.OnAuctionCreated), the mail that brings an expired lot back
-- (Core/Ledger.lua's ScanInbox through GC.MailReturns.Observe), GoldCap's own cancel
-- (Post.Cancelling, after the protected call) and the server's AUCTION_CANCELED (Core/Init.lua),
-- and read back by SELL's sale pace (Compose's streakFor) and the cancel's forfeit
-- (GC.Sell.LotForfeit). Retail loads no ForeverDeposits and writes no new ledger kind.
--
-- A key is spelled with "\1" .. id, never "\1501": Lua reads "\150" as one byte.
describe("lost deposits on WoW: Forever, wired", function()
  local DAY = 86400
  local SUBJECTS = { expired = "Auction expired: %s", cancelled = "Auction cancelled: %s", outbid = "Outbid on %s" }

  local function rowsOf(entries, kind)
    local out = {}
    for _, entry in ipairs(entries) do
      if entry.kind == kind then out[#out + 1] = entry end
    end
    return out
  end

  local function expiredMail(itemID, name, stacks)
    local items = {}
    for slot, count in ipairs(stacks) do items[slot] = { itemID = itemID, count = count } end
    return { sender = "Auction House", subject = "Auction expired: " .. name, auction = true, daysLeft = 30,
      items = items }
  end

  -- The Sell tab through its real services and view: the "on screen" harness of
  -- spec/forever_sell_pace_wiring_spec.lua (item 10, a commodity, twenty in the bags, on the selling
  -- list, the player's duration 8 h), with the real ledger and returns log under it.
  describe("at the auction house", function()
    local FOREVER = { interface = 16001 }
    local GC, root, container, posted, timers, BAGS, clock

    local function region(kind, parent)
      local v = { __frame = true, kind = kind, parent = parent, shown = true, points = {}, scripts = {}, children = {} }
      if parent then parent.children[#parent.children + 1] = v end
      function v:SetPoint() end
      function v:ClearAllPoints() end
      function v:SetSize() end function v:SetWidth() end function v:SetHeight() end
      function v:SetText(t) self.text = t end function v:GetText() return self.text or "" end
      function v:SetLabel(t) self.label = t end
      function v:SetVariant(name) self.variant = name end
      function v:SetScript(n, f) self.scripts[n] = f end
      function v:HookScript(n, f) self.scripts[n] = f end
      function v:Show() self.shown = true end function v:Hide() self.shown = false end
      function v:IsShown() return self.shown end
      function v:Enable() self.enabled = true end function v:Disable() self.enabled = false end
      function v:ClearFocus() self.focused = false end function v:HasFocus() return self.focused == true end
      function v:SetJustifyH() end function v:SetWordWrap(w) self.wordWrap = w end
      function v:SetTextColor(...) self.color = { ... } end
      function v:SetMaxLines(n) self.maxLines = n end
      function v:SetSpacing() end
      function v:SetAutoFocus() end function v:SetScrollChild() end
      function v:CreateTexture() return region("Texture", self) end
      function v:SetAllPoints() end function v:SetColorTexture() end
      function v:SetTexture() end function v:SetTexCoord() end
      function v:SetTextureSliceMargins() end
      function v:SetVertexColor() end
      function v:SetFrameStrata() end function v:SetFrameLevel() end
      function v:GetFrameLevel() return 0 end function v:EnableMouse() end
      return v
    end

    before_each(function()
      BAGS = { [0] = { { itemID = 10, stackCount = 20, itemName = "Herb" } } }
      posted, timers, clock = {}, {}, 1000
      _G.time = function() return clock end
      _G.C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { seconds = seconds, fn = fn } end }
      _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
      _G.GetCoinTextureString = function(n) return tostring(n) end
      _G.C_Container = {
        GetContainerNumSlots = function(bag) return #(BAGS[bag] or {}) end,
        GetContainerItemInfo = function(bag, slot) return (BAGS[bag] or {})[slot] end,
        GetContainerItemLink = function() return nil end,
      }
      _G.C_AuctionHouse = {
        MakeItemKey = function(itemID) return { itemID = itemID } end,
        GetItemKeyInfo = function() return { isCommodity = true } end,
        PostCommodity = function(_, duration, quantity, unit)
          posted[#posted + 1] = { duration = duration, quantity = quantity, unit = unit }
          return false
        end,
        -- 15 copper a unit for every duration step: a quote the record can be told apart by.
        CalculateCommodityDeposit = function(_, duration, quantity) return 15 * quantity * duration end,
      }
      _G.C_Item = { GetItemNameByID = function() return "Herb" end }
      _G.ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
      _G.GameTooltip = {
        SetOwner = function(self) self.owner = true end, GetOwner = function() return nil end,
        AddLine = function() end, Show = function() end, Hide = function() end, SetItemByID = function() end,
      }
      local passport = FOREVER
      GC = {
        Sell = {},
        Theme = {
          color = { fg = { 1, 1, 1 }, fgDim = { .5, .5, .5 }, fgMuted = { .72, .71, .69 }, red = { 1, 0, 0 },
            green = { 0, 1, 0 }, zebra = { 1, 1, 1, 0.04 }, hover = { 1, 1, 1, 0.08 }, border = { 1, 1, 1, 0.06 },
            gold = { 1, 1, 0 }, panel = { 0, 0, 0 }, panelHi = { 0.102, 0.114, 0.141 } },
          pad = { xs = 4, s = 8, m = 12, l = 16 },
          MEDIA = "",
          Label = function(p) return region("FontString", p) end,
          Num = function(p) return region("FontString", p) end,
          Button = function(p) return region("Button", p) end,
          Card = function(p) local card = region("Frame", p); function card:SetTint() end return card end,
          SlicedTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
          Plate = function() return nil end, -- no skin plates in this fake
          ShapeTexture = function(p, layer) local t = region("Texture", p); t.layer = layer; return t end,
          Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
          ItemTooltipOutside = function() end,
          TooltipAnchor = function() return "ANCHOR_RIGHT" end,
        },
        Game = { Passport = function() return passport end,
          RealmName = function() return _G.GetRealmName and _G.GetRealmName() or nil end,
          IsForever = function(p) return p.interface >= 16000 and p.interface <= 16999 end },
        Data = { GetItemValue = function() return nil end,
          ForeverSales = function(itemID)
            return itemID == 10 and { units = 21, sales = 9, median = 12000, perDay = 3, hours = 168 } or nil
          end },
        db = { settings = { sniper = { postDuration = 2 } }, sellMarks = { ["commodity:10"] = true } },
      }
      GC.ForeverScan = { Enabled = function() return true end, Root = function() return GC.db end }
      helper.loadModule("Core/Util.lua", GC)
      helper.loadModule("Core/Acquisitions.lua", GC)
      helper.loadModule("Core/Ledger.lua", GC)
      GC.Ledger.Init(GC.db)
      GC.Ledger.Context = function() return { char = "Owner-Dentarg", region = "eu" } end
      helper.loadModule("Core/MailReturns.lua", GC)
      GC.MailReturns.Init(GC.db)
      helper.loadModule("Core/ForeverDeposits.lua", GC)
      helper.loadModule("Core/Flips.lua", GC)
      helper.loadModule("Core/QuoteCache.lua", GC)
      helper.loadModule("Core/BagStock.lua", GC)
      helper.loadModule("Core/SellPositions.lua", GC)
      helper.loadModule("Core/PostQueue.lua", GC)
      helper.loadModule("Core/GroupRules.lua", GC)
      helper.loadModule("Core/ForeverPace.lua", GC)
      helper.loadModule("UI/SellViewModel.lua", GC)
      helper.loadSell(GC)
      GC.Acquisitions.Init({})

      root = region("Frame")
      root.HookScript = function(_, n, f) root.scripts[n] = f end
      root.status = region("FontString", root)
      GC.Sell.Attach(root, { panelLeft = 8, panelRightInset = 8, top = -10, bottom = 8,
        rowWidth = 1100, rowHeight = 24 })
      container = GC.SellUI.container
      container:Show()
    end)

    after_each(function()
      _G.time = os.time
      _G.C_Timer, _G.C_Container, _G.C_AuctionHouse, _G.C_Item = nil, nil, nil, nil
      _G.CreateFrame, _G.GetCoinTextureString, _G.ItemLocation, _G.GameTooltip = nil, nil, nil, nil
    end)

    local function ready(ask)
      GC.QuoteCache.Set(GC.SellState.quotes, 10, ask, time())
      GC.SellCompose.Positions()
      GC.SellUI.List.RenderRows()
    end

    local function position() return GC.SellState.positions[1] end

    local function post()
      container.queueButton.scripts.OnClick(container.queueButton)
    end

    it("a certain creation records the post", function()
      ready(12000)
      post()
      assert.equal(1, #posted)
      GC.Sell.OnAuctionCreated(501)
      local record = GC.db.foreverDeposits.posts[501]
      assert.equal(10, record.itemID)
      assert.equal("Herb", record.itemName)
      assert.equal(posted[1].quantity, record.quantity)
      assert.equal(posted[1].duration, record.duration)
      -- A commodity's deposit is quoted at creation, for the lot's quantity and duration.
      assert.equal(15 * record.quantity * record.duration, record.deposit)
      assert.equal(1000 + 8 * 3600, record.endsAt)
      assert.same({ "Owner-Dentarg", "eu", true }, { record.char, record.region, record.commodity })
    end)

    it("a creation at Blackwater records the post as Blackwater's", function()
      GC.ForeverScan.Neutral = function() return true end
      ready(12000)
      post()
      GC.Sell.OnAuctionCreated(501)
      assert.is_true(GC.db.foreverDeposits.posts[501].neutral)
    end)

    it("a guessed creation records nothing", function()
      ready(12000)
      post()
      -- The watchdog gives up on the post: its answer is listened for a minute.
      for _, timer in ipairs(timers) do
        if timer.seconds == 8 then timer.fn() end
      end
      assert.equal(1, #GC.Sell._LiveLate())
      -- A creation the client names nothing about: the order rule gives it to that post.
      GC.Sell.OnAuctionCreated(502)
      assert.equal(0, #GC.Sell._LiveLate())
      assert.is_nil(GC.db.foreverDeposits)
    end)

    it("the step-down hears what came back", function()
      ready(12000)
      post()
      GC.Sell.OnAuctionCreated(501)
      clock = 1000 + 8 * 3600 + 60
      local box = Mailbox.new({ expiredMail(10, "Herb", { 1 }) })
      GC.Ledger.ScanInbox({ GetInboxNumItems = box.api.GetInboxNumItems, GetInboxHeaderInfo = box.api.GetInboxHeaderInfo,
        GetInboxInvoiceInfo = box.api.GetInboxInvoiceInfo, GetInboxItem = box.api.GetInboxItem,
        noInvoiceSubjects = SUBJECTS }, GC.Ledger.Context(), clock, true)
      local rows = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.equal(1, #rows)
      assert.equal("deposit\1" .. 501, rows[1].key)
      assert.equal(30, rows[1].deposit)
      ready(12000)
      assert.same({ 1, 1, 2 }, { position().returnRounds, position().returnShort, position().returnShortIndex })
    end)

    it("the recorded deposit is the forfeit", function()
      ready(12000)
      post()
      GC.Sell.OnAuctionCreated(501)
      -- The setting moves to 24 h and the bags empty: today's quote is another number, the record's
      -- is the one the lot put up.
      GC.db.settings.sniper.postDuration = 3
      BAGS[0] = {}
      assert.equal(30, GC.Sell.LotForfeit({ auctionID = 501, itemID = 10, quantity = 1, positionKey = "commodity:10" }))
      assert.equal(45, GC.Sell.LotForfeit({ auctionID = 999, itemID = 10, quantity = 1, positionKey = "commodity:10" }))
      -- An item lot no bag stack can quote: only its record knows.
      local item = { auctionID = 601, itemID = 20, quantity = 1, positionKey = "item:20:0:0:0" }
      assert.is_nil(GC.Sell.LotForfeit(item))
      GC.ForeverDeposits.RecordPost(601, { itemID = 20, quantity = 1, duration = 2, deposit = 77, isCommodity = false },
        GC.Ledger.Context(), clock)
      assert.equal(77, GC.Sell.LotForfeit(item))
      -- The cancel fee comes on top either way.
      _G.C_AuctionHouse.GetCancelCost = function() return 5 end
      assert.equal(82, GC.Sell.LotForfeit(item))
    end)

    -- 200 herbs went up for a 2g deposit and 190 sold: cancelling the last 10 loses 10s of it.
    local function recordTwoHundred()
      local quote = _G.C_AuctionHouse.CalculateCommodityDeposit
      _G.C_AuctionHouse.CalculateCommodityDeposit = function() return 20000 end
      GC.ForeverDeposits.RecordPost(501, { itemID = 10, quantity = 200, duration = 2, isCommodity = true },
        GC.Ledger.Context(), clock)
      _G.C_AuctionHouse.CalculateCommodityDeposit = quote
      clock = clock + 3600
    end

    it("the forfeit is the deposit's share for the units still listed", function()
      recordTwoHundred()
      assert.equal(1000, GC.Sell.LotForfeit({ auctionID = 501, itemID = 10, quantity = 10, positionKey = "commodity:10" }))
    end)

    it("the cancel weighing sees the share", function()
      recordTwoHundred()
      -- What the thirty on hand (twenty in the bags, ten listed) cost: the repost advice needs it.
      assert(GC.Acquisitions.RecordManual({ itemID = 10, positionKey = "commodity:10", itemName = "Herb",
        quantity = 30, total = 30 * 5000, acquiredAt = 900, character = "Owner-Dentarg", region = "eu" }))
      _G.C_AuctionHouse.GetOwnedAuctions = function()
        return { { auctionID = 501, itemKey = { itemID = 10 }, quantity = 10, buyoutAmount = 20000, timeLeftSeconds = 3600 } }
      end
      GC.Sell.OnOwnedAuctions()
      ready(12000)
      local lot = position().ownedLots[1]
      assert.equal(501, lot.auctionID)
      assert.equal(1000, lot.cancelForfeit)
      -- The undercut on ten units (20000 over a 12000 ask) is worth far more than 10s.
      assert.is_true(lot.cancelWorth)
    end)
  end)

  -- The ledger's inbox scan, as spec/ledger_returns_spec.lua drives it, with Forever's modules.
  describe("at the mailbox", function()
    local GC, db, box, last
    local CONTEXT = { char = "A-B", region = "eu" }

    local function clockTo(now)
      for i = 1, box:rowCount() do
        local row = box:row(i)
        row.daysLeft = row.daysLeft - (now - last) / DAY
      end
      last = now
    end

    local function scan(now, opening)
      clockTo(now)
      local api = box.api
      return GC.Ledger.ScanInbox({ GetInboxNumItems = api.GetInboxNumItems,
        GetInboxHeaderInfo = api.GetInboxHeaderInfo, GetInboxInvoiceInfo = api.GetInboxInvoiceInfo,
        GetInboxItem = api.GetInboxItem, noInvoiceSubjects = SUBJECTS }, CONTEXT, now, opening)
    end

    before_each(function()
      GC = helper.loadModule("Core/Ledger.lua")
      db = {}
      GC.Ledger.Init(db)
      helper.loadModule("Core/MailReturns.lua", GC)
      GC.MailReturns.Init(db)
      GC.ForeverScan = { Root = function() return db end }
      helper.loadModule("Core/ForeverDeposits.lua", GC)
      GC.ForeverDeposits.HoursOf = function(index) return ({ 2, 8, 24 })[index] end
      last = 1000
    end)

    it("an expired mail writes one row however often it is read", function()
      GC.ForeverDeposits.RecordPost(501, { itemID = 5, quantity = 20, duration = 1, deposit = 60,
        position = { itemName = "Silk" } }, CONTEXT, 1000 - 2 * 3600)
      box = Mailbox.new({ expiredMail(5, "Silk", { 20 }) })
      scan(1000, true)
      scan(1060)
      scan(4000)
      local rows = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.same({ { key = "deposit\1" .. 501, kind = "expired", source = "mail", itemID = 5, itemName = "Silk",
        qty = 20, total = 0, deposit = 60, cut = 0, pending = false, at = 1000, char = "A-B", region = "eu" } }, rows)
      assert.same({ 1, 1, 1 }, { GC.ForeverDeposits.Streak(5, CONTEXT, 4000) })
    end)

    it("a lot that came back in two mails writes one row", function()
      GC.ForeverDeposits.RecordPost(501, { itemID = 5, quantity = 200, duration = 1, deposit = 600,
        position = { itemName = "Silk" } }, CONTEXT, 1000 - 2 * 3600)
      box = Mailbox.new({ expiredMail(5, "Silk", { 100 }), expiredMail(5, "Silk", { 100 }) })
      scan(1000, true)
      local rows = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.equal(1, #rows)
      assert.same({ "deposit\1" .. 501, 200, 600 }, { rows[1].key, rows[1].qty, rows[1].deposit })
    end)

    it("a damaged record costs nothing and the scan still books the sale beside it", function()
      GC.ForeverDeposits.RecordPost(501, { itemID = 5, quantity = 20, duration = 1, deposit = 60 }, CONTEXT, 1000 - 2 * 3600)
      db.foreverDeposits.posts[501].deposit = "x"
      box = Mailbox.new({ expiredMail(5, "Silk", { 20 }),
        { sender = "Auction House", subject = "Auction successful: Silk", money = 4000, auction = true, daysLeft = 30,
          invoice = { invoiceType = "seller", itemName = "Silk", bid = 4000, buyout = 4000, count = 2 } } })
      scan(1000, true)
      local expired = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.same({ "deposit\1" .. 501, 0 }, { expired[1].key, expired[1].deposit })
      assert.equal(1, #rowsOf(GC.Ledger.GetEntries(), "sale"))
    end)

    it("a cancelled lot's mail writes nothing", function()
      box = Mailbox.new({ { sender = "Auction House", subject = "Auction cancelled: Silk", auction = true, daysLeft = 30,
        items = { { itemID = 5, count = 3 } } } })
      scan(1000, true)
      assert.equal(1, #GC.MailReturns.Entries())
      assert.same({}, GC.Ledger.GetEntries())
      assert.equal(0, (GC.ForeverDeposits.Streak(5, CONTEXT, 1000)))
    end)

    it("a sale ends the streak", function()
      helper.loadModule("Core/Acquisitions.lua", GC)
      helper.loadModule("Core/SoldView.lua", GC)
      GC.Acquisitions.Init(db)
      assert.is_nil(GC.SellRounds)
      GC.Acquisitions.RecordPost("commodity:210930", 210930, "Ironclaw Ore", CONTEXT.char, CONTEXT.region, 20, 950)
      box = Mailbox.new({ expiredMail(210930, "Ironclaw Ore", { 20 }) })
      scan(1000, true)
      box:removeRow(1)
      scan(1010)
      assert.equal(1, (GC.ForeverDeposits.Streak(210930, CONTEXT, 1010)))
      box:addRow({ sender = "Auction House", subject = "Auction successful: Ironclaw Ore", money = 400000,
        auction = true, daysLeft = 30,
        invoice = { invoiceType = "seller", itemName = "Ironclaw Ore", bid = 400000, buyout = 400000, count = 20 } })
      scan(9000)
      assert.equal(0, (GC.ForeverDeposits.Streak(210930, CONTEXT, 9000)))
    end)
  end)

  -- Every file of a TOC, as the client loads it, with the event handler Core/Init.lua installs
  -- kept so its events can be fired (spec/owned_lots_wiring_spec.lua's rig).
  local function loadClient(toc, forever)
    local rig = { registered = {} }
    local function stubFrame()
      local f
      f = {
        RegisterEvent = function(_, event) rig.registered[event] = true end,
        RegisterUnitEvent = function(_, event) rig.registered[event] = true end,
        UnregisterEvent = function() end,
        SetScript = function(_, which, fn) if which == "OnEvent" then rig.onEvent = fn end end,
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
    _G.CreateFrame = function() return stubFrame() end
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.GoldCapDB = nil
    _G.GetTime = function() return 0 end
    _G.time = function() return 5000 end
    _G.UnitName = function() return "Aiyana" end
    -- WoW: Forever keys the character by its full name and server (Core/Game.lua CharacterKey).
    _G.UnitNameUnmodified = forever and function() return "Aiyana", "Dawn" end or nil
    _G.UnitGUID = function() return "Player-6949-00C1ADCA" end
    _G.GetRealmName = function() return "Dentarg" end
    _G.UnitFactionGroup = function() return "Horde" end
    _G.GetCVar = function(k) if k == "portal" then return "eu" end end
    _G.GetBuildInfo = forever and function() return "1.60.1", "70790", "Nov 1 2026", 16001 end or nil
    _G.AUCTION_EXPIRED_MAIL_SUBJECT = SUBJECTS.expired
    _G.AUCTION_REMOVED_MAIL_SUBJECT = SUBJECTS.cancelled
    rig.owned = {}
    _G.C_AuctionHouse = {
      GetOwnedAuctions = function() return rig.owned end,
      QueryOwnedAuctions = function() end,
      GetItemKeyInfo = function() return { isCommodity = true } end,
      CalculateCommodityDeposit = function(_, duration, quantity) return 7 * quantity * duration end,
      GetCancelCost = function() return 15 end,
    }
    rig.GC = {}
    local file = assert(io.open(toc, "r"))
    for rawLine in file:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        local chunk = assert(loadfile("GoldCap/" .. line:gsub("\\", "/")))
        chunk("GoldCap", rig.GC)
      end
    end
    file:close()
    rig.onEvent(nil, "ADDON_LOADED", "GoldCap")
    return rig
  end

  local function unloadClient()
    _G.CreateFrame, _G.UISpecialFrames, _G.SlashCmdList = nil, nil, nil
    _G.C_AddOns, _G.GoldCapDB, _G.GoldCap_MarketData = nil, nil, nil
    _G.SLASH_GOLDCAP1, _G.SLASH_GOLDCAP2 = nil, nil
    _G.GetTime, _G.time, _G.UnitName, _G.GetRealmName, _G.GetCVar = nil, os.time, nil, nil, nil
    _G.UnitFactionGroup, _G.UnitNameUnmodified, _G.UnitGUID = nil, nil, nil
    _G.GetBuildInfo, _G.C_AuctionHouse = nil, nil
    _G.AUCTION_EXPIRED_MAIL_SUBJECT, _G.AUCTION_REMOVED_MAIL_SUBJECT = nil, nil
    _G.GetInboxNumItems, _G.GetInboxHeaderInfo, _G.GetInboxInvoiceInfo, _G.GetInboxItem = nil, nil, nil, nil
  end

  local function ownedLot(auctionID, quantity)
    return { auctionID = auctionID, itemKey = { itemID = 190316 }, status = 0, quantity = quantity,
      buyoutAmount = 921200, timeLeftSeconds = 3600 }
  end

  describe("a cancel answered by the server", function()
    local rig, GC

    before_each(function()
      rig = loadClient("GoldCap/GoldCap_Camelot.toc", true)
      GC = rig.GC
    end)

    after_each(unloadClient)

    local function cancelled() return rowsOf(GC.Ledger.GetEntries(), "cancelled") end

    -- A lot of twenty went up; eight of it sold, and GoldCap cancels the twelve still listed.
    local function postedAndPartlySold()
      GC.ForeverDeposits.RecordPost(501, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true,
        position = { itemName = "Ore" } }, GC.Ledger.Context(), 4000)
      rig.owned = { ownedLot(501, 12) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local pin = { auctionID = 501, itemID = 190316, quantity = 12, positionKey = "commodity:190316" }
      local row = { repostStage = "cancelling" }
      GC.SellPost.Cancelling(row, pin, GC.Ledger.Context())
      return row, pin
    end

    it("loses the recorded deposit for the units GoldCap cancelled", function()
      assert.is_true(GC.ForeverScan.Enabled())
      local row, pin = postedAndPartlySold()
      -- The click's own follow-up (UI/Sell/Dock.lua): the lot is one GoldCap cancelled.
      GC.SellState.repostingRow, GC.SellState.repostPin = row, pin
      GC.SellPost.CancelSent()
      assert.same({}, cancelled())
      rig.onEvent(nil, "AUCTION_CANCELED", 501)
      -- The record: 7 a unit for each duration step, twenty at 8 h, twelve of them cancelled.
      assert.same({ { key = "deposit\1" .. 501, kind = "cancelled", source = "auction", itemID = 190316,
        itemName = "Ore", qty = 12, total = 0, deposit = math.floor(7 * 20 * 2 * 12 / 20), cut = 0, pending = false,
        at = 5000, char = "Aiyana Dawn-6949", region = "eu", faction = "Horde" } }, cancelled())
      rig.onEvent(nil, "AUCTION_CANCELED", 501)
      assert.equal(1, #cancelled())
    end)

    it("answers an event that names no lot with the one cancel waiting", function()
      local row, pin = postedAndPartlySold()
      GC.SellState.repostingRow, GC.SellState.repostPin = row, pin
      GC.SellPost.CancelSent()
      rig.onEvent(nil, "AUCTION_CANCELED")
      local rows = cancelled()
      assert.equal(1, #rows)
      assert.same({ "deposit\1" .. 501, 12, 168 }, { rows[1].key, rows[1].qty, rows[1].deposit })
    end)

    it("takes a cancel from Blizzard's own window from the owned list and its estimate", function()
      rig.owned = { ownedLot(555, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({ auctionID = 555, itemID = 190316, quantity = 20, positionKey = "commodity:190316" },
        GC.Sell.OwnedLot(555))
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      -- Not booked until a read the query answers no longer lists the lot.
      assert.same({}, cancelled())
      rig.owned = {}
      -- The client answers a query twice: an empty list is believed once the second says so too.
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, cancelled())
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      -- Quoted again at the setting (8 h), and the cancel fee on top.
      assert.same({ { key = "deposit\1" .. 555, kind = "cancelled", source = "auction", itemID = 190316,
        qty = 20, total = 0, deposit = 7 * 20 * 2 + 15, cut = 0, pending = false, at = 5000,
        char = "Aiyana Dawn-6949", region = "eu", faction = "Horde" } }, cancelled())
    end)

    -- WoW: Forever sends AUCTION_CANCELED for a lot that stays listed (owner's save, 2026-11-22:
    -- Shellfish 214319252, "cancelled" three minutes after it went up, still listed hours later).
    it("books nothing, and hides nothing, for a cancel event about a lot still listed", function()
      GC.ForeverDeposits.RecordPost(555, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true },
        GC.Ledger.Context(), 4000)
      rig.owned = { ownedLot(555, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned = { ownedLot(555, 12), { auctionID = 555, itemKey = { itemID = 190316 }, status = 1,
        quantity = 8, buyoutAmount = 800 } }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, cancelled())
      assert.is_nil(_G.GoldCapDB.foreverDeposits.posts[555].cancelledAt)
      assert.is_nil(GC.Sell.cancelledLots[555])
      assert.equal(555, GC.SellState.ownedLots[1].auctionID)
      for _, row in ipairs(_G.GoldCapDB.ownedLots) do assert.is_nil(row.cancelledAt) end
    end)

    it("books an expired lot under the character's faction", function()
      local box = Mailbox.new({ expiredMail(190316, "Ore", { 20 }) })
      _G.GetInboxNumItems, _G.GetInboxHeaderInfo = box.api.GetInboxNumItems, box.api.GetInboxHeaderInfo
      _G.GetInboxInvoiceInfo, _G.GetInboxItem = box.api.GetInboxInvoiceInfo, box.api.GetInboxItem
      rig.onEvent(nil, "MAIL_SHOW")
      local rows = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.equal(1, #rows)
      assert.same({ "Aiyana Dawn-6949", "eu", "Horde" }, { rows[1].char, rows[1].region, rows[1].faction })
    end)

    it("a read of the owned list marks a recorded lot gone, but not one whose cancel is on its way", function()
      local context = GC.Ledger.Context()
      for _, id in ipairs({ 501, 502, 503 }) do
        GC.ForeverDeposits.RecordPost(id, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true }, context, 4000)
      end
      GC.Sell.cancelledLots[502] = { at = 5000 }
      rig.owned = { ownedLot(503, 20) }
      -- A cancel's own re-read of the client's cache is no answer: a lot posted since may be missing.
      rig.onEvent(nil, "AUCTION_CANCELED", 777)
      local posts = _G.GoldCapDB.foreverDeposits.posts
      assert.is_nil(posts[501].goneAt)
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({ 5000 }, { posts[501].goneAt, posts[502].goneAt, posts[503].goneAt })
      rig.owned = { { auctionID = 503, itemKey = { itemID = 190316 }, status = 1, quantity = 20,
        buyoutAmount = 1, timeLeftSeconds = 0 } }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.equal(5000, posts[503].goneAt)
    end)

    -- Quickcoin's auction house is Blackwater, known by its deposit (Core/ForeverScan.lua): its
    -- owned list holds none of the faction house's lots, and marks none of them gone.
    it("a read of Blackwater's owned list marks no faction lot gone", function()
      GC.ForeverDeposits.RecordPost(501, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true },
        GC.Ledger.Context(), 4000)
      -- The rig quotes 7c a unit at duration 1: 1400 for 200 Linen Cloth, 54% of their 13c.
      GC.ForeverScan.OnAuctionHouseShow()   -- Core/Init.lua's, as the auctioneer's window opens
      assert.is_true(GC.ForeverScan.Neutral())
      rig.owned = {}
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.is_nil(_G.GoldCapDB.foreverDeposits.posts[501].goneAt)
    end)

    -- Nor what is up at home, for goldcap.gg's holdings and for the BLACKWATER board, which offers so
    -- many fewer (UI/SniperBlackwater_Camelot.lua).
    it("a read of Blackwater's owned list leaves the reading of what is up at home as it was", function()
      _G.C_AuctionHouse.HasFullOwnedAuctionResults = function() return true end
      rig.owned = { ownedLot(501, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local function up() return GC.HoldingsRecord.Places("Aiyana Dawn-6949").auctions.items end
      assert.same({ [190316] = 20 }, up())
      GC.ForeverScan.OnAuctionHouseShow()
      assert.is_true(GC.ForeverScan.Neutral())
      rig.owned = {}
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({ [190316] = 20 }, up())
      GC.ForeverScan.OnAuctionHouseClosed()
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, up())
    end)

    -- The client may hand the owned list over in parts (HasFullOwnedAuctionResults false): a part
    -- says nothing of the lots it leaves out.
    it("marks no recorded lot gone from a part of the owned list; the whole list after it does", function()
      local context = GC.Ledger.Context()
      for _, id in ipairs({ 501, 502 }) do
        GC.ForeverDeposits.RecordPost(id, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true }, context, 4000)
      end
      _G.C_AuctionHouse.HasFullOwnedAuctionResults = function() return rig.full end
      local posts = _G.GoldCapDB.foreverDeposits.posts
      -- The first part holds 502 alone.
      rig.owned, rig.full = { ownedLot(502, 20) }, false
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.is_nil(posts[501].goneAt)
      -- The whole list: 501 still up, 502 no longer.
      rig.owned, rig.full = { ownedLot(501, 20) }, true
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.is_nil(posts[501].goneAt)
      assert.equal(5000, posts[502].goneAt)
    end)

    -- A known limit, kept on both games: a cancel nobody here sent is settled by any answered read
    -- that no longer lists the lot, a part of the list too.
    it("settles a cancel nobody here sent on a part of the owned list, as before", function()
      _G.C_AuctionHouse.HasFullOwnedAuctionResults = function() return rig.full end
      rig.owned, rig.full = { ownedLot(555, 20), ownedLot(556, 20) }, true
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned, rig.full = { ownedLot(556, 20) }, false
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local rows = cancelled()
      assert.same({ 1, "deposit\1" .. 555 }, { #rows, rows[1] and rows[1].key })
    end)

    local function soldRow(auctionID, quantity)
      return { auctionID = auctionID, itemKey = { itemID = 190316 }, status = 1, quantity = quantity,
        buyoutAmount = 9900, timeLeftSeconds = 3300 }
    end

    -- WoW: Forever sends AUCTION_CANCELED for a lot somebody bought too (owner's save, 2026-12-15:
    -- Disciple's Pants 656104071, sold 157 s after it went up, booked as cancelled with its deposit
    -- lost while the client listed it as Sold).
    it("books nothing for a cancel event about a lot that sold", function()
      GC.ForeverDeposits.RecordPost(555, { itemID = 190316, quantity = 1, duration = 3, isCommodity = false },
        GC.Ledger.Context(), 4000)
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned = { soldRow(555, 1), ownedLot(556, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, cancelled())
      assert.is_nil(_G.GoldCapDB.foreverDeposits.posts[555].cancelledAt)
    end)

    -- The same save: the auction house opened, the query's first answer held no lot at all, and the
    -- second, 0.1 s on, all 44. The first one settled the cancel.
    it("settles no cancel on the empty answer that comes before the list", function()
      rig.owned = { ownedLot(555, 20), ownedLot(556, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned = {}
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, cancelled())
      rig.owned = { soldRow(555, 20), ownedLot(556, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.same({}, cancelled())
      for _, row in ipairs(_G.GoldCapDB.ownedLots) do assert.is_nil(row.cancelledAt) end
    end)

    -- A part-sold lot keeps its sold part in the list after Blizzard's own window cancels the rest.
    it("books the rest of a part-sold lot cancelled from Blizzard's own window", function()
      GC.ForeverDeposits.RecordPost(555, { itemID = 190316, quantity = 20, duration = 2, isCommodity = true },
        GC.Ledger.Context(), 4000)
      rig.owned = { soldRow(555, 15), ownedLot(555, 5), ownedLot(556, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned = { soldRow(555, 15), ownedLot(556, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local rows = cancelled()
      assert.same({ 1, 5, 70 }, { #rows, rows[1] and rows[1].qty, rows[1] and rows[1].deposit })
    end)

    it("writes nothing for a lot nobody knows", function()
      rig.onEvent(nil, "AUCTION_CANCELED", 777)
      rig.onEvent(nil, "AUCTION_CANCELED")
      assert.same({}, cancelled())
    end)

    it("reads the owned list's newest row of this character and realm", function()
      rig.owned = { ownedLot(555, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local lots = _G.GoldCapDB.ownedLots
      lots[#lots + 1] = { auctionID = 555, itemID = 190316, isCommodity = true, quantity = 3, unitPrice = 1,
        char = "Other Dawn-6949", region = "eu", seenAt = 6000 }
      lots[#lots + 1] = { auctionID = 555, itemID = 190316, isCommodity = true, quantity = 4, unitPrice = 1,
        char = "Aiyana Dawn-6949", region = "us", seenAt = 6000 }
      lots[#lots + 1] = { auctionID = 556, itemID = 2589, isCommodity = false, quantity = 1, unitPrice = 100,
        char = "Aiyana Dawn-6949", region = "eu", seenAt = 6000 }
      assert.equal(20, GC.Sell.OwnedLot(555).quantity)
      assert.same({ auctionID = 556, itemID = 2589, quantity = 1 }, GC.Sell.OwnedLot(556))
      assert.is_nil(GC.Sell.OwnedLot(557))
    end)
  end)

  -- The character's earlier keys move to "Name Surname-<server>" on entering the world (Core/Init.lua,
  -- Core/Game.lua MoveCharacter), on WoW: Forever only.
  describe("entering the world", function()
    local print = _G.print

    after_each(function()
      unloadClient()
      _G.C_Timer, _G.print = nil, print
    end)

    local function enter(toc, forever)
      local rig = loadClient(toc, forever)
      _G.C_Timer, _G.print = { After = function() end }, function() end -- the first-run lines
      local db = _G.GoldCapDB
      db.ledger[#db.ledger + 1] = { key = "old", kind = "sale", char = "Aiyana", region = "eu", at = 1 }
      db.ledger[#db.ledger + 1] = { key = "older", kind = "sale", char = "Aiyana-", region = "eu", at = 1 }
      rig.onEvent(nil, "PLAYER_ENTERING_WORLD")
      return db
    end

    it("moves them on WoW: Forever, once", function()
      local db = enter("GoldCap/GoldCap_Camelot.toc", true)
      assert.same({ "Aiyana Dawn-6949", "Aiyana Dawn-6949" }, { db.ledger[1].char, db.ledger[2].char })
      assert.same({ "old", "older" }, { db.ledger[1].key, db.ledger[2].key })
      assert.same({ ["Aiyana Dawn-6949"] = true }, db.charKeyMoved)
      assert.is_true(db.realmSalesReconciled["Aiyana Dawn-6949"])
    end)

    -- The surname can arrive with no loading screen between: the rows move before the next mail is
    -- read under the new key, so a lot already seen coming back is not booked twice.
    it("moves them again when the surname arrives, before the mail is read", function()
      local rig = loadClient("GoldCap/GoldCap_Camelot.toc", true)
      _G.C_Timer, _G.print = { After = function() end }, function() end
      -- A first login whose surname has not loaded yet: nothing of the full key known so far.
      _G.UnitNameUnmodified = function() return "Aiyana" end
      _G.GoldCapDB.charKeyByGuid, _G.GoldCapDB.charKeyMoved = nil, nil
      rig.GC.Game._charKey, rig.GC.Game._moved = nil, nil
      rig.onEvent(nil, "PLAYER_ENTERING_WORLD")
      local box = Mailbox.new({ expiredMail(190316, "Ore", { 20 }) })
      _G.GetInboxNumItems, _G.GetInboxHeaderInfo = box.api.GetInboxNumItems, box.api.GetInboxHeaderInfo
      _G.GetInboxInvoiceInfo, _G.GetInboxItem = box.api.GetInboxInvoiceInfo, box.api.GetInboxItem
      rig.onEvent(nil, "MAIL_SHOW")
      local GC = rig.GC
      assert.same({ "Aiyana-6949" }, { rowsOf(GC.Ledger.GetEntries(), "expired")[1].char })
      _G.UnitNameUnmodified = function() return "Aiyana", "Dawn" end
      rig.onEvent(nil, "MAIL_SHOW")
      local rows = rowsOf(GC.Ledger.GetEntries(), "expired")
      assert.equal(1, #rows)
      assert.equal("Aiyana Dawn-6949", rows[1].char)
    end)

    -- Scan events reach the same handler hundreds of times a second.
    it("reads the name no more once the key with the surname has moved", function()
      local rig = loadClient("GoldCap/GoldCap_Camelot.toc", true)
      _G.C_Timer, _G.print = { After = function() end }, function() end
      rig.onEvent(nil, "PLAYER_ENTERING_WORLD")
      assert.same({ ["Aiyana Dawn-6949"] = true }, _G.GoldCapDB.charKeyMoved)
      local reads, unmodified = 0, _G.UnitNameUnmodified
      _G.UnitNameUnmodified = function(...) reads = reads + 1; return unmodified(...) end
      for _ = 1, 50 do rig.onEvent(nil, "GET_ITEM_INFO_RECEIVED", 190316, true) end
      assert.equal(0, reads)
    end)

    it("leaves retail's rows as the realm repair always has", function()
      local db = enter("GoldCap/GoldCap.toc", false)
      assert.same({ "Aiyana", "Aiyana-Dentarg" }, { db.ledger[1].char, db.ledger[2].char })
      assert.is_nil(db.charKeyMoved)
      assert.is_nil(db.charKeyByGuid)
    end)
  end)

  -- Retail proof: the whole retail TOC, a lot that came back by mail and a lot cancelled. The mail
  -- is read (the returns log has it) and the cancel is heard (the owned list stamps it), and no
  -- ledger row carries a kind retail's upload would refuse.
  describe("on retail", function()
    after_each(unloadClient)

    it("writes no new kinds", function()
      local rig = loadClient("GoldCap/GoldCap.toc", false)
      local GC = rig.GC
      assert.is_nil(GC.ForeverDeposits)
      assert.is_false(GC.ForeverScan.Enabled())
      local box = Mailbox.new({ expiredMail(190316, "Ore", { 20 }) })
      _G.GetInboxNumItems, _G.GetInboxHeaderInfo = box.api.GetInboxNumItems, box.api.GetInboxHeaderInfo
      _G.GetInboxInvoiceInfo, _G.GetInboxItem = box.api.GetInboxInvoiceInfo, box.api.GetInboxItem
      rig.onEvent(nil, "MAIL_SHOW")
      assert.equal(1, #GC.MailReturns.Entries())
      rig.owned = { ownedLot(555, 20) }
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned = {}
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED") -- the client answers a query twice, on both games
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      assert.equal(5000, _G.GoldCapDB.ownedLots[1].cancelledAt)
      for _, entry in ipairs(GC.Ledger.GetEntries()) do
        assert.is_true(entry.kind ~= "expired" and entry.kind ~= "cancelled", entry.kind)
      end
      assert.is_nil(_G.GoldCapDB.foreverDeposits)
    end)

    -- Retail's owned-list reads are as they were: a cancel from Blizzard's own window is settled by
    -- an answered read that no longer lists the lot, a part of the list too, and the holdings
    -- reading still waits for the whole list.
    it("settles a cancel on a part of the owned list, and keeps its holdings reading for the whole list", function()
      local rig = loadClient("GoldCap/GoldCap.toc", false)
      local GC = rig.GC
      _G.C_AuctionHouse.HasFullOwnedAuctionResults = function() return rig.full end
      local readings = {}
      local record = GC.HoldingsRecord and GC.HoldingsRecord.Record
      if record then
        GC.HoldingsRecord.Record = function(char, region, place, ...)
          if place == "auctions" then readings[#readings + 1] = rig.full end
          return record(char, region, place, ...)
        end
      end
      rig.owned, rig.full = { ownedLot(555, 20), ownedLot(556, 20) }, true
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      rig.onEvent(nil, "AUCTION_CANCELED", 555)
      rig.owned, rig.full = { ownedLot(556, 20) }, false
      rig.onEvent(nil, "OWNED_AUCTIONS_UPDATED")
      local stamped
      for _, row in ipairs(_G.GoldCapDB.ownedLots) do if row.auctionID == 555 then stamped = row.cancelledAt end end
      assert.equal(5000, stamped)
      if record then assert.same({ true }, readings) end
    end)
  end)
end)
