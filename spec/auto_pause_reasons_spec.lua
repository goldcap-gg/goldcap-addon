local helper = require("spec.spec_helper")

-- In game 2026-09-23 the owner could not tell why AUTO did nothing: `/gc board` printed
-- `auto: state=PAUSED reasons=[mail,buy]` while the button said little more than "AUTO". The
-- button now names what holds it in plain words, its tooltip says what to do about it, and a
-- mailbox the auction house has already closed no longer holds it for the whole visit.
describe("Auto says why it is not scanning", function()
  local function upvalue(fn, wanted)
    for i = 1, math.huge do
      local name, value = debug.getupvalue(fn, i)
      if not name then break end
      if name == wanted then return value end
    end
    error("missing upvalue " .. wanted)
  end

  local function loadSniper()
    _G.GetTime = function() return 100 end
    _G.C_Timer = { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.Item = { CreateFromItemID = function() return { ContinueOnItemLoad = function() end } end }
    local GC = {
      Theme = { ROW_H = 20, RAIL_W = 76, pad = { m = 8, s = 4, xs = 2 }, tier = { WATCH = { 1, 1, 1 } },
        color = { fg = { 0.92, 0.91, 0.89 }, fgMuted = { 0.72, 0.71, 0.69 }, fgDim = { 0.55, 0.54, 0.52 },
          red = { 0.9, 0.28, 0.3 }, green = { 0.25, 0.85, 0.25 }, gold = { 0.83, 0.64, 0.22 } } },
      Data = { GetItemValue = function() return nil end },
      db = { settings = { sniper = {} } },
    }
    helper.loadModule("Core/AutoScan.lua", GC) -- the real machine
    helper.loadModule("Core/BookPass.lua", GC)
    helper.loadModule("Core/DrillQueue.lua", GC)
    helper.loadModule("Core/KeyPoll.lua", GC)
    helper.loadModule("UI/SniperFrame.lua", GC)
    local feedAuto = upvalue(GC.Sniper.OnMailShow, "feedAuto")
    local autoScan = upvalue(feedAuto, "autoScan")
    local autoButtonText = upvalue(upvalue(feedAuto, "refreshAutoButton"), "autoButtonText")
    return GC, feedAuto, autoScan, autoButtonText
  end

  after_each(function()
    _G.GetTime, _G.C_Timer, _G.Item, _G.C_PlayerInteractionManager, _G.Enum = nil, nil, nil, nil, nil
  end)

  it("names the pause on the button in plain words", function()
    local _, _, _, autoButtonText = loadSniper()
    assert.equal("AUTO · PAUSED: MAILBOX OPEN", autoButtonText("PAUSED", { mail = true }))
    assert.equal("AUTO · PAUSED: BUY TAB", autoButtonText("PAUSED", { buy = true }))
    assert.equal("AUTO · PAUSED: SELL TAB", autoButtonText("PAUSED", { sell = true }))
    -- Two at once: the button names the first, the tooltip names both.
    assert.equal("AUTO · PAUSED: MAILBOX OPEN", autoButtonText("PAUSED", { mail = true, buy = true }))
  end)

  -- Owner, 2026-11-23: with the auction house left open, Auto browsed on over a full list as old as
  -- the opening; a new one was asked for only on opening and on SCAN.
  -- Asked at the start of Auto's pass, it never came on the Items board, where the pass waits:
  -- "why does it not scan at 15 minutes, 19 have gone by" (owner, the same day). Auto's clock asks.
  describe("on WoW: Forever, the full list when one is due", function()
    local GC, feedAuto, autoScan, asked, due
    before_each(function()
      GC, feedAuto, autoScan = loadSniper()
      asked, due = {}, true
      GC.Game = { Passport = function() return {} end, IsForever = function() return true end }
      GC.ForeverScan = { Due = function() return due end,
        Request = function(reason) asked[#asked + 1] = reason; return "started" end }
      GC.AuctionHouseTab = { PlayerIsBusy = function() return false end }
    end)

    it("is asked for on Auto's clock, mid-pass too, and not again before it is due", function()
      feedAuto("toggleOn")
      autoScan:Tick(101)
      assert.equal("SCANNING", autoScan:State())
      GC.Sniper._AskFullListWhenDue()
      assert.same({ "auto" }, asked)
      due = false
      GC.Sniper._AskFullListWhenDue()
      assert.same({ "auto" }, asked)
    end)

    it("is asked for on the Items board, where Auto's pass waits", function()
      feedAuto("toggleOn")
      feedAuto("pause:items")
      assert.equal("PAUSED", autoScan:State())
      GC.Sniper._AskFullListWhenDue()
      assert.same({ "auto" }, asked)
    end)

    it("waits while Auto is off, waits on the player, or the player is busy", function()
      GC.Sniper._AskFullListWhenDue()
      feedAuto("toggleOn")
      feedAuto("pause:mail")
      GC.Sniper._AskFullListWhenDue()
      feedAuto("resume:mail")
      GC.AuctionHouseTab.PlayerIsBusy = function() return true end
      GC.Sniper._AskFullListWhenDue()
      assert.same({}, asked)
    end)

    -- Blackwater's list is the visit's, begun as the auction house opens whatever Auto does, and worth
    -- nothing cut short: with Auto off, or behind BUY, nothing asked for it again.
    it("at Blackwater is asked for with Auto off too, on every tab but SELL, while no answer is waited for", function()
      local ask = GC.Sniper._AskFullListWhenDue
      local function set(wanted, value)
        for i = 1, math.huge do
          local name = assert(debug.getupvalue(ask, i), "missing upvalue " .. wanted)
          if name == wanted then debug.setupvalue(ask, i, value) return end
        end
      end
      local quiet, pending
      GC.Sniper.IsPurchaseQuiet = function() return quiet end
      GC.Buy = { QuotePending = function() return pending end }
      local function shownIs(v) return { IsShown = function() return v end } end
      local cases = {
        -- Auto, the view, asked for; and what else is so
        { auto = false, view = "deals", asks = true }, { auto = false, view = "buy", asks = true },
        { auto = false, view = "sell", asks = false }, { auto = false, view = "sold", asks = true },
        { auto = true, view = "buy", pause = "buy", asks = true },
        { auto = true, view = "sell", pause = "sell", asks = false },
        { auto = false, view = "deals", home = true, asks = false }, { auto = true, view = "buy", pause = "buy", home = true, asks = false },
        { auto = false, view = "deals", hidden = true, asks = false },
        { auto = false, view = "deals", window = true, asks = false },
        { auto = false, view = "buy", quiet = true, asks = false }, { auto = false, view = "buy", pending = true, asks = false },
        -- BUY's next look-up waits for its turn: the player's purchase goes first. Off BUY nobody owes one.
        { auto = false, view = "buy", owed = 7, asks = false }, { auto = true, view = "buy", pause = "buy", owed = 7, asks = false },
        { auto = false, view = "deals", owed = 7, asks = true },
        -- An answer is out that a page of the scan would take for its own; or the list is somebody's search.
        { auto = false, view = "buy", naming = true, asks = false }, { auto = false, view = "deals", naming = true, asks = false },
        { auto = false, view = "buy", keys = true, asks = false }, { auto = false, view = "deals", owned = true, asks = false },
      }
      local c
      GC.Sniper._NamingBusy = function() return c.naming end
      GC.Sniper._KeysOutstanding = function() return c.keys end
      GC.Sniper._BrowseOwned = function() return c.owned end
      for i = 1, #cases do
        c = cases[i]
        asked, quiet, pending, GC.Buy._quoteOwed = {}, c.quiet, c.pending, c.owed
        GC.ForeverScan.AtBlackwater = function() return not c.home end
        set("frame", shownIs(not c.hidden))
        set("dialog", shownIs(c.window == true))
        set("view", c.view)
        feedAuto("toggleOff")
        if c.auto then feedAuto("toggleOn") feedAuto("pause:" .. c.pause) end
        ask()
        assert.same(c.asks and { "auto" } or {}, asked, i)
      end
    end)

    -- Owner, 2026-11-23: "I cannot tell it is not a plain scan but the full one, which matters".
    it("puts FULL SCAN on the chip while the full list is on, on the Items board too", function()
      local own, _, _, autoButtonText = loadSniper()
      local full = true
      own.Game = GC.Game
      own.ForeverScan = { FullListOn = function() return full end }
      assert.equal("AUTO · FULL SCAN", autoButtonText("SCANNING", {}))
      local text, held, working = autoButtonText("PAUSED", { items = true })
      assert.equal("AUTO · FULL SCAN", text)
      assert.is_false(held)
      assert.is_true(working)
      full = false
      assert.equal("AUTO · SCANNING", autoButtonText("SCANNING", {}))
      assert.equal("AUTO · PAUSED: MAILBOX OPEN", autoButtonText("PAUSED", { mail = true }))
    end)

    it("is not asked for on retail", function()
      GC.Game.IsForever = function() return false end
      feedAuto("toggleOn")
      GC.Sniper._AskFullListWhenDue()
      assert.same({}, asked)
    end)
  end)

  it("says in the tooltip what holds it and what the player can do, every reason", function()
    local GC, feedAuto = loadSniper()
    feedAuto("toggleOn")
    feedAuto("pause:mail")
    feedAuto("pause:buy")
    assert.same({
      GC.L["Paused while the mailbox is open. Close it and Auto carries on."],
      GC.L["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."],
    }, GC.Sniper._AutoHelp())
    feedAuto("toggleOff")
    assert.same({}, GC.Sniper._AutoHelp())
  end)

  -- The start the machine asks for can be withheld with no pause reason at all -- the player
  -- busy on the auction house's own panes, or their own search on its Buy list -- and the button
  -- used to read a bare "AUTO" through all of it.
  it("says when it is waiting for the player rather than paused", function()
    local GC, feedAuto, autoScan, autoButtonText = loadSniper()
    local busy = true
    GC.AuctionHouseTab = { PlayerIsBusy = function() return busy end }
    feedAuto("toggleOn")
    autoScan:Tick(101)
    assert.equal("WAITING", autoScan:State())
    assert.equal("AUTO · WAITING FOR YOU", autoButtonText(autoScan:State(), autoScan:PauseReasons()))
    assert.equal(GC.L["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."],
      GC.Sniper._AutoHelp()[1])

    busy = false
    GC.Sniper._BrowseOwned = function() return true end
    autoScan:Tick(200)
    assert.equal("AUTO · WAITING: YOUR AH SEARCH", autoButtonText(autoScan:State(), autoScan:PauseReasons()))
  end)

  -- Discord, 2026-12-03: Auctionator's autoscan read as the player's search, and Auto stood behind
  -- it until a click, long after the scan was over (UI/AuctionHouseTab.lua's
  -- AnotherAddonOwnsBrowseList). Another addon's search is named as such, and Auto carries on by
  -- itself once it is over.
  describe("while another addon searches the auction house", function()
    local GC, feedAuto, autoScan, autoButtonText, other, released
    before_each(function()
      GC, feedAuto, autoScan, autoButtonText = loadSniper()
      other, released = true, 0
      GC.AuctionHouseTab = {
        PlayerIsBusy = function() return false end,
        PlayerOwnsBrowseList = function() return false end,
        AnotherAddonOwnsBrowseList = function() return other end,
        ReleaseBrowseList = function() released = released + 1; other = false end,
      }
      feedAuto("toggleOn")
    end)

    it("names it on the button and says it carries on by itself", function()
      autoScan:Tick(101)
      assert.equal("WAITING", autoScan:State())
      assert.equal("other", GC.Sniper._autoHeld)
      assert.equal("AUTO · WAITING: ANOTHER ADDON", autoButtonText(autoScan:State(), autoScan:PauseReasons()))
      assert.equal(GC.L["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."],
        GC.Sniper._AutoHelp()[1])

      other = false
      autoScan:Tick(200)
      assert.is_nil(GC.Sniper._autoHeld)
    end)

    it("names it on the Items board too", function()
      feedAuto("pause:items")
      assert.equal("AUTO · WAITING: ANOTHER ADDON", (autoButtonText(autoScan:State(), autoScan:PauseReasons())))
    end)

    it("names the player's own search first when both are on the list", function()
      GC.AuctionHouseTab.PlayerOwnsBrowseList = function() return true end
      autoScan:Tick(101)
      assert.equal("browse", GC.Sniper._autoHeld)
    end)

    it("carries on at a click on AUTO, as it does past the player's own search", function()
      autoScan:Tick(101)
      assert.is_true(GC.Sniper._CarryOnPastPlayerSearch())
      assert.equal(1, released)
      assert.is_not.equal("OFF", autoScan:State())
    end)
  end)

  -- Owner 2026-10-26: "AUTO · PAUSED: ITEMS BOARD" in amber while the Items board kept searching,
  -- and the Buy list beside it changed every few seconds. On that board Auto's pass stands aside
  -- and the board's own poll does the asking, so the chip says Auto is at work, or what holds the
  -- poll, and its tooltip says what Auto does there.
  describe("on the Items board", function()
    local GC, feedAuto, autoScan, autoButtonText
    before_each(function()
      GC, feedAuto, autoScan, autoButtonText = loadSniper()
      GC.AuctionHouseTab = { PlayerIsBusy = function() return false end }
      feedAuto("toggleOn")
      feedAuto("pause:items")
    end)

    it("reads as Auto at work, with the live light, not as a pause", function()
      assert.equal("PAUSED", autoScan:State())
      local text, held, working = autoButtonText(autoScan:State(), autoScan:PauseReasons())
      assert.equal("AUTO · SCANNING", text)
      assert.is_false(held)
      assert.is_true(working)
      assert.same({ GC.L["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] },
        GC.Sniper._AutoHelp())
    end)

    it("says what holds the board's poll: the player's own search, or the player at work", function()
      GC.Sniper._BrowseOwned = function() return true end
      local text, held = autoButtonText(autoScan:State(), autoScan:PauseReasons())
      assert.equal("AUTO · WAITING: YOUR AH SEARCH", text)
      assert.is_true(held)
      assert.equal(GC.L["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."],
        GC.Sniper._AutoHelp()[1])

      GC.Sniper._BrowseOwned = function() return false end
      GC.AuctionHouseTab.PlayerIsBusy = function() return true end
      assert.equal("AUTO · WAITING FOR YOU", (autoButtonText(autoScan:State(), autoScan:PauseReasons())))
    end)

    it("names any other pause first, and reads a closed auction house as plain AUTO", function()
      feedAuto("pause:mail")
      assert.equal("AUTO · PAUSED: MAILBOX OPEN", (autoButtonText(autoScan:State(), autoScan:PauseReasons())))
      feedAuto("resume:mail")
      feedAuto("pause:buy")
      assert.equal("AUTO · PAUSED: BUY TAB", (autoButtonText(autoScan:State(), autoScan:PauseReasons())))
      feedAuto("resume:buy")
      feedAuto("ahClosed")
      assert.equal("AUTO", (autoButtonText(autoScan:State(), autoScan:PauseReasons())))
    end)
  end)

  -- Owner 2026-10-26: after one search on Blizzard's Buy list the chip read AUTO · WAITING: YOUR AH
  -- SEARCH, a click on it switched Auto off, the next one back on behind the same search, and
  -- nothing short of closing the auction house started it again. A click on that chip now carries
  -- on: the Buy list goes back to GoldCap, and Auto stays on.
  describe("a click on AUTO while it waits for the player's own search", function()
    local GC, feedAuto, autoScan, owned, released
    before_each(function()
      GC, feedAuto, autoScan = loadSniper()
      owned, released = true, 0
      GC.AuctionHouseTab = { PlayerIsBusy = function() return false end,
        ReleaseBrowseList = function() released = released + 1; owned = false end }
      GC.Sniper._BrowseOwned = function() return owned end
      feedAuto("toggleOn")
    end)

    it("gives the list back on Commodities, and Auto carries on", function()
      autoScan:Tick(101)
      assert.equal("WAITING", autoScan:State())
      assert.equal("browse", GC.Sniper._autoHeld)

      assert.is_true(GC.Sniper._CarryOnPastPlayerSearch())

      assert.equal(1, released)
      assert.is_not.equal("OFF", autoScan:State())
    end)

    it("gives the list back on the Items board", function()
      feedAuto("pause:items")
      assert.is_true(GC.Sniper._CarryOnPastPlayerSearch())
      assert.equal(1, released)
    end)

    it("leaves any other click a switch", function()
      owned = false
      feedAuto("pause:items")
      assert.is_false(GC.Sniper._CarryOnPastPlayerSearch())
      feedAuto("pause:mail")
      assert.is_false(GC.Sniper._CarryOnPastPlayerSearch())
      assert.equal(0, released)
    end)

    it("is what the click asks before switching Auto off, and switching it on takes the list too", function()
      local f = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
      local text = f:read("*a")
      f:close()
      local from = assert(text:find("local function onAutoToggleClick()", 1, true))
      local body = text:sub(from, assert(text:find('autoBtn:SetScript("OnClick", onAutoToggleClick)', from, true)))
      local on = assert(body:find('feedAuto("toggleOn")', 1, true))
      assert.is_truthy(body:sub(1, on):find("tab.ReleaseBrowseList()", 1, true))
      local carry = assert(body:find("elseif not GC.Sniper._CarryOnPastPlayerSearch() then", 1, true))
      assert.is_true(carry < assert(body:find('feedAuto("toggleOff")', 1, true)))
    end)
  end)

  -- Reported 2026-10-17: a player posted through Auctionator's Selling tab, came back to Deals
  -- in the floating window, and AUTO and SCAN did nothing until /reload. In game the same day
  -- the button read "AUTO · WAITING FOR YOU" over that tab, and clicking GoldCap's own tab left
  -- it "PAUSED: YOUR SEARCH". Auto stands down for another tab exactly as long as it is up, and
  -- says which.
  describe("another auction house tab", function()
    local GC, feedAuto, autoScan, autoButtonText, aside
    before_each(function()
      GC, feedAuto, autoScan, autoButtonText = loadSniper()
      aside = false
      GC.AuctionHouseTab = { PlayerIsAside = function() return aside end, PlayerIsBusy = function() return false end }
      feedAuto("toggleOn")
    end)

    it("pauses while it is up and names it, with what to do", function()
      aside = true
      GC.Sniper._SyncAside()
      assert.equal("PAUSED", autoScan:State())
      assert.equal("AUTO · PAUSED: OTHER TAB", autoButtonText(autoScan:State(), autoScan:PauseReasons()))
      assert.equal(GC.L["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."],
        GC.Sniper._AutoHelp()[1])
    end)

    it("carries on once it is gone, whatever the player clicked to leave it", function()
      aside = true
      GC.Sniper._SyncAside()
      aside = false
      GC.Sniper._SyncAside()
      assert.equal("WAITING", autoScan:State())
      assert.same({}, autoScan:PauseReasons())
    end)

    it("pauses again after an AUTO toggle wiped the reason while the tab stayed up", function()
      aside = true
      GC.Sniper._SyncAside()
      feedAuto("toggleOff")
      feedAuto("toggleOn")
      assert.is_nil(autoScan:PauseReasons().aside)
      GC.Sniper._SyncAside()
      assert.is_true(autoScan:PauseReasons().aside)
    end)

    it("leaves an Auto that is off alone", function()
      feedAuto("toggleOff")
      aside = true
      GC.Sniper._SyncAside()
      assert.equal("OFF", autoScan:State())
    end)

    it("is asked on every tick of Auto's clock and on every tab change", function()
      local f = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
      local text = f:read("*a")
      f:close()
      local tick = assert(text:find("autoScanTicker = autoScanTicker or C_Timer.NewTicker(0.25, function()", 1, true))
      local sync = assert(text:find("GC.Sniper._SyncAside()", tick, true))
      assert.is_true(sync < assert(text:find("autoScan:Tick(GetTime())", tick, true)))
      assert.is_truthy(text:find('hooksecurefunc, AuctionHouseFrame, "SetDisplayMode", function() GC.Sniper._SyncAside() end',
        1, true))
    end)
  end)

  -- Review I1: Theme.Button bounds its label to the button, one line, no wrap -- so the client's
  -- GetStringWidth answers with the width it has already cut the label to, and a button sized
  -- off that never grew past "AUTO · PAUSED: MAILB...". The stub tells the two widths apart.
  it("grows the button to the label's whole width, not the width the button cut it to", function()
    local _, feedAuto = loadSniper()
    local refreshAutoButton = upvalue(feedAuto, "refreshAutoButton")
    local text = {}
    function text:GetStringWidth() return 124 end          -- bounded: what fits in the button
    function text:GetUnboundedStringWidth() return 171 end -- the label's own width
    local btn = { text = text, SetVariant = function() end,
      SetLabel = function(self, t) self.label = t end, SetWidth = function(self, w) self.width = w end }
    feedAuto("toggleOn")
    feedAuto("pause:mail")

    refreshAutoButton({ autoBtn = btn })

    assert.equal("AUTO · PAUSED: MAILBOX OPEN", btn.label)
    assert.equal(171 + 2 * 8, btn.width) -- the label plus Theme.pad.m either side
  end)

  -- The mailbox and the auction house are one interaction at a time, so at an auction house
  -- open the mailbox is shut -- whether or not a MAIL_CLOSED said so.
  it("lets go of a mailbox pause the auction house has already closed", function()
    local GC, feedAuto, autoScan = loadSniper()
    feedAuto("toggleOn")
    GC.Sniper.OnMailShow()
    assert.is_true(autoScan:PauseReasons().mail)

    GC.Sniper._ClearStaleMailPause()

    assert.is_nil(autoScan:PauseReasons().mail)
  end)

  it("keeps it while the client still says the mailbox is open", function()
    local GC, feedAuto, autoScan = loadSniper()
    _G.Enum = { PlayerInteractionType = { MailInfo = 17 } }
    _G.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function(kind) return kind == 17 end }
    feedAuto("toggleOn")
    GC.Sniper.OnMailShow()

    GC.Sniper._ClearStaleMailPause()

    assert.is_true(autoScan:PauseReasons().mail)
  end)

  it("is asked at every auction house open, and its tooltip is built when hovered", function()
    local f = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local text = f:read("*a")
    f:close()
    local from = assert(text:find("function GC.Sniper.OnAuctionHouseShow()", 1, true))
    local to = assert(text:find("\nend\n", from, true))
    assert.is_truthy(text:sub(from, to):find("GC.Sniper._ClearStaleMailPause()", 1, true))
    assert.is_truthy(text:find("for _, line in ipairs(GC.Sniper._AutoHelp()) do", 1, true))
  end)
end)
