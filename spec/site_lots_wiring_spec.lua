local realPrint = print

-- The lots goldcap.gg holds open for what the player bought on another computer
-- (GoldCap_AppData.openLots, written by the Companion), through the real Core/Init.lua of each game's
-- TOC: adopted at ADDON_LOADED, matched to the character logged in under every spelling the addon has
-- written its key in, and never written to the save. The character doubles are
-- spec/cost_transfer_wiring_spec.lua's.
describe("open lots from goldcap.gg, wired", function()
  local NOW = 1796661574
  local REGION = "eu"
  local ORE = 23427
  local TOCS = { retail = "GoldCap/GoldCap.toc", forever = "GoldCap/GoldCap_Camelot.toc" }
  local MEOLIS = { game = "retail", name = "Meolis", guid = "Player-1084-0A000001", key = "Meolis-Tarren Mill" }
  local SCORPY = { game = "forever", name = "Meolys", surname = "Scorpy", guid = "Player-6949-00C1ADCA",
    key = "Meolys Scorpy-6949" }

  local function savedCopy(v)
    if type(v) ~= "table" then
      return (type(v) == "string" or type(v) == "number" or type(v) == "boolean") and v or nil
    end
    local out = {}
    for k, x in pairs(v) do
      if type(k) ~= "function" and type(k) ~= "table" then out[k] = savedCopy(x) end
    end
    return out
  end

  local rig

  local function login(char, appData, save)
    rig = { char = char }
    local function stubFrame()
      local f
      f = setmetatable({}, { __index = function() return function() end end })
      f.SetScript = function(_, which, fn) if which == "OnEvent" then rig.onEvent = fn end end
      f.IsShown = function() return false end
      f.GetFrameLevel = function() return 1 end
      f.GetHeight = function() return 0 end
      f.GetVerticalScroll = function() return 0 end
      f.GetVerticalScrollRange = function() return 0 end
      f.GetFontString = function() return nil end
      f.GetPoint = function() return nil end
      f.SetFont = function() return true end
      f.CreateFontString = function() return stubFrame() end
      f.CreateTexture = function() return stubFrame() end
      f.TitleText = { SetText = function() end }
      return f
    end
    local forever = char.game == "forever"
    _G.CreateFrame = function() return stubFrame() end
    _G.UISpecialFrames, _G.SlashCmdList = {}, {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.GetTime = function() return 0 end
    _G.time = function() return NOW end
    _G.C_Timer = { After = function() end }
    _G.print = function() end
    _G.UnitName = function() return char.name end
    _G.UnitNameUnmodified = forever and function() return char.name, char.surname end or nil
    _G.UnitGUID = function() return char.guid end
    _G.GetRealmName = function() return forever and "" or "Tarren Mill" end
    _G.UnitFactionGroup = function() return "Horde" end
    _G.GetCVar = function(k) if k == "portal" then return REGION end end
    _G.GetBuildInfo = forever and function() return "1.60.1", "71309", "Nov 1 2026", 16001 end or nil
    _G.C_Container = { GetContainerNumSlots = function() return 0 end }
    _G.hooksecurefunc = function() end
    _G.GoldCap_AppData = appData
    _G.GoldCapDB = nil
    rig.GC = {}
    local file = assert(io.open(TOCS[char.game], "r"))
    for rawLine in file:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        assert(loadfile("GoldCap/" .. line:gsub("\\", "/")))("GoldCap", rig.GC)
      end
    end
    file:close()
    _G.GoldCapDB = save
    rig.onEvent(nil, "ADDON_LOADED", "GoldCap")
    rig.onEvent(nil, "PLAYER_ENTERING_WORLD", true, false)
    return rig
  end

  after_each(function()
    _G.CreateFrame, _G.UISpecialFrames, _G.SlashCmdList, _G.C_AddOns = nil, nil, nil, nil
    _G.GetTime, _G.time, _G.C_Timer = nil, os.time, nil
    _G.UnitName, _G.UnitNameUnmodified, _G.UnitGUID, _G.GetRealmName = nil, nil, nil, nil
    _G.UnitFactionGroup, _G.GetCVar, _G.GetBuildInfo = nil, nil, nil
    _G.C_Container, _G.hooksecurefunc = nil, nil
    _G.GoldCap_AppData, _G.GoldCapDB, _G.GoldCap_MarketData = nil, nil, nil
    _G.SLASH_GOLDCAP1, _G.SLASH_GOLDCAP2 = nil, nil
    _G.print = realPrint
    rig = nil
  end)

  -- The lot as the Companion writes it: its key carries the 0x01 separator byte for byte.
  local function appData(c)
    return { openLots = { { k = { "sniper\1" .. c .. "\1ore" }, c = c, r = REGION, i = ORE, o = 20, t = 3000,
      at = NOW - 86400, s = "goldcap_sniper" } } }
  end

  -- What SELL costs the character's 20 ore from: the costing view with the ore held.
  local function costed()
    local GC = rig.GC
    local context = GC.Ledger.Context()
    local held = { { itemID = ORE, positionKey = "commodity:" .. ORE } }
    local qty = 0
    for _, batch in ipairs(GC.SiteLots.Costing(context, { held })) do
      if batch.siteLot then qty = qty + batch.remainingQty end
    end
    return qty
  end

  local CASES = {
    { char = MEOLIS, c = "Meolis-Tarren Mill", costs = true },
    { char = MEOLIS, c = "Meolis-TarrenMill", costs = true },
    { char = MEOLIS, c = "Meolis", costs = true },
    { char = MEOLIS, c = "Veolis-Tarren Mill", costs = false },
    { char = SCORPY, c = "Meolys Scorpy-6949", costs = true },
    { char = SCORPY, c = "Meolys Scorpy-6950", costs = true },
    { char = SCORPY, c = "Meolys Scorpy", costs = true },
    -- From before 0.41.1: the bare name, and the name with the empty realm.
    { char = SCORPY, c = "Meolys", costs = true },
    { char = SCORPY, c = "Meolys-", costs = true },
    { char = SCORPY, c = "Meolys Yup-6949", costs = false },
  }
  for _, case in ipairs(CASES) do
    it(("%s: %s a lot of %q"):format(case.char.game, case.costs and "costs from" or "does not cost from", case.c),
      function()
        login(case.char, appData(case.c))
        assert.equal(case.char.key, rig.GC.Ledger.Context().char)
        assert.equal(case.costs and 20 or 0, costed())
      end)
  end

  -- Another character of the account with the same first name: a bare name is not this one's.
  it("forever: takes no bare name another character of this save shares", function()
    login(SCORPY, appData("Meolys"), { charKeyByGuid = { ["Player-6949-00C1ADCB"] = "Meolys Yup-6949" } })
    assert.equal(0, costed())
  end)

  for _, char in ipairs({ MEOLIS, SCORPY }) do
    it(char.game .. ": writes nothing of the lots into the save", function()
      -- The same file but for the key: an AppData without an import string is an error retail
      -- records, the lots' or not.
      login(char, { writtenAt = NOW })
      costed()
      local without = savedCopy(_G.GoldCapDB)
      local data = appData(char.key)
      data.writtenAt = NOW
      login(char, data)
      assert.equal(20, costed())
      assert.same(without, savedCopy(_G.GoldCapDB))
    end)

    it(char.game .. ": costs nothing without the key", function()
      login(char, { writtenAt = NOW })
      assert.equal(0, costed())
      assert.same({}, rig.GC.SiteLots.lots)
    end)
  end
  -- The same file's stop list, suggested settings and market notes (Core/StopList.lua,
  -- Core/SuggestedSettings.lua, Core/MarketNotes.lua):
  -- WoW: Forever only, adopted at ADDON_LOADED, the market named by what follows the last hyphen
  -- of the key the ledger writes and the character's faction.
  local function advice(market)
    return {
      stopList = { v = 1, at = NOW, markets = { [market] = { { i = ORE, r = "stuck", g = 0, n = 2, t = NOW } } } },
      suggestedSettings = { v = 1, at = NOW, markets = { [market] = { settings = { maxQuantity = 40 }, why = {} } } },
      marketNotes = { v = 1, at = NOW, markets = { [market] = { [ORE] = { crowd = 5 } } } },
    }
  end

  it("forever: reads the stop list and the suggested settings of the character's market", function()
    login(SCORPY, advice("6949|Horde"))
    assert.equal("6949|Horde", rig.GC.StopList.MarketKey())
    assert.equal(2, rig.GC.StopList.Hiding(ORE).lots)
    assert.same({ maxQuantity = 40 }, rig.GC.SuggestedSettings.ForCurrent().settings)
    assert.equal(5, rig.GC.MarketNotes.For(ORE).crowd)
  end)

  it("forever: reads nothing for another market", function()
    login(SCORPY, advice("6949|Alliance"))
    assert.is_nil(rig.GC.StopList.Hiding(ORE))
    assert.is_nil(rig.GC.SuggestedSettings.ForCurrent())
    assert.is_nil(rig.GC.MarketNotes.For(ORE))
  end)

  it("retail: loads neither", function()
    login(MEOLIS, advice("TarrenMill|Horde"))
    assert.is_nil(rig.GC.StopList)
    assert.is_nil(rig.GC.SuggestedSettings)
    assert.is_nil(rig.GC.MarketNotes)
  end)
end)
