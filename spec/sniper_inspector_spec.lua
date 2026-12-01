local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/SniperInspector.lua: the check panel's hero, cheapest listings, tiles and footer, for a
-- refusal and for a buy, and the footer following the purchase stage. The panel's own widgets
-- (the verdict slots, the status line, BUY and Cancel, the quantity box) are built here the way
-- createDialog builds them; the inspector is handed them and nothing else.
describe("check panel inspector", function()
  local GC, SI, restore, savedTime, now, acted

  before_each(function()
    restore = W.install()
    GC = helper.loadModule("Core/Util.lua")
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    savedTime = _G.GetTime
    now = 5000
    _G.GetTime = function() return now end
    helper.loadModule("UI/Theme.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    helper.loadModule("Core/DealCard.lua", GC)
    helper.loadModule("Core/DealWeek.lua", GC)
    helper.loadModule("Core/BuyOverLimit.lua", GC)
    helper.loadModule("UI/SniperInspector.lua", GC)
    SI = GC.SniperInspector
    acted = {}
  end)

  after_each(function()
    _G.GetTime, _G.GetCoinTextureString = savedTime, nil
    restore()
  end)

  local function panel()
    local T = GC.Theme
    local d = CreateFrame("Frame")
    d:SetWidth(320)
    d.verdictLabel = T.Num(d, 9, true)
    d.verdictAmount = T.Num(d, 22, true)
    d.verdictAmountNote = T.Label(d, 10)
    d.heroText = T.Label(d, 16)
    d.verdictHead = T.Label(d, 12)
    d.status = T.Num(d, 10)
    d.primaryBtn = T.Button(d, "primary", "plaque")
    d.cancelBtn = T.Button(d, "ghost", "badge")
    d.qtyBox = CreateFrame("Frame", nil, CreateFrame("Frame", nil, d))
    d.banner = CreateFrame("Frame", nil, d)
    SI.Build(d, {
      watch = function() acted[#acted + 1] = "watch" end,
      hide = function() acted[#acted + 1] = "hide" end,
      step = function(n) acted[#acted + 1] = "step " .. n end,
      all = function() acted[#acted + 1] = "all" end,
      through = function(n) acted[#acted + 1] = "through " .. n end,
    })
    return d
  end

  local LEVELS = {
    { unitPrice = 1520, quantity = 30 }, { unitPrice = 1600, quantity = 300 }, { unitPrice = 1750, quantity = 82 },
  }

  local function refusal(d, extra)
    local ctx = {
      cv = { tone = "refuse", reason = "profit_below_minimum" },
      decision = { reasons = { "profit_below_minimum" }, ceiling = 850, refUnit = 1700, entryUnitDisplay = 1520 },
      deal = { itemID = 7, forever = "market", isCommodity = true, avail = 412, refUnit = 1700 },
      market = {}, levels = LEVELS, checkedAt = function() return now - 19 * 60 end,
      figure = "-12c", sentence = GC.SniperDecision.ReasonText("profit_below_minimum"),
      caption = "",
    }
    for k, v in pairs(extra or {}) do ctx[k] = v end
    SI.Paint(d, ctx)
    return ctx
  end

  local function buy(d, extra)
    local ctx = {
      cv = { tone = "vendor" },
      decision = { reasons = {}, ceiling = 12, refUnit = 13, entryTotal = 100, quantity = 10, stressProfit = 30 },
      deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 },
      market = {}, levels = { { unitPrice = 10, quantity = 10 }, { unitPrice = 15, quantity = 4 } },
      checkedAt = function() return 5000 - 4 end, figure = "+30c", figureColor = GC.Kit.Tokens.color.profit,
      caption = "sure profit: a vendor pays 13c each", sentence = "Checked against the live auction house a moment ago.",
      maxQty = function() return 10 end,
    }
    for k, v in pairs(extra or {}) do ctx[k] = v end
    SI.Paint(d, ctx)
    return ctx
  end

  describe("a refusal", function()
    it("says the answer, the gap and the reason once", function()
      local d = panel()
      d.status:SetText(GC.SniperDecision.ReasonText("profit_below_minimum"))
      refusal(d)
      assert.equal("WON'T BUY · CHECKED 19m AGO", d.verdictLabel:GetText())
      assert.equal(GC.Util.FormatMoney(670) .. " too pricey", d.verdictAmount:GetText())
      assert.equal(GC.DealCard.RefusedHero(1520, 850, 1700, "market").sentence, d.verdictHead:GetText())
      assert.is_false(d.verdictAmountNote:IsShown())
      assert.is_false(d.heroText:IsShown())
      -- The status line under it does not say it again.
      assert.equal("", d.status:GetText())
      assert.is_true(d.quietReasons[GC.SniperDecision.ReasonText("profit_below_minimum")])
      assert.equal("COMMODITY · 412 LISTED", d.kindText:GetText())
    end)

    it("draws the cheapest listings with the limit line over the first, none under it", function()
      local d = panel()
      refusal(d)
      local rows = d.ladderBlock.rows
      assert.equal(GC.Util.FormatMoney(1520), rows[1].price:GetText())
      assert.equal("×300", rows[2].qty:GetText())
      assert.is_true(rows[3].price:IsShown())
      assert.is_false(rows[4].price:IsShown())
      assert.equal("your limit " .. GC.Util.FormatMoney(850) .. " · nothing under it", d.ladderBlock.lineLabel:GetText())
      assert.is_true(d.ladderBlock.lineLabel:IsShown())
      assert.is_true(d.inspect.ladderH > 0)
    end)

    it("shows market, listed and sales per day, unknown when unmeasured", function()
      local d = panel()
      refusal(d)
      local tiles = d.tilesBlock.tiles
      assert.same({ "MARKET", "LISTED", "SELLS PER DAY" },
        { tiles[1].label:GetText(), tiles[2].label:GetText(), tiles[3].label:GetText() })
      assert.equal(GC.Util.FormatMoney(1700), tiles[1].value:GetText())
      assert.equal("412", tiles[2].value:GetText())
      assert.equal("unknown", tiles[3].value:GetText())
    end)

    it("offers WATCH under the limit, CHECK and HIDE ITEM, and no quantity or Cancel", function()
      local d = panel()
      refusal(d)
      assert.is_true(d.watchBtn:IsShown())
      assert.equal("WATCH FOR UNDER " .. GC.Util.FormatMoney(850), d.watchBtn.label)
      assert.is_true(d.primaryBtn:IsShown()) -- the panel's own button, as CHECK
      assert.is_true(d.hideBtn:IsShown())
      assert.equal("HIDE ITEM", d.hideBtn.label)
      assert.is_false(d.cancelBtn:IsShown())
      assert.is_false(d.qtyMinus:IsShown())
      W.state(d.watchBtn).scripts.OnClick(d.watchBtn)
      W.state(d.hideBtn).scripts.OnClick(d.hideBtn)
      assert.same({ "watch", "hide" }, acted)
    end)

    it("says STOP WATCHING for a watched item and SHOW THIS ITEM AGAIN for a hidden one", function()
      local d = panel()
      refusal(d, { isPinned = function() return true end, isHidden = function() return true end })
      assert.equal("STOP WATCHING", d.watchBtn.label)
      assert.equal("SHOW THIS ITEM AGAIN", d.hideBtn.label)
    end)

    it("keeps Cancel and the purchase's own button while a purchase is open on the server", function()
      local d = panel()
      d.row = { purchaseStage = "confirm" }
      refusal(d)
      assert.is_true(d.cancelBtn:IsShown())
      assert.is_true(d.primaryBtn:IsShown())
      assert.is_false(d.watchBtn:IsShown())
    end)

    it("says Checking... while the live check is on its way, and no age before any check", function()
      local d = panel()
      refusal(d, { checkedAt = function() return nil end })
      assert.equal("WON'T BUY", d.verdictLabel:GetText())
      SI.Pending(d)
      assert.equal("Checking...", d.verdictLabel:GetText())
      assert.is_false(d.verdictAmount:IsShown())
      refusal(d) -- the answer
      assert.equal("WON'T BUY · CHECKED 19m AGO", d.verdictLabel:GetText())
    end)

    -- Owner, 2026-12-01: the panel opened as a refusal (WATCH, the market tiles) and jumped to the
    -- stepper and BUY half a second later, when the check came back SAFE.
    it("lays a row the board offers out as its buy while the check is on its way", function()
      local d = panel()
      d.row = { purchaseStage = "requerying" }
      refusal(d, { cv = { tone = "refuse" }, checkedAt = function() return nil end, levels = false,
        deal = { itemID = 7, forever = "vendor", isCommodity = true, avail = 118, refUnit = 321 },
        board = { quantity = 60, entryTotal = 19200, refUnit = 321, stressProfit = 60, ceiling = 320 } })
      SI.Pending(d)
      assert.equal("Checking...", d.verdictLabel:GetText())
      assert.is_true(d.verdictAmount:IsShown())
      assert.equal("+60c", d.verdictAmount:GetText())
      local tiles = d.tilesBlock.tiles
      assert.same({ "YOU PAY", "VENDOR PAYS" }, { tiles[1].label:GetText(), tiles[2].label:GetText() })
      assert.is_true(d.primaryBtn:IsShown())
      assert.is_false(d.watchBtn:IsShown())
      assert.is_true(d.qtyBox:IsShown())
      assert.equal("HIDE THIS ITEM", d.hideBtn.label)
      -- Nothing to pick while the check runs: a click on a listing sets no amount.
      W.state(d.ladderBlock.rows[1].hit).scripts.OnClick(d.ladderBlock.rows[1].hit)
      assert.same({}, acted)
    end)

    it("keeps a refusal's layout for a row the board's last check refused", function()
      local d = panel()
      refusal(d, { checkedAt = function() return nil end })
      SI.Pending(d)
      assert.is_true(d.watchBtn:IsShown())
      assert.is_false(d.verdictAmount:IsShown())
    end)

    it("keeps the panel's own button in one place whatever the verdict", function()
      local d = panel()
      refusal(d)
      local refusedAt = { W.state(d.primaryBtn).points[1][5], d.primaryBtn:GetWidth() }
      local watchAt = W.state(d.watchBtn).points[1][5]
      buy(d)
      assert.same(refusedAt, { W.state(d.primaryBtn).points[1][5], d.primaryBtn:GetWidth() })
      assert.is_true(watchAt > refusedAt[1]) -- WATCH sits above it, where the stepper goes on a buy
    end)

    it("keeps the reason as the sentence when there is no limit to measure by", function()
      local d = panel()
      refusal(d, { decision = { reasons = { "source_stale" } }, deal = { itemID = 9, isCommodity = true },
        levels = false, sentence = GC.SniperDecision.ReasonText("source_stale"), figure = false })
      assert.equal(GC.SniperDecision.ReasonText("source_stale"), d.verdictHead:GetText())
      assert.is_false(d.verdictAmount:IsShown())
      assert.is_nil(d.inspect.ladderH) -- no book: no ladder
      assert.equal("WATCH THIS ITEM", d.watchBtn.label)
    end)
  end)

  describe("a buy", function()
    it("says SAFE with the check's age, the profit, and what it is measured against", function()
      local d = panel()
      buy(d)
      assert.equal("SAFE · CHECKED LIVE 4s AGO", d.verdictLabel:GetText())
      assert.equal("+30c", d.verdictAmount:GetText())
      assert.equal("sure profit: a vendor pays 13c each", d.verdictHead:GetText())
      assert.is_nil(d.quietReasons)
    end)

    it("shows what you pay, what the vendor pays and the return", function()
      local d = panel()
      buy(d)
      local tiles = d.tilesBlock.tiles
      assert.same({ "YOU PAY", "VENDOR PAYS", "RETURN" },
        { tiles[1].label:GetText(), tiles[2].label:GetText(), tiles[3].label:GetText() })
      -- The figure centred under its label, in three tiles and in four (the smaller face).
      assert.equal("CENTER", W.state(tiles[1].value).justifyH)
      assert.equal("CENTER", W.state(tiles[1].small).justifyH)
      assert.equal("+30%", tiles[3].value:GetText())
    end)

    it("draws the levels under the limit and the line after them", function()
      local d = panel()
      buy(d)
      assert.equal("your limit " .. GC.Util.FormatMoney(12), d.ladderBlock.lineLabel:GetText())
      assert.is_false(d.ladderBlock.rows[3].price:IsShown())
    end)

    it("offers the quantity stepper, BUY and HIDE THIS ITEM", function()
      local d = panel()
      d.row = { purchaseStage = "ready" }
      buy(d)
      assert.is_true(d.primaryBtn:IsShown())
      assert.is_false(d.watchBtn:IsShown())
      assert.is_true(d.qtyMinus:IsShown())
      assert.is_true(d.qtyBox:IsShown())
      assert.equal(d, d.qtyBox:GetParent()) -- moved into the footer
      assert.equal("ALL 10", d.qtyAll.label)
      assert.equal("HIDE THIS ITEM", d.hideBtn.label)
      assert.is_false(d.cancelBtn:IsShown())
      W.state(d.qtyPlus).scripts.OnClick(d.qtyPlus)
      W.state(d.qtyAll).scripts.OnClick(d.qtyAll)
      assert.same({ "step 1", "all" }, acted)

      d.row.purchaseStage = "buying" -- the click went out: Cancel comes back at once
      SI.Refresh(d)
      assert.is_true(d.cancelBtn:IsShown())
    end)

    it("sets the amount to every unit up to the row clicked in the cheapest listings", function()
      local d = panel()
      d.row = { purchaseStage = "ready" }
      buy(d)
      SI.Refresh(d, true)
      local rows = d.ladderBlock.rows
      W.state(rows[2].hit).scripts.OnClick(rows[2].hit)
      W.state(rows[1].hit).scripts.OnClick(rows[1].hit)
      assert.same({ "through 14", "through 10" }, acted)
      assert.is_false(rows[3].hit:IsShown())         -- no third level in this book
      -- The amount cannot be set (the stepper dark: a purchase under way): the click does nothing.
      d.qtyPlus:Disable()
      W.state(rows[2].hit).scripts.OnClick(rows[2].hit)
      assert.same({ "through 14", "through 10" }, acted)
    end)

    it("offers no stepper for a single realm lot", function()
      local d = panel()
      buy(d, { deal = { itemID = 8, isCommodity = false }, levels = false }) -- a realm lot has no book
      assert.is_false(d.qtyMinus:IsShown())
      assert.equal("ITEM", d.kindText:GetText())
    end)

    it("keeps counting the check's age", function()
      local d = panel()
      buy(d)
      now = now + 120
      SI.Refresh(d)
      assert.equal("SAFE · CHECKED LIVE 2m AGO", d.verdictLabel:GetText())
    end)
  end)

  -- 0.42.0: "Buy anyway" (Core/BuyOverLimit.lua). Past the player's limits the hero says what is
  -- past them in the theme's amber, under the player's call rather than a verdict; a pane the
  -- wallet share alone refused offers the amount where WATCH was.
  describe("past the player's limits", function()
    local function over(extra)
      return GC.BuyOverLimit.Mark({ reasons = {}, ceiling = 12, refUnit = 13, entryTotal = 165, quantity = 12,
        stressProfit = 1 }, extra or { quantity = 12, under = 10, levels = { { unitPrice = 10, quantity = 10 },
        { unitPrice = 15, quantity = 4 } }, gold = 1000, budget = 100, share = 0.1 })
    end

    it("says what is past them, in amber, as the player's call", function()
      local d = panel()
      local decision = over()
      buy(d, { decision = decision })
      assert.equal("YOUR CALL", d.verdictLabel:GetText())
      assert.equal(GC.BuyOverLimit.Text(decision.over), d.verdictHead:GetText())
      assert.equal("2 past your limit, the dearest at " .. GC.Util.FormatMoney(15)
        .. ". This buy spends 17% of your gold. Your Max wallet per buy % is 10%.", d.verdictHead:GetText())
      local warn = GC.Kit.Tokens.color.warn
      assert.same({ warn[1], warn[2], warn[3], 1 }, W.state(d.verdictHead).color)
    end)

    it("waits for a lot's first click before it warns", function()
      local d = panel()
      local decision = over({ quantity = 1, under = 1, gold = 1000, budget = 100, share = 0.1, lot = true })
      buy(d, { decision = decision, deal = { itemID = 8, isCommodity = false }, levels = false })
      assert.equal("sure profit: a vendor pays 13c each", d.verdictHead:GetText())
      GC.BuyOverLimit.FirstClick(decision)
      buy(d, { decision = decision, deal = { itemID = 8, isCommodity = false }, levels = false })
      assert.equal("This buy spends 17% of your gold. Your Max wallet per buy % is 10%.", d.verdictHead:GetText())
      assert.equal("YOUR CALL", d.verdictLabel:GetText())
    end)

    it("offers the amount, not WATCH, on a pane only the wallet share refused", function()
      local d = panel()
      d.row = { purchaseStage = "check" }
      refusal(d, { cv = { tone = "gold" }, raise = function() return true end })
      assert.is_false(d.watchBtn:IsShown())
      assert.is_true(d.qtyPlus:IsShown())
      assert.is_true(d.qtyBox:IsShown())
      assert.is_true(d.primaryBtn:IsShown())
      refusal(d, { cv = { tone = "gold" }, raise = function() return false end })
      assert.is_true(d.watchBtn:IsShown())
      assert.is_false(d.qtyPlus:IsShown())
    end)
  end)
  -- WoW: Forever's buy window (owner, 01.12): the owner's Raider Shortsword of Power on EU5 Realm 7
  -- PvE Horde, a 168-hour tape. The payload's figures come through GC.Data as Core/Data.lua hands
  -- them over; outside Forever ForeverSales answers nil, as it does on retail.
  describe("WoW: Forever's buy window", function()
    local saved, forever
    local SWORD = 15210

    before_each(function()
      forever = true
      saved = { _G.C_Item, _G.INVTYPE_WEAPON }
      _G.INVTYPE_WEAPON = "One-Hand"
      _G.C_Item = { GetItemInfo = function(id)
        if id ~= SWORD then return nil end
        return "Raider Shortsword", "|Hitem:15210|h", 2, 16, 11, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPON",
          135321, 825, 2, 7
      end }
      GC.Data = {
        ForeverSales = function(itemID)
          if not forever then return nil end
          if itemID == SWORD then
            return { units = 1090, sales = 1090, median = 900, p25 = 823, perDay = 1090 * 24 / 168, hours = 168 }
          end
          return { units = 336, sales = 120, median = 40, p25 = 30, perDay = 48, hours = 168 }
        end,
        ForeverVersionSales = function(itemID, version)
          if not forever or itemID ~= SWORD then return nil end
          if version ~= "12733" then return { units = 0, sales = 0, perDay = 0, hours = 168 } end
          return { units = 55, sales = 55, median = 4299, p25 = 3365, perDay = 55 * 24 / 168, hours = 168 }
        end,
        ForeverSellChance = function() return forever and 44 or nil end,
        ForeverValueFor = function() return forever and { currentQty = 52 } or nil end,
      }
      GC.ForeverValue = { VendorUnit = function(itemID) return itemID == SWORD and 825 or nil end }
      GC.Sniper = { _DealVersion = function(deal)
        return deal.version == "12733" and "Raider Shortsword of Power" or nil
      end }
    end)

    after_each(function()
      _G.C_Item, _G.INVTYPE_WEAPON = saved[1], saved[2]
    end)

    local function swordDeal()
      return { itemID = SWORD, forever = "market", isCommodity = false, avail = 1, version = "12733", unitPrice = 823,
        qty = 1, refUnit = 4299, refSource = "sold", item = true }
    end

    -- The check's answer: SAFE, one lot at 8s23c against its version's 42s99c.
    local function answer(d, extra)
      local ctx = {
        cv = { tone = "market" },
        decision = { reasons = {}, ceiling = 3869, refUnit = 4299, entryTotal = 823, quantity = 1, stressProfit = 2687,
          entryUnitDisplay = 823 },
        deal = swordDeal(), market = {}, levels = { { unitPrice = 823, quantity = 1 } },
        checkedAt = function() return now - 4 end, figure = "+" .. GC.Util.FormatMoney(2687),
        figureColor = GC.Kit.Tokens.color.profit, caption = "",
        sentence = "Checked against the live auction house a moment ago.",
      }
      for k, v in pairs(extra or {}) do ctx[k] = v end
      SI.Paint(d, ctx)
      return ctx
    end

    -- The board's buy while the check runs (GC.Sniper._BoardBuy), then SI.Pending.
    local function pending(d)
      SI.Paint(d, { cv = { tone = "refuse" }, decision = {}, deal = swordDeal(), market = {}, levels = false,
        checkedAt = function() return nil end,
        board = { quantity = 1, entryTotal = 823, refUnit = 4299, stressProfit = 2687, ceiling = 3869 } })
      SI.Pending(d)
    end

    it("heads a piece of gear with its kind, item level and the level it requires", function()
      local d = panel()
      answer(d)
      assert.equal("ONE-HANDED SWORDS · ITEM LEVEL 16 · REQUIRES 11", d.kindText:GetText())
    end)

    it("says what any shortsword and this version sold for, and not again that it was checked", function()
      local d = panel()
      answer(d)
      local M = GC.Util.FormatMoney
      assert.equal(("Priced like any Raider Shortsword (%s in the middle this week). This version sold 55 times, "
        .. "half of them for more than %s."):format(M(900), M(4299)), d.verdictHead:GetText())
      assert.equal("SAFE · CHECKED LIVE 4s AGO", d.verdictLabel:GetText())
    end)

    it("draws SOLD THIS WEEK: the version, the bar and its three figures", function()
      local d = panel()
      answer(d)
      local b, M = d.weekBlock, GC.Util.FormatMoney
      assert.is_true(d.inspect.weekH > 0)
      assert.equal("SOLD THIS WEEK", b.title:GetText())
      assert.is_true(b.tag:IsShown())
      assert.equal("of Power", b.tagText:GetText())
      assert.equal(("YOU PAY %s"):format(M(823)), b.payLabel:GetText())
      assert.equal(("half sold from %s to %s"):format(M(3365), M(4299)), b.rangeLabel:GetText())
      assert.equal(("any shortsword, middle %s"):format(M(900)), b.wholeLabel:GetText())
      for _, part in ipairs({ b.track, b.range, b.dot, b.tick }) do assert.is_true(part:IsShown()) end
      assert.same({ "55", "~8", "44%" }, { b.stats[1].value:GetText(), b.stats[2].value:GetText(),
        b.stats[3].value:GetText() })
      assert.same({ "sold in 7 days", "a day", "of listings sell" }, { b.stats[1].label:GetText(),
        b.stats[2].label:GetText(), b.stats[3].label:GetText() })
    end)

    it("keeps every label on the bar inside the block", function()
      local d = panel()
      answer(d)
      local inner = 320 - 2 - 2 * GC.Theme.pad.m
      for _, fs in ipairs({ d.weekBlock.payLabel, d.weekBlock.rangeLabel, d.weekBlock.wholeLabel }) do
        local x = W.state(fs).points[1][4]
        assert.is_true(x >= GC.Theme.pad.m, fs:GetText())
        assert.is_true(x + fs:GetStringWidth() <= GC.Theme.pad.m + inner + 1, fs:GetText())
      end
    end)

    it("shows four tiles, what a vendor pays in green", function()
      local d = panel()
      answer(d)
      local tiles = d.tilesBlock.tiles
      assert.same({ "YOU PAY", "AH VALUE", "VENDOR PAYS", "RETURN" }, { tiles[1].label:GetText(),
        tiles[2].label:GetText(), tiles[3].label:GetText(), tiles[4].label:GetText() })
      -- Four tiles draw their figure smaller, never cut.
      assert.equal(GC.Util.FormatMoney(825), tiles[3].small:GetText())
      assert.is_false(tiles[3].value:IsShown())
      local green = GC.Kit.Tokens.color.profit
      assert.same({ green[1], green[2], green[3], 1 }, W.state(tiles[3].small).color)
    end)

    it("says how many of the version and of every version are up", function()
      local d = panel()
      answer(d)
      local lines = d.upBlock.lines
      assert.equal("ON THE AUCTION HOUSE NOW", d.upBlock.title:GetText())
      assert.equal("One of Power up, this one: after you buy, none is listed.", lines[1].text:GetText())
      assert.equal("Raider Shortsword, every version: 52 up.", lines[2].text:GetText())
      assert.is_true(d.inspect.upH > 0)
      assert.is_true(d.inspect.upLine2H > 0)
    end)

    it("keeps a commodity's requote banner slot free of the blocks", function()
      local d = panel()
      d.headerH, d.footerH = 52, 114
      d.banner:SetHeight(46)
      buy(d, { deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 } })
      local ins = d.inspect
      local need = 52 + ins.heroH + ins.ladderH + ins.weekH + ins.tilesH + 32 + 114
      d:SetHeight(need + 4 + 46)
      assert.is_true(SI.Stack(d)[2].on)
      d:SetHeight(need + 4 + 45) -- SOLD THIS WEEK would run under the banner
      assert.is_false(SI.Stack(d)[2].on)
    end)

    it("stacks the blocks in order and drops the second line, then the block, on a short panel", function()
      local d = panel()
      d.headerH, d.footerH = 52, 114
      answer(d)
      local ins = d.inspect
      local fixed = 52 + ins.heroH + ins.tilesH + 32 + 114 + (ins.ladderH or 0)
      local function stack(h)
        d:SetHeight(h)
        local out = {}
        for _, part in ipairs(SI.Stack(d)) do out[#out + 1] = part end
        return out
      end
      local full = stack(fixed + ins.weekH + ins.upH + ins.upLine2H)
      assert.same({ d.ladderBlock, d.weekBlock, d.tilesBlock, d.upBlock },
        { full[1].block, full[2].block, full[3].block, full[4].block })
      assert.is_true(full[2].on and full[4].on)
      assert.equal(ins.upH + ins.upLine2H, full[4].height)
      assert.is_true(d.upBlock.lines[2].text:IsShown())

      local one = stack(fixed + ins.weekH + ins.upH)
      assert.equal(ins.upH, one[4].height)
      assert.is_false(d.upBlock.lines[2].text:IsShown())

      local none = stack(fixed + ins.weekH + ins.upH - 1)
      assert.is_false(none[4].on)
      assert.is_true(none[2].on)
    end)

    it("lays the blocks out while the check runs, and the answer moves none of them", function()
      local d = panel()
      pending(d)
      assert.equal("Checking...", d.verdictLabel:GetText())
      local before = {}
      for _, key in ipairs({ "heroH", "weekH", "tilesH", "upH", "upLine2H" }) do
        before[key] = d.inspect[key]
        assert.is_number(before[key], key)
      end
      local sentence = d.verdictHead:GetText()
      answer(d, { levels = false })
      for key, h in pairs(before) do assert.equal(h, d.inspect[key], key) end
      assert.equal(sentence, d.verdictHead:GetText())
    end)

    it("draws SOLD THIS WEEK for a commodity under its cheapest listings, by the whole item", function()
      local d = panel()
      buy(d, { deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 } })
      assert.is_true(d.inspect.weekH > 0)
      assert.is_true(d.inspect.ladderH > 0)
      assert.is_false(d.weekBlock.tag:IsShown())
      assert.is_false(d.weekBlock.tick:IsShown())
      assert.is_nil(d.inspect.upH) -- the cheapest listings say what is up
      assert.equal("COMMODITY · 40 LISTED", d.kindText:GetText())
    end)

    it("says what is up for a lot under a day of tape, with no SOLD THIS WEEK", function()
      forever = false -- ForeverSales answers nil under a day of tape
      local d = panel()
      answer(d)
      assert.is_nil(d.inspect.weekH)
      assert.equal("One of Power up, this one: after you buy, none is listed.", d.upBlock.lines[1].text:GetText())
      assert.equal(135321, W.state(d.upBlock.lines[1].icon).file)
      assert.equal(0, d.inspect.upLine2H) -- no count of every version to say
    end)

    it("draws none of it without Forever's figures, as on retail", function()
      forever = false
      local d = panel()
      answer(d, { deal = { itemID = SWORD, isCommodity = false, avail = 1, unitPrice = 823, qty = 1, refUnit = 4299 },
        cv = { tone = "clear" }, sentence = "Checked against the live order book a moment ago." })
      assert.is_nil(d.inspect.weekH)
      assert.is_nil(d.inspect.upH)
      assert.equal("ITEM · 1 LISTED", d.kindText:GetText())
      assert.equal("Checked against the live order book a moment ago.", d.verdictHead:GetText())
      assert.is_false(d.tilesBlock.tiles[4]:IsShown())
      for _, part in ipairs(SI.Stack(d)) do
        if part.block == d.weekBlock or part.block == d.upBlock then assert.is_false(part.on) end
      end
    end)
  end)
end)
