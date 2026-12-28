local helper = require("spec.spec_helper")
local ThemeShape = require("spec.support.theme_shape")

-- The Settings sheet (UI/SettingsFrame.lua, its controls in UI/SettingsControls.lua) against a recording
-- double of the widget API and a minimal Theme: the sections down its left, each row's name, sentence and
-- control, what a control writes, and the "Set back to ..." link a changed row shows. Rows are found by
-- their name through the sheet the module hands out (GC.SettingsUI._Panel), never by walking upvalues.
describe("Settings sheet", function()
  local GC
  local refreshRailActiveCalls, settingsChangedCalls

  -- Same recording double shape as soldframe_spec.lua's: `.points`/`.scripts`/`.variant`/`.label` are
  -- bookkeeping the double alone defines; production code never reads them back.
  local function region(kind, parent)
    local r = { __frame = true, kind = kind, parent = parent, shown = true, points = {},
                scripts = {}, children = {} }
    if parent then parent.children[#parent.children + 1] = r end
    function r:SetPoint(point, relative, relativePoint, x, y)
      self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    end
    function r:ClearAllPoints() self.points = {} end
    function r:SetAllPoints(rel) self.points[#self.points + 1] = { "ALL", rel } end
    function r:SetSize(w, h) self.width, self.height = w, h end
    function r:SetWidth(w) self.width = w end
    function r:SetHeight(h) self.height = h end
    function r:GetWidth() return self.width or 0 end
    function r:GetHeight() return self.height or 0 end
    function r:SetJustifyH(j) self.justify = j end
    function r:SetWordWrap(v) self.wordWrap = v end
    function r:SetNonSpaceWrap(v) self.nonSpaceWrap = v end
    function r:SetText(t) self.textValue = t end
    function r:GetText() return self.textValue or "" end
    function r:SetLabel(t) self.label = t end
    function r:SetVariant(v) self.variant = v end
    function r:SetTextColor(...) self.colorValue = { ... } end
    function r:SetColorTexture(...) self.colorTexture = { ... } end
    function r:SetTexture(f) self.texture = f end
    function r:SetTexCoord() end
    function r:SetTextureSliceMargins(...) self.sliceMargins = { ... } end
    function r:SetVertexColor(...) self.vertexColor = { ... } end
    function r:SetBlendMode(m) self.blendMode = m end
    function r:SetFont(...) self.font = { ... } end
    function r:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
    -- Show and Hide fire OnShow and OnHide, as the client's do: the rail's wiring runs off them.
    function r:Show()
      local was = self.shown
      self.shown = true
      if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function r:Hide()
      local was = self.shown
      self.shown = false
      if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function r:SetShown(v) if v then self:Show() else self:Hide() end end
    function r:IsShown() return self.shown end
    function r:Enable() self.enabled = true end
    function r:Disable() self.enabled = false end
    function r:EnableMouse() end
    function r:SetMouseClickEnabled(v) self.clicks = v end
    function r:EnableKeyboard() end
    function r:SetPropagateKeyboardInput(v) self.propagate = v end
    function r:GetFrameLevel() return self.level or 1 end
    function r:SetFrameLevel(level) self.level = level end
    function r:SetVerticalScroll(v) self.scrolled = v end
    -- A CheckButton flips its own state before OnClick runs, as the client's does.
    function r:SetScript(name, fn)
      if name == "OnClick" and self.kind == "CheckButton" then
        self.scripts[name] = function(...)
          self.checked = not self.checked
          return fn(...)
        end
      else
        self.scripts[name] = fn
      end
    end
    function r:HookScript(name, fn)
      local prev = self.scripts[name]
      self.scripts[name] = function(...)
        if prev then prev(...) end
        return fn(...)
      end
    end
    function r:CreateTexture(_, layer) local t = region("Texture", self); t.layer = layer; return t end
    function r:CreateFontString(_, layer) local t = region("FontString", self); t.layer = layer; return t end
    function r:RegisterForClicks() end
    function r:RegisterForDrag(button) self.drags = button end
    function r:IsMovable() return self.movable == true end
    function r:StartMoving() self.moving = true end
    function r:StopMovingOrSizing() self.moving = false end
    function r:SetAutoFocus() end
    function r:SetMaxLetters(n) self.maxLetters = n end
    -- ClearFocus fires OnEditFocusLost at once, as the client's does: Enter and Escape both end there.
    function r:ClearFocus()
      self.focused = false
      if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
    end
    function r:SetFocus()
      self.focused = true
      if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
    end
    function r:HasFocus() return self.focused == true end
    function r:SetChecked(v) self.checked = v and true or false end
    function r:GetChecked() return self.checked end
    function r:SetScrollChild(child) self.scrollChild = child end
    -- FontString:GetStringHeight as the client answers it: 14px a line, a line holding 6px a character,
    -- the text wrapped to the string's own width when it wraps and has one.
    if kind == "FontString" then
      function r:GetStringHeight()
        local n = #(self.textValue or "")
        if n == 0 then return 0 end
        if self.wordWrap and (self.width or 0) > 0 then return math.ceil(n * 6 / self.width) * 14 end
        return 14
      end
      function r:GetUnboundedStringWidth() return #(self.textValue or "") * 6 end
    end
    return r
  end

  local scaled
  local function fakeTheme()
    local font = function(parent) return region("FontString", parent) end
    return {
      MEDIA = "",
      FONT_MONO = "mono",
      RAIL_W = 76,
      color = { bg = { 0.05, 0.05, 0.07 }, panel = { 0.08, 0.09, 0.11 }, panelHi = { 0.10, 0.11, 0.14 },
                border = { 1, 1, 1, 0.06 }, gold = { 0.83, 0.64, 0.22 }, goldHi = { 0.91, 0.76, 0.35 },
                fg = { 0.92, 0.91, 0.89 }, fgMuted = { 0.70, 0.69, 0.66 }, fgDim = { 0.55, 0.54, 0.52 },
                amber = { 0.96, 0.77, 0.41 } },
      pad = { xs = 4, s = 8, m = 12, l = 16 },
      Scale = function() return scaled end,
      SetScale = function(v) scaled = v end,
      OnRescale = function() end,
      Panel = function(parent) return region("Frame", parent) end,
      Label = font, Semibold = font, Heading = font, Num = font,
      Button = function(parent, variant, shape)
        local b = region("Button", parent); b.variant, b.shape = variant, shape; return b
      end,
      ShapeTexture = function(parent, layer) local t = region("Texture", parent); t.layer = layer; return t end,
      Shape = ThemeShape.Shape, SetShape = ThemeShape.SetShape,
      SetIcon = function(tex, name) tex.icon = name end,
      Parts = { sunkenTrack = function(switch) switch.track = region("Texture", switch) end },
      TooltipAnchor = function() return "ANCHOR_RIGHT" end,
    }
  end

  local function panel() return GC.SettingsUI._Panel() end

  -- The sheet opened at a section, laid out at a window `width` wide (1100 unless said).
  local function open(id, width)
    if id then GC.SettingsUI.Open(id) elseif not GC.SettingsUI.IsShown() then GC.SettingsUI.Toggle() end
    local p = panel()
    p.width = (width or 1100) - 76
    p.layout()
    return p
  end

  local function rowNamed(name)
    for _, s in ipairs(panel().sections) do
      for _, r in ipairs(s.rows or {}) do
        if r.name:GetText() == name then return r, s end
      end
    end
    error("no row named " .. tostring(name))
  end

  local function hasRow(name)
    return (pcall(rowNamed, name))
  end

  local function sectionNames()
    local names = {}
    for _, s in ipairs(panel().sections) do names[#names + 1] = s.name end
    return names
  end

  local function commit(row, text)
    local eb = row.control.editBox
    eb:SetText(text)
    eb:ClearFocus()
  end

  local function click(button) button.scripts.OnClick(button) end

  local function flip(row) click(row.control.checkButton) end

  local function choice(row, words)
    for _, b in ipairs(row.control.buttons) do
      if b.label == words then return b end
    end
    error("no choice " .. words)
  end

  -- MenuUtil is the client's menu framework: stubbed to catch what a menu row hands it.
  local menu
  local function openMenu(row)
    menu = nil
    click(row.control)
    assert.is_not_nil(menu, "the row opened no menu")
    return menu
  end

  local function sniper() return GC.db.settings.sniper end

  before_each(function()
    scaled = 1
    _G.CreateFrame = function(kind, _, parent) return region(kind, parent) end
    _G.GameTooltip = setmetatable({}, { __index = function() return function() end end })
    _G.MenuUtil = {
      CreateRadioContextMenu = function(owner, isSelected, setSelected, ...)
        menu = { owner = owner, isSelected = isSelected, setSelected = setSelected, entries = { ... } }
      end,
    }
    _G.GetMoney = function() return 280000 end
    GC = { db = { settings = { sniper = {
      maxCapitalShare = 0.15, minimumProfitCopper = 10000, minimumRoi = 0.15,
      dumpTrendPct = 40, spikeTrendPct = 30, wallAbsorbHours = 2, sound = true, auto = false,
      postDuration = 2, maxQuantity = 200, maxBuyCopper = 0, minDiscountPct = 0, buyCapPct = 130,
    } } } }
    GC.DEFAULTS = { settings = { sniper = {
      maxCapitalShare = 0.15, minimumProfitCopper = 50000, minimumRoi = 0.10,
      dumpTrendPct = 10, spikeTrendPct = 30, wallAbsorbHours = 2, sound = true, auto = false,
      overcut = true, postDuration = 2, maxQuantity = 200, lowestQuality = 1, maxBuyCopper = 0,
      minDiscountPct = 0, buyCapPct = 130, autoOpen = true, soundMaster = true, vendorWorth = true,
      capStopAndOpen = false, wheelStep = false, wheelBuy = true, wheelPost = true, sellRows = "dense",
    } } }
    GC.Theme = fakeTheme()
    refreshRailActiveCalls, settingsChangedCalls = 0, 0
    GC.Sniper = {
      DefaultWindowSize = function() return 720, 600 end,
      RefreshRailActive = function() refreshRailActiveCalls = refreshRailActiveCalls + 1 end,
      OnSettingsChanged = function() settingsChangedCalls = settingsChangedCalls + 1 end,
    }
    _G.GoldCapSniperFrame = region("Frame")
    _G.GoldCapSniperFrame.rail = {
      gear = region("Button"),
      buttons = { deals = region("Button"), sell = region("Button"), sold = region("Button") },
    }
    local rail = _G.GoldCapSniperFrame.rail
    for _, b in ipairs({ rail.gear, rail.buttons.deals, rail.buttons.sell, rail.buttons.sold }) do
      function b:SetActive(on) self.isActive, self.enabled = on, not on end
    end
    helper.loadModule("Core/Util.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    helper.loadModule("UI/Kit/Tokens.lua", GC)
    helper.loadModule("UI/Kit/Skins.lua", GC)
    helper.loadModule("UI/DealSound.lua", GC)
    helper.loadModule("UI/SettingsControls.lua", GC)
    helper.loadModule("UI/SettingsFrame.lua", GC)
  end)

  after_each(function()
    _G.CreateFrame, _G.GoldCapSniperFrame, _G.GameTooltip, _G.MenuUtil, _G.GetMoney = nil, nil, nil, nil, nil
  end)

  ---------------------------------------------------------------------------
  -- The sheet
  ---------------------------------------------------------------------------

  it("does nothing before the window exists, and Hide and IsShown are safe before it is built", function()
    _G.GoldCapSniperFrame = nil
    GC.SettingsUI.Toggle()
    assert.is_nil(GC.SettingsUI._Panel())
    GC.SettingsUI.Hide()
    assert.is_false(GC.SettingsUI.IsShown())
  end)

  it("on retail has five sections, in a player's words, and opens at Deals", function()
    GC.SettingsUI.Toggle()
    assert.same({ "Deals", "Purchases", "Posting", "Start and sound", "Window" }, sectionNames())
    assert.is_true(GC.SettingsUI.IsShown())
    assert.is_true(panel().byId.deals.frame:IsShown())
    assert.is_false(panel().byId.window.frame:IsShown())
    assert.equal(5, #panel().navButtons)
  end)

  it("gives every row a name and a sentence under it", function()
    open()
    for _, s in ipairs(panel().sections) do
      for _, r in ipairs(s.rows) do
        assert.is_true(r.name:GetText() ~= "", s.id)
        assert.is_true(r.text:GetText() ~= "", r.name:GetText() .. " has no sentence")
      end
    end
  end)

  it("opens at a section by name, and again where the player left it", function()
    open("window")
    assert.is_true(panel().byId.window.frame:IsShown())
    assert.is_false(panel().byId.deals.frame:IsShown())
    GC.SettingsUI.Toggle()
    GC.SettingsUI.Toggle()
    assert.is_true(panel().byId.window.frame:IsShown())
    -- While up, a section by name changes the one in view; one this game has not leaves it.
    GC.SettingsUI.Open("posting")
    GC.SettingsUI.Open("selling")
    assert.is_true(panel().byId.selling.frame:IsShown())
    GC.SettingsUI.Open("loot")
    assert.is_true(panel().byId.selling.frame:IsShown())
  end)

  it("a click on a section in the column shows it and lights it", function()
    open()
    local nav = panel().navButtons
    click(nav[3])
    assert.is_true(panel().byId.selling.frame:IsShown())
    assert.is_true(nav[3].bg:IsShown())
    assert.is_false(nav[1].bg:IsShown())
  end)

  it("Escape closes the sheet and every other key goes on to the game", function()
    local p = open()
    p.scripts.OnKeyDown(p, "A")
    assert.is_true(p.propagate)
    assert.is_true(GC.SettingsUI.IsShown())
    p.scripts.OnKeyDown(p, "ESCAPE")
    assert.is_false(p.propagate)
    assert.is_false(GC.SettingsUI.IsShown())
  end)

  it("DONE closes the sheet", function()
    local p = open()
    click(p.done)
    assert.is_false(GC.SettingsUI.IsShown())
  end)

  it("lights SETTINGS on the rail while up and puts the window's own tab back after", function()
    open()
    local rail = _G.GoldCapSniperFrame.rail
    assert.is_true(rail.gear.isActive)
    assert.is_true(rail.gear.enabled)
    for _, b in pairs(rail.buttons) do assert.is_false(b.isActive) end
    local before = refreshRailActiveCalls
    GC.SettingsUI.Hide()
    assert.is_false(rail.gear.isActive)
    assert.equal(before + 1, refreshRailActiveCalls)
  end)

  it("stays fifty levels over the window, and takes them again when asked", function()
    _G.GoldCapSniperFrame.level = 10
    local p = open()
    assert.equal(60, p.level)
    _G.GoldCapSniperFrame.level = 30
    GC.SettingsUI.Raise()
    assert.equal(80, p.level)
  end)

  it("its header moves a window that moves, and leaves a docked one where it is", function()
    local p = open()
    local header
    for _, child in ipairs(p.children) do if child.drags == "LeftButton" then header = child end end
    assert.is_not_nil(header)
    _G.GoldCapSniperFrame.movable = true
    header.scripts.OnDragStart(header)
    assert.is_true(_G.GoldCapSniperFrame.moving)
    header.scripts.OnDragStop(header)
    assert.is_false(_G.GoldCapSniperFrame.moving)
    _G.GoldCapSniperFrame.movable = false
    header.scripts.OnDragStart(header)
    assert.is_false(_G.GoldCapSniperFrame.moving)
  end)

  it("publishes the window reset without the sheet built", function()
    sniper().window = { x = 1 }
    GC.SettingsUI.ResetWindow()
    assert.is_nil(sniper().window)
    assert.equal(720, _G.GoldCapSniperFrame.width)
  end)

  ---------------------------------------------------------------------------
  -- Layout
  ---------------------------------------------------------------------------

  describe("layout", function()
    it("a wide window has the column with icons, the rows at most 760 wide", function()
      local p = open(nil, 1400)
      assert.equal(178, p.nav.width)
      assert.is_true(p.navButtons[1].icon:IsShown())
      assert.equal(760, p.content.width)
    end)

    it("a narrow window has the column without icons and rows as wide as the room", function()
      local p = open(nil, 640)
      assert.equal(116, p.nav.width)
      assert.is_false(p.navButtons[1].icon:IsShown())
      assert.equal(640 - 76 - 116 - 16 - 22, p.content.width)
    end)

    it("puts each control at the right edge, in the middle of its row, never under 52 tall", function()
      local p = open(nil, 1100)
      local r = rowNamed("Units")
      local point = r.control.points[1]
      assert.equal("RIGHT", point[1])
      assert.equal(p.content.width, point[4])
      assert.is_true(r.hit.height >= 52)
      assert.equal(-(r.hit.points[1][5] * -1 + r.hit.height / 2), point[5])
    end)

    it("a row grows for a sentence that takes more lines", function()
      open(nil, 640)
      local short = rowNamed("Units").hit.height
      local r = rowNamed("Part of your gold")
      r.text:SetText(string.rep("word ", 80))
      panel().layout()
      assert.is_true(r.hit.height > short)
    end)

    it("leaves the name the room the control and its link leave", function()
      open(nil, 1100)
      local r = rowNamed("Units")
      local width = r.name.width
      commit(r, "50")
      assert.is_true(r.back:IsShown())
      assert.is_true(r.name.width < width)
      assert.equal("RIGHT", r.back.points[1][1])
      assert.equal(r.control, r.back.points[1][2])
    end)
  end)

  ---------------------------------------------------------------------------
  -- Set back to ...
  ---------------------------------------------------------------------------

  describe("the link back to the default", function()
    it("shows only while a value differs from its default, and puts the default back", function()
      open()
      local r = rowNamed("Units")
      assert.is_false(r.back:IsShown())
      commit(r, "50")
      assert.equal(50, sniper().maxQuantity)
      assert.is_true(r.back:IsShown())
      assert.equal("Set back to 200", r.back.text:GetText())
      click(r.back)
      assert.equal(200, sniper().maxQuantity)
      assert.equal("200", r.control.editBox:GetText())
      assert.is_false(r.back:IsShown())
    end)

    it("says a share and a cap with their unit", function()
      open()
      local r = rowNamed("Part of your gold")
      commit(r, "10")
      assert.equal("Set back to 15%", r.back.text:GetText())
      r = rowNamed("Hours a wall may take to sell")
      commit(r, "4")
      assert.equal("Set back to 2 h", r.back.text:GetText())
    end)

    it("is painted from what is saved each time the sheet opens", function()
      sniper().maxQuantity = 7
      open()
      assert.is_true(rowNamed("Units").back:IsShown())
      GC.SettingsUI.Toggle()
      sniper().maxQuantity = 200
      open()
      assert.is_false(rowNamed("Units").back:IsShown())
    end)

    it("works for a switch, and the switch shows the default again", function()
      open("start")
      local r = rowNamed("Play a sound")
      flip(r)
      assert.is_false(sniper().sound)
      assert.equal("Set back to on", r.back.text:GetText())
      click(r.back)
      assert.is_true(sniper().sound)
      assert.is_true(r.control.checkButton:GetChecked())
      assert.is_false(r.back:IsShown())
    end)

    it("works for a row of choices", function()
      open("selling")
      local r = rowNamed("Each item takes")
      click(choice(r, "Two lines"))
      assert.equal("Set back to One line", r.back.text:GetText())
      click(r.back)
      assert.equal("dense", sniper().sellRows)
      assert.equal("active", choice(r, "One line").variant)
    end)

    it("tells the sniper when a saved value changes, and only then", function()
      open()
      local r = rowNamed("Units")
      commit(r, "200")
      assert.equal(0, settingsChangedCalls)
      commit(r, "150")
      assert.equal(1, settingsChangedCalls)
      click(r.back)
      assert.equal(2, settingsChangedCalls)
    end)
  end)

  ---------------------------------------------------------------------------
  -- Number boxes
  ---------------------------------------------------------------------------

  describe("a number box", function()
    it("Escape forgets what was typed", function()
      open()
      local eb = rowNamed("Units").control.editBox
      eb:SetText("9")
      eb.scripts.OnEscapePressed(eb)
      assert.equal(200, sniper().maxQuantity)
      assert.equal("200", eb:GetText())
    end)

    it("puts back what is saved when the text is no number", function()
      open()
      local r = rowNamed("Units")
      commit(r, "lots")
      assert.equal(200, sniper().maxQuantity)
      assert.equal("200", r.control.editBox:GetText())
    end)

    it("drops the gold edge when it loses the focus", function()
      open()
      local box = rowNamed("Units").control
      box.editBox:SetFocus()
      assert.same({ 0.83, 0.64, 0.22, 0.7 }, box.edge.vertexColor)
      box.editBox:ClearFocus()
      assert.same({ 1, 1, 1, 0.06 }, box.edge.vertexColor)
    end)

    it("Units takes a whole number from 1 to the engine's ceiling", function()
      open()
      local r = rowNamed("Units")
      commit(r, "0")
      assert.equal(1, sniper().maxQuantity)
      commit(r, "999999")
      assert.equal(GC.SniperDecision.MAX_QUANTITY_CEILING, sniper().maxQuantity)
      commit(r, "12.4")
      assert.equal(12, sniper().maxQuantity)
    end)

    it("Gold is typed in gold, empty is no limit, and its hint says so", function()
      open()
      local r = rowNamed("Gold")
      assert.equal("", r.control.editBox:GetText())
      assert.is_true(r.control.hint:IsShown())
      assert.equal("no limit", r.control.hint:GetText())
      commit(r, "75")
      assert.equal(750000, sniper().maxBuyCopper)
      assert.is_false(r.control.hint:IsShown())
      assert.equal("Set back to no limit", r.back.text:GetText())
      commit(r, "")
      assert.equal(0, sniper().maxBuyCopper)
      assert.is_true(r.control.hint:IsShown())
    end)
  end)

  ---------------------------------------------------------------------------
  -- Deals
  ---------------------------------------------------------------------------

  describe("Deals on retail", function()
    it("has the gold and the share a buy must make, never WoW: Forever's minimums", function()
      open()
      local r = rowNamed("It earns at least")
      assert.equal("1", r.control.editBox:GetText())
      commit(r, "3")
      assert.equal(30000, sniper().minimumProfitCopper)
      assert.is_false(hasRow("One item earns at least"))
      assert.is_false(hasRow("A whole stack earns at least"))
    end)

    it("takes the profit share as a percent from 10 to 200 and keeps it as a fraction", function()
      open()
      local r = rowNamed("Its profit is at least")
      assert.equal("15", r.control.editBox:GetText())
      commit(r, "25")
      assert.equal(0.25, sniper().minimumRoi)
      commit(r, "1")
      assert.equal(0.10, sniper().minimumRoi)
      commit(r, "900")
      assert.equal(2.00, sniper().minimumRoi)
    end)

    it("has the risk checks", function()
      open()
      for _, name in ipairs({ "Skip it if the price fell by more than", "Treat a rise as a spike above",
          "Hours a wall may take to sell" }) do
        assert.is_true(hasRow(name), name)
      end
      commit(rowNamed("Treat a rise as a spike above"), "45")
      assert.equal(45, sniper().spikeTrendPct)
    end)

    it("the discount a deal needs is a percent, 0 to 99", function()
      open()
      local r = rowNamed("It is cheaper than usual by")
      commit(r, "120")
      assert.equal(99, sniper().minDiscountPct)
    end)

    it("names the quality in force and picks another from the menu", function()
      open()
      local r = rowNamed("Its quality is at least")
      assert.equal("Common", r.control.label)
      local m = openMenu(r)
      assert.equal(5, #m.entries)
      assert.equal(0, m.entries[1][2])
      assert.is_true(m.isSelected(1))
      m.setSelected(3)
      assert.equal(3, sniper().lowestQuality)
      assert.equal("Rare", r.control.label)
      assert.equal("Set back to Common", r.back.text:GetText())
    end)
  end)

  describe("Part of your gold", function()
    it("says what one buy may cost with the gold on the character", function()
      open()
      local r = rowNamed("Part of your gold")
      assert.equal("15", r.control.editBox:GetText())
      assert.equal("With 28g on you, one buy costs up to 4g 20s.", r.text:GetText())
      commit(r, "10")
      assert.equal(0.10, sniper().maxCapitalShare)
      assert.equal("With 28g on you, one buy costs up to 2g 80s.", r.text:GetText())
    end)

    it("says it of the gold on you when there is none", function()
      _G.GetMoney = function() return 0 end
      open()
      assert.equal("Of the gold on you.", rowNamed("Part of your gold").text:GetText())
    end)

    it("takes up to the engine's most, and past 20 says in amber what it risks", function()
      open()
      local r = rowNamed("Part of your gold")
      commit(r, "80")
      assert.equal(GC.SniperDecision.MAX_CAPITAL_SHARE, sniper().maxCapitalShare)
      assert.truthy(r.text:GetText():find("Big risk", 1, true))
      assert.truthy(r.text:GetText():find("50%", 1, true))
      assert.same({ 0.96, 0.77, 0.41, 1 }, r.text.colorValue)
      click(r.back)
      assert.equal(0.15, sniper().maxCapitalShare)
      assert.is_nil(r.text:GetText():find("Big risk", 1, true))
    end)
  end)

  ---------------------------------------------------------------------------
  -- Purchases, Posting, Start and sound, Window on retail
  ---------------------------------------------------------------------------

  it("Purchases on retail: the wheel over the buy window, the stop at your own price, the BUY tab's cap", function()
    open("buying")
    local wheel = rowNamed("Buy with the mouse wheel")
    assert.is_false(wheel.control.checkButton:GetChecked())
    flip(wheel)
    assert.is_true(sniper().wheelStep)
    flip(rowNamed("Stop at your own price"))
    assert.is_true(sniper().capStopAndOpen)
    commit(rowNamed("Highest price to pay"), "150")
    assert.equal(150, sniper().buyCapPct)
    commit(rowNamed("Highest price to pay"), "50")
    assert.equal(100, sniper().buyCapPct)
    assert.is_false(hasRow("BUY buys in one click"))
  end)

  describe("Posting", function()
    it("offers 12, 24 and 48 hours on retail and writes the client's 1, 2 or 3", function()
      open("selling")
      local r = rowNamed("How long")
      assert.equal("active", choice(r, "24 h").variant)
      click(choice(r, "48 h"))
      assert.equal(3, sniper().postDuration)
      assert.equal("active", choice(r, "48 h").variant)
      assert.equal("segment", choice(r, "24 h").variant)
    end)

    it("the starting price is GoldCap's until another is picked, and SELL prices by it at once", function()
      local priced = 0
      GC.Sell = { DefaultPrice = function() return sniper().defaultPrice or "goldcap" end }
      GC.SellView = { attached = function() return true end, render = function() priced = priced + 1 end }
      GC.SellCompose = { Positions = function() end }
      open("selling")
      local r = rowNamed("Starting price")
      assert.equal("active", choice(r, "GoldCap").variant)
      click(choice(r, "Undercut"))
      assert.equal("under", sniper().defaultPrice)
      assert.equal(1, priced)
      click(choice(r, "GoldCap"))
      assert.is_nil(sniper().defaultPrice)
      GC.Sell, GC.SellView, GC.SellCompose = nil, nil, nil
    end)

    it("posting with the wheel is on until turned off, and paints SELL's dock", function()
      local painted = 0
      GC.SellView = { attached = function() return true end, paintQueue = function() painted = painted + 1 end }
      open("selling")
      local r = rowNamed("Post with the mouse wheel")
      assert.is_true(r.control.checkButton:GetChecked())
      flip(r)
      assert.is_false(sniper().wheelPost)
      assert.equal(1, painted)
      GC.SellView = nil
    end)

    it("retail has the cancel threshold, kept out of the defaults, and posting above the cheapest", function()
      open("selling")
      local r = rowNamed("Cancel when undercut by more than")
      assert.equal("0", r.control.editBox:GetText())
      commit(r, "5")
      assert.equal(5, sniper().cancelUndercutPct)
      click(r.back)
      assert.is_nil(sniper().cancelUndercutPct)
      flip(rowNamed("Post above the cheapest"))
      assert.is_false(sniper().overcut)
      assert.is_false(hasRow("Post slow sellers for 24 h"))
    end)

    it("SELL's list in one line or two, laid out again at once", function()
      local applied = 0
      GC.Sell = { ApplyRowLook = function() applied = applied + 1 end }
      sniper().sellRows = nil
      open("selling")
      local r = rowNamed("Each item takes")
      assert.equal("active", choice(r, "One line").variant)
      click(choice(r, "Two lines"))
      assert.equal("two", sniper().sellRows)
      assert.equal(1, applied)
      GC.Sell = nil
    end)
  end)

  describe("Start and sound", function()
    it("opening GoldCap and the deal sound's volume are on until turned off, AUTO off", function()
      open("start")
      assert.is_true(rowNamed("Open GoldCap too").control.checkButton:GetChecked())
      assert.is_false(rowNamed("Start looking for deals").control.checkButton:GetChecked())
      flip(rowNamed("Open GoldCap too"))
      assert.is_false(sniper().autoOpen)
      flip(rowNamed("Start looking for deals"))
      assert.is_true(sniper().auto)
      flip(rowNamed("Play it even when sound effects are off"))
      assert.is_false(sniper().soundMaster)
    end)

    it("picks the deal sound from a menu and plays it", function()
      local played = {}
      _G.PlaySound = function(kit, channel) played[#played + 1] = { kit, channel }; return true end
      open("start")
      local r = rowNamed("Which sound")
      assert.equal("Map ping", r.control.label)
      local m = openMenu(r)
      assert.equal(#GC.DealSound.CHOICES, #m.entries)
      assert.is_true(m.isSelected("ping"))
      m.setSelected("whisper")
      assert.equal("whisper", sniper().dealSound)
      assert.equal("Whisper", r.control.label)
      assert.same({ { 3081, "Master" } }, played)
      assert.equal("Set back to Map ping", r.back.text:GetText())
      _G.PlaySound = nil
    end)
  end)

  describe("Window", function()
    it("takes the text size from 90 to 130", function()
      open("window")
      local r = rowNamed("Text size")
      assert.equal("100", r.control.editBox:GetText())
      commit(r, "200")
      assert.equal(1.3, scaled)
      assert.equal("130", r.control.editBox:GetText())
      assert.equal("Set back to 100%", r.back.text:GetText())
      click(r.back)
      assert.equal(1, scaled)
    end)

    it("offers a language picker that writes the setting and applies it", function()
      GC.db.settings.locale = nil
      open("window")
      local r = rowNamed("Language")
      assert.equal("Game language", r.control.label)
      local m = openMenu(r)
      assert.equal(13, #m.entries) -- auto, 11 client languages and Ukrainian
      m.setSelected("ukUA")
      assert.equal("ukUA", GC.db.settings.locale)
      assert.equal("Українська", r.control.label)
    end)

    it("Put it back puts the window back", function()
      sniper().window = { x = 5 }
      open("window")
      click(rowNamed("Size and place of the window").control)
      assert.is_nil(sniper().window)
    end)

    it("retail has the Sell to vendor card and forgets kept items, then has none to forget", function()
      GC.db.vendorKeep = { [123] = true }
      local refreshed = 0
      GC.VendorSellCard = { Refresh = function() refreshed = refreshed + 1 end }
      open("window")
      local card = rowNamed("Sell to vendor card")
      assert.is_true(card.control.checkButton:GetChecked())
      flip(card)
      assert.is_false(sniper().vendorWorth)
      local keep = rowNamed("Items you chose to keep")
      assert.is_true(keep.control.enabled)
      click(keep.control)
      assert.same({}, GC.db.vendorKeep)
      assert.equal(1, refreshed)
      assert.is_false(keep.control.enabled)
      assert.is_false(hasRow("Note at vendors"))
      GC.VendorSellCard = nil
    end)

    it("the profession panel's switch is here", function()
      local applied = 0
      GC.CraftPanel = { ApplySwitch = function() applied = applied + 1 end }
      open("window")
      flip(rowNamed("Panel at professions"))
      assert.is_false(sniper().craftWindow)
      assert.equal(1, applied)
      GC.CraftPanel = nil
    end)
  end)

  describe("the Skin row", function()
    local reloads
    before_each(function()
      reloads = 0
      _G.ReloadUI = function() reloads = reloads + 1 end
    end)
    after_each(function() _G.ReloadUI = nil end)

    it("names the stored skin, and GoldCap for one it does not know", function()
      sniper().skin = "classic"
      open("window")
      assert.equal("Classic", rowNamed("Skin").control.label)
      GC.SettingsUI.Toggle()
      sniper().skin = "nonsense"
      open("window")
      assert.equal("GoldCap", rowNamed("Skin").control.label)
    end)

    it("lists the nine skins in order, each behind two swatches of its own colours", function()
      open("window")
      local m = openMenu(rowNamed("Skin"))
      assert.equal(#GC.Kit.Skins.ORDER, #m.entries)
      for i, id in ipairs(GC.Kit.Skins.ORDER) do
        assert.equal(id, m.entries[i][2])
        local _, swatches = m.entries[i][1]:gsub("|TInterface\\Buttons\\WHITE8X8", "")
        assert.equal(2, swatches)
      end
    end)

    it("a pick waits for a reload, with Reload now where the link would stand", function()
      open("window")
      local r = rowNamed("Skin")
      local m = openMenu(r)
      m.setSelected("classic")
      assert.equal("classic", sniper().skin)
      assert.is_true(r.extra:IsShown())
      assert.equal(r.control, r.extra.points[1][2])
      click(r.extra)
      assert.equal(1, reloads)
      m.setSelected(GC.Kit.Skins.Current().id)
      assert.is_false(r.extra:IsShown())
    end)
  end)

  ---------------------------------------------------------------------------
  -- WoW: Forever
  ---------------------------------------------------------------------------

  describe("in WoW: Forever", function()
    before_each(function()
      helper.loadModule("Core/Game.lua", GC)
      helper.loadModule("Core/ForeverDeals.lua", GC)
      for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua" }) do
        helper.loadModule(f, GC)
      end
      _G.GetBuildInfo = function() return "1.60.1", "69977", "Sep 23 2026", 16001 end
    end)
    after_each(function() _G.GetBuildInfo = nil end)

    it("has seven sections, Tooltips and Loot and farm among them", function()
      GC.SettingsUI.Toggle()
      assert.same({ "Deals", "Purchases", "Posting", "Start and sound", "Tooltips", "Loot and farm", "Window" },
        sectionNames())
    end)

    it("has none of retail's rows", function()
      open()
      for _, name in ipairs({ "It earns at least", "Its profit is at least", "Skip it if the price fell by more than",
          "Treat a rise as a spike above", "Hours a wall may take to sell", "Stop at your own price",
          "Cancel when undercut by more than", "Post above the cheapest", "Sell to vendor card",
          "Items you chose to keep" }) do
        assert.is_false(hasRow(name), name)
      end
    end)

    describe("the minimums, one a DEALS board", function()
      local ITEMS, STACK = "One item earns at least", "A whole stack earns at least"

      it("show the built-in 20c until set, and never retail's field", function()
        sniper().minimumProfitCopper = 50000
        open()
        assert.equal("20c", rowNamed(ITEMS).control.editBox:GetText())
        assert.equal("20c", rowNamed(STACK).control.editBox:GetText())
        assert.is_false(rowNamed(ITEMS).back:IsShown())
      end)

      it("each saves its own key and neither moves the other nor retail's", function()
        sniper().minimumProfitCopper = 30000
        open()
        commit(rowNamed(ITEMS), "40s")
        assert.equal(4000, sniper().foreverMinimumProfitCopper)
        assert.is_nil(sniper().foreverCommodityMinimumProfitCopper)
        commit(rowNamed(STACK), "5c")
        assert.equal(5, sniper().foreverCommodityMinimumProfitCopper)
        assert.equal(30000, sniper().minimumProfitCopper)
      end)

      it("take the amount as the game says money and show it back that way", function()
        open()
        local r = rowNamed(ITEMS)
        for _, case in ipairs({ { "45s", 4500, "45s" }, { "1g 50s", 15000, "1g 50s" }, { "4s50c", 450, "4s 50c" },
            { "0", 0, "0c" } }) do
          commit(r, case[1])
          assert.equal(case[2], sniper().foreverMinimumProfitCopper, case[1])
          assert.equal(case[3], r.control.editBox:GetText(), case[1])
        end
        -- A bare number is refused: "50" read as gold emptied a player's DEALS.
        commit(r, "50")
        assert.equal(0, sniper().foreverMinimumProfitCopper)
      end)

      it("Set back to 20c leaves the key unset again", function()
        open()
        local r = rowNamed(ITEMS)
        commit(r, "1g")
        assert.equal("Set back to 20c", r.back.text:GetText())
        click(r.back)
        assert.is_nil(sniper().foreverMinimumProfitCopper)
        assert.equal("20c", r.control.editBox:GetText())
      end)
    end)

    it("Part of your gold says the vendor-wallet rule on hover, not in its sentence", function()
      open()
      assert.equal("With 28g on you, one buy costs up to 4g 20s.", rowNamed("Part of your gold").text:GetText())
    end)

    it("Purchases: BUY in one click is on until turned off; the wheel off takes the buy window's wheel with it",
      function()
        sniper().wheelStep = true
        open("buying")
        local one = rowNamed("BUY buys in one click")
        assert.is_true(one.control.checkButton:GetChecked())
        flip(one)
        assert.is_false(sniper().oneClickBuy)
        assert.equal("Set back to on", one.back.text:GetText())
        local wheel = rowNamed("Buy with the mouse wheel")
        assert.is_true(wheel.control.checkButton:GetChecked())
        flip(wheel)
        assert.is_false(sniper().wheelBuy)
        assert.is_false(sniper().wheelStep)
      end)

    it("Posting offers 2, 8 and 24 hours and writes the same 1, 2 or 3", function()
      open("selling")
      local r = rowNamed("How long")
      assert.equal("active", choice(r, "8 h").variant)
      click(choice(r, "24 h"))
      assert.equal(3, sniper().postDuration)
    end)

    it("Posting has the slow sellers and the returned gear, each on until turned off", function()
      open("selling")
      local slow, lower = rowNamed("Post slow sellers for 24 h"), rowNamed("Lower the price of gear that keeps coming back")
      assert.is_true(slow.control.checkButton:GetChecked())
      assert.is_true(lower.control.checkButton:GetChecked())
      flip(slow)
      assert.is_false(sniper().foreverSlowSellers24h)
      flip(lower)
      assert.is_false(sniper().foreverLowerReturned)
    end)

    it("Tooltips has four switches, each on until turned off", function()
      open("tips")
      for name, key in pairs({ ["What it sold for this week"] = "tipSales",
          ["What disenchanting it is worth"] = "tipDisenchant", ["What disenchanting it gives"] = "tipDisenchantMats",
          ["Whether it is better than what you wear"] = "tipUpgrade" }) do
        local r = rowNamed(name)
        assert.is_true(r.control.checkButton:GetChecked(), name)
        flip(r)
        assert.is_false(sniper()[key], name)
      end
    end)

    describe("Loot and farm", function()
      it("the card is on until turned off, its price typed as money and set back to unset", function()
        open("loot")
        local card = rowNamed("Show a card")
        assert.is_true(card.control.checkButton:GetChecked())
        flip(card)
        assert.is_false(sniper().lootCard)
        local r = rowNamed("From this price")
        assert.equal("1g", r.control.editBox:GetText())
        commit(r, "50s")
        assert.equal(5000, sniper().lootCardMin)
        click(r.back)
        assert.is_nil(sniper().lootCardMin)
      end)

      it("counts loot at the best, the vendor or the auction house", function()
        open("loot")
        local r = rowNamed("Count what you loot at")
        assert.equal("active", choice(r, "Best").variant)
        click(choice(r, "Vendor"))
        assert.equal("vendor", sniper().farmBasis)
        click(choice(r, "Auction"))
        assert.equal("ah", sniper().farmBasis)
        click(choice(r, "Best"))
        assert.is_nil(sniper().farmBasis)
      end)

      it("turns the small farm window on and off, off until then", function()
        local asked = {}
        GC.FarmMini = { SetOn = function(on) asked[#asked + 1] = on end }
        open("loot")
        local r = rowNamed("Small window with your gold an hour")
        assert.is_false(r.control.checkButton:GetChecked())
        flip(r)
        flip(r)
        assert.same({ true, false }, asked)
        GC.FarmMini = nil
      end)

      it("has nothing to set back while sharing is undecided", function()
        GC.FarmClient = { Share = function() return nil end, SetShare = function() end }
        open("loot")
        local r = rowNamed("Share farm sessions")
        assert.is_false(r.control.checkButton:GetChecked())
        assert.is_false(r.back:IsShown())
        GC.FarmClient = nil
      end)

      it("shares farm sessions through the Companion's switch, not in settings.sniper", function()
        local share = true
        GC.FarmClient = { Share = function() return share end, SetShare = function(on) share = on end }
        open("loot")
        local r = rowNamed("Share farm sessions")
        assert.is_true(r.control.checkButton:GetChecked())
        flip(r)
        assert.is_false(share)
        assert.is_true(r.back:IsShown())
        click(r.back)
        assert.is_true(share)
        assert.is_nil(sniper().farmShare)
        GC.FarmClient = nil
      end)
    end)

    it("Window has the note at vendors, and no vendor card", function()
      local refreshed = 0
      GC.MerchantNote = { Refresh = function() refreshed = refreshed + 1 end }
      open("window")
      local r = rowNamed("Note at vendors")
      flip(r)
      assert.is_false(sniper().vendorNote)
      assert.equal(1, refreshed)
      assert.is_false(hasRow("Sell to vendor card"))
      GC.MerchantNote = nil
    end)
  end)
end)
