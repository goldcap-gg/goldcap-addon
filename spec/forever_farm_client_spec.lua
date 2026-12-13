local helper = require("spec.spec_helper")

-- Services/FarmClient_Camelot.lua: the farm session's reads of the client, with the loot window
-- faked as the client's own calls answer (spec/forever_loot_spec.lua's shape).
describe("FarmClient (WoW: Forever)", function()
  local GC, db, slots, printed, pushed, saved, moving
  local KEYS = { "GetNumLootItems", "GetLootSlotType", "GetLootSlotLink", "GetLootSlotInfo", "GetLootSourceInfo",
    "IsFishingLoot", "C_Map", "C_Item", "UnitGUID", "IsPlayerMoving", "GetCoinTextureString", "C_Timer" }
  local G1 = "Creature-0-1-0-2-448-0000AA"

  local function init(interface)
    GC.ForeverScan.Init(db, { passport = function() return { interface = interface, region = 90, realm = "Forever" } end })
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    slots = {
      { type = 2, sources = { G1, 35 } },
      { type = 1, link = "|cff1eff00|Hitem:7909::|h[Aquamarine]|h|r", quality = 2, qty = 1, sources = { G1, 1 } },
      { type = 1, link = "|Hitem:2589::|h[Linen Cloth]|h", quality = 1, qty = 3, sources = { G1, 3 } },
      { type = 1, link = "|Hitem:5000::|h[Quest Thing]|h", quality = 1, qty = 1, quest = true, sources = { G1, 1 } },
      { type = 1, link = "|Hitem:6000::|h[Rolled]|h", quality = 3, qty = 1, locked = true, sources = { G1, 1 } },
    }
    _G.GetNumLootItems = function() return #slots end
    _G.GetLootSlotType = function(i) return slots[i].type end
    _G.GetLootSlotLink = function(i) return slots[i].link end
    _G.GetLootSlotInfo = function(i)
      local s = slots[i]
      return "icon" .. i, "name", s.qty or 0, nil, s.quality, s.locked == true, s.quest == true
    end
    _G.GetLootSourceInfo = function(i) return unpack(slots[i].sources) end
    _G.IsFishingLoot = function() return false end
    _G.C_Map = { GetBestMapForUnit = function() return 21 end,
      GetMapInfo = function(id) return { mapID = id, name = "Silverpine Forest", mapType = 3, parentMapID = 1415 } end }
    _G.C_Item = { GetItemInfo = function() return nil end, GetItemNameByID = function() return nil end }
    _G.UnitGUID = function() return "Player-1-0000ABCD" end
    moving = false
    _G.IsPlayerMoving = function() return moving end
    _G.GetCoinTextureString = function(c) return tostring(c) .. "c" end
    _G.C_Timer = nil
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/Game.lua", "Core/ForeverFold.lua", "Core/ForeverScan.lua", "Core/ForeverRoad.lua",
        "Core/ForeverValue.lua", "Core/ForeverLoot.lua", "Core/ForeverFarm.lua", "Core/FarmView.lua",
        "Services/FarmClient_Camelot.lua" }) do
      helper.loadModule(f, GC)
    end
    GC.ForeverValue.VendorUnit = function(id) return ({ [7909] = 10000, [2589] = 13 })[id] end
    GC.Data = { GetItemValue = function(id) return ({ [7909] = { mv = 40000 } })[id] end }
    printed, pushed = {}, {}
    GC.Print = function(m) printed[#printed + 1] = m end
    GC.LootCard = { Push = function(c) pushed[#pushed + 1] = c end }
    db = {}
  end)

  after_each(function() for _, k in ipairs(KEYS) do _G[k] = saved[k] end end)

  local function record() return db.forever.farm["Player-1-0000ABCD"] end

  it("credits what the player takes, once a slot, never a quest item or a locked slot", function()
    init(16001)
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnLootOpen(100)                       -- LOOT_OPENED after LOOT_READY: one window
    for slot = 1, 5 do GC.FarmClient.OnSlotCleared(slot, 101) end
    GC.FarmClient.OnSlotCleared(2, 101)                 -- the same slot again: nothing more
    GC.FarmClient.OnLootClosed()
    GC.FarmClient.OnSlotCleared(9, 102)                 -- a slot no read held: nothing
    local s = record().cur
    assert.equal(1, s.loots)
    assert.equal(35, s.coin)
    assert.same({ [7909] = { n = 1, q = 2 }, [2589] = { n = 3, q = 1 } }, s.items)
    -- The Aquamarine's one unit fetches 3g 80s after the cut: a card; the cloth does not.
    assert.equal(1, #pushed)
    assert.same({ 7909, 10000, 38000, "icon2", 2 }, { pushed[1].id, pushed[1].vendor, pushed[1].ah,
      pushed[1].texture, pushed[1].quality })
  end)

  it("leaves what stayed in the window uncounted, and counts it when a later window gives it", function()
    init(16001)
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnSlotCleared(1, 100)
    GC.FarmClient.OnLootClosed()                        -- bags full: the rest stays on the corpse
    GC.FarmClient.OnLootOpen(110)
    GC.FarmClient.OnSlotCleared(3, 110)
    local s = record().cur
    assert.equal(2, s.loots)
    assert.equal(35, s.coin)
    assert.same({ [2589] = { n = 3, q = 1 } }, s.items)
  end)

  it("shows no card when the player turned it off, or for loot under the threshold", function()
    init(16001)
    GC.db = { settings = { sniper = { lootCard = false } } }
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnSlotCleared(2, 100)
    GC.db.settings.sniper = { lootCardMin = 50000 }
    GC.FarmClient.OnSlotCleared(3, 100)
    assert.equal(0, #pushed)
  end)

  it("runs the clock only while the player is at it, and a login ends the session a logout left", function()
    init(16001)
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnLootClosed()
    GC.FarmClient.OnPoll(150)                           -- standing still: no reading
    moving = true
    GC.FarmClient.OnPoll(200)
    GC.FarmClient.OnLootOpen(300)
    assert.equal(60, record().cur.lootPlayed)           -- half a minute of each silence: 100 -> 200, 200 -> 300
    assert.same({ [21] = 60 }, record().cur.zones)
    GC.FarmClient.OnEnteringWorld(false)                -- a /reload keeps it
    assert.is_not_nil(record().cur)
    GC.FarmClient.OnEnteringWorld(true)
    assert.is_nil(record().cur)
    assert.equal(1, #record().past)
  end)

  it("opens the FARM tab on /gc farm, and /gc farm reset starts a new one at the next loot", function()
    init(16001)
    local opened = 0
    GC.Farm = { Open = function() opened = opened + 1; return true end }
    GC.FarmClient.Slash("")
    assert.equal(1, opened)
    assert.same({}, printed)                                       -- the tab, not lines in chat
    -- A window that cannot open: one line, no more.
    GC.Farm = nil
    GC.FarmClient.Slash("")
    assert.same({ "No farm session yet: your next loot starts one." }, printed)
    GC.FarmClient.OnLootOpen(time())
    GC.FarmClient.OnSlotCleared(1)
    printed = {}
    GC.FarmClient.Slash("")
    assert.same({ "Farming now: 0s. Gold an hour shows after 5 minutes of farming." }, printed)
    GC.FarmClient.Slash("RESET")
    assert.equal("The next loot starts a new farm session.", printed[#printed])
    assert.is_nil(record().cur)
    assert.equal(1, #record().past)
    assert.is_function(GC.slashHandlers.farm)
  end)

  it("hands the FARM tab its model, and New session ends the session as /gc farm reset does", function()
    init(16001)
    assert.is_true(GC.FarmClient.View(100).empty)
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnSlotCleared(1, 100)
    local vm = GC.FarmClient.View(100)
    assert.equal(35, vm.now.t.coin)
    assert.equal(21, vm.now.here)                                  -- the zone the player stands in
    assert.equal(21, record().cur.map)                             -- and the zone the session started in
    assert.is_true(GC.FarmClient.Reset())
    assert.is_nil(record().cur)
    vm = GC.FarmClient.View(100)
    assert.is_nil(vm.now)
    assert.equal(1, #vm.past)
  end)

  describe("the farm window over the game", function()
    local savedContainer, savedBags
    before_each(function()
      savedContainer, savedBags = _G.C_Container, _G.NUM_BAG_SLOTS
      _G.NUM_BAG_SLOTS = 4
    end)
    after_each(function() _G.C_Container, _G.NUM_BAG_SLOTS = savedContainer, savedBags end)

    -- Bags 0 to 4 as { free, family }; `false` raises.
    local function bags(list)
      _G.C_Container = { GetContainerNumFreeSlots = function(bag)
        local b = list[bag + 1]
        if b == false then error("no such bag") end
        if not b then return 0, 0 end
        return b[1], b[2]
      end }
    end

    it("counts the free slots of the plain bags only", function()
      bags({ { 16, 0 }, { 4, 0 }, { 20, 8 }, false })   -- a bag of family 8 holds no loot; a raising bag counts none
      assert.equal(20, GC.FarmClient.FreeSlots())
      bags({ { 3, nil } })
      assert.equal(3, GC.FarmClient.FreeSlots())
      _G.C_Container = nil
      assert.is_nil(GC.FarmClient.FreeSlots())
      bags({ false, false, false, false, false })
      assert.is_nil(GC.FarmClient.FreeSlots())
    end)

    it("hands the window its model with the free slots, nil away from a character", function()
      init(16001)
      bags({ { 12, 0 } })
      assert.same({ state = "none", bags = 12 }, GC.FarmClient.Mini(100))
      GC.FarmClient.OnLootOpen(100)
      GC.FarmClient.OnSlotCleared(1, 100)
      local m = GC.FarmClient.Mini(100)
      assert.same({ "running", 35, 12 }, { m.state, m.t.coin, m.bags })
      _G.UnitGUID = function() return nil end
      assert.is_nil(GC.FarmClient.Mini(100))
    end)

    it("refreshes the window on loot, toggles it on /gc farm mini, and applies it at login", function()
      init(16001)
      local calls = {}
      GC.FarmMini = {
        RefreshIfShown = function() calls[#calls + 1] = "refresh" end,
        Toggle = function() calls[#calls + 1] = "toggle" end,
        Apply = function() calls[#calls + 1] = "apply" end,
      }
      GC.FarmClient.OnLootOpen(100)
      assert.same({ "refresh" }, calls)
      GC.FarmClient.Slash("mini")
      GC.FarmClient.Slash(" MINI ")
      assert.same({ "refresh", "toggle", "toggle" }, calls)
      assert.same({}, printed)
      GC.FarmClient.OnEnteringWorld(false)
      assert.equal("apply", calls[#calls])
      GC.FarmMini = nil
      GC.FarmClient.OnLootClosed()
      GC.FarmClient.OnLootOpen(200)                                -- without the window: nothing breaks
    end)
  end)

  it("does nothing away from WoW: Forever, and writes nothing to the save", function()
    init(120007)
    GC.FarmClient.OnLootOpen(100)
    GC.FarmClient.OnSlotCleared(1, 100)
    GC.FarmClient.OnPoll(150)
    GC.FarmClient.OnEnteringWorld(true)
    GC.FarmClient.Slash("")
    assert.same({}, db)
    assert.same({}, printed)
  end)
end)

describe("the farm session's wiring", function()
  local function read(path)
    local f = assert(io.open(path))
    local text = f:read("*a")
    f:close()
    return text
  end

  it("is in WoW: Forever's TOC alone, so retail registers none of its events", function()
    local retail, forever = read("GoldCap/GoldCap.toc"), read("GoldCap/GoldCap_Camelot.toc")
    for _, file in ipairs({ "Core/ForeverFarm.lua", "Services/FarmClient_Camelot.lua", "UI/LootCard_Camelot.lua",
        "UI/SoldFarm_Camelot.lua", "Core/FarmView.lua", "UI/FarmFrame.lua", "UI/FarmMini_Camelot.lua" }) do
      assert.is_nil(retail:find(file, 1, true), file)
      assert.truthy(forever:find(file, 1, true), file)
    end
    for line in retail:gmatch("[^\n]+") do
      if line:match("%.lua$") then
        assert.is_nil(read("GoldCap/" .. line):find("LOOT_SLOT_CLEARED", 1, true), line)
      end
    end
  end)
end)
