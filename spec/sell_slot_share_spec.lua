local helper = require("spec.spec_helper") -- luacheck: ignore helper
local W = require("spec.support.wow_frames")

-- The Sell tab on screen while a browse pass pages behind it. WoW: Forever's scan asks for a pass
-- after reading the full list (Core/ForeverScan.lua, through GC.Sniper.StartBrowsePass), and the
-- tab switch stops a pass only when Auto is off, so the pass goes on under the tab. Core/Init.lua
-- hands each readiness event to the Sniper's arbiter first and to the Sell tab after it: the pass
-- took every slot, and the pricing walk read the flag false behind each page (owner's Sell journal,
-- 2026-12-09: `yield not-ready` for twenty seconds while the scan was browsing).
--
-- Driven through the real addon: the whole GoldCap.toc, the event handler Core/Init.lua installs,
-- a real Sniper window and its real Sell rail button. The throttle is the client's: the flag drops
-- on every message sent and rises only with AUCTION_HOUSE_THROTTLED_SYSTEM_READY, so a message
-- sent after another in the same event is one the client would queue, and the fakes' usual
-- always-ready flag cannot hide a slot taken twice.
describe("Sell tab beside a browse pass, one throttled slot", function()
  -- Every frame the addon makes, on the shared API-shaped doubles (spec/support/wow_frames.lua).
  local made

  local ready, sent, now, pagesLeft, timers, tickers

  local function send(what)
    sent[#sent + 1] = what
    ready = false
  end

  -- The event to every frame registered for it, as the client raises it.
  local function fire(event, ...)
    local any = false
    for _, frame in ipairs(made) do
      if frame:IsEventRegistered(event) and frame:GetScript("OnEvent") then
        any = true
        frame:GetScript("OnEvent")(frame, event, ...)
      end
    end
    assert(any, "nothing registered " .. event)
  end

  local function click(button) button:GetScript("OnClick")(button, "LeftButton") end

  -- `toc`: the TOC file to load, GoldCap.toc (retail) when nil.
  local function load(toc)
    made, sent, ready, now, pagesLeft, timers, tickers = {}, {}, true, 1000, 100, {}, {}
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.CreateFrame = function(kind, name, parent, ...)
      local f = W.CreateFrame(kind, name, parent, ...)
      if name and name ~= "" then _G[name] = f end
      made[#made + 1] = f
      return f
    end
    _G.UISpecialFrames = {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.hooksecurefunc = function() end
    _G.GoldCapDB = nil
    _G.GetTime = function() return now end
    _G.time = function() return now end
    _G.PlaySound = function() end
    _G.SOUNDKIT = { MAP_PING = 3175, RAID_WARNING = 1 }
    _G.UnitName = function() return "Aiyana" end
    _G.GetRealmName = function() return "Dentarg" end
    _G.UnitFactionGroup = function() return "Horde" end
    _G.GetCVar = function(k) if k == "portal" then return "eu" end end
    _G.C_Timer = {
      After = function(delay, fn) timers[#timers + 1] = { at = now + delay, fn = fn } end,
      NewTicker = function(interval, fn)
        tickers[#tickers + 1] = { interval = interval, fn = fn }
        return { Cancel = function() end }
      end,
    }
    _G.GetBuildInfo = toc and toc:match("Camelot") and function() return "1.60.1", "71346", "Dec 1 2026", 16001 end
      or function() return "12.0.1", "64000", "Dec 1 2026", 120001 end
    _G.GetCoinTextureString = function(amount) return tostring(amount) .. "c" end
    _G.Enum = _G.Enum or {}
    _G.Enum.PlayerInteractionType = { Auctioneer = 21, Merchant = 5 }
    _G.Enum.AuctionHouseSortOrder = { Price = 0, Buyout = 4 }
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return ready end,
      SendBrowseQuery = function() send("query") end,
      RequestMoreBrowseResults = function() send("page") end,
      HasFullBrowseResults = function() return pagesLeft <= 0 end,
      GetBrowseResults = function() return {} end,
      MakeItemKey = function(itemID) return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end,
      GetItemKeyInfo = function() return { isCommodity = true } end,
      SendSearchQuery = function(key) send("search:" .. key.itemID) end,
      SearchForItemKeys = function() send("keys") end,
      QueryOwnedAuctions = function() send("owned") end,
      GetOwnedAuctions = function() return {} end,
      GetNumCommoditySearchResults = function() return 1 end,
      GetCommoditySearchResultInfo = function(_, index)
        if index ~= 1 then return nil end
        return { unitPrice = 5000, quantity = 20, numOwnerItems = 0, containsOwnerItem = false }
      end,
      HasFullCommoditySearchResults = function() return true end,
    }

    local GC = {}
    local file = assert(io.open(toc or "GoldCap/GoldCap.toc", "r"))
    for rawLine in file:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        local chunk = assert(loadfile("GoldCap/" .. line:gsub("\\", "/")))
        chunk("GoldCap", GC)
      end
    end
    file:close()
    fire("ADDON_LOADED", "GoldCap")
    fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Auctioneer)
    local frame = assert(_G.GoldCapSniperFrame, "the auction house opening shows the window")
    return frame, GC
  end

  after_each(function()
    _G.CreateColor, _G.CreateFrame, _G.GoldCapSniperFrame, _G.UISpecialFrames, _G.SlashCmdList = nil, nil, nil, nil, nil
    _G.C_AddOns, _G.GoldCap_MarketData, _G.SLASH_GOLDCAP1, _G.SLASH_GOLDCAP2, _G.hooksecurefunc = nil, nil, nil, nil, nil
    _G.GoldCapDB, _G.GetTime, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.UnitName, _G.GetRealmName, _G.UnitFactionGroup, _G.GetCVar, _G.GetBuildInfo = nil, nil, nil, nil, nil
    _G.GetCoinTextureString, _G.C_AuctionHouse, _G.time = nil, nil, os.time
    if _G.Enum then _G.Enum.PlayerInteractionType, _G.Enum.AuctionHouseSortOrder = nil, nil end
  end)

  -- The pricing walk with `items` to ask about, as Walk.Begin leaves it (the tab's own bag scan is
  -- not what this spec is about).
  local function walking(GC, items)
    local refresh = GC.SellState.refresh
    refresh.phase, refresh.queue, refresh.index, refresh.pending, refresh.awaiting = "pricing", items, 0, nil, nil
  end

  -- One readiness event, then the answer to whatever it sent, as the client gives them.
  local function turn()
    local before = #sent
    ready = true
    fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    assert.is_true(#sent - before <= 1, "one message per readiness event, got: " .. table.concat(sent, " ", before + 1))
    local what = sent[before + 1]
    if what == "query" or what == "page" then
      pagesLeft = pagesLeft - 1
      fire("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", {})
    elseif what and what:match("^search:") then
      fire("COMMODITY_SEARCH_RESULTS_UPDATED", tonumber(what:match("%d+")))
    end
    now = now + 1
    return what
  end

  -- The Sell tab shown and settled (its listings query answered, its walk over an empty bag), then
  -- a pass armed behind it the way WoW: Forever's scan arms one, its start sent on the next turn.
  local function passOnSell(frame, GC)
    click(frame.sellTab)
    assert.equal("sell", GC.Sniper.CurrentView())
    for _ = 1, 3 do
      if sent[#sent] == "owned" then fire("OWNED_AUCTIONS_UPDATED") end
      if GC.SellState.refresh.phase ~= "waiting_owned" then break end
      turn()
    end
    assert.equal("done", GC.SellState.refresh.phase)
    GC.Sniper._bookPass:Start("classes")
    sent = {}
    assert.equal("query", turn())
  end

  it("gives the pricing walk every other turn while the pass pages", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    walking(GC, { 2589, 2592, 4306, 4338 })
    local got = {}
    for i = 1, 8 do got[i] = turn() end
    assert.same({ "search:2589", "page", "search:2592", "page", "search:4306", "page", "search:4338", "page" }, got)
  end)

  -- The same on WoW: Forever's TOC, where the pass is the scan's own and the gear loop sits in the
  -- same arbiter.
  it("gives the pricing walk every other turn on WoW: Forever too", function()
    local frame, GC = load("GoldCap/GoldCap_Camelot.toc")
    passOnSell(frame, GC)
    walking(GC, { 2589, 2592 })
    local got = {}
    for i = 1, 4 do got[i] = turn() end
    assert.same({ "search:2589", "page", "search:2592", "page" }, got)
  end)

  it("lets the pass have every slot while the walk has nothing to ask", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    local got = {}
    for i = 1, 3 do got[i] = turn() end
    assert.same({ "page", "page", "page" }, got)
  end)

  -- A turn the walk cannot use is not left idle: no readiness event would follow a slot nobody
  -- took, and the pass would stand until its stall watchdog.
  it("hands a turn the walk cannot use to the pass in the same event", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    turn() -- the pass's page; the walk's turn comes next
    _G.C_AuctionHouse.GetItemKeyInfo = function() return nil end -- not in the client's cache yet
    walking(GC, { 2589 })
    assert.equal("page", turn())
    assert.equal("waiting_key", GC.SellState.refresh.phase)
  end)

  it("sends the listings query on the walk's turn", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    turn()
    GC.SellState.refresh.phase = "waiting_owned"
    assert.equal("owned", turn())
    assert.equal("owned", GC.SellState.refresh.phase)
    assert.equal("page", turn())
  end)

  -- The player presses through the cancel run (Services/Sell/Cancel.lua): the tab keeps its turn for
  -- the next press and sends nothing. No readiness event follows a slot nobody took, so once the
  -- presses stop the pass must go on by itself, from the tab's own tick.
  it("goes on with the pass once the player stops pressing through a cancel run", function()
    local frame, GC = load("GoldCap/GoldCap_Camelot.toc")
    passOnSell(frame, GC)
    local S = GC.SellState
    S.cancelRun = { stage = "running", ids = {}, passes = {}, armedAt = now, lastPressAt = now }
    S.refresh.ownedWanted = true -- what every cancel sent leaves behind (Post.CancelSent)
    assert.is_nil(turn()) -- kept for the next press
    ready = true
    local before = #sent
    GC.Sell.Tick()
    assert.equal(before, #sent)
    now = now + 3
    GC.Sell.Tick()
    assert.equal("owned", sent[#sent])
    fire("OWNED_AUCTIONS_UPDATED")
    assert.equal("page", turn())
    assert.equal("page", turn())
  end)

  -- The pass still ends by its own last page, not by the stall watchdog or the scan's wait.
  it("leaves the pass to finish, and the walk every slot after it", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    pagesLeft = 2
    walking(GC, { 2589, 2592, 4306, 4338 })
    local got = {}
    for i = 1, 4 do got[i] = turn() end
    assert.same({ "search:2589", "page", "search:2592", "page" }, got)
    assert.is_false(GC.Sniper._bookPass:IsPaging())
    assert.equal("search:4306", turn())
    assert.equal("search:4338", turn())
  end)

  -- A flag that has stopped changing (GC.Util.ClaimThrottleSend): the ticker spends the Sniper's
  -- one forced send on a pass start, and the walk's turn in that same call does not burn it -- the
  -- walk's own claim is refused for the spacing, and the start goes. The walk forces its own send
  -- on its own retry, a moment later.
  it("keeps the ticker's forced send for the pass start, and the walk's own for the walk", function()
    local frame, GC = load()
    passOnSell(frame, GC)
    turn()
    GC.Sniper._bookPass:Abort()
    walking(GC, { 2589 })
    GC.Sniper._bookPass:Start("classes")
    assert.equal("tail", GC.Sniper._slotTurn)
    ready = false
    GC.Util.ThrottleReady() -- the stuck clock starts with the first read of a false flag
    now = now + 6
    local before = #sent
    local ticker
    -- The first quarter-second ticker the opening starts is Auto's (GC.Sniper.OnAuctionHouseShow).
    for _, t in ipairs(tickers) do
      if t.interval == 0.25 then ticker = t break end
    end
    assert.truthy(ticker, "Auto's ticker runs while the auction house is open")
    ticker.fn()
    assert.same({ "query" }, { unpack(sent, before + 1) })
    now = now + 2
    local due = timers
    timers = {}
    for _, timer in ipairs(due) do
      if timer.at <= now then timer.fn() end
    end
    assert.same({ "query", "search:2589" }, { unpack(sent, before + 1) })
  end)
end)
