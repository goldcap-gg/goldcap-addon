local helper = require("spec.spec_helper")

-- The embedded GoldCap tab on Blizzard's own Auction House. Owner-approved 2026-08-17,
-- superseding the earlier entry-point-only design: the tab now registers in Blizzard's own
-- tab machinery (ah.Tabs + PanelTemplates_SetNumTabs + ah.tabsForDisplayMode -- the pattern
-- Auctionator has shipped for years) and drives AuctionHouseFrame:SetDisplayMode with a
-- GoldCap display mode, so BLIZZARD's own code hides its panels, selects our tab, and
-- restores everything when one of its tabs is clicked. Verified against
-- Blizzard_AuctionHouseFrame.lua (Gethe/wow-ui-source, live): SetDisplayMode iterates the
-- MODE table (ours is empty -- shows nothing of theirs), compares modes by identity, and
-- numTabs/selectedTab feed insecure UI code only (UpdateTitle), never a protected path.
describe("Auction House tab", function()
  local GC, ah, created, docked, clock, deferred

  -- Runs whatever the module scheduled for the next frame, in order.
  local function runDeferred()
    local pending = deferred
    deferred = {}
    for _, fn in ipairs(pending) do fn() end
  end

  local function widget(kind, parent)
    local w = { kind = kind, parent = parent, points = {}, scripts = {}, shown = true }
    function w:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function w:ClearAllPoints() self.points = {} end
    function w:SetSize(a, b) self.w, self.h = a, b end
    function w:SetText(t) self.text = t end
    function w:SetLabel(t) self.label = t end
    function w:SetScript(name, fn) self.scripts[name] = fn end
    -- Show/Hide run the frame's own OnShow/OnHide, the way the engine does: the module docks
    -- and undocks the window off those hooks now, because on the LibAHTab path the LIBRARY is
    -- what shows and hides the dock and there is no call site of ours to hang it on.
    function w:Show()
      self.shown = true
      if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function w:Hide()
      self.shown = false
      if self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function w:HookScript(name, fn)
      local existing = self.scripts[name]
      self.scripts[name] = existing and function(...) existing(...) fn(...) end or fn
    end
    function w:IsShown() return self.shown end
    function w:SetParent(p) self.parent = p end
    function w:GetParent() return self.parent end
    function w:SetFrameLevel(level) self.level = level end
    function w:GetFrameLevel() return self.level or 1 end
    function w:EnableMouse(on) self.mouse = on end
    function w:EnableMouseWheel(on) self.wheel = on end
    function w:CreateTexture()
      local t = {}
      function t:SetAllPoints() end
      function t:SetColorTexture(...) self.color = { ... } end
      self.textures = self.textures or {}
      self.textures[#self.textures + 1] = t
      return t
    end
    -- Screen position, which is what decides where the bar actually ends -- array order does
    -- not: another addon's tab can be appended after ours and still anchor itself to a tab
    -- BEFORE ours. Left nil unless a test sets it, so the anchor falls back to array order the
    -- way it does on a bar that has not been laid out yet.
    function w:GetRight() return self.right end
    return w
  end

  before_each(function()
    created, docked = {}, {}
    ah = widget("Frame")
    ah.Tabs = { widget("Button", ah), widget("Button", ah), widget("Button", ah) }
    ah.numTabs = 3
    ah.tabsForDisplayMode = {}
    -- Faithful to the verified Blizzard implementation in the two ways the addon depends on:
    -- it stores displayMode by identity and early-returns when the mode is unchanged.
    ah.SetDisplayMode = function(self, mode)
      if self.displayMode == mode then return end
      self.displayMode = mode
    end
    ah.SetTitle = function(self, title) self.title = title end
    -- Blizzard's UpdateTitle names the title from the selected tab (Blizzard_AuctionHouseFrame.lua).
    ah.UpdateTitle = function(self) self.title = "Blizzard tab " .. tostring(self.selectedTab) end
    ah.selectedTab = 1
    _G.AuctionHouseFrame = ah
    _G.AuctionHouseFrameDisplayMode = {
      Buy = {}, ItemSell = {}, CommoditiesSell = {}, ItemBuy = {}, CommoditiesBuy = {},
    }
    clock = 1000
    _G.time = function() return clock end
    -- The module defers its second anchor pass by one frame (C_Timer.After(0)); the spec runs
    -- them on demand via runDeferred() rather than pretending they fire inline, so a test that
    -- does NOT call it still exercises the inline pass on its own.
    deferred = {}
    _G.C_Timer = { After = function(_, fn) deferred[#deferred + 1] = fn end }
    _G.CreateFrame = function(kind, name, parent, template)
      local w = widget(kind, parent)
      w.template, w.name = template, name
      created[#created + 1] = w
      -- Where it was made: WoW: Forever's controller interface hooks CreateFrame and rebuilds
      -- the navigation of the open panel the new frame sits in, in the creating addon's code.
      local p = parent
      while p do
        if p == ah then w.madeInsideAH = true end
        p = p.parent
      end
      -- Faithful to the real client: PanelTabButtonTemplate carries parentArray="Tabs"
      -- (SharedUIPanelTemplates.xml:905, read verbatim), so creating a tab from the AH tab
      -- template APPENDS it to the parent's Tabs array by itself. The first shipped version
      -- of this module did not know that, inserted the tab a second time, anchored it to
      -- itself through the duplicate, and rendered no tab at all -- a fake without this line
      -- proves nothing about that whole failure class.
      if template == "AuctionHouseFrameTabTemplate" and parent then
        parent.Tabs = parent.Tabs or {}
        parent.Tabs[#parent.Tabs + 1] = w
      end
      return w
    end
    -- Faithful hooksecurefunc: the hook runs after the original, and cannot replace it.
    _G.hooksecurefunc = function(target, method, fn)
      local original = target[method]
      target[method] = function(...)
        original(...)
        fn(...)
      end
    end
    _G.PanelTemplates_TabResize = function() end
    _G.PanelTemplates_SetNumTabs = function(target, n) target.numTabs = n end
    -- Blizzard's drawing of the bar: shows and hides textures, writes no field
    -- (SharedUIPanelTemplates.lua, read verbatim). `selected` stands for what the bar shows.
    _G.PanelTemplates_SelectTab = function(t) t.selected = true end
    _G.PanelTemplates_DeselectTab = function(t) t.selected = false end
    _G.PanelTemplates_UpdateTabs = function(frame)
      for i = 1, frame.numTabs do frame.Tabs[i].selected = i == frame.selectedTab end
    end
    GC = { Sniper = { shown = false } }
    GC.Sniper.SetDocked = function(host) docked[#docked + 1] = { host = host }; GC.Sniper.shown = host ~= nil end
    GC.Sniper.IsWindowShown = function() return GC.Sniper.shown end
    GC.Sniper.Toggle = function() GC.Sniper.shown = not GC.Sniper.shown end
    helper.loadModule("UI/AuctionHouseTab.lua", GC)
  end)

  after_each(function()
    _G.AuctionHouseFrame, _G.CreateFrame, _G.hooksecurefunc = nil, nil, nil
    _G.PanelTemplates_TabResize, _G.PanelTemplates_SetNumTabs = nil, nil
    _G.PanelTemplates_SelectTab, _G.PanelTemplates_DeselectTab, _G.PanelTemplates_UpdateTabs = nil, nil, nil
    _G.AuctionHouseFrameDisplayMode = nil
    _G.time = os.time
  end)

  local function tabButton()
    for _, w in ipairs(created) do
      if w.template == "AuctionHouseFrameTabTemplate" then return w end
    end
    return nil
  end

  local function dockPanel()
    for _, w in ipairs(created) do
      if w.name == "GoldCapAuctionHouseDock" then return w end
    end
    return nil
  end

  it("the dock fills with the skin's window colour", function()
    local real = helper.loadModule("UI/Theme.lua")
    real.Kit.Skins.Apply("forever")
    GC.Theme = real.Theme
    GC.AuctionHouseTab.Install()
    local fill = dockPanel().textures[1].color
    local bottom = real.Kit.Skins.defs.forever.color.windowBottom
    assert.same({ bottom[1], bottom[2], bottom[3], 1 }, fill)
    real.Kit.Skins.Apply("goldcap")
  end)

  -- 2026-11-07: AuctionHouseFrame.numTabs and .tabsForDisplayMode read as written by GoldCap in
  -- the owner's client, and on WoW: Forever's controller interface the auction house's next
  -- opening was blocked for it (see the module header). The tab is built as LibAHTab builds its
  -- own, on a root frame of ours.
  it("builds the tab on a root of its own, after Blizzard's tabs, writing nothing into the auction house", function()
    GC.AuctionHouseTab.Install()
    local tab = tabButton()
    assert.is_table(tab)
    assert.are_not.equal(ah, tab.parent)
    assert.equal(ah, tab.parent.parent)       -- the root hangs on the auction house
    assert.same({ tab }, tab.parent.Tabs)     -- the template's parentArray filled OUR root's
    assert.equal(3, #ah.Tabs)
    assert.equal(3, ah.numTabs)
    assert.is_nil(next(ah.tabsForDisplayMode))
    assert.is_false(tab.selected)
    assert.equal(ah.Tabs[3], tab.points[1][2]) -- anchored to the last Blizzard tab
  end)

  it("makes nothing inside the auction house frame, attaching each frame after", function()
    GC.AuctionHouseTab.Install()
    assert.is_true(#created >= 3)              -- the root, the tab, the dock
    for _, w in ipairs(created) do assert.is_nil(w.madeInsideAH) end
    assert.equal(ah, dockPanel().parent)
  end)

  -- Auctionator adds four tabs of its own and anchors them to Blizzard's last one. Whether
  -- they exist when ours is built is a load-order race, and when they do not, both addons
  -- anchor to the same tab and one of the two draws underneath the other. Reported in-game
  -- 2026-08-28: Buy / Sell / Auctions / Shopping / Selling / Cancelling / Auctionator, and no
  -- GoldCap anywhere on the bar.
  it("moves clear of tabs another addon added after ours", function()
    GC.AuctionHouseTab.Install()
    local tab = tabButton()
    local foreign = widget("Button", ah)
    ah.Tabs[#ah.Tabs + 1] = foreign
    for index, entry in ipairs(ah.Tabs) do entry.right = index * 100 end
    foreign.right = 900

    GC.AuctionHouseTab.Install() -- the next auction house visit

    assert.equal(1, #tab.points)
    assert.equal(foreign, tab.points[1][2])
    assert.equal(4, #ah.Tabs) -- Blizzard's three and the foreign one, never ours
  end)

  -- The FIRST auction house of a session is the case the inline pass cannot answer: nothing on
  -- the bar has been laid out when AUCTION_HOUSE_SHOW fires, so every GetRight is nil, and an
  -- addon adding its own tabs off the same event may not have run yet. Both are settled one
  -- frame later.
  it("re-anchors a frame later, once the bar exists and every other addon has had its turn",
    function()
      GC.AuctionHouseTab.Install() -- nothing measurable yet: array order decides
      local tab = tabButton()
      assert.equal(ah.Tabs[3], tab.points[1][2])

      local foreign = widget("Button", ah)
      ah.Tabs[#ah.Tabs + 1] = foreign
      for index, entry in ipairs(ah.Tabs) do entry.right = index * 100 end
      foreign.right = 900
      runDeferred()

      assert.equal(foreign, tab.points[1][2])
      assert.equal(3, ah.numTabs) -- Blizzard's count, untouched
    end)

  it("installs once however many times the auction house opens", function()
    GC.AuctionHouseTab.Install()
    GC.AuctionHouseTab.Install()
    GC.AuctionHouseTab.Install()
    assert.equal(3, #ah.Tabs)
    assert.equal(1, #(function()
      local tabs = {}
      for _, w in ipairs(created) do
        if w.template == "AuctionHouseFrameTabTemplate" then tabs[#tabs + 1] = w end
      end
      return tabs
    end)())
  end)

  -- The fields the auction house's own code reads, as Blizzard set them.
  local function blizzardFields()
    local map = {}
    for k, v in pairs(ah.tabsForDisplayMode) do map[k] = v end
    return { displayMode = ah.displayMode, numTabs = ah.numTabs, selectedTab = ah.selectedTab,
      tabs = #ah.Tabs, map = map }
  end

  it("a click shows the dock over Blizzard's pane, draws our tab chosen, and names the title", function()
    GC.AuctionHouseTab.Install()
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy) -- the auction house's own OnShow
    local tab, dock = tabButton(), dockPanel()
    assert.is_table(dock)
    assert.is_false(dock:IsShown()) -- hidden until the tab is chosen
    tab.scripts.OnClick(tab)
    assert.is_true(dock:IsShown())
    assert.equal(1, #docked) -- the window was docked into the panel, once
    assert.equal(dock, docked[1].host)
    assert.equal("GoldCap", ah.title)
    assert.is_true(tab.selected)
    for _, blizzardTab in ipairs(ah.Tabs) do assert.is_false(blizzardTab.selected) end
    -- Over the pane, solid, and the pointer and the wheel stop at it.
    assert.is_true(dock:GetFrameLevel() > ah:GetFrameLevel() + 50)
    assert.is_true(dock.mouse); assert.is_true(dock.wheel)
    -- Blizzard's pane under the dock is not the player's: nothing reads as posting or buying.
    assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
    assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
    assert.is_false(GC.AuctionHouseTab.PlayerIsUsingAnotherTab())
  end)

  it("leaves every field the auction house reads as Blizzard set it, whatever our tab does", function()
    GC.AuctionHouseTab.Install()
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    local before = blizzardFields()
    local tab = tabButton()
    tab.scripts.OnClick(tab)
    tab.scripts.OnClick(tab)
    assert.same(before, blizzardFields())
    GC.Sniper.shown = false
    GC.AuctionHouseTab.OnWindowHidden()
    GC.AuctionHouseTab.OnAuctionHouseClosed()
    assert.same(before, blizzardFields())
  end)

  -- Blizzard's tab sets the mode its pane already has under the dock, and SetDisplayMode returns
  -- before drawing anything: the bar and the title are ours to redraw.
  it("hides the dock and the window and redraws Blizzard's bar when a Blizzard tab takes the display back", function()
    GC.AuctionHouseTab.Install()
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    local tab, dock = tabButton(), dockPanel()
    tab.scripts.OnClick(tab)
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    assert.is_false(dock:IsShown())
    assert.is_false(GC.Sniper.IsWindowShown())
    assert.is_false(tab.selected)
    assert.is_true(ah.Tabs[1].selected)
    assert.equal("Blizzard tab 1", ah.title)
  end)

  it("uncovers Blizzard's pane when the window hides while our tab is up", function()
    GC.AuctionHouseTab.Install()
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    local tab, dock = tabButton(), dockPanel()
    tab.scripts.OnClick(tab)
    GC.Sniper.shown = false -- the window's own X / Escape
    GC.AuctionHouseTab.OnWindowHidden()
    assert.equal(_G.AuctionHouseFrameDisplayMode.Buy, ah.displayMode)
    assert.is_false(dock:IsShown())
    assert.is_false(tab.selected)
    assert.is_true(ah.Tabs[1].selected)
    assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
  end)

  it("does nothing on a window hide when our mode is not the one showing", function()
    GC.AuctionHouseTab.Install()
    ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    GC.AuctionHouseTab.OnWindowHidden()
    assert.equal(_G.AuctionHouseFrameDisplayMode.Buy, ah.displayMode)
  end)

  it("undocks the window when the auction house closes", function()
    GC.AuctionHouseTab.Install()
    local tab, dock = tabButton(), dockPanel()
    tab.scripts.OnClick(tab)
    GC.AuctionHouseTab.OnAuctionHouseClosed()
    assert.is_false(dock:IsShown())
    assert.equal(2, #docked)
    assert.is_nil(docked[2].host) -- SetDocked(nil): back to a floating window
    assert.is_false(tab.selected) -- the next visit opens on Blizzard's bar
  end)

  -- Install runs synchronously inside GC.Sniper.OnAuctionHouseShow. An error here would abort
  -- the rest of that function -- no ticker, no Auto, no auto-open -- which is far worse than a
  -- missing tab. A client without the tab template gets the addon's own button as a plain
  -- entry point and, crucially, NO registration: PanelTemplates_SetTab would reach into
  -- template textures the fallback button does not have.
  it("survives a client with no tab template, without registering the fallback", function()
    local realCreate = _G.CreateFrame
    _G.CreateFrame = function(kind, name, parent, template)
      if template then error("no such template") end
      return realCreate(kind, name, parent)
    end
    GC.Theme = { Button = function(parent) return widget("Button", parent) end }
    assert.has_no.errors(function() GC.AuctionHouseTab.Install() end)
    assert.equal(3, #ah.Tabs)
    assert.equal(3, ah.numTabs)
  end)

  it("survives an auction house frame that has not loaded yet", function()
    _G.AuctionHouseFrame = nil
    assert.has_no.errors(function() GC.AuctionHouseTab.Install() end)
    assert.equal(0, #created)
  end)

  -- Everything here hangs off the dock, and the pcall that builds it can come back empty.
  -- "We are installed" used to be latched BEFORE that attempt, so one failed build cost the
  -- player the GoldCap tab for the rest of the session: every later visit took the
  -- already-installed early return and tried nothing.
  it("tries again on the next visit when the dock could not be built", function()
    local realCreate = _G.CreateFrame
    _G.CreateFrame = function(_, name)
      if name == "GoldCapAuctionHouseDock" then error("taint") end
      error("nothing else should be built once the dock has failed")
    end

    assert.has_no.errors(function() GC.AuctionHouseTab.Install() end)
    assert.is_nil(dockPanel())
    assert.equal(3, #ah.Tabs) -- no tab of ours on the bar yet

    _G.CreateFrame = realCreate
    GC.AuctionHouseTab.Install()

    assert.is_table(dockPanel())
    assert.is_table(tabButton())
    assert.equal(3, #ah.Tabs)
  end)

  -- Blizzard's request throttle is one shared budget: while the player is on the default
  -- Create Auction form, GoldCap's background traffic must go quiet. Verified against the same
  -- Blizzard_AuctionHouseFrame.lua the header cites: AuctionHouseFrameDisplayMode has distinct
  -- ItemSell and CommoditiesSell entries (Blizzard's own IsListingAuctions checks exactly these
  -- two plus WoWTokenSell, which the Create Auction form never uses), and SetDisplayMode
  -- resolves a Sell-family request against self.displayMode before this hook ever sees it, so
  -- the predicate reads the RESOLVED field, not the raw call argument.
  describe("PlayerIsPosting", function()
    it("fails open before Install has ever run", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
    end)

    it("fails open right after Install, before any SetDisplayMode call landed", function()
      GC.AuctionHouseTab.Install()
      assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
    end)

    -- Seen in game: the realm key poll's search made Blizzard's pane open a gear piece's buy
    -- page, and PlayerIsBuying read it as the player mid-purchase -- Auto sat in WAITING with
    -- an empty board until the player pressed Back.
    it("a buy page opened right after the addon's own search does not count as buying", function()
      GC.AuctionHouseTab.Install()
      GC.AuctionHouseTab.NoteAddonSearch(clock)
      clock = clock + 1
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy())
      -- The player's own click, long after any search of ours, still counts.
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      clock = clock + 10
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesBuy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    -- The window above is the fallback. On a client whose browse list can be hooked, the
    -- player's own click is the signal: a page that lands without one was opened by a search,
    -- however long that search took to answer -- a queued search answering 20s later used to
    -- read as the player mid-purchase and stop every background sender until Back was pressed.
    --
    -- The fake is Blizzard's own shape (Blizzard_AuctionHouseFrame.lua, Gethe/wow-ui-source live,
    -- read verbatim): SelectBrowseResult opens the page by calling SetDisplayMode as its LAST
    -- line, so the SetDisplayMode hook fires INSIDE it, before SelectBrowseResult's own post-hook
    -- has seen the click. A no-op fake followed by a separate SetDisplayMode had the order the
    -- other way round, and passed while the real client read every clicked page as ours: Auto,
    -- the verify walk and the Sell tab's pricing all carried on under the player's buy page, and
    -- the page sat on "Searching..." for good (seen in game).
    it("tells the player's browse click from a page a slow search opened", function()
      ah.SelectBrowseResult = function(self)
        self:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesBuy)
      end
      GC.AuctionHouseTab.Install()
      GC.AuctionHouseTab.NoteAddonSearch(clock)
      clock = clock + 20
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      -- The player clicks a browse row: Blizzard's list calls SelectBrowseResult, which opens
      -- the page itself.
      clock = clock + 30
      ah:SelectBrowseResult({})
      assert.is_true(GC.AuctionHouseTab.PlayerIsBuying())
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    it("is true once Blizzard's own display mode is ItemSell", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemSell)
      assert.is_true(GC.AuctionHouseTab.PlayerIsPosting())
    end)

    it("is true once Blizzard's own display mode is CommoditiesSell", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
      assert.is_true(GC.AuctionHouseTab.PlayerIsPosting())
    end)

    it("goes false again once the player leaves the sell panel", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemSell)
      assert.is_true(GC.AuctionHouseTab.PlayerIsPosting())
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
    end)

    it("fails open if Blizzard's own display-mode table ever goes missing", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemSell)
      _G.AuctionHouseFrameDisplayMode = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsPosting())
    end)
  end)

  -- Same shared-throttle reasoning as PlayerIsPosting, for the other half of Blizzard's own AH:
  -- a browse result the player clicked open (ItemBuy/CommoditiesBuy -- SelectBrowseResult puts
  -- the frame into exactly these two modes, Blizzard_AuctionHouseFrame.lua read verbatim) is a
  -- purchase form the player is one click from confirming, same as Create Auction is.
  describe("PlayerIsBuying", function()
    it("fails open before Install has ever run", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    it("fails open right after Install, before any SetDisplayMode call landed", function()
      GC.AuctionHouseTab.Install()
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    it("is true once Blizzard's own display mode is ItemBuy", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    it("is true once Blizzard's own display mode is CommoditiesBuy", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesBuy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    it("goes false again once the player is back on the browse list", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBuying())
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
    end)

    it("fails open if Blizzard's own display-mode table ever goes missing", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      _G.AuctionHouseFrameDisplayMode = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsBuying())
    end)
  end)

  -- The player's own search-box activity, tracked by SniperFrame's focus hooks calling
  -- NoteSearchFocus. SendSearchQuery is throttled -- the query the player just typed lands and
  -- gets READ after the box loses focus (they tab away or click a browse row while results are
  -- still streaming in) -- so unfocus alone is not "done reading". A ~10s grace window covers a
  -- normal throttled round trip; `now` is an explicit parameter (default GC.AuctionHouseTab's
  -- own time()) purely so this spec can drive it with a fake clock.
  describe("PlayerIsSearching", function()
    it("is false before the search box has ever been focused", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsSearching())
    end)

    it("is true while the box is focused", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      assert.is_true(GC.AuctionHouseTab.PlayerIsSearching())
    end)

    it("stays true through the grace window after focus is lost", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      GC.AuctionHouseTab.NoteSearchFocus(false)
      clock = 1009
      assert.is_true(GC.AuctionHouseTab.PlayerIsSearching(clock))
    end)

    it("goes false once the grace window has passed", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      GC.AuctionHouseTab.NoteSearchFocus(false)
      clock = 1011
      assert.is_false(GC.AuctionHouseTab.PlayerIsSearching(clock))
    end)

    it("goes false immediately if the box was never focused again after a previous grace window", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      GC.AuctionHouseTab.NoteSearchFocus(false)
      assert.is_true(GC.AuctionHouseTab.PlayerIsSearching(1000))
      assert.is_false(GC.AuctionHouseTab.PlayerIsSearching(1500))
    end)
  end)

  -- One predicate the background tickers in UI/SniperFrame.lua read: the player is busy if
  -- they are posting, buying, or reading their own search -- any one of the three outranks
  -- background traffic for the shared request throttle.
  -- Another addon's auction-house tab. LibAHTab clears AuctionHouseFrame.displayMode to nil
  -- when one of its tabs is selected (LibAHTab.lua's SetSelected, read verbatim), which is a
  -- state Blizzard's own tabs never leave the frame in -- every one of theirs sets a mode. So
  -- "no display mode, and our own dock is not the thing on screen" means someone else's panel
  -- owns the auction house.
  --
  -- It has to count as busy. The player posting through Auctionator's Selling tab could not
  -- click Post: it greyed out and only flickered back occasionally, because GoldCap's own
  -- background traffic -- the verify walk and the watch loop, neither of which Auto gates --
  -- was spending the auction house's shared request budget the whole time. Reported in-game
  -- 2026-08-28. PlayerIsPosting never saw it: it reads Blizzard's display mode, and Blizzard
  -- had no idea a sell form was on screen.
  describe("PlayerIsUsingAnotherTab", function()
    before_each(function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
    end)

    it("is false while one of Blizzard's own panels is up", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsUsingAnotherTab())
    end)

    it("is true once the display mode is cleared and our dock is not what replaced it", function()
      ah.displayMode = nil
      assert.is_true(GC.AuctionHouseTab.PlayerIsUsingAnotherTab())
    end)

    it("is false when the panel with no display mode behind it is our own", function()
      ah.displayMode = nil
      dockPanel():Show()
      assert.is_false(GC.AuctionHouseTab.PlayerIsUsingAnotherTab())
    end)

    it("is false when there is no auction house to read", function()
      _G.AuctionHouseFrame = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsUsingAnotherTab())
    end)


    it("makes the background traffic yield", function()
      ah.displayMode = nil
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)
  end)

  -- The tabs Auto stands down for (UI/SniperFrame.lua's GC.Sniper._SyncAside): they show the
  -- answer to a search of their own, and a scan page replaces it.
  describe("PlayerIsAside", function()
    local modes
    before_each(function()
      modes = _G.AuctionHouseFrameDisplayMode
      modes.Auctions, modes.WoWTokenSell = {}, {}
      GC.AuctionHouseTab.Install()
    end)

    it("fails open before the auction house has chosen anything", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsAside())
    end)

    it("is false on Buy and on a buy page", function()
      for _, mode in ipairs({ modes.Buy, modes.ItemBuy, modes.CommoditiesBuy }) do
        ah:SetDisplayMode(mode)
        assert.is_false(GC.AuctionHouseTab.PlayerIsAside())
      end
    end)

    it("is true on Blizzard's Sell and Auctions", function()
      for _, mode in ipairs({ modes.ItemSell, modes.CommoditiesSell, modes.WoWTokenSell, modes.Auctions }) do
        ah:SetDisplayMode(mode)
        assert.is_true(GC.AuctionHouseTab.PlayerIsAside())
      end
    end)

    -- LibAHTab's SetSelected: SetDisplayMode({}), then the field cleared.
    it("is true on another addon's tab, and false on ours", function()
      ah:SetDisplayMode({})
      ah.displayMode = nil
      assert.is_true(GC.AuctionHouseTab.PlayerIsAside())
      dockPanel():Show()
      assert.is_false(GC.AuctionHouseTab.PlayerIsAside())
    end)

    it("fails open if Blizzard's own display-mode table ever goes missing", function()
      ah:SetDisplayMode(modes.Auctions)
      _G.AuctionHouseFrameDisplayMode = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsAside())
    end)
  end)

  -- The player's own browse results (a plain search like "Teebu") are theirs. The book pass
  -- and the key polls (SearchForItemKeys, both the Items board's and the BUY tab's floor
  -- refresh) all answer through the same GetBrowseResults() buffer Blizzard's Buy pane reads
  -- from, so while that pane is on screen and GoldCap's own window is not, nothing of ours may
  -- touch it. Reported in-game 2026-09-22: with GoldCap closed, a player's own "Teebu" search
  -- on Blizzard's Buy tab turned into the alphabetical "everything" list after ~10s and kept
  -- jumping, because none of the other predicates fire merely from Buy being the visible pane.
  describe("PlayerIsBrowsing", function()
    it("fails open before Install has ever run", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("is true on the Buy display mode with our dock and our window both hidden", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("is false on the Buy display mode when our own dock is shown", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      dockPanel():Show()
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    -- The auction house opens on Buy, and autoOpen (on by default) shows the GoldCap window
    -- floating beside it. Reading that as "the player is browsing" switched the whole addon
    -- off for the entire visit (confirmed in game 2026-09-22): the window was open and nothing
    -- in it ever moved.
    it("is false on the Buy display mode while the GoldCap window is shown floating", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.shown = true
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("fails open when the window cannot be asked whether it is shown", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.IsWindowShown = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("is false on the ItemSell display mode", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemSell)
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("is false on the CommoditiesSell display mode", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)

    it("is false when there is no auction house frame at all", function()
      _G.AuctionHouseFrame = nil
      assert.is_false(GC.AuctionHouseTab.PlayerIsBrowsing())
    end)
  end)

  -- Final review S1 (b). With the window floating over Blizzard's Buy pane nothing counts as the
  -- player browsing (PlayerIsBrowsing above: the auction house opens that way, and reading it as
  -- busy stood the whole addon down). But once the player has sent a browse query of their own,
  -- that pane is showing THEIR results, and a keys batch or a pass page replaces them. Told apart
  -- from ours by a post-hook on C_AuctionHouse.SendBrowseQuery and a flag our own sender sets.
  describe("PlayerOwnsBrowseList", function()
    local sent, told, full
    -- The player's own search: the search box, a category, a sort. Each reaches the auction house
    -- through the frame's SendBrowseQueryInternal (below), never a bare C_AuctionHouse call.
    local function playerSearch(text)
      ah:SendBrowseQueryInternal("category", text)
    end
    before_each(function()
      sent, told, full = 0, 0, false
      _G.C_AuctionHouse = {
        SendBrowseQuery = function() sent = sent + 1 end,
        SearchForFavorites = function() end,
        RequestMoreBrowseResults = function() end,
        HasFullBrowseResults = function() return full end,
      }
      GC.Sniper._OnPlayerBrowse = function() told = told + 1 end
      -- Blizzard's two player-only ways into SearchForFavorites (follow-up 1, below).
      ah.SearchBar = { StartFavoritesSearch = function() _G.C_AuctionHouse.SearchForFavorites({}) end }
      -- Blizzard_AuctionHouseFrame.lua's SendBrowseQueryInternal, as far as the module depends on it
      -- (read verbatim, live and forever): the search box (SearchBar:StartSearch -> SendBrowseQuery),
      -- a category and a sort all reach C_AuctionHouse.SendBrowseQuery here and nowhere else in
      -- Blizzard's code, after storing the search in activeSearches. Until the sort types have
      -- loaded it returns at once and sends nothing.
      ah.sortTypesLoaded = true
      ah.SendBrowseQueryInternal = function(self, context, searchString)
        if not self.sortTypesLoaded then return end
        self.activeSearches[context] = { context, searchString }
        _G.C_AuctionHouse.SendBrowseQuery({ searchString = searchString })
      end
      -- A sort, as far as it reaches the list (Blizzard_AuctionHouseFrame.lua's SetBrowseSortOrder
      -- -> GetBrowseSearchContext -> SetSortOrder, read verbatim): it re-sends the search the list
      -- holds for its context -- SearchForFavorites for the favourites, SendBrowseQueryInternal for
      -- a category or a text search -- and sends nothing at all when the list holds none.
      -- Blizzard never clears activeSearches; the favourites one is written by the open itself.
      ah.activeSearches = {}
      ah.isDisplayingFavorites = false
      ah.GetBrowseSearchContext = function(self)
        return self.isDisplayingFavorites and "favourites" or "category"
      end
      ah.SetBrowseSortOrder = function(self)
        local context = self.isDisplayingFavorites and "favourites" or "category"
        local search = self.activeSearches[context]
        if not search then return end
        if context == "favourites" then
          _G.C_AuctionHouse.SearchForFavorites({})
        else
          self:SendBrowseQueryInternal(search[1], search[2])
        end
      end
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.shown = true -- floating over the pane, the default visit
    end)
    after_each(function() _G.C_AuctionHouse = nil end)

    it("is false on the Buy pane before the player has searched", function()
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy(clock))
    end)

    -- The auction house lists the player's favourites as it opens (Blizzard_AuctionHouseFrame's
    -- OnShow: QueryAll -> C_AuctionHouse.SearchForFavorites). That is not a search of theirs.
    it("is not tripped by the favourites list the auction house opens with", function()
      _G.C_AuctionHouse.SearchForFavorites({})
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    it("is true once the player's own browse query has gone out, while the pane is shown", function()
      playerSearch("ore")
      assert.equal(1, sent)
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      assert.equal(1, told) -- the Sniper gives up a keys batch out under it
    end)

    it("is not tripped by a browse query of ours", function()
      GC.AuctionHouseTab.addonBrowse = true
      _G.C_AuctionHouse.SendBrowseQuery({})
      GC.AuctionHouseTab.addonBrowse = false
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      assert.equal(0, told)
      -- ...and the player's next one still is.
      playerSearch("herb")
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- The player pressed SCAN, or a pass went out while our tab was up: the list is ours again.
    it("is given back once a browse query of ours replaces the player's list", function()
      playerSearch("ore")
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      GC.AuctionHouseTab.addonBrowse = true
      _G.C_AuctionHouse.SendBrowseQuery({})
      GC.AuctionHouseTab.addonBrowse = false
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      -- ...and the player's next search holds Auto again.
      playerSearch("herb")
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    it("is given back when the player presses SCAN", function()
      playerSearch("ore")
      GC.AuctionHouseTab.ReleaseBrowseList()
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- Owner 2026-10-26: AUTO pressed right after a search read AUTO · WAITING FOR YOU for a few
    -- seconds before it scanned: the search box's ten-second grace still held it.
    it("ends the search box's grace with it, unless the box still has the cursor", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      GC.AuctionHouseTab.NoteSearchFocus(false)
      assert.is_true(GC.AuctionHouseTab.PlayerIsSearching(clock))
      GC.AuctionHouseTab.ReleaseBrowseList()
      assert.is_false(GC.AuctionHouseTab.PlayerIsSearching(clock))
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy(clock))

      GC.AuctionHouseTab.NoteSearchFocus(true)
      GC.AuctionHouseTab.ReleaseBrowseList()
      assert.is_true(GC.AuctionHouseTab.PlayerIsSearching(clock))
    end)

    it("is false while another pane, or our own dock, is up", function()
      playerSearch("ore")
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      dockPanel():Show()
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    it("is reset when the auction house closes", function()
      playerSearch("ore")
      GC.AuctionHouseTab.OnAuctionHouseClosed()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- Follow-up 1. The Favorites button and a sort on the list the pane shows reach the auction
    -- house through SearchForFavorites (Blizzard_AuctionHouseSearchBar.lua's StartFavoritesSearch;
    -- Blizzard_AuctionHouseFrame.lua's SetBrowseSortOrder -> SetSortOrder -> QueryAll), not
    -- SendBrowseQuery: the player reading their favourites had them replaced all the same. Those
    -- two player-only entries count; the list the auction house shows by itself as it opens
    -- (OnShow -> QueryAll) does not.
    it("counts the player's own Favorites search, and a sort on the list", function()
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())

      ah.SearchBar:StartFavoritesSearch()
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      assert.equal(1, told)

      GC.AuctionHouseTab.OnAuctionHouseClosed()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      -- The auction house opens on the favourites (OnShow -> QueryAll): not the player's...
      ah.activeSearches.favourites, ah.isDisplayingFavorites = { "favourites" }, true
      _G.C_AuctionHouse.SearchForFavorites({})
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      -- ...but a sort they click on that list re-sends it.
      ah:SetBrowseSortOrder(1)
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- Follow-up 2 (P2): a column click on a list with no search behind it -- nothing searched, no
    -- favourites -- sends no query at all (SetSortOrder returns first), yet it counted as the
    -- player's browse, and Auto stood down behind the Buy tab for nothing.
    it("does not count a sort that sends nothing", function()
      ah:SetBrowseSortOrder(1)
      assert.equal(0, sent)
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      assert.equal(0, told)
    end)

    it("counts a sort that re-sends the search on the list", function()
      ah.activeSearches.category = { "category", "ore" }
      ah:SetBrowseSortOrder(1)
      assert.equal(1, sent)
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- Every detector fails open: a sort on a list this cannot read never stands the addon down.
    it("does not count a sort on a list it cannot read", function()
      ah.activeSearches.favourites, ah.isDisplayingFavorites = { "favourites" }, true
      ah.GetBrowseSearchContext = nil -- a client that no longer answers the question
      ah:SetBrowseSortOrder(1)
      assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    it("hooks the query once however many times the auction house opens", function()
      GC.AuctionHouseTab.Install()
      GC.AuctionHouseTab.Install()
      playerSearch("ore")
      assert.equal(1, sent)
      assert.equal(1, told)
      assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
    end)

    -- Discord, 2026-12-03 (WoW: Forever, Auctionator beside GoldCap): back from the mailbox, the
    -- auction house reopened, Auto scanned for a few seconds and stopped on AUTO · WAITING: YOUR AH
    -- SEARCH, the search box empty and no category picked, until the player noticed a minute or
    -- two later. Auctionator's autoscan (Source_ModernAH/Core/Mixin.lua, version 341, which lists
    -- Interface 16001) sends C_AuctionHouse.SendBrowseQuery itself two seconds after the auction
    -- house opens and pages the whole list; every query that was not ours counted as the player's,
    -- and the player's search holds Auto until a click. Another addon's search goes past the
    -- auction house's own frame: Auto waits while it runs, so as not to break it, and carries on
    -- by itself once its results are all in.
    describe("another addon's search", function()
      local function otherAddonSearch()
        _G.C_AuctionHouse.SendBrowseQuery({ searchString = "", sorts = {}, filters = {}, itemClassFilters = {} })
      end
      -- An answer: AUCTION_HOUSE_BROWSE_RESULTS_UPDATED, or _ADDED when `added` (Core/Init.lua).
      local function answer(isFull, added)
        full = isFull
        GC.AuctionHouseTab.OnBrowseAnswer(added == true)
      end

      it("is told from the player's: Auto waits for it, not for a click", function()
        otherAddonSearch()
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
        assert.equal(1, told) -- a keys batch or a pass page out under it is given up all the same

        playerSearch("ore")
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      end)

      it("ends a moment after all of its results are in", function()
        otherAddonSearch()
        clock = clock + 1
        answer(false) -- the first page; it asks for the next
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        clock = clock + 1
        answer(true, true) -- the last
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        clock = clock + 1
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        clock = clock + 1
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
      end)

      -- HasFullBrowseResults answers for whatever the list last held: ours, finished, before their
      -- query went out. Only an answer to their query, or to a page they asked for, says theirs is in.
      it("is not ended by a list that was full before its query, or before its next page", function()
        full = true
        otherAddonSearch()
        clock = clock + 5
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())

        answer(false)
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        full = true
        clock = clock + 5
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      it("gives up after a long silence, when no answer comes", function()
        otherAddonSearch()
        clock = clock + 19
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        clock = clock + 1
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      it("keeps waiting while it asks for page after page", function()
        otherAddonSearch()
        for i = 1, 6 do
          clock = clock + 15
          answer(false, i > 1)
          _G.C_AuctionHouse.RequestMoreBrowseResults()
        end
        clock = clock + 15
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- The client redraws the list with nothing asked: AUCTION_HOUSE_BROWSE_RESULTS_UPDATED, the list
      -- as it was, came a moment after a search for one item 30 times on the owner's client
      -- (GoldCapDB.browseBidTrace, 01.12.2026). Taken for answers to them, those kept a search that had
      -- stopped asking at work for as long as anything searched an item, and Auto with it.
      it("is not kept at work by answers it never asked for", function()
        otherAddonSearch()
        clock = clock + 1
        answer(false) -- its query's answer; it asks for nothing more
        for _ = 1, 10 do
          clock = clock + 3
          answer(false) -- a redraw after an item's search
        end
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- A page it asked for is answered by _ADDED; a redraw that says the list is full while the page
      -- is still out is the list before the page, not its end.
      it("waits for the page it asked for, past a redraw that says the list is full", function()
        otherAddonSearch()
        clock = clock + 1
        answer(false)
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        answer(true) -- a redraw
        clock = clock + 5
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        answer(true, true) -- the page: the last
        clock = clock + 2
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- A redraw that lands between their query and its answer is taken for the answer, and one that
      -- says "full" (the list before theirs) ends the hold early. Their next page brings it back, and
      -- so does a page of theirs held up past the quiet limit.
      it("comes back when it asks for another page after the hold ran out", function()
        otherAddonSearch()
        answer(true) -- a redraw of the list before theirs, taken for their answer
        clock = clock + 2
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        answer(false) -- their real answer, owed nothing now
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        answer(true, true)
        clock = clock + 2
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      it("is not brought back by a page once ours, the player's, or a closing has taken the list", function()
        otherAddonSearch()
        GC.AuctionHouseTab.addonBrowse = true
        _G.C_AuctionHouse.SendBrowseQuery({})
        GC.AuctionHouseTab.addonBrowse = false
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())

        otherAddonSearch()
        playerSearch("ore")
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())

        otherAddonSearch()
        GC.AuctionHouseTab.OnAuctionHouseClosed()
        _G.C_AuctionHouse.RequestMoreBrowseResults()
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- A post-hook is all there is on the frame's method, so it runs after the query has gone out --
      -- and also when the method returned without sending one, as it does until the sort types have
      -- loaded. Neither the player's own no-op nor another addon's query may be read as the other.
      it("does not take a frame call that sent nothing for the player's search", function()
        ah.sortTypesLoaded = false
        playerSearch("ore")
        assert.equal(0, sent)
        assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())

        otherAddonSearch()
        runDeferred() -- the next frame
        playerSearch("ore") -- sends nothing still
        assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- Their query replaced the player's results: what Auto waited for is gone from the list.
      it("replaces the player's list, and Auto stops waiting for a click on it", function()
        playerSearch("ore")
        otherAddonSearch()
        assert.is_false(GC.AuctionHouseTab.PlayerOwnsBrowseList())
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      it("is ended by a query of ours, by SCAN or AUTO's carry-on, and by the auction house closing", function()
        otherAddonSearch()
        GC.AuctionHouseTab.addonBrowse = true
        _G.C_AuctionHouse.SendBrowseQuery({})
        GC.AuctionHouseTab.addonBrowse = false
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())

        otherAddonSearch()
        GC.AuctionHouseTab.ReleaseBrowseList()
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())

        otherAddonSearch()
        GC.AuctionHouseTab.OnAuctionHouseClosed()
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- Their scan pages through the one list whichever pane is up, our dock's included.
      it("holds whichever pane is up", function()
        otherAddonSearch()
        dockPanel():Show()
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
        ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
        assert.is_true(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)

      -- Every detector fails open the old way: with no frame method to hook, a query that was not
      -- ours is still the player's and holds Auto until a click.
      it("is the player's search, as before, where the frame's method cannot be hooked", function()
        _G.C_AuctionHouse = {
          SendBrowseQuery = function() sent = sent + 1 end,
          SearchForFavorites = function() end,
          RequestMoreBrowseResults = function() end,
          HasFullBrowseResults = function() return full end,
        }
        ah.SendBrowseQueryInternal = nil
        helper.loadModule("UI/AuctionHouseTab.lua", GC)
        GC.AuctionHouseTab.Install()
        ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.CommoditiesSell)
        ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)

        otherAddonSearch()
        assert.is_true(GC.AuctionHouseTab.PlayerOwnsBrowseList())
        assert.is_false(GC.AuctionHouseTab.AnotherAddonOwnsBrowseList())
      end)
    end)
  end)

  -- Owner 2026-10-26: beside the floating window the Buy pane's list changed by itself every few
  -- seconds. Blizzard's list redraws on every browse answer, whoever asked, and every keys batch and
  -- browse query of ours answers there; a veil over it says whose searches those are, and the
  -- player's own browse takes the list back.
  describe("the veil over the Buy list", function()
    local results
    local function label()
      local fs = { points = {} }
      function fs:SetPoint(...) self.points[#self.points + 1] = { ... } end
      function fs:ClearAllPoints() self.points = {} end
      function fs:SetText(t) self.text = t end
      function fs:GetHeight() return 14 end
      function fs.SetWidth() end
      function fs.SetJustifyH() end
      function fs.SetTextColor() end
      function fs.SetWordWrap() end
      return fs
    end
    local function veilFrame()
      for _, w in ipairs(created) do
        if w.parent == results then return w end
      end
      return nil
    end
    before_each(function()
      _G.C_AuctionHouse = { SendBrowseQuery = function() end, SearchForFavorites = function() end }
      GC.Sniper._OnPlayerBrowse = function() end
      GC.L = setmetatable({}, { __index = function(_, key) return key end })
      GC.Theme = {
        color = { bg = { 0, 0, 0 }, border = { 1, 1, 1, 0.1 }, gold = { 1, 0.8, 0.3 }, fgMuted = { 0.8, 0.8, 0.8 } },
        Card = function(parent)
          local w = _G.CreateFrame("Frame", nil, parent)
          function w:SetAllPoints(target) self.over = target end
          function w:SetFrameLevel(n) self.level = n end
          function w:EnableMouse(on) self.mouse = on end
          function w:EnableMouseWheel(on) self.wheel = on end
          return w
        end,
        Label = label,
      }
      results = { GetFrameLevel = function() return 3 end }
      ah.BrowseResultsFrame = results
      ah.SearchBar = { StartFavoritesSearch = function() _G.C_AuctionHouse.SearchForFavorites({}) end }
      ah.SetBrowseSortOrder = function() end
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.shown = true
    end)
    after_each(function() _G.C_AuctionHouse = nil end)

    it("is not up before GoldCap has searched", function()
      assert.is_false(GC.AuctionHouseTab._VeilShown())
    end)

    it("covers the list, above its rows, taking the pointer and the wheel, once a keys batch goes out", function()
      GC.AuctionHouseTab.NoteAddonBrowse()

      assert.is_true(GC.AuctionHouseTab._VeilShown())
      local v = veilFrame()
      assert.equal(results, v.over)
      assert.is_true(v.level > 3)
      assert.is_true(v.mouse)
      assert.is_true(v.wheel)
      assert.equal("GoldCap is checking prices here", v.title.text)
      assert.is_truthy(v.body.text:find("click the star", 1, true))
    end)

    it("goes up for a browse query of ours, and the player's own search takes it down", function()
      GC.AuctionHouseTab.addonBrowse = true
      _G.C_AuctionHouse.SendBrowseQuery({})
      assert.is_true(GC.AuctionHouseTab._VeilShown())

      _G.C_AuctionHouse.SendBrowseQuery({ searchString = "ore" })
      assert.is_false(GC.AuctionHouseTab._VeilShown())
    end)

    it("is taken down by the player's Favorites search and by the auction house closing", function()
      GC.AuctionHouseTab.NoteAddonBrowse()
      ah.SearchBar:StartFavoritesSearch()
      assert.is_false(GC.AuctionHouseTab._VeilShown())

      GC.AuctionHouseTab.NoteAddonBrowse()
      GC.AuctionHouseTab.OnAuctionHouseClosed()
      assert.is_false(GC.AuctionHouseTab._VeilShown())
    end)

    it("is up only while the GoldCap window shows, and back when it opens over a list still ours", function()
      GC.AuctionHouseTab.NoteAddonBrowse()
      assert.is_true(GC.AuctionHouseTab._VeilShown())
      GC.Sniper.shown = false
      GC.AuctionHouseTab.OnWindowHidden()
      assert.is_false(GC.AuctionHouseTab._VeilShown())
      GC.AuctionHouseTab.NoteAddonBrowse()
      assert.is_false(GC.AuctionHouseTab._VeilShown())
      GC.Sniper.shown = true
      GC.AuctionHouseTab.OnWindowShown()
      assert.is_true(GC.AuctionHouseTab._VeilShown())
      -- The player's own search meanwhile gave the list back: opening the window brings no veil.
      ah.SearchBar:StartFavoritesSearch()
      GC.Sniper.shown = false
      GC.AuctionHouseTab.OnWindowHidden()
      GC.Sniper.shown = true
      GC.AuctionHouseTab.OnWindowShown()
      assert.is_false(GC.AuctionHouseTab._VeilShown())
    end)

    it("builds once however many searches go out", function()
      GC.AuctionHouseTab.NoteAddonBrowse()
      GC.AuctionHouseTab.NoteAddonBrowse()
      local count = 0
      for _, w in ipairs(created) do
        if w.parent == results then count = count + 1 end
      end
      assert.equal(1, count)
    end)
  end)

  describe("PlayerIsBusy", function()
    -- Also the "nothing has been selected yet" case for PlayerIsUsingAnotherTab: an auction
    -- house that has chosen nothing has no display mode either, and reading THAT as "the player
    -- is busy" would silence the sniper for a whole session.
    it("is false when none of the five are true", function()
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    it("is true while posting", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemSell)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    it("is true while buying", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.ItemBuy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    it("is true while searching", function()
      GC.AuctionHouseTab.NoteSearchFocus(true)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    it("is true while browsing Blizzard's own Buy pane with our window closed", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      assert.is_true(GC.AuctionHouseTab.PlayerIsBusy())
    end)

    -- The default visit: the auction house opens on Buy and the window opens floating with it.
    -- Every background sender reads this predicate, so a true here is the whole addon idle.
    it("is false on Blizzard's Buy pane while the GoldCap window is shown floating", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.shown = true
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy(clock))
    end)

    it("stays false as time passes with the window up over the Buy pane", function()
      GC.AuctionHouseTab.Install()
      ah:SetDisplayMode(_G.AuctionHouseFrameDisplayMode.Buy)
      GC.Sniper.shown = true
      for _ = 1, 3 do
        clock = clock + 60
        assert.is_false(GC.AuctionHouseTab.PlayerIsBusy(clock))
      end
    end)

    it("is false while the window is docked in our own tab", function()
      GC.AuctionHouseTab.Install()
      local tab = tabButton()
      tab.scripts.OnClick(tab)
      assert.is_true(GC.Sniper.IsWindowShown())
      assert.is_false(GC.AuctionHouseTab.PlayerIsBusy(clock))
    end)
  end)

  -- The window-side wiring this module depends on, in the repo's source-text style: docking
  -- must neutralize geometry persistence (a docked frame's anchors are the host's, and saving
  -- them would corrupt the floating geometry), and the window's OnHide must hand off here.
  it("[wiring] the window skips geometry persistence while docked and hands OnHide to this module", function()
    local f = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = f:read("*a")
    f:close()
    assert.is_truthy(text:find("goldcapDockHost", 1, true))
    assert.is_truthy(text:find("GC.AuctionHouseTab.OnWindowHidden", 1, true))
    assert.is_truthy(text:find("function GC.Sniper.SetDocked", 1, true))
  end)

  -- installSearchHooks' own focus hooks are the only place NoteSearchFocus can be called from
  -- (there's no other trigger for "the player's search box gained/lost focus" in the addon).
  it("[wiring] the search box focus hooks in SniperFrame.lua record focus here", function()
    local f = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = f:read("*a")
    f:close()
    assert.is_truthy(text:find("pcall(GC.AuctionHouseTab.NoteSearchFocus, true)", 1, true))
    assert.is_truthy(text:find("pcall(GC.AuctionHouseTab.NoteSearchFocus, false)", 1, true))
  end)

  -- The Companion used to be offered here, once, on the first click of the tab. The welcome
  -- window (UI/WelcomeFrame.lua) owns that now, on the auction house visit itself, so the tab
  -- opens nothing but GoldCap.
  it("opens no Companion dialog of its own when the tab is clicked", function()
    GC.db = {}
    GC.Data = { OriginState = function() return "none" end }
    local shows = 0
    GC.CompanionUI = { Show = function() shows = shows + 1 end }
    GC.AuctionHouseTab.Install()
    local tab = tabButton()
    tab.scripts.OnClick(tab)
    assert.equal(0, shows)
    assert.is_nil(GC.db.companionIntroShown)
  end)

end)
