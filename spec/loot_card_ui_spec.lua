local helper = require("spec.spec_helper")

-- UI/LootCard_Camelot.lua drawn on a loose fake of the client's frames: every method answers, and
-- what the card reads back (text, shown, width) is kept.
describe("the loot card (WoW: Forever)", function()
  local GC, played, saved

  local function fake()
    local r = { shown = false, scripts = {}, texts = {} }
    return setmetatable(r, { __index = function(_, k)
      if k == "Show" then return function(self) self.shown = true end end
      if k == "Hide" then return function(self) self.shown = false end end
      if k == "IsShown" then return function(self) return self.shown end end
      if k == "SetText" then return function(self, t) self.text = t end end
      if k == "GetText" then return function(self) return self.text end end
      if k == "SetScript" then return function(self, n, f) self.scripts[n] = f end end
      if k == "GetStringWidth" or k == "GetStringHeight" or k == "GetWidth" then return function() return 12 end end
      if k == "IsMouseOver" then return function() return false end end
      if k == "SetPoint" then return function(self, ...) self.at = { ... } end end
      if k == "StartMoving" then return function(self) self.moving = true end end
      if k == "StopMovingOrSizing" then return function(self) self.moving = false end end
      if k == "CreateTexture" or k == "CreateFontString" then return function() return fake() end end
      return function() end
    end })
  end

  before_each(function()
    saved = { CreateFrame = _G.CreateFrame, UIParent = _G.UIParent, C_Timer = _G.C_Timer }
    _G.CreateFrame = function() return fake() end
    _G.UIParent, _G.C_Timer = fake(), nil
    GC = helper.loadModule("Core/Util.lua")
    for _, f in ipairs({ "Core/ForeverRoad.lua", "Core/ForeverValue.lua", "Core/ForeverFarm.lua" }) do
      helper.loadModule(f, GC)
    end
    GC.Kit = { Tokens = { blizzard = setmetatable({}, { __index = function() return { 1, 1, 1, 1 } end }) } }
    GC.Theme = { Solid = fake, EdgeBorder = function() end, Num = fake, Label = fake,
      QualityColor = function() return { r = 0.1, g = 1, b = 0.1 } end,
      Chip = function() local c = fake(); c.text = fake(); c.SetLabel = function(self, t) self.label = t end; return c end,
      Parts = { newBrand = function(f) f.logo, f.brand = fake(), fake() end,
        NewIcon = function() return { edge = fake(), icon = fake() } end,
        PaintIcon = function(slot, id, file, count) slot.id, slot.file, slot.count = id, file, count end } }
    played = 0
    GC.DealSound = { Play = function() played = played + 1 end }
    GC.Tooltip = { ItemLines = function() return nil end }
    helper.loadModule("UI/LootCard_Camelot.lua", GC)
  end)

  after_each(function() for k, v in pairs(saved) do _G[k] = v end end)

  local function card(id, units, vendor, ah)
    local c = GC.ForeverFarm.Worth(units, vendor, ah and math.ceil(ah / 0.95) or nil, false)
    c.id, c.link, c.texture, c.quality = id, "|Hitem:" .. id .. "::|h[Item " .. id .. "]|h", 100 + id, 2
    return c
  end

  it("shows one card with the name, the units and both worth rows, and plays the deal sound once", function()
    GC.LootCard.Push(card(7909, 2, 10000, 38000))
    local f = GC.LootCard._Frame()
    assert.is_true(f:IsShown())
    assert.equal("Item 7909 x2", f.name:GetText())
    assert.equal(7909, f.icon.id)
    assert.equal(2, f.icon.count)
    assert.equal("On the AH after its cut", f.facts[1].left:GetText())
    assert.equal("At a vendor", f.facts[2].left:GetText())
    assert.equal(1, played)
  end)

  it("takes a second of the same item into the card on screen, and shows the next one after a click", function()
    GC.LootCard.Push(card(7909, 1, 10000, nil))
    GC.LootCard.Push(card(7909, 1, 10000, nil))
    GC.LootCard.Push(card(4500, 1, 20000, nil))
    local f = GC.LootCard._Frame()
    assert.equal("Item 7909 x2", f.name:GetText())
    assert.equal(1, played)
    f.scripts.OnMouseUp(f)                              -- a click: the next card
    assert.is_true(f:IsShown())
    assert.equal("Item 4500", f.name:GetText())
    assert.equal(2, played)
    f.scripts.OnUpdate(f, GC.LootCard.HOLD + 1)        -- its time runs out
    assert.is_false(f:IsShown())
  end)

  it("moves where the player drags it, stays open after the drag, and keeps the spot", function()
    GC.db = { settings = { sniper = {} } }
    GC.LootCard.Push(card(7909, 1, 10000, nil))
    local f = GC.LootCard._Frame()
    assert.same({ "TOP", _G.UIParent, "TOP", 0, -200 }, f.at)
    f.GetLeft, f.GetTop = function() return 300.4 end, function() return 700.6 end
    f.scripts.OnMouseDown(f)
    f.scripts.OnDragStart(f)
    assert.is_true(f.moving)
    f.scripts.OnDragStop(f)
    f.scripts.OnMouseUp(f)                              -- the end of the drag is not a click
    assert.is_true(f:IsShown())
    assert.same({ x = 300, y = 701 }, GC.db.settings.sniper.lootCardAt)
    assert.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 300, 701 }, f.at)
    f.scripts.OnMouseDown(f)
    f.scripts.OnMouseUp(f)                              -- a plain click still closes it
    assert.is_false(f:IsShown())
  end)

  it("shows at the kept spot when it is built", function()
    GC.db = { settings = { sniper = { lootCardAt = { x = 40, y = 500 } } } }
    GC.LootCard.Push(card(7909, 1, 10000, nil))
    assert.same({ "TOPLEFT", _G.UIParent, "BOTTOMLEFT", 40, 500 }, GC.LootCard._Frame().at)
  end)
end)
