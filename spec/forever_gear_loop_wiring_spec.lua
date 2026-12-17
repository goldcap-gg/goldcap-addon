local helper = require("spec.spec_helper")

-- WoW: Forever's browse of all gear between scans, wired to the arbiter
-- (UI/SniperGearLoop_Camelot.lua). The Sniper here is a table of the fields the file reads, so the
-- spec says what the file asks of it; the auction house is the calls the file makes.
describe("Forever gear loop wiring", function()
  local GC, S, clock, wall, tick, sent, full, list, checked, vendor, state, batches

  local function row(itemID, level, suffix, minPrice, qty)
    return { itemKey = { itemID = itemID, itemLevel = level, itemSuffix = suffix, battlePetSpeciesID = 0 },
      minPrice = minPrice, totalQuantity = qty }
  end

  -- The client answers the query or page out: `rows` land, and the list is whole when `last`.
  local function answer(rows, last, first)
    full = last and true or false
    if first then list = rows else for _, r in ipairs(rows) do list[#list + 1] = r end end
    return S._GearBrowse((not first) and rows or nil)
  end

  -- One arbiter turn as GC.Sniper.OnThrottleReady gives the loop its three chances: its share
  -- with the Checks and drills, its place in the pass/tail alternation, and the turn the tail left.
  local function turn()
    if S._GearShare(false, function() return state.canDrill ~= false end) then return true end
    if S._GearTurn(false) then return true end
    return S._GearTurn(false, true)
  end

  local function advance(seconds)
    clock = clock + seconds
    tick()
  end

  local function classOf(query) return query.itemClassFilters[1].classID end
  -- The ring of blue and purple gear (GC.ForeverGearLoop.C.RING) asks for qualities; a part, for none.
  local function isRing(query) return type(query) == "table" and #query.filters > 0 end

  -- The passes from here to the round's end, each answered whole as soon as it is sent: `rows(query)`
  -- gives a pass's rows (none when nil). True once the round has ended.
  local function endRoundWith(rows)
    local function count()
      local j = GC.db.foreverGearLoop
      return j and #j.rounds or 0
    end
    local before = count()
    for _ = 1, 20 do
      advance(0.75)
      answer(rows and rows(sent[#sent]) or {}, true, true)
      if count() > before then return true end
    end
    return false
  end

  before_each(function()
    clock, wall = 100, 50000
    sent, full, list, checked, batches = {}, false, {}, {}, 0
    vendor = { [3021] = 2426, [2140] = 500, [6000] = 900 }
    state = { auto = true, scanBusy = false, passPaging = false, passPending = false, keys = false,
      owned = false, naming = false, quiet = false, fold = { at = 4000, items = {} } }
    _G.GetTime = function() return clock end
    _G.time = function() return wall end
    _G.PlaySound = function() state.rang = (state.rang or 0) + 1 end
    _G.SOUNDKIT = { MAP_PING = 3175 }
    _G.C_Item = { RequestLoadItemDataByID = function(id) state.loaded = (state.loaded or 0) + 1; state.lastLoad = id end }
    _G.C_Timer = { NewTicker = function(_, fn)
      tick = fn
      return { Cancel = function() tick = function() end; state.cancelled = true end }
    end }
    _G.CreateFrame = function()
      return { RegisterEvent = function() end,
        SetScript = function(_, _, fn) state.onEvent = fn end }
    end
    _G.hooksecurefunc = function(t, name, hook)
      local orig = t[name]
      t[name] = function(...) orig(...); hook(...) end
    end
    _G.C_AuctionHouse = {
      IsThrottledMessageSystemReady = function() return true end,
      SendBrowseQuery = function(query) sent[#sent + 1] = query end,
      RequestMoreBrowseResults = function() sent[#sent + 1] = "more" end,
      SearchForItemKeys = function() end,
      HasFullBrowseResults = function() return full end,
      GetBrowseResults = function() return list end,
    }

    GC = helper.loadModule("Core/Util.lua")
    for _, m in ipairs({ "Core/DealMath.lua", "Core/FullScan.lua", "Core/BookPass.lua", "Core/KeyPoll.lua",
      "Core/ForeverFold.lua", "Core/ForeverDeals.lua", "Core/ForeverGearLoop.lua", "Core/ForeverKinds.lua",
      "Core/DrillQueue.lua" }) do
      helper.loadModule(m, GC)
    end
    GC.db = { settings = { sniper = { sound = true } }, commodityByItem = {} }
    GC.ForeverScan = { Enabled = function() return true end, IsBusy = function() return state.scanBusy end,
      Fold = function() return state.fold end, Prefs = function() return state.prefs end }
    -- Every kept price is the client's own this session, but those in `state.unanswered`: kept from
    -- an earlier session, the client not having given its own yet.
    GC.ForeverValue = {
      CachedQuality = function() return nil end,
      VendorUnit = function(id, ask)
        if ask ~= false then state.asks = (state.asks or 0) + 1 end
        return vendor[id]
      end,
      ConfirmedVendorUnit = function(id, ask)
        if ask ~= false then state.asks = (state.asks or 0) + 1 end
        if vendor[id] ~= nil and state.unanswered and state.unanswered[id] then return nil, false end
        return vendor[id], vendor[id] ~= nil
      end,
      Known = function(id) return vendor[id] ~= nil end,
      Quality = function(id) state.kept = id end,
    }
    GC.Sniper = {
      _named = {},
      -- A browse by the item's name stands a minute (UI/SniperFrame.lua's LIM.NAMED_TTL_SECONDS).
      _NamedEntry = function(itemID)
        local named = GC.Sniper._named[itemID]
        if not named or clock - named.at > 60 then return nil end
        return named.entry
      end,
      _NamedFresh = function(itemID)
        local named = GC.Sniper._named[itemID]
        return named ~= nil and clock - named.at <= 60
      end,
      _slotTurn = "pass",
      _drillQueue = { Depth = function() return state.drills or 0 end, Urgent = function() return state.urgent == true end },
      _bookPass = { IsPaging = function() return state.passPaging end,
        PendingStart = function() return state.passPending end },
      -- The buy window pauses Auto ("dialog"): the loop asks past it to tell it from any other hold.
      _AutoOnItems = function(windowAside)
        if state.window and not windowAside then return false end
        return state.auto
      end,
      _KeysOutstanding = function() return state.keys end,
      _BrowseOwned = function() return state.owned end,
      _NamingBusy = function() return state.naming end,
      IsPurchaseQuiet = function() return state.quiet or state.window == true end,
      -- The window's own search, or a purchase, under way.
      _QuietZoneOpen = function() return state.zone == true end,
      _IsOrphanAnswer = function() return false end,
      _CheckNow = function(deal) checked[#checked + 1] = deal; return true end,
      OnForeverFold = function() state.repaints = (state.repaints or 0) + 1 end,
      _SendNaming = function(itemID, attempt) state.named = { itemID, attempt }; return "sent" end,
      _TrySendKeysBatch = function() batches = batches + 1; return true end,
      _TrySendCapBatch = function() batches = batches + 1; return true end,
      -- Retail's own answers, which the file replaces.
      _RecheckSeconds = function(_, v) return v.status == "AVOID" and 120 or 30 end,
      _GearTurn = function() return false end,
      _GearBrowse = function() return false end,
    }
    S = GC.Sniper
    -- The arbiter: the gear loop's page while the buy window holds it, ahead of its purchase hold.
    S.OnThrottleReady = function()
      if S._GearWindowPage() then return true end
      return turn()
    end
    helper.loadModule("UI/DealSound.lua", GC)
    helper.loadModule("UI/SniperGearLoop_Camelot.lua", GC)
    state.onEvent(nil, "AUCTION_HOUSE_SHOW")
  end)

  it("starts nothing before the auction house settles, and stops its clock when it closes", function()
    advance(0.25)
    assert.equal(0, #sent)
    state.onEvent(nil, "AUCTION_HOUSE_CLOSED")
    assert.is_true(state.cancelled)
  end)

  it("browses weapons, then armor in the four parts of the client's tree, then pets, each whole, then starts over", function()
    advance(2.25)
    assert.equal(1, #sent)
    assert.same({ { classID = 2 } }, sent[1].itemClassFilters)
    assert.equal("", sent[1].searchString)
    assert.same({}, sent[1].filters)              -- every quality: no G, no ring
    assert.is_true(answer({ row(1, 5, 0, 10, 1) }, false, true))
    assert.is_true(turn())
    assert.equal("more", sent[2])
    assert.is_true(answer({ row(2, 5, 0, 10, 1) }, true))
    for i, sub in ipairs({ 1, 2, 3 }) do
      advance(0.75)
      assert.same({ { classID = 4, subClassID = sub } }, sent[2 + i].itemClassFilters)
      assert.is_true(answer({ row(10 + i, 5, 0, 10, 1) }, true, true))
    end
    assert.equal(0, #(GC.db.foreverGearLoop and GC.db.foreverGearLoop.rounds or {}))
    advance(0.75)
    assert.equal(9, #sent[6].itemClassFilters)    -- the rest of armor: plate, shields, jewelry, relics
    assert.is_true(answer({ row(3, 5, 0, 10, 1) }, true, true))
    advance(0.75)
    assert.same({ { classID = 15, subClassID = 2 } }, sent[7].itemClassFilters)
    assert.is_true(answer({ row(4, 1, 0, 10, 1) }, true, true))
    advance(0.75)
    assert.same({ { classID = 2 } }, sent[8].itemClassFilters)
    assert.equal(1, #GC.db.foreverGearLoop.rounds)
  end)

  it("sends one message a turn, and takes the pass's place in the alternation with the tail", function()
    advance(2.25)
    answer({ row(1, 5, 0, 10, 1) }, false, true)
    assert.equal("tail", S._slotTurn)
    assert.is_false(S._GearTurn(false))      -- the tail's turn
    assert.equal(1, #sent)
    assert.is_true(S._GearTurn(false, true)) -- the tail had nothing to ask
    assert.equal(2, #sent)
  end)

  -- GC.DrillQueue.SlotTurn: a page, then a drill; an urgent drill may take one turn more.
  it("takes turns with the drills while one waits, and keeps at least one turn in three", function()
    advance(2.25)
    answer({ row(1, 5, 0, 10, 1) }, false, true)
    state.drills = 1
    assert.is_false(S._GearShare(false, function() return true end)) -- the drills' turn
    assert.is_true(S._GearShare(false, function() return true end))  -- then a page, the tail's or not
    assert.equal("more", sent[2])
    answer({ row(2, 5, 0, 10, 1) }, false)
    state.urgent = true
    assert.is_false(S._GearShare(false, function() return true end))
    assert.is_false(S._GearShare(false, function() return true end))
    assert.is_true(S._GearShare(false, function() return true end))
    assert.equal(3, #sent)
  end)

  it("leaves the arbiter's order alone with no drill to send or no page wanted", function()
    advance(2.25)
    state.drills = 1
    assert.is_false(S._GearShare(false, function() return true end)) -- the first query is out
    answer({ row(1, 5, 0, 10, 1) }, false, true)
    assert.is_false(S._GearShare(false, function() return false end)) -- the drills cannot send
    state.drills = 0
    assert.is_false(S._GearShare(false, function() return true end))
    assert.equal(1, #sent)
  end)

  -- The walk that re-checks the board's rows (UI/SniperFrame.lua's stepVerifyWalk) asks how long a
  -- verdict stands. The loop reads its rows' lots again each round, so there they are asked again less.
  describe("the board's re-checks", function()
    local SWORD, RECIPE = { itemID = 1 }, { itemID = 2 }
    local OK, AVOID = { status = "BUY" }, { status = "AVOID" }

    before_each(function()
      _G.C_Item.GetItemInfoInstant = function(id)
        if id == 1 then return id, nil, nil, nil, nil, 2, 7 end
        if id == 2 then return id, nil, nil, nil, nil, 9, 1 end
      end
    end)

    it("stay as often as they were until the loop has read a page", function()
      assert.equal(30, S._RecheckSeconds(SWORD, OK))
      advance(2.25)
      assert.equal(30, S._RecheckSeconds(SWORD, OK))
    end)

    it("are rarer for what the loop reads, inside the time a BUY stands, and no other", function()
      advance(2.25)
      answer({ row(1, 5, 0, 10, 1) }, false, true)
      assert.equal(90, S._RecheckSeconds(SWORD, OK))
      assert.equal(120, S._RecheckSeconds(SWORD, AVOID)) -- a refusal's own, longer leash stands
      assert.equal(30, S._RecheckSeconds(RECIPE, OK))    -- the full scan alone reads these
    end)

    it("are as often as before for a kind unticked, and for one the client does not name", function()
      state.prefs = { itemsKinds = { weapons = false } }
      advance(2.25)
      answer({ row(11, 5, 0, 10, 1) }, false, true)
      assert.equal(30, S._RecheckSeconds(SWORD, OK))
      assert.equal(30, S._RecheckSeconds({ itemID = 3 }, OK))
    end)

    it("go back to what they were once the loop has read nothing for twenty seconds", function()
      advance(2.25)
      answer({ row(1, 5, 0, 10, 1) }, false, true)
      state.auto = false
      advance(19)
      assert.equal(90, S._RecheckSeconds(SWORD, OK))
      advance(2)
      assert.equal(30, S._RecheckSeconds(SWORD, OK))
    end)
  end)

  describe("a key under the vendor price", function()
    before_each(function()
      advance(2.25)
      answer({ row(3021, 20, 0, 2200, 1), row(2140, 11, 14315, 400, 121), row(2140, 11, 14300, 350, 13) }, false, true)
    end)

    it("is an Items row at once, with a repaint and no bell: the bell waits for its Check", function()
      local r = GC.ForeverDeals.LiveRow(3021)
      assert.equal(2200, r.unitPrice)
      assert.equal(350, GC.ForeverDeals.LiveRow(2140).unitPrice)
      assert.equal(1, state.repaints)
      assert.is_nil(state.rang)
    end)

    it("leaves the keys the round saw where the Check looks for an item's variants", function()
      local named = S._named[2140]
      assert.equal(clock, named.at)
      local key = GC.KeyPoll.VariantKeyFor(named.entry, 0)
      assert.equal(14300, key.itemSuffix)
      assert.equal(11, key.itemLevel)
    end)

    it("gets its live Check on the next turn, and the class's pages and the Checks take turns", function()
      assert.is_true(turn())
      assert.equal(1, #checked)
      assert.equal(3021, checked[1].itemID)
      assert.equal(1, #sent)
      assert.is_true(turn())
      assert.equal(1, #checked)
      assert.equal("more", sent[2])
      assert.is_true(turn())
      assert.equal(2140, checked[2].itemID)
      assert.equal(2, #sent)
      assert.equal(2, #GC.db.foreverGearLoop.hits)
      assert.matches("^50000 3021/20/0 2200 v2426 ", GC.db.foreverGearLoop.hits[1])
    end)

    it("is checked ahead of a drill, and near its age limit takes one turn more", function()
      state.drills = 1
      local canDrill = function() return true end
      assert.is_true(S._GearShare(false, canDrill))
      assert.equal(3021, checked[1].itemID)
      clock = clock + GC.ForeverGearLoop.C.HIT_WAIT_SECONDS - GC.ForeverGearLoop.C.URGENT_SECONDS
      assert.is_true(S._GearShare(false, canDrill))
      assert.equal(2140, checked[2].itemID)
      assert.equal(1, #sent)
    end)

    it("claims no turn for a lot whose row has left the board", function()
      GC.ForeverDeals.LiveKeep({})
      assert.is_false(S._GearShare(false, function() return true end))
      assert.equal(0, #checked)
    end)

    it("is checked again only when its price moves", function()
      turn(); turn(); turn()
      answer({ row(3021, 20, 0, 2200, 1) }, true)
      assert.equal(2, #checked)
      assert.is_false(S._GearTurn(false, true))
    end)

    it("leaves the board when a whole round no longer sees it", function()
      turn(); turn(); turn()
      answer({}, true)                                   -- weapons read whole
      assert.is_true(endRoundWith(function(q)            -- armor read whole: the round ends
        return q.itemClassFilters[1].subClassID == 1 and { row(6000, 30, 0, 9999, 1) } or nil
      end))
      assert.is_not_nil(GC.ForeverDeals.LiveRow(3021))   -- seen this round
      assert.is_true(endRoundWith(function(q)
        return classOf(q) == 2 and { row(2140, 11, 14300, 350, 13) } or nil
      end))
      assert.is_nil(GC.ForeverDeals.LiveRow(3021))
      assert.is_not_nil(GC.ForeverDeals.LiveRow(2140))
    end)

    it("buys nothing: the file makes no purchase call", function()
      local source = assert(io.open("GoldCap/UI/SniperGearLoop_Camelot.lua")):read("*a")
      for _, call in ipairs({ "PlaceBid", "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase",
        "PostItem", "PostCommodity", "CancelAuction" }) do
        assert.is_nil(source:find(call, 1, true), call)
      end
    end)
  end)

  describe("stands down", function()
    local holds = {
      { name = "with Auto off, paused, or another board up", set = function() state.auto = false end },
      { name = "while the full scan runs", set = function() state.scanBusy = true end },
      { name = "with no scan saved yet", set = function() state.fold = nil end },
      { name = "while a pass is armed", set = function() state.passPending = true end },
      { name = "while a pass pages", set = function() state.passPaging = true end },
      { name = "while a keys batch is out", set = function() state.keys = true end },
      { name = "while the list is the player's own search", set = function() state.owned = true end },
      { name = "while a browse by an item's name is out", set = function() state.naming = true end },
      { name = "while a purchase is under way", set = function() state.quiet = true end },
    }
    for _, hold in ipairs(holds) do
      it(hold.name .. ": no round starts", function()
        hold.set()
        advance(2.25)
        advance(5)
        assert.equal(0, #sent)
      end)
    end

    it("for the player busy on Blizzard's panes, as the arbiter says it", function()
      advance(2.25)
      answer({ row(1, 5, 0, 10, 1) }, false, true)
      S._slotTurn = "pass"
      assert.is_false(S._GearTurn(true))
      assert.equal(1, #sent)
    end)

    it("with a page on the wire: holds the turn for its answer, then ends the round", function()
      advance(2.25)
      state.scanBusy = true
      assert.is_true(S._GearTurn(false))     -- nothing goes over the page that is out
      assert.equal(1, #sent)
      assert.is_true(answer({ row(3021, 20, 0, 2200, 1) }, false, true)) -- the loop's own answer
      assert.is_nil(GC.ForeverDeals.LiveRow(3021))                        -- and not folded
      assert.is_false(S._GearBrowse())       -- the next answer is somebody else's
      assert.is_false(S._GearTurn(false))
    end)

    it("a page never answered ends the round after twenty seconds, and the next starts over", function()
      advance(2.25)
      advance(20.5)
      assert.is_false(S._GearBrowse())
      advance(2.25)
      assert.equal(2, #sent)
      assert.equal(2, classOf(sent[2]))
    end)
  end)

  -- Stuvi (Discord, 2026-11-30): viewing an item sent ITEMS back to Weapons. The window holds the
  -- class being read, and its next page continues the list once the window closes.
  describe("the buy window", function()
    local function isMore(query) return query == "more" end
    -- Weapons asked and answered twice, the list not yet whole.
    local function midClass()
      advance(2.25)
      answer({ row(1, 5, 0, 10, 1) }, false, true)
      assert.is_true(turn())
      assert.equal("more", sent[2])
      answer({ row(2, 5, 0, 10, 1) })
    end

    it("reads on while a hover's answer holds the other searches for BUY in the list, the Checks wait", function()
      midClass()
      state.quiet = true                         -- GC.Sniper._HoldsLotSearch, with no window up
      advance(1)
      assert.is_true(isMore(sent[3]))            -- a page goes
      answer({ row(3021, 20, 0, 2200, 1) })      -- a find
      advance(1)
      assert.is_true(isMore(sent[4]))
      answer({})
      assert.equal(0, #checked)                  -- its Check waits for the pointer to move on
      state.quiet = false
      advance(1)
      assert.equal(3021, checked[1] and checked[1].itemID)
    end)

    it("holds the class while a purchase is under way, and the next page continues it after", function()
      midClass()
      state.window, state.zone = true, true
      advance(0.25)
      advance(10)
      assert.is_false(S.OnThrottleReady())
      assert.equal(2, #sent)                     -- nothing asked while the purchase is out
      assert.equal(1, S._gear.classAt)
      assert.is_false(S._GearWindowPaging())
      state.window, state.zone = false, false
      advance(1)
      assert.equal(3, #sent)
      assert.is_true(isMore(sent[3]))            -- the same list goes on, not weapons from the start
      assert.is_true(answer({ row(3, 5, 0, 10, 1) }, true))
      advance(0.75)
      assert.equal(4, classOf(sent[4]))          -- then armor, as before
    end)

    it("reads the class on a page at a time while it is up, and leaves the next class and the Checks for after", function()
      midClass()
      state.window = true
      advance(1)
      assert.is_true(isMore(sent[3]))            -- the window's page
      assert.is_true(S._GearWindowPaging())      -- DEALS' readout reads it as at work
      answer({ row(3021, 20, 0, 2200, 1) })      -- a find, under the vendor price
      assert.is_not_nil(GC.ForeverDeals.LiveRow(3021))
      advance(1)
      assert.is_true(isMore(sent[4]))            -- the next page, not the find's Check
      assert.equal(0, #checked)
      answer({}, true)                           -- weapons read whole
      advance(5)
      assert.equal(4, #sent)                     -- armor waits for the window
      assert.equal(0, #checked)
      state.window = false
      advance(0.75)                              -- the find's Check goes, then armor
      assert.equal(3021, checked[1] and checked[1].itemID)
      advance(0.75)
      assert.equal(4, classOf(sent[#sent]))
    end)

    it("takes the client's own refresh after a purchase as no page", function()
      midClass()
      state.window, state.zone = true, true
      advance(0.25)
      assert.is_true(S._GearBrowse())            -- AUCTION_HOUSE_BROWSE_RESULTS_UPDATED, nothing asked
      state.window, state.zone = false, false
      advance(1)
      assert.equal(3, #sent)
      assert.is_true(isMore(sent[3]))
      assert.is_false(turn())                    -- one page out, no second one behind it
      assert.equal(3, #sent)
    end)

    it("keeps the page on the wire when it opens: its answer is the class's", function()
      advance(2.25)
      state.window = true
      advance(0.25)
      assert.is_true(answer({ row(3021, 20, 0, 2200, 1) }, false, true))
      assert.is_not_nil(GC.ForeverDeals.LiveRow(3021))
      state.window = false
      advance(1)                                 -- the find's Check goes first
      assert.equal(3021, checked[1] and checked[1].itemID)
      turn()
      assert.is_true(isMore(sent[2]))            -- then the class's next page
    end)

    it("still ends the round for anybody's browse sent while it is up", function()
      midClass()
      state.window = true
      advance(0.25)
      C_AuctionHouse.SendBrowseQuery({ searchString = "Carving Knife" }) -- a Check's browse by name
      state.window = false
      advance(2.25)
      assert.equal(2, classOf(sent[#sent]))
      assert.equal("", sent[#sent].searchString)
    end)

    it("reads on for as long as it stays up while the pages keep coming", function()
      midClass()
      state.window = true
      for i = 1, 70 do
        advance(1)
        if sent[#sent] == "more" and S._gear.outAt then answer({ row(100 + i, 5, 0, 10, 1) }) end
      end
      assert.equal(1, S._gear.classAt)           -- still weapons, never given up
      assert.is_true(#sent > 60)
      for i = 3, #sent do assert.is_true(isMore(sent[i])) end
    end)

    it("ends the round once it has been up a minute, as any hold did", function()
      midClass()
      state.window, state.zone = true, true -- a purchase under way: no page goes
      advance(0.25)
      advance(61)
      state.window, state.zone = false, false
      advance(2.25)
      assert.equal(2, classOf(sent[#sent]))
    end)

    it("is only waited out while it is all that holds the loop", function()
      midClass()
      state.window = true
      state.scanBusy = true
      advance(0.25)
      state.window, state.scanBusy = false, false
      advance(2.25)
      assert.equal(2, classOf(sent[#sent]))
    end)

    it("starts the round over when the first page after it is not answered in five seconds", function()
      midClass()
      state.window, state.zone = true, true -- a purchase under way: no page goes
      advance(0.25)
      assert.equal(2, #sent)
      state.window, state.zone = false, false
      advance(1)
      assert.is_true(isMore(sent[3]))
      advance(5.5)
      advance(2.25)
      assert.equal(2, classOf(sent[#sent]))
    end)

    it("does not put the lot just bought back on the board at the round's end", function()
      advance(2.25)
      answer({ row(3021, 20, 0, 2200, 1) }, true, true) -- weapons read whole
      assert.is_not_nil(GC.ForeverDeals.LiveRow(3021))
      state.window = true
      advance(0.25)
      GC.ForeverDeals.Bought(3021, 1)
      state.window = false
      advance(0.75)
      assert.equal(4, classOf(sent[#sent]))             -- the round goes on with armor
      answer({}, true, true)                            -- and ends
      assert.is_nil(GC.ForeverDeals.LiveRow(3021))
    end)
  end)

  -- The kinds menu on ITEMS (Core/ForeverKinds.lua, GoldCapDB.forever.itemsKinds): the loop reads
  -- the ticked gear alone.
  describe("the kinds ticked on ITEMS", function()
    local function untick(...)
      local off = {}
      for _, kind in ipairs({ ... }) do off[kind] = false end
      state.prefs = { itemsKinds = off }
    end
    local function filterOf(query)
      local f = query.itemClassFilters[1]
      return f.classID .. "/" .. tostring(f.subClassID)
    end

    it("reads weapons alone, round after round, with only weapons ticked", function()
      untick("cloth", "leather", "mail", "rest", "pets")
      advance(2.25)
      assert.same({ { classID = 2 } }, sent[1].itemClassFilters)
      assert.is_true(answer({ row(1, 5, 0, 10, 1) }, true, true))
      advance(0.75)
      assert.same({ { classID = 2 } }, sent[2].itemClassFilters)  -- the next round: weapons again
      assert.equal(1, #GC.db.foreverGearLoop.rounds)
      assert.matches("^%d+ [%d.]+ 1 1 ", GC.db.foreverGearLoop.rounds[1])  -- one row on one page
    end)

    it("skips the parts left unticked", function()
      untick("weapons", "leather", "rest", "pets")
      advance(2.25)
      local order = {}
      for _ = 1, 3 do
        order[#order + 1] = filterOf(sent[#sent])
        answer({}, true, true)
        advance(0.75)
      end
      assert.same({ "4/1", "4/3", "4/1" }, order)
      assert.equal(1, #GC.db.foreverGearLoop.rounds)
    end)

    -- Given up at once, the list would be free for a keys batch, which would take the page's answer
    -- for its own (UI/SniperFrame.lua's _FoldKeysBatch).
    it("waits for a page on the wire before giving the round up for a change, as every stop does", function()
      advance(2.25)                                -- weapons asked
      untick("weapons")
      advance(0.25)                                -- the page is still out
      assert.is_false(S._TrySendKeysBatch())       -- the list stays the loop's
      assert.equal(0, batches)
      answer({}, true, true)                       -- it lands: the round is given up
      for _ = 1, 12 do advance(0.25) end
      assert.equal("4/1", filterOf(sent[#sent]))
    end)

    it("sends nothing with no gear and no pets ticked", function()
      untick("weapons", "cloth", "leather", "mail", "rest", "pets")
      for _ = 1, 40 do advance(0.25) end
      assert.equal(0, #sent)
      assert.equal(0, #(GC.db.foreverGearLoop and GC.db.foreverGearLoop.rounds or {}))
    end)

    it("gives the round up when a kind is unticked mid-round, and starts over at the first ticked part", function()
      advance(2.25)
      answer({}, true, true)                       -- weapons read whole
      advance(0.75)
      assert.equal("4/1", filterOf(sent[2]))       -- cloth on the wire
      untick("cloth")
      advance(0.25)
      answer({}, true, true)                       -- cloth's answer, late
      for _ = 1, 16 do
        advance(0.75)
        answer({}, true, true)
      end
      assert.same({ { classID = 2 } }, sent[3].itemClassFilters)
      for i = 3, #sent do assert.are_not.equal("4/1", filterOf(sent[i])) end
      for _, line in ipairs(GC.db.foreverGearLoop.rounds) do
        assert.matches("^%d+ [%d.]+ 0 5 ", line)   -- only whole rounds of the five parts ticked
      end
    end)

    it("gives the round up for a change made while the buy window holds it, and sends nothing until it closes", function()
      advance(2.25)
      answer({ row(1, 5, 0, 10, 1) }, false, true) -- weapons, not yet whole
      state.window = true
      untick("weapons")
      local before = #sent
      for _ = 1, 8 do advance(0.5) end
      assert.equal(before, #sent)
      state.window = false
      for _ = 1, 12 do advance(0.25) end
      assert.equal("4/1", filterOf(sent[before + 1]))
    end)
  end)

  it("anybody else's browse ends the round: the list is theirs", function()
    advance(2.25)
    answer({ row(1, 5, 0, 10, 1) }, false, true)
    C_AuctionHouse.SendBrowseQuery({ searchString = "Carving Knife" })
    assert.is_false(S._GearBrowse({ row(3021, 20, 0, 2200, 1) }))
    assert.is_nil(GC.ForeverDeals.LiveRow(3021))
  end)

  it("a pass whose query went out over the round takes the answer", function()
    advance(2.25)
    state.passPaging = true
    assert.is_false(S._GearBrowse())
  end)

  it("holds our own keys batches while a class is read, and lets them go between two classes", function()
    advance(2.25)
    assert.is_false(S._TrySendKeysBatch())
    assert.is_false(S._TrySendCapBatch())
    assert.equal(0, batches)
    answer({ row(1, 5, 0, 10, 1) }, true, true)
    assert.is_true(S._TrySendCapBatch())
    assert.equal(1, batches)
  end)

  it("holds a background browse by an item's name while a class is read; the player's own Check goes", function()
    advance(2.25)
    assert.equal("wait", S._SendNaming(2140))
    assert.is_nil(state.named)
    local attempt = {}
    assert.equal("sent", S._SendNaming(2140, attempt))
    assert.same({ 2140, attempt }, state.named)
    answer({ row(1, 5, 0, 10, 1) }, true, true)
    assert.equal("sent", S._SendNaming(3021)) -- between two classes
  end)

  it("keeps the keys it read for an item while the board shows its row, past a minute", function()
    vendor[3021] = 2200
    advance(2.25)
    answer({ row(3021, 20, 14315, 900, 1) }, false, true)   -- a find, under the vendor price
    assert.is_not_nil(GC.ForeverDeals.LiveRow(3021))
    advance(90)
    -- The buy window's Check of the row searches the key read, with no browse by the item's name.
    assert.is_true(S._NamedFresh(3021))
    local key = GC.KeyPoll.VariantKeyFor(S._NamedEntry(3021), 0)
    assert.equal(14315, key.itemSuffix)
    -- A browse by name's own answer stands its minute, as before.
    S._named[4000] = { at = clock, entry = { itemID = 4000, variants = {} } }
    advance(61)
    assert.is_false(S._NamedFresh(4000))
    assert.is_nil(S._NamedEntry(4000))
  end)

  it("lets the keys go with the row", function()
    vendor[3021] = 2200
    advance(2.25)
    answer({ row(3021, 20, 14315, 900, 1) }, false, true)
    GC.ForeverDeals.LiveKeep({})                         -- the round's end saw it no more
    assert.is_nil(GC.ForeverDeals.LiveRow(3021))
    advance(61)
    assert.is_false(S._NamedFresh(3021))
    assert.is_nil(S._NamedEntry(3021))
  end)

  it("names every key of an item the board already shows, once its class is read whole", function()
    vendor[2140] = 300
    state.fold.items[2140] = "250,1,250,;0x1|0,0,1" -- the scan's row: 250 under a vendor's 300
    assert.is_not_nil(GC.ForeverDeals.Rows()[1])
    advance(2.25)
    answer({ row(2140, 11, 14315, 400, 121) }, false, true)
    assert.is_nil(S._named[2140]) -- a class half read says nothing of the item's cheapest key
    turn()
    answer({ row(2140, 11, 14300, 350, 13) }, true)
    local key = GC.KeyPoll.VariantKeyFor(S._named[2140].entry, 0)
    assert.equal(14300, key.itemSuffix)
    advance(90)                                         -- and they stand while the scan's row does
    assert.is_true(S._NamedFresh(2140))
    assert.equal(14300, GC.KeyPoll.VariantKeyFor(S._NamedEntry(2140), 0).itemSuffix)
  end)

  it("a round held between its classes waits, and is not started over for a short hold", function()
    advance(2.25)
    answer({ row(1, 5, 0, 10, 1) }, true, true)
    state.keys = true
    advance(3)
    assert.equal(1, #sent)
    state.keys = false
    advance(0.25)
    assert.equal(4, classOf(sent[2]))
  end)

  describe("an item with no kept vendor price", function()
    it("is asked of the client once, and its answer kept when it comes", function()
      vendor[7001] = nil
      advance(2.25)
      answer({ row(7001, 30, 0, 1, 1) }, false, true)
      assert.equal(1, state.loaded)
      assert.equal(7001, state.lastLoad)
      GC.ForeverDeals.OnItemInfo(7001)
      assert.equal(7001, state.kept)
      state.kept = nil
      GC.ForeverDeals.OnItemInfo(7001)
      assert.is_nil(state.kept)
    end)

    it("costs the round nothing when every price is kept", function()
      advance(2.25)
      answer({ row(3021, 20, 0, 9999, 1), row(6000, 30, 0, 9999, 1) }, true, true)
      assert.is_nil(state.asks)
      assert.is_nil(state.loaded)
    end)
  end)

  -- 2026-12-08: a vendor price kept from an earlier session may be from before a hotfix.
  describe("a key under a vendor price the client has not given this session", function()
    it("is no row, is asked of the client once, and is a row on the next page once it answers", function()
      state.unanswered = { [3021] = true }
      advance(2.25)
      answer({ row(3021, 20, 0, 2200, 1) }, false, true)
      assert.is_nil(GC.ForeverDeals.LiveRow(3021))
      assert.equal(1, state.loaded)
      assert.equal(3021, state.lastLoad)
      state.unanswered = nil
      GC.ForeverDeals.OnItemInfo(3021)          -- GET_ITEM_INFO_RECEIVED
      assert.equal(3021, state.kept)
      assert.is_true(turn())
      assert.equal("more", sent[2])
      answer({ row(3021, 20, 0, 2200, 1) }, true)
      assert.equal(2200, GC.ForeverDeals.LiveRow(3021).unitPrice)
      assert.equal(1, state.loaded)
    end)

    it("is not asked about when its lot is over the kept price", function()
      state.unanswered = { [3021] = true }
      advance(2.25)
      answer({ row(3021, 20, 0, 2500, 1) }, false, true)
      assert.is_nil(state.loaded)
    end)
  end)

  -- ClickUp 1an60dzy9nt: a key far under what its own version sold for.
  describe("a key under what its version sells for", function()
    before_each(function()
      helper.loadModule("Core/ForeverItemMarket.lua", GC)
      state.versionReads = 0
      local versions = { [14299] = "12729", [14300] = "12730" }
      GC.Buy = { _VersionOfKey = function(_, lot)
        state.versionReads = state.versionReads + 1
        return versions[lot.itemSuffix]
      end }
      GC.Data = {
        ForeverVersionsKnown = function() return true end,
        ForeverVersionTop = function(id) return id == 15210 and 6000 or nil end,
        ForeverVersionSales = function(id, version)
          if id == 15210 and version == "12729" then
            return { units = 14, sales = 14, median = 6000, p25 = 5500, perDay = 2, hours = 168 }
          end
          return { units = 0, sales = 0, perDay = 0, hours = 168 }
        end,
        ForeverSales = function() return nil end,
      }
      vendor[15210] = 300
      advance(2.25)
      answer({ row(15210, 16, 14299, 2000, 1), row(15210, 16, 14300, 1900, 1), row(15210, 16, 14301, 5000, 1) }, false, true)
    end)

    it("is an Under market row priced for its version, whose Check searches that key alone", function()
      local r = GC.ForeverDeals.LiveRow(15210)
      assert.same({ "market", "12729", 6000, 2000 }, { r.forever, r.version, r.refUnit, r.unitPrice })
      assert.is_nil(state.rang)
      -- Its sales a day go to its Check, which the board reads a buy by (GC.BoardRows.Bucket).
      assert.equal(2, GC.ForeverDeals.CeilingFor(15210).perDay)
      -- 14301 at 5000 is over half the dearest version's median: its version is never read.
      assert.equal(2, state.versionReads)
      local key = GC.KeyPoll.VariantKeyFor(S._named[15210].entry, 0)
      assert.equal(14299, key.itemSuffix)
    end)

    it("counts a cheap key whose version the client did not say, and never measures a suffix against S", function()
      GC.Data.ForeverSales = function() return { units = 70, sales = 70, median = 9000, perDay = 10, hours = 168 } end
      turn(); turn()                                                                    -- the Check, then the next page
      answer({ row(15210, 16, 14302, 1000, 1), row(15211, 16, 14310, 100, 1) }, true)  -- weapons read whole
      assert.is_true(endRoundWith())                                                    -- armor: the round ends
      assert.equal(1, S._gear.unread)
      assert.matches("^%d+ [%d.]+ %d+ %d+ %d+ %d+ 1 1 %d+$", GC.db.foreverGearLoop.rounds[1]) -- one find, one unread
      assert.is_nil(GC.ForeverDeals.LiveRow(15211))
    end)

    it("writes the find and what its Check made of it into the journal", function()
      assert.is_true(turn())
      assert.equal(15210, checked[1].itemID)
      assert.matches("^50000 15210/16/14299 2000 m6000 ", GC.db.foreverGearLoop.hits[1])
      S._GearOutcome(15210, { candidate = { auctionID = 1 } }, 1)
      S._GearOutcome(4242, { candidate = { auctionID = 1 } }, 1)   -- no row of it: nothing
      assert.matches(" =armed$", GC.db.foreverGearLoop.hits[1])
      GC.ForeverDeals.Bought(15210, 1)
      assert.matches(" =armed =bought$", GC.db.foreverGearLoop.hits[1])
      assert.is_nil(GC.ForeverDeals.LiveRow(15210))
      assert.is_nil(GC.db.foreverGearLoop.gear)                    -- the gear flips' count alone
    end)
  end)

  -- The owner, 2026-12-17: not one pet ever seen on ITEMS. They came with the full scan alone.
  describe("pets", function()
    local SLIME, KITTEN = 275682, 8489
    local function petsOf(query) return query.itemClassFilters[1].classID == 15 end
    before_each(function()
      helper.loadModule("Core/ForeverItemMarket.lua", GC)
      GC.Buy = { _VersionOfKey = function() state.versionReads = (state.versionReads or 0) + 1 end }
      GC.Data = {
        ForeverVersionsKnown = function() return true end,
        ForeverVersionTop = function() return nil end,
        ForeverVersionSales = function() return nil end,
        ForeverSales = function(id)
          local week = ({ [SLIME] = 136, [KITTEN] = 34 })[id]
          return week and { units = week, sales = week, median = 10000, p25 = 9500, perDay = week / 7, hours = 168 } or nil
        end,
      }
      vendor[SLIME], vendor[KITTEN] = 1000, 1000
      advance(1.5)                       -- the auction house settles; nothing is out yet
    end)

    local function roundWith(slime, kitten)
      return endRoundWith(function(query)
        return petsOf(query) and { row(SLIME, 1, 0, slime, 3), row(KITTEN, 1, 0, kitten, 2) } or {}
      end)
    end

    it("are read once a round, after the gear, in a query of their own", function()
      assert.is_true(roundWith(9000, 9000))
      local asked = {}
      for _, query in ipairs(sent) do if petsOf(query) then asked[#asked + 1] = query end end
      assert.equal(1, #asked)
      assert.equal(asked[1], sent[#sent])
      assert.same({ { classID = 15, subClassID = 2 } }, asked[1].itemClassFilters)
    end)

    it("are held to the rule for what is no gear: half the usual price, sold often", function()
      assert.is_true(roundWith(5000, 1500))
      local r = GC.ForeverDeals.LiveRow(SLIME)
      assert.same({ "market", 10000, 5000 }, { r.forever, r.refUnit, r.unitPrice })
      assert.is_nil(r.version)
      assert.is_nil(GC.ForeverDeals.LiveRow(KITTEN))         -- 34 a week: not sold often enough
      assert.is_nil(state.versionReads)                      -- no version is asked for
    end)

    it("over half the usual price are no row", function()
      assert.is_true(roundWith(5001, 9000))
      assert.is_nil(GC.ForeverDeals.LiveRow(SLIME))
    end)

    it("get their Check on the next turn, and leave once a round no longer sees the lot", function()
      assert.is_true(roundWith(4000, 9000))
      assert.is_true(turn())
      assert.equal(SLIME, checked[1].itemID)
      assert.is_true(roundWith(9000, 9000))
      assert.is_nil(GC.ForeverDeals.LiveRow(SLIME))
    end)

    it("are read with no gear ticked, and no ring of gear goes with them", function()
      GC.ForeverGearFlips = { Sighting = function() return nil end }
      GC.Data.ForeverGearRule = function() return { holdDays = 5 } end
      GC.Data.ForeverGear = function() return nil end
      state.prefs = { itemsKinds = { weapons = false, cloth = false, leather = false, mail = false, rest = false } }
      assert.is_true(roundWith(4000, 9000))
      for _, query in ipairs(sent) do
        assert.is_false(isRing(query))
        assert.is_true(petsOf(query))
      end
      assert.is_not_nil(GC.ForeverDeals.LiveRow(SLIME))
      assert.is_true(turn())             -- its Check, ahead of the next page
      assert.equal(SLIME, checked[1].itemID)
      -- One page is the whole round: the next waits five seconds, not half of one.
      local n = #sent
      for _ = 1, 9 do advance(0.5) end
      assert.equal(n, #sent)
      advance(0.5)
      assert.equal(n + 1, #sent)
    end)

    it("are skipped when unticked", function()
      state.prefs = { itemsKinds = { pets = false } }
      assert.is_true(roundWith(4000, 9000))
      for _, query in ipairs(sent) do assert.is_false(petsOf(query)) end
      assert.is_nil(GC.ForeverDeals.LiveRow(SLIME))
    end)
  end)

  -- Two versions of one item, each under what it sells for: a row, a Check and a journal line each.
  describe("two versions of one item under what they sell for", function()
    local MONKEY, BEAR = "15210:12729", "15210:12730"
    before_each(function()
      helper.loadModule("Core/ForeverItemMarket.lua", GC)
      local versions = { [14299] = "12729", [14300] = "12730" }
      GC.Buy = { _VersionOfKey = function(_, lot) return versions[lot.itemSuffix] end }
      local median = { ["12729"] = 6000, ["12730"] = 5000 }
      GC.Data = {
        ForeverVersionsKnown = function() return true end,
        ForeverVersionTop = function(id) return id == 15210 and 6000 or nil end,
        ForeverVersionSales = function(_, version)
          return { units = 14, sales = 14, median = median[version], p25 = median[version] - 500, perDay = 2, hours = 168 }
        end,
        ForeverSales = function() return nil end,
      }
      vendor[15210] = 300
      advance(2.25)
      answer({ row(15210, 16, 14299, 2000, 1), row(15210, 16, 14300, 1500, 1) }, false, true)
    end)

    local function names()
      local out = {}
      for _, r in ipairs(GC.ForeverDeals.Rows()) do out[GC.ForeverDeals.KeyOf(r)] = r.unitPrice end
      return out
    end

    it("are Checked one after the other, and each answer is written to its own find", function()
      assert.same({ [MONKEY] = 2000, [BEAR] = 1500 }, names())
      for _ = 1, 4 do turn(); answer({}, false) end
      local keys = {}
      for _, r in ipairs(checked) do keys[GC.ForeverDeals.KeyOf(r)] = r.keySuffix end
      assert.same({ [MONKEY] = 14299, [BEAR] = 14300 }, keys)
      assert.equal(2, #checked)
      S._GearOutcome(15210, { candidate = { auctionID = 1 } }, 1, MONKEY)
      S._GearOutcome(15210, { reasons = { "price_rose" } }, 1, BEAR)
      local said = {}
      for _, line in ipairs(GC.db.foreverGearLoop.hits) do said[line:match(" (%S+) ")] = line:match("=(%S+)$") end
      assert.same({ ["15210/16/14299"] = "armed", ["15210/16/14300"] = "refused:price_rose" }, said)
    end)

    -- The owner's save, 2026-12-17: 156 finds in a round of 144 s and a Check a second, so each waited
    -- 25 to 30 s for its own, the 80 silver ones behind the 6 silver ones that came before them.
    it("of the finds waiting, the one that makes the most is Checked first, and of equals the oldest", function()
      vendor[7001], vendor[7002], vendor[7003] = 1000, 1000, 9000
      answer({ row(7001, 20, 0, 900, 1), row(7002, 20, 0, 900, 1) }, false)
      clock = clock + 5
      answer({ row(7003, 20, 0, 900, 1) }, false)
      for _ = 1, 10 do turn(); answer({}, false) end
      local order = {}
      for _, r in ipairs(checked) do order[#order + 1] = GC.ForeverDeals.KeyOf(r) end
      assert.same({ 7003, MONKEY, BEAR, 7001, 7002 }, order)
    end)

    it("one bought leaves the other on the board, at the round's end too", function()
      GC.ForeverDeals.Bought(15210, 1, GC.ForeverDeals.LiveRow(MONKEY))
      assert.same({ [BEAR] = 1500 }, names())
      assert.is_true(endRoundWith())
      assert.same({ [BEAR] = 1500 }, names())
    end)

    it("both leave once a whole round lists neither", function()
      assert.is_true(endRoundWith())
      assert.same({ [MONKEY] = 2000, [BEAR] = 1500 }, names())
      assert.is_true(endRoundWith())
      assert.same({}, names())
    end)
  end)

  -- A version that sells often is a deal at a higher share of its median than a slower one.
  describe("a key at 48% of what its version sells for", function()
    for sales, shown in pairs({ [15] = true, [14] = false }) do
      it(("sold %d times a week is %s"):format(sales, shown and "a row" or "none"), function()
        helper.loadModule("Core/ForeverItemMarket.lua", GC)
        GC.Buy = { _VersionOfKey = function() return "12729" end }
        GC.Data = {
          ForeverVersionsKnown = function() return true end,
          ForeverVersionTop = function(id) return id == 15210 and 6000 or nil end,
          ForeverVersionSales = function()
            return { units = sales, sales = sales, median = 6000, p25 = 5500, perDay = sales / 7, hours = 168 }
          end,
          ForeverSales = function() return nil end,
        }
        vendor[15210] = 300
        advance(2.25)
        answer({ row(15210, 16, 14299, 2880, 1) }, false, true)
        local r = GC.ForeverDeals.LiveRow(15210)
        assert.equal(shown and 2880 or nil, r and r.unitPrice)
      end)
    end
  end)

  -- A version worth 10g and more, of a green piece alone: what the client does not say the quality of
  -- is left for a later round.
  describe("a key far under a dear version's price", function()
    for name, case in pairs({ ["green"] = { 2, 70000, true }, ["blue"] = { 3, 70000, false },
        ["of a quality not known yet"] = { nil, 70000, false }, ["green, but over 40%"] = { 2, 80100, false } }) do
      it(name .. (case[3] and " is a row" or " is none"), function()
        helper.loadModule("Core/ForeverItemMarket.lua", GC)
        GC.Buy = { _VersionOfKey = function() return "12761" end }
        GC.Data = {
          ForeverVersionsKnown = function() return true end,
          ForeverVersionTop = function(id) return id == 15210 and 200000 or nil end,
          ForeverVersionSales = function()
            return { units = 20, sales = 20, median = 200000, p25 = 180000, perDay = 20 / 7, hours = 168 }
          end,
          ForeverSales = function() return nil end,
        }
        GC.ForeverValue.CachedQuality = function() return case[1] end
        vendor[15210] = 8000
        advance(2.25)
        answer({ row(15210, 16, 14299, case[2], 1) }, false, true)
        local r = GC.ForeverDeals.LiveRow(15210)
        assert.equal(case[3] and case[2] or nil, r and r.unitPrice)
        if case[3] then assert.same({ 200000, 160000 }, { r.refUnit, r.exitUnit }) end
      end)
    end
  end)

  -- goldcap.gg's gear flips (GCF1's G, Core/ForeverGearFlips.lua): the screen asks G first, by its
  -- own window (5% of the usual price up to the buy line), any suffix and no version read.
  describe("a key of a piece the gear flips buy", function()
    local held
    before_each(function()
      helper.loadModule("Core/Flips.lua", GC)
      helper.loadModule("Core/ForeverItemMarket.lua", GC)
      helper.loadModule("Core/Holdings.lua", GC)
      state.versionReads = 0
      held = {}
      GC.Buy = { _VersionOfKey = function()
        state.versionReads = state.versionReads + 1
        return "12729"
      end }
      GC.Data = {
        ForeverGear = function(id)
          return id == 30001 and { usual = 2000000, buy = 1400000, post = 1900000 } or nil
        end,
        ForeverGearRule = function() return { buyPct = 70, postPct = 95, holdDays = 5 } end,
        -- Versions told apart, and the item's dearest version cheap enough for the "Under market"
        -- rule to look at a 50s lot: what a gear flip is screened ahead of.
        ForeverVersionsKnown = function() return true end,
        ForeverVersionTop = function(id) return id == 30001 and 20000 or nil end,
        ForeverVersionSales = function()
          return { units = 14, sales = 14, median = 20000, p25 = 19000, perDay = 2, hours = 168 }
        end,
        ForeverSales = function() return nil end,
      }
      GC.ForeverScan.Root = function() return {} end
      helper.loadModule("Core/ForeverGearFlips.lua", GC)
      GC.ForeverGearFlips.Char = function() return "Aya-Firemaw" end
      GC.ForeverGearFlips.CountOf = function(id) return held[id] or 0 end
      vendor[30001] = 1991
      advance(2.25)
    end)

    -- ClickUp 1an60e00aga: while G lists pieces, a ring of the blue and purple gear goes before each
    -- part, and the gear flips are its own.
    it("rings the blue and purple gear before each part of gear, not before pets, then starts over", function()
      assert.is_true(isRing(sent[1]))
      assert.same({ 9, 10 }, sent[1].filters)
      assert.same({ { classID = 2 }, { classID = 4 } }, sent[1].itemClassFilters)
      answer({}, true, true)
      local order = {}
      for _ = 1, 11 do
        advance(0.75)
        local q = sent[#sent]
        order[#order + 1] = isRing(q) and "ring" or (classOf(q) == 2 and "weapons" or classOf(q) == 15 and "pets"
          or tostring(q.itemClassFilters[1].subClassID))
        answer({}, true, true)
      end
      assert.same({ "weapons", "ring", "1", "ring", "2", "ring", "3", "ring", "0", "pets", "ring" }, order)
      assert.equal(1, #GC.db.foreverGearLoop.rounds)
    end)

    -- The kinds menu on ITEMS (Core/ForeverKinds.lua): the ring reads the ticked gear alone.
    it("rings only the ticked classes and subclasses, with the same qualities", function()
      state.prefs = { itemsKinds = { weapons = false, leather = false, mail = false, rest = false } }
      advance(0.25)                       -- the change gives the round up, the ring on the wire too
      answer({}, true, true)              -- its answer, late: no ring's
      for _ = 1, 12 do advance(0.25) end  -- the rest after a round given up
      local q = sent[#sent]
      assert.is_true(isRing(q))
      assert.same({ 9, 10 }, q.filters)
      assert.same({ { classID = 4, subClassID = 1 } }, q.itemClassFilters)
      answer({}, true, true)
      advance(0.75)
      assert.is_false(isRing(sent[#sent]))
      assert.same({ { classID = 4, subClassID = 1 } }, sent[#sent].itemClassFilters)
    end)

    -- One ring's keys, so a round of the whole gear (a ring before each of five parts) and a round
    -- of cloth alone (one ring) compare: the in-game check reads the second against the first.
    it("writes the keys of the round's last whole ring in its line", function()
      answer({ row(30001, 30, 0, 3000000, 1), row(30002, 30, 0, 3000000, 1), row(30003, 30, 0, 3000000, 1) },
        true, true)                       -- the first ring: three keys
      for _ = 1, 10 do
        advance(0.75)
        if isRing(sent[#sent]) then
          answer({ row(30001, 30, 0, 3000000, 1), row(30002, 30, 0, 3000000, 1) }, true, true)
        else
          answer({}, true, true)
        end
      end
      assert.equal(1, #GC.db.foreverGearLoop.rounds)
      assert.matches("^%d+ [%d.]+ %d+ %d+ %d+ %d+ %d+ %d+ 2$", GC.db.foreverGearLoop.rounds[1])
    end)

    it("is a gear flip row the ring sees in the window, any suffix, with no version read, its Check on that key", function()
      answer({ row(30001, 60, 14299, 1300000, 1), row(30001, 60, 14300, 7000, 1) }, false, true)
      assert.equal(0, state.versionReads)   -- the ring judges the gear flips alone
      local r = GC.ForeverDeals.LiveRow(30001)
      assert.same({ "gearflip", 1300000, 1400000, 2000000, 14299 }, { r.forever, r.unitPrice, r.ceiling, r.refUnit, r.keySuffix })
      local key = GC.KeyPoll.VariantKeyFor(S._named[30001].entry, 0)
      assert.equal(14299, key.itemSuffix)
      assert.is_true(turn())
      assert.matches("^50000 30001/60/14299 1300000 g2000000 [%d.]+ ring$", GC.db.foreverGearLoop.hits[1])
      assert.same({ since = 50000, finds = 1, only = 0 }, GC.db.foreverGearLoop.ring)
    end)

    -- 2026-12-08: a vendor price kept from an earlier session may be from before a hotfix. A piece
    -- in the window waits on the client's own; its answer is read when it comes, while the client
    -- holds the item, and the next read sees the piece.
    it("waits on the vendor price the client gives this session, reads it at the event, then is a row", function()
      state.unanswered = { [30001] = true }
      answer({ row(30001, 60, 14299, 1300000, 1) }, false, true)
      assert.is_nil(GC.ForeverDeals.LiveRow(30001))
      state.unanswered = nil
      GC.ForeverDeals.OnItemInfo(30001)          -- GET_ITEM_INFO_RECEIVED
      assert.equal(30001, state.kept)
      assert.is_true(turn())
      answer({ row(30001, 60, 14299, 1300000, 1) }, true)
      assert.equal("gearflip", GC.ForeverDeals.LiveRow(30001).forever)
    end)

    it("is a gear flip row of a whole read too, and leaves a key outside the window to the item's other rules", function()
      answer({}, true, true)                                     -- the ring, before the lot was up
      advance(0.75)
      answer({ row(30001, 60, 14300, 7000, 1) }, false, true)    -- weapons
      assert.equal("market", GC.ForeverDeals.LiveRow(30001).forever)
      answer({ row(30001, 60, 14299, 1300000, 1) })
      local r = GC.ForeverDeals.LiveRow(30001)
      assert.same({ "gearflip", 1300000, 14299 }, { r.forever, r.unitPrice, r.keySuffix })
      assert.is_true(turn())
      assert.matches("^50000 30001/60/14299 1300000 g2000000 [%d.]+$", GC.db.foreverGearLoop.hits[1]) -- not the ring's
      assert.is_nil(GC.db.foreverGearLoop.ring)
    end)

    it("offers nothing of an item while a piece is held, under market or in the window", function()
      held[30001] = 1
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring
      advance(0.75)
      answer({ row(30001, 60, 14299, 1300000, 1), row(30001, 60, 14300, 7000, 1) }, false, true)
      assert.is_nil(GC.ForeverDeals.LiveRow(30001))
      assert.equal(0, state.versionReads)
    end)

    it("settles a round on the gear flip when it makes the most", function()
      answer({}, true, true)                                     -- the ring
      advance(0.75)
      answer({ row(30001, 60, 14299, 1300000, 1) }, false, true)
      turn(); turn()                                             -- the Check, then the next page
      answer({ row(30001, 60, 14300, 7000, 1) }, true)           -- weapons read whole
      assert.is_true(endRoundWith())
      assert.equal("gearflip", GC.ForeverDeals.LiveRow(30001).forever)
      assert.matches("^%d+ [%d.]+ %d+ %d+ %d+ %d+ 1 0 %d+$", GC.db.foreverGearLoop.rounds[1]) -- with the finds under market
    end)

    -- A lot only the ring saw, after the whole read of its part: the round's end keeps it, with no
    -- second Check, rather than dropping it for the next ring to put back.
    it("keeps a lot only a later ring saw at the round's end, and checks it once", function()
      answer({}, true, true)                                     -- the ring before weapons
      advance(0.75)
      answer({}, true, true)                                     -- weapons, without it
      advance(0.75)
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring before cloth sees it
      assert.is_true(turn())
      assert.equal(1, #checked)
      assert.is_true(endRoundWith(function(q)
        return isRing(q) and { row(30001, 60, 14299, 1300000, 1) } or nil
      end))
      assert.equal("gearflip", GC.ForeverDeals.LiveRow(30001).forever)
      turn(); turn()
      assert.equal(1, #checked)
    end)

    it("lets a ring's lot go once a later whole read of its part no longer lists it, and counts it the ring's only", function()
      _G.C_Item.GetItemInfoInstant = function(id) return id, "Weapon", "Swords", "", 0, 2, 7 end
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring before weapons sees it
      assert.is_true(turn())                                     -- its Check goes first
      advance(0.75)
      assert.same({ { classID = 2 } }, sent[#sent].itemClassFilters)
      answer({}, true, true)                                     -- weapons read whole: gone
      assert.same({ since = 50000, finds = 1, only = 1 }, GC.db.foreverGearLoop.ring)
      assert.is_true(endRoundWith())
      assert.is_nil(GC.ForeverDeals.LiveRow(30001))
    end)

    it("does not count a ring's lot the whole read of its part still lists", function()
      _G.C_Item.GetItemInfoInstant = function(id) return id, "Weapon", "Swords", "", 0, 2, 7 end
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring before weapons
      assert.is_true(turn())
      advance(0.75)
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- weapons still list it
      assert.same({ since = 50000, finds = 1, only = 0 }, GC.db.foreverGearLoop.ring)
    end)

    -- ClickUp 1an60e0083n: where the gear flips' lots are lost (Loop.NoteGear).
    describe("the gear flips' count", function()
      local function gear() return GC.db.foreverGearLoop and GC.db.foreverGearLoop.gear or {} end

      it("counts a find, its Check and what came of it, each once however often it comes", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring sees it
        assert.same({ since = 50000, rings = 1, found = 1 }, gear())
        assert.is_true(turn())
        S._GearOutcome(30001, { reasons = { "cheaper_lots_up" } }, 1)
        S._GearOutcome(30001, { reasons = { "cheaper_lots_up" } }, 1)   -- the player's own Check of it
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = GC.ForeverDeals.LiveRow(30001).postUnit }, 1)
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = GC.ForeverDeals.LiveRow(30001).postUnit }, 1)
        GC.ForeverDeals.Bought(30001, 1)
        assert.same({ since = 50000, rings = 1, found = 1, checked = 1, ["refused:cheaper_lots_up"] = 1, armed = 1,
          bought = 1 }, gear())
      end)

      -- Its Check priced it under another copy of the piece: a buy the board's own post did not make.
      it("counts a find armed to be posted under another copy, and not one armed at its post", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)
        assert.is_true(turn())
        local post = GC.ForeverDeals.LiveRow(30001).postUnit
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = post }, 1)
        assert.is_nil(gear().under)
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = post - 100 }, 1)
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = post - 100 }, 1)
        assert.same({ 1, 1 }, { gear().armed, gear().under })
      end)

      it("counts a find whose Check found no lot", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)
        assert.is_true(turn())
        S._GearOutcome(30001, { reasons = { "book_exhausted" } }, 0)
        assert.equal(1, gear().gone)
      end)

      it("counts a find let go before its Check: its row left the board", function()
        local checkNow = S._CheckNow
        S._CheckNow = function() return false end                  -- no Check can go out meanwhile
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the ring sees it
        assert.is_true(endRoundWith())                             -- a round with no word of it
        assert.is_nil(GC.ForeverDeals.LiveRow(30001))
        S._CheckNow = checkNow
        turn()
        assert.equal(0, #checked)
        assert.same({ 1, 1 }, { gear().found, gear().left })
        assert.is_nil(gear().checked)
      end)

      it("counts a find let go before its Check: it waited too long", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)
        state.scanBusy = true                                      -- the loop stands down
        advance(GC.ForeverGearLoop.C.HIT_WAIT_SECONDS + 1)
        state.scanBusy = false
        turn()
        assert.equal(0, #checked)
        assert.equal(1, gear().late)
      end)

      it("counts nothing of a gear flip row the loop did not find", function()
        local flip = GC.ForeverGearFlips.Sighting(30001, 1300000, wall)
        assert.equal("new", GC.ForeverDeals.LiveGearFlip(30001, 1300000, 1, flip, wall))
        S._GearOutcome(30001, { candidate = { auctionID = 1 }, exitUnit = GC.ForeverDeals.LiveRow(30001).postUnit }, 1)
        assert.is_nil(gear().armed)
      end)

      -- A /reload empties the board (Loop.GearFind's own spec); here the row leaves it and comes back.
      it("counts a lot found again as again, and its steps once", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)
        assert.is_true(turn())
        S._GearOutcome(30001, { reasons = { "cheaper_lots_up" } }, 1)
        assert.is_true(endRoundWith())                             -- a round with no word of it
        assert.is_nil(GC.ForeverDeals.LiveRow(30001))
        advance(0.75)
        answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)  -- the next ring sees it again
        turn()
        assert.equal(2, #checked)
        S._GearOutcome(30001, { reasons = { "cheaper_lots_up" } }, 1)
        local g = gear()
        assert.same({ 1, 1, 1, 1 }, { g.found, g.again, g.checked, g["refused:cheaper_lots_up"] })
        assert.is_nil(g.left)
      end)

      -- Added as it goes, so a /reload or a logout with the auction house open loses little.
      it("counts the time the auction house stood open while G listed pieces", function()
        advance(20)
        assert.is_nil(gear().open)
        advance(40)
        assert.equal(62, gear().open)                              -- opened at the clock's 100
        advance(5.5)
        state.onEvent(nil, "AUCTION_HOUSE_CLOSED")
        assert.equal(67, gear().open)
        state.onEvent(nil, "AUCTION_HOUSE_CLOSED")                 -- closed twice: counted once
        assert.equal(67, gear().open)
      end)

      it("counts no time without G", function()
        GC.Data.ForeverGearRule = function() return nil end
        advance(60)
        state.onEvent(nil, "AUCTION_HOUSE_CLOSED")
        assert.is_nil(gear().open)
      end)
    end)

    it("does not count a ring's lot the player bought", function()
      _G.C_Item.GetItemInfoInstant = function(id) return id, "Weapon", "Swords", "", 0, 2, 7 end
      answer({ row(30001, 60, 14299, 1300000, 1) }, true, true)
      assert.is_true(turn())
      GC.ForeverDeals.Bought(30001, 1)
      advance(0.75)
      answer({}, true, true)
      assert.equal(0, GC.db.foreverGearLoop.ring.only)
    end)

    -- The Check searches one key, and WoW: Forever files a random-suffix piece under one key per
    -- suffix: the other keys' cheapest lots are the browse's, kept for it (GC.Sniper._GearOtherKeyFloor).
    describe("its other keys", function()
      local own = { itemID = 30001, itemLevel = 60, itemSuffix = 14299, battlePetSpeciesID = 0 }
      local function floor() return S._GearOtherKeyFloor(30001, own) end

      it("are kept from the first page on, one read before the gear flip's own too, the cheapest answered", function()
        answer({ row(30001, 60, 14300, 1600000, 1), row(2140, 11, 0, 400, 1) }, false, true)
        answer({ row(30001, 60, 14299, 1300000, 1), row(30001, 60, 14301, 1700000, 1) })
        assert.equal("gearflip", GC.ForeverDeals.LiveRow(30001).forever)
        assert.equal(1600000, floor())
        -- The key searched is left out, whichever it is; a level of 0 names none.
        assert.equal(1300000, S._GearOtherKeyFloor(30001, { itemID = 30001, itemLevel = 60, itemSuffix = 14300 }))
        assert.equal(1600000, S._GearOtherKeyFloor(30001, { itemID = 30001, itemLevel = 0, itemSuffix = 14299 }))
        assert.is_nil(S._GearOtherKeyFloor(30001, nil))
        -- Only an item G lists is kept.
        assert.is_nil(S._GearOtherKeyFloor(2140, { itemID = 2140, itemLevel = 11, itemSuffix = 14300 }))
      end)

      -- The Check of a piece with suffixes passes only on a whole read of the item's class begun
      -- 160 s ago at most (GC.Sniper._GearMarketFresh): before one, or once it is older, it waits.
      it("are fresh once their class is read whole, for 160 s from that read's start", function()
        answer({ row(30001, 60, 14300, 1600000, 1) }, false, true) -- weapons, half read
        assert.is_false(S._GearMarketFresh(30001))
        turn()
        answer({}, true)                                           -- weapons read whole
        assert.is_true(S._GearMarketFresh(30001))
        assert.equal(1600000, floor())
        advance(159.5)                      -- the weapons query went out at the clock's 102.25
        assert.is_true(S._GearMarketFresh(30001))
        advance(1)
        assert.is_false(S._GearMarketFresh(30001))
        assert.is_false(S._GearMarketFresh(2140))                 -- an item G does not list
      end)

      it("ask a Check that waited for them again once their class is read whole", function()
        answer({ row(30001, 60, 14299, 1300000, 1) }, false, true) -- the gear flip, its class half read
        assert.is_true(turn())                                     -- its Check
        assert.equal(1, #checked)
        S._GearOutcome(30001, { reasons = { "market_unread" }, waiting = true }, 1)
        turn()                                                     -- the next page
        answer({}, true)                                           -- weapons read whole
        assert.is_true(turn())
        assert.equal(2, #checked)
        assert.equal(30001, checked[2].itemID)
      end)

      it("still count after rounds given up, until their class is read whole again", function()
        answer({ row(30001, 60, 14300, 1600000, 1) }, false, true)
        state.scanBusy = true; advance(6)   -- the loop stands down: the round is given up
        state.scanBusy = false; advance(2.25)
        state.scanBusy = true; advance(6)
        state.scanBusy = false; advance(2.25)
        assert.equal(3, S._gear.round)
        assert.equal(1600000, floor())
        answer({}, true, true)              -- weapons read whole without it
        assert.is_nil(floor())
      end)

      it("leave once their class is read whole without them, and when the auction house closes", function()
        answer({ row(30001, 60, 14300, 1600000, 1) }, true, true) -- weapons read whole
        advance(0.75)
        answer({}, true, true)                                     -- armor: the round ends
        assert.equal(1600000, floor())
        advance(0.75)
        answer({ row(30001, 60, 14302, 1800000, 1) }, true, true) -- the next round's weapons
        assert.equal(1800000, floor())
        state.onEvent(nil, "AUCTION_HOUSE_CLOSED")
        assert.is_nil(floor())
      end)

      it("are kept for nothing without G", function()
        GC.Data.ForeverGear = function() return nil end
        answer({ row(30001, 60, 14300, 1600000, 1) }, false, true)
        assert.is_nil(floor())
      end)
    end)
  end)

  it("closing the auction house ends the round and forgets what waited", function()
    advance(2.25)
    answer({ row(3021, 20, 0, 2200, 1) }, false, true)
    state.onEvent(nil, "AUCTION_HOUSE_CLOSED")
    assert.is_false(S._GearTurn(false))
    assert.is_false(S._GearBrowse())
    assert.equal(0, #checked)
  end)

  it("lets a lot its Check would buy ring once in ten seconds, and spends the gap only on a bell that plays", function()
    local sniper = { sound = true }
    assert.is_true(S._GearRingDue(sniper))
    advance(9)
    assert.is_false(S._GearRingDue(sniper))
    assert.is_true(S._GearRingDue({ sound = false }))  -- no bell: nothing to hold back
    advance(1)
    assert.is_true(S._GearRingDue(sniper))
  end)

  describe("retail", function()
    it("has the two hooks as no-ops in the shared file, and loads neither Forever file", function()
      local sniper = assert(io.open("GoldCap/UI/SniperFrame.lua")):read("*a")
      assert.is_not_nil(sniper:find("function GC.Sniper._GearTurn() return false end", 1, true))
      assert.is_not_nil(sniper:find("function GC.Sniper._GearBrowse() return false end", 1, true))
      assert.is_not_nil(sniper:find("function GC.Sniper._GearRingDue() return true end", 1, true))
      local toc = assert(io.open("GoldCap/GoldCap.toc")):read("*a")
      assert.is_nil(toc:find("GearLoop", 1, true))
    end)
  end)
end)
