local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")
local tsm = require("spec.support.tsm")

-- The TSM move window (UI/TsmMoveDialog.lua) on API-shaped doubles, over the real Core and adapter
-- (Core/TsmMigrate.lua, Services/TsmMove.lua) and the TSM fake (spec/support/tsm.lua): what the
-- preview says, the one button that moves, and what the window says after.
describe("TSM move window", function()
  local GC, restore, timers, said, selected
  local saved = {}
  local GLOBALS = { "C_Timer", "UnitFactionGroup", "debugprofilestop", "GetBuildInfo", "UIParent", "CreateColor",
    "UISpecialFrames", "ChatFontNormal", "MenuUtil", "GoldCapTsmMove" }

  local function text(fs) return W.state(fs).text end
  local function shown(r) return W.state(r).shown end
  local function window() return _G.GoldCapTsmMove end

  local function drain()
    while #timers > 0 do
      local frame = timers
      timers = {}
      for _, fn in ipairs(frame) do fn() end
    end
  end

  -- Every line the window shows, top to bottom as built.
  local function lines()
    local f, out = window(), {}
    for _, fs in ipairs({ f.title, f.profile, f.body, f.again, f.card.head }) do
      if shown(fs) then out[#out + 1] = text(fs) end
    end
    for _, fs in ipairs(f.card.lines) do
      if shown(fs) and shown(f.card) then out[#out + 1] = text(fs) end
    end
    for _, fs in ipairs({ f.keep, f.status }) do
      if shown(fs) then out[#out + 1] = text(fs) end
    end
    return out
  end

  before_each(function()
    for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
    restore = W.install()
    timers = {}
    _G.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    _G.UnitFactionGroup = function() return "Horde", "Horde" end
    _G.debugprofilestop, _G.GetBuildInfo = nil, nil
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.UIParent = W.CreateFrame("Frame")
    _G.UISpecialFrames = {}
    _G.ChatFontNormal = {}
    local create = _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, ...)
      local f = create(kind, name, parent, ...)
      if name then _G[name] = f end -- the client publishes a named frame; the double does not
      return f
    end
    GC = helper.loadModule("Core/Util.lua")
    said = {}
    GC.Print = function(msg) said[#said + 1] = msg end
    helper.loadModule("UI/Theme.lua", GC)
    GC.Theme.RefreshFonts("enUS")
    helper.loadModule("Core/ListStrings.lua", GC)
    helper.loadModule("Core/AppRuns.lua", GC)
    helper.loadModule("Core/TsmMigrate.lua", GC)
    helper.loadModule("Services/TsmMove.lua", GC)
    GC.db = { runs = {} }
    selected = nil
    GC.Buy = { SelectRun = function(code) selected = code end, RefreshIfShown = function() end }
    helper.loadModule("UI/TsmMoveDialog.lua", GC)
  end)

  after_each(function()
    restore()
    tsm.uninstall()
    for _, name in ipairs(GLOBALS) do _G[name] = saved[name] end
  end)

  local function profile()
    local p = tsm.profile({ "Herbs", "Herbs`Midnight" }, {
      ["i:2589"] = "Herbs", ["i:2592"] = "Herbs", ["i:236761"] = "Herbs`Midnight", ["p:2:i25"] = "Herbs",
    })
    p.operations.Mailing.Alt = tsm.op({ target = "Alt" })
    p.groups.Herbs.Mailing = { "Alt", override = true }
    return p
  end

  it("previews the profile: what moves and what stays in TSM", function()
    tsm.install({ Default = profile() }, { prices = { dbmarket = 500 } })
    GC.TsmMoveUI.Open()
    assert.is_true(shown(window()))
    assert.equal("DIALOG", W.state(window()).strata)
    assert.same({ "2", "3", "5" }, { text(window().stats[1].num), text(window().stats[2].num), text(window().stats[3].num) })
    assert.same({ "Groups", "Items", "Operations" },
      { text(window().stats[1].word), text(window().stats[2].word), text(window().stats[3].word) })
    assert.same({
      "MOVE FROM TSM",
      "TSM profile: Default",
      "Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one.",
      "Can't be moved: 4",
      "Battle pets: 1",
      "Crafting operations: 1",
      "Mailing operations: 1",
      "Auctioning minimum prices that are formulas: 1",
      "GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload.",
    }, lines())
    assert.is_true(shown(window().go))
    assert.equal("Make BUY lists", window().go.label)
    -- One profile: nothing to pick.
    assert.is_false(shown(window().pick))
  end)

  it("makes the lists with one press, says how far TSM has got, then what it made", function()
    tsm.install({ Default = profile() }, { prices = { dbmarket = 500 } })
    GC.TsmMoveUI.Open()
    window().go:GetScript("OnClick")(window().go)
    assert.equal("Asking TSM for prices: 0 of 3", text(window().status))
    assert.is_false(window().go:IsEnabled())
    drain()
    assert.equal("BUY lists made: 2", text(window().status))
    assert.is_false(shown(window().go))
    assert.same({ "BUY lists made: 2" }, said)
    assert.equal(GC.db.tsmMove.lists.Herbs, selected)
    assert.equal(500, GC.AppRuns.Get(selected).lines[1].cc)
  end)

  it("updates the same lists the second time, and says so before and after", function()
    tsm.install({ Default = profile() }, { prices = { dbmarket = 500 } })
    GC.TsmMoveUI.Open()
    window().go:GetScript("OnClick")(window().go)
    drain()
    tsm.install({ Default = profile() }, { prices = {} })
    GC.TsmMoveUI.Open()
    assert.equal("Lists from your last move: 2. They are updated, not made again.", text(window().again))
    window().go:GetScript("OnClick")(window().go)
    drain()
    assert.equal("BUY lists updated: 2\nItems TSM has no price for: 3. BUY uses its own price limit for them.",
      text(window().status))
  end)

  it("offers TSM's other profiles, and previews the one picked", function()
    local other = tsm.profile({ "Ore" }, { ["i:2771"] = "Ore", ["i:2772"] = "Ore" })
    tsm.install({ Default = profile(), Gathering = other })
    local entries
    _G.MenuUtil = { CreateContextMenu = function(_, generator)
      entries = {}
      generator(nil, { CreateButton = function(_, label, fn) entries[#entries + 1] = { text = label, fn = fn } end })
    end }
    GC.TsmMoveUI.Open()
    assert.is_true(shown(window().pick))
    assert.equal("Change profile", window().pick.label)
    window().pick:GetScript("OnClick")(window().pick)
    assert.same({ "Default", "Gathering" }, { entries[1].text, entries[2].text })
    entries[2].fn()
    assert.equal("TSM profile: Gathering", text(window().profile))
    assert.equal("2", text(window().stats[2].num))
  end)

  it("says why there is nothing to move", function()
    tsm.install({ Default = tsm.profile({ "Empty" }, {}) })
    GC.TsmMoveUI.Open()
    assert.same({ "MOVE FROM TSM", "TSM profile: Default", "This TSM profile has no groups with items." }, lines())
    assert.is_false(shown(window().go))
    tsm.install({ Default = profile() }, { notReady = true })
    GC.TsmMoveUI.Open()
    assert.same({ "MOVE FROM TSM", "TSM has not finished loading. Try again in a moment." }, lines())
    tsm.uninstall()
    GC.TsmMoveUI.Open()
    assert.same({ "MOVE FROM TSM", "TSM is not loaded." }, lines())
    assert.is_true(shown(window().done))
  end)

  it("opens with /gc tsm", function()
    tsm.install({ Default = profile() })
    GC.slashHandlers.tsm("")
    assert.is_true(GC.TsmMoveUI.IsShown())
  end)
end)
