local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

-- UI/MinimapButton.lua: GoldCap's button on the minimap's edge (the owner, 2026-10-27 00:30: the
-- entry above the bags blended in). LibDBIcon draws it, places it and drags it (a player's report,
-- 2026-12-12: button drawers restyle the buttons of that library alone), so these run on the library
-- GoldCap ships, not on a double of it. A left click opens a menu, and for an enchanter it counts
-- what is worth disenchanting. The Disenchant window is a seam here (GC.DisenchantFrame: Known,
-- Counts, Toggle; spec/disenchant_frame_spec.lua tests it).
describe("GoldCap minimap button", function()
  local GC, MB, restore, saved, menu, printed, toggled, knows, counts, cursor, tip, repainted, planned, fighting
  local icons, broker, libFrames
  local KEYS = { "Minimap", "GetCursorPosition", "GetMinimapShape", "MenuUtil", "GameTooltip", "UIParent", "LibStub" }

  local function button() return MB._button end
  local function badge() return MB._badge end
  -- The client moves a point set again; the double lists both, the last one standing.
  local function at()
    local points = W.state(button()).points
    return points[#points]
  end
  local function near(want, got) assert.is_true(math.abs(want - got) < 0.01, ("%s ~= %s"):format(want, got)) end
  -- PLAYER_LOGIN reaches the library's frame first: its file loads before GoldCap's.
  local function login()
    for _, f in ipairs(libFrames) do
      local s = W.state(f)
      if s.events and s.events.PLAYER_LOGIN and s.scripts.OnEvent then s.scripts.OnEvent(f, "PLAYER_LOGIN") end
    end
    MB.OnEvent("PLAYER_LOGIN")
  end
  local function click() W.state(button()).scripts.OnClick(button(), "LeftButton", false) end
  local function hover() W.state(button()).scripts.OnEnter(button()) end
  local function tipTexts()
    local out = {}
    for i, l in ipairs(tip.lines) do out[i] = l.text end
    return out
  end
  local function entries()
    local out = {}
    for _, e in ipairs(menu.entries) do out[#out + 1] = e.kind .. ":" .. tostring(e.text) end
    return out
  end
  local function buttonNamed(text)
    for _, e in ipairs(menu.entries) do
      if e.kind == "button" and e.text == text then return e end
    end
  end

  before_each(function()
    saved = {}
    for _, k in ipairs(KEYS) do saved[k] = _G[k] end
    restore = W.install()
    printed, toggled, knows, counts, cursor, repainted = {}, {}, true, { 0, 0, 0 }, { 0, 0 }, 0
    planned, fighting = true, false
    _G.UIParent = CreateFrame("Frame")
    -- The minimap: 140 wide, its centre at (500, 400) on the screen, at scale 1.
    _G.Minimap = CreateFrame("Frame", nil, _G.UIParent)
    _G.Minimap:SetSize(140, 140)
    function _G.Minimap:GetCenter() return 500, 400 end
    function _G.Minimap:GetEffectiveScale() return 1 end
    -- GetCursorPosition (InputDocumentation.lua): the cursor in screen pixels, scale 1 here.
    _G.GetCursorPosition = function() return cursor[1], cursor[2] end
    -- GetMinimapShape is not the client's: a minimap addon defines it. None here unless a case does.
    _G.GetMinimapShape = nil
    -- MenuUtil's description (live Blizzard_Menu/MenuUtil.lua:151): titles, dividers and buttons.
    local function node(kind, text, fn)
      local n = { kind = kind, text = text, fn = fn, entries = {} }
      function n:CreateButton(t, f)
        local c = node("button", t, f)
        self.entries[#self.entries + 1] = c
        return c
      end
      function n:CreateTitle(t) self.entries[#self.entries + 1] = node("title", t) end
      function n:CreateDivider() self.entries[#self.entries + 1] = node("divider") end
      return n
    end
    _G.MenuUtil = { CreateContextMenu = function(owner, generator)
      menu = node("root")
      menu.owner = owner
      generator(owner, menu)
    end }
    tip = { lines = {} }
    -- GameTooltip: SetOwner, AddLine, Show, Hide, IsShown and IsOwned (live InputUtil.lua:41 asks
    -- IsOwned so).
    _G.GameTooltip = {
      SetOwner = function(_, owner, anchor) tip.owner, tip.anchor, tip.lines = owner, anchor, {} end,
      AddLine = function(_, text, r, g, b) tip.lines[#tip.lines + 1] = { text = text, r = r, g = g, b = b } end,
      Show = function() tip.shown = true end,
      Hide = function() tip.shown = false end,
      IsShown = function() return tip.shown == true end,
      IsOwned = function(_, owner) return tip.owner == owner end,
    }
    libFrames = {}
    _G.CreateFrame = function(...)
      local f = W.CreateFrame(...)
      libFrames[#libFrames + 1] = f
      return f
    end
    local LibStub = helper.loadLibs()
    _G.CreateFrame = W.CreateFrame
    icons, broker = LibStub("LibDBIcon-1.0"), LibStub("LibDataBroker-1.1")
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("UI/Theme.lua", GC)
    GC.db = {}
    GC.slashHandlers = {}
    GC.Print = function(msg) printed[#printed + 1] = msg end
    GC.Sniper = { Toggle = function() toggled[#toggled + 1] = "deals" end }
    GC.DisenchantFrame = {
      Known = function() return knows end,
      -- Queued, auction house, vendor, worth disenchanting, not learned yet; nil for a character
      -- without Disenchant, and while no plan was read: asked to (`readNow`), the window reads one
      -- then, out of combat.
      Counts = function(readNow)
        if not knows then return nil end
        if not planned and readNow and not fighting then planned = true end
        if not planned then return nil end
        return counts[1], counts[2], counts[3], counts[4] or 0, counts[5] or 0
      end,
      Toggle = function() toggled[#toggled + 1] = "disenchant" end,
      Refresh = function() repainted = repainted + 1 end,
    }
    helper.loadModule("UI/MinimapButton.lua", GC)
    MB = GC.MinimapButton
  end)

  after_each(function()
    restore()
    for _, k in ipairs(KEYS) do _G[k] = saved[k] end
  end)

  it("is LibDBIcon's button, at the lower left until the player moves it", function()
    login()
    local b = button()
    assert.same({ "GoldCap" }, icons:GetButtonList())
    assert.equal(icons:GetMinimapButton("GoldCap"), b)
    assert.is_true(b:IsShown())
    assert.equal(_G.Minimap, b:GetParent())
    local p = at()
    assert.equal("CENTER", p[1])
    assert.equal(_G.Minimap, p[2])
    -- 225 degrees, the radius half the minimap's width and the library's distance out.
    local r = 70 + icons.radius
    near(r * math.cos(math.rad(225)), p[4])
    near(r * math.sin(math.rad(225)), p[5])
  end)

  -- A drawer draws its own button from this object, and knows the addon compartment's entry for the
  -- same addon by its name or its icon: the TOC's.
  it("gives other addons a launcher with GoldCap's mark, and adds no second compartment entry", function()
    login()
    local object = broker:GetDataObjectByName("GoldCap")
    assert.equal("launcher", object.type)
    for _, toc in ipairs({ "GoldCap/GoldCap.toc", "GoldCap/GoldCap_Camelot.toc" }) do
      local f = assert(io.open(toc, "r"))
      local icon = f:read("*a"):match("## IconTexture: ([^\r\n]+)")
      f:close()
      assert.equal(icon, object.icon)
    end
    assert.is_false(icons:IsButtonInCompartment("GoldCap"))
  end)

  it("moves round the edge under a left drag and keeps the angle for the account", function()
    login()
    local b = button()
    W.state(b).scripts.OnDragStart(b)
    cursor = { 600, 400 }
    W.state(b).scripts.OnUpdate(b, 0.01)
    near(70 + icons.radius, at()[4])
    near(0, at()[5])
    cursor = { 500, 300 }
    W.state(b).scripts.OnUpdate(b, 0.01)
    W.state(b).scripts.OnDragStop(b)
    assert.is_nil(W.state(b).scripts.OnUpdate)
    near(270, GC.db.minimap.minimapPos)
    near(0, at()[4])
    near(-(70 + icons.radius), at()[5])
  end)

  -- Up to 0.57.0 GoldCap placed the button itself and kept the same degrees under `angle`.
  it("stands where the player left it before the library", function()
    GC.db.minimap = { angle = 90 }
    login()
    near(0, at()[4])
    near(70 + icons.radius, at()[5])
    assert.same({ minimapPos = 90 }, GC.db.minimap)
  end)

  -- A drawer calls the object's handlers with its own button, while the library's is out of sight.
  it("opens its menu and its tooltip on the button that was used, a drawer's too", function()
    counts = { 2, 0, 0, 2, 0 }
    login()
    local object, cell = broker:GetDataObjectByName("GoldCap"), CreateFrame("Button")
    object.OnEnter(cell)
    assert.equal(cell, tip.owner)
    counts = { 5, 0, 0, 5, 0 }
    MB.Refresh()
    assert.equal(cell, tip.owner)
    assert.equal("Worth disenchanting: 5", tipTexts()[2])
    object.OnClick(cell, "LeftButton")
    assert.equal(cell, menu.owner)
    object.OnLeave(cell)
    assert.is_false(tip.shown)
  end)

  it("counts what is worth disenchanting in a gold pill for an enchanter, only above 0", function()
    local K = GC.Kit.Tokens.color
    counts = { 3, 1, 2 }
    login()
    assert.is_true(badge():IsShown())
    assert.equal("3", helper.plain(W.state(badge().count).text))
    local v = W.state(badge().pill).vertex
    assert.same({ K.gold[1], K.gold[2], K.gold[3] }, { v[1], v[2], v[3] })
    counts = { 0, 1, 2 }
    MB.Refresh()
    assert.is_false(badge():IsShown())
    counts = { 4, 0, 0 }
    knows = false
    MB.Refresh()
    assert.is_false(badge():IsShown())
  end)

  it("opens a menu on a left click: the deals board, Disenchant with its count, and a way to hide it", function()
    counts = { 3, 0, 0 }
    login()
    click()
    assert.same({ "title:GoldCap", "button:Deals board", "button:Disenchant (3)", "divider:nil",
      "button:Hide this button" }, entries())
    buttonNamed("Deals board").fn()
    buttonNamed("Disenchant (3)").fn()
    assert.same({ "deals", "disenchant" }, toggled)
    counts = { 0, 0, 0 }
    click()
    assert.is_not_nil(buttonNamed("Disenchant"))
    knows = false
    click()
    assert.same({ "title:GoldCap", "button:Deals board", "divider:nil", "button:Hide this button" }, entries())
  end)

  -- WoW: Forever loads no Disenchant window: the button is the deals board's alone.
  it("without the Disenchant window opens the deals board on a left click and its menu on a right click", function()
    GC.DisenchantFrame = nil
    login()
    local b = button()
    W.state(b).scripts.OnClick(b, "LeftButton")
    assert.same({ "deals" }, toggled)
    W.state(b).scripts.OnClick(b, "RightButton")
    assert.same({ "title:GoldCap", "button:Deals board", "divider:nil", "button:Hide this button" }, entries())
    W.state(b).scripts.OnEnter(b)
    assert.is_false(badge():IsShown())
  end)

  it("offers the farm window where it is loaded (WoW: Forever), and toggles it", function()
    GC.DisenchantFrame = nil
    local farm = 0
    GC.FarmMini = { Toggle = function() farm = farm + 1 end }
    login()
    local b = button()
    W.state(b).scripts.OnClick(b, "RightButton")
    assert.same({ "title:GoldCap", "button:Deals board", "button:Farm window", "divider:nil", "button:Hide this button" },
      entries())
    menu.entries[3].fn()
    assert.equal(1, farm)
    GC.FarmMini = nil
  end)

  it("hides on Hide this button, says how to bring it back, and /gc minimap shows or hides it", function()
    login()
    click()
    buttonNamed("Hide this button").fn()
    assert.is_false(button():IsShown())
    assert.is_true(GC.db.minimap.hide)
    assert.same({ "The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back." }, printed)
    GC.slashHandlers.minimap("")
    assert.is_true(button():IsShown())
    assert.is_false(GC.db.minimap.hide)
    GC.slashHandlers.minimap("")
    assert.is_false(button():IsShown())
    assert.equal(2, #printed)
  end)

  -- Shown again, it asks the window for a fresh count: while it was hidden nothing read the bags.
  it("builds nothing at login while hidden, and appears on /gc minimap with a fresh count", function()
    GC.db.minimap = { hide = true }
    login()
    assert.is_nil(button())
    -- Not registered either: a drawer shows every registered button, a hidden one too.
    assert.same({}, icons:GetButtonList())
    assert.is_false(MB.Shown())
    GC.slashHandlers.minimap("")
    assert.is_true(button():IsShown())
    assert.is_true(MB.Shown())
    assert.equal(1, repainted)
  end)

  -- Before the window read any plan (at login, or the button shown again) the tooltip and the menu
  -- ask for one: out of combat it is read then; in combat they say only what the button is.
  it("asks for a plan on hover before any was read, and claims no count while none can be read", function()
    planned, fighting = false, true
    login()
    hover()
    assert.same({ "GoldCap", "Click for GoldCap. Drag to move it." }, tipTexts())
    click()
    assert.same({ "title:GoldCap", "button:Deals board", "button:Disenchant", "divider:nil",
      "button:Hide this button" }, entries())
    assert.is_false(badge():IsShown())
    fighting = false
    counts = { 2, 0, 0, 2, 0 }
    hover()
    assert.same({ "GoldCap", "Worth disenchanting: 2", "Click for GoldCap. Drag to move it." }, tipTexts())
    -- The count read for the tooltip shows on the button at once.
    assert.is_true(badge():IsShown())
    assert.equal("2", helper.plain(W.state(badge().count).text))
  end)

  -- The old entry's tooltip was painted again on every paint; so is this one, while it shows.
  it("repaints its tooltip when the count changes while it shows, and leaves a hidden one hidden", function()
    counts = { 2, 0, 0, 2, 0 }
    login()
    hover()
    counts = { 5, 1, 0, 5, 0 }
    MB.Refresh()
    assert.same({ "GoldCap", "Worth disenchanting: 5", "The auction house pays more: 1",
      "Click for GoldCap. Drag to move it." }, tipTexts())
    assert.is_true(tip.shown)
    W.state(button()).scripts.OnLeave(button())
    counts = { 1, 0, 0, 1, 0 }
    MB.Refresh()
    assert.is_false(tip.shown)
    assert.equal("Worth disenchanting: 5", tipTexts()[2])
  end)

  -- Honest counts (the code review, 2026-10-27): the pill and the menu count the queue, but the
  -- tooltip says worth disenchanting only of the items whose learned mats pay more, and apart how
  -- many GoldCap has not learned yet.
  it("says in its tooltip what is worth disenchanting, what is not learned yet, and how to use it", function()
    local K = GC.Kit.Tokens.color
    counts = { 6, 1, 3, 2, 3 }
    login()
    local b = button()
    assert.equal("6", helper.plain(W.state(badge().count).text))
    W.state(b).scripts.OnEnter(b)
    local texts = {}
    for i, l in ipairs(tip.lines) do texts[i] = l.text end
    assert.same({ "GoldCap", "Worth disenchanting: 2", "Not learned yet: 3", "The auction house pays more: 1",
      "A vendor pays more: 3", "Click for GoldCap. Drag to move it." }, texts)
    -- Nothing learned yet: no "Worth disenchanting: 0" beside it.
    counts = { 3, 0, 0, 0, 3 }
    W.state(b).scripts.OnEnter(b)
    texts = {}
    for i, l in ipairs(tip.lines) do texts[i] = l.text end
    assert.same({ "GoldCap", "Not learned yet: 3", "Click for GoldCap. Drag to move it." }, texts)
    counts = { 6, 1, 3, 2, 3 }
    click()
    assert.is_not_nil(buttonNamed("Disenchant (6)"))
    local last = tip.lines[#tip.lines]
    assert.same({ K.text3[1], K.text3[2], K.text3[3] }, { last.r, last.g, last.b })
    counts = { 0, 0, 0 }
    W.state(b).scripts.OnEnter(b)
    texts = {}
    for i, l in ipairs(tip.lines) do texts[i] = l.text end
    assert.same({ "GoldCap", "Nothing in your bags to disenchant.", "Click for GoldCap. Drag to move it." }, texts)
    knows = false
    W.state(b).scripts.OnEnter(b)
    texts = {}
    for i, l in ipairs(tip.lines) do texts[i] = l.text end
    assert.same({ "GoldCap", "Click for GoldCap. Drag to move it." }, texts)
    W.state(b).scripts.OnLeave(b)
    assert.is_false(tip.shown)
  end)
end)

describe("the libraries GoldCap ships", function()
  it("load before any file of GoldCap's, in both games", function()
    for _, toc in ipairs({ "GoldCap/GoldCap.toc", "GoldCap/GoldCap_Camelot.toc" }) do
      local files = {}
      for raw in io.lines(toc) do
        local line = raw:gsub("%s+$", "")
        if line ~= "" and not line:match("^#") and #files < #helper.LIB_FILES then files[#files + 1] = line end
      end
      assert.same(helper.LIB_FILES, files, toc)
    end
  end)
end)
