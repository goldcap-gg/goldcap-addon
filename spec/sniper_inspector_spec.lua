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
      refusal(d, { deal = { itemID = 7, isCommodity = true, avail = 412, refUnit = 1700 } }) -- retail's tiles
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
      -- WoW: Forever's receipt, laid out as the buy from the board's figures.
      local rows = d.receiptBlock.rows
      assert.same({ "You pay", "A vendor pays" }, { rows[1].label:GetText(), rows[2].label:GetText() })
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
      buy(d, { deal = { itemID = 8, isCommodity = true, avail = 40 } }) -- retail: the sentence says it
      assert.equal("SAFE · CHECKED LIVE 4s AGO", d.verdictLabel:GetText())
      assert.equal("+30c", d.verdictAmount:GetText())
      assert.equal("sure profit: a vendor pays 13c each", d.verdictHead:GetText())
      assert.is_nil(d.quietReasons)
      -- WoW: Forever: the receipt says what a vendor pays, so the sentence is left out.
      buy(d)
      assert.equal("", d.verdictHead:GetText())
    end)

    it("shows what you pay, the AH value and the return", function()
      local d = panel()
      buy(d, { deal = { itemID = 8, isCommodity = true, avail = 40 } }) -- retail's tiles
      local tiles = d.tilesBlock.tiles
      assert.same({ "YOU PAY", "AH VALUE", "RETURN" },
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

    -- The receipt's rows top down: { title or label, value, sub } as shown.
    local function receipt(d)
      local out = {}
      for _, part in ipairs(d.receiptBlock.parts or {}) do
        if part.title then
          if part.title:IsShown() then out[#out + 1] = { part.title:GetText() } end
        elseif part.row.label:IsShown() then
          local sub = part.row.sub:IsShown() and part.row.sub:GetText() or nil
          out[#out + 1] = { part.row.label:GetText(), part.row.value:GetText(), sub }
        end
      end
      return out
    end

    it("heads a piece of gear with its kind, item level and the level it requires, in plain letters", function()
      local d = panel()
      answer(d)
      assert.equal("One-Handed Swords · item level 16 · requires 11", d.kindText:GetText())
    end)

    it("says the profit in the game's coins with the return beside it, and no sentence the receipt says", function()
      local d = panel()
      local ctx = answer(d, { cv = { tone = "market", hero = { kind = "gold", copper = 2687 } } })
      -- A market buy's figure is its target, sold at the AH value (Core/DealCard.lua's Targets).
      assert.equal("~+" .. GC.Util.Money(ctx.targets.upside), d.verdictAmount:GetText())
      answer(d, { cv = { tone = "vendor", hero = { kind = "gold", copper = 2687 } }, deal = { itemID = SWORD,
        forever = "vendor", isCommodity = false, avail = 1, unitPrice = 823, qty = 1, refUnit = 4299 } })
      assert.equal("+" .. GC.Util.Money(2687), d.verdictAmount:GetText())
      ctx = answer(d, { cv = { tone = "market", hero = { kind = "gold", copper = 2687 } } })
      assert.equal("", d.verdictHead:GetText())
      assert.equal("SAFE · CHECKED LIVE 4s AGO", d.verdictLabel:GetText())
      assert.is_true(d.returnValue:IsShown())
      -- The return is the figure's: what the target makes on what the lot costs.
      assert.equal(("+%d%%"):format(math.floor(ctx.targets.upside / 823 * 100 + 0.5)), d.returnValue:GetText())
      assert.equal("RETURN", d.returnLabel:GetText())
    end)

    it("draws the receipt: every figure once, a row each, and no tiles", function()
      local d = panel()
      answer(d)
      local M = GC.Util.Money
      assert.same({
        { "THE PRICE" },
        { "You pay", M(823) },
        { "This version sells for", M(4299), "half of its 55 sales this week went higher" },
        { "Raider Shortsword (any)", M(900), "every version, middle of the week" },
        { "A vendor pays", M(825), "if it does not sell" },
        { "HOW IT SELLS" },
        { "Sold this week", "55", GC.DealWeek.PerDayText(55 * 24 / 168) },
        { "Listings that sell", "44%" },
        { "Listed now", "1", "this is the only one · 52 listed across all versions" },
      }, receipt(d))
      -- The item's own icon, dimmed for any version; what a vendor pays over the lot, in green.
      local rows = d.receiptBlock.rows
      assert.equal(135321, W.state(rows[2].icon).file)
      assert.equal(0.55, W.state(rows[3].icon).alpha)
      local green = GC.Kit.Tokens.color.profit
      assert.same({ green[1], green[2], green[3], 1 }, W.state(rows[4].value).color)
      for _, part in ipairs(SI.Stack(d)) do
        if part.block == d.tilesBlock then assert.is_false(part.on) end
      end
    end)

    it("keeps a commodity's requote banner slot free of the receipt", function()
      local d = panel()
      d.headerH, d.footerH = 52, 114
      d.banner:SetHeight(46)
      buy(d, { deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 } })
      local ins = d.inspect
      local need = 52 + ins.heroH + ins.ladderH + ins.receiptH + 32 + 114
      d:SetHeight(need + 4 + 46)
      assert.equal(ins.receiptH, SI.Stack(d)[3].height)
      d:SetHeight(need + 4 + 45) -- the last row would run under the banner
      assert.is_true(SI.Stack(d)[3].height < ins.receiptH)
    end)

    it("leaves the last rows out on a short panel, never a title alone", function()
      local d = panel()
      d.headerH, d.footerH = 52, 114
      answer(d)
      local ins = d.inspect
      local fixed = 52 + ins.heroH + 32 + 114 + (ins.ladderH or 0)
      local function stack(h)
        d:SetHeight(h)
        return SI.Stack(d)
      end
      local full = stack(fixed + ins.receiptH)
      assert.same({ d.ladderBlock, d.tilesBlock, d.receiptBlock }, { full[1].block, full[2].block, full[3].block })
      assert.equal(ins.receiptH, full[3].height)
      assert.equal(9, #receipt(d))

      stack(fixed + ins.receiptH - 1)
      local short = receipt(d)
      assert.equal(8, #short)
      assert.equal("Listings that sell", short[#short][1])

      -- Room for the price section and the next title only: the title goes too.
      local parts = d.receiptBlock.parts
      stack(fixed + parts[6].bottom + GC.Theme.pad.s)
      local last = receipt(d)
      assert.equal("A vendor pays", last[#last][1])

      assert.is_false(stack(fixed + 10)[3].on)
    end)

    it("lays the receipt out while the check runs, and the answer moves none of it", function()
      local d = panel()
      pending(d)
      assert.equal("Checking...", d.verdictLabel:GetText())
      local before = {}
      for _, key in ipairs({ "heroH", "receiptH" }) do
        before[key] = d.inspect[key]
        assert.is_number(before[key], key)
      end
      local rows = receipt(d)
      answer(d, { levels = false })
      for key, h in pairs(before) do assert.equal(h, d.inspect[key], key) end
      assert.same(rows, receipt(d))
    end)

    it("takes the return from WoW: Forever's own figure, and says it in coins", function()
      local d = panel()
      answer(d, { cv = { tone = "vendor", hero = { kind = "forever", copper = 2687 } }, deal = { itemID = SWORD,
        forever = "vendor", isCommodity = false, avail = 1, unitPrice = 823, qty = 1, refUnit = 4299 } })
      assert.equal("+" .. GC.Util.Money(2687), d.verdictAmount:GetText())
      assert.is_true(d.returnValue:IsShown())
      assert.equal("+326%", d.returnValue:GetText())
    end)

    it("clears the line under a row the last item's receipt left there", function()
      local d = panel()
      answer(d) -- the sword: its second row says what its sales were
      buy(d, { deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 } })
      SI.Stack(d)
      for _, line in ipairs(receipt(d)) do
        if line[1] == "A vendor pays" then assert.is_nil(line[3]) end
      end
      assert.equal("", d.receiptBlock.rows[2].sub:GetText())
    end)

    it("draws a commodity's receipt under its cheapest listings, by the whole item", function()
      local d = panel()
      buy(d, { deal = { itemID = 8, forever = "vendor", isCommodity = true, avail = 40 } })
      assert.is_true(d.inspect.ladderH > 0)
      local M = GC.Util.Money
      assert.same({
        { "THE PRICE" },
        { "You pay", M(100), "10 units" },
        { "A vendor pays", M(130) },
        { "HOW IT SELLS" },
        { "Sold this week", "120", GC.DealWeek.PerDayText(48) },
        { "Listings that sell", "44%" },
      }, receipt(d))
      assert.equal("COMMODITY · 40 LISTED", d.kindText:GetText())
    end)

    it("says what is up for a lot under a day of tape, with no sales rows", function()
      forever = false -- ForeverSales answers nil under a day of tape
      local d = panel()
      answer(d)
      local M = GC.Util.Money
      assert.same({
        { "THE PRICE" },
        { "You pay", M(823) },
        { "This version sells for", M(4299) },
        { "A vendor pays", M(825), "if it does not sell" },
        { "HOW IT SELLS" },
        { "Listed now", "1", "this is the only one" },
      }, receipt(d))
    end)

    -- The last 7 days as a line (UI/ForeverWeek_Camelot.lua), under the receipt's rows.
    describe("with the item's last 7 days", function()
      local CLOTH = 8

      before_each(function()
        helper.loadModule("Core/ForeverWeek.lua", GC)
        helper.loadModule("UI/ForeverWeek_Camelot.lua", GC)
        GC.Data.ForeverWeek = function(itemID)
          if not forever or itemID ~= CLOTH then return nil end
          return { lastDay = 20806, prices = { 20, 18, nil, 16, 12, 10, 8 }, off = {} }
        end
      end)

      -- Ten units at 10c: a day has to reach 10.53c to return the lot.
      local function cloth(d, extra)
        local ctx = { deal = { itemID = CLOTH, forever = "vendor", isCommodity = true, avail = 40 } }
        for k, v in pairs(extra or {}) do ctx[k] = v end
        return buy(d, ctx)
      end

      -- The panel laid out `height` pixels high (none: as high as it needs), and the receipt's rows
      -- shown, the chart last.
      local function order(d, height)
        if height then d:SetHeight(height) end
        local stack = SI.Stack(d)
        local out = {}
        for _, line in ipairs(receipt(d)) do out[#out + 1] = line[1] end
        if d.weekChart:IsShown() then out[#out + 1] = "chart" end
        return out, stack[3].height
      end
      local ROWS = { "THE PRICE", "You pay", "A vendor pays", "HOW IT SELLS", "Sold this week", "Listings that sell" }
      local WITH_CHART = { "THE PRICE", "You pay", "A vendor pays", "HOW IT SELLS", "Sold this week",
        "Listings that sell", "chart" }

      it("draws a point a day on a line from zero, green where that day returns the lot", function()
        local d = panel()
        cloth(d)
        assert.same(WITH_CHART, order(d))
        local f, K = d.weekChart, GC.Kit.Tokens.color
        assert.equal("LAST 7 DAYS", f.title:GetText())
        assert.equal("down 60%", f.side:GetText())
        assert.same({ K.loss[1], K.loss[2], K.loss[3], 1 }, W.state(f.side).color)
        assert.is_false(f.dots[3]:IsShown())
        for i, tone in pairs({ [1] = K.profit, [5] = K.profit, [6] = K.loss, [7] = K.loss }) do
          assert.is_true(f.dots[i]:IsShown())
          assert.same({ tone[1], tone[2], tone[3], 1 }, W.state(f.dots[i]).color)
        end
        -- A day with no sale breaks the line on both sides of it.
        local shown = {}
        for i = 1, 6 do shown[i] = f.lines[i]:IsShown() end
        assert.same({ true, false, false, true, true, true }, shown)
        assert.equal("0", f.ticks[0]:GetText())
        assert.equal("13", f.days[1]:GetText())
        assert.equal("19", f.days[7]:GetText())
        assert.equal("10c", f.price:GetText())
        assert.equal("8c", f.labels[1]:GetText()) -- the newest day
        assert.equal("20c", f.labels[2]:GetText()) -- the dearest
      end)

      it("keeps every part inside the frame it says it takes", function()
        local d = panel()
        cloth(d)
        local f, WU = d.weekChart, GC.ForeverWeekUI
        local function inside(x, y, height, what)
          assert.is_true(x >= 0 and x <= 294 and y <= 0 and y >= -height, what)
        end
        for _, height in ipairs({ WU.MIN_H, WU.MIN_H + 7, WU.MAX_H }) do
          assert.is_true(WU.Paint(f, d.inspect.week, 294, height))
          assert.equal(height, f:GetHeight())
          for i = 1, 7 do
            if f.dots[i]:IsShown() then
              local _, _, _, x, y = f.dots[i]:GetPoint()
              inside(x, y, height, "point " .. i)
            end
            if i < 7 and f.lines[i]:IsShown() then
              local _, _, x1, y1 = f.lines[i]:GetStartPoint()
              local _, _, x2, y2 = f.lines[i]:GetEndPoint()
              inside(x1, y1, height, "line " .. i)
              inside(x2, y2, height, "line " .. i)
            end
          end
        end
      end)

      -- The client's tooltip face has no middle dot: GC.Util.ClientText puts a comma there.
      it("says a day's date and price under the cursor", function()
        local d = panel()
        cloth(d)
        SI.Stack(d)
        local tooltip = _G.GameTooltip
        _G.GameTooltip = CreateFrame("GameTooltip")
        local hits = d.weekChart.hits
        W.state(hits[1]).scripts.OnEnter(hits[1])
        assert.equal("13, sold for 20c", W.state(_G.GameTooltip).lines[1])
        W.state(hits[3]).scripts.OnEnter(hits[3])
        assert.equal("15, no sales", W.state(_G.GameTooltip).lines[1])
        W.state(hits[3]).scripts.OnLeave(hits[3])
        assert.is_false(_G.GameTooltip:IsShown())
        _G.GameTooltip = tooltip
      end)

      it("is up while the check runs, and the answer moves nothing", function()
        local d = panel()
        SI.Paint(d, { cv = { tone = "refuse" }, decision = {}, market = {}, levels = false,
          deal = { itemID = CLOTH, forever = "vendor", isCommodity = true, avail = 40, unitPrice = 10, qty = 10 },
          checkedAt = function() return nil end,
          board = { quantity = 10, entryTotal = 100, refUnit = 13, stressProfit = 30, ceiling = 12 } })
        SI.Pending(d)
        local rows, height = order(d)
        assert.equal("chart", rows[#rows])
        cloth(d)
        local after, same = order(d)
        assert.same(rows, after)
        assert.equal(height, same)
      end)

      -- A figure never gives way to the chart: it takes what the rows leave, and goes first.
      it("takes the room the rows leave, lower on a shorter panel, and goes before any of them", function()
        local d, WU = panel(), GC.ForeverWeekUI
        d.headerH, d.footerH = 52, 114
        cloth(d)
        local ins = d.inspect
        local rows = 52 + ins.heroH + 32 + 114 + ins.ladderH + 4 + (d.banner:GetHeight() or 0) + ins.receiptH
        local chart = GC.Theme.pad.xs
        assert.same(WITH_CHART, order(d, rows + chart + WU.MAX_H + 200))
        assert.equal(WU.MAX_H, d.weekChart:GetHeight())
        local shown, height = order(d, rows + chart + WU.MIN_H + 9)
        assert.same(WITH_CHART, shown)
        assert.equal(WU.MIN_H + 9, d.weekChart:GetHeight())
        assert.equal(ins.receiptH + chart + WU.MIN_H + 9, height)
        assert.same(WITH_CHART, order(d, rows + chart + WU.MIN_H))
        shown, height = order(d, rows + chart + WU.MIN_H - 1)
        assert.same(ROWS, shown)
        assert.equal(ins.receiptH, height)
        assert.same(ROWS, order(d, rows))
        shown = order(d, rows - 1)
        assert.equal("Sold this week", shown[#shown])
      end)

      it("leaves no chart of the last item behind, and draws none for one version of a piece", function()
        local d = panel()
        cloth(d)
        SI.Stack(d)
        assert.is_true(d.weekChart:IsShown())
        GC.Data.ForeverWeek = function() return { lastDay = 20806, prices = { 5, 5, 5, 5, 5, 5, 5 } } end
        answer(d) -- the sword "of Power"
        SI.Stack(d)
        assert.is_false(d.weekChart:IsShown())
      end)

      it("draws none without the week", function()
        GC.Data.ForeverWeek = function() return nil end
        local d = panel()
        cloth(d)
        assert.same(ROWS, order(d))
      end)
    end)

    it("draws none of it without Forever's figures, as on retail", function()
      forever = false
      local d = panel()
      answer(d, { deal = { itemID = SWORD, isCommodity = false, avail = 1, unitPrice = 823, qty = 1, refUnit = 4299 },
        cv = { tone = "clear", hero = { kind = "gold", copper = 2687 } },
        sentence = "Checked against the live order book a moment ago." })
      assert.is_nil(d.inspect.receiptH)
      assert.equal("ITEM · 1 LISTED", d.kindText:GetText())
      assert.equal("Checked against the live order book a moment ago.", d.verdictHead:GetText())
      assert.equal("+" .. GC.Util.FormatMoney(2687), d.verdictAmount:GetText()) -- retail's figure, as it was
      assert.is_false(d.returnValue:IsShown())
      assert.is_true(d.tilesBlock.tiles[3]:IsShown())
      for _, part in ipairs(SI.Stack(d)) do
        if part.block == d.receiptBlock then assert.is_false(part.on) end
      end
    end)
  end)
end)
