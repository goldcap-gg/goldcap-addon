local helper = require("spec.spec_helper")

-- UI/ImportDialog.lua is a router before it is a dialog: a list -- a `GCR1;` buy run, a TSM string
-- or an Auctionator list -- goes to UI/BuyLists.lua (and Core/AppRuns.lua), a GCS1 string to the
-- price parser. The list parsers are the real ones; only the widgets and the price parser are
-- faked, since what is under test is which one gets the text and what happens to the BUY tab
-- afterwards.
describe("ImportDialog", function()
  local GC, frames, pricesParsed, selectedRun, refreshed

  local function region(kind)
    local f = { kind = kind, shown = false, scripts = {}, textValue = "" }
    function f:SetPoint() end
    function f:ClearAllPoints() end
    function f:SetJustifyH() end
    function f:SetWordWrap() end
    function f:SetSize() end
    function f:SetWidth(w) self.width = w end
    function f:SetShown(v) self.shown = v and true or false end
    function f:GetFontString() return { GetStringWidth = function() return 180 end, SetText = function() end } end
    function f:SetHeight() end
    function f:SetMovable() end
    function f:EnableMouse() end
    function f:RegisterForDrag() end
    function f:SetMultiLine() end
    function f:SetFontObject() end
    function f:SetAutoFocus() end
    function f:SetFocus() end
    function f:SetScrollChild(child) self.child = child end
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetText(t) self.textValue = t end
    function f:GetText() return self.textValue end
    function f:CreateFontString() return region("FontString") end
    function f:CreateTexture() return region("Texture") end
    f.TitleText = { SetText = function() end }
    return f
  end

  -- The Import button is a local inside createDialog and is not published on the frame, so it is
  -- found the way a player finds it: the button carrying that label.
  local function importButton()
    for _, f in ipairs(frames) do
      if f.kind == "Button" and f:GetText() == "Import" then return f end
    end
    error("no Import button was built")
  end

  local function perGroupButton()
    for _, f in ipairs(frames) do
      if f.kind == "Button" and f:GetText() == "One list per subgroup" then return f end
    end
    error("no per-subgroup button was built")
  end

  local function paste(text)
    GC.UI.ShowImportDialog()
    local dialog = _G.GoldCapImportDialog
    dialog.edit:SetText(text)
    importButton().scripts.OnClick()
    return dialog
  end

  -- The BUY tab's Import: the same box, opened for lists.
  local function pasteLists(text)
    GC.UI.ShowImportDialog({ lists = true })
    local dialog = _G.GoldCapImportDialog
    dialog.edit:SetText(text)
    importButton().scripts.OnClick()
    return dialog
  end

  before_each(function()
    frames, pricesParsed, selectedRun, refreshed = {}, nil, nil, false
    _G.CreateFrame = function(kind, name, _, _)
      local f = region(kind)
      frames[#frames + 1] = f
      if name and name ~= "" then _G[name] = f end -- real WoW auto-publishes named frames
      return f
    end
    _G.UIParent = {}
    _G.ChatFontNormal = {}

    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ListStrings.lua", GC)
    helper.loadModule("Core/AppRuns.lua", GC)
    GC.db = { runs = {} }
    GC.Print = function() end
    -- The GCS1 half of the router, stubbed: all this spec asks of it is whether it was handed
    -- text that was never its to read.
    GC.ImportString = { Parse = function(text) pricesParsed = text; return nil, "bad_header" end }
    GC.Data = { DescribeImportError = function(err) return tostring(err) end }
    GC.Buy = {
      SelectRun = function(code) selectedRun = code end,
      RefreshIfShown = function() refreshed = true end,
    }
    helper.loadModule("UI/Theme.lua", GC)
    helper.loadModule("UI/ImportDialog.lua", GC)
    helper.loadModule("UI/BuyLists.lua", GC)
  end)

  after_each(function()
    _G.CreateFrame, _G.UIParent, _G.ChatFontNormal = nil, nil, nil
    _G.GoldCapImportDialog, _G.C_Item, _G.C_Container = nil, nil, nil
  end)

  it("imports a run string", function()
    local dialog = pasteLists("GCR1;myrun;Flask%20run;5=210,6=4=v")
    assert.is_nil(pricesParsed)
    local run = GC.AppRuns.Get("myrun")
    assert.is_not_nil(run)
    assert.equal("Flask run", run.name)
    assert.is_false(dialog.shown)
  end)

  -- Core/AppRuns.lua's own parser strips whitespace before it reads anything, so a pasted string
  -- with a space in front is a perfectly good run -- but an anchored `^GCR1;` never saw it, and
  -- the GCS1 parser answered "not a GoldCap import string" about a run it was never asked to read.
  it("imports a run string pasted with leading whitespace", function()
    pasteLists("  GCR1;spaced;;5=210")
    assert.is_nil(pricesParsed)
    assert.is_not_nil(GC.AppRuns.Get("spaced"))
  end)

  -- The BUY tab picks its run in Show(), so a run pasted while the tab was already on screen sat
  -- in the list unseen until the player left it and came back -- which reads as an import that
  -- did nothing at all.
  it("puts the imported run on the BUY tab at once", function()
    pasteLists("GCR1;myrun;;5=210")
    assert.equal("myrun", selectedRun)
    assert.is_true(refreshed)
  end)

  it("leaves anything that is not a run string to the price parser", function()
    local dialog = paste("GCS1;something else")
    assert.equal("GCS1;something else", pricesParsed)
    assert.is_nil(next(GC.db.runs))
    -- The failure is reported in the dialog rather than closing it over the player's text.
    assert.is_true(dialog.shown)
    assert.is_truthy(dialog.status:GetText():find("Import failed:", 1, true))
  end)

  -- The price box is for prices: a broken price paste that reads as a TSM item string, or a run
  -- string pasted into it, must not quietly become a BUY list. The lists come from the BUY tab's Import.
  it("never makes a list from a paste into the price box", function()
    GC.BuyLists.ImportText = function() error("ImportText must not be called from the price box") end
    local dialog = paste("group:Cloth,i:2589,i:2592")
    assert.equal("group:Cloth,i:2589,i:2592", pricesParsed)
    assert.is_nil(selectedRun)
    assert.is_nil(next(GC.db.runs))
    assert.is_true(dialog.shown)
    assert.is_truthy(dialog.status:GetText():find("Import failed:", 1, true))
    paste("GCR1;myrun;;5=210")
    assert.is_nil(GC.AppRuns.Get("myrun"))
  end)

  it("says so when the run string itself is malformed, and keeps the dialog open", function()
    local dialog = pasteLists("GCR1;myrun;;")
    assert.is_nil(pricesParsed)
    assert.is_nil(GC.AppRuns.Get("myrun"))
    assert.is_nil(selectedRun)
    assert.is_true(dialog.shown)
    assert.is_truthy(dialog.status:GetText():find("the run string is not valid", 1, true))
  end)

  -- BUY 2.0: the BUY tab's Import opens this box for lists, and a TSM or Auctionator list becomes a
  -- list made in the game.
  describe("for the BUY tab's lists", function()
    local printed

    local function pasteList(text, into)
      GC.UI.ShowImportDialog({ lists = true, into = into })
      local dialog = _G.GoldCapImportDialog
      dialog.edit:SetText(text)
      importButton().scripts.OnClick()
      return dialog
    end

    before_each(function()
      printed = {}
      GC.Print = function(line) printed[#printed + 1] = line end
      _G.C_Item = {
        GetItemInfoInstant = function(what) return type(what) == "number" and what < 900000 and what or nil end,
        GetItemInfo = function(id) return ({ [2589] = "Linen Cloth", [2592] = "Wool Cloth" })[id] end,
      }
    end)

    it("makes a list from a TSM string and shows it", function()
      local dialog = pasteList("group:Cloth,i:2589,i:2592")
      local run = GC.AppRuns.Get(selectedRun)
      assert.equal("game", run.origin)
      assert.equal("Cloth", GC.AppRuns.Label(run))
      assert.same({ 2589, 2592 }, { run.lines[1].i, run.lines[2].i })
      assert.is_nil(pricesParsed)
      assert.is_false(dialog.shown)
      assert.same({ "Imported Cloth with 2 items." }, printed)
    end)

    -- The client resolves almost no typed names itself (the BUY 2.0 probe), so the names GoldCap
    -- already knows are asked first: here, a line of a stored list and an item in the bags.
    it("makes a list from an Auctionator list by the names GoldCap knows, and names the rest", function()
      GC.db.runs.old = { code = "old", origin = "app", updatedAt = 1, lines = { { i = 2589, q = 1 } } }
      _G.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
        GetContainerItemInfo = function() return { itemID = 2592 } end,
      }
      local dialog = pasteList('Cloth^"Linen Cloth";;;;;;;;;;;#;;20^"wool cloth";;;;;;;;;;;#;;5^"Mystery Ore"')
      local run = GC.AppRuns.Get(selectedRun)
      assert.same({ { 2589, 20 }, { 2592, 5 } }, { { run.lines[1].i, run.lines[1].q }, { run.lines[2].i, run.lines[2].q } })
      -- What was left out stays on screen, in words, until the player has read it.
      assert.is_true(dialog.shown)
      assert.equal("The game could not tell which items these are: Mystery Ore. Shift-click them into the item box"
        .. " instead.", dialog.status:GetText())
      assert.equal("", dialog.edit:GetText())
    end)

    it("imports nothing, and says so, when no name could be placed", function()
      local dialog = pasteList('Cloth^"Mystery Ore"')
      assert.is_nil(selectedRun)
      assert.is_true(dialog.shown)
      assert.is_truthy(dialog.status:GetText():find("Mystery Ore", 1, true))
      assert.is_nil(next(GC.db.runs))
    end)

    it("adds to the list it was opened for, a run string's lines too", function()
      local run = GC.AppRuns.NewList()
      GC.AppRuns.AddLine(run.code, 2589, 1)
      pasteList("i:2589,i:2592", run.code)
      assert.same({ { 2589, 2 }, { 2592, 1 } }, { { run.lines[1].i, run.lines[1].q }, { run.lines[2].i, run.lines[2].q } })
      assert.same({ "Added 2 items to List 1." }, printed)
      pasteList("GCR1;abcd2345;Site;2592=4", run.code)
      assert.equal(5, run.lines[2].q)
      assert.is_nil(GC.AppRuns.Get("abcd2345"))
    end)

    it("says what the box takes when a paste is not a list, and parses no prices", function()
      local dialog = pasteList("hello there")
      assert.is_nil(pricesParsed)
      assert.is_true(dialog.shown)
      assert.is_truthy(dialog.status:GetText():find("Paste a list from goldcap.gg, TSM or Auctionator.", 1, true))
      dialog = pasteList("abcdefghijklmnopqrstuvwxyzABCDEF0123(())xyz")
      assert.is_truthy(dialog.status:GetText():find("goldcap.gg/list", 1, true))
    end)

    it("still imports prices pasted into the list box", function()
      pasteList("GCS1;something")
      assert.equal("GCS1;something", pricesParsed)
    end)

    it("refuses an id the client does not know", function()
      local dialog = pasteList("i:999999")
      assert.is_nil(selectedRun)
      assert.is_truthy(dialog.status:GetText():find("i:999999", 1, true))
    end)
  end)
  local function statusLines()
    local printed = {}
    GC.Print = function(line) printed[#printed + 1] = line end
    GC.slashHandlers.status()
    return printed
  end

  local function lineWith(printed, text)
    for _, line in ipairs(printed) do
      if line:find(text, 1, true) then return line end
    end
    return nil
  end

  -- The memory figure is measured when asked (RegionPayloadMemoryKB): GetStatus never carries it
  -- until something has, so the status line has to ask for it itself.
  it("says what the whole-market payload carries on /goldcap status", function()
    GC.Data.AppDataError = function() return nil end
    GC.Data.GetStatus = function()
      return { region = "eu", bundledCount = 0,
        payload = { items = 9439, facts = 5494, refs = 25000, ts = time() - 7200 } }
    end
    GC.Data.RegionPayloadMemoryKB = function() return 4096 end
    GC.Data.RegionPayloadStatus = function() return nil end
    assert.equal("whole-market data: 9439 commodities, 5494 with sale facts, 25000 realm items (2h old, 4096 KB)",
      lineWith(statusLines(), "whole-market data:"))
  end)

  it("says nothing about a payload that is not there", function()
    GC.Data.AppDataError = function() return nil end
    GC.Data.GetStatus = function() return { region = "eu", bundledCount = 0 } end
    GC.Data.RegionPayloadStatus = function() return nil end
    local printed = statusLines()
    assert.is_nil(lineWith(printed, "whole-market data"))
  end)

  -- A payload the Companion wrote and this load could not use: the one place that says why.
  describe("a whole-market payload that is not in use", function()
    local function reasonLine(status)
      GC.Data.AppDataError = function() return nil end
      GC.Data.GetStatus = function() return { region = "eu", bundledCount = 0 } end
      GC.Data.RegionPayloadStatus = function() return status end
      return lineWith(statusLines(), "whole-market data not in use:")
    end

    it("says it is older than the prices imported, and how old", function()
      assert.equal("whole-market data not in use: it is 5h old, and the prices you imported are newer",
        reasonLine({ reason = "older_than_import", ts = time() - 5 * 3600 }))
    end)

    it("says it is for another region", function()
      assert.equal("whole-market data not in use: it is for another region than the prices loaded",
        reasonLine({ reason = "other_region", ts = time() - 600 }))
    end)

    -- A refused date can be 0, far ahead of the clock, or a digit run tonumber reads as inf: none
    -- of it is formatted as an age.
    it("points at the clock for a date that cannot be right, whatever the date", function()
      for _, ts in ipairs({ 0, time() + 86400 * 365, math.huge }) do
        assert.equal("whole-market data not in use: its date cannot be right. Check this computer's clock",
          reasonLine({ reason = "bad_ts", ts = ts }))
      end
    end)

    it("says it was set aside this session, and how to get it back", function()
      assert.equal("whole-market data not in use: it was set aside when other prices were loaded this session"
        .. ". /reload to use it again", reasonLine({ reason = "set_aside", ts = time() - 600 }))
    end)

    -- Final review M6: the manual import's sentences answer a player who pasted something ("that
    -- does not look like a GoldCap import string"). Nobody pasted this; the Companion wrote it.
    it("gives each parser refusal a sentence of its own, not the manual import's", function()
      GC.Data.DescribeImportError = function(reason) return "import sentence for " .. reason end
      local expected = {
        -- The addon reads the Companion's file only at load: after the next sync, only a /reload
        -- brings the new one in (final re-review N1).
        empty = "the Companion wrote an empty copy. Let it sync, then /reload",
        no_items = "the Companion wrote it with no prices. Let it sync, then /reload",
        bad_header = "it is in a format this build of GoldCap cannot read. Update the addon",
        bad_region = "it is for a region this build of GoldCap does not know. Update the addon",
        too_long = "it is larger than this build of GoldCap can read. Update the addon",
      }
      for reason, sentence in pairs(expected) do
        assert.equal("whole-market data not in use: " .. sentence, reasonLine({ reason = reason }))
      end
    end)

    it("names a refusal it has no sentence for", function()
      assert.equal("whole-market data not in use: it could not be read (bad_tail)",
        reasonLine({ reason = "bad_tail" }))
    end)

    it("clamps an age it cannot trust rather than printing a negative or endless one", function()
      assert.equal("whole-market data not in use: it is <1h old, and the prices you imported are newer",
        reasonLine({ reason = "older_than_import", ts = math.huge }))
    end)
  end)

  -- Final review I2: no Forever import string exists yet, so anything a Forever player pastes
  -- is retail -- and would feed the tooltip, Deals and Sell with another client's prices.
  describe("in WoW: Forever", function()
    before_each(function()
      helper.loadModule("Core/Game.lua", GC)
      GC.Data.SetImported = function() error("SetImported must not be called") end
    end)

    after_each(function()
      _G.GetBuildInfo = nil
    end)

    it("refuses a pasted price string; nothing is parsed or written", function()
      _G.GetBuildInfo = function() return "1.60.1", "69977", "Sep 23 2026", 16001 end
      GC.ImportString.Parse = function() error("Parse must not be called") end
      local dialog = paste("GCS1;something else")
      assert.is_true(dialog.shown)
      assert.is_truthy(dialog.status:GetText():find(
        "On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string.", 1, true))
    end)

    it("still imports buy runs -- a different grammar, not a price string", function()
      _G.GetBuildInfo = function() return "1.60.1", "69977", "Sep 23 2026", 16001 end
      pasteLists("GCR1;myrun;;5=210")
      assert.is_not_nil(GC.AppRuns.Get("myrun"))
    end)
  end)

  it("still tries to parse a pasted price string on retail (unblocked)", function()
    _G.GetBuildInfo = function() return "12.1.0", "69933", "Sep 23 2026", 120100 end
    helper.loadModule("Core/Game.lua", GC)
    local dialog = paste("GCS1;something else")
    _G.GetBuildInfo = nil
    assert.equal("GCS1;something else", pricesParsed)
    assert.is_truthy(dialog.status:GetText():find("Import failed:", 1, true))
  end)

  describe("a TSM group with subgroups", function()
    local printed
    before_each(function()
      printed = {}
      GC.Print = function(line) printed[#printed + 1] = line end
      _G.C_Item = {
        GetItemInfoInstant = function(what) return type(what) == "number" and what < 900000 and what or nil end,
        GetItemInfo = function() return nil end,
      }
    end)

    it("offers one list per subgroup only for a new list from a TSM string with subgroups", function()
      GC.UI.ShowImportDialog({ lists = true })
      local d = _G.GoldCapImportDialog
      local function typed(text) d.edit:SetText(text); d.edit.scripts.OnTextChanged(d.edit, true) end
      typed("group:R`A,i:1,group:R`B,i:2"); assert.is_true(perGroupButton().shown)
      typed("group:R`A,i:1,i:2"); assert.is_false(perGroupButton().shown)
      typed('L^"A"'); assert.is_false(perGroupButton().shown)
      GC.UI.ShowImportDialog({ lists = true, into = "game-1" }); typed("group:R`A,i:1,group:R`B,i:2"); assert.is_false(perGroupButton().shown)
      GC.UI.ShowImportDialog(); typed("group:R`A,i:1,group:R`B,i:2"); assert.is_false(perGroupButton().shown)
    end)

    it("makes one list per subgroup named Root: Sub, while Import makes one list named after the root", function()
      local text = "group:R`A,i:1,group:R`B,i:2"
      GC.UI.ShowImportDialog({ lists = true })
      local d = _G.GoldCapImportDialog
      d.edit:SetText(text); d.edit.scripts.OnTextChanged(d.edit, true)
      perGroupButton().scripts.OnClick()
      assert.same({ "Imported R: A with 1 items.", "Imported R: B with 1 items." }, printed)
      assert.is_false(d.shown)
      printed = {}
      d.edit:SetText(text)
      importButton().scripts.OnClick()
      assert.same({ "Imported R with 2 items." }, printed)
    end)

    it("sizes the button to its label, in every language", function()
      GC.UI.ShowImportDialog({ lists = true })
      assert.is_true(perGroupButton().width >= 204)
    end)

    -- WoW: Forever (GC.Buy._KeepsVersions, UI/BuyFrame_Camelot.lua): a group of suffixed greens
    -- imports as lines that buy those suffixes, and two suffixes of one item in two subgroups are
    -- two lists, so the box offers them; on retail the same paste is the item, as before.
    it("keeps the suffixes a TSM group names where the BUY tab keeps versions, and offers their subgroups", function()
      local text = "group:Greens`Shields,i:10164::1:12753,group:Greens`Swords,i:10164::1:12722,i:2140::1:12728"
      GC.UI.ShowImportDialog({ lists = true })
      local d = _G.GoldCapImportDialog
      local function typed(t) d.edit:SetText(t); d.edit.scripts.OnTextChanged(d.edit, true) end
      typed(text); assert.is_false(perGroupButton().shown)
      GC.Buy._KeepsVersions = function() return true end
      typed(text); assert.is_true(perGroupButton().shown)
      perGroupButton().scripts.OnClick()
      assert.same({ "Imported Greens: Shields with 1 items.", "Imported Greens: Swords with 2 items." }, printed)
      local shields, swords = GC.AppRuns.Get("game-1"), GC.AppRuns.Get("game-2")
      assert.same({ i = 10164, q = 1, ver = "12753" }, { i = shields.lines[1].i, q = shields.lines[1].q, ver = shields.lines[1].ver })
      assert.same({ "12722", "12728" }, { swords.lines[1].ver, swords.lines[2].ver })
      -- Import makes the one list, with both suffixes on the item's one line.
      d.edit:SetText(text)
      importButton().scripts.OnClick()
      local greens = GC.AppRuns.Get("game-3")
      assert.equal("Greens", greens.name)
      assert.same({ 10164, "12722,12753" }, { greens.lines[1].i, greens.lines[1].ver })
      GC.Buy._KeepsVersions = nil
      -- Retail: the item, any version.
      d.edit:SetText(text)
      importButton().scripts.OnClick()
      local plain = GC.AppRuns.Get("game-4")
      assert.same({ 10164, 2140 }, { plain.lines[1].i, plain.lines[2].i })
      assert.is_nil(plain.lines[1].ver)
      assert.is_nil(plain.lines[2].ver)
    end)
  end)

  -- The way from TSM (UI/TsmMoveDialog.lua): for a new list, while TSM is loaded.
  describe("Move from TSM", function()
    local tsmLoaded, opened
    local function fromTsm() return _G.GoldCapImportDialog.fromTsm end

    before_each(function()
      tsmLoaded, opened = true, 0
      GC.TsmMove = { Available = function() return tsmLoaded end }
      GC.TsmMoveUI = { Open = function() opened = opened + 1 end }
    end)

    it("is offered for a new list while TSM is loaded, and nowhere else", function()
      GC.UI.ShowImportDialog({ lists = true })
      assert.is_true(fromTsm().shown)
      assert.equal("Move from TSM", fromTsm():GetText())
      assert.is_true(fromTsm().width >= 120)
      GC.UI.ShowImportDialog({ lists = true, into = "game-1" })
      assert.is_false(fromTsm().shown)
      GC.UI.ShowImportDialog()
      assert.is_false(fromTsm().shown)
      tsmLoaded = false
      GC.UI.ShowImportDialog({ lists = true })
      assert.is_false(fromTsm().shown)
    end)

    it("swaps the paste box for the TSM window", function()
      GC.UI.ShowImportDialog({ lists = true })
      fromTsm().scripts.OnClick()
      assert.is_false(_G.GoldCapImportDialog.shown)
      assert.equal(1, opened)
    end)
  end)
end)
