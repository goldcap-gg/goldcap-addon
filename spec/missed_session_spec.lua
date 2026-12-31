local helper = require("spec.spec_helper") -- and its loadfile, which leaves GoldCap/Libs out
local realPrint = print

-- The client writes the save at a logout and a /reload, never when it crashes or is closed by force: what
-- was bought since the save before is lost, its cost with it. A player bought 35 pieces one night and SELL
-- said "no cost" on every one (Discord, 30.12). Nothing in a save says what it lacks; the character's gold
-- does, since it moved with GoldCap not there to see it (Core/Ledger.lua KeepMoney, MissedSession).
describe("a session the client never saved", function()
  local CONTEXT = { char = "Ana Lane-6949", region = "eu" }

  describe("in the ledger", function()
    local L, db
    before_each(function()
      L = helper.loadModule("Core/Ledger.lua").Ledger
      db = {}
      L.Init(db)
    end)

    it("is seen by the gold, and says since when", function()
      L.KeepMoney(5000, CONTEXT, 1000)
      assert.is_nil(L.MissedSession(5000, CONTEXT, 9000))
      assert.is_false(L.MissedLately(CONTEXT, 9000))
      assert.equal(1000, L.MissedSession(4100, CONTEXT, 9000))
      assert.is_true(L.MissedLately(CONTEXT, 9000))
    end)

    it("is remembered for a week, through the gold readings after it", function()
      L.KeepMoney(5000, CONTEXT, 1000)
      L.MissedSession(4100, CONTEXT, 9000)
      L.KeepMoney(4100, CONTEXT, 9001)
      assert.is_true(L.MissedLately(CONTEXT, 9000 + 7 * 86400))
      assert.is_false(L.MissedLately(CONTEXT, 9001 + 7 * 86400))
      assert.is_false(L.MissedLately({ char = "Bo Lane-6949" }, 9000))
    end)

    -- GetMoney answers 0 before the client has the money and once it has torn it down, as well as for a
    -- character with none.
    it("is never read off no gold, a character never seen, or a client that names nobody", function()
      L.KeepMoney(0, CONTEXT, 900)
      assert.same({}, db.purse)
      L.KeepMoney(5000, CONTEXT, 1000)
      L.KeepMoney(0, CONTEXT, 1200)
      assert.same({ copper = 5000, at = 1200 }, db.purse[CONTEXT.char])
      assert.is_nil(L.MissedSession(0, CONTEXT, 9000))
      assert.is_nil(L.MissedSession(nil, CONTEXT, 9000))
      assert.is_nil(L.MissedSession(70, { char = "Bo Lane-6949" }, 9000))
      assert.is_nil(L.MissedSession(70, {}, 9000))
      L.KeepMoney(70, {}, 1000)
      assert.is_nil(L.MissedSession(70, nil, 9000))
    end)

    it("does nothing before Init", function()
      local fresh = helper.loadModule("Core/Ledger.lua").Ledger
      fresh.KeepMoney(5000, CONTEXT, 1000)
      assert.is_nil(fresh.MissedSession(4100, CONTEXT, 9000))
      assert.is_false(fresh.MissedLately(CONTEXT, 9000))
    end)
  end)

  -- Through the real Core/Init.lua of each game's TOC: a login on a save, what the character spends and
  -- earns, and a logout, or a client that dies and leaves the old save.
  describe("at the next login", function()
    local GLOBALS = { "CreateFrame", "UISpecialFrames", "SlashCmdList", "C_AddOns", "GetTime", "C_Timer", "UnitName",
      "UnitNameUnmodified", "UnitGUID", "GetRealmName", "UnitFactionGroup", "GetCVar", "GetBuildInfo", "GetMoney",
      "hooksecurefunc", "GoldCap_AppData", "GoldCapDB", "GoldCap_MarketData", "SLASH_GOLDCAP1", "SLASH_GOLDCAP2" }
    local saved, now, money, surname, chat, timers, onEvent, GC

    local function stub()
      local f = {}
      return setmetatable(f, { __index = function(_, name)
        if name == "SetScript" then
          return function(_, which, fn) if which == "OnEvent" then onEvent = fn end end
        elseif name == "CreateFontString" or name == "CreateTexture" then
          return stub
        elseif name == "GetFrameLevel" or name == "GetHeight" or name == "GetVerticalScroll" then
          return function() return 1 end
        elseif name == "GetFontString" or name == "GetPoint" or name == "IsShown" then
          return function() return nil end
        end
        return function() end
      end })
    end

    local function copy(v)
      if type(v) ~= "table" then return type(v) ~= "function" and v or nil end
      local out = {}
      for k, x in pairs(v) do out[k] = copy(x) end
      return out
    end

    local function login(toc, save, gold, at, reload)
      now, money, chat, timers, GC = at, gold, {}, {}, {}
      local forever = toc:find("Camelot", 1, true) ~= nil
      _G.CreateFrame = stub
      _G.UISpecialFrames, _G.SlashCmdList = {}, {}
      _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
      _G.GetTime = function() return 0 end
      _G.time = function() return now end
      _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
      _G.print = function(line) chat[#chat + 1] = line end
      _G.UnitName = function() return "Ana" end
      _G.UnitNameUnmodified = forever and function() return "Ana", surname end or nil
      _G.UnitGUID = function() return "Player-6949-00C1ADCA" end
      _G.GetRealmName = function() return forever and "" or "Tarren Mill" end
      _G.UnitFactionGroup = function() return "Horde" end
      _G.GetCVar = function(k) if k == "portal" then return "eu" end end
      _G.GetBuildInfo = forever and function() return "1.60.1", "71309", "Nov 1 2026", 16001 end or nil
      _G.GetMoney = function() return money end
      _G.hooksecurefunc = function() end
      _G.GoldCapDB = nil
      local file = assert(io.open(toc, "r"))
      for raw in file:lines() do
        local line = raw:gsub("%s+$", "")
        if line ~= "" and not line:match("^#") then assert(loadfile("GoldCap/" .. line))("GoldCap", GC) end
      end
      file:close()
      _G.GoldCapDB = save
      onEvent(nil, "ADDON_LOADED", "GoldCap")
      onEvent(nil, "PLAYER_ENTERING_WORLD", not reload, reload == true)
    end
    local function spend(gold, at)
      money, now = gold, at
      onEvent(nil, "PLAYER_MONEY")
    end
    -- The client may have torn the money down by then, and answers 0.
    local function logout(at, tornDown)
      now, money = at or now, tornDown and 0 or money
      onEvent(nil, "PLAYER_LOGOUT")
      return copy(_G.GoldCapDB)
    end
    -- What chat says of it once the login's own lines have passed.
    local function said()
      for _, fn in ipairs(timers) do pcall(fn) end
      timers = {}
      local out = {}
      for _, line in ipairs(chat) do
        if line:find("No record of the last", 1, true) then out[#out + 1] = line end
      end
      return out
    end

    before_each(function()
      saved = {}
      for _, k in ipairs(GLOBALS) do saved[k] = _G[k] end
      surname = "Lane"
    end)
    after_each(function()
      for _, k in ipairs(GLOBALS) do _G[k] = saved[k] end
      _G.time, _G.print = os.time, realPrint
    end)

    for game, toc in pairs({ retail = "GoldCap/GoldCap.toc", forever = "GoldCap/GoldCap_Camelot.toc" }) do
      it("says once what is lost and how to keep it, on " .. game, function()
        login(toc, nil, 900000, 1000)
        spend(880000, 2000)
        local save = logout(7000, true)
        login(toc, copy(save), 880000, 50000)                   -- as it was left: nothing to say
        assert.same({}, said())
        spend(300000, 51000)                                    -- a night of buying, and the client dies
        login(toc, copy(save), 300000, 7000 + 12 * 3600)        -- the save of the evening before
        local lines = said()
        assert.equal(1, #lines)
        assert.is_truthy(lines[1]:find("No record of the last 12h on this character", 1, true))
        assert.is_truthy(lines[1]:find("/reload", 1, true))
        assert.is_true(GC.Ledger.MissedLately(GC.Ledger.Context(), now))
        onEvent(nil, "PLAYER_ENTERING_WORLD", false, false)     -- a loading screen says it no second time
        spend(290000, now + 60)
        assert.equal(1, #said())
        save = logout()
        login(toc, copy(save), 290000, now + 60)                -- nor does the next login
        assert.same({}, said())
      end)

      -- A /reload saves, and a kill's silver can land while the interface loads. A save hours old at a
      -- /reload is another matter: GoldCap was off, and the player has just switched it on again.
      it("takes gold that comes in during a /reload for no lost session, on " .. game, function()
        login(toc, nil, 900000, 1000)
        local save = logout(7000)
        login(toc, copy(save), 900137, 7004, true)
        assert.same({}, said())
        assert.is_false(GC.Ledger.MissedLately(GC.Ledger.Context(), now))
        save = logout(7100)
        login(toc, copy(save), 900137, 7200)
        assert.same({}, said())
        login(toc, copy(save), 300000, 7100 + 3 * 3600, true)
        assert.equal(1, #said())
        assert.is_true(GC.Ledger.MissedLately(GC.Ledger.Context(), now))
      end)
    end

    -- The surname names the character on WoW: Forever, and by then the loading screen is long gone.
    it("still knows a /reload once the surname arrives", function()
      login("GoldCap/GoldCap_Camelot.toc", nil, 300000, 1000)
      local save = logout()
      save.charKeyByGuid = nil
      surname = nil
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 300045, 1010, true)
      surname = "Lane"
      spend(299000, 1100)
      assert.same({}, said())
    end)

    it("says nothing on a save from before it kept the gold, and nothing while the client has no gold to say", function()
      login("GoldCap/GoldCap_Camelot.toc", { gold = { { at = 1, copper = 5, char = "Ana Lane-6949" } } }, 300000, 1000)
      assert.same({}, said())
      local save = logout()
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 0, 2000)
      spend(300500, 2001)
      assert.same({}, said())
    end)

    -- A mule that mailed its gold away stands at 0, and the first sale it collects is no lost session.
    it("says nothing of a character that had no gold", function()
      login("GoldCap/GoldCap_Camelot.toc", nil, 300000, 1000)
      spend(0, 1100)
      local save = logout()
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 0, 2000)
      spend(70000, 2100)
      save = logout()
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 70000, 3000)
      assert.same({}, said())
    end)

    -- The surname can arrive after the login. The save knows the character by its GUID until then
    -- (GC.Game.CharacterKey), and where it does not, the gold the character came in with is what counts.
    it("knows a character whose surname has not arrived, by its GUID", function()
      login("GoldCap/GoldCap_Camelot.toc", nil, 300000, 1000)
      local save = logout()
      surname = nil
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 120000, 3000)
      assert.equal(1, #said())
    end)

    it("waits for the surname where nothing else names the character, and goes by the gold it came in with", function()
      login("GoldCap/GoldCap_Camelot.toc", nil, 300000, 1000)
      local save = logout()
      save.charKeyByGuid = nil
      surname = nil
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 300000, 2000)
      spend(299500, 2050)
      surname = "Lane"
      spend(299000, 2100)
      assert.same({}, said())
      surname = nil
      login("GoldCap/GoldCap_Camelot.toc", copy(save), 120000, 3000)
      assert.same({}, said())
      surname = "Lane"
      spend(119000, 3100)
      assert.equal(1, #said())
    end)
  end)
end)
