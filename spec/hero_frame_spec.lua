local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/HeroFrame.lua: WoW: Forever's HERO tab, the owner's "variant 2" (06.12): the header, the plate,
-- the strip and the list, and the panels over its right side. What it shows is worked out by
-- Core/HeroView.lua (spec/hero_view_spec.lua); this spec reads what the tab paints and what its
-- clicks do. The real Theme and kit, the real BUY lists (Core/AppRuns.lua), the real view model, the
-- real weights and words of Core/ForeverUpgrades.lua and the real /gc mount lines
-- (Core/ForeverRoad.lua); the seams: the live service (GC.HeroClient) answers `result` on Open and
-- `ov` for Overview, and paints at once on each Request while the tab is up (its own timing is
-- spec/hero_schedule_spec.lua's and spec/hero_client_spec.lua's), GC.ForeverRoad.Snapshot `road`,
-- GC.Buy.BoughtOn `boughtOn[code]`. The window around it (GC.Sniper) and the BUY tab (GC.Buy) are
-- doubles that remember what they were asked. The widgets are spec/support/wow_frames.lua's, read
-- through W.state.
describe("HERO tab", function()
  local GC, H, restore, saved, timers, delays, prefs, result, ov, road, builds, views, toggled, windowShown
  local selected, tipShown, tipOwner, tipText, chat, host, snapshots, boughtOn, asked, wornLinks
  local tipLines, tipLink, compared, equipped, tipPoints, compareKey, alwaysCompare, gear
  local KEYS = { "UIParent", "C_Item", "C_Timer", "GameTooltip", "HandleModifiedItemClick", "UnitClass", "UnitLevel",
    "GetMoney", "RAID_CLASS_COLORS", "GetClassAtlas", "C_Texture", "C_PaperDollInfo", "GetInventorySlotInfo",
    "GetCoinTextureString", "ChatFrame_OpenChat", "InCombatLockdown", "ITEM_MOD_STRENGTH_SHORT",
    "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_DAMAGE_PER_SECOND_SHORT", "RESISTANCE0_NAME",
    "ITEM_MOD_SPIRIT_SHORT", "ITEM_MOD_BLOCK_VALUE_SHORT",
    "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_CHEST", "INVTYPE_HEAD", "INVTYPE_FINGER",
    "INVTYPE_CLOAK", "INVTYPE_HAND", "INVTYPE_FEET", "INVTYPE_WRIST", "INVTYPE_LEGS", "INVTYPE_NECK",
    "INVTYPE_SHOULDER", "INVTYPE_WAIST", "INVTYPE_RANGED", "INVTYPE_TRINKET",
    "ITEM_QUALITY_COLORS", "GetInventoryItemLink", "time", "RED_FONT_COLOR", "MenuUtil", "ForeverLevelingBiS_API",
    "GameTooltip_ShowCompareItem", "IsModifiedClick", "GetCVarBool", "GameTooltip_OnUpdate", "INVTYPE_WEAPON", "GetTime" }
  local NOW = 1800000000

  local function plain(text) return helper.plain(text) end
  local function textOf(fs) return plain(W.state(fs).text or "") end
  local function shown(widget) return W.state(widget).shown and true or false end
  local function press(widget) W.state(widget).scripts.OnClick(widget, "LeftButton", false) end
  local function enabled(button) return W.state(button).enabled end
  local function rgb(c) return { c[1], c[2], c[3] } end
  local function colourOf(fs) local c = W.state(fs).color; return c and { c[1], c[2], c[3] } end
  local function runTimers()
    local fns = timers
    timers, delays = {}, {}
    for _, fn in ipairs(fns) do fn() end
  end
  -- What a player types into a box: the text, then the client's OnTextChanged with userInput true.
  local function typeInto(box, text)
    W.state(box).text = text
    W.state(box).scripts.OnTextChanged(box, true)
  end
  -- Money as the client writes it: each coin's number and its icon, gold and silver and copper left
  -- out where they are nothing (the game's GetCoinTextureString).
  local function clientCoins(c)
    local g, s, k = math.floor(c / 10000), math.floor(c % 10000 / 100), c % 100
    local out = {}
    if g > 0 then out[#out + 1] = g .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
    if s > 0 then out[#out + 1] = s .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    if k > 0 or #out == 0 then out[#out + 1] = k .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
    return table.concat(out, " ")
  end

  -- An offer as the engine's overview hands one (spec/hero_engine_spec.lua's "Overview").
  local function offer(id, name, price, gain, why, extra)
    local o = { itemID = id, itemString = "item:" .. id, link = "|cff1eff00|Hitem:" .. id .. "::::|h[" .. name .. "]|h|r",
      version = "0", price = price, twoHand = false, gain = gain, worth = 10, perGold = gain * 10000 / price,
      diffs = { ITEM_MOD_AGILITY_SHORT = gain }, dps = gain / 10, why = why, strongest = false }
    for k, v in pairs(extra or {}) do o[k] = v end
    return o
  end

  local GROUP_AT = { HEAD = 1, NECK = 2, SHOULDER = 3, BACK = 15, CHEST = 5, WRIST = 9, HANDS = 10, WAIST = 6,
    LEGS = 7, FEET = 8, FINGER1 = 11, FINGER2 = 12, MAINHAND = 16, OFFHAND = 17, RANGED = 18 }
  local ORDER = { "HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "WRIST", "HANDS", "WAIST", "LEGS", "FEET",
    "FINGER1", "FINGER2", "MAINHAND", "OFFHAND", "RANGED" }
  local LABEL = { HEAD = "INVTYPE_HEAD", NECK = "INVTYPE_NECK", SHOULDER = "INVTYPE_SHOULDER", BACK = "INVTYPE_CLOAK",
    CHEST = "INVTYPE_CHEST", WRIST = "INVTYPE_WRIST", HANDS = "INVTYPE_HAND", WAIST = "INVTYPE_WAIST",
    LEGS = "INVTYPE_LEGS", FEET = "INVTYPE_FEET", FINGER1 = "INVTYPE_FINGER", FINGER2 = "INVTYPE_FINGER",
    MAINHAND = "INVTYPE_WEAPONMAINHAND", OFFHAND = "INVTYPE_WEAPONOFFHAND", RANGED = "INVTYPE_RANGED" }

  -- An overview: every compared slot "none" unless given, then the four not compared; the set's
  -- totals from its "set" offers, as the engine adds them up. A fifth of 5g to spend.
  local function overview(slots, extra)
    local o = { slots = {}, loading = 0, budget = 10000, money = 50000, share = 20, items = 3703 }
    local cost, count = 0, 0
    for _, key in ipairs(ORDER) do
      local s = { slot = GROUP_AT[key], group = key, labelKey = LABEL[key] }
      for k, v in pairs(slots[key] or { reason = "none" }) do s[k] = v end
      if s.offer and s.offer.why == "set" then cost, count = cost + s.offer.price, count + 1 end
      o.slots[#o.slots + 1] = s
    end
    for _, n in ipairs({ { 4, "INVTYPE_BODY" }, { 13, "INVTYPE_TRINKET" }, { 14, "INVTYPE_TRINKET" }, { 19, "INVTYPE_TABARD" } }) do
      o.slots[#o.slots + 1] = { slot = n[1], labelKey = n[2], reason = "not_compared" }
    end
    o.set = { cost = cost, gain = 0, count = count, left = o.budget - cost }
    for k, v in pairs(extra or {}) do o[k] = v end
    return o
  end

  -- A level 21 rogue: a cloak, a chest piece and a ring in the set, gloves the budget buys alone,
  -- boots over the budget, the same ring for the second finger, bracers in the bags, a belt a level
  -- ahead, the trinkets not compared.
  local function aWorld()
    return overview({
      BACK = { worn = "|cff1eff00|Hitem:9015::::|h[Old Cloak]|h|r", offer = offer(101, "Webwing Cloak", 1000, 5, "set") },
      CHEST = { worn = "|cff1eff00|Hitem:9005::::|h[Old Tunic]|h|r", offer = offer(102, "Prospector's Chestpiece", 4000, 8, "set") },
      HANDS = { worn = "|cff1eff00|Hitem:9010::::|h[Old Gloves]|h|r", offer = offer(103, "Bristlebark Gloves", 2000, 3, "budget") },
      FEET = { reason = "over_budget", cheapest = 18000, dearer = offer(104, "Feet of the Lynx", 18000, 9, "over") },
      FINGER1 = { offer = offer(105, "Demon Band", 1500, 4, "set") },
      FINGER2 = { offer = offer(105, "Demon Band", 1500, 4, "budget") },
      WRIST = { worn = "|cff1eff00|Hitem:9009::::|h[Old Bracers]|h|r", reason = "in_bags",
        bag = { link = "|cff1eff00|Hitem:106::::|h[Forest Leather Bracers]|h|r", itemID = 106, gain = 6, gainPct = 60,
          diffs = { ITEM_MOD_AGILITY_SHORT = 5 }, dps = 0.6 } },
      WAIST = { reason = "needs_level", level = 22 },
    })
  end

  -- The rogue's DPS model as far as the window reads it (30 DPS now), its spec read from its talents.
  local function aResult()
    return { at = NOW - 240, loading = 0, slots = {}, source = "goldcap", style = "sinister",
      model = { K = 7, base = 25, crit = 0.2, per = { AP = 0.1, STR = 0.1, AGI = 0.2 } },
      heroSpec = { spec = "combat", role = "melee", points = { 0, 12, 0 }, name = "Combat", at = 2, answered = true,
        names = { "Assassination", "Combat", "Subtlety" }, icons = { 132292, 132090, 132320 } } }
  end

  -- The service's driver, as far as the set's stats read it: what is worn by slot and what each item
  -- gives (nil: the client has not answered). `worn` and `stats` by itemID.
  local function gearDriver(worn, stats)
    return { worn = worn, given = stats,
      equipped = function(slot) return worn[slot] and "item:" .. worn[slot] or nil end,
      stats = function(link) return stats[tonumber(link:match("item:(%d+)"))] end }
  end

  -- What aWorld's rogue wears, a trinket with it, and what its set brings: agility, stamina and armor
  -- up, spirit down, strength as it was.
  local function aGear()
    return gearDriver({ [15] = 9015, [5] = 9005, [10] = 9010, [9] = 9009, [13] = 9013 }, {
      [9015] = { ITEM_MOD_AGILITY_SHORT = 2, ITEM_MOD_SPIRIT_SHORT = 4 },
      [9005] = { ITEM_MOD_STAMINA_SHORT = 3, RESISTANCE0_NAME = 100 }, [9010] = { ITEM_MOD_STRENGTH_SHORT = 3 },
      [9009] = {}, [9013] = { ITEM_MOD_STAMINA_SHORT = 5 },
      [101] = { ITEM_MOD_AGILITY_SHORT = 5 }, [105] = { ITEM_MOD_AGILITY_SHORT = 4 },
      [102] = { ITEM_MOD_AGILITY_SHORT = 8, ITEM_MOD_STAMINA_SHORT = 5, RESISTANCE0_NAME = 140 } })
  end

  local function run() return prefs.heroList and GC.AppRuns.Get(prefs.heroList) or nil end
  local function linesOf()
    local out = {}
    for _, line in ipairs(run() and run().lines or {}) do out[#out + 1] = { i = line.i, q = line.q, ver = line.ver } end
    return out
  end
  local function top() return H._view.top end
  local function plate() return H._view.plate end
  local function strip() return H._view.strip end
  local function list() return H._view.list end
  local function panel(key) return H._view.panels and H._view.panels[key] end
  -- The rows the list shows, top to bottom: a piece's name, " [x]" while ticked, " *" for GoldCap's
  -- pick; "~<slot>" for a slot still weighed.
  local function rowsShown()
    local out = {}
    for _, row in ipairs(list().rows) do
      if shown(row) then
        local mark = row.data.kind == "skeleton" and "~" .. textOf(row.slot) or textOf(row.name)
        if row.data.kind == "offer" and row.box.ticked then mark = mark .. " [x]" end
        if row.data.kind ~= "skeleton" and shown(row.star) then mark = mark .. " *" end
        out[#out + 1] = mark
      end
    end
    return out
  end
  local function rowOf(name)
    for _, row in ipairs(list().rows) do
      if shown(row) and row.data.kind ~= "skeleton" and textOf(row.name) == name then return row end
    end
  end
  local function statsShown(p)
    local out = {}
    for _, r in ipairs(p.rows) do if shown(r.frame) then out[#out + 1] = r.token end end
    return out
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    restore = W.install()
    -- Text measured as the client does: a 12-point face's width a character, scaled with the size,
    -- a colour escape taking no room and an icon escape its height.
    W.CLIENT_METRICS = true
    timers, delays, builds, views, toggled, windowShown, snapshots, boughtOn = {}, {}, 0, {}, false, true, 0, {}
    selected, tipShown, tipOwner, tipText, chat = nil, false, nil, nil, nil
    tipLines, tipLink, compared, equipped, tipPoints = {}, nil, 0, {}, {}
    -- The game compares GameTooltip's item while the compare modifier is held or alwaysCompareItems
    -- is on (TooltipUtil.ShouldDoItemComparison): neither, until a case says so.
    compareKey, alwaysCompare = false, false
    _G.IsModifiedClick = function(action) return action == "COMPAREITEMS" and compareKey end
    _G.GetCVarBool = function(name) if name == "alwaysCompareItems" then return alwaysCompare end end
    wornLinks = { [5] = "|cff1eff00|Hitem:9005::::|h[Old Tunic]|h|r" }
    _G.C_Timer = { After = function(s, fn) delays[#delays + 1] = s; timers[#timers + 1] = fn end }
    _G.UnitClass = function() return "Rogue", "ROGUE", 4 end
    _G.UnitLevel = function() return 21 end
    _G.GetMoney = function() return 50000 end
    _G.GetInventoryItemLink = function(unit, slot) return unit == "player" and wornLinks[slot] or nil end
    _G.RED_FONT_COLOR = { r = 1, g = 0.125, b = 0.125 }
    _G.RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 },
      SHAMAN = { r = 0, g = 0.44, b = 0.87 } }
    _G.GetClassAtlas = function(file) return ("classicon-%s"):format(file) end
    _G.C_Texture = { GetAtlasInfo = function(atlas)
      return (atlas:find("^classicon%-") or atlas == "auctionhouse-icon-favorite") and {} or nil
    end }
    _G.C_Item = {
      -- The player's click on Equip: what it asked for, and whether its button was still enabled then.
      EquipItemByName = function(link, slot)
        local row = H._view.list and H._view.list.rows[1]
        equipped[#equipped + 1] = { link = link, slot = slot, enabled = row and W.state(row.equip).enabled }
      end,
      GetItemIconByID = function(id) return 100000 + (tonumber(id) or 0) end,
      GetItemNameByID = function(id) return id == 555 and "Old Pick" or nil end,
      GetItemQualityByID = function() return 2 end,
    }
    _G.C_PaperDollInfo = { GetInventorySlotInfo = function(name) return 1, "slot:" .. name, false end }
    _G.GameTooltip = {
      SetOwner = function(_, owner) tipOwner = owner; tipLines, tipLink, tipText = {}, nil, nil end,
      SetHyperlink = function(_, link) tipLink = link end,
      SetText = function(_, text) tipText = text end,
      AddLine = function(_, text) tipLines[#tipLines + 1] = plain(text) end,
      ClearAllPoints = function() tipPoints = {} end,
      SetPoint = function(_, ...) tipPoints[#tipPoints + 1] = { ... } end,
      GetPoint = function(_, i) local p = tipPoints[i or 1]; if p then return unpack(p) end end,
      Show = function() tipShown = true end, Hide = function() tipShown = false end,
      IsShown = function() return tipShown end, GetOwner = function() return tipOwner end,
    }
    _G.HandleModifiedItemClick = function() return false end
    _G.GameTooltip_ShowCompareItem = function(tip) if tip == _G.GameTooltip then compared = compared + 1 end end
    _G.GetCoinTextureString = function(c) return c .. "c" end
    _G.ChatFrame_OpenChat = function(text) chat = text end
    _G.InCombatLockdown = function() return false end
    _G.time = function() return NOW end
    _G.ITEM_QUALITY_COLORS = { [1] = { r = 1, g = 1, b = 1, hex = "|cffffffff" },
      [2] = { r = 0.12, g = 1, b = 0, hex = "|cff1eff00" }, [3] = { r = 0, g = 0.44, b = 0.87, hex = "|cff0070dd" },
      [4] = { r = 0.64, g = 0.21, b = 0.93, hex = "|cffa335ee" } }
    _G.ITEM_MOD_STRENGTH_SHORT, _G.ITEM_MOD_AGILITY_SHORT, _G.ITEM_MOD_STAMINA_SHORT = "Strength", "Agility", "Stamina"
    _G.ITEM_MOD_DAMAGE_PER_SECOND_SHORT, _G.RESISTANCE0_NAME = "Damage Per Second", "Armor"
    _G.ITEM_MOD_SPIRIT_SHORT = "Spirit"
    _G.INVTYPE_WEAPONMAINHAND, _G.INVTYPE_CHEST, _G.INVTYPE_HEAD = "Main Hand", "Chest", "Head"
    _G.INVTYPE_WEAPONOFFHAND, _G.INVTYPE_FINGER, _G.INVTYPE_CLOAK, _G.INVTYPE_HAND = "Off Hand", "Finger", "Back", "Hands"
    _G.INVTYPE_FEET, _G.INVTYPE_WRIST, _G.INVTYPE_LEGS, _G.INVTYPE_NECK = "Feet", "Wrist", "Legs", "Neck"
    _G.INVTYPE_SHOULDER, _G.INVTYPE_WAIST, _G.INVTYPE_RANGED, _G.INVTYPE_TRINKET = "Shoulder", "Waist", "Ranged", "Trinket"

    GC = helper.loadModule("UI/Theme.lua", {})
    GC.db = { runs = {} }
    helper.loadModule("Core/AppRuns.lua", GC)
    helper.loadModule("Core/ForeverGear.lua", GC)
    helper.loadModule("Core/ForeverUpgrades.lua", GC)
    helper.loadModule("Core/HeroSpec.lua", GC)
    helper.loadModule("Core/HeroModels.lua", GC)
    helper.loadModule("Core/HeroView.lua", GC)
    helper.loadModule("Core/ForeverRoad.lua", GC)
    -- The guide read already: the cases below look at the tab under it (the guide's own case clears it).
    prefs = { heroGuide = true, heroShare = 20 }
    GC.ForeverScan = { Prefs = function() return prefs end }
    GC.Buy = {
      _SetLineCap = function(code, itemID, copper)
        GC.db.runLineCaps = GC.db.runLineCaps or {}
        GC.db.runLineCaps[code] = GC.db.runLineCaps[code] or {}
        GC.db.runLineCaps[code][itemID] = copper
      end,
      SelectRun = function(code) selected = code end,
      BoughtOn = function(code) return boughtOn[code] or {} end,
    }
    GC.Sniper = {
      ShowView = function(v) views[#views + 1] = v end,
      IsWindowShown = function() return windowShown end,
      Toggle = function() toggled = true; windowShown = true end,
    }
    helper.loadModule("UI/HeroFrame.lua", GC)
    H = GC.Hero
    result, ov, gear = aResult(), aWorld(), nil
    road = { money = 50000, bags = 61500, gain = 3112, gainItems = 12, cost = 1000000, level = 21, progress = 17.5 }
    -- The live service: what the tab asked of it, in order (`asked`), and a build counted for its
    -- Open and for each Request it paints.
    asked = {}
    GC.HeroClient = {
      Open = function() builds = builds + 1; asked[#asked + 1] = "open"; return result end,
      Close = function() asked[#asked + 1] = "close" end,
      Result = function() return result end,
      Overview = function() return ov end,
      Driver = function() return gear end,
      Request = function(why)
        asked[#asked + 1] = why
        if H.IsShown() then
          builds = builds + 1
          H.Render(result, NOW)
        end
      end,
      OnItemInfo = function(id) asked[#asked + 1] = "iteminfo " .. tostring(id) end,
      OnFlbChanged = function() asked[#asked + 1] = "flb" end,
    }
    GC.ForeverRoad.Snapshot = function() snapshots = snapshots + 1; return road end
    host = CreateFrame("Frame")
    host.heroTab = CreateFrame("Button", nil, host)                -- the rail's HERO tab (UI/SniperFrame.lua)
    -- The geometry UI/SniperFrame.lua hands every tab, at the default window (720 x 600).
    W.state(host).width, W.state(host).height = 720, 600
    H.Attach(host, { panelLeft = 88, panelRightInset = 32, top = -36, bottom = 12, rowWidth = 600, rowHeight = 32 })
    W.state(H._view.container).width = 600
    W.state(H._view.container).height = 552
  end)

  after_each(function()
    W.CLIENT_METRICS = false
    restore()
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  describe("the tab", function()
    it("builds hidden over the Deals list's region and waits for the first Show", function()
      local c = H._view.container
      assert.equal(host, c:GetParent())
      assert.is_false(shown(c))
      assert.same({ "TOPLEFT", host, "TOPLEFT", 88, -36 }, W.state(c).points[1])
      assert.same({ "BOTTOMRIGHT", host, "BOTTOMRIGHT", -32, 12 }, W.state(c).points[2])
      assert.is_nil(H._view.top)
      assert.is_false(H.IsShown())
      H.Show()
      assert.is_true(H.IsShown())
      assert.equal(1, builds)
      H.Hide()
      assert.is_false(H.IsShown())
    end)

    it("takes its height from the window until the client lays it out", function()
      assert.equal(552, H._view.height)
    end)

    it("opens away from the auction house", function()
      windowShown = false
      H.Open()
      assert.is_true(toggled)
      assert.equal("hero", views[#views])
      toggled = false
      H.Open()                                                      -- already up: no second toggle, which would hide it
      assert.is_false(toggled)
      assert.equal("hero", views[#views])
    end)

    it("says what HERO is for under the cursor on its rail tab", function()
      W.state(host.heroTab).hooks.OnEnter(host.heroTab)
      assert.equal("HERO: gear upgrades for your character from the auction house", tipText)
      assert.equal(host.heroTab, tipOwner)
    end)
  end)

  describe("the header", function()
    it("names the class, its level and spec with the points per tree, and opens the weights", function()
      W.state(H._view.container).width = 900
      H.Show()
      local t = top()
      assert.equal("Rogue · level 21", textOf(t.name))
      assert.equal("classicon-rogue", W.state(t.classIcon).atlas)
      assert.same({ 1, 0.96, 0.41, 1 }, W.state(t.classEdge).color)
      assert.equal("Combat (0 / 12 / 0)", textOf(t.spec))
      -- The words, then the kit's caret drawn in their line.
      local words, caret = textOf(t.weights.text):match("^(.-) (|T.-|t)$")
      assert.equal("Choose stats", words)
      assert.truthy(caret:find("icons.png", 1, true))
      assert.equal("?", textOf(t.help.text))
      press(t.weights)
      assert.equal("weights", H._state.panel)
    end)

    it("shows the gold toward a mount and a bar of the gold and the bags, and opens its panel", function()
      W.state(H._view.container).width = 900
      H.Show()
      local chip = top().mount
      assert.equal("MOUNT AT 40", textOf(chip.label))
      assert.equal("111500c of 1000000c", textOf(chip.value))
      local w = W.state(chip.bar).width
      assert.near(w * 0.05, W.state(chip.bar.gold).width, 1e-6)
      assert.near(w * 0.0615, W.state(chip.bar.bags).width, 1e-6)
      press(chip.frame)
      assert.equal("mount", H._state.panel)
    end)

    it("offers each share of the gold, lowest first, the one in force gold, and says what it comes to", function()
      H.Show()
      local labels = {}
      for _, b in ipairs(top().shares) do labels[#labels + 1] = textOf(b.text) end
      assert.same({ "10%", "20%", "50%", "All" }, labels)
      assert.same(rgb(GC.Kit.Tokens.color.primaryText), colourOf(top().shares[2].text))
      assert.same(rgb(GC.Kit.Tokens.color.text3), colourOf(top().shares[3].text))
      assert.equal("up to 10000c of 50000c", textOf(top().upto))
      builds = 0
      press(top().shares[3])
      assert.equal(50, prefs.heroShare)
      assert.equal("share", asked[#asked])
      assert.equal(1, builds)
      press(top().shares[4])
      assert.is_nil(prefs.heroShare)                               -- the whole purse: no choice at all
    end)
  end)

  describe("the plate", function()
    it("says what the set adds, the DPS before and after, what it costs and what is left", function()
      H.Show()
      local p = plate()
      assert.is_true(shown(p.frame))
      assert.equal("BEST SET FOR YOUR GOLD", textOf(p.label))
      assert.equal("+1.7 DPS", textOf(p.big))
      assert.equal("Your DPS 30.0 → 31.7 (+6%)", textOf(p.your))
      assert.equal("3 upgrades for 6500c", textOf(p.count))
      assert.equal("3500c left of the budget", textOf(p.left))
      assert.equal("Add 3 to BUY list", textOf(p.add.text))
      assert.is_true(enabled(p.add))
      assert.is_false(enabled(p.open))                              -- nothing on the list yet
      assert.is_false(shown(p.held))
    end)

    it("adds up the pieces the list makes, names the set the player's, and says what runs over the budget", function()
      H.Show()
      press(rowOf("Bristlebark Gloves").box)                       -- gloves beyond GoldCap's set
      local p = plate()
      assert.equal("YOUR SET", textOf(p.label))
      assert.equal("4 upgrades for 8500c", textOf(p.count))
      assert.equal("One of them on your BUY list for 2000c", textOf(p.held))
      assert.equal("1500c left of the budget", textOf(p.left))
      -- What the player has chosen to spend, under the set's cost and over what is left (owner, 06.12).
      local r = H._view.rects
      assert.is_true(r["plate.count"].y < r["plate.held"].y and r["plate.held"].y < r["plate.left"].y)
      press(rowOf("Webwing Cloak").box)                            -- and GoldCap's cloak
      assert.equal("2 of them on your BUY list for 3000c", textOf(plate().held))
      press(rowOf("Webwing Cloak").box)
      assert.same(rgb(GC.Theme.color.fgMuted), colourOf(p.left))
      assert.equal("+2.0 DPS", textOf(p.big))
      ov.budget = 8000
      H.Render(result, NOW)
      assert.equal("500c over the budget", textOf(plate().left))
      assert.same(rgb(GC.Theme.color.amber), colourOf(plate().left))
      press(rowOf("Bristlebark Gloves").box)
      assert.equal("BEST SET FOR YOUR GOLD", textOf(plate().label))
      assert.equal("3 upgrades for 6500c", textOf(plate().count))
      assert.equal("1500c left of the budget", textOf(plate().left))
      assert.is_false(shown(plate().held))
    end)

    it("puts the set on the Upgrades list, each line capped, and then says it is there", function()
      H.Show()
      press(plate().add)
      assert.same({ { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" } }, linesOf())
      assert.equal("Upgrades", run().name)
      assert.same({ [101] = 1050, [105] = 1575, [102] = 4200 }, GC.db.runLineCaps[run().code])
      local p = plate()
      assert.truthy(textOf(p.add.text):find("On your BUY list", 1, true))
      assert.equal("All of them on your BUY list", textOf(p.held))   -- the line above says what
      assert.is_false(enabled(p.add))
      assert.is_true(enabled(p.open))
      press(p.open)
      assert.equal(run().code, selected)
      assert.equal("buy", views[#views])
    end)

    it("says the gain in points without the DPS model, and as a score by Forever Leveling BiS", function()
      result.model = { kind = "role", role = "healer", K = 0.2, weights = {} }
      H.Show()
      assert.equal("+17.0 points", textOf(plate().big))
      assert.is_false(shown(plate().your))
      assert.equal("POINTS", textOf(list().heads[3]))
      result.source = "flbis"
      H.Render(result, NOW)
      assert.equal("+17.0 Forever Leveling BiS score", textOf(plate().big))
      assert.equal("SCORE", textOf(list().heads[3]))
    end)

    it("says when nothing fits the share, and what a stale scan or items left mean", function()
      ov = overview({})
      H.Show()
      assert.equal("Nothing on the auction house fits 20% of your gold yet.", textOf(plate().your))
      assert.is_false(shown(plate().add))
      result.stale = true
      ov.loading = 3
      H.Render(result, NOW)
      assert.equal("Scan again to read each version's own stats. Items still loading: 3. Open this again in a moment.",
        textOf(plate().note))
    end)

    it("makes way for the service's progress while it weighs", function()
      ov.slots[3].reason = "loading"                                 -- the shoulders
      result.partial = true
      H.Show()
      assert.is_false(shown(plate().frame))
      local w = H._view.weigh
      assert.is_true(shown(w.frame))
      assert.equal("WEIGHING THE AUCTION HOUSE", textOf(w.title))
      assert.equal("14 of 15 slots", textOf(w.count))
      assert.equal("Scan 4m ago · 3,703 items", textOf(w.age))
      assert.equal("Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing"
        .. " freezes, and closing HERO stops it.", textOf(w.text))
      assert.near(14 / 15, W.state(w.bar.fill).width / W.state(w.bar).width, 0.01)
      -- The slots weighed show their rows, the rest a skeleton in its own place.
      local rows = rowsShown()
      assert.equal("~Shoulder", rows[2])
      -- Done: the plate again.
      result.partial = nil
      ov.slots[3].reason = "none"
      H.Render(result, NOW)
      assert.is_true(shown(plate().frame))
      assert.is_false(shown(w.frame))
    end)

    it("says why there is nothing to weigh", function()
      local CASES = {
        { { slots = {}, loading = 0, noScan = true }, "No scan with gear in it yet. Open the auction house and let GoldCap scan it." },
        { { slots = {}, loading = 0, noStats = true }, "This client does not report item stats, so GoldCap cannot compare gear." },
        { { slots = {}, loading = 0, noWeights = true },
          "No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5" },
      }
      ov = nil
      H.Show()
      for _, case in ipairs(CASES) do
        H.Render(case[1], NOW)
        assert.is_true(shown(H._view.message.frame))
        assert.is_false(shown(plate().frame))
        assert.equal(case[2], textOf(H._view.message.text))
      end
    end)
  end)

  describe("the set's stats", function()
    local requested, uncached
    local function enter(f) W.state(f).scripts.OnEnter(f) end
    local function leave(f) W.state(f).scripts.OnLeave(f) end
    local function card() return H._view.setCard end
    local function cardShown() return card() ~= nil and shown(card().frame) end
    -- The plate's line: what is shown, in order, the icons left out.
    local function changes()
      local out = {}
      for _, fs in ipairs(plate().changes) do if shown(fs) then out[#out + 1] = (textOf(fs):gsub("|T.-|t ", "")) end end
      return out
    end
    -- The card's stat lines: "name: was > now (change)", the parts shown.
    local function lines()
      local out = {}
      for _, l in ipairs(card().stats) do
        if shown(l.name) then
          local t = textOf(l.name):gsub("|T.-|t ", "") .. ":"
          if shown(l.was) then t = t .. " " .. textOf(l.was) .. " >" end
          if shown(l.now) then t = t .. " " .. textOf(l.now) end
          if shown(l.change) then t = t .. " (" .. textOf(l.change) .. ")" end
          assert.equal(shown(l.was), shown(l.caret))
          assert.equal(shown(l.change), shown(l.arrow))
          out[#out + 1] = t
        end
      end
      return out
    end
    before_each(function()
      gear, requested, uncached = aGear(), {}, {}
      _G.C_Item.IsItemDataCachedByID = function(id) return not uncached[id] end
      _G.C_Item.RequestLoadItemDataByID = function(id) requested[#requested + 1] = id end
    end)

    it("says on the plate what the set changes in all, each stat after its own icon, a loss in red", function()
      H.Show()
      assert.same({ "+15 Agility", "+2 Stamina", "-4 Spirit", "+40 Armor" }, changes())
      local raw = W.state(plate().changes[1]).text
      assert.truthy(raw:find("Interface\\Icons\\Spell_Holy_BlessingOfAgility", 1, true))
      assert.truthy(raw:find(GC.Util.Colored(GC.Theme.color.green, "+15 Agility"), 1, true))
      assert.truthy(W.state(plate().changes[3]).text:find(GC.Util.Colored(GC.Theme.color.red, "-4 Spirit"), 1, true))
      assert.is_true(shown(plate().changeRule))
      assert.is_false(shown(plate().more))
      -- One line here, under the columns and inside the plate.
      local r = H._view.rects
      assert.equal(r["plate.change1"].y, r["plate.change4"].y)
      for _, part in ipairs({ "plate.your", "plate.left", "plate.open" }) do
        assert.is_true(r["plate.change1"].y >= r[part].y + r[part].h, part)
      end
      assert.is_true(r["plate.change1"].y + r["plate.change1"].h < r.plate.y + r.plate.h)
    end)

    it("follows the player's own choices, and says nothing where the set moves no stat", function()
      H.Show()
      gear.given[103] = { ITEM_MOD_STRENGTH_SHORT = 1, ITEM_MOD_AGILITY_SHORT = 1 }
      press(rowOf("Bristlebark Gloves").box)
      assert.same({ "-2 Strength", "+16 Agility", "+2 Stamina", "-4 Spirit", "+40 Armor" }, changes())
      local tall = H._view.rects.plate.h
      for id in pairs(gear.given) do gear.given[id] = {} end
      H.Render(result, NOW)
      assert.same({}, changes())
      assert.is_false(shown(plate().changeRule))
      assert.is_true(H._view.rects.plate.h < tall)
      gear = nil                                                     -- a client that reports no item stats
      H.Render(result, NOW)
      assert.same({}, changes())
      enter(plate().frame)
      assert.is_false(cardShown())
    end)

    it("shows every stat of everything worn under the cursor: now, with the set on, the change", function()
      H.Show()
      enter(plate().frame)
      assert.is_true(cardShown())
      assert.equal("TOOLTIP", W.state(card().frame).strata)
      assert.is_false(card().frame:IsMouseEnabled())
      assert.equal("All your gear", textOf(card().title))
      assert.equal("Each stat now and with the set on", textOf(card().sub))
      assert.equal("What the gear itself gives, without talents and buffs.", textOf(card().foot))
      assert.same({ "Strength: 3", "Agility: 2 > 17 (15)", "Stamina: 8 > 10 (2)", "Spirit: 4 > 0 (4)", "Armor: 100 > 140 (40)" },
        lines())
      -- Up green, down red, a stat that stays dim.
      local l = card().stats
      assert.same(rgb(GC.Theme.color.fgDim), colourOf(l[1].name))
      assert.same(rgb(GC.Theme.color.fgDim), colourOf(l[1].now))
      assert.same(rgb(GC.Theme.color.green), colourOf(l[2].change))
      assert.same(rgb(GC.Theme.color.red), colourOf(l[4].change))
      assert.same(rgb(GC.Theme.color.fgMuted), colourOf(l[4].name))
      leave(plate().frame)
      assert.is_false(cardShown())
      assert.is_nil(H._view.hover)
    end)

    it("keeps the card up to date while the cursor stays, one hover at a time, gone with the plate or the tab", function()
      H.Show()
      enter(plate().frame)
      gear.given[101].ITEM_MOD_AGILITY_SHORT = 6
      H.Render(result, NOW)
      assert.is_true(cardShown())
      assert.equal("Agility: 2 > 18 (16)", lines()[2])
      enter(rowOf("Webwing Cloak"))                                  -- a piece's card takes its place
      assert.is_false(cardShown())
      assert.is_true(shown(H._view.card.frame))
      enter(plate().frame)
      assert.is_true(cardShown())
      assert.is_false(shown(H._view.card.frame))
      local full = ov
      ov = overview({})                                              -- nothing fits the gold any more
      H.Render(result, NOW)
      assert.is_false(cardShown())
      ov = full
      H.Render(result, NOW)
      enter(plate().frame)
      assert.is_true(cardShown())
      H.Hide()
      assert.is_false(cardShown())
    end)

    it("waits for a piece the client has not loaded: asks for it once and says the totals when it comes", function()
      local trinket = gear.given[9013]
      gear.given[9013], uncached[9013] = nil, true
      H.Show()
      H.Render(result, NOW)
      assert.same({ 9013 }, requested)
      assert.same({}, changes())
      enter(plate().frame)
      assert.is_false(cardShown())
      gear.given[9013], uncached[9013] = trinket, nil
      H.OnItemInfo(9013)
      runTimers()
      assert.same({ "+15 Agility", "+2 Stamina", "-4 Spirit", "+40 Armor" }, changes())
    end)

    it("gives the changes two lines at most, then says how many more there are", function()
      local KEYS14 = { "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_INTELLECT_SHORT",
        "ITEM_MOD_SPIRIT_SHORT", "RESISTANCE0_NAME", "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_CRIT_RATING_SHORT",
        "ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "ITEM_MOD_DODGE_RATING_SHORT",
        "ITEM_MOD_PARRY_RATING_SHORT", "ITEM_MOD_BLOCK_RATING_SHORT", "ITEM_MOD_BLOCK_VALUE_SHORT" }
      for i, key in ipairs(KEYS14) do gear.given[101][key] = 10 + i end
      for _, width in ipairs({ 520, 600 }) do
        W.state(H._view.container).width = width
        H.Show()
        local said, r, ys, n = changes(), H._view.rects, {}, 0
        assert.is_true(shown(plate().more))
        assert.equal((#KEYS14 - #said) .. " more stats", textOf(plate().more))
        for name, spot in pairs(r) do
          if name:find("^plate%.change") or name == "plate.more" then
            if not ys[spot.y] then ys[spot.y], n = true, n + 1 end
            assert.is_true(spot.x >= H.C.PLATE_PX and spot.x + spot.w <= width - H.C.PLATE_PX, name .. " past the plate")
          end
        end
        assert.equal(2, n)
        local last = r["plate.change" .. #said]
        assert.equal(last.y, r["plate.more"].y)
        assert.is_true(r["plate.more"].x >= last.x + last.w)
        enter(plate().frame)
        assert.equal(#KEYS14, #lines())                              -- the card has them all
        leave(plate().frame)
      end
    end)

    it("says one stat left out in the singular", function()
      -- Short ones into the second line, then one too long for what is left of it.
      _G.ITEM_MOD_BLOCK_VALUE_SHORT = ("Block value of every shield "):rep(2)
      for _, key in ipairs({ "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_CRIT_RATING_SHORT",
        "ITEM_MOD_DODGE_RATING_SHORT", "ITEM_MOD_BLOCK_VALUE_SHORT" }) do gear.given[101][key] = 110 end
      W.state(H._view.container).width = 520
      H.Show()
      assert.equal(8, #changes())
      assert.equal("1 more stat", textOf(plate().more))
    end)

    -- Nothing past the card's edge or over another part, in the longest languages.
    for _, code in ipairs({ "enUS", "deDE", "ruRU", "frFR" }) do
      it("lays the set's card inside its frame in " .. code, function()
        if code ~= "enUS" then
          local loc = helper.loadModule("Locale/Core.lua")
          helper.loadModule("Locale/" .. code .. ".lua", loc)
          local words = loc.Locales[code]
          GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        end
        _G.ITEM_MOD_SPIRIT_SHORT = "Magiewiderstand gegen Feuerschaden"
        gear.given[101].RESISTANCE0_NAME = 12345
        H.Show()
        enter(plate().frame)
        local c, w, h = card(), card().frame:GetWidth(), card().frame:GetHeight()
        local n = 0
        for name, r in pairs(c.rects) do
          assert.is_true(r.x >= 0 and r.x + r.w <= w + 0.001, code .. ": " .. name .. " past the card")
          assert.is_true(r.y >= 0 and r.y + r.h <= h + 0.001, code .. ": " .. name .. " under the card")
          n = n + 1
        end
        assert.is_true(n > 20)
        for i = 1, 5 do
          local name, now, was = c.rects["stat" .. i .. ".name"], c.rects["stat" .. i .. ".now"], c.rects["stat" .. i .. ".was"]
          assert.is_true(name.x + name.w < (was or now).x, code .. ": a name runs into its numbers")
        end
        assert.is_true(c.rects.foot.y > c.rects["stat5.name"].y + c.rects["stat5.name"].h)
      end)
    end
  end)

  describe("the strip", function()
    it("shows every slot as the character sheet reads it, what is worn there, and a word under it", function()
      H.Show()
      local slots = strip().slots
      assert.equal(17, #slots)
      local order = {}
      for i, b in ipairs(slots) do order[i] = b.cell.slot end
      assert.same({ 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }, order)
      -- What is worn, in its quality's edge; the head's empty art.
      assert.equal(100000 + 9005, W.state(slots[5].icon.icon).file)
      assert.equal("slot:HeadSlot", W.state(slots[1].icon.icon).file)
      -- Badges: the set's cloak not on the list grey, the bags gold, a level ahead amber.
      local function badge(i) return shown(slots[i].badge) and textOf(slots[i].badge) or nil end
      assert.same({ "+0.5", "+0.8", "bags", "+0.3", "lvl 22" }, { badge(4), badge(5), badge(6), badge(7), badge(8) })
      assert.same(rgb(GC.Theme.color.fgMuted), colourOf(slots[4].badge))
      assert.same(rgb(GC.Theme.color.goldHi), colourOf(slots[6].badge))
      assert.same(rgb(GC.Theme.color.amber), colourOf(slots[8].badge))
      assert.is_nil(badge(1))
      assert.is_nil(badge(10))                                      -- over the budget: no word, a row
      -- The trinkets not compared, dimmed (darkened, KP.DimIcon).
      assert.same({ 0.4, 0.4, 0.4, 1 }, W.state(slots[13].icon.icon).vertex)
      -- On the list: green.
      press(plate().add)
      assert.same(rgb(GC.Theme.color.green), colourOf(slots[4].badge))
    end)

    it("wraps a word wider than its slot's room instead of cutting it", function()
      W.state(H._view.container).width = 300
      H.Show()
      local b = strip().slots[8].badge                              -- "lvl 22" in 17 slots across 300
      assert.is_true(W.state(b).wordWrap)
      assert.is_true(W.state(b).width <= (300 - 16) / 16)
    end)
  end)

  describe("the list", function()
    it("lists the bag piece first, then every slot in the strip's order, the set's picks starred, each with its price", function()
      H.Show()
      assert.same({ "Forest Leather Bracers", "Webwing Cloak *", "Prospector's Chestpiece *", "Bristlebark Gloves",
        "Feet of the Lynx", "Demon Band *", "Demon Band" }, rowsShown())
      local bag = rowOf("Forest Leather Bracers")
      assert.is_true(shown(bag.bag))
      assert.is_false(shown(bag.box))
      assert.equal("In your bags: +5 Agility", textOf(bag.diffs))
      assert.equal("+0.6", textOf(bag.gain))
      local cloak = rowOf("Webwing Cloak")
      assert.equal("Back", textOf(cloak.slot))
      assert.equal("+5 Agility", textOf(cloak.diffs))
      assert.equal("+0.5", textOf(cloak.gain))
      assert.equal("1000c", textOf(cloak.price))
      assert.equal(100000 + 9015, W.state(cloak.worn.icon).file)
      assert.equal(100000 + 101, W.state(cloak.new.icon).file)
      assert.equal(1, cloak:GetAlpha())
      assert.equal(0.78, rowOf("Bristlebark Gloves"):GetAlpha())
      local boots = rowOf("Feet of the Lynx")
      assert.equal("OVER BUDGET", textOf(boots.over))
      assert.equal("slot:FeetSlot", W.state(boots.worn.icon).file)
      assert.equal("SLOT", textOf(list().heads[1]))
      assert.equal("DPS", textOf(list().heads[3]))
      assert.equal("PRICE", textOf(list().heads[4]))
    end)

    -- The icon's edge is a square of the quality's colour under the whole icon (KP.NewIcon): an icon
    -- drawn see-through showed it, and every worn green piece was a green square (owner, 06.12).
    it("draws what a row's slot wears in its own icon, darkened, never see-through over its edge", function()
      H.Show()
      local worn = { ["Webwing Cloak"] = 9015, ["Prospector's Chestpiece"] = 9005, ["Bristlebark Gloves"] = 9010,
        ["Forest Leather Bracers"] = 9009 }
      for name, id in pairs(worn) do
        local icon = W.state(rowOf(name).worn.icon)
        assert.equal(100000 + id, icon.file)
        assert.is_true(icon.alpha == nil or icon.alpha == 1, name .. ": the worn icon is see-through")
        assert.same({ 0.6, 0.6, 0.6, 1 }, icon.vertex)
      end
      -- The strip's own: never see-through either.
      for _, b in ipairs(strip().slots) do
        local icon = W.state(b.icon.icon)
        assert.is_true(icon.alpha == nil or icon.alpha == 1)
      end
    end)

    it("ticks a row on the list, puts a piece on with its box and takes it off again", function()
      H.Show()
      press(rowOf("Bristlebark Gloves").box)
      assert.same({ { i = 103, q = 1, ver = "0" } }, linesOf())
      assert.equal(2100, GC.db.runLineCaps[run().code][103])
      assert.same({ "Forest Leather Bracers", "Webwing Cloak *", "Prospector's Chestpiece *", "Bristlebark Gloves [x]",
        "Feet of the Lynx", "Demon Band *", "Demon Band" }, rowsShown())
      press(rowOf("Bristlebark Gloves").box)
      assert.same({}, linesOf())
      -- A ring listed once is on one finger, the set's.
      press(rowOf("Demon Band").box)
      assert.same({ "Forest Leather Bracers", "Webwing Cloak *", "Prospector's Chestpiece *", "Bristlebark Gloves",
        "Feet of the Lynx", "Demon Band [x] *", "Demon Band" }, rowsShown())
    end)

    it("lists what is on the list but no pick now under the rows, and takes it off from there", function()
      H.Show()
      local r = GC.AppRuns.NewList("Upgrades", {})
      prefs.heroList = r.code
      GC.AppRuns.SetLines(r.code, { { i = 555, q = 2 }, { i = 101, q = 1, ver = "0" } }, true)
      H.Render(result, NOW)
      local l = list()
      assert.equal("ON YOUR BUY LIST, NOT A PICK NOW", textOf(l.staleHead))
      assert.is_true(shown(l.stale[1]))
      assert.equal("Old Pick x2", textOf(l.stale[1].name))
      assert.is_true(l.stale[1].box.ticked)
      assert.equal("Webwing Cloak [x] *", rowsShown()[2])
      assert.equal("Add 2 to BUY list", textOf(plate().add.text))
      press(l.stale[1].box)
      assert.same({ { i = 101, q = 1, ver = "0" } }, linesOf())
      assert.is_false(shown(l.staleHead))
      assert.is_false(shown(l.stale[1]))
    end)

    it("names the slot and the stats in the client's own words, wrapping every one", function()
      H.Show()
      local cloak = rowOf("Webwing Cloak")
      assert.is_true(W.state(cloak.name).wordWrap)
      assert.is_true(W.state(cloak.diffs).wordWrap)
      assert.is_true(W.state(cloak.slot).wordWrap)
      local q = GC.Theme.QualityColor(101)
      assert.same({ q.r, q.g, q.b }, colourOf(cloak.name))
    end)
  end)

  describe("hover and click", function()
    local function enter(f) W.state(f).scripts.OnEnter(f) end
    local function leave(f) W.state(f).scripts.OnLeave(f) end
    local function lit(f) return shown(f.light) end
    local function slotOf(inv)
      for _, b in ipairs(strip().slots) do if b.cell.slot == inv then return b end end
    end
    local function card() return H._view.card and H._view.card.frame end
    local function cardShown() return card() ~= nil and shown(card()) end
    local function itemTip() return H._view.itemTip end
    local function worn() return H._view.wornTip end
    local function isShown(tip) return tip ~= nil and shown(tip) end
    local function owner() return H._view.hover and H._view.hover.owner end
    -- What the card says, top to bottom and left to right: "part: text", its rules and icons left out.
    local function say()
      local c = H._view.card
      local order = {}
      for name, r in pairs(c.rects) do
        if not name:find("^rule") and name ~= "icon" and name ~= "wornIcon" then order[#order + 1] = { name = name, r = r } end
      end
      table.sort(order, function(a, b)
        if a.r.y ~= b.r.y then return a.r.y < b.r.y end
        return a.r.x < b.r.x
      end)
      local out = {}
      local function regionOf(name)
        if name == "chip" then return c.chip.text end
        local i, field = name:match("^stat(%d+)%.(%a+)$")
        if i then return c.stats[tonumber(i)][field] end
        if name == "hint1" or name == "hint2" then return c.hints[tonumber(name:sub(5))] end
        if name == "name" then return shown(c.name) and c.name or c.nameSmall end
        return c[name]
      end
      for _, e in ipairs(order) do
        out[#out + 1] = e.name .. ": " .. plain(W.state(regionOf(e.name)).text or ""):gsub("|T.-|t ?", "")
      end
      return out
    end
    local function said(part)
      for _, line in ipairs(say()) do
        local name, text = line:match("^(.-): (.*)$")
        if name == part then return text end
      end
    end
    local function shift(down)
      compareKey = down
      local keys = H._view.keys
      W.state(keys).scripts.OnEvent(keys, "MODIFIER_STATE_CHANGED", "LSHIFT", down and 1 or 0)
    end
    -- What the client tells of items: their kind (GetItemInfoInstant), a weapon's damage per second
    -- (GetItemStats), and which it has not loaded yet.
    local INSTANT = { [101] = { "INVTYPE_CLOAK", "Cloth", 4 }, [102] = { "INVTYPE_CHEST", "Leather", 4 },
      [103] = { "INVTYPE_HAND", "Leather", 4 }, [104] = { "INVTYPE_FEET", "Leather", 4 },
      [105] = { "INVTYPE_FINGER", "Miscellaneous", 4 }, [106] = { "INVTYPE_WRIST", "Leather", 4 },
      [201] = { "INVTYPE_WEAPON", "Daggers", 2 }, [777] = { "INVTYPE_HEAD", "Leather", 4 } }
    local DPS = { [201] = 15.5, [9016] = 10 }
    local NAMES = { [777] = "Smoke Mask", [9015] = "Old Cloak" }
    local uncached, requested, common
    before_each(function()
      uncached, requested, common = {}, {}, {}
      _G.INVTYPE_WEAPON, _G.INVTYPE_CLOAK = "One-Hand", "Back"
      _G.C_Item.GetItemInfoInstant = function(item)
        local id = tonumber(tostring(item):match("item:(%d+)"))
        local i = INSTANT[id]
        if not i then return id, "Armor", "Leather", "INVTYPE_HEAD", 1, 4, 2 end
        return id, i[3] == 2 and "Weapon" or "Armor", i[2], i[1], 1, i[3], 0
      end
      _G.C_Item.GetItemStats = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = DPS[id] }
      end
      _G.C_Item.GetItemQualityByID = function(id) if not uncached[id] then return common[id] and 1 or 2 end end
      _G.C_Item.IsItemDataCachedByID = function(id) return not uncached[id] end
      _G.C_Item.GetItemNameByID = function(id) if not uncached[id] then return NAMES[id] or (id == 555 and "Old Pick") end end
      _G.C_Item.RequestLoadItemDataByID = function(id) requested[#requested + 1] = id end
    end)
    after_each(function() _G.INVTYPE_WEAPON, _G.INVTYPE_CLOAK = nil, nil end)

    it("shows the piece on GoldCap's own card beside the window: its parts in order, and no GameTooltip", function()
      GC.Tooltip = { Carriers = {} }
      local made = {}
      local create = _G.CreateFrame
      _G.CreateFrame = function(kind, name, parent, template)
        made[#made + 1] = { kind = kind, name = name, template = template }
        return create(kind, name, parent, template)
      end
      H.Show()
      local cloak = rowOf("Webwing Cloak")
      made = {}
      enter(cloak)
      _G.CreateFrame = create
      assert.is_true(cardShown())
      local own
      for _, m in ipairs(made) do
        assert.are_not.equal("GameTooltip", m.kind)
        assert.is_nil(m.template)                                   -- no tooltip template either
        if m.name == "GoldCapHeroCard" then own = m end
      end
      assert.equal("Frame", own.kind)
      assert.equal("TOOLTIP", W.state(card()).strata)
      assert.is_false(card():IsMouseEnabled())
      assert.equal(H.C.CARD_W, card():GetWidth())
      assert.is_nil(GC.Tooltip.Carriers[card()])
      -- GameTooltip is not used for the piece, and the game compares nothing.
      assert.is_false(tipShown)
      assert.is_nil(tipLink)
      assert.equal(0, compared)
      assert.is_false(isShown(itemTip()))
      assert.is_false(isShown(worn()))
      assert.equal(100000 + 101, W.state(H._view.card.icon.icon).file)
      assert.equal(100000 + 9015, W.state(H._view.card.worn.icon).file)
      -- Each part, top to bottom: the piece, the figure and the price, what it replaces, the stats,
      -- why and the hint.
      assert.equal("Webwing Cloak", said("name"))
      assert.equal("Back \194\183 Cloth", said("sub"))
      assert.equal("+0.5", said("big"))
      assert.equal("DPS", said("unit"))
      assert.equal(GC.Util.CoinText(1000), said("price"))
      assert.equal("Best set", said("chip"))
      assert.equal("Replaces Old Cloak", said("replaces"))
      assert.equal("Agility", said("stat1.name"))
      assert.equal("5", said("stat1.change"))
      assert.equal("In the best set for your gold.", said("why"))
      assert.equal("Shift: full tooltips", said("hint1"))
      assert.is_nil(said("hint2"))
      local r = H._view.card.rects
      local down = { "name", "sub", "big", "unit", "replaces", "stat1.name", "why", "hint1" }
      for i = 2, #down do
        assert.is_true(r[down[i]].y > r[down[i - 1]].y, down[i] .. " under " .. down[i - 1])
      end
      assert.is_true(r.icon.x < r.name.x)
      assert.equal(r.big.y, r.price.y)                              -- the price beside the figure,
      assert.is_true(r.price.x > r.big.x + r.big.w)                 -- on the right,
      assert.is_true(r.chip.y > r.price.y)                          -- its chip under it
      assert.is_true(r.chip.x + r.chip.w <= card():GetWidth())
      assert.same(rgb(GC.Theme.color.green), colourOf(H._view.card.big))
      assert.same(rgb(GC.Theme.color.goldHi), rgb(W.state(H._view.card.chip.text).color))
      assert.is_true(card():GetHeight() > 100)
      assert.is_true(W.state(H._view.keys).events.MODIFIER_STATE_CHANGED)
      leave(cloak)
      assert.is_false(cardShown())
      assert.is_nil(H._view.hover)
      assert.is_nil(W.state(H._view.keys).events.MODIFIER_STATE_CHANGED)
    end)

    -- The kit's arrows, never a character the client's faces lack: up green, down red.
    it("lists each stat on its own line: damage first, then gains by size, then losses, coloured and arrowed by sign", function()
      H.Show()
      ov.slots[13].worn = "|cff1eff00|Hitem:9016::::|h[Old Dagger]|h|r"
      ov.slots[13].offer = offer(201, "Assassin's Blade", 2200, 6, "budget", { diffs = {
        ITEM_MOD_STRENGTH_SHORT = -2, ITEM_MOD_AGILITY_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 1, RESISTANCE0_NAME = 9,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5.5 } })
      H.Render(result, NOW)
      enter(rowOf("Assassin's Blade"))
      assert.equal("Daggers \194\183 15.5 DPS", said("sub"))
      local c = H._view.card
      local names, changes = {}, {}
      for i = 1, 5 do
        names[i] = textOf(c.stats[i].name)
        changes[i] = plain(W.state(c.stats[i].change).text):gsub("|T.-|t ", "")
      end
      assert.same({ "Damage Per Second", "Armor", "Agility", "Stamina", "Strength" }, names)
      assert.same({ "5.5", "9", "3", "1", "2" }, changes)
      local function tint(tex) local v = W.state(tex).vertex; return { v[1], v[2], v[3] } end
      local function coordsAre(tex, name)
        local l, r, t, b = GC.Theme.IconCoords(name)
        assert.same({ l, r, t, b }, W.state(tex).texCoord)
        assert.equal(GC.Kit.Icons.file, W.state(tex).file)
      end
      for i = 1, 4 do
        coordsAre(c.stats[i].arrow, "arrowUp")
        assert.same(rgb(GC.Theme.color.green), tint(c.stats[i].arrow))
        assert.same(rgb(GC.Theme.color.green), colourOf(c.stats[i].change))
      end
      coordsAre(c.stats[5].arrow, "arrowDown")
      assert.same(rgb(GC.Theme.color.red), tint(c.stats[5].arrow))
      assert.same(rgb(GC.Theme.color.red), colourOf(c.stats[5].change))
      -- The damage, worn and new, where the client has both, the kit's caret between them.
      assert.equal("10", textOf(c.stats[1].was))
      assert.equal("15.5", textOf(c.stats[1].now))
      assert.is_true(shown(c.stats[1].caret))
      coordsAre(c.stats[1].caret, "caretRight")
      for _, part in ipairs(say()) do assert.is_nil(part:find("\226\134", 1, true)) end -- no Unicode arrow
      -- Only where the client's numbers add up to the change: what the engine says wins.
      DPS[9016] = 12
      leave(rowOf("Assassin's Blade"))
      enter(rowOf("Assassin's Blade"))
      assert.is_false(shown(H._view.card.stats[1].was))
      assert.is_false(shown(H._view.card.stats[1].caret))
      assert.is_false(shown(H._view.card.stats[1].now))
      assert.equal("5.5", textOf(H._view.card.stats[1].change))
      DPS[9016] = 10
    end)

    it("says a chance in percent, what is worn, what it brings and the change", function()
      H.Show()
      local stats = { [9016] = { ITEM_MOD_AGILITY_SHORT = 2, ITEM_MOD_CRIT_RATING_SHORT = 7 },
        [201] = { ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_CRIT_RATING_SHORT = 21 } }
      _G.C_Item.GetItemStats = function(link) return stats[tonumber(tostring(link):match("item:(%d+)"))] end
      ov.slots[13].worn = "|cff1eff00|Hitem:9016::::|h[Old Dagger]|h|r"
      ov.slots[13].offer = offer(201, "Assassin's Blade", 2200, 6, "budget", { diffs = {
        ITEM_MOD_AGILITY_SHORT = 2, ITEM_MOD_CRIT_RATING_SHORT = 1 } })
      H.Render(result, NOW)
      enter(rowOf("Assassin's Blade"))
      local s = H._view.card.stats
      assert.same({ "4", "2" }, { textOf(s[1].now), textOf(s[1].change) })
      assert.same({ "0.5%", "1.5%", "1%" }, { textOf(s[2].was), textOf(s[2].now), textOf(s[2].change) })
    end)

    it("lays the stat lines out in columns, every number under its own kind, the lines a little apart", function()
      H.Show()
      local stats = { [9016] = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STRENGTH_SHORT = 10, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 },
        [201] = { ITEM_MOD_AGILITY_SHORT = 4, ITEM_MOD_STRENGTH_SHORT = 8, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 15.5 } }
      _G.C_Item.GetItemStats = function(link) return stats[tonumber(tostring(link):match("item:(%d+)"))] end
      ov.slots[13].worn = "|cff1eff00|Hitem:9016::::|h[Old Dagger]|h|r"
      ov.slots[13].offer = offer(201, "Assassin's Blade", 2200, 6, "budget", { diffs = {
        ITEM_MOD_STRENGTH_SHORT = -2, ITEM_MOD_AGILITY_SHORT = 3, ITEM_MOD_STAMINA_SHORT = 1, RESISTANCE0_NAME = 9,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5.5 } })
      H.Render(result, NOW)
      enter(rowOf("Assassin's Blade"))
      local c, r = H._view.card, H._view.card.rects
      local edge = H.C.CARD_W - H.C.CARD_PAD
      local wasRight, nowRight, caretX, arrowX
      local withBoth = 0
      for i = 1, 5 do
        local k = "stat" .. i .. "."
        -- The change right-aligned at the edge, the arrow in one column before the widest.
        assert.equal(edge, r[k .. "change"].x + r[k .. "change"].w)
        arrowX = arrowX or r[k .. "arrow"].x
        assert.equal(arrowX, r[k .. "arrow"].x)
        assert.is_true(r[k .. "arrow"].x + r[k .. "arrow"].w <= r[k .. "change"].x)
        assert.is_true(r[k .. "name"].x + r[k .. "name"].w < arrowX)
        if r[k .. "was"] then
          withBoth = withBoth + 1
          wasRight = wasRight or r[k .. "was"].x + r[k .. "was"].w
          nowRight = nowRight or r[k .. "now"].x + r[k .. "now"].w
          caretX = caretX or r[k .. "caret"].x
          assert.equal(wasRight, r[k .. "was"].x + r[k .. "was"].w)
          assert.equal(nowRight, r[k .. "now"].x + r[k .. "now"].w)
          assert.equal(caretX, r[k .. "caret"].x)
          assert.is_true(r[k .. "name"].x + r[k .. "name"].w < r[k .. "was"].x)
          assert.is_true(wasRight < caretX and caretX + r[k .. "caret"].w < r[k .. "now"].x)
          assert.is_true(nowRight < arrowX)
        end
        if i > 1 then
          local above = "stat" .. (i - 1) .. ".name"
          assert.is_true(r[k .. "name"].y >= r[above].y + r[above].h + H.C.CARD_LINE_GAP, k .. " apart")
        end
      end
      assert.equal(3, withBoth)                     -- damage, Agility and Strength; Armor and Stamina not
      assert.is_false(shown(c.stats[2].was))
      _G.C_Item.GetItemStats = function(link)
        local id = tonumber(tostring(link):match("item:(%d+)"))
        return { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = DPS[id] }
      end
    end)

    it("says an empty slot, a bag piece's gain with no price, and a piece over the budget", function()
      H.Show()
      enter(rowOf("Demon Band"))
      assert.equal("Empty slot", said("replaces"))
      assert.equal("Best set", said("chip"))
      enter(rowOf("Forest Leather Bracers"))
      assert.equal("Replaces Old Bracers", said("replaces"))
      assert.is_nil(said("price"))
      assert.is_nil(said("chip"))
      assert.equal("Already yours: equip it, it costs nothing.", said("why"))
      enter(rowOf("Feet of the Lynx"))
      assert.equal("Over budget", said("chip"))
      assert.same(rgb(GC.Theme.color.amber), rgb(W.state(H._view.card.chip.text).color))
      assert.equal("Costs more than your budget.", said("why"))
    end)

    -- Nothing cut or past the card's edge, in the longest languages, at the least window and the
    -- default: every part inside the card, the name in at most three lines of the smaller face.
    for _, code in ipairs({ "enUS", "deDE", "ruRU", "frFR" }) do
      it("lays every part of the card inside it in " .. code .. ", at both sizes", function()
        if code ~= "enUS" then
          local loc = helper.loadModule("Locale/Core.lua")
          helper.loadModule("Locale/" .. code .. ".lua", loc)
          local words = loc.Locales[code]
          GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        end
        ov.slots[1].worn = "|cff1eff00|Hitem:9001::::|h[Helm of the Exceedingly Long Named Order of Valor]|h|r"
        ov.slots[1].offer = offer(107, "Crown of the Uncommonly Verbose Archmagus of the Falcon", 99990000, 4, "over")
        local n = 0
        for _, width in ipairs({ 520, 600 }) do
          W.state(H._view.container).width = width
          H.Show()
          for _, row in ipairs(list().rows) do
            if shown(row) and row.data.kind ~= "skeleton" then
              enter(row)
              local c, w, h = H._view.card, card():GetWidth(), card():GetHeight()
              for name, r in pairs(c.rects) do
                assert.is_true(r.x >= 0 and r.x + r.w <= w + 0.001, ("%s %s: %s ends at %.1f, past %d"):format(code, width, name, r.x + r.w, w))
                assert.is_true(r.y >= 0 and r.y + r.h <= h + 0.001, ("%s %s: %s under the card"):format(code, width, name))
                n = n + 1
              end
              -- Every one-line part as wide as its words, none cut; the name in two lines at most.
              for _, fs in ipairs({ c.big, c.price }) do
                if shown(fs) then assert.is_true(W.state(fs).width + 0.001 >= fs:GetStringWidth()) end
              end
              local nameFs = shown(c.name) and c.name or c.nameSmall
              assert.is_true(c.rects.name.h <= 2 * nameFs:GetLineHeight() + 1, code .. ": the name in more than two lines")
              leave(row)
            end
          end
        end
        assert.is_true(n > 60)
      end)
    end

    it("swaps the card for the piece's tooltip and what is worn beside it while Shift is held, and back", function()
      _G.GameTooltip_OnUpdate = function() end
      H.Show()
      local cloak = rowOf("Webwing Cloak")
      alwaysCompare = true                                          -- read nowhere
      enter(cloak)
      assert.equal(cloak, owner())
      assert.is_true(cardShown())
      shift(true)
      assert.is_false(cardShown())
      assert.is_true(isShown(itemTip()))
      assert.same({ "hyperlink", "|cff1eff00|Hitem:101::::|h[Webwing Cloak]|h|r" }, W.state(itemTip()).item)
      assert.is_true(isShown(worn()))
      assert.same({ "inventory", "player", 15 }, W.state(worn()).item)
      assert.equal("You wear", textOf(H._view.wornWords))
      -- Their own, comparing nothing; the client's data fills them in as it arrives
      -- (GameTooltip_OnUpdate runs the refresh the template only marks).
      assert.is_nil(itemTip().supportsItemComparison)
      assert.equal(_G.GameTooltip_OnUpdate, W.state(itemTip()).scripts.OnUpdate)
      assert.equal(_G.GameTooltip_OnUpdate, W.state(worn()).scripts.OnUpdate)
      assert.is_nil(cloak.UpdateTooltip)
      assert.equal(0, compared)
      shift(false)
      assert.is_true(cardShown())
      assert.is_false(isShown(itemTip()))
      assert.is_false(isShown(worn()))
      leave(cloak)
      -- Held as the cursor comes: the pair at once. An empty slot: the piece alone.
      compareKey = true
      enter(rowOf("Demon Band"))
      assert.is_false(cardShown())
      assert.is_true(isShown(itemTip()))
      assert.is_false(isShown(worn()))
      _G.GameTooltip_OnUpdate = nil
    end)

    it("shows the same from a slot of the strip, what is worn alone for a slot with nothing to buy, and says why", function()
      H.Show()
      local back = slotOf(15)
      enter(back)
      assert.is_true(cardShown())
      assert.equal(back, owner())
      assert.equal("Webwing Cloak", said("name"))
      assert.is_true(lit(rowOf("Webwing Cloak")))
      assert.is_nil(back.UpdateTooltip)
      leave(back)
      assert.is_false(cardShown())
      assert.is_false(lit(rowOf("Webwing Cloak")))
      -- The reasons, under the slot's name, in GameTooltip.
      local CASES = {
        { 6, "Waist", "Better ones need level 22: one level to go." },
        { 13, "Trinket", "GoldCap does not weigh trinket, shirt and tabard effects." },
        { 1, "Head", "Nothing on the auction house beats what you wear at your level." },
      }
      for _, case in ipairs(CASES) do
        enter(slotOf(case[1]))
        assert.equal(case[2], plain(tipText))
        assert.same({ case[3] }, tipLines)
        assert.is_false(cardShown())
      end
      enter(slotOf(8))                                              -- over the budget: its row
      assert.equal("Feet of the Lynx", said("name"))
      -- No reason and nothing to buy: what it wears, in the worn tooltip alone.
      wornLinks[1] = "|cff1eff00|Hitem:9001::::|h[Old Cap]|h|r"
      ov.slots[1].reason = nil
      H.Render(result, NOW)
      enter(slotOf(1))
      assert.is_false(cardShown())
      assert.is_true(isShown(worn()))
      assert.same({ "inventory", "player", 1 }, W.state(worn()).item)
    end)

    it("fills the card in once the client has the piece or what is worn, only while it shows that piece", function()
      uncached[777], uncached[9015] = true, true
      ov.slots[1].worn = "item:9015"
      ov.slots[1].offer = offer(777, "Smoke Mask", 3000, 4, "budget", { link = "item:777" })
      H.Show()
      local mask = rowOf("Unknown item")
      enter(mask)
      assert.equal("Unknown item", said("name"))
      assert.equal("Replaces Unknown item", said("replaces"))
      table.sort(requested)
      assert.same({ 777, 9015 }, requested)
      local before = owner()
      local function where() return W.state(card()).points[1] end
      local placed = where()
      uncached[777] = nil
      H.OnItemInfo(777)
      assert.equal("Smoke Mask", said("name"))
      assert.equal("Replaces Unknown item", said("replaces"))
      uncached[9015] = nil
      H.OnItemInfo(4242)                                            -- an item it does not wait on: nothing
      assert.equal("Replaces Unknown item", said("replaces"))
      H.OnItemInfo(9015)
      assert.equal("Replaces Old Cloak", said("replaces"))
      assert.equal(before, owner())
      assert.same(placed, where())                                  -- filled in where it stands
      assert.equal(1, #W.state(card()).points)
      -- Gone with the cursor: nothing drawn after.
      leave(mask)
      uncached[777] = true
      enter(mask)
      leave(mask)
      local lines = say()
      uncached[777] = nil
      H.OnItemInfo(777)
      assert.same(lines, say())
      assert.is_false(cardShown())
      -- Gone with the tab.
      enter(mask)
      assert.is_true(cardShown())
      H.Hide()
      assert.is_false(cardShown())
    end)

    -- A piece's colour comes first from what HERO holds: its link's own quality (Forever's |cnIQ<q>:,
    -- an older |cffRRGGBB), never the client's cache, which WoW: Forever empties all the time.
    it("colours a piece by its link's quality at the first paint, the cache empty, and asks the client for nothing", function()
      uncached[101], uncached[102] = true, true
      ov.slots[4].offer.link = "|cnIQ3:|Hitem:101::::|h[Webwing Cloak]|h|r"
      ov.slots[5].offer.link = "|cffa335ee|Hitem:102::::|h[Prospector's Chestpiece]|h|r"
      H.Show()
      assert.same({}, requested)
      local rare, epic = GC.Theme.QualityColor(3, true), GC.Theme.QualityColor(4, true)
      local cloak, chest = rowOf("Webwing Cloak"), rowOf("Prospector's Chestpiece")
      assert.same({ rare.r, rare.g, rare.b }, colourOf(cloak.name))
      assert.same({ rare.r, rare.g, rare.b, 1 }, W.state(cloak.new.edge).color)
      assert.same({ epic.r, epic.g, epic.b }, colourOf(chest.name))
      assert.same({ epic.r, epic.g, epic.b, 1 }, W.state(chest.new.edge).color)
      -- Kept for the session: what reads the cache by the id (the card, the strip) has it too.
      assert.equal(3, GC.Theme.KnownQuality(101))
      assert.same(rare, GC.Theme.QualityColor(101))
      W.state(cloak).scripts.OnEnter(cloak)
      assert.same({ rare.r, rare.g, rare.b }, colourOf(H._view.card.name))
      assert.is_nil(H._view.hover.waits[101])
      assert.same({}, requested)
    end)

    -- The last resort: a piece whose link says no quality (a bare item string), out of the cache
    -- and never seen this session: asked for once, its row painted again in its colour when it
    -- comes, the cursor on the list or not; a common piece, loaded and white, is never asked for.
    it("asks once for a row's piece nothing knows the quality of, and paints the row in its colour when it comes", function()
      uncached[103], common[102] = true, true
      ov.slots[7].offer.link = "item:103"
      ov.slots[5].offer.link = "|cffffffff|Hitem:102::::|h[Prospector's Chestpiece]|h|r"   -- common
      H.Show()
      assert.same({ 103 }, requested)
      local p0 = H._view.paints
      H.Render(result, NOW)                                         -- another paint: not asked again
      assert.same({ 103 }, requested)
      assert.equal(p0 + 1, H._view.paints)
      W.state(list().frame).mouseOver = true                        -- a fill in place paints under the cursor
      uncached[103] = nil
      H.OnItemInfo(103)
      assert.equal(p0 + 2, H._view.paints)
      local q = GC.Theme.QualityColor(103)
      local gloves = rowOf("Unknown item")
      assert.same({ q.r, q.g, q.b }, colourOf(gloves.name))
      assert.same({ q.r, q.g, q.b, 1 }, W.state(gloves.new.edge).color)
      H.OnItemInfo(103)                                             -- once only
      H.OnItemInfo(102)                                             -- the chest: loaded, white, never waited on
      H.OnItemInfo(4242)                                            -- on no row
      assert.equal(p0 + 2, H._view.paints)
      assert.same({ 103 }, requested)
      assert.same(rgb(GC.Theme.color.fg), colourOf(rowOf("Prospector's Chestpiece").name))
      -- Known now for the session: dropped from the cache again, nothing is asked.
      uncached[103] = true
      H.Render(result, NOW)
      assert.same({ 103 }, requested)
      assert.same({ q.r, q.g, q.b }, colourOf(rowOf("Unknown item").name))
    end)

    it("keeps the card through a paint while the row shows the same piece, and drops it when it does not", function()
      H.Show()
      local gloves = rowOf("Bristlebark Gloves")
      enter(gloves)
      H.Render(result, NOW)                                         -- a paint, the same piece
      assert.is_true(cardShown())
      ov.slots[7].offer = offer(108, "Other Gloves", 2000, 3, "budget")
      H.Render(result, NOW)
      assert.is_false(cardShown())
    end)

    -- Where they stand: a 1600 px screen, the hovered row's top at 500 px, the card 240 x 160, the
    -- piece 300 x 400 and what is worn 300 x 380.
    it("stands outside the window: beside it, side by side or stacked on the roomier side, over it only from its left", function()
      local SIZES = { GoldCapHeroCard = { 240, 160 }, GoldCapHeroItemTooltip = { 300, 400 },
        GoldCapHeroWornTooltip = { 300, 380 } }
      local create = _G.CreateFrame
      _G.CreateFrame = function(kind, name, parent, template)
        local f = create(kind, name, parent, template)
        if SIZES[name] then W.state(f).width, W.state(f).height = SIZES[name][1], SIZES[name][2] end
        return f
      end
      _G.UIParent = { GetRight = function() return 1600 end, GetEffectiveScale = function() return 1 end }
      local left, right = 100, 820
      function host:GetLeft() return left end
      function host:GetRight() return right end
      function host:GetEffectiveScale() return 1 end
      H.Show()
      local lf = list().frame
      function lf:GetLeft() return left + 88 end
      local cloak = rowOf("Webwing Cloak")
      function cloak:GetTop() return 500 end
      function cloak:GetBottom() return 460 end
      local function first(tip) return W.state(tip).points[1] end
      enter(cloak)
      assert.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 828, 500 }, first(card()))
      shift(true)
      assert.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 828, 500 }, first(itemTip()))
      assert.same({ "TOPLEFT", itemTip(), "TOPRIGHT", 0, 0 }, first(worn()))
      shift(false)
      leave(cloak)
      -- The window on the right: the left side.
      left, right = 1000, 1580
      enter(cloak)
      assert.same({ "TOPRIGHT", _G.UIParent, "BOTTOMLEFT", 992, 500 }, first(card()))
      shift(true)
      assert.same({ "TOPRIGHT", _G.UIParent, "BOTTOMLEFT", 992, 500 }, first(itemTip()))
      assert.same({ "TOPRIGHT", itemTip(), "TOPLEFT", 0, 0 }, first(worn()))
      shift(false)
      leave(cloak)
      -- In the middle: no side holds the pair side by side; stacked on the roomier one.
      left, right = 500, 1220
      enter(cloak)
      shift(true)
      assert.same({ "TOPRIGHT", _G.UIParent, "BOTTOMLEFT", 492, 500 }, first(itemTip()))
      assert.same({ "TOPRIGHT", itemTip(), "BOTTOMRIGHT", 0, 0 }, first(worn()))
      shift(false)
      leave(cloak)
      -- A window as wide as the screen leaves: over it from its left, the right edge at the piece
      -- column (the list's left, 88 px in, and its columns'), under the row where it fits.
      left, right = 150, 1450
      enter(cloak)
      local mainX = list().cols.mainX
      assert.same({ "TOPRIGHT", _G.UIParent, "BOTTOMLEFT", 150 + 88 + mainX - 8, 460 - 8 }, first(card()))
      _G.CreateFrame = create
    end)

    it("scrolls the list to a slot's row on a click, and leaves a modified click to the client", function()
      ov = aWorld()
      H.Show()
      local scroll = list().scroll
      W.state(scroll).verticalScrollRange = 500
      local boots = rowOf("Feet of the Lynx")
      press(slotOf(8))
      assert.equal(boots.y, scroll:GetVerticalScroll())
      scroll:SetVerticalScroll(0)
      _G.HandleModifiedItemClick = function() return true end
      wornLinks[8] = "|cff1eff00|Hitem:9008::::|h[Old Boots]|h|r"
      H.Render(result, NOW)
      press(slotOf(8))
      assert.equal(0, scroll:GetVerticalScroll())
    end)

    it("puts out every light at a paint", function()
      H.Show()
      enter(rowOf("Webwing Cloak"))
      H.Render(result, NOW)
      assert.is_false(lit(slotOf(15)))
    end)
  end)

  -- Nothing moves under the cursor: the service's answers wait while it is over the tab, come at
  -- most once a second, and the player's own clicks paint at once.
  describe("stability", function()
    local t
    local function paints() return H._view.paints or 0 end
    -- The cursor over the list's card (the tab around it too), or over the tab outside the list.
    local function over(v)
      W.state(H._view.list.frame).mouseOver = v
      W.state(H._view.container).mouseOver = v
    end
    local function overTab(v) W.state(H._view.container).mouseOver = v end
    local function frame() local w = H._view.watch; W.state(w).scripts.OnUpdate(w, 0.016) end
    local function watching() return H._view.watch ~= nil and W.state(H._view.watch).scripts.OnUpdate ~= nil end
    before_each(function()
      t = 100
      _G.GetTime = function() return t end
    end)
    after_each(function() _G.GetTime = nil end)

    it("keeps every row in its place across answers that change what they are worth", function()
      H.Show()
      local before = rowsShown()
      t = t + 5
      for _, s in ipairs(ov.slots) do
        if s.offer then s.offer.perGold, s.offer.gain = 1 / s.offer.perGold, s.offer.gain * 2 end
      end
      H.Render(result, NOW)
      assert.same(before, rowsShown())
    end)

    it("paints an answer that keeps every row's piece at once, the cursor on the list or not", function()
      H.Show()
      local p0 = paints()
      over(true)
      t = t + 5
      ov.slots[4].offer.dps = 0.9                                   -- the cloak's figure moves, its piece stays
      H.Render(result, NOW)
      assert.equal(p0 + 1, paints())
      assert.equal("+0.9", textOf(rowOf("Webwing Cloak").gain))
      assert.is_false(watching())
    end)

    it("fills a skeleton in place under the cursor, the weigh line moving with it", function()
      result.partial = true
      ov.slots[3].reason, ov.slots[3].offer = "loading", nil
      H.Show()
      local before = rowsShown()
      local p0 = paints()
      over(true)
      t = t + 5
      ov.slots[3].reason, ov.slots[3].offer = nil, offer(103, "Bristlebark Gloves", 2000, 3, "budget")
      H.Render(result, NOW)
      assert.equal(p0 + 1, paints())
      assert.is_false(watching())
      assert.are_not.same(before, rowsShown())
      assert.is_truthy(rowOf("Webwing Cloak"))
    end)

    it("holds a list that would show other pieces while the cursor is on it, paints the rest, and the list once it leaves", function()
      H.Show()
      local p0 = paints()
      local before = rowsShown()
      over(true)
      t = t + 5
      ov.slots[5].offer = offer(122, "Robe of the Moccasin", 3000, 9, "set")    -- the chest: another piece
      H.Render(result, NOW)
      assert.equal(p0 + 1, paints())                                -- the top, the plate, the strip
      assert.same(before, rowsShown())                              -- the list as it was
      assert.is_true(watching())
      frame()                                                       -- still over it
      assert.same(before, rowsShown())
      over(false)
      frame()
      assert.is_false(watching())
      t = t + 1                                                     -- the pace: a second after the last paint
      runTimers()
      assert.equal(p0 + 2, paints())
      assert.is_truthy(rowOf("Robe of the Moccasin"))
      assert.is_nil(rowOf("Prospector's Chestpiece"))
    end)

    it("keeps a held list's rows under the strip when the weigh line gives way to the plate", function()
      result.partial = true
      ov.slots[3].reason, ov.slots[3].offer = "loading", nil
      H.Show()
      local before = rowsShown()
      assert.is_true(shown(H._view.weigh.frame))
      over(true)
      t = t + 5
      result.partial = nil
      ov.slots[3].reason = "none"                                   -- its skeleton goes: the rows would move
      H.Render(result, NOW)
      assert.is_true(watching())
      assert.is_true(shown(H._view.plate.frame))
      assert.is_false(shown(H._view.weigh.frame))
      assert.same(before, rowsShown())
      local r = H._view.rects
      assert.is_true(r.list.y >= r.strip.y + r.strip.h, ("the list at %d, the strip ends at %d"):format(r.list.y,
        r.strip.y + r.strip.h))
      over(false)
      frame()
      t = t + 1
      runTimers()
      assert.are_not.same(before, rowsShown())
    end)

    it("paints an answer that moves rows at once while the cursor is on the tab but not on the list", function()
      H.Show()
      overTab(true)
      t = t + 5
      ov.slots[5].offer = offer(122, "Robe of the Moccasin", 3000, 9, "set")
      H.Render(result, NOW)
      assert.is_truthy(rowOf("Robe of the Moccasin"))
      assert.is_false(watching())
    end)

    it("paints a burst of answers at most once a second, the last one then", function()
      H.Show()
      local p0 = paints()
      for i = 1, 5 do
        t = t + 0.15
        ov.slots[4].offer.dps = (5 + i) / 10                        -- the cloak's figure, answer after answer
        H.Render(result, NOW)
      end
      assert.equal(p0, paints())
      assert.equal(1, #timers)
      assert.near(1 - 0.15, delays[1], 0.001)
      t = t + 0.25
      runTimers()
      assert.equal(p0 + 1, paints())
      assert.equal("+1.0", textOf(rowOf("Webwing Cloak").gain))     -- the fifth: 10 / 10
      t = t + 3
      H.Render(result, NOW)
      assert.equal(p0 + 2, paints())
    end)

    it("paints the player's own click at once, the cursor on the tab or not", function()
      H.Show()
      local p0 = paints()
      over(true)
      press(rowOf("Bristlebark Gloves").box)
      assert.equal(p0 + 1, paints())
      press(top().shares[1])
      assert.is_true(paints() >= p0 + 2)
    end)

    it("keeps the card through the player's tick, the row still showing its piece", function()
      H.Show()
      local gloves = rowOf("Bristlebark Gloves")
      W.state(gloves).scripts.OnEnter(gloves)
      press(gloves.box)
      assert.is_true(shown(H._view.card.frame))
      assert.equal(gloves, H._view.hover.owner)
    end)
  end)

  -- An open slot: its group in its row's place (Variant A, owner 06.12), from the engine's answer
  -- (r.slots, r.set.picks).
  describe("the group", function()
    local function cand(id, name, unit, gain, inSet, group)
      return { group = group or "BACK", itemID = id, itemString = "item:" .. id,
        link = "|cff1eff00|Hitem:" .. id .. "::::|h[" .. name .. "]|h|r", unit = unit, gain = gain,
        diffs = { ITEM_MOD_AGILITY_SHORT = gain }, dps = gain / 10, version = "0", twoHand = false, inSet = inSet }
    end
    local function withChoices(n)
      local pick = cand(101, "Webwing Cloak", 1000, 5, true)
      local alts = {}
      for i = 1, n do alts[i] = cand(110 + i, "Cloak " .. i, 1000 - i * 100, 5 - i * 0.5) end
      result.slots = { { group = "BACK", best = pick, alts = alts, invSlot = 15 } }
      result.set = { picks = { BACK = pick } }
    end
    local function click(row) W.state(row).scripts.OnClick(row, "LeftButton", false) end
    local function strip15()
      for _, b in ipairs(strip().slots) do if b.cell.slot == 15 then return b end end
    end
    -- The rows shown: a head as "# <SLOT>", an option as "( ) name" or "(o) name" with " *" for
    -- GoldCap's pick and " [Best set]", the foot as "Done", a shut row as before.
    local function shownRows()
      local out = {}
      for _, row in ipairs(list().rows) do
        if shown(row) then
          local d = row.data
          local mark
          if d.kind == "head" then mark = "# " .. textOf(shown(row.headWord) and row.headWord or row.slot)
          elseif d.kind == "done" then mark = "Done"
          elseif d.kind == "option" then
            mark = (row.radio.ticked and "(o) " or "( ) ") .. textOf(row.name)
            if shown(row.star) then mark = mark .. " *" end
            if shown(row.best) then mark = mark .. " [" .. textOf(row.best.text) .. "]" end
          else
            mark = textOf(row.name)
            if d.kind == "offer" and row.box.ticked then mark = mark .. " [x]" end
            if shown(row.star) then mark = mark .. " *" end
            if shown(row.yours) then mark = mark .. " [" .. textOf(row.yours.text) .. "]" end
          end
          out[#out + 1] = mark
        end
      end
      return out
    end
    local function rowNamed(name)
      for _, row in ipairs(list().rows) do
        if shown(row) and row.data.kind ~= "head" and textOf(row.name) == name then return row end
      end
    end
    local function rowKind(kind)
      for _, row in ipairs(list().rows) do
        if shown(row) and row.data.kind == kind then return row end
      end
    end
    local function coordsOf(name)
      local l, r, t, b = GC.Theme.IconCoords(name)
      return { l, r, t, b }
    end
    before_each(function() _G.INVTYPE_CLOAK = "Back" end)
    after_each(function()
      _G.INVTYPE_CLOAK = nil
      W.FACE_WIDTH = nil
    end)
    -- Widths as the faces on disk draw them (spec/support/font_metrics.lua): the semibold names and
    -- the heading face are wider than the regular label face the fakes measure by default.
    local function realFaces()
      local Font = require("spec.support.font_metrics")
      local faces = {}
      W.FACE_WIDTH = function(path, text, size)
        local file = tostring(path or ""):match("([^\\/]+%.ttf)$")
        local bare = tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        local icons
        bare, icons = bare:gsub("|[TA].-|[ta]", "")
        if not file then return #bare * W.CHAR_W * (size or 12) / 12 + icons * ((size or 12) + 2) end
        faces[file] = faces[file] or Font.load("GoldCap/Media/" .. file)
        return faces[file]:width(bare, size or 12) + icons * ((size or 12) + 2)
      end
    end

    it("draws the names semibold and the stats regular, the slot's word in the heading face, as the board does", function()
      withChoices(3)
      H.Show()
      local T = GC.Theme
      local shut = rowOf("Prospector's Chestpiece")
      assert.equal(T.FONT_TEXT_SEMI, W.state(shut.name).font[1])
      assert.equal(T.FONT_TEXT, W.state(shut.diffs).font[1])
      click(rowOf("Webwing Cloak"))
      local head, option = rowKind("head"), rowNamed("Cloak 1")
      assert.equal(T.FONT_TEXT_SEMI, W.state(option.name).font[1])
      assert.equal(T.FONT_TEXT, W.state(option.diffs).font[1])
      assert.equal(T.FONT_HEADING, W.state(head.headWord).font[1])
      assert.equal("BACK", textOf(head.headWord))
      assert.same(rgb(T.color.goldHi), colourOf(head.headWord))
      assert.equal("", textOf(head.slot))
      assert.equal(T.FONT_TEXT, W.state(head.wear).font[1])
      -- What is worn: semibold, in the head's neutral colour, its stats dim and signed as the board's.
      assert.equal(T.FONT_TEXT_SEMI, W.state(head.name).font[1])
      assert.same(rgb(T.color.fgMuted), colourOf(head.name))
      assert.same(rgb(T.color.fgDim), colourOf(head.diffs))
      -- Every option's score in green, as the board's; the empty radio's ring quiet.
      for _, row in ipairs(list().rows) do
        if shown(row) and row.data.kind == "option" then
          assert.same(rgb(T.color.green), colourOf(row.gain))
          if not row.radio.ticked then
            local t4 = GC.Kit.Tokens.color.text4
            assert.same({ t4[1], t4[2], t4[3], 1 }, W.state(row.radio.ring).color)
          end
        end
      end
      assert.is_true(shown(head.headWash))
      assert.is_false(shown(option.headWash))
    end)

    it("opens a slot in its row's place: a head that is the slot, every piece an equal option, GoldCap's pick first", function()
      withChoices(3)
      H.Show()
      click(rowOf("Webwing Cloak"))
      assert.same({ "Forest Leather Bracers", "# BACK", "( ) Webwing Cloak * [Best set]", "( ) Cloak 1", "( ) Cloak 2",
        "( ) Cloak 3", "Done", "Prospector's Chestpiece *", "Bristlebark Gloves", "Feet of the Lynx", "Demon Band *",
        "Demon Band" }, shownRows())
      -- The head: the slot and what is worn there, never a piece to pick.
      local head = rowKind("head")
      assert.is_false(shown(head.box))
      assert.is_false(shown(head.radio))
      assert.is_true(shown(head.caret))
      assert.same(coordsOf("caretUp"), W.state(head.caret).texCoord)
      assert.equal("You wear", textOf(head.wear))
      assert.equal("Old Cloak", textOf(head.name))
      assert.equal(100000 + 9015, W.state(head.new.icon).file)
      assert.is_false(shown(head.gain))
      assert.is_false(shown(head.price))
      -- An option: a radio, no box, no slot word and no worn icon (the head says them), its piece,
      -- what it adds and costs.
      local c1 = rowNamed("Cloak 1")
      assert.is_true(shown(c1.radio))
      assert.is_false(shown(c1.box))
      assert.equal("", textOf(c1.slot))
      assert.is_false(shown(c1.worn.icon))
      assert.equal("+0.5", textOf(c1.gain))
      assert.equal("900c", textOf(c1.price))
      assert.is_false(shown(c1.best))
      -- The foot: how the radios work, and Done.
      local foot = rowKind("done")
      assert.equal("One piece per slot goes on your BUY list. Click the filled one to take Back off.", textOf(foot.hint))
      assert.equal("Done", textOf(foot.done.text))
    end)

    it("stands the group on its own panel with a gold edge, under the hover's wash, and fades the rest", function()
      withChoices(3)
      H.Show()
      click(rowOf("Webwing Cloak"))
      local l = list()
      local head, foot = rowKind("head"), rowKind("done")
      assert.is_true(shown(l.groupBg))
      assert.is_true(shown(l.groupEdge))
      -- The gold edge: a rounded box of gold the whole group's size, the panel's rounded fill over it
      -- standing in EDGE_W on the left and the ring's width elsewhere, the thin gold ring round both;
      -- all three in the window's rounded control shape.
      local bg, edge, ring = W.state(l.groupBg), W.state(l.groupEdge), W.state(l.groupRing)
      local width, gH = list().frame:GetWidth(), foot.y + foot.h - head.y
      local function rect(st) return { st.points[1][4], -st.points[1][5], st.width, st.height } end
      assert.same({ 0, head.y, width, gH }, rect(edge))
      assert.same({ 0, head.y, width, gH }, rect(ring))
      assert.same({ H.C.EDGE_W, head.y + H.C.RING_W, width - H.C.EDGE_W - H.C.RING_W, gH - 2 * H.C.RING_W }, rect(bg))
      local fill, outline = GC.Theme.Shape("control")
      assert.equal(fill, edge.file)
      assert.equal(fill, bg.file)
      assert.equal(outline, ring.file)
      local gold = GC.Theme.color.goldHi
      assert.same({ gold[1], gold[2], gold[3] }, { edge.vertex[1], edge.vertex[2], edge.vertex[3] })
      assert.equal(1, bg.vertex[4])                                 -- opaque: the gold shows only at the edge
      assert.same({ "BACKGROUND", -2 }, { edge.drawLayer, edge.sublevel })
      assert.same({ "BACKGROUND", -1 }, { bg.drawLayer, bg.sublevel })
      -- Its own state, not the hover's: the panel is the list's, under every row; each row keeps its
      -- own hover wash over it.
      assert.equal(l.content, l.groupBg:GetParent())
      for _, row in ipairs(l.rows) do
        if shown(row) and row.data.inGroup then
          assert.equal(1, row:GetAlpha())
          assert.equal("HIGHLIGHT", W.state(row.hover).layer)
        elseif shown(row) then
          assert.equal(H.C.FADE, row:GetAlpha())
        end
      end
      -- The strip's slot: ringed in gold while it is open.
      assert.is_true(shown(strip15().open))
      -- Shut: no panel, nothing faded, no ring.
      click(head)
      assert.is_false(shown(l.groupBg))
      assert.is_false(shown(strip15().open))
      for _, row in ipairs(l.rows) do
        if shown(row) then assert.is_true(row:GetAlpha() >= 0.78) end
      end
    end)

    it("keeps one group open: another row's click moves it, the head, Done and a second click shut it", function()
      withChoices(3)
      result.slots[2] = { group = "CHEST", best = cand(102, "Prospector's Chestpiece", 4000, 8, true, "CHEST"),
        alts = { cand(131, "Robe 1", 3000, 6, nil, "CHEST") }, invSlot = 5 }
      result.set.picks.CHEST = result.slots[2].best
      H.Show()
      click(rowOf("Webwing Cloak"))
      click(rowOf("Prospector's Chestpiece"))                       -- a faded row: still clickable
      assert.is_nil(rowNamed("Cloak 1"))
      assert.is_truthy(rowNamed("Robe 1"))
      assert.equal("# CHEST", shownRows()[3])
      click(rowKind("head"))
      assert.is_nil(rowKind("head"))
      click(rowOf("Webwing Cloak"))
      press(rowKind("done").done)
      assert.is_nil(rowKind("head"))
      click(rowOf("Webwing Cloak"))
      click(rowOf("Prospector's Chestpiece"))
      click(rowOf("Prospector's Chestpiece") or rowNamed("Prospector's Chestpiece"))
      -- It stays open across the service's answers.
      click(rowOf("Webwing Cloak"))
      H.Render(result, NOW)
      assert.is_truthy(rowKind("head"))
      -- A row without other choices opens nothing.
      click(rowKind("head"))
      click(rowOf("Bristlebark Gloves"))
      assert.is_nil(rowKind("head"))
    end)

    it("draws the radio from round textures, fills it for the slot's piece, and keeps one piece a slot", function()
      withChoices(3)
      H.Show()
      press(plate().add)
      assert.same({ { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" } }, linesOf())
      click(rowOf("Webwing Cloak"))
      local pick = rowNamed("Webwing Cloak")
      assert.is_true(pick.radio.ticked)
      assert.is_true(shown(pick.radio.dot))
      for _, t in ipairs({ pick.radio.ring, pick.radio.well, pick.radio.dot }) do
        assert.equal(1, #(W.state(t).masks or {}))                  -- cut round
      end
      assert.is_false(shown(rowNamed("Cloak 2").radio.dot))
      assert.equal("(o) Webwing Cloak * [Best set]", shownRows()[3])
      -- An empty radio: the slot's piece comes off, this one goes on. The pick keeps its star.
      press(rowNamed("Cloak 2").radio)
      assert.same({ { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" }, { i = 112, q = 1, ver = "0" } }, linesOf())
      assert.same({ "( ) Webwing Cloak * [Best set]", "( ) Cloak 1", "(o) Cloak 2", "( ) Cloak 3" },
        { shownRows()[3], shownRows()[4], shownRows()[5], shownRows()[6] })
      -- A click on the row picks as its radio does.
      click(rowNamed("Cloak 3"))
      assert.same({ { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" }, { i = 113, q = 1, ver = "0" } }, linesOf())
      -- The slot is done: Add adds nothing over the player's piece.
      assert.truthy(textOf(plate().add.text):find("On your BUY list", 1, true))
      press(plate().add)
      assert.same({ { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" }, { i = 113, q = 1, ver = "0" } }, linesOf())
      -- The filled one: the slot off the list; Add offers GoldCap's pick again.
      press(rowNamed("Cloak 3").radio)
      assert.same({ { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" } }, linesOf())
      assert.equal("Add 1 to BUY list", textOf(plate().add.text))
      for _, row in ipairs(list().rows) do
        if shown(row) and row.data.kind == "option" then assert.is_false(row.radio.ticked) end
      end
    end)

    it("swaps a ring on its own finger only", function()
      local band = cand(105, "Demon Band", 1500, 4, nil, "FINGER2")
      result.slots = { { group = "FINGER2", best = band, alts = { cand(121, "Other Ring", 1200, 3, nil, "FINGER2") },
        invSlot = 12 } }
      H.Show()
      press(plate().add)                                            -- the set's ring: one, on the first finger
      local second
      for _, row in ipairs(list().rows) do
        if shown(row) and row.data.slot == 12 then second = row end
      end
      press(second.box)                                             -- the second finger's too
      assert.same({ { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" }, { i = 105, q = 2, ver = "0" } }, linesOf())
      click(second)
      press(rowNamed("Other Ring").radio)
      assert.same({ { i = 101, q = 1, ver = "0" }, { i = 102, q = 1, ver = "0" }, { i = 105, q = 1, ver = "0" },
        { i = 121, q = 1, ver = "0" } }, linesOf())
    end)

    -- A list line says no slot: a ring both fingers offer goes to the finger whose radio took it.
    it("fills the radio of the finger that took a ring both fingers offer, not the first finger", function()
      local band = cand(105, "Demon Band", 1500, 4, true, "FINGER1")
      result.slots = {
        { group = "FINGER1", best = band, alts = { cand(121, "Other Ring", 1200, 3, nil, "FINGER1") }, invSlot = 11 },
        { group = "FINGER2", best = cand(105, "Demon Band", 1500, 4, nil, "FINGER2"),
          alts = { cand(121, "Other Ring", 1200, 3, nil, "FINGER2") }, invSlot = 12 } }
      result.set = { picks = { FINGER1 = band } }
      H.Show()
      local function fingerRow(slot)
        for _, row in ipairs(list().rows) do
          if shown(row) and row.data.slot == slot and (row.data.kind == "offer" or row.data.kind == "head") then return row end
        end
      end
      click(fingerRow(12))
      press(rowNamed("Other Ring").radio)
      assert.same({ { i = 121, q = 1, ver = "0" } }, linesOf())
      assert.is_true(rowNamed("Other Ring").radio.ticked)            -- the second finger's own
      click(rowKind("head"))
      assert.equal("Demon Band", textOf(fingerRow(11).name))
      assert.is_false(fingerRow(11).box.ticked)
      assert.equal("Other Ring", textOf(fingerRow(12).name))
      assert.is_true(fingerRow(12).box.ticked)
      -- Kept beside the list: the next paint, and the next showing, read it the same.
      H.Hide()
      H.Show()
      assert.equal("Other Ring", textOf(fingerRow(12).name))
      assert.equal("Demon Band", textOf(fingerRow(11).name))
    end)

    it("shows a shut row with the slot's piece on the list and Your pick when it is not GoldCap's; plate and strip the same open or shut", function()
      withChoices(3)
      H.Show()
      click(rowOf("Webwing Cloak"))
      press(rowNamed("Cloak 2").radio)
      local open = { plate = textOf(plate().count), held = textOf(plate().held), add = textOf(plate().add.text),
        badge = textOf(strip15().badge) }
      click(rowKind("head"))
      assert.same({ "Forest Leather Bracers", "Cloak 2 [x] [Your pick]" }, { shownRows()[1], shownRows()[2] })
      local row = rowOf("Cloak 2")
      assert.is_false(shown(row.star))
      assert.equal("3 more", (plain(W.state(row.opener).text):gsub("|T.-|t", ""):gsub("%s+$", "")))
      assert.same({ plate = textOf(plate().count), held = textOf(plate().held), add = textOf(plate().add.text),
        badge = textOf(strip15().badge) }, open)
      assert.equal("+0.4", open.badge)                              -- the slot's choice, Cloak 2
      assert.equal("One of them on your BUY list for 800c", open.held)  -- Cloak 2
      -- GoldCap's own pick on the list: no tag.
      press(row.box)
      press(rowOf("Webwing Cloak").box)
      assert.same({ "Webwing Cloak [x] *" }, { shownRows()[2] })
    end)

    it("tags a piece for a level ahead with that level, says in its card what the game asks and why the set left it out", function()
      local was = _G.ITEM_MIN_LEVEL
      finally(function() _G.ITEM_MIN_LEVEL = was end)
      _G.ITEM_MIN_LEVEL = "Requires Level %d"
      withChoices(3)
      result.slots[1].alts[1].later = 22                          -- Cloak 1, at level 22 (owner, 06.12)
      H.Show()
      click(rowOf("Webwing Cloak"))
      local ahead = rowNamed("Cloak 1")
      assert.is_true(shown(ahead.level))
      assert.equal("Level 22", textOf(ahead.level.text))
      assert.same(rgb(GC.Theme.color.red), rgb(W.state(ahead.level.text).color))
      assert.is_false(shown(rowNamed("Cloak 2").level))
      assert.is_false(shown(rowNamed("Webwing Cloak").level))
      -- Its card: the game's own words in red, under the name; why the set left it out.
      W.state(ahead).scripts.OnEnter(ahead)
      local c = H._view.card
      assert.equal("Requires Level 22", textOf(c.req))
      assert.same(rgb(GC.Theme.color.red), colourOf(c.req))
      assert.is_true(c.rects.req.y > c.rects.name.y)
      assert.is_true(c.rects.big.y > c.rects.req.y + c.rects.req.h)
      assert.equal("For later: the set buys only what you can wear at your level.", textOf(c.why))
      W.state(ahead).scripts.OnLeave(ahead)
      local two = rowNamed("Cloak 2")
      W.state(two).scripts.OnEnter(two)
      assert.is_false(shown(H._view.card.req))
      W.state(two).scripts.OnLeave(two)
      -- Chosen: the shut row says it is the player's and of level 22, side by side after the name.
      press(ahead.radio)
      click(rowKind("head"))
      local row = rowOf("Cloak 1")
      assert.is_true(shown(row.yours))
      assert.is_true(shown(row.level))
      local function x(f) return W.state(f).points[1][4] end
      assert.is_true(x(row.name) + row.name:GetStringWidth() <= x(row.yours))
      assert.is_true(x(row.yours) + row.yours:GetWidth() <= x(row.level))
    end)

    it("brings an opened group into sight whole, or its head to the top, and leaves the scroll to the player after", function()
      -- The second finger, the list's last row: `n` other rings beside its band.
      local function rings(n)
        local alts = {}
        for i = 1, n do alts[i] = cand(140 + i, "Ring " .. i, 1000 - i * 50, 3 - i * 0.2, nil, "FINGER2") end
        result.slots = { { group = "FINGER2", best = cand(105, "Demon Band", 1500, 4, nil, "FINGER2"), alts = alts,
          invSlot = 12 } }
      end
      local function ring()
        for _, b in ipairs(strip().slots) do if b.cell.slot == 12 then return b end end
      end
      local function span()
        local head, foot = rowKind("head"), rowKind("done")
        return head.y, foot.y + foot.h
      end
      local function listH() return H._view.rects["list.rows"].h end
      rings(1)
      W.state(H._view.container).height = 422
      H.Show()
      local l = list()
      assert.equal(0, l.scroll:GetVerticalScroll() or 0)
      press(ring())
      local first, last = span()
      local at = l.scroll:GetVerticalScroll()
      assert.is_true(last - first <= listH())
      assert.is_true(last > listH())                              -- below the fold until it scrolled
      assert.is_true(first >= at and last <= at + listH() + 0.001, ("%d..%d in %d+%d"):format(first, last, at, listH()))
      -- The player scrolls; the next answer leaves it there.
      l.scroll:SetVerticalScroll(3)
      H.Render(result, NOW)
      assert.equal(3, l.scroll:GetVerticalScroll())
      -- Too tall to fit: its head at the top.
      press(ring())
      rings(9)
      H.Render(result, NOW)
      press(ring())
      first, last = span()
      assert.is_true(last - first > listH())
      assert.equal(first, l.scroll:GetVerticalScroll())
    end)

    it("waits with an open group's pieces under the cursor, as with any row", function()
      withChoices(3)
      H.Show()
      click(rowOf("Webwing Cloak"))
      W.state(list().frame).mouseOver = true
      withChoices(2)
      result.slots[1].alts[2] = cand(119, "Cloak 9", 500, 4)
      H.Render(result, NOW)
      assert.is_truthy(rowNamed("Cloak 3"))                         -- still as it was
      assert.is_nil(rowNamed("Cloak 9"))
      W.state(list().frame).mouseOver = false
      W.state(H._view.watch).scripts.OnUpdate(H._view.watch, 0.016)
      assert.is_truthy(rowNamed("Cloak 9"))
    end)

    it("shows an option's card on hover as a row's, what is worn on the head's, and the choices hint only on a shut row", function()
      withChoices(3)
      H.Show()
      local function hints(row)
        W.state(row).scripts.OnEnter(row)
        local out = {}
        for _, fs in ipairs(H._view.card.hints) do
          if shown(fs) then out[#out + 1] = textOf(fs) end
        end
        W.state(row).scripts.OnLeave(row)
        return out
      end
      assert.same({ "Click the row for other choices", "Shift: full tooltips" }, hints(rowOf("Webwing Cloak")))
      assert.same({ "Shift: full tooltips" }, hints(rowOf("Prospector's Chestpiece")))
      click(rowOf("Webwing Cloak"))
      local c2 = rowNamed("Cloak 2")
      W.state(c2).scripts.OnEnter(c2)
      local card = H._view.card
      assert.is_true(shown(card.frame))
      assert.equal(c2, H._view.hover.owner)
      assert.equal("Cloak 2", textOf(shown(card.name) and card.name or card.nameSmall))
      assert.equal("Replaces Old Cloak", textOf(card.replaces))
      W.state(c2).scripts.OnLeave(c2)
      assert.same({ "Shift: full tooltips" }, hints(rowNamed("Cloak 2")))
      local head = rowKind("head")
      W.state(head).scripts.OnEnter(head)
      assert.equal("worn", H._view.hover.row.kind)
      assert.equal(head.data.worn, H._view.hover.row.worn)
    end)

    -- The row says it opens: how many, and the kit's caret down, only where the slot has other choices.
    it("marks a row with other choices by their count and a caret, and no other row", function()
      withChoices(3)
      H.Show()
      local cloak = rowOf("Webwing Cloak")
      local l, r, t, b = GC.Theme.IconCoords("caretDown")
      local n = GC.Kit.Icons.size
      local down = (":%d:%d:%d:%d:"):format(math.floor(l * n + 0.5), math.floor(r * n + 0.5), math.floor(t * n + 0.5),
        math.floor(b * n + 0.5))
      assert.is_true(shown(cloak.opener))
      assert.equal("3 more", (plain(W.state(cloak.opener).text):gsub("|T.-|t", ""):gsub("%s+$", "")))
      assert.truthy(W.state(cloak.opener).text:find(down, 1, true))
      for _, row in ipairs(list().rows) do
        if shown(row) and row ~= cloak then assert.is_false(shown(row.opener), textOf(row.name)) end
      end
      withChoices(1)
      H.Render(result, NOW)
      assert.equal("1 more", (plain(W.state(rowOf("Webwing Cloak").opener).text):gsub("|T.-|t", ""):gsub("%s+$", "")))
    end)

    -- Every part of an open group inside the list, nothing cut, in the longest languages at the
    -- least window and the default.
    for _, code in ipairs({ "enUS", "deDE", "ruRU", "frFR" }) do
      it("lays an open group inside the list in " .. code .. ", at both sizes", function()
        if code ~= "enUS" then
          local loc = helper.loadModule("Locale/Core.lua")
          helper.loadModule("Locale/" .. code .. ".lua", loc)
          local words = loc.Locales[code]
          GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        end
        realFaces()
        withChoices(3)
        result.slots[1].alts[1] = cand(111, "Cloak of the Uncommonly Verbose Archmagus of the Falcon", 99990000, 4.5)
        H.Show()
        press(plate().add)                                          -- the plate's second line: what the list holds
        click(rowOf("Webwing Cloak"))
        press(rowNamed("Cloak 2").radio)
        for _, size in ipairs({ { 520, 422 }, { 600, 552 } }) do
          local c = H._view.container
          W.state(c).width, W.state(c).height = size[1], size[2]
          H.Render(result, NOW)
          local width, cols, seen = size[1], list().cols, 0
          assert.is_true(shown(plate().held))
          for name, rects in pairs(H._view.rects) do
            assert.is_true(rects.x >= 0 and rects.x + rects.w <= width + 0.001, code .. ": " .. name)
            assert.is_true(rects.y >= 0 and rects.y + rects.h <= size[2] + 0.001, code .. ": " .. name)
          end
          -- An ordinary name beside its Best set tag: two lines at most.
          local pick = rowNamed("Webwing Cloak")
          assert.is_true(pick.name:GetStringHeight() <= 2 * pick.name:GetLineHeight() + 0.001,
            ("%s %d: Webwing Cloak in more than two lines"):format(code, width))
          for _, row in ipairs(list().rows) do
            if shown(row) and row.data.inGroup then
              seen = seen + 1
              for _, key in ipairs({ "slot", "headWord", "wear", "name", "diffs", "gain", "price", "over", "hint", "done",
                "best", "radio", "caret" }) do
                local part = row[key]
                if part and shown(part) then
                  local p = W.state(part).points[1]
                  local w = part:GetWidth() or 0
                  assert.is_true(p[4] >= 0 and p[4] + w <= width + 0.001,
                    ("%s %d: %s of a %s row ends at %.1f"):format(code, width, key, row.data.kind, p[4] + w))
                  if part.GetStringWidth and not W.state(part).wordWrap then
                    assert.is_true(w + 0.001 >= part:GetStringWidth(), ("%s %d: %s cut"):format(code, width, key))
                  end
                end
              end
              -- A tag after the name, before the score.
              if shown(row.best) then
                local p = W.state(row.best).points[1]
                assert.is_true(p[4] + row.best:GetWidth() <= cols.mainX + cols.mainW + 0.001)
              end
              -- The slot's word and "You wear" in the slot column, the word on one line.
              if row.data.kind == "head" then
                assert.is_true(W.state(row.wear).width <= cols.slotW + 0.001)
                assert.is_true(W.state(row.headWord).width <= cols.slotW + 0.001)
                assert.equal(row.headWord:GetLineHeight(), row.headWord:GetStringHeight(), code .. ": the slot's word wraps")
              end
            end
          end
          assert.equal(6, seen)
          -- Shut: the row with the player's piece, its Your pick after the name, before the score.
          click(rowKind("head"))
          local mine = rowOf("Cloak 2")
          assert.is_true(shown(mine.yours))
          local p = W.state(mine.yours).points[1]
          assert.is_true(p[4] + mine.yours:GetWidth() <= cols.mainX + cols.mainW + 0.001,
            ("%s %d: Your pick ends past the name column"):format(code, width))
          assert.is_true(mine.name:GetStringHeight() <= 2 * mine.name:GetLineHeight() + 0.001)
          for name, rects in pairs(H._view.rects) do
            assert.is_true(rects.x >= 0 and rects.x + rects.w <= width + 0.001, code .. ": " .. name)
          end
          click(rowOf("Cloak 2"))
        end
      end)
    end
  end)

  describe("Equip", function()
    local function bagRow() return rowOf("Forest Leather Bracers") end
    local function fire(event) W.state(H._view.events).scripts.OnEvent(H._view.events, event) end

    it("puts the bag piece on in its row's slot, at the player's click, the button left as it was", function()
      H.Show()
      local b = bagRow().equip
      assert.is_true(shown(b))
      assert.equal("Equip", textOf(b.text))
      assert.is_true(enabled(b))
      press(b)
      assert.same({ { link = "|cff1eff00|Hitem:106::::|h[Forest Leather Bracers]|h|r", slot = 9, enabled = true } },
        equipped)
      -- Only the bag row has one.
      assert.is_false(shown(rowOf("Webwing Cloak").equip))
    end)

    it("is out of reach in a fight and says why under the cursor, and back after it", function()
      _G.InCombatLockdown = function() return true end
      H.Show()
      local b = bagRow().equip
      assert.is_false(enabled(b))
      assert.is_true(W.state(b).motionWhileDisabled)
      W.state(b).hooks.OnEnter(b)
      assert.equal("You cannot change gear in combat.", plain(tipText))
      _G.InCombatLockdown = function() return false end
      fire("PLAYER_REGEN_ENABLED")
      assert.is_true(enabled(b))
      tipText = nil
      W.state(b).hooks.OnEnter(b)
      assert.is_nil(tipText)
    end)

    it("goes out of reach at the fight's first word, before the game's lockdown says so", function()
      H.Show()
      local ev = H._view.events
      assert.is_true(ev:IsEventRegistered("PLAYER_REGEN_DISABLED"))
      assert.is_true(ev:IsEventRegistered("PLAYER_REGEN_ENABLED"))
      fire("PLAYER_REGEN_DISABLED")
      assert.is_false(enabled(bagRow().equip))
      H.Render(result, NOW)                                         -- a paint in the fight keeps it so
      assert.is_false(enabled(bagRow().equip))
      fire("PLAYER_REGEN_ENABLED")
      assert.is_true(enabled(bagRow().equip))
      -- Closed, the tab hears no fights.
      H.Hide()
      assert.is_false(ev:IsEventRegistered("PLAYER_REGEN_DISABLED"))
      assert.is_false(ev:IsEventRegistered("PLAYER_REGEN_ENABLED"))
    end)
  end)

  describe("the layout", function()
    -- Every block and part the paint placed, inside the container; and the rows the list shows at once.
    local function fits(width, height)
      local c = H._view.container
      W.state(c).width, W.state(c).height = width, height
      H.Render(result, NOW)
      for name, r in pairs(H._view.rects) do
        assert.is_true(r.x >= 0, name .. " starts left of the tab")
        assert.is_true(r.x + r.w <= width + 0.001, ("%s ends at %.1f, past %d"):format(name, r.x + r.w, width))
        assert.is_true(r.y >= 0 and r.y + r.h <= height + 0.001, ("%s ends at %.1f, under %d"):format(name, r.y + r.h, height))
      end
      return H._view.rects, H._view.rowsVisible
    end

    -- More to list than fits: an offer in every slot the world leaves empty.
    local function fullWorld()
      local o = aWorld()
      local extra = { HEAD = 201, NECK = 202, SHOULDER = 203, LEGS = 207, MAINHAND = 216, OFFHAND = 217, RANGED = 218 }
      for _, s in ipairs(o.slots) do
        local id = extra[s.group or ""]
        if id then
          s.reason = nil
          s.offer = offer(id, "Piece of the Monkey " .. id, 900 + id, 2, "budget")
        end
      end
      return o
    end

    before_each(function()
      _G.GetCoinTextureString = clientCoins
      ov, gear = fullWorld(), aGear()                               -- the set's stats under the plate too
    end)

    it("fits the default window, header, plate and strip over at least seven rows", function()
      H.Show()
      local rects, visible = fits(600, 552)
      assert.is_true(rects.plate.y >= rects.top.y + rects.top.h)
      assert.is_true(rects.strip.y >= rects.plate.y + rects.plate.h)
      assert.is_true(rects.list.y >= rects.strip.y + rects.strip.h)
      assert.is_true(visible >= 7, ("%d rows"):format(visible))
    end)

    it("fits the least window over at least three rows, the spec line and the chip shorter", function()
      H.Show()
      local _, visible = fits(520, 422)
      assert.is_true(visible >= 3, ("%d rows"):format(visible))
      assert.is_true(top().short)
      assert.equal("Combat", textOf(top().spec))
      assert.equal(clientCoins(110000) .. " of " .. clientCoins(1000000), W.state(top().mount.value).text)
      -- Room again: the points per tree and the silver come back.
      fits(900, 552)
      assert.is_false(top().short)
      assert.equal("Combat (0 / 12 / 0)", textOf(top().spec))
    end)

    -- The longest languages: German's words, Russian's sentences. Every string the tab shows wraps,
    -- so nothing passes the right edge; the rows shown are fewer where the words wrap.
    for _, code in ipairs({ "deDE", "ruRU", "frFR" }) do
      it("fits both sizes in " .. code, function()
        local loc = helper.loadModule("Locale/Core.lua")
        helper.loadModule("Locale/" .. code .. ".lua", loc)
        local words = loc.Locales[code]
        GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        H.Show()
        assert.are_not.equal("Add 3 to BUY list", textOf(plate().add.text))  -- the language took
        local _, small = fits(520, 422)
        local _, default = fits(600, 552)
        assert.is_true(small >= 3, ("%s: %d rows at 520 x 422"):format(code, small))
        assert.is_true(default >= 7, ("%s: %d rows at 600 x 552"):format(code, default))
        H.TogglePanel("weights")
        fits(520, 422)
        H.TogglePanel("mount")
        fits(600, 552)
      end)
    end

    -- Three picked stats, their names on the plate and in the header: the longest the plate says.
    for _, code in ipairs({ "enUS", "deDE", "ruRU", "frFR" }) do
      it("fits the player's picked stats in " .. code .. ", at both sizes", function()
        if code ~= "enUS" then
          local loc = helper.loadModule("Locale/Core.lua")
          helper.loadModule("Locale/" .. code .. ".lua", loc)
          local words = loc.Locales[code]
          GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        end
        if code == "ruRU" then
          _G.ITEM_MOD_STAMINA_SHORT, _G.ITEM_MOD_SPIRIT_SHORT, _G.ITEM_MOD_AGILITY_SHORT = "к выносливости", "к духу", "к ловкости"
        elseif code == "deDE" then
          _G.ITEM_MOD_STAMINA_SHORT, _G.ITEM_MOD_SPIRIT_SHORT, _G.ITEM_MOD_AGILITY_SHORT = "Ausdauer", "Willenskraft", "Beweglichkeit"
        end
        local U = GC.ForeverUpgrades
        result.heroSpec.char = "Ana Lane-6949"
        result.weightsCtx = U.WeightsCtx(result.heroSpec)
        for _, token in ipairs({ "STA", "SPI", "AGI" }) do U.PickStat(prefs, result.weightsCtx, token) end
        result.weights = U.WeightsFor(prefs, "ROGUE", result.model, result.weightsCtx)
        H.Show()
        local _, small = fits(520, 422)
        local _, default = fits(600, 552)
        -- By name where they fit in two lines, else the points, and the names in the line under them.
        fits(900, 552)
        assert.is_truthy(textOf(plate().big):find(_G.ITEM_MOD_SPIRIT_SHORT, 1, true))
        assert.is_true(small >= 3, ("%s: %d rows at 520 x 422"):format(code, small))
        assert.is_true(default >= 6, ("%s: %d rows at 600 x 552"):format(code, default))
      end)
    end

    -- A row's opener (a caret and "3 more") under its slot's word: one line, inside the slot column,
    -- and the whole tab still inside its bounds.
    for _, code in ipairs({ "enUS", "deDE", "ruRU", "frFR" }) do
      it("fits a row's opener in its slot column in " .. code .. ", at both sizes", function()
        if code ~= "enUS" then
          local loc = helper.loadModule("Locale/Core.lua")
          helper.loadModule("Locale/" .. code .. ".lua", loc)
          local words = loc.Locales[code]
          GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
        end
        local function cand(id, unit, gain, inSet)
          return { group = "BACK", itemID = id, itemString = "item:" .. id, unit = unit, gain = gain, inSet = inSet,
            link = "|cff1eff00|Hitem:" .. id .. "::::|h[Cloak " .. id .. "]|h|r", diffs = {}, version = "0", twoHand = false }
        end
        local pick = cand(101, 1000, 5, true)
        result.slots = { { group = "BACK", best = pick, alts = { cand(111, 900, 4), cand(112, 800, 3), cand(113, 700, 2) },
          invSlot = 15 } }
        result.set = { picks = { BACK = pick } }
        H.Show()
        for _, size in ipairs({ { 520, 422 }, { 600, 552 } }) do
          fits(size[1], size[2])
          local cols, seen = list().cols, 0
          for _, row in ipairs(list().rows) do
            if shown(row) and shown(row.opener) then
              seen = seen + 1
              local x = W.state(row.opener).points[1][4]
              assert.equal(cols.slotX, x)
              assert.is_true(W.state(row.opener).width <= cols.slotW + 0.001)
              assert.is_true(cols.slotX + cols.slotW < cols.mainX)
              assert.is_true(W.state(row.opener).width + 0.001 >= row.opener:GetStringWidth(), code .. ": the opener cut")
              assert.equal(row.opener:GetLineHeight(), row.opener:GetStringHeight())
            end
          end
          assert.equal(1, seen)
        end
      end)
    end

    it("fits while it weighs, and with nothing to weigh", function()
      result.partial = true
      ov.slots[3].reason, ov.slots[3].offer = "loading", nil
      H.Show()
      fits(520, 422)
      fits(600, 552)
      result.partial, ov = nil, nil
      result.noScan = true
      fits(520, 422)
      fits(600, 552)
    end)
  end)

  describe("the panels", function()
    it("opens the weights over the tab's right side, saves a weight typed and refuses one that is not a number", function()
      result.model = nil
      H.Show()
      press(top().weights)
      local p = panel("weights")
      assert.is_true(shown(p))
      local anchor = W.state(p).points[1]
      assert.same({ "TOPRIGHT", H._view.container, "TOPRIGHT" }, { anchor[1], anchor[2], anchor[3] })
      assert.equal(340, W.state(p).width)
      assert.equal("What counts for a Rogue", textOf(p.title))
      assert.equal("classicon-rogue", W.state(p.icon).atlas)
      assert.same({ "AGI", "DPS", "STR", "STA", "ARMOR", "AP" }, statsShown(p))
      assert.equal("1", W.state(p.boxes.AGI.box).text)
      builds = 0
      typeInto(p.boxes.AGI.box, "1,5")
      assert.equal(1.5, prefs.weights.ROGUE.AGI)
      assert.equal(0, builds)                                       -- a rebuild waits for the typing to stop
      assert.equal(GC.Hero.C.TYPE_S, delays[#delays])
      runTimers()
      assert.equal(1, builds)
      typeInto(p.boxes.AGI.box, "lots")
      assert.is_true(p.boxes.AGI.bad)
      assert.equal(1.5, prefs.weights.ROGUE.AGI)
      assert.equal("Reset to Rogue", textOf(p.secondary.text))
      press(p.secondary)
      assert.is_nil(prefs.weights.ROGUE)
      press(p.primary)
      assert.is_nil(H._state.panel)
    end)

    local function flbThere()
      _G.ForeverLevelingBiS_API = { version = 4, GetSpec = function() return "beastmastery", "twohand", "HUNTER" end,
        ScoreItem = function() return 1 end }
    end

    it("says Forever Leveling BiS sets the weights while it weighs, and switches to GoldCap's on the switch", function()
      flbThere()
      result.source, result.flbSpec = "flbis", "beastmastery"
      H.Show()
      press(top().weights)
      local p = panel("weights")
      assert.is_true(shown(p.source))
      assert.equal("HERO LOOKS FOR", textOf(p.fromCap))
      local goldcap, flb = p.sources[1], p.sources[2]
      assert.same({ "GoldCap", "Forever Leveling BiS" }, { textOf(goldcap.text), textOf(flb.text) })
      -- The one in force filled gold.
      assert.same(rgb(GC.Kit.Tokens.color.primaryText), colourOf(flb.text))
      assert.same(rgb(GC.Kit.Tokens.color.text3), colourOf(goldcap.text))
      assert.equal("Forever Leveling BiS sets the weights for your spec, Beast Mastery, and your level."
        .. " Change the spec or its weights there: /bis", textOf(p.flb))
      assert.same({}, statsShown(p))
      local before = builds
      press(goldcap)
      assert.equal("goldcap", prefs.heroWeights)
      assert.is_true(builds > before)
      result.source = "goldcap"
      H.RefreshIfShown(true)
      assert.same(rgb(GC.Kit.Tokens.color.primaryText), colourOf(goldcap.text))
      assert.is_false(shown(p.flb))
      press(flb)
      assert.is_nil(prefs.heroWeights)                              -- Forever Leveling BiS: the default
      -- Without it, no switch.
      result.flbSpec = nil
      H.RefreshIfShown(true)
      assert.is_false(shown(p.source))
      assert.is_false(shown(p.fromCap))
    end)

    -- The stats the player picks (a tank shaman asked for stamina and spirit, 22.12). A shaman the client
    -- names, its answer weighed by its picks as the service would.
    describe("picking the stats", function()
      local p, U
      local function shaman()
        U = GC.ForeverUpgrades
        _G.UnitClass = function() return "Shaman", "SHAMAN", 7 end
        local spec = GC.HeroSpec.Resolve("SHAMAN", { { line = 373, spent = 12, name = "Enhancement" } })
        spec.char = "Ana Lane-6949"
        result.heroSpec, result.weightsCtx = spec, U.WeightsCtx(spec)
        gear = aGear()
      end
      local function ctx() return result.weightsCtx end
      local function weighed() result.weights = U.WeightsFor(prefs, "SHAMAN", result.model, ctx()) end
      local function chips()
        local out = {}
        for _, token in ipairs(U.TOKEN_ORDER) do
          local b = p.chips[token]
          if b and shown(b) then out[#out + 1] = token .. (b.on and "*" or "") end
        end
        return out
      end
      local function open()
        H.Show()
        press(top().weights)
        p = panel("weights")
      end
      -- The picked stats' lines, each with the share lit on its switch ("STA ×1").
      local function shares()
        local out = {}
        for _, token in ipairs(U.TOKEN_ORDER) do
          local row = p.shares[token]
          if row and shown(row.frame) then
            local lit = "none"
            for _, b in ipairs(row.segs) do if b.on then lit = textOf(b.text) end end
            out[#out + 1] = token .. " " .. lit
          end
        end
        return out
      end
      before_each(function() shaman() end)

      it("offers it beside what the spec wants, and lights a stat at the click, the list a moment after", function()
        open()
        assert.is_true(shown(p.source))
        assert.same({ true, false, true }, { shown(p.sources[1]), shown(p.sources[2]), shown(p.sources[3]) })
        assert.same({ "What my spec wants", "Stats I pick" }, { textOf(p.sources[1].text), textOf(p.sources[3].text) })
        assert.is_nil(next(p.chips))
        press(p.sources[3])
        assert.same(rgb(GC.Kit.Tokens.color.primaryText), colourOf(p.sources[3].text))
        assert.is_false(shown(p.trees[1].frame))
        assert.same({ "STR", "AGI", "STA", "INT", "SPI", "ARMOR", "DPS", "AP", "SP" }, chips())
        assert.is_true(shown(p.pickNone))
        assert.same({}, statsShown(p))
        builds = 0
        press(p.chips.STA)
        assert.same({ STA = 1 }, (U.Picks(prefs, ctx())))
        assert.is_true(p.chips.STA.on)
        assert.is_true(shown(p.chips.STA.check))
        assert.same(rgb(GC.Theme.color.goldHi), colourOf(p.chips.STA.name))
        assert.equal(0, builds)
        press(p.chips.SPI)
        runTimers()
        assert.equal(1, builds)                                     -- two clicks, one weighing
        assert.is_false(shown(p.pickNone))
        assert.equal("Your weapon gives way only to one that hits about as hard.", textOf(p.pickWeapon))
        -- Two picks: which matters more, a switch a pick and no number to work out.
        assert.same({}, statsShown(p))
        assert.same({ "STA ×1", "SPI ×1" }, shares())
        assert.equal("WHAT MATTERS MORE", textOf(p.pickCap))
        local offered = {}
        for i, b in ipairs(p.shares.STA.segs) do offered[i] = textOf(b.text) end
        assert.same({ "×0.5", "×1", "×2", "×3" }, offered)
        press(p.shares.STA.segs[3])
        assert.same({ STA = 2, SPI = 1 }, (U.Picks(prefs, ctx())))
        assert.same({ "STA ×2", "SPI ×1" }, shares())
        assert.equal(1, builds)                                     -- lit at once, weighed a moment after
        runTimers()
        assert.equal(2, builds)
        press(p.chips.STA)
        assert.same({ SPI = 1 }, (U.Picks(prefs, ctx())))
        assert.same({}, shares())
        assert.is_false(shown(p.pickCap) or shown(p.pickHint))
      end)

      it("lights the share of the stat's own number, and none for a number typed between two", function()
        U.SetPicks(prefs, ctx(), { AGI = 1, DPS = 14, CRIT = U.PICK_WEIGHTS.CRIT * 1.5 }, true)
        open()
        assert.same({ "AGI ×1", "DPS ×2", "CRIT none" }, shares())
        press(p.sources[1])
        assert.same({}, shares())
      end)

      it("shows every stat the class has a use for on More stats, and only the short list again", function()
        open()
        press(p.sources[3])
        assert.equal("More stats", textOf(p.pickMore.text))
        press(p.pickMore)
        assert.equal("Fewer stats", textOf(p.pickMore.text))
        local all = table.concat(chips(), " ")
        assert.is_truthy(all:find("MP5") and all:find("DODGE"))
        assert.is_nil(all:find("FERALAP") or all:find("RAP"))
        press(p.chips.MP5)
        press(p.pickMore)
        assert.is_truthy(table.concat(chips(), " "):find("MP5*", 1, true))   -- a picked one stays in sight
      end)

      it("goes back to what the spec wants with the picks kept, and Reset clears them", function()
        open()
        press(p.sources[3])
        press(p.chips.STA)
        press(p.sources[1])
        assert.is_false(shown(p.chips.STA))
        assert.is_true(shown(p.trees[1].frame))
        assert.is_true(#statsShown(p) > 2)
        assert.is_nil(prefs.heroWeights)                            -- no choice against an addon that is not there
        press(p.sources[3])
        assert.is_true(p.chips.STA.on)
        press(p.secondary)
        assert.same({}, (U.Picks(prefs, ctx())))
        assert.is_false(select(2, U.Picks(prefs, ctx())))
      end)

      it("stands beside Forever Leveling BiS as a third choice", function()
        flbThere()
        result.source, result.flbSpec, result.weightsCtx = "flbis", "beastmastery", nil
        open()
        assert.same({ "GoldCap", "Forever Leveling BiS", "Stats I pick" },
          { textOf(p.sources[1].text), textOf(p.sources[2].text), textOf(p.sources[3].text) })
        press(p.sources[3])
        press(p.chips.SPI)
        assert.is_false(shown(p.flb))
        local c = U.WeightsCtx(result.heroSpec)
        assert.equal("goldcap", (U.WeightSource(prefs, c)))
        press(p.sources[2])
        assert.equal("flbis", (U.WeightSource(prefs, c)))
        assert.same({ SPI = 1 }, (U.Picks(prefs, c)))
      end)

      it("says the picked stats on the plate and in the header, the DPS they cost beside, the rest under them", function()
        U.PickStat(prefs, ctx(), "STA")
        U.PickStat(prefs, ctx(), "SPI")
        weighed()
        for _, s in ipairs(ov.slots) do if s.offer then s.offer.dps = -0.5 end end
        H.Show()
        -- aGear: stamina 8 to 10, spirit 4 to 0 with the set on.
        assert.equal("+2 Stamina, -4 Spirit", textOf(plate().big))
        assert.equal("Your DPS 30.0 → 28.5 (-5%)", textOf(plate().your))
        local under = {}
        for _, fs in ipairs(plate().changes) do if shown(fs) then under[#under + 1] = textOf(fs):gsub("|T.-|t ", "") end end
        assert.same({ "+15 Agility", "+40 Armor" }, under)
        assert.equal("+5", textOf(rowOf("Webwing Cloak").gain))
        assert.equal("POINTS", textOf(list().heads[3]))
        local link = textOf(top().weights.text):gsub(" |T.-|t", "")
        assert.is_true(link == "Your stats: Stamina, Spirit" or link == "Your stats: 2", link)
        W.state(H._view.container).width = 1100
        H.Render(result, NOW)
        assert.equal("Your stats: Stamina, Spirit", (textOf(top().weights.text):gsub(" |T.-|t", "")))
      end)

      for _, code in ipairs({ "enUS", "deDE", "esES", "frFR", "itIT", "ptBR", "ruRU", "ukUA" }) do
        it("keeps every chip's and button's words inside the panel in " .. code, function()
          if code ~= "enUS" then
            local loc = helper.loadModule("Locale/Core.lua")
            helper.loadModule("Locale/" .. code .. ".lua", loc)
            local words = loc.Locales[code]
            GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
          end
          for _, there in ipairs({ false, true }) do
            if there then flbThere(); result.flbSpec = "beastmastery" end
            for _, width in ipairs({ 520, 600 }) do
              W.state(H._view.container).width = width
              H.Show()
              if H._state.panel ~= "weights" then press(top().weights) end
              p = panel("weights")
              press(p.sources[3])
              if not (U.Picks(prefs, ctx())).STA then press(p.chips.STA) end
              if not H._state.allStats then press(p.pickMore) end
              if not (U.Picks(prefs, ctx())).DEF then press(p.chips.DEF) end
              for _, token in ipairs({ "STA", "DEF" }) do
                local row = p.shares[token]
                for _, b in ipairs(row.segs) do
                  assert.is_true(b.text:GetStringWidth() + 4 <= W.state(b).width, code .. ": " .. textOf(b.text))
                end
                assert.is_true(row.name:GetStringHeight() <= W.state(row.frame).height, code .. " " .. token)
              end
              local inner = W.state(p.body).width - 2 * H.C.PANEL_PAD
              local cell = math.floor((inner - H.C.PICK_GAP) / 2)
              for token, b in pairs(p.chips) do
                if shown(b) then
                  assert.equal(cell, W.state(b).width, token)
                  assert.is_true(b.name:GetStringHeight() + 8 <= W.state(b).height, token .. " taller than its chip")
                end
              end
              assert.is_true(p.pickMore.text:GetStringWidth() + 8 <= cell, code .. ": " .. textOf(p.pickMore.text))
              for _, s in ipairs(p.sources) do
                if shown(s) then assert.is_true(s.text:GetStringWidth() + 8 <= W.state(s).width, code .. ": " .. textOf(s.text)) end
              end
            end
          end
        end)
      end
    end)

    it("shows the class's three talent trees as tabs, the spec's framed gold, with the points in each", function()
      H.Show()
      press(top().weights)
      local p = panel("weights")
      local names, points, icons = {}, {}, {}
      for i, t in ipairs(p.trees) do
        assert.is_true(shown(t.frame))
        names[i], points[i], icons[i] = textOf(t.name), textOf(t.count), W.state(t.icon).file
      end
      assert.same({ "Assassination", "Combat", "Subtlety" }, names)
      assert.same({ "0 points", "12 points", "0 points" }, points)
      assert.same({ 132292, 132090, 132320 }, icons)
      assert.same(rgb(GC.Theme.color.goldHi), colourOf(p.trees[2].name))
      assert.same(rgb(GC.Theme.color.fgDim), colourOf(p.trees[1].name))
      -- No spec read yet: no trees.
      result.heroSpec = nil
      H.RefreshIfShown(true)
      assert.is_false(shown(p.trees[1].frame))
    end)

    it("says what ten points of each stat the model sets add, and nothing for a stat it does not or a number typed", function()
      local U = GC.ForeverUpgrades
      result.model = U.DpsModel("ROGUE", { ap = 100, rap = 50, crit = 0.05, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0005 } }, { MAINHAND = { dps = 8, speed = 1.8 }, OFFHAND = { dps = 6 }, RANGED = { dps = 0 } })
      H.Show()
      press(top().weights)
      local p = panel("weights")
      local function hint(token)
        for _, r in ipairs(p.rows) do
          if shown(r.frame) and r.token == token then return shown(r.worth) and textOf(r.worth) or nil end
        end
      end
      -- K is 7: ten Agility at 0.7086 add 1.01 DPS; one weapon DPS at 7.35 adds 1.05.
      assert.same({ "10 = +1.0 DPS", "10 = +0.9 DPS", "10 = +0.9 DPS", "1 = +1.1 DPS" },
        { hint("AGI"), hint("STR"), hint("AP"), hint("DPS") })
      assert.is_nil(hint("STA"))
      assert.is_nil(hint("ARMOR"))
      typeInto(p.boxes.AGI.box, "2")
      runTimers()
      assert.is_nil(hint("AGI"))
      assert.equal("10 = +0.9 DPS", hint("STR"))
      -- Without the DPS model, no hints at all.
      result.model = { kind = "role", role = "healer", K = 0.2, weights = {} }
      H.RefreshIfShown(true)
      assert.is_nil(hint("STR"))
    end)

    it("is narrower at the least window", function()
      W.state(H._view.container).width = 520
      H.Show()
      press(top().weights)
      assert.equal(318, W.state(panel("weights")).width)
    end)

    it("shows the weights the character's numbers set, to two decimals", function()
      local U = GC.ForeverUpgrades
      result.model = U.DpsModel("ROGUE", { ap = 100, rap = 50, crit = 0.05, apPer = { STR = 1, AGI = 1 }, rapPer = { AGI = 1 },
        critPer = { AGI = 0.0005 } }, { MAINHAND = { dps = 8, speed = 1.8 }, OFFHAND = { dps = 6 }, RANGED = { dps = 0 } })
      H.Show()
      press(top().weights)
      local p = panel("weights")
      assert.equal("Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up."
        .. " Change a number and yours stay until Reset.", textOf(p.derived))
      assert.same({ "0.71", "0.65", "0.65", "7.35" }, { W.state(p.boxes.AGI.box).text, W.state(p.boxes.STR.box).text,
        W.state(p.boxes.AP.box).text, W.state(p.boxes.DPS.box).text })
      typeInto(p.boxes.STA.box, "0.5")
      assert.same({ AGI = 0.71, STR = 0.65, AP = 0.65, DPS = 7.35, STA = 0.5, ARMOR = 0.01 }, prefs.weights.ROGUE)
    end)

    it("shows a caster's weights from its character, names its spec and role, and offers no strength", function()
      _G.UnitClass = function() return "Shaman", "SHAMAN", 7 end
      local spec = GC.HeroSpec.Resolve("SHAMAN", { { line = 375, spent = 20, name = "Elemental Combat" } })
      result.model = GC.HeroModels.Weigh("caster", "SHAMAN", spec, nil)
      result.heroSpec = spec
      result.weightsCtx = { char = "Ana Lane-6949", spec = "elemental", settled = true }
      H.Show()
      press(top().weights)
      local p = panel("weights")
      local shownStats = statsShown(p)
      assert.equal("INT", shownStats[1])
      for _, token in ipairs(shownStats) do
        assert.is_true(token ~= "STR" and token ~= "AGI" and token ~= "AP" and token ~= "DPS", token)
      end
      assert.equal("These come from your character and its spec, Elemental Combat, as caster. They change as it levels,"
        .. " gears up or spends talent points. Change a number and yours stay until Reset.", textOf(p.derived))
      typeInto(p.boxes.STA.box, "0.7")
      assert.equal(0.7, prefs.heroChars["Ana Lane-6949"].sets.elemental.STA)
    end)

    it("switches a rogue between Sinister Strike and Backstab and rebuilds", function()
      H.Show()
      H.TogglePanel("weights")
      local st = panel("weights").style
      assert.is_true(shown(st.switch))
      builds = 0
      press(st.backstab)
      assert.equal("backstab", prefs.heroStyle)
      assert.equal(1, builds)
      _G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
      result.model = nil
      H.RefreshIfShown(true)
      assert.is_false(shown(st.switch))
      assert.same({ "STR", "DPS", "AGI", "STA", "ARMOR", "AP" }, statsShown(panel("weights")))
    end)

    it("shows the gold toward a mount: its panel, a riding cost typed, a line to share", function()
      H.Show()
      press(top().mount.frame)
      local p = panel("mount")
      assert.is_true(shown(p))
      local anchor = W.state(p).points[1]
      assert.same({ "TOPRIGHT", H._view.container, "TOPRIGHT" }, { anchor[1], anchor[2], anchor[3] })
      assert.equal("Gold for your mount", textOf(p.title))
      assert.equal("111500c of 1000000c", textOf(p.big))
      assert.equal("12 items fetch more on the AH", textOf(p.lines.gain.text))
      press(p.sell)
      assert.equal("sell", views[#views])
      -- The pieces on the list, and what they leave toward it.
      press(plate().add)
      assert.truthy(textOf(p.pace.text):find("The 3 upgrades on your list leave 105000c toward it.", 1, true))
      local box = p.cost.box
      box:SetFocus()
      typeInto(box, "35g")
      box:ClearFocus()
      assert.equal(350000, prefs.mountCost)
      box:SetFocus()
      typeInto(box, "")
      box:ClearFocus()
      assert.is_nil(prefs.mountCost)
      press(p.secondary)
      assert.truthy(chat)
      press(top().weights)
      assert.equal("weights", H._state.panel)
    end)

    it("keeps the movement keys the player's while a side panel is up, in a fight too", function()
      H.Show()
      H.TogglePanel("weights")
      local p = panel("weights")
      assert.is_true(W.state(p).keyboard)
      assert.is_true(p:GetPropagateKeyboardInput())
      local scripts = W.state(p).scripts
      scripts.OnKeyDown(p, "W")
      assert.is_true(p:GetPropagateKeyboardInput())
      scripts.OnKeyDown(p, "ESCAPE")
      assert.is_false(p:GetPropagateKeyboardInput())
      assert.is_nil(H._state.panel)
      scripts.OnKeyUp(p, "ESCAPE")
      assert.is_true(p:GetPropagateKeyboardInput())
      H.TogglePanel("weights")
      scripts.OnKeyDown(p, "ESCAPE")
      _G.InCombatLockdown = function() return true end
      scripts.OnKeyUp(p, "ESCAPE")
      assert.is_false(p:GetPropagateKeyboardInput())
      _G.InCombatLockdown = function() return false end
      W.state(p).hooks.OnShow(p)
      assert.is_true(p:GetPropagateKeyboardInput())
    end)

    it("explains itself the first time it opens, until the player has read it, and from ? after", function()
      prefs.heroGuide = nil
      H.Show()
      local g = H._view.guide
      assert.is_true(shown(g))
      assert.equal("How HERO works", textOf(g.title))
      assert.equal("The strip shows what you wear in every slot. A figure under a slot: the auction house has something"
        .. " better for it. Hover a slot to see why it has none.", textOf(g.steps[1].text))
      assert.equal("Got it", textOf(g.primary.text))
      press(g.primary)
      assert.is_true(prefs.heroGuide)
      assert.is_false(shown(g))
      H.Hide()
      H.Show()
      assert.is_false(shown(g))
      press(top().help)
      assert.is_true(shown(g))
      press(top().help)
      assert.is_false(shown(g))
    end)
  end)

  describe("the live service", function()
    it("hands item data to the live service, shown or not, with no timer of its own", function()
      builds = 0
      H.OnItemInfo(42)
      H.Show()
      assert.equal(1, builds)
      H.OnItemInfo(42)
      H.Hide()
      assert.same({ "iteminfo 42", "open", "iteminfo 42", "close" }, asked)
      assert.equal(0, #timers)
    end)

    it("hands a change of gold or gear on, and reads the gold toward a mount again only then", function()
      builds, snapshots = 0, 0
      H.OnChange()
      assert.same({ "change" }, asked)
      assert.equal(0, snapshots)
      H.Show()
      assert.equal(1, snapshots)
      H.OnChange()
      assert.equal(2, snapshots)
      H.Render(result, NOW)
      assert.equal(2, snapshots)                                    -- a paint alone does not walk the bags
      H.OnBags()
      assert.equal(3, snapshots)
      H.Hide()
      H.OnChange()
      H.OnBags()
      assert.equal(3, snapshots)
      assert.equal(0, #timers)
    end)

    it("stops the live service when the window closes under the tab, and opens it again when it is back", function()
      local c = H._view.container
      H.Show()
      builds, snapshots = 0, 0
      W.state(c).hooks.OnHide(c)
      W.state(c).hooks.OnShow(c)
      assert.same({ "open", "close", "open" }, asked)
      assert.equal(1, builds)
      H.RefreshIfShown(true, "mount")
      assert.equal(2, snapshots)
      for _, why in ipairs({ "weights", "style", "source", "share" }) do
        H.RefreshIfShown(true, why)
        assert.equal(2, snapshots, why)
        assert.equal(why, asked[#asked])
      end
    end)

    it("hands Forever Leveling BiS's changes to the live service, with no timer of its own", function()
      H.OnFlbChanged()
      H.Show()
      H.OnFlbChanged()
      assert.same({ "flb", "open", "flb" }, asked)
      assert.equal(0, #timers)
    end)

    it("paints the overview the service holds at each answer", function()
      H.Show()
      assert.equal("+1.7 DPS", textOf(plate().big))
      ov.slots[4].offer = offer(101, "Webwing Cloak", 1000, 15, "set")
      H.Render(result, NOW)
      assert.equal("+2.7 DPS", textOf(plate().big))
    end)
  end)
end)
