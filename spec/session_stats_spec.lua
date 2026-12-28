local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")
local Font = require("spec.support.font_metrics")

-- UI/SessionStats.lua: what this visit's buys come to, on a plaque left of WHEEL on DEALS, and the card it
-- opens, to be shown to others.
describe("The visit's result on DEALS", function()
  local HEAD, MONO = Font.load("GoldCap/Media/FiraSansCondensed-Bold.ttf"), Font.load("GoldCap/Media/FiraMono-Medium.ttf")
  local GC, box, tip, saved, stamped

  local function fontString(face)
    return function(parent, size)
      local fs = parent:CreateFontString(nil, "OVERLAY")
      fs:SetFont(face, size, "")
      return fs
    end
  end

  local function load(code)
    local parent = W.CreateFrame("Frame")
    GC = { Theme = { MEDIA = "media\\", color = { fg = { 1, 1, 1 }, fgDim = { 0.4, 0.4, 0.4 }, fgMuted = { 0.7, 0.7, 0.7 },
          green = { 0, 1, 0 }, red = { 1, 0, 0 }, gold = { 1, 0.8, 0 }, panelHi = { 0.1, 0.1, 0.1 }, border = { 1, 1, 1, 0.1 } },
        Heading = fontString("head"), Label = fontString("head"), Num = fontString("mono"),
        Button = function(p)
          local b = W.CreateFrame("Button", nil, p)
          function b:SetRing(c) self.ring = c end
          return b
        end,
        Card = function(p) return W.CreateFrame("Frame", nil, p) end },
      Kit = { Tokens = { blizzard = { tipTitle = { 1, 1, 1 }, tipBody = { 1, 1, 1 } } } },
      Sniper = { session = {}, _StampItem = function(row, deal, stamp)
        stamped[#stamped + 1] = deal.itemID
        row.icon:SetTexture("icon" .. deal.itemID)
        stamp(deal.name)
      end } }
    helper.loadModule("Core/Util.lua", GC)
    if code and code ~= "enUS" then helper.loadModule("Locale/" .. code .. ".lua", GC) end
    if code then GC.ActivateLocale(code) end
    helper.loadModule("UI/SessionStats.lua", GC)
    box = GC.SessionStats.New(parent, 26)
  end

  before_each(function()
    saved = { CreateFrame = _G.CreateFrame, GameTooltip = _G.GameTooltip, coin = _G.GetCoinTextureString, time = _G.GetTime }
    _G.CreateFrame = W.CreateFrame
    _G.GetCoinTextureString = function(c) return c .. "c" end
    _G.GetTime = function() return 3600 end
    -- A coin draws as wide as its line is high, 2px off the figure (GC.Util.Money's escapes).
    W.FACE_WIDTH = function(path, text, size)
      local bare, coins = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
      return (path == "mono" and MONO or HEAD):width(bare, size) + coins * (size + 2)
    end
    stamped = {}
    tip = {}
    _G.GameTooltip = { SetOwner = function() end, Show = function() tip.shown = true end, Hide = function() end,
      AddLine = function(_, text) tip[#tip + 1] = text end }
  end)
  after_each(function()
    W.FACE_WIDTH = nil
    _G.CreateFrame, _G.GameTooltip, _G.GetCoinTextureString, _G.GetTime = saved.CreateFrame, saved.GameTooltip, saved.coin, saved.time
  end)

  -- A script as the client runs it: the frame's own, then what was hooked on.
  local function fire(frame, name, ...)
    local own, hooks = frame:GetScript(name), W.state(frame).hooks
    if own then own(frame, ...) end
    if hooks and hooks[name] then hooks[name](frame, ...) end
  end

  -- A visit with `n` buys: what each made, in that order.
  local function visit(makes)
    local session = {}
    GC.SessionStats.Begin(session, 600)
    for i, profit in ipairs(makes) do
      local deal = { itemID = 1000 + i, name = "Item " .. i }
      session.buys, session.spent = session.buys + 1, session.spent + 10000
      session.estProfit = session.estProfit + profit
      session.targetProfit = session.targetProfit + profit
      GC.SessionStats.Note(session, deal, 10000, i == 2 and 5 or 1, profit)
    end
    return session
  end

  local function paint(session, worded)
    GC.SessionStats.Paint(box, session)
    GC.SessionStats.Fit(box, worded == false and "bare" or "full", false)
  end

  it("forgets the last visit only when the next one begins", function()
    load()
    local session = visit({ 500, 900 })
    assert.equal(2, session.buys)
    GC.SessionStats.Begin(session, 900)
    assert.same({ 0, 0, 0, 0, 900 }, { session.buys, session.spent, session.estProfit, session.targetProfit, session.from })
    assert.is_nil(session.best)
  end)

  it("keeps the three best finds, the best first", function()
    load()
    local session = visit({ 500, 900, 100, 1200, 700 })
    local best = {}
    for _, find in ipairs(session.best) do best[#best + 1] = find.profit end
    assert.same({ 1200, 900, 700 }, best)
    assert.equal(5, session.best[2].quantity)
  end)

  -- What a money text reads as: its coins as letters.
  local function plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*Gold[^|]*|t", "g")
      :gsub("|T[^|]*Silver[^|]*|t", "s"):gsub("|T[^|]*Copper[^|]*|t", "c"))
  end

  it("says what the buys should make and how many there are", function()
    load()
    paint({ buys = 10, spent = 133000, estProfit = 84300, targetProfit = 92800 })
    assert.same({ "+9g 28s", "10 buys" }, { plain(box.figure:GetText()), box.word:GetText() })
    assert.same({ 0, 1, 0, 1 }, { box.figure:GetTextColor() })
    -- The larger of the two: what a market buy makes at the AH value, or its own check.
    paint({ buys = 1, spent = 50000, estProfit = 23000, targetProfit = 18000 })
    assert.same({ "+2g 30s", "1 buy" }, { plain(box.figure:GetText()), box.word:GetText() })
    paint({ buys = 1, spent = 50000, estProfit = -40000, targetProfit = -40000 })
    assert.same({ "-4g", { 1, 0, 0, 1 } }, { plain(box.figure:GetText()), { box.figure:GetTextColor() } })
  end)

  it("lets its word go, then its figure, where the toolbar is short of room, and is lower in the title strip", function()
    load()
    paint({ buys = 10, spent = 133000, estProfit = 84300, targetProfit = 92800 })
    local full, bare, coin = GC.SessionStats.Widths(box)
    assert.is_true(coin < bare and bare < full)
    local function looks() return { box:GetWidth(), box:GetHeight(), box.figure:IsShown(), box.word:IsShown() } end
    assert.same({ full, 26, true, true }, looks())
    GC.SessionStats.Fit(box, "bare", false)
    assert.same({ bare, 26, true, false }, looks())
    GC.SessionStats.Fit(box, "coin", false)
    assert.same({ 32, 26, false, false }, looks())
    GC.SessionStats.Fit(box, "full", true)
    assert.same({ full, 22, true, true }, looks())
  end)

  it("paints only what changed", function()
    load()
    local session = { buys = 10, spent = 133000, estProfit = 84300, targetProfit = 92800 }
    assert.is_true(GC.SessionStats.Paint(box, session))
    assert.is_false(GC.SessionStats.Paint(box, session))
    session.buys = 11
    assert.is_true(GC.SessionStats.Paint(box, session))
  end)

  it("tells the whole of it on hover, and says the card is a click away", function()
    load()
    paint({ buys = 19, spent = 412300, estProfit = 84300, targetProfit = 116500 })
    fire(box, "OnEnter")
    assert.same({ "This visit", "Bought: 19, spent: 41g 23s", "What they should make once sold: +11g 65s",
      "Click for your best finds.", shown = true }, tip)
  end)

  describe("its card", function()
    local session, card

    local function open()
      session = visit({ 30000, 50000, 12000 })
      session.spent = 133000
      paint(session)
      box:GetScript("OnClick")(box)
      card = box.card
    end

    it("opens on a click: what the visit made, three figures and the best finds", function()
      load()
      open()
      assert.is_true(card:IsShown())
      assert.equal("+9g 20s", plain(card.figure:GetText()))
      assert.equal("profit once all of it sells", card.caption:GetText())
      assert.equal("50 min", card.when:GetText())
      local cells = {}
      for _, cell in ipairs(card.cells) do cells[#cells + 1] = plain(cell.value:GetText()) .. " " .. cell.word:GetText() end
      assert.same({ "3 deals sniped", "13g 30s spent", "+69% return" }, cells)
      local rows = {}
      for _, row in ipairs(card.rows) do
        rows[#rows + 1] = row.name:GetText() .. " | " .. plain(row.paid:GetText()) .. " | " .. plain(row.profit:GetText())
      end
      assert.same({ "Item 2 | bought 5 for 1g | +5g", "Item 1 | bought for 1g | +3g", "Item 3 | bought for 1g | +1g 20s" }, rows)
      assert.same({ 1002, 1001, 1003 }, stamped)
    end)

    it("says how long the visit lasted, in hours past an hour", function()
      load()
      session = visit({ 30000 })
      session.from = 3600 - 65 * 60
      paint(session)
      box:GetScript("OnClick")(box)
      assert.equal("1 h 5 min", box.card.when:GetText())
      box:GetScript("OnClick")(box)
      session.from, session.till = 0, 7200
      box:GetScript("OnClick")(box)
      assert.equal("2 h", box.card.when:GetText())
    end)

    it("shows only the finds there are", function()
      load()
      session = visit({ 30000 })
      paint(session)
      box:GetScript("OnClick")(box)
      local shown = 0
      for _, row in ipairs(box.card.rows) do if row.name:IsShown() then shown = shown + 1 end end
      assert.equal(1, shown)
    end)

    it("closes on a second click, on Escape, and when the plaque goes", function()
      load()
      open()
      box:GetScript("OnClick")(box)
      assert.is_false(card:IsShown())
      box:GetScript("OnClick")(box)
      assert.is_true(card:IsShown())
      card:GetScript("OnKeyDown")(card, "A")
      assert.is_true(card:IsShown())
      assert.is_true(card:GetPropagateKeyboardInput())
      card:GetScript("OnKeyDown")(card, "ESCAPE")
      assert.is_false(card:IsShown())
      assert.is_false(card:GetPropagateKeyboardInput())
      box:GetScript("OnClick")(box)
      box:Hide()
      fire(box, "OnHide")
      assert.is_false(card:IsShown())
    end)

    it("keeps hover quiet while it is open", function()
      load()
      open()
      fire(box, "OnEnter")
      assert.same({}, tip)
    end)
  end)

  for _, code in ipairs({ "enUS", "deDE", "frFR", "esES", "esMX", "itIT", "ptBR", "ruRU", "ukUA", "koKR", "zhCN", "zhTW" }) do
    it("fits its words in " .. code .. ": a figure's word on one line under it, a long name over two", function()
      load(code)
      local session = visit({ 999999, 50000, 12000 })
      session.spent = 4123000
      session.best[1].deal.name = "Gnomish Mind Control Cap of the Bandit and the Whale"
      paint(session)
      box:GetScript("OnClick")(box)
      local card = box.card
      for i, cell in ipairs(card.cells) do
        local room = (i < 3 and ({ 104, 122 })[i] or (348 - 36 - 226)) - 6
        assert.is_true(cell.word:GetUnboundedStringWidth() <= room,
          ("%s: %q needs %.0f of %.0f"):format(code, cell.word:GetText(), cell.word:GetUnboundedStringWidth(), room))
        assert.is_true(cell.value:GetUnboundedStringWidth() <= room + 6, code .. " " .. cell.value:GetText())
      end
      local row = card.rows[1]
      assert.is_true(row.name:GetWidth() + row.profit:GetUnboundedStringWidth() + 30 + 20 <= 348 - 36)
      assert.is_true(row.name:GetUnboundedStringWidth() > row.name:GetWidth(), "the name should need two lines")
      assert.is_true(card:GetHeight() > 0)
      assert.is_true(box.word:GetUnboundedStringWidth() <= 80, code .. " " .. box.word:GetText())
    end)
  end
end)
