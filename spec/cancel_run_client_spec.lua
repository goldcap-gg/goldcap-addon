local helper = require("spec.spec_helper") -- luacheck: ignore helper
local W = require("spec.support.wow_frames")

-- CANCEL pressed through a queue of undercut lots, on the whole addon (both TOCs) and a client that
-- paces messages the way the game does: one on the wire, one held back behind it, and a third throws
-- the held one out (AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED). A player on WoW: Forever with twenty
-- lots to cancel pressed two to four times a lot, a second apart (Discord, 2026-12-11). What is
-- counted here is presses: two to confirm and cancel the first lot, one for each lot after it, and
-- no cancel lost on the way. The times are this spec's own; how long the game takes is measured in
-- the game.
describe("CANCEL through a queue of lots, on a client that holds one message back", function()
  local LOTS, LATENCY, STEP = 12, 0.3, 0.1
  local made, now, timers, wire, held, lots, cached, cancels, dropped, blind

  local function fire(event, ...)
    for _, frame in ipairs(made) do
      if frame:IsEventRegistered(event) and frame:GetScript("OnEvent") then
        frame:GetScript("OnEvent")(frame, event, ...)
      end
    end
  end

  local function send(kind, id)
    local message = { kind = kind, id = id }
    if not wire then
      wire, message.at = message, now + LATENCY
      fire("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
      return
    end
    if held then
      dropped[#dropped + 1] = held.kind
      held = nil
      fire("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
    end
    held = message
    fire("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED")
  end

  -- The server's answer to the message on the wire; then the one held back goes, or the slot is free.
  local function answer()
    local message = wire
    if message.kind == "cancel" then
      for i, lot in ipairs(lots) do
        if lot.auctionID == message.id then
          table.remove(lots, i)
          cancels[#cancels + 1] = message.id
          break
        end
      end
      fire("AUCTION_CANCELED", message.id)
      -- Another addon, asking for its auctions a moment after every cancel, blind to the throttle.
      if blind then timers[#timers + 1] = { at = now + blind, fn = function() send("owned") end } end
    elseif message.kind == "search" then
      fire("COMMODITY_SEARCH_RESULTS_UPDATED", message.id)
    elseif message.kind == "owned" then
      cached = {}
      for i, lot in ipairs(lots) do cached[i] = lot end
      fire("OWNED_AUCTIONS_UPDATED"); fire("OWNED_AUCTIONS_UPDATED")
    end
    wire = nil
    if held then
      wire, held = held, nil
      wire.at = now + LATENCY
      fire("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
    else
      fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
    end
  end

  local function step()
    now = now + STEP
    if wire and now >= wire.at then answer() end
    local due = timers
    timers = {}
    for _, timer in ipairs(due) do
      if timer.at <= now then
        timer.fn()
        if timer.every then timers[#timers + 1] = { at = now + timer.every, every = timer.every, fn = timer.fn } end
      else
        timers[#timers + 1] = timer
      end
    end
  end

  local function load(toc, build)
    made, now, timers, wire, held, lots, cached, cancels, dropped, blind = {}, 1000, {}, nil, nil, {}, {}, {}, {}, nil
    for i = 1, LOTS do
      lots[i] = { auctionID = 500 + i, itemID = 2000 + i, itemKey = { itemID = 2000 + i }, quantity = 100,
        unitPrice = 27300, status = 0, timeLeftSeconds = 40000 }
    end
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.CreateFrame = function(kind, name, parent, ...)
      local f = W.CreateFrame(kind, name, parent, ...)
      if name and name ~= "" then _G[name] = f end
      made[#made + 1] = f
      return f
    end
    _G.UISpecialFrames, _G.SlashCmdList, _G.GoldCapDB = {}, {}, nil
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.hooksecurefunc = function() end
    _G.GetTime = function() return now end
    _G.time = function() return math.floor(now) end
    _G.PlaySound = function() end
    _G.SOUNDKIT = { MAP_PING = 3175, RAID_WARNING = 1 }
    _G.UnitName = function() return "Aiyana" end
    -- WoW: Forever keys the character by its full name and server (Core/Game.lua CharacterKey).
    _G.UnitNameUnmodified = toc:match("Camelot") and function() return "Aiyana", "Dawn" end or nil
    _G.UnitGUID = function() return "Player-6949-00C1ADCA" end
    _G.GetRealmName = function() return "Dentarg" end
    _G.UnitFactionGroup = function() return "Horde" end
    _G.GetCVar = function(k) if k == "portal" then return "eu" end end
    _G.C_Timer = {
      After = function(delay, fn) timers[#timers + 1] = { at = now + delay, fn = fn } end,
      NewTicker = function(every, fn)
        local timer = { at = now + every, every = every, fn = fn }
        timers[#timers + 1] = timer
        return { Cancel = function() timer.fn, timer.every = function() end, nil end }
      end,
    }
    _G.GetBuildInfo = function() return unpack(build) end
    _G.GetCoinTextureString = function(amount) return tostring(amount) .. "c" end
    _G.Enum = _G.Enum or {}
    _G.Enum.PlayerInteractionType = { Auctioneer = 21, Merchant = 5 }
    _G.Enum.AuctionHouseSortOrder = { Price = 0, Buyout = 4 }
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return wire == nil end,
      SendBrowseQuery = function() send("browse") end,
      RequestMoreBrowseResults = function() send("browse") end,
      HasFullBrowseResults = function() return true end,
      GetBrowseResults = function() return {} end,
      MakeItemKey = function(itemID) return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end,
      GetItemKeyInfo = function() return { isCommodity = true } end,
      SendSearchQuery = function(key) send("search", key.itemID) end,
      SearchForItemKeys = function() send("browse") end,
      QueryOwnedAuctions = function() send("owned") end,
      GetOwnedAuctions = function()
        local out = {}
        for i, lot in ipairs(cached) do
          out[i] = {}
          for key, value in pairs(lot) do out[i][key] = value end
        end
        return out
      end,
      HasFullOwnedAuctionResults = function() return true end,
      CancelAuction = function(auctionID) send("cancel", auctionID) end,
      GetCancelCost = function() return 0 end,
      -- The faction house's 5% of the vendor price (13c a unit, as Linen Cloth): Core/ForeverScan.lua
      -- takes a dearer quote for Blackwater's.
      CalculateCommodityDeposit = function(_, _, quantity) return math.floor(quantity * 13 * 0.05) end,
      GetNumCommoditySearchResults = function() return 1 end,
      GetCommoditySearchResultInfo = function(_, index)
        if index ~= 1 then return nil end
        return { unitPrice = 19800, quantity = 20, numOwnerItems = 0, containsOwnerItem = false }
      end,
      HasFullCommoditySearchResults = function() return true end,
    }
    local GC = {}
    local file = assert(io.open(toc, "r"))
    for rawLine in file:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        assert(loadfile("GoldCap/" .. line:gsub("\\", "/")))("GoldCap", GC)
      end
    end
    file:close()
    fire("ADDON_LOADED", "GoldCap")
    -- What the lots cost, so relisting at the new price is worth it (Core/Flips.lua's RepostAdvice).
    local scope = GC.Ledger.Context()
    for _, lot in ipairs(lots) do
      assert(GC.Acquisitions.RecordManual({ itemID = lot.itemID, positionKey = "commodity:" .. lot.itemID,
        itemName = "Herb " .. lot.itemID, quantity = 100, total = 1000000, acquiredAt = 900,
        character = scope.char, region = scope.region }))
    end
    fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", Enum.PlayerInteractionType.Auctioneer)
    local frame = assert(_G.GoldCapSniperFrame)
    frame.sellTab:GetScript("OnClick")(frame.sellTab, "LeftButton")
    GC.SellState.filterMode = "listed"
    for _ = 1, 400 do
      step()
      if #GC.SellState.cancelEntries == LOTS then break end
    end
    assert.equal(LOTS, #GC.SellState.cancelEntries, "every lot priced and queued")
    return GC
  end

  after_each(function()
    _G.CreateColor, _G.CreateFrame, _G.GoldCapSniperFrame, _G.UISpecialFrames, _G.SlashCmdList = nil, nil, nil, nil, nil
    _G.C_AddOns, _G.GoldCap_MarketData, _G.SLASH_GOLDCAP1, _G.SLASH_GOLDCAP2, _G.hooksecurefunc = nil, nil, nil, nil, nil
    _G.GoldCapDB, _G.GetTime, _G.PlaySound, _G.SOUNDKIT, _G.C_Timer = nil, nil, nil, nil, nil
    _G.UnitName, _G.GetRealmName, _G.UnitFactionGroup, _G.GetCVar, _G.GetBuildInfo = nil, nil, nil, nil, nil
    _G.UnitNameUnmodified, _G.UnitGUID = nil, nil
    _G.GetCoinTextureString, _G.C_AuctionHouse, _G.time = nil, nil, os.time
    if _G.Enum then _G.Enum.PlayerInteractionType, _G.Enum.AuctionHouseSortOrder = nil, nil end
  end)

  -- A player pressing as soon as the button is lit, until every lot is gone. Returns the presses.
  local function pressThrough(GC)
    local button = GC.SellUI.container.cancelButton
    local presses = 0
    for _ = 1, 1200 do
      if #lots == 0 then break end
      if button:IsEnabled() then
        presses = presses + 1
        button:GetScript("OnClick")(button, "LeftButton")
      end
      step()
    end
    return presses
  end

  local GAMES = {
    { name = "WoW: Forever", toc = "GoldCap/GoldCap_Camelot.toc", build = { "1.60.1", "71346", "Dec 1 2026", 16001 } },
    { name = "retail", toc = "GoldCap/GoldCap.toc", build = { "12.0.1", "64000", "Dec 1 2026", 120001 } },
  }
  for _, game in ipairs(GAMES) do
    it("takes one press a lot after the confirm, and loses no cancel, on " .. game.name, function()
      local GC = load(game.toc, game.build)
      local from = now
      assert.equal(LOTS + 1, pressThrough(GC))
      assert.equal(LOTS, #cancels)
      assert.same({}, dropped)
      -- About a second to confirm, then no slower than two messages a lot.
      assert.is_true(now - from < 2 + LOTS * 2 * (LATENCY + STEP), ("%.1f s"):format(now - from))
    end)

    -- The table's own button: a press is a cancel, with no panel and no second press (owner,
    -- 2026-12-11). The first lit button, ten times a second: the next row goes while the one before
    -- is unanswered, and no press throws a cancel out.
    it("cancels a lot with one press of its row's button, on " .. game.name, function()
      local GC = load(game.toc, game.build)
      local pressed, sent = 0, 0
      for _ = 1, 400 do
        if #lots == 0 then break end
        for _, row in ipairs(GC.SellUI.rows) do
          if row:IsShown() and row.kind == "position" and row.action:IsShown() and row.action.helpKey == "Cancel lot"
              and row.action:IsEnabled() then
            local before = GC.SellState.cancelAt
            pressed = pressed + 1
            row.action:GetScript("OnClick")(row.action, "LeftButton")
            if GC.SellState.cancelAt ~= before then sent = sent + 1 end
            break
          end
        end
        assert.is_nil(next(GC.SellUI.expanded), "the panel stays shut")
        step()
      end
      assert.equal(LOTS, #cancels)
      assert.equal(LOTS, sent)
      assert.is_true(pressed > sent) -- the presses in between did nothing
      for _, kind in ipairs(dropped) do assert.are_not.equal("cancel", kind) end
    end)

    it("cancels every lot beside an addon that throws its cancels out, on " .. game.name, function()
      local GC = load(game.toc, game.build)
      blind = 0.2
      local presses = pressThrough(GC)
      assert.equal(LOTS, #cancels)
      assert.equal(0, #lots)
      -- A cancel thrown out costs its own press again and no other: the lot comes back by itself.
      local thrown = 0
      for _, kind in ipairs(dropped) do if kind == "cancel" then thrown = thrown + 1 end end
      assert.is_true(thrown > 0)
      assert.equal(LOTS + 1 + thrown, presses)
    end)
  end
end)
