local helper = require("spec.spec_helper")

-- How a lot the Check found stands against the player's own "Max gold per buy" and "Min discount %"
-- (GC.Sniper._LotArm, which the buy window and WoW: Forever's BUY in the list both read). A YOUR
-- PRICE or Forever ceiling lot has the gold cap in its per-buy limits; any other lot (retail's,
-- checked against its region price) is held to both filters here.
describe("a lot against the player's DEALS filters", function()
  local GC

  before_each(function()
    _G.GetTime = function() return 100 end
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.C_AuctionHouse = { IsThrottledMessageSystemReady = function() return true end,
      MakeItemKey = function(itemID) return { itemID = itemID } end }
    GC = {
      Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 }, tier = { WATCH = { 1, 1, 1 } },
        color = { green = { 0, 1, 0 }, red = { 1, 0, 0 }, fgDim = { 0.5, 0.5, 0.5 },
          fgMuted = { 0.72, 0.71, 0.69 }, fg = { 0.92, 0.91, 0.89 } } },
      AutoScan = { New = function() return { Input = function() end, State = function() return "OFF" end,
        PauseReasons = function() return {} end, Tick = function() end } end },
      Data = { GetItemValue = function() return nil end, GetWatchlist = function() return {} end },
      Scanner = { New = function() return {} end },
      Sell = { Refresh = function() end, Reset = function() end, Hide = function() end, Show = function() end },
      FullScan = {},
      WatchSet = { Observe = function() end, Select = function() return {} end },
      SettingsUI = { IsShown = function() return false end },
      Print = function() end,
      db = { settings = { sniper = { maxCapitalShare = 0.05, maxDailyDemandShare = 0.02, maxQuantity = 200,
        minimumProfitCopper = 50000, minimumRoi = 0.10 } } },
    }
    for _, file in ipairs({ "Core/Util.lua", "Core/Book.lua", "Core/SniperDecision.lua", "Core/BookPass.lua",
      "Core/DrillQueue.lua", "Core/KeyPoll.lua", "Core/Caps.lua", "Core/BuyOverLimit.lua", "UI/SniperFrame.lua" }) do
      helper.loadModule(file, GC)
    end
  end)

  after_each(function() _G.GetTime, _G.C_Timer, _G.C_AuctionHouse = nil, nil, nil end)

  local function set(over)
    for k, v in pairs(over) do GC.db.settings.sniper[k] = v end
  end

  -- A retail lot of one at 3g, checked against a 10g region price: 70% under it.
  local deal = { itemID = 7, mv = 100000 }
  local function lot(over)
    local decision = { status = "WATCH", candidate = { auctionID = 1, buyout = 30000, quantity = 1 } }
    for k, v in pairs(over or {}) do decision[k] = v end
    return decision
  end

  it("leaves a lot alone while both are off", function()
    assert.is_nil(GC.Sniper._LotArm(deal, lot(), 10000000).refuse)
  end)

  it("refuses a lot not as far under its region price as Min discount %", function()
    set({ minDiscountPct = 75 })
    assert.equal("discount", GC.Sniper._LotArm(deal, lot(), 10000000).refuse)
    set({ minDiscountPct = 70 })
    assert.is_nil(GC.Sniper._LotArm(deal, lot(), 10000000).refuse)
  end)

  it("holds a lot to Max gold per buy as a per-buy limit, and says that is the one", function()
    set({ maxBuyCopper = 20000 })
    local arm = GC.Sniper._LotArm(deal, lot(), 10000000)
    assert.equal("wallet", arm.refuse)
    assert.is_true(arm.capPast)
    assert.equal(20000, arm.limits.cap)
    set({ maxBuyCopper = 30000 })
    assert.is_nil(GC.Sniper._LotArm(deal, lot(), 10000000).refuse)
  end)

  it("holds a YOUR PRICE lot to it through its own limits, and never to the discount", function()
    set({ maxBuyCopper = 20000, minDiscountPct = 99 })
    local arm = GC.Sniper._LotArm(deal, lot({ cap = true }), 10000000)
    assert.equal("wallet", arm.refuse)
    assert.is_true(arm.capPast)
    set({ maxBuyCopper = 0 })
    assert.is_nil(GC.Sniper._LotArm(deal, lot({ cap = true }), 10000000).refuse)
  end)

  it("still says first that the character cannot pay for it", function()
    set({ maxBuyCopper = 20000 })
    assert.equal("gold", GC.Sniper._LotArm(deal, lot(), 10000).refuse)
  end)
end)
