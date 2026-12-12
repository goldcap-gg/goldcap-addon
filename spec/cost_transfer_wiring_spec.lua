require("spec.spec_helper") -- the loadfile that leaves GoldCap/Libs out
local Post = require("spec.support.mail_send")
local realPrint = print

-- A purchase's cost follows what one of the player's characters mails another, through the real
-- Core/Init.lua of each game's TOC. The SendMail hook reads the Send Mail tab and the locked bag slot
-- of each attachment (Core/HoldingsRecord.lua), MAIL_SEND_SUCCESS parks the cost (Core/Acquisitions.lua
-- Park), and the character the mail was addressed to claims it once, at its next login (Claim), from
-- its own save or from the lots the Companion carries over from another WoW account
-- (GoldCap_AppData.transfers). The bags and the Send Mail tab are spec/support/mail_send.lua's double,
-- shaped as the mail probe of 07.12 read both games: the links, the locks and the ItemKeys below are
-- the ones it recorded.
describe("cost by mail, wired", function()
  local NOW = 1796661574 -- the owner's send of 07.12
  local REGION = "eu"
  local TOCS = { retail = "GoldCap/GoldCap.toc", forever = "GoldCap/GoldCap_Camelot.toc" }

  local MEOLIS = { game = "retail", name = "Meolis", guid = "Player-1084-0A000001", key = "Meolis-Tarren Mill" }
  local VEOLIS = { game = "retail", name = "Veolis", guid = "Player-1084-0A000002", key = "Veolis-Tarren Mill" }
  local SCORPY = { game = "forever", name = "Meolys", surname = "Scorpy", guid = "Player-6949-00C1ADCA",
    key = "Meolys Scorpy-6949" }
  local YUP = { game = "forever", name = "Meolys", surname = "Yup", guid = "Player-6949-00C1ADCB",
    key = "Meolys Yup-6949" }

  -- Items as the probe read them: the link each client wrote, and the ItemKey of the stack's slot.
  local GOLDCLOVER = { id = 108352, name = "Goldclover Leaf", commodity = true,
    link = "|cnIQ1:|Hitem:108352::::::::90:259:::::::::|h[Goldclover Leaf]|h|r" }
  local WARMACE = { id = 258950, name = "Tarnished Dawnlit Warmace", commodity = false, level = 266,
    link = "|cnIQ3:|Hitem:258950::::::::90:259::25:2:12817:6652:1:28:5381:::::|h[Tarnished Dawnlit Warmace]|h|r" }
  local GLOVES = { id = 9861, name = "Archer's Gloves of Strength", commodity = false, level = 35, suffix = 14312,
    link = "|cnIQ2:|Hitem:9861::::::::20:1488:::1:12732::::::|h[Archer's Gloves of Strength]|h|r" }
  local GLOVES_AGILITY = { id = 9861, name = "Archer's Gloves of Agility", commodity = false, level = 35,
    suffix = 14310, link = "|cnIQ2:|Hitem:9861::::::::20:1488:::1:12730::::::|h[Archer's Gloves of Agility]|h|r" }
  -- The same link as GLOVES under another ItemKey: only the slot's lock tells the two apart.
  local GLOVES_TWIN = { id = 9861, name = "Archer's Gloves of Strength", commodity = false, level = 35,
    suffix = 14311, link = GLOVES.link }
  local KNIFE = { id = 2140, name = "Carving Knife of Healing", commodity = false, level = 11, suffix = 14315,
    link = "|cnIQ2:|Hitem:2140::::::::20:1488:::1:12920::::::|h[Carving Knife of Healing]|h|r" }

  local function keyOf(item)
    if item.commodity then return "commodity:" .. item.id end
    return ("item:%d:%d:%d:0"):format(item.id, item.level, item.suffix or 0)
  end

  -- A bag stack as GetContainerItemInfo answers it.
  local function stack(item, n)
    return { itemID = item.id, itemName = item.name, stackCount = n, iconFileID = 1, hyperlink = item.link,
      isBound = false, isLocked = false, quality = 1 }
  end

  -- `contents` = { { bag, slot, item, n } }: the bags (16 slots each, the reagent bag 30) and the
  -- ItemKey of each gear slot.
  local function bagsOf(contents)
    local bags, sizes, itemKeys = {}, {}, {}
    for _, bag in ipairs({ 0, 1, 2, 3, 4, 5 }) do
      bags[bag], sizes[bag] = {}, bag == 5 and 30 or 16
    end
    for _, c in ipairs(contents) do
      bags[c[1]][c[2]] = stack(c[3], c[4])
      if not c[3].commodity then
        itemKeys[c[1] .. ":" .. c[2]] = { itemLevel = c[3].level, itemSuffix = c[3].suffix or 0 }
      end
    end
    return Post.new({ bags = bags, sizes = sizes, itemKeys = itemKeys })
  end

  -- What SavedVariables keep of a table: what the client writes at logout and reads at the next login.
  local function savedCopy(v)
    if type(v) ~= "table" then
      return (type(v) == "string" or type(v) == "number" or type(v) == "boolean") and v or nil
    end
    local out = {}
    for k, x in pairs(v) do
      if type(k) ~= "function" and type(k) ~= "table" then out[k] = savedCopy(x) end
    end
    return out
  end

  local rig

  -- A login of `char`: every file of the game's TOC, the save, ADDON_LOADED, the loading screen.
  -- opts = { post, save, appData, now, surname }: the bags and Send Mail tab, the saved GoldCapDB,
  -- GoldCap_AppData, the clock, and on WoW: Forever the surname the client answers (false: none yet).
  local function login(char, opts)
    opts = opts or {}
    rig = { char = char, post = opts.post or bagsOf({}), now = opts.now or NOW }
    if opts.surname == nil then rig.surname = char.surname else rig.surname = opts.surname or nil end
    local function stubFrame()
      local f
      f = {
        RegisterEvent = function() end, RegisterUnitEvent = function() end, UnregisterEvent = function() end,
        SetScript = function(_, which, fn) if which == "OnEvent" then rig.onEvent = fn end end,
        SetSize = function() end, SetPoint = function() end, SetMovable = function() end,
        EnableMouse = function() end, RegisterForDrag = function() end,
        Show = function() end, Hide = function() end, IsShown = function() return false end,
        SetText = function() end, SetTexture = function() end, SetTextColor = function() end,
        SetJustifyH = function() end, SetWidth = function() end, SetScrollChild = function() end,
        StartMoving = function() end, StopMovingOrSizing = function() end,
        CreateFontString = function() return stubFrame() end,
        CreateTexture = function() return stubFrame() end,
        TitleText = { SetText = function() end },
        EnableMouseWheel = function() end, SetVerticalScroll = function() end,
        GetVerticalScroll = function() return 0 end, GetVerticalScrollRange = function() return 0 end,
        SetWordWrap = function() end, SetMaxLines = function() end,
        Enable = function() end, Disable = function() end,
        GetFontString = function() return nil end,
        SetResizable = function() end, SetResizeBounds = function() end,
        StartSizing = function() end, ClearAllPoints = function() end,
        GetPoint = function() return nil end, GetHeight = function() return 0 end,
        GetFrameLevel = function() return 1 end, SetFrameLevel = function() end,
        SetColorTexture = function() end, SetAllPoints = function() end,
        SetFont = function() return true end,
        SetHeight = function() end,
      }
      return f
    end
    local forever = char.game == "forever"
    local api = rig.post.api
    _G.CreateFrame = function() return stubFrame() end
    _G.UISpecialFrames, _G.SlashCmdList = {}, {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.GetTime = function() return 0 end
    _G.time = function() return rig.now end
    _G.RETRIEVING_DATA = "Retrieving data"
    _G.C_Timer = { After = function() end }
    -- The chat frame: GC.Print's lines (the Forever intro at the loading screen among them).
    rig.chat = {}
    _G.print = function(line) rig.chat[#rig.chat + 1] = line end
    _G.UnitName = function() return char.name end
    _G.UnitNameUnmodified = forever and function() return char.name, rig.surname end or nil
    _G.UnitGUID = function() return char.guid end
    _G.GetRealmName = function() return forever and "" or "Tarren Mill" end
    _G.UnitFactionGroup = function() return "Horde" end
    _G.GetCVar = function(k) if k == "portal" then return REGION end end
    _G.GetBuildInfo = forever and function() return "1.60.1", "71309", "Nov 1 2026", 16001 end or nil
    _G.C_Container = { GetContainerNumSlots = api.GetContainerNumSlots, GetContainerItemInfo = api.GetContainerItemInfo }
    _G.GetSendMailItem, _G.GetSendMailItemLink = api.GetSendMailItem, api.GetSendMailItemLink
    _G.ItemLocation = api.ItemLocation
    _G.C_AuctionHouse = { GetItemKeyFromItem = api.C_AuctionHouse.GetItemKeyFromItem,
      GetOwnedAuctions = function() return {} end, QueryOwnedAuctions = function() end }
    _G.SendMail = api.SendMail
    -- The client's own: the hook runs after the function, with its arguments.
    _G.hooksecurefunc = function(a, b, c)
      local t, name, hook = a, b, c
      if type(a) == "string" then t, name, hook = _G, a, b end
      local original = type(t) == "table" and t[name] or nil
      if type(original) ~= "function" then return end
      t[name] = function(...)
        original(...)
        hook(...)
      end
    end
    _G.GoldCap_AppData = opts.appData
    _G.GoldCapDB = nil
    rig.GC = {}
    local file = assert(io.open(TOCS[char.game], "r"))
    for rawLine in file:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        local chunk = assert(loadfile("GoldCap/" .. line:gsub("\\", "/")))
        chunk("GoldCap", rig.GC)
      end
    end
    file:close()
    -- The client hands the save over after the files and before ADDON_LOADED.
    _G.GoldCapDB = opts.save
    rig.onEvent(nil, "ADDON_LOADED", "GoldCap")
    rig.onEvent(nil, "PLAYER_ENTERING_WORLD", true, false)
    return rig
  end

  -- The session ends: what the client writes to disk.
  local function logout()
    return savedCopy(_G.GoldCapDB)
  end

  after_each(function()
    _G.CreateFrame, _G.UISpecialFrames, _G.SlashCmdList, _G.C_AddOns = nil, nil, nil, nil
    _G.GetTime, _G.time, _G.RETRIEVING_DATA, _G.C_Timer = nil, os.time, nil, nil
    _G.UnitName, _G.UnitNameUnmodified, _G.UnitGUID, _G.GetRealmName = nil, nil, nil, nil
    _G.UnitFactionGroup, _G.GetCVar, _G.GetBuildInfo = nil, nil, nil
    _G.C_Container, _G.GetSendMailItem, _G.GetSendMailItemLink, _G.ItemLocation = nil, nil, nil, nil
    _G.C_AuctionHouse, _G.SendMail, _G.hooksecurefunc = nil, nil, nil
    _G.GoldCap_AppData, _G.GoldCapDB, _G.GoldCap_MarketData = nil, nil, nil
    _G.SLASH_GOLDCAP1, _G.SLASH_GOLDCAP2 = nil, nil
    _G.print = realPrint
    rig = nil
  end)

  -- The player's own hands at the mailbox. `n` attaches part of the stack: split into the empty slot
  -- `into` first and attached from there, as Send to alts does.
  local function attach(bag, slot, n, into)
    local api = rig.post.api
    if n then
      api.SplitContainerItem(bag, slot, n)
      api.PickupContainerItem(into[1], into[2])
      bag, slot = into[1], into[2]
    end
    api.PickupContainerItem(bag, slot)
    api.ClickSendMailItemButton()
  end

  local function detach(index)
    rig.post.api.ClickSendMailItemButton(index, true)
  end

  local function send(to) _G.SendMail(to, "", "") end

  local function sent()
    rig.post:succeed()
    rig.onEvent(nil, "MAIL_SEND_SUCCESS")
  end

  local function failed()
    rig.post:fail()
    rig.onEvent(nil, "MAIL_FAILED")
  end

  -- A purchase on the books of the character logged in.
  local function bought(item, qty, total, acquiredAt, n)
    assert(rig.GC.Acquisitions.Record({ source = "auction_house", itemID = item.id, positionKey = keyOf(item),
      itemName = item.name, quantity = qty, total = total, acquiredAt = acquiredAt or (NOW - 86400),
      evidenceKey = ("buy:%d:%d:%d"):format(item.id, acquiredAt or 0, n or 1),
      character = rig.char.key, region = REGION }))
  end

  -- The save's own answer to whether each item is a commodity, as SELL's bag scan keeps it.
  local function known(items)
    _G.GoldCapDB.commodityByItem = _G.GoldCapDB.commodityByItem or {}
    for _, item in ipairs(items) do _G.GoldCapDB.commodityByItem[item.id] = item.commodity end
  end

  -- Units and copper on `char`'s books under `item`'s key.
  local function books(char, item)
    local qty, total = 0, 0
    for _, b in ipairs(rig.GC.Acquisitions.GetActive({ char = char.key, region = REGION })) do
      if b.positionKey == keyOf(item) then qty, total = qty + b.remainingQty, total + b.remainingTotal end
    end
    return { qty, total }
  end

  local function store() return _G.GoldCapDB.acquisitionTransfers end

  local function parked()
    local out = {}
    for _, lot in ipairs(store() and store().lots or {}) do
      out[#out + 1] = { to = lot.to, positionKey = lot.positionKey, qty = lot.qty, total = lot.total }
    end
    table.sort(out, function(a, b)
      if a.positionKey ~= b.positionKey then return a.positionKey < b.positionKey end
      return a.total < b.total
    end)
    return out
  end

  -- The cases a sender meets at the mailbox: what is in its bags and on its books, what the player
  -- does, the lots parked at the end and what each item's books hold then.
  local SENDS = {
    {
      name = "one of a stack of 150 moves one unit's cost",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 150 } },
      books = { { GOLDCLOVER, 150, 150 * 199907 } },
      play = function()
        attach(5, 24, 1, { 5, 28 })
        send("Veolis")
        sent()
      end,
      lots = { { to = "Veolis", positionKey = "commodity:108352", qty = 1, total = 199907 } },
      after = { { GOLDCLOVER, 149, 149 * 199907 } },
    },
    {
      name = "a farmed stack moves no cost: it has no batch",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 50 } },
      books = {},
      play = function()
        attach(5, 24)
        send("Veolis")
        sent()
      end,
      lots = {},
      after = { { GOLDCLOVER, 0, 0 } },
      refused = "no_cost",
    },
    {
      name = "bought and farmed units in one stack: only what the books hold moves",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 60 } },
      books = { { GOLDCLOVER, 10, 10 * 199907 } },
      play = function()
        attach(5, 24)
        send("Veolis")
        sent()
      end,
      lots = { { to = "Veolis", positionKey = "commodity:108352", qty = 10, total = 10 * 199907 } },
      after = { { GOLDCLOVER, 0, 0 } },
    },
    {
      name = "two stacks of one item in one mail, with a third left in the bags, move as one, oldest first",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 20 }, { 5, 25, GOLDCLOVER, 20 }, { 5, 26, GOLDCLOVER, 20 } },
      books = { { GOLDCLOVER, 20, 20 * 100, NOW - 3 * 86400 }, { GOLDCLOVER, 20, 20 * 200, NOW - 2 * 86400 },
        { GOLDCLOVER, 20, 20 * 300, NOW - 86400 } },
      play = function()
        attach(5, 24)
        attach(5, 25)
        send("Veolis")
        sent()
      end,
      lots = { { to = "Veolis", positionKey = "commodity:108352", qty = 20, total = 2000 },
        { to = "Veolis", positionKey = "commodity:108352", qty = 20, total = 4000 } },
      after = { { GOLDCLOVER, 20, 6000 } },
    },
    {
      name = "a commodity and a piece of gear in one mail move under their own keys",
      char = MEOLIS, items = { GOLDCLOVER, WARMACE },
      bags = { { 5, 24, GOLDCLOVER, 30 }, { 0, 4, WARMACE, 1 } },
      books = { { GOLDCLOVER, 30, 30 * 199907 }, { WARMACE, 1, 2500000 } },
      play = function()
        attach(0, 4)
        attach(5, 24, 10, { 5, 28 })
        send("Veolis-TarrenMill")
        sent()
      end,
      lots = { { to = "Veolis-TarrenMill", positionKey = "commodity:108352", qty = 10, total = 10 * 199907 },
        { to = "Veolis-TarrenMill", positionKey = "item:258950:266:0:0", qty = 1, total = 2500000 } },
      after = { { GOLDCLOVER, 20, 20 * 199907 }, { WARMACE, 0, 0 } },
    },
    {
      name = "MAIL_FAILED, then a resend that goes, parks once",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 38 } },
      books = { { GOLDCLOVER, 38, 38 * 199907 } },
      play = function()
        attach(5, 24)
        send("Veolis")
        failed()
        send("Veolis")
        sent()
      end,
      lots = { { to = "Veolis", positionKey = "commodity:108352", qty = 38, total = 38 * 199907 } },
      after = { { GOLDCLOVER, 0, 0 } },
    },
    {
      name = "MAIL_CLOSED before the answer parks nothing",
      char = MEOLIS, items = { GOLDCLOVER },
      bags = { { 5, 24, GOLDCLOVER, 38 } },
      books = { { GOLDCLOVER, 38, 38 * 199907 } },
      play = function()
        attach(5, 24)
        send("Veolis")
        rig.onEvent(nil, "MAIL_CLOSED")
        sent()
      end,
      lots = {},
      after = { { GOLDCLOVER, 38, 38 * 199907 } },
    },
    {
      name = "Forever: a suffixed green mailed by full name moves under its suffix, not its unlocked twin's",
      char = SCORPY, items = { GLOVES, KNIFE },
      bags = { { 3, 4, GLOVES, 1 }, { 3, 5, GLOVES_AGILITY, 1 }, { 2, 1, KNIFE, 1 } },
      books = { { GLOVES, 1, 2095 }, { GLOVES_AGILITY, 1, 1900 }, { KNIFE, 1, 844 } },
      play = function()
        attach(3, 4)
        send("Meolys Yup")
        sent()
      end,
      lots = { { to = "Meolys Yup", positionKey = "item:9861:35:14312:0", qty = 1, total = 2095 } },
      after = { { GLOVES, 0, 0 }, { GLOVES_AGILITY, 1, 1900 }, { KNIFE, 1, 844 } },
    },
    {
      name = "Forever: the attached piece's own slot gives the key, not an unlocked one of the same link before it",
      char = SCORPY, items = { GLOVES },
      bags = { { 3, 1, GLOVES_TWIN, 1 }, { 3, 4, GLOVES, 1 } },
      books = { { GLOVES_TWIN, 1, 1800 }, { GLOVES, 1, 2095 } },
      play = function()
        attach(3, 4)
        send("Meolys Yup")
        sent()
      end,
      lots = { { to = "Meolys Yup", positionKey = "item:9861:35:14312:0", qty = 1, total = 2095 } },
      after = { { GLOVES, 0, 0 }, { GLOVES_TWIN, 1, 1800 } },
    },
    {
      name = "Forever: three attached and the first two taken back leave a list of one",
      char = SCORPY, items = { GLOVES, KNIFE },
      bags = { { 3, 4, GLOVES, 1 }, { 3, 5, GLOVES_AGILITY, 1 }, { 2, 1, KNIFE, 1 } },
      books = { { GLOVES, 1, 2095 }, { GLOVES_AGILITY, 1, 1900 }, { KNIFE, 1, 844 } },
      play = function()
        attach(3, 4)
        attach(3, 5)
        attach(2, 1)
        detach(1)
        detach(2)
        send("Meolys Yup")
        sent()
      end,
      lots = { { to = "Meolys Yup", positionKey = "item:2140:11:14315:0", qty = 1, total = 844 } },
      after = { { GLOVES, 1, 2095 }, { GLOVES_AGILITY, 1, 1900 }, { KNIFE, 0, 0 } },
    },
    {
      name = "Forever: a first name alone is refused by the client, no event comes, and nothing moves",
      char = SCORPY, items = { GLOVES },
      bags = { { 3, 4, GLOVES, 1 } },
      books = { { GLOVES, 1, 2095 } },
      play = function()
        attach(3, 4)
        send("Meolys")
      end,
      lots = {},
      after = { { GLOVES, 1, 2095 } },
    },
    {
      name = "Forever: a refused mail, then a corrected one that goes, parks once with the second's own data",
      char = SCORPY, items = { GLOVES, KNIFE },
      bags = { { 3, 4, GLOVES, 1 }, { 2, 1, KNIFE, 1 } },
      books = { { GLOVES, 1, 2095 }, { KNIFE, 1, 844 } },
      play = function()
        attach(3, 4)
        send("Meolys")
        detach(1)
        attach(2, 1)
        send("Meolys Yup")
        sent()
      end,
      lots = { { to = "Meolys Yup", positionKey = "item:2140:11:14315:0", qty = 1, total = 844 } },
      after = { { GLOVES, 1, 2095 }, { KNIFE, 0, 0 } },
    },
    {
      name = "Forever: a refused mail, then a letter with nothing attached that goes, parks nothing",
      char = SCORPY, items = { GLOVES },
      bags = { { 3, 4, GLOVES, 1 } },
      books = { { GLOVES, 1, 2095 } },
      play = function()
        attach(3, 4)
        send("Meolys")
        detach(1)
        send("Meolys Yup")
        sent()
      end,
      lots = {},
      after = { { GLOVES, 1, 2095 } },
    },
  }

  for _, case in ipairs(SENDS) do
    it(case.name, function()
      local contents = {}
      for _, c in ipairs(case.bags) do contents[#contents + 1] = c end
      login(case.char, { post = bagsOf(contents) })
      known(case.items)
      for i, b in ipairs(case.books) do bought(b[1], b[2], b[3], b[4], i) end
      case.play()
      assert.are.same(case.lots, parked())
      for _, a in ipairs(case.after) do
        assert.are.same({ a[2], a[3] }, books(case.char, a[1]), a[1].name)
      end
      if case.refused then
        assert.are.equal(case.refused, store().refused[#store().refused].reason)
      end
    end)
  end

  it("keeps holdings.sends[].items an item id mapped to a count, and the To field out of it", function()
    login(MEOLIS, { post = bagsOf({ { 5, 24, GOLDCLOVER, 20 }, { 5, 25, GOLDCLOVER, 18 }, { 0, 4, WARMACE, 1 } }) })
    known({ GOLDCLOVER, WARMACE })
    attach(5, 24)
    attach(0, 4)
    attach(5, 25)
    send("Veolis")
    sent()
    assert.are.same({ { from = MEOLIS.key, to = VEOLIS.key, region = REGION, at = NOW,
      items = { [GOLDCLOVER.id] = 38, [WARMACE.id] = 1 } } }, _G.GoldCapDB.holdings.sends)
  end)

  -- The owner's case of 07.12, one WoW account: Meolis mails Veolis 38 Goldclover Leaf.
  describe("Meolis mails Veolis 38 Goldclover Leaf", function()
    local UNIT, HELD = 199907, 188

    local function meolisSends()
      login(MEOLIS, { post = bagsOf({ { 5, 24, GOLDCLOVER, HELD } }) })
      known({ GOLDCLOVER })
      bought(GOLDCLOVER, HELD, HELD * UNIT)
      attach(5, 24, 38, { 5, 28 })
      send("Veolis")
      sent()
      return logout()
    end

    it("the cost leaves Meolis at the success", function()
      meolisSends()
      assert.are.same({ HELD - 38, (HELD - 38) * UNIT }, books(MEOLIS, GOLDCLOVER))
      assert.are.same({ { to = "Veolis", positionKey = "commodity:108352", qty = 38, total = 38 * UNIT } }, parked())
    end)

    it("Veolis claims it once at its next login, and SELL shows the cost", function()
      local save = meolisSends()
      login(VEOLIS, { save = save, now = NOW + 600, post = bagsOf({ { 5, 1, GOLDCLOVER, 38 } }) })
      assert.are.same({ 38, 38 * UNIT }, books(VEOLIS, GOLDCLOVER))
      assert.are.same({ HELD - 38, (HELD - 38) * UNIT }, books(MEOLIS, GOLDCLOVER))
      assert.are.same({}, store().lots)
      assert.are.equal(1, (function() local n = 0 for _ in pairs(store().claimed) do n = n + 1 end return n end)())
      rig.GC.SellCompose.Positions()
      local position
      for _, p in ipairs(rig.GC.SellState.positions) do
        if p.itemID == GOLDCLOVER.id then position = p end
      end
      assert.is_table(position, "no SELL row for Goldclover Leaf")
      assert.are.same({ "COMPLETE", 38, 38 * UNIT }, { position.coverage, position.knownQty, position.knownCost })
    end)

    it("a second login claims nothing", function()
      local save = meolisSends()
      login(VEOLIS, { save = save, now = NOW + 600 })
      local again = logout()
      login(VEOLIS, { save = again, now = NOW + 1200 })
      assert.are.same({ 38, 38 * UNIT }, books(VEOLIS, GOLDCLOVER))
      local batches = 0
      for _, b in ipairs(_G.GoldCapDB.acquisitions) do
        if b.character == VEOLIS.key then batches = batches + 1 end
      end
      assert.are.equal(1, batches)
    end)

    it("Meolis itself claims nothing back at its next login", function()
      local save = meolisSends()
      login(MEOLIS, { save = save, now = NOW + 600 })
      assert.are.same({ HELD - 38, (HELD - 38) * UNIT }, books(MEOLIS, GOLDCLOVER))
      assert.are.equal(1, #store().lots)
    end)
  end)

  describe("WoW: Forever, Meolys Scorpy mails Meolys Yup the gloves", function()
    local function scorpySends()
      login(SCORPY, { post = bagsOf({ { 3, 4, GLOVES, 1 }, { 2, 1, KNIFE, 1 } }) })
      known({ GLOVES, KNIFE })
      bought(GLOVES, 1, 2095, nil, 1)
      bought(KNIFE, 1, 844, nil, 2)
      attach(3, 4)
      send("Meolys Yup")
      sent()
      return logout()
    end

    it("Meolys Yup claims them under their suffix at its login, and the knife stays", function()
      login(YUP, { save = scorpySends(), now = NOW + 600 })
      assert.are.same({ 1, 2095 }, books(YUP, GLOVES))
      assert.are.same({ 0, 0 }, books(YUP, KNIFE))
      assert.are.same({ 1, 844 }, books(SCORPY, KNIFE))
    end)

    it("waits for the surname: no claim on a key without it, the claim on the first event after, then SELL composes again", function()
      local save = scorpySends()
      login(YUP, { save = save, now = NOW + 600, surname = false })
      assert.are.same({ 0, 0 }, books(YUP, GLOVES))
      assert.are.equal(1, #store().lots)
      local composed, rendered = 0, 0
      rig.GC.SellView.attached = function() return true end
      rig.GC.SellCompose.Positions = function() composed = composed + 1 end
      rig.GC.SellView.render = function() rendered = rendered + 1 end
      rig.onEvent(nil, "GUILDBANKFRAME_CLOSED")
      assert.are.same({ 0, 0 }, { composed, rendered })
      rig.surname = "Yup"
      rig.onEvent(nil, "GUILDBANKFRAME_CLOSED")
      assert.are.same({ 1, 2095 }, books(YUP, GLOVES))
      assert.are.same({ 1, 1 }, { composed, rendered })
      rig.onEvent(nil, "GUILDBANKFRAME_CLOSED")
      assert.are.same({ 1, 1 }, { composed, rendered })
    end)
  end)

  -- Two WoW accounts: the Companion reads the other account's save and carries its unclaimed lots in
  -- GoldCap_AppData.transfers, the fields of a lot exactly.
  describe("lots carried from another WoW account", function()
    local function lot(overrides)
      local l = { key = "send\1eu\1Kaelis-Tarren Mill\1" .. (NOW - 60) .. "\1" .. "1\1commodity:108352\1acq:7",
        from = "Kaelis-Tarren Mill", to = "Veolis", region = REGION, itemID = GOLDCLOVER.id,
        positionKey = "commodity:108352", itemName = GOLDCLOVER.name, qty = 12, total = 12 * 150000,
        acquiredAt = NOW - 5 * 86400, source = "goldcap", at = NOW - 60 }
      for k, v in pairs(overrides or {}) do l[k] = v end
      return l
    end

    local CASES = {
      { "a lot addressed to this character is claimed", { lot() }, { 12, 12 * 150000 } },
      { "a lot addressed to someone else is left alone", { lot({ to = "Kaelira" }) }, { 0, 0 } },
      { "a lot of another region is left alone", { lot({ region = "us" }) }, { 0, 0 } },
      { "the same lot twice in the file is one", { lot(), lot() }, { 12, 12 * 150000 } },
    }
    for _, c in ipairs(CASES) do
      it(c[1], function()
        login(VEOLIS, { appData = { transfers = c[2], writtenAt = NOW } , now = NOW + 600 })
        assert.are.same(c[3], books(VEOLIS, GOLDCLOVER))
      end)
    end

    it("a lot carried and also in the receiver's own save claims once", function()
      local save = (function()
        login(MEOLIS, { post = bagsOf({ { 5, 24, GOLDCLOVER, 38 } }) })
        known({ GOLDCLOVER })
        bought(GOLDCLOVER, 38, 38 * 199907)
        attach(5, 24)
        send("Veolis")
        sent()
        return logout()
      end)()
      local carried = savedCopy(save.acquisitionTransfers.lots)
      login(VEOLIS, { save = save, appData = { transfers = carried, writtenAt = NOW }, now = NOW + 600 })
      assert.are.same({ 38, 38 * 199907 }, books(VEOLIS, GOLDCLOVER))
      local again = logout()
      login(VEOLIS, { save = again, appData = { transfers = carried, writtenAt = NOW }, now = NOW + 1200 })
      assert.are.same({ 38, 38 * 199907 }, books(VEOLIS, GOLDCLOVER))
    end)

    it("reads the file and never writes it", function()
      local appData = { transfers = { lot() }, writtenAt = NOW }
      login(VEOLIS, { appData = appData, now = NOW + 600 })
      assert.are.same({ lot() }, appData.transfers)
      assert.are.same({ "transfers", "writtenAt" }, (function()
        local keys = {}
        for k in pairs(appData) do keys[#keys + 1] = k end
        table.sort(keys)
        return keys
      end)())
    end)
  end)
end)
