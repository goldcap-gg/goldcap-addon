local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/FarmFrame.lua: WoW: Forever's FARM tab, the owner's mockup (07.12): the session running, the
-- four tiles, best loot and where, the last sessions, and the page before any loot. What it shows
-- is Core/FarmView.lua's model (spec/farm_view_spec.lua) of a real farm record (Core/ForeverFarm.lua);
-- the seams: the client service (GC.FarmClient) builds that model at the tab's clock, names the
-- zones and ends a session; the window (GC.Sniper) and Settings are doubles that remember what they
-- were asked; C_Timer's ticker is held so a case runs it. The widgets are spec/support/wow_frames.lua's.
describe("FARM tab", function()
  local GC, T, F, rec, cfg, here, now, tick, saved, views, toggled, windowShown, settingsOpened, writes, miniOn
  local KEYS = { "C_Item", "C_Timer", "GameTooltip", "GetCoinTextureString", "time", "ITEM_QUALITY_COLORS" }
  local T0 = 1800000000
  local ZONES = { [14] = "Durotar", [17] = "The Barrens" }
  local NAMES = { [7909] = "Aquamarine", [2589] = "Linen Cloth", [4306] = "Silk Cloth", [3333] = "Dry Scorpid Eye" }
  local PRICES = { [2589] = { 13, 60 }, [4306] = { 150, 100 }, [7909] = { 10000, 40000 }, [3333] = { 95, nil } }
  local function price(id)
    local p = PRICES[id]
    if not p then return nil, nil end
    return p[1], p[2]
  end

  local function textOf(fs) return helper.plain(W.state(fs).text or "") end
  local function shown(widget) return W.state(widget).shown and true or false end
  local function press(widget) W.state(widget).scripts.OnClick(widget, "LeftButton", false) end
  local function view() return T._view end

  -- A loot at `at` seconds after T0 in zone `map`: the session it starts or carries on, `items`
  -- ({ id, units, quality }) and `coin`.
  local function loot(at, map, items, coin)
    local s = F.Loot(rec, T0 + at, map, price)
    F.Coin(s, coin or 0)
    for _, it in ipairs(items or {}) do F.Receive(s, it[1], it[2], it[3]) end
    return s
  end
  -- The player at it every 15 s from `from` to `to` (FarmClient's poll), and the tab's clock at `to`.
  local function farmTo(from, to, map)
    for at = from + 15, to, 15 do F.Activity(rec, T0 + at, map or 14, price) end
    now = T0 + to
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    W.install()
    W.CLIENT_METRICS = true
    now, tick, views, toggled, windowShown, settingsOpened = T0, nil, {}, false, true, false
    _G.time = function() return now end
    _G.C_Timer = {
      NewTicker = function(_, fn) tick = fn; return { Cancel = function() tick = nil end } end,
      After = function(_, fn) fn() end,
    }
    _G.C_Item = {
      GetItemIconByID = function(id) return 100000 + id end,
      GetItemNameByID = function(id) return NAMES[id] end,
      GetItemQualityByID = function(id) return ({ [7909] = 2, [3333] = 0 })[id] or 1 end,
    }
    _G.GetCoinTextureString = function(c) return c .. "c" end
    _G.ITEM_QUALITY_COLORS = { [0] = { r = 0.62, g = 0.62, b = 0.62 }, [1] = { r = 1, g = 1, b = 1 },
      [2] = { r = 0.12, g = 1, b = 0, hex = "|cff1eff00" } }
    _G.GameTooltip = { SetOwner = function() end, SetText = function() end, Show = function() end, Hide = function() end }

    GC = helper.loadModule("UI/Theme.lua", {})
    for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua", "Core/FarmView.lua" }) do
      helper.loadModule(f, GC)
    end
    helper.loadModule("UI/Kit/Bar.lua", GC)                       -- after UI/Theme.lua in the TOC, as here
    helper.loadModule("UI/FarmFrame.lua", GC)
    T, F = GC.Farm, GC.ForeverFarm
    rec, cfg, here = F.Record({}, "Player-1"), {}, 14
    GC.FarmClient = {
      View = function(at) return GC.FarmView.Build(rec, at, price, cfg, here) end,
      Reset = function() F.Close(rec, price); return true end,
      NAMES = { zone = function(map) return ZONES[map] end },
    }
    GC.Sniper = {
      ShowView = function(v) views[#views + 1] = v; if v == "farm" then T.Show() end end,
      IsWindowShown = function() return windowShown end,
      Toggle = function() toggled = true; windowShown = true end,
    }
    GC.SettingsUI = { Toggle = function() settingsOpened = true end, IsShown = function() return false end }
    -- The farm window over the game (UI/FarmMini_Camelot.lua): its switch.
    miniOn = false
    GC.FarmMini = { IsOn = function() return miniOn end, Toggle = function() miniOn = not miniOn end }
    -- Every string the tab writes, counted: a tick that changes nothing writes nothing.
    writes = 0
    local setText = GC.Theme.Parts.setText
    GC.Theme.Parts.setText = function(...) writes = writes + 1; return setText(...) end
    local host = CreateFrame("Frame")
    W.state(host).width, W.state(host).height = 720, 600
    T.Attach(host, { panelLeft = 88, panelRightInset = 32, top = -36, bottom = 12, rowWidth = 600, rowHeight = 32 })
    W.state(view().container).width, W.state(view().container).height = 600, 552
  end)

  after_each(function()
    W.CLIENT_METRICS = false
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  -- The tab at `w` x `h`: every string it shows whole (one that does not wrap as wide as its words),
  -- and every block inside the tab's width.
  local function fits(w, h)
    W.state(view().container).width, W.state(view().container).height = w, h
    T._Paint(true)
    for _, fs in ipairs(view().texts) do
      local s = W.state(fs)
      if s.shown and s.wordWrap == false and (s.text or "") ~= "" then
        assert.is_true(s.width + 0.001 >= fs:GetStringWidth(), ("%q cut at %d"):format(textOf(fs), w))
      end
    end
    for name, r in pairs(view().rects) do
      assert.is_true(r.x >= 0 and r.x + r.w <= w + 0.001, ("%s past the right edge at %d"):format(name, w))
      assert.is_true(r.y >= 0 and r.y + r.h <= h + 0.001, ("%s past the bottom at %d x %d: %d"):format(name, w, h, r.y + r.h))
    end
  end

  -- The last sessions' rows on screen, a row's cells as words.
  local function rowsShown()
    local out = {}
    for _, row in ipairs(view().list.rows) do
      if shown(row) then
        local cells = {}
        for i = 1, 5 do cells[i] = textOf(row.cells[i]) end
        out[#out + 1] = table.concat(cells, " | ")
      end
    end
    return out
  end

  local function lootShown(rows)
    local out = {}
    for _, r in ipairs(rows) do
      if shown(r.frame) then
        out[#out + 1] = ("%s = %s [%s]"):format(textOf(r.name), textOf(r.value), textOf(r.chip.text))
      end
    end
    return out
  end

  describe("the tab", function()
    it("builds hidden over the Deals list's region, and paints and starts its clock at the first Show", function()
      local c = view().container
      assert.is_false(shown(c))
      assert.same({ "TOPLEFT", W.state(c).parent, "TOPLEFT", 88, -36 }, W.state(c).points[1])
      assert.is_nil(view().now)
      T.Show()
      assert.is_true(T.IsShown())
      assert.is_function(tick)
      T.Hide()
      assert.is_false(T.IsShown())
      assert.is_nil(tick)                                           -- the clock stops with the tab
    end)

    it("opens on /gc farm away from the auction house, without hiding a window already up", function()
      windowShown = false
      assert.is_true(T.Open())
      assert.is_true(toggled)
      assert.equal("farm", views[#views])
      toggled = false
      T.Open()
      assert.is_false(toggled)
    end)
  end)

  describe("before any loot", function()
    it("says what the tab will show, how a session ends, and when a loot card shows", function()
      T.Show()
      local e = view().empty
      assert.is_true(shown(e.frame))
      assert.is_false(shown(view().now.frame))
      assert.is_false(shown(view().list.frame))
      assert.equal("Nothing farmed yet", textOf(e.title))
      assert.equal("A loot card pops up for an item worth 10000c or more, or of rare quality or better.", textOf(e.cardText))
      assert.equal("Settings > LOOT", textOf(e.settings.text))
      press(e.settings)
      assert.is_true(settingsOpened)
    end)

    it("says the loot card is off when the player turned it off", function()
      cfg.lootCard = false
      T.Show()
      assert.equal("Loot cards are off.", textOf(view().empty.cardText))
    end)
  end)

  describe("sharing", function()
    it("says over the last sessions only that they are not shared, and explains it on hover", function()
      loot(1000, 1411, {}, 100)
      local build, on = GC.FarmClient.View, false
      GC.FarmClient.View = function(at)
        local vm = build(at)
        vm.share = on
        return vm
      end
      T.Show()
      local share, lines = view().list.share, {}
      assert.equal("Sharing off", textOf(share.text))
      local had = _G.GameTooltip
      _G.GameTooltip = { SetOwner = function() end, SetText = function(_, s) lines[1] = s end,
        AddLine = function(_, s) lines[2] = s end, Show = function() end, Hide = function() end }
      W.state(share).scripts.OnEnter(share)
      _G.GameTooltip = had
      assert.equal("Share farm sessions", lines[1])
      assert.is_truthy(lines[2]:gsub("%s+", " "):find("never your character's name", 1, true))
      on = true
      T.RefreshIfShown()
      assert.is_false(share:IsShown())
    end)
  end)

  describe("a session running", function()
    before_each(function()
      loot(0, 14, { { 2589, 4, 1 }, { 3333, 1, 0 } }, 35)
      farmTo(0, 60)
      loot(60, 14, { { 7909, 1, 2 } })
      farmTo(60, 120)
    end)

    it("shows NOW, where, how long, the tiles, what gold an hour counts, best loot and where", function()
      T.Show()
      local n = view().now
      assert.is_false(shown(view().empty.frame))
      assert.is_false(shown(view().idle.frame))
      assert.same({ "NOW", "Durotar", "farming for 2m", "New session" },
        { textOf(n.label), textOf(n.zone), textOf(n.time), textOf(n.button.text) })
      local tiles = {}
      for i, t in ipairs(n.tiles) do tiles[i] = { textOf(t.label), textOf(t.value), textOf(t.sub) } end
      assert.same({
        { "GOLD AN HOUR", "in 3 min", "shows after 5 min" },
        { "COIN", "35c", "looted" },
        { "ITEMS AT A VENDOR", "10147c", "if you sell it all there" },
        { "ITEMS ON THE AH", "38228c", "after the AH's 5% cut" },
      }, tiles)
      assert.equal("Gold an hour counts the coin and each item at the better of a vendor and the AH.", textOf(n.basis))
      assert.equal("BEST LOOT", textOf(n.loot.head))
      assert.same({ "Aquamarine x1 = 38000c [AH]", "Linen Cloth x4 = 228c [AH]", "Dry Scorpid Eye x1 = 95c [Vendor]" },
        lootShown(n.loot.rows))
      assert.equal("WHERE", textOf(n.where.head))
      local z = n.where.rows[1]
      assert.same({ "Durotar", "1m" }, { textOf(z.name), textOf(z.time) })
      assert.is_true(shown(z.bar))
      -- Nothing ended yet.
      assert.equal("LAST SESSIONS", textOf(view().list.head))
      assert.same({}, rowsShown())
      assert.equal("No finished sessions yet.", textOf(view().list.none))
    end)

    it("runs its clock on each tick, and a tick that changes nothing writes nothing", function()
      T.Show()
      local n = view().now
      farmTo(120, 180)
      tick()
      assert.equal("farming for 3m", textOf(n.time))
      assert.equal("in 2 min", textOf(n.tiles[1].value))
      writes = 0
      tick()
      tick()
      assert.equal(0, writes)
      -- A tick that moves only the time writes only what moved: the strip's time and gold an hour.
      farmTo(180, 240)
      tick()
      assert.equal("farming for 4m", textOf(n.time))
      assert.is_true(writes <= 4, ("%d strings written for a minute of time"):format(writes))
      -- Five minutes farmed: gold an hour, and what the session made in how long under it.
      farmTo(240, 300)
      tick()
      assert.equal(math.floor((35 + 38000 + 228 + 95) * 3600 / 300) .. "c", textOf(n.tiles[1].value))
      assert.equal("38358c in 5m", textOf(n.tiles[1].sub))
    end)

    it("paints a loot as it comes, without waiting for the clock", function()
      T.Show()
      loot(130, 14, { { 4306, 2, 1 } })
      now = T0 + 130
      T.RefreshIfShown()
      assert.same({ "Aquamarine x1 = 38000c [AH]", "Silk Cloth x2 = 300c [Vendor]", "Linen Cloth x4 = 228c [AH]" },
        lootShown(view().now.loot.rows))
    end)

    it("ends the session on New session: the strip says the next loot starts one, and the session is a row", function()
      T.Show()
      press(view().now.button)
      assert.is_nil(rec.cur)
      assert.is_false(shown(view().now.frame))
      assert.is_true(shown(view().idle.frame))
      assert.equal("No farm session yet: your next loot starts one.", textOf(view().idle.title))
      -- When counts from its last loot, a minute before the click.
      assert.same({ "1m ago | Durotar | 1m | 38358c | under 5 min" }, rowsShown())
      assert.is_false(shown(view().list.none))
    end)

    it("turns the farm window on and off from the strip, running or not", function()
      T.Show()
      assert.equal("Farm window", view().now.mini.label)
      assert.is_true(shown(view().now.mini))
      press(view().now.mini)
      assert.is_true(miniOn)
      assert.is_true(T._Words().now.mini)                          -- the NOW strip's button lights up
      press(view().now.button)                                     -- New session: the idle strip has it too
      assert.equal("Farm window", view().idle.mini.label)
      assert.is_true(shown(view().idle.mini))
      press(view().idle.mini)
      assert.is_false(miniOn)
      GC.FarmMini = nil                                            -- not loaded: no button
      T._Paint(true)
      assert.is_false(shown(view().idle.mini))
    end)

    it("opens a session's best loot under its row, and shuts it on a second click", function()
      T.Show()
      press(view().now.button)
      local row, open = view().list.rows[1], view().list.open
      assert.is_false(shown(open))
      press(row)
      assert.is_true(shown(open))
      assert.equal("BEST LOOT", textOf(open.head))
      assert.same({ "Aquamarine x1 = 38000c [AH]", "Linen Cloth x4 = 228c [AH]", "Dry Scorpid Eye x1 = 95c [Vendor]" },
        lootShown(view().list.loot))
      assert.is_true(shown(row.sel))
      press(row)
      assert.is_false(shown(open))
      assert.is_false(shown(row.sel))
    end)

    it("ends a session idle for ten minutes on screen, at the clock's next tick", function()
      T.Show()
      now = T0 + 60 + 601
      tick()
      assert.is_true(shown(view().idle.frame))
      assert.equal(1, #rowsShown())
    end)

    it("writes every string again when it comes back from a hide", function()
      T.Show()
      T.Hide()
      local restamped, restamp = 0, GC.Theme.Parts.restamp
      GC.Theme.Parts.restamp = function(owner) if owner == view() then restamped = restamped + 1 end; return restamp(owner) end
      T.Show()
      assert.is_true(restamped >= 1)
    end)
  end)

  -- The longest languages: German's words, Russian's and French's sentences. Every string the tab
  -- shows wraps or is as wide as its words, and every block stays inside the tab, at the least
  -- window and the default one.
  for _, code in ipairs({ "deDE", "ruRU", "frFR" }) do
    it("fits the least window and the default one in " .. code, function()
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local words = loc.Locales[code]
      GC.L = setmetatable({}, { __index = function(_, k) return words[k] or k end })
      T.Show()
      fits(520, 422)                                               -- before any loot
      loot(0, 17, { { 2589, 4, 1 }, { 7909, 1, 2 } }, 35)
      F.Close(rec, price)
      loot(1000, 14, { { 4306, 2, 1 }, { 3333, 1, 0 } }, 12)
      now = T0 + 1060
      fits(520, 422)
      fits(600, 552)
      assert.are_not.equal("New session", textOf(view().now.button.text))  -- the language took
      press(view().list.rows[1])
      fits(520, 422)
      press(view().now.button)
      fits(600, 552)
    end)
  end
end)
