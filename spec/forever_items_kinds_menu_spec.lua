local helper = require("spec.spec_helper")

-- WoW: Forever: the kinds menu at the right end of DEALS' board tabs (UI/SniperFrame_Camelot.lua's
-- GC.Sniper._PaintBoardToggle), in the slot retail's "Only what I lack" holds. The widgets are
-- recorders of what the file asks of them; the save is GC.ForeverScan.Prefs()'s table.
describe("Forever ITEMS kinds menu", function()
  local GC, S, prefs, board, made, menus, repaints

  local function widget()
    local w = { shown = true, scripts = {}, hooks = {} }
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:IsShown() return self.shown end
    function w:SetSize(width, height) self.width, self.height = width, height end
    function w:GetHeight() return self.height or 22 end
    function w:GetWidth() return self.width or 0 end
    function w:SetUppercase(on) self.uppercase = on end
    function w:SetLabel(text) self.label = text end
    function w:FitLabels(labels, minW) self.fitted, self.minW = labels, minW end
    function w:SetVariant(name) self.variant = name end
    function w:SetScript(name, fn) self.scripts[name] = fn end
    function w:HookScript(name, fn) self.hooks[name] = fn end
    function w:SetPoint() end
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
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ForeverGearLoop.lua", GC)
    helper.loadModule("Core/ForeverKinds.lua", GC)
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
      items[#items].fn()
      assert.is_nil(prefs.itemsKinds)
      assert.equal(1, repaints)
    end)
  end)
end)
