local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/FarmMini_Camelot.lua: WoW: Forever's farm window over the game, small and bigger on one toggle,
-- off until the player turns it on. What it shows is Core/FarmView.lua's Mini (spec/farm_view_spec.lua)
-- of a real farm record (Core/ForeverFarm.lua); the seams: the client service (GC.FarmClient) builds
-- that model at the window's clock with the free bag slots, names the zones and ends a session; the
-- FARM tab, the SOLD card's hover and chat are doubles that remember what they were asked; C_Timer's
-- ticker is held so a case runs it. The widgets are spec/support/wow_frames.lua's.
describe("the farm window over the game (WoW: Forever)", function()
  local GC, M, F, rec, cfg, now, tick, saved, printed, opened, hovered, itemTips, writes, bags, model
  local KEYS = { "C_Item", "C_Timer", "GameTooltip", "GetCoinTextureString", "time", "ITEM_QUALITY_COLORS", "UIParent" }
  local T0 = 1800000000
  local ZONES = { [14] = "Durotar" }
  local NAMES = { [769] = "Chunk of Boar Meat", [2318] = "Light Leather", [771] = "Chipped Boar Tusk", [4496] = "Small Brown Pouch" }
  -- A unit at a vendor, and its AH value before the cut. The pouch has no AH price.
  local PRICES = { [769] = { 3, 144 }, [2318] = { 15, 80 }, [771] = { 38, 99 }, [4496] = { 125, nil } }
  local function price(id)
    local p = PRICES[id]
    if not p then return nil, nil end
    return p[1], p[2]
  end

  local function textOf(fs) return helper.plain(W.state(fs).text or "") end
  local function press(b) W.state(b).scripts.OnClick(b, "LeftButton", false) end
  local function view() return M._view end
  -- On screen: it and every parent up to the screen shown.
  local function onScreen(r)
    while r do
      if not W.state(r).shown then return false end
      r = r:GetParent()
    end
    return true
  end
  local function shownText(fs) return onScreen(fs) and textOf(fs) or nil end

  -- A loot at `at` seconds after T0 in Durotar: the session it starts or carries on, `items`
  -- ({ id, units, quality }) and `coin`.
  local function loot(at, items, coin)
    local s = F.Loot(rec, T0 + at, 14, price)
    F.Coin(s, coin or 0)
    for _, it in ipairs(items or {}) do F.Receive(s, it[1], it[2], it[3]) end
    return s
  end
  -- The player at it every 15 s from `from` to `to` (FarmClient's poll), and the window's clock at `to`.
  local function farmTo(from, to)
    for at = from + 15, to, 15 do F.Activity(rec, T0 + at, 14, price) end
    now = T0 + to
  end
  -- Five minutes in Durotar: boar meat, leather and tusks, and 13c.
  local function farmed()
    loot(0, { { 769, 6, 1 }, { 2318, 5, 1 } }, 13)
    farmTo(0, 300)
    loot(300, { { 769, 4, 1 }, { 2318, 3, 1 }, { 771, 3, 0 } })
  end
  local function totals() return F.Totals(rec.cur or rec.past[1], price, "best", now) end
  local function on()
    cfg.farmMini = true
    assert.is_true(M.Apply())
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    W.install()
    W.CLIENT_METRICS = true
    now, tick, printed, opened, hovered, itemTips, bags, model = T0, nil, {}, 0, {}, {}, 14, nil
    _G.time = function() return now end
    _G.C_Timer = {
      NewTicker = function(_, fn)
        local handle = { fn = fn }
        handle.Cancel = function() if tick == handle.fn then tick = nil end; handle.cancelled = true end
        tick = fn
        return handle
      end,
      After = function(_, fn) fn() end,
    }
    _G.C_Item = {
      GetItemIconByID = function(id) return 100000 + id end,
      GetItemNameByID = function(id) return NAMES[id] end,
      GetItemQualityByID = function(id) return ({ [771] = 0 })[id] or 1 end,
    }
    _G.GetCoinTextureString = function(c) return c .. "c" end
    _G.ITEM_QUALITY_COLORS = { [0] = { r = 0.62, g = 0.62, b = 0.62 }, [1] = { r = 1, g = 1, b = 1 } }
    _G.GameTooltip = { SetOwner = function() end, SetText = function() end, AddLine = function() end,
      Show = function() end, Hide = function() end, SetItemByID = function(_, id) itemTips[#itemTips + 1] = id end }

    GC = helper.loadModule("UI/Theme.lua", {})
    for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua", "Core/FarmView.lua" }) do
      helper.loadModule(f, GC)
    end
    _G.UIParent = CreateFrame("Frame")
    W.state(_G.UIParent).shown = true
    helper.loadModule("UI/FarmMini_Camelot.lua", GC)
    M, F = GC.FarmMini, GC.ForeverFarm
    rec, cfg = F.Record({}, "Player-1"), {}
    GC.db = { settings = { sniper = cfg } }
    GC.FarmClient = {
      Mini = function(at)
        if model ~= nil then return model or nil end
        local m = GC.FarmView.Mini(rec, at, price, cfg)
        if m then m.bags = bags end
        return m
      end,
      Totals = function() local s = F.Latest(rec, now, price); return s and totals() or nil end,
      Reset = function() F.Close(rec, price); return true end,
      NAMES = { zone = function(map) return ZONES[map] end },
    }
    GC.Print = function(m) printed[#printed + 1] = m end
    GC.Farm = { Open = function() opened = opened + 1; return true end }
    GC.Sold = { Farm = { Hover = function(owner, t) hovered[#hovered + 1] = { owner, t } end } }
    -- Every string the window writes, counted: a tick that changes nothing writes nothing.
    writes = 0
    local setText = GC.Theme.Parts.setText
    GC.Theme.Parts.setText = function(...) writes = writes + 1; return setText(...) end
  end)

  after_each(function()
    W.CLIENT_METRICS = false
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  -- Every string on screen whole: one that does not wrap is as wide as its words. A button's label,
  -- anchored to both its edges, is as wide as the button: the kit fits it there.
  local function whole()
    for _, fs in ipairs(view().frame.texts) do
      local s = W.state(fs)
      if onScreen(fs) and s.wordWrap == false and (s.text or "") ~= "" and fs:GetNumPoints() < 2 then
        assert.is_true(s.width + 0.001 >= fs:GetStringWidth(), ("%q cut"):format(textOf(fs)))
      end
    end
  end

  it("is off until the player turns it on, and comes up at the left of the screen", function()
    assert.is_false(M.Apply())
    assert.is_nil(view().frame)
    on()
    local f = view().frame
    assert.is_true(onScreen(f))
    assert.same({ "LEFT", _G.UIParent, "LEFT", 16, 60 }, { f:GetPoint(1) })
    local s = W.state(f)
    assert.same({ "MEDIUM", true, true }, { s.strata, s.clamped, s.movable })
    assert.is_function(tick)
    assert.is_true(M.IsShown())
  end)

  it("says, small, how far the session is from gold an hour, and what it earned so far", function()
    loot(0, { { 769, 2, 1 } })
    farmTo(0, 120)
    loot(120, { { 2318, 3, 1 } })
    on()
    local s = view().small
    assert.same({ "GOLD AN HOUR", "02:00", "in 3 min", totals().total .. "c earned" },
      { shownText(s.label), shownText(s.clock), shownText(s.value), shownText(s.sub) })
    assert.is_nil(shownText(s.pill.text))                         -- 14 free: no pill
    whole()
  end)

  it("says, small, gold an hour once five minutes are farmed, and the bags once few slots are left", function()
    farmed()
    bags = 3
    on()
    local s, t = view().small, totals()
    assert.same({ "GOLD AN HOUR", "05:00", t.perHour .. "c", t.total .. "c earned", "3" },
      { shownText(s.label), shownText(s.clock), shownText(s.value), shownText(s.sub), shownText(s.pill.text) })
    bags = 0
    M._Paint(false)
    assert.equal("0", shownText(s.pill.text))
    whole()
  end)

  it("shows the last session once it ended, and the session that ends while it shows", function()
    farmed()
    on()
    now = T0 + 300 + 601                                            -- ten minutes without loot
    tick()
    local s, t = view().small, totals()
    assert.same({ "LAST FARM", "10m ago", t.perHour .. "c an hour", t.total .. "c in 5m" },
      { shownText(s.label), shownText(s.clock), shownText(s.value), shownText(s.sub) })
    assert.is_nil(rec.cur)
  end)

  it("says nothing was farmed yet, also before the client names the character", function()
    model = false                                                   -- FarmClient.Mini answers nil
    on()
    assert.equal("No farm session yet: your next loot starts one.", shownText(view().small.none))
    assert.is_nil(shownText(view().small.label))
    model = nil
    M._Paint(true)
    assert.equal("No farm session yet: your next loot starts one.", shownText(view().small.none))
  end)

  it("shows the farm tooltip of the SOLD card on the small one's hover, none on the bigger one's", function()
    farmed()
    on()
    local f = view().frame
    W.state(f).scripts.OnEnter(f)
    assert.equal(1, #hovered)
    assert.equal(totals().total, hovered[1][2].total)
    press(view().small.more)
    W.state(f).scripts.OnEnter(f)
    assert.equal(1, #hovered)
  end)

  it("grows bigger on +, keeps it, and back on -", function()
    farmed()
    on()
    press(view().small.more)
    assert.is_true(cfg.farmMiniBig)
    local g, t = view().big, totals()
    assert.same({ "Durotar", "NOW", "05:00", "GOLD AN HOUR", t.perHour .. "c" },
      { shownText(g.zone), shownText(g.status), shownText(g.clock), shownText(g.heroLabel), shownText(g.heroValue) })
    assert.same({ "Coin", "13c", "Items", t.value .. "c", "Earned", t.total .. "c" },
      { shownText(g.rows[1].name), shownText(g.rows[1].value), shownText(g.rows[2].name), shownText(g.rows[2].value),
        shownText(g.rows[3].name), shownText(g.rows[3].value) })
    assert.is_nil(shownText(view().small.label))
    -- Best loot, worth first, each where it sells better.
    local rows = {}
    for _, r in ipairs(g.loot) do
      if onScreen(r.frame) then rows[#rows + 1] = shownText(r.name) .. " | " .. shownText(r.value) .. " | " .. shownText(r.chip.text) end
    end
    assert.same({ "Chunk of Boar Meat x10 | 1360c | AH", "Light Leather x8 | 608c | AH", "Chipped Boar Tusk x3 | 282c | AH" }, rows)
    W.state(g.loot[1].frame).scripts.OnEnter(g.loot[1].frame)
    assert.same({ 769 }, itemTips)
    assert.equal("14 free", shownText(g.bagValue))
    assert.equal("New session", g.reset.label)
    assert.is_true(onScreen(g.reset))
    whole()
    press(g.less)
    assert.is_nil(cfg.farmMiniBig)
    assert.equal("GOLD AN HOUR", shownText(view().small.label))
    assert.is_nil(shownText(g.status))
  end)

  it("says PAUSED while the player stands still, and the clock stands", function()
    farmed()
    cfg.farmMiniBig = true
    on()
    now = T0 + 300 + 181
    tick()
    assert.same({ "PAUSED", "05:30" }, { shownText(view().big.status), shownText(view().big.clock) })
  end)

  it("ends the session on New session, and opens the FARM tab on Open FARM", function()
    farmed()
    cfg.farmMiniBig = true
    on()
    press(view().big.reset)
    assert.is_nil(rec.cur)
    assert.same({ "LAST FARM", "Just now" }, { shownText(view().big.status), shownText(view().big.clock) })
    assert.is_false(onScreen(view().big.reset))                    -- nothing runs: no New session
    press(view().big.open)
    assert.equal(1, opened)
  end)

  it("names a full bag and the items with no AH price", function()
    farmed()
    loot(310, { { 4496, 1, 1 } })
    bags = 0
    cfg.farmMiniBig = true
    on()
    assert.equal("Bags full", shownText(view().big.bagValue))
    assert.equal("1 items have no AH price yet: scan the auction house.", shownText(view().big.unpriced))
  end)

  it("compares gold an hour with the player's usual from three sessions", function()
    local function hour(coin, at)
      return { start = at, lastLoot = at, ended = at, loots = 2, coin = coin, lootPlayed = 3600, items = {}, zones = {} }
    end
    farmed()
    rec.past = { hour(1000, -9000), hour(2000, -8000) }
    cfg.farmMiniBig = true
    on()
    assert.is_nil(shownText(view().big.usual))
    rec.past[3] = hour(3000, -7000)
    M._Paint(false)
    local pct = math.floor((totals().perHour / 2000 - 1) * 100 + 0.5)
    assert.equal(("%d%% over your usual 2000c"):format(pct), shownText(view().big.usual))
  end)

  it("goes on the X, says once how to bring it back, and stops its clock", function()
    farmed()
    cfg.farmMiniBig = true
    on()
    press(view().big.close)
    assert.is_false(cfg.farmMini)
    assert.is_false(onScreen(view().frame))
    assert.is_nil(tick)
    assert.same({ "Farm window hidden. /gc farm mini or the minimap button brings it back." }, printed)
    M.Toggle()
    assert.is_true(onScreen(view().frame))
    M.Close()
    assert.equal(1, #printed)
  end)

  it("leaves what shows in place on a tick: the dot keeps breathing, the rows stay", function()
    farmed()
    cfg.farmMiniBig = true
    on()
    local pulse = view().frame.dot.pulse
    local plays, row = W.state(pulse).plays, view().big.loot[1].frame
    local hidden = 0
    local hide = row.Hide
    row.Hide = function(...) hidden = hidden + 1; return hide(...) end
    for i = 1, 3 do
      now = T0 + 300 + i
      tick()
    end
    assert.equal("05:03", shownText(view().big.clock))
    assert.equal(plays, W.state(pulse).plays)
    assert.equal(0, hidden)
  end)

  it("keeps the place the player drags it to", function()
    on()
    local f = view().frame
    f.GetLeft = function() return 120.4 end
    f.GetTop = function() return 500.6 end
    W.state(f).scripts.OnDragStart(f)
    W.state(f).scripts.OnDragStop(f)
    assert.same({ x = 120, y = 501 }, cfg.farmMiniAt)
    assert.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 120, 501 }, { f:GetPoint(1) })
  end)

  it("writes nothing on a tick that moves nothing, and keeps one frame and one clock", function()
    farmed()
    F.Close(rec, price)
    on()
    local f = view().frame
    writes = 0
    tick()
    tick()
    assert.equal(0, writes)
    on()
    on()
    assert.equal(f, view().frame)
    assert.is_function(tick)
  end)

  it("grows with a long translation instead of cutting it", function()
    farmed()
    GC.Locales.long = { ["Gold an hour"] = "Goldertrag pro Stunde beim Farmen in dieser Gegend",
      ["%s earned"] = "%s insgesamt verdient in dieser Farm-Sitzung bisher" }
    assert.is_true(GC.ActivateLocale("long"))
    on()
    local f = view().frame
    assert.is_true(f:GetWidth() > M.C.MIN_W)
    whole()
    press(view().small.more)
    whole()
    assert.equal(M.C.BIG_W, f:GetWidth())
  end)
end)
