local helper = require("spec.spec_helper")

-- WoW: Forever: the kinds menu at the right end of DEALS' board tabs (UI/SniperFrame_Camelot.lua's
-- GC.Sniper._PaintBoardToggle), in the slot retail's "Only what I lack" holds. The widgets are
-- recorders of what the file asks of them; the save is GC.ForeverScan.Prefs()'s table.
describe("Forever ITEMS kinds menu", function()
  local GC, S, prefs, board, made, menus, repaints, sniper, settingsChanged, lower, under, written

  local function widget()
    local w = { shown = true, scripts = {}, hooks = {} }
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:SetShown(on) self.shown = on and true or false end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:GetHeight() return self.height or 22 end
    function w:GetWidth() return self.width or 0 end
    function w:SetUppercase(on) self.uppercase = on end
    function w:SetLabel(text) self.label = text end
    function w:FitLabels(labels, minW) self.fitted, self.minW = labels, minW end
    function w:SetVariant(name) self.variant = name end
    function w:SetScript(name, fn) self.scripts[name] = fn end
    function w:HookScript(name, fn) self.hooks[name] = fn end
    function w:SetPoint(...) self.point = { ... } end
    function w:ClearAllPoints() end
    return w
  end

  -- A MenuUtil root description that keeps what is put in it.
  local function root()
    local r = { items = {} }
    function r:CreateTitle(text) self.items[#self.items + 1] = { kind = "title", text = text } end
    function r:CreateCheckbox(text, isSelected, setSelected)
      local e = { kind = "check", text = text, isSelected = isSelected, setSelected = setSelected }
      self.items[#self.items + 1] = e
      return e
    end
    function r:CreateRadio(text, isSelected, setSelected)
      local e = { kind = "radio", text = text, isSelected = isSelected, setSelected = setSelected }
      self.items[#self.items + 1] = e
      return e
    end
    function r:CreateButton(text, fn)
      local e = { kind = "button", text = text, fn = fn }
      self.items[#self.items + 1] = e
      return e
    end
    return r
  end

  local function owner()
    return { boardChips = { items = widget() }, lackToggle = widget() }
  end

  -- The menu the kinds button opens, filled.
  local function open(o)
    o.lackToggle.scripts.OnClick(o.lackToggle)
    local r = root()
    menus[#menus].generator(nil, r)
    return r.items
  end

  local function checkbox(items, text)
    for _, e in ipairs(items) do
      if e.kind == "check" and e.text == text then return e end
    end
    return nil
  end

  before_each(function()
    prefs, board, made, menus, repaints = {}, "items", {}, {}, 0
    sniper, settingsChanged, lower, under, written = {}, 0, nil, 0, 0
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ForeverGearLoop.lua", GC)
    helper.loadModule("Core/ForeverKinds.lua", GC)
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    GC.ForeverDeals.UnderMinimum = function() return under, GC.ForeverDeals.MinimumProfit(sniper, "items") end
    GC.db = { settings = { sniper = sniper } }
    GC.L = setmetatable({}, { __index = function(_, key) return key end })
    GC.Theme = { Button = function(parent, variant)
      local w = widget()
      w.parent, w.made = parent, variant
      made[#made + 1] = w
      return w
    end }
    GC.ForeverScan = { Prefs = function() return prefs end }
    _G.MenuUtil = { CreateContextMenu = function(o, generator)
      menus[#menus + 1] = { owner = o, generator = generator }
    end }
    GC.Sniper = {
      _Board = function() return board end,
      _PaintBoardChips = function() repaints = repaints + 1 end,
      OnSettingsChanged = function() settingsChanged = settingsChanged + 1 end,
      _LowerMinimum = function() return lower end,
      _UpdateEmptyState = function() written = written + 1 end,
    }
    S = GC.Sniper
    helper.loadModule("UI/SniperFrame_Camelot.lua", GC)
  end)

  after_each(function() _G.MenuUtil = nil end)

  it("takes the right-end slot on ITEMS, saying everything is shown", function()
    local o = owner()
    local retail = o.lackToggle
    o._boardRowLayout = "laid out"
    S._PaintBoardToggle(o)
    local button = o.lackToggle
    assert.are_not.equal(retail, button)
    assert.equal(made[1], button)
    assert.equal(o.boardChips.items, button.parent)
    assert.is_false(retail.shown)
    assert.is_true(button.shown)
    assert.equal("All items", button.label)
    assert.equal("ghost", button.variant)
    assert.is_nil(o._boardRowLayout)
    assert.is_not_nil(button.hooks.OnEnter)
  end)

  it("is as wide as its widest face in the player's language", function()
    local o = owner()
    S._PaintBoardToggle(o)
    local faces = {}
    for _, face in ipairs(o.lackToggle.fitted) do faces[face] = true end
    for _, face in ipairs({ "All items", "Weapons", "Plate and other armor", "Other items", "7 kinds" }) do
      assert.is_true(faces[face], face)
    end
  end)

  it("is hidden on COMMODITIES", function()
    local o = owner()
    board = "commodities"
    S._PaintBoardToggle(o)
    assert.is_false(o.lackToggle.shown)
  end)

  it("names the one kind ticked, lit", function()
    prefs.itemsKinds = { cloth = false, leather = false, mail = false, rest = false, recipes = false,
      pets = false, other = false }
    local o = owner()
    S._PaintBoardToggle(o)
    assert.equal("Weapons", o.lackToggle.label)
    assert.equal("active", o.lackToggle.variant)
  end)

  it("counts the kinds ticked when there are several", function()
    prefs.itemsKinds = { cloth = false, leather = false, mail = false, rest = false, recipes = false, pets = false }
    local o = owner()
    S._PaintBoardToggle(o)
    assert.equal("2 kinds", o.lackToggle.label)
  end)

  it("waits for the retail toggle the frame makes after its first paint, then takes its slot", function()
    local o = { boardChips = { items = widget() } }
    S._PaintBoardToggle(o)
    assert.equal(0, #made)
    assert.is_nil(o.lackToggle)
    local retail = widget()
    o.lackToggle = retail
    S._PaintBoardToggle(o)
    assert.equal(made[1], o.lackToggle)
    assert.is_false(retail.shown)
    S._PaintBoardToggle(o)
    assert.equal(1, #made)
  end)

  describe("its menu", function()
    it("holds a title, a tick per kind in order, and a way back to everything", function()
      local o = owner()
      S._PaintBoardToggle(o)
      local items = open(o)
      assert.equal("title", items[1].kind)
      assert.equal("Show on ITEMS", items[1].text)
      local labels = {}
      for i = 2, 9 do
        assert.equal("check", items[i].kind)
        labels[#labels + 1] = items[i].text
      end
      assert.same({ "Weapons", "Cloth", "Leather", "Mail", "Plate and other armor", "Recipes", "Pets", "Other items" },
        labels)
      assert.equal("button", items[10].kind)
      assert.equal("Show everything", items[10].text)
      assert.is_true(items[2].isSelected())
    end)

    it("unticks a kind into the save, and paints the row again", function()
      local o = owner()
      S._PaintBoardToggle(o)
      local weapons = checkbox(open(o), "Weapons")
      weapons.setSelected()
      assert.equal(false, prefs.itemsKinds.weapons)
      assert.is_false(weapons.isSelected())
      assert.equal(1, repaints)
    end)

    it("keeps the last kind ticked", function()
      prefs.itemsKinds = { cloth = false, leather = false, mail = false, rest = false, recipes = false,
        pets = false, other = false }
      local o = owner()
      S._PaintBoardToggle(o)
      local weapons = checkbox(open(o), "Weapons")
      weapons.setSelected()
      assert.is_true(weapons.isSelected())
      assert.is_nil(prefs.itemsKinds.weapons)
    end)

    it("ticks everything again", function()
      prefs.itemsKinds = { weapons = false, pets = false }
      local o = owner()
      S._PaintBoardToggle(o)
      local items = open(o)
      items[10].fn()
      assert.is_nil(prefs.itemsKinds)
      assert.equal(1, repaints)
    end)

    it("ends with ITEMS' minimum profit, the one in force picked", function()
      sniper.foreverMinimumProfitCopper = 4000 -- 40s, typed in SETTINGS
      local o = owner()
      S._PaintBoardToggle(o)
      local items = open(o)
      assert.same({ "title", "Min profit per item" }, { items[11].kind, items[11].text })
      local texts, picked = {}, {}
      for i = 12, #items do
        assert.equal("radio", items[i].kind)
        texts[#texts + 1] = items[i].text
        if items[i].isSelected() then picked[#picked + 1] = items[i].text end
      end
      assert.same({ "20c", "5s", "10s", "25s", "40s", "50s", "1g" }, texts)
      assert.same({ "40s" }, picked)
    end)

    it("writes the minimum picked as SETTINGS does, and lets the board know", function()
      local o = owner()
      S._PaintBoardToggle(o)
      local items = open(o)
      assert.equal("10s", items[14].text)
      items[14].setSelected()
      assert.equal(1000, sniper.foreverMinimumProfitCopper)
      assert.is_true(items[14].isSelected())
      assert.equal(1, settingsChanged)
      assert.equal(1, repaints)
    end)
  end)

  describe("a raised minimum on its face", function()
    it("is named and lit, the amount in the game's own small letters, the row laid out for the width", function()
      local o = owner()
      S._PaintBoardToggle(o)
      assert.equal("All items", o.lackToggle.label)
      assert.is_true(o.lackToggle.uppercase)
      sniper.foreverMinimumProfitCopper = 4000
      o._boardRowLayout = "laid out"
      S._PaintBoardToggle(o)
      assert.equal("ALL ITEMS · 40s+", o.lackToggle.label)
      assert.is_false(o.lackToggle.uppercase)
      assert.equal("active", o.lackToggle.variant)
      assert.is_nil(o._boardRowLayout)
      assert.equal("WEAPONS · 40s+", o.lackToggle.fitted[2])
      o._boardRowLayout = "laid out"
      S._PaintBoardToggle(o) -- nothing moved: nothing is measured again
      assert.equal("laid out", o._boardRowLayout)
      sniper.foreverMinimumProfitCopper = 20
      S._PaintBoardToggle(o)
      assert.equal("All items", o.lackToggle.label)
      assert.equal("ghost", o.lackToggle.variant)
    end)
  end)

  describe("the empty board's button", function()
    local function emptyOwner()
      local o = owner()
      o.emptyText, o.scroll, o.emptySpinner = widget(), widget(), widget()
      S._PaintBoardToggle(o) -- the kinds button
      return o
    end

    it("is not made while there is nothing to offer", function()
      local o = emptyOwner()
      assert.is_nil(o.emptyAction)
      assert.equal(1, #made)
    end)

    it("offers the lower minimum under the words, the scan's ring under it", function()
      sniper.foreverMinimumProfitCopper, lower, under = 4000, 1000, 12
      local o = emptyOwner()
      local button = o.emptyAction
      assert.is_true(button.shown)
      assert.equal(o.scroll, button.parent)
      assert.equal("primary", button.made)
      assert.equal("Show deals from 10s", button.label)
      assert.equal(o.emptyText, button.point[2])
      assert.equal(button, o.emptySpinner.point[2])
      assert.equal(1, written)        -- the words over it say how many
      S._PaintBoardToggle(o)
      assert.equal(1, written)
      under = 13
      S._PaintBoardToggle(o)
      assert.equal(2, written)
    end)

    it("brings the minimum down and goes", function()
      sniper.foreverMinimumProfitCopper, lower, under = 4000, 1000, 12
      local o = emptyOwner()
      o.emptyAction.scripts.OnClick(o.emptyAction)
      assert.equal(1000, sniper.foreverMinimumProfitCopper)
      assert.equal(1, settingsChanged)
      lower, under = nil, 0
      S._PaintBoardToggle(o)
      assert.is_false(o.emptyAction.shown)
      assert.equal(o.emptyText, o.emptySpinner.point[2])
    end)

    it("goes when rows are up", function()
      sniper.foreverMinimumProfitCopper, lower, under = 4000, 1000, 12
      local o = emptyOwner()
      o.emptyText:Hide()
      local before = written
      S._PaintBoardToggle(o)
      assert.is_false(o.emptyAction.shown)
      assert.equal(before, written)   -- never writes "no deals" over rows
    end)

    it("is COMMODITIES' own there", function()
      board, lower, under = "commodities", 20, 3
      sniper.foreverCommodityMinimumProfitCopper = 4000
      local o = emptyOwner()
      assert.equal("Show deals from 20c", o.emptyAction.label)
      o.emptyAction.scripts.OnClick(o.emptyAction)
      assert.equal(20, sniper.foreverCommodityMinimumProfitCopper)
      assert.is_nil(sniper.foreverMinimumProfitCopper)
    end)
  end)
end)
