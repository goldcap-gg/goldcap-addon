local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/OptionsPage.lua: GoldCap's page in the game's Options window, under AddOns, drawn on
-- API-shaped doubles. The page is built whole and registered once at PLAYER_LOGIN, carries no
-- script the Options window could run while it shows or hides it, writes its keys again on
-- UPDATE_BINDINGS, and its buttons open GoldCap's window and settings sheet without ever closing
-- either. GoldCap's window and its sheet are seams here (GC.Sniper's Toggle and IsWindowShown,
-- GC.SettingsUI's Toggle, IsShown and Raise), shaped as UI/SniperFrame.lua and
-- UI/SettingsFrame.lua answer.
describe("GoldCap's page in the game's Options", function()
  local GC, restore, made, events, registered, added, bound, toggles, sheet
  local GLOBALS = { "Settings", "GetBindingKey", "GetBindingText", "UIParent", "CreateColor", "GoldCapSniperFrame" }
  local saved

  local function page() return GC.OptionsPage.panel end
  local function text(fs) return W.state(fs).text end
  local function shown(r) return W.state(r).shown end
  local function fire(event) W.state(events).scripts.OnEvent(events, event) end
  local function login() fire("PLAYER_LOGIN") end
  local function press(b) W.state(b).scripts.OnClick(b, "LeftButton", false) end
  local function window() return _G.GoldCapSniperFrame end
  local function raised(f) return W.state(f).raised or 0 end
  local function relativeTo(r) return W.state(r).points[1][2] end

  -- GoldCap's window as UI/SniperFrame.lua makes it: named, on UIParent, hidden from the start.
  local function buildWindow(parent)
    local f = CreateFrame("Frame", "GoldCapSniperFrame", parent or _G.UIParent)
    f:Hide()
    return f
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(GLOBALS) do saved[k] = _G[k] end
    restore = W.install()
    -- The client publishes a named frame as a global; the double does not, so the spec does. Every
    -- frame made is noted with the parent it was made with.
    made = {}
    local create = _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, ...)
      local f = create(kind, name, parent, ...)
      made[#made + 1] = { frame = f, parent = parent }
      if name then _G[name] = f end
      return f
    end
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.UIParent = CreateFrame("Frame")

    -- Settings (Blizzard_Settings_Shared/Blizzard_Settings.lua, the same in both games):
    -- RegisterCanvasLayoutCategory answers the category (PrivateSettingsCategoryMixin: ID, name,
    -- GetID, GetName) and its canvas layout (SettingsCanvasLayoutMixin: frame, GetFrame);
    -- RegisterAddOnCategory lists a category under AddOns.
    registered, added = {}, {}
    _G.Settings = {
      RegisterCanvasLayoutCategory = function(frame, name)
        local category = { ID = #registered + 1, name = name }
        function category:GetID() return self.ID end
        function category:GetName() return self.name end
        local layout = { frame = frame }
        function layout:GetFrame() return self.frame end
        registered[#registered + 1] = { frame = frame, name = name, category = category,
          parent = frame:GetParent(), built = frame.open ~= nil }
        return category, layout
      end,
      RegisterAddOnCategory = function(category) added[#added + 1] = category end,
    }

    -- GetBindingKey(action) answers the action's first and second key, or nothing; GetBindingText
    -- the client's own words for a key (Blizzard_ActionBar/Shared/ActionButton.lua reads both).
    bound = {}
    _G.GetBindingKey = function(action)
      local keys = bound[action]
      if keys then return keys[1], keys[2] end
    end
    local WORDS = { ["SHIFT-F"] = "Shift-F", ["CTRL-P"] = "Ctrl-P", MOUSEWHEELDOWN = "Mouse Wheel Down" }
    _G.GetBindingText = function(key) return WORDS[key] or key end

    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("UI/Theme.lua", GC)
    GC.Theme.RefreshFonts("enUS")
    GC.version = "addon-v0.40.0"

    -- GC.Sniper.Toggle (UI/SniperFrame.lua) builds the window on first use, hidden, then hides a
    -- window that is up and shows one that is not; IsWindowShown reads the window's own flag.
    toggles = 0
    GC.Sniper = {
      Toggle = function()
        toggles = toggles + 1
        local f = window() or buildWindow()
        if f:IsShown() then f:Hide() else f:Show() end
      end,
      IsWindowShown = function() return window() ~= nil and window():IsShown() end,
    }
    -- GC.SettingsUI (UI/SettingsFrame.lua): Toggle does nothing before the window exists, then
    -- hides a sheet that is up and shows one that is not; IsShown is false before the first Toggle.
    sheet = { toggles = 0, up = false, raises = 0 }
    GC.SettingsUI = {
      Toggle = function()
        if not window() then return end
        sheet.toggles = sheet.toggles + 1
        sheet.up = not sheet.up
      end,
      IsShown = function() return sheet.up end,
      Raise = function() sheet.raises = sheet.raises + 1 end,
    }

    local before = #made
    helper.loadModule("UI/OptionsPage.lua", GC)
    for i = before + 1, #made do
      local f = made[i].frame
      if f:IsEventRegistered("PLAYER_LOGIN") then events = f end
    end
    assert.is_not_nil(events, "no frame of the page's file listens for PLAYER_LOGIN")
  end)

  after_each(function()
    GC.ActivateLocale(nil)
    GC.Kit.Skins.Apply("goldcap")
    restore()
    for _, k in ipairs(GLOBALS) do _G[k] = saved[k] end
  end)

  it("builds and registers nothing while the files load, then once at PLAYER_LOGIN, as GoldCap under AddOns", function()
    assert.same({}, registered)
    assert.is_nil(GC.OptionsPage.panel)
    login()
    login()
    assert.equal(1, #registered)
    assert.equal("GoldCap", registered[1].name)
    assert.equal(page(), registered[1].frame)
    assert.same({ registered[1].category }, added)
    assert.equal(registered[1].category, GC.OptionsPage.category)
    -- Whole before the Settings API has it, and hidden until the Options window shows it.
    assert.is_true(registered[1].built)
    assert.is_false(shown(page()))
  end)

  it("registers nothing on a client without the Settings API", function()
    _G.Settings = nil
    login()
    assert.is_nil(GC.OptionsPage.category)
    assert.is_nil(GC.OptionsPage.panel)
    _G.Settings = { RegisterCanvasLayoutCategory = function() error("must not be called") end }
    login()
    assert.is_nil(GC.OptionsPage.category)
  end)

  it("is written at PLAYER_LOGIN in the language active by then", function()
    -- Core/Init.lua's ADDON_LOADED handler activates the player's language, before PLAYER_LOGIN.
    GC.Locales.xxXX = { ["Open GoldCap"] = "GoldCap auf", ["Not bound"] = "frei",
      ["Version %s"] = "Fassung %s" }
    GC.ActivateLocale("xxXX")
    login()
    assert.equal("GoldCap auf", text(page().open.text))
    assert.equal("frei", text(page().keys[1].key))
    assert.equal("Fassung 0.40.0", text(page().version))
  end)

  it("gives the Options window nothing of ours to run while it shows or hides the page", function()
    local before = #made
    login()
    -- The page is made with no parent, everything on it under it, before the Settings API has it:
    -- no frame of the page is made inside a panel (WoW: Forever's CreateFrame hook).
    assert.is_nil(made[before + 1].parent)
    assert.equal(page(), made[before + 1].frame)
    assert.is_nil(registered[1].parent)
    for i = before + 1, #made do
      local f, s = made[i].frame, W.state(made[i].frame)
      assert.is_nil(s.scripts.OnShow)
      assert.is_nil(s.scripts.OnHide)
      assert.is_true(s.hooks == nil or (s.hooks.OnShow == nil and s.hooks.OnHide == nil))
      if f ~= page() then assert.is_true(made[i].parent == page() or made[i].parent == page().logo) end
    end
    assert.same({}, W.state(page()).scripts)
    assert.is_nil(W.state(page()).hooks)
    -- Nothing the Options window would call when it applies, opens or resets.
    assert.is_nil(page().OnCommit)
    assert.is_nil(page().OnRefresh)
    assert.is_nil(page().OnDefault)
  end)

  it("draws the GoldCap mark, with the warm glow in a skin that has one", function()
    login()
    local logo = page().logo
    assert.equal(GC.Theme.MEDIA .. "GoldCap", W.state(logo.mark).file)
    assert.same({ 64, 64 }, { logo:GetWidth(), logo:GetHeight() })
    assert.is_not_nil(logo.glow)
    assert.equal("ADD", W.state(logo.glow).blend)
    assert.equal("GoldCap", text(page().title))
  end)

  it("draws no glow behind the mark in a skin without one", function()
    GC.Kit.Skins.Apply("pixel")
    login()
    assert.is_nil(page().logo.glow)
  end)

  it("shows the version a release carries, without its tag's prefix", function()
    login()
    assert.equal("Version 0.40.0", text(page().version))
    assert.equal(page().version, relativeTo(page().what))
  end)

  for _, version in ipairs({ "dev", "@project-version@" }) do
    it(("has no version line on a build from the repository (%s), and no gap"):format(version), function()
      GC.version = version
      login()
      assert.is_nil(page().version)
      assert.equal(page().title, relativeTo(page().what))
    end)
  end

  it("says what GoldCap is and where its settings are, every line wrapping at 480", function()
    login()
    local p = page()
    assert.equal("Auction house deals, selling and your gold in one window.", text(p.what))
    assert.equal("Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too.",
      text(p.where))
    assert.equal("Change them in the game's Key Bindings, in the GoldCap section.", text(p.keysHint))
    for _, fs in ipairs({ p.what, p.where, p.keysHint }) do
      assert.equal(480, fs:GetWidth())
      assert.is_true(W.state(fs).wordWrap)
      assert.is_true(W.state(fs).nonSpaceWrap)
    end
    for _, row in ipairs(p.keys) do
      assert.is_true(W.state(row.name).wordWrap)
      assert.is_true(W.state(row.key).wordWrap)
    end
    -- Side by side, one width, never under 150 nor under the wider label.
    assert.equal("Open GoldCap", text(p.open.text))
    assert.equal("Settings", text(p.settings.text))
    assert.equal(p.open:GetWidth(), p.settings:GetWidth())
    assert.is_true(p.open:GetWidth() >= 150)
  end)

  it("opens GoldCap's window when it has not been built yet, in front of the Options window", function()
    login()
    press(page().open)
    assert.equal(1, toggles)
    assert.is_true(window():IsShown())
    assert.equal(1, raised(window()))
    assert.equal(1, sheet.raises)
  end)

  it("opens a hidden window, and never hides one that is up", function()
    buildWindow()
    login()
    press(page().open)
    assert.equal(1, toggles)
    assert.is_true(window():IsShown())
    press(page().open)
    assert.equal(1, toggles)
    assert.is_true(window():IsShown())
    assert.equal(2, raised(window()))
  end)

  it("leaves a window docked in the auction house where it is", function()
    local dock = CreateFrame("Frame", nil, _G.UIParent)
    local f = buildWindow(dock)
    f:Show()
    login()
    press(page().open)
    assert.equal(0, toggles)
    assert.equal(0, raised(f))
    assert.is_true(f:IsShown())
    -- The player went to one of Blizzard's own tabs: the dock is hidden, and the window with it.
    dock:Hide()
    f:Hide()
    press(page().open)
    assert.equal(0, toggles)
    assert.is_false(f:IsShown())
    assert.equal(0, raised(f))
  end)

  it("Settings opens the window and then its settings sheet, only while the sheet is not up", function()
    login()
    press(page().settings)
    assert.is_true(window():IsShown())
    assert.equal(1, sheet.toggles)
    assert.is_true(sheet.up)
    press(page().settings)
    assert.equal(1, toggles)
    assert.equal(1, sheet.toggles)
    assert.is_true(sheet.up)
  end)

  it("Settings opens the sheet over a docked window on screen, and none over one that is not", function()
    local dock = CreateFrame("Frame", nil, _G.UIParent)
    local f = buildWindow(dock)
    f:Show()
    login()
    press(page().settings)
    assert.equal(1, sheet.toggles)
    sheet.up = false
    dock:Hide()
    f:Hide()
    press(page().settings)
    assert.equal(1, sheet.toggles)
    assert.equal(0, toggles)
  end)

  it("shows the key each of GoldCap's bindings is on, in the client's words, or Not bound", function()
    bound.GOLDCAP_SNIPER_STEP = { "SHIFT-F" }
    login()
    local keys = page().keys
    assert.equal("DEALS: next step", text(keys[1].name))
    assert.equal("Shift-F", text(keys[1].key))
    assert.equal("SELL: post next", text(keys[5].name))
    assert.equal("Not bound", text(keys[5].key))
  end)

  -- UI/DisenchantFrame.lua loads on retail only: on WoW: Forever the key does nothing.
  it("shows the disenchant key only where its window loads", function()
    login()
    local keys = page().keys
    assert.equal(8, #keys)
    assert.equal("GOLDCAP_SELL_SKIP", keys[#keys].action)
  end)

  it("shows the disenchant key on retail, last, under its own name", function()
    GC.DisenchantFrame = {}
    login()
    local keys = page().keys
    assert.equal(9, #keys)
    assert.equal("CLICK GoldCapDisenchantNext:LeftButton", keys[9].action)
    assert.equal("Disenchant next", text(keys[9].name))
    assert.equal("Not bound", text(keys[9].key))
  end)

  -- A key added to Bindings.xml and left off the page is a key a player reading the page never
  -- learns of.
  it("lists every one of GoldCap's key bindings, each once", function()
    local file = assert(io.open("GoldCap/Bindings.xml", "r"))
    local xml = file:read("*a")
    file:close()
    local declared, listed = {}, {}
    for name in xml:gmatch('<Binding%s+name="([^"]+)"') do declared[#declared + 1] = name end
    for _, binding in ipairs(GC.OptionsPage.KEYS) do listed[#listed + 1] = binding.action end
    table.sort(declared)
    table.sort(listed)
    assert.same(declared, listed)
  end)

  it("writes the keys again on UPDATE_BINDINGS, and only then", function()
    assert.is_true(events:IsEventRegistered("UPDATE_BINDINGS"))
    fire("UPDATE_BINDINGS") -- before the page exists: nothing to write
    login()
    assert.equal("Not bound", text(page().keys[5].key))
    bound.GOLDCAP_POST_NEXT = { "CTRL-P", "MOUSEWHEELDOWN" }
    page():Show()
    page():Hide()
    assert.equal("Not bound", text(page().keys[5].key))
    fire("UPDATE_BINDINGS")
    assert.equal("Ctrl-P, Mouse Wheel Down", text(page().keys[5].key))
    bound.GOLDCAP_POST_NEXT = nil
    fire("UPDATE_BINDINGS")
    assert.equal("Not bound", text(page().keys[5].key))
  end)

  it("writes a key as the client names it in its binding when there is no GetBindingText", function()
    _G.GetBindingText = nil
    bound.GOLDCAP_SNIPER_STEP = { "SHIFT-F" }
    login()
    assert.equal("SHIFT-F", text(page().keys[1].key))
  end)

  it("keeps every line and both buttons readable on the Options window's ground in a paper skin", function()
    GC.Kit.Skins.Apply("parchment")
    login()
    local B, K = GC.Kit.Tokens.blizzard, GC.Kit.Tokens.color
    local p = page()
    assert.same({ B.goldText[1], B.goldText[2], B.goldText[3], 1 }, W.state(p.title).color)
    assert.same({ B.text1[1], B.text1[2], B.text1[3], 1 }, W.state(p.what).color)
    assert.same({ B.goldText[1], B.goldText[2], B.goldText[3], 1 }, W.state(p.keys[1].key).color)
    -- A ghost button would letter Settings in the paper's dark brown: both wear their own fill.
    local primary = { K.primaryText[1], K.primaryText[2], K.primaryText[3], K.primaryText[4] or 1 }
    assert.same(primary, W.state(p.open.text).color)
    assert.same(primary, W.state(p.settings.text).color)
    assert.is_not.same({ K.text1[1], K.text1[2], K.text1[3], 1 }, W.state(p.settings.text).color)
  end)

  it("never closes or opens the Options window, and sets no script that runs when it shows or hides", function()
    local file = assert(io.open("GoldCap/UI/OptionsPage.lua", "r"))
    local code = file:read("*a"):gsub("%-%-[^\n]*", "")
    file:close()
    for _, word in ipairs({ "SettingsPanel", "OpenToCategory", "OpenSettingsPanel", "HideUIPanel",
      "OnCommit", "OnRefresh", "OnDefault", "OnShow", "OnHide", "HookScript" }) do
      assert.is_nil(code:find(word, 1, true), word)
    end
  end)
end)
