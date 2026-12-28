local _, GC = ...

-- What this visit's buys come to, on DEALS: a plaque left of WHEEL with what they should make and how many
-- there are, and the card it opens, made to be shown to others (owner, 2026-12-28: "so that people are proud
-- of it and share screenshots"). The one figure on both is what the buys make once they sell at the price
-- the deals named; the least to expect of them, which stood under it, is gone by the owner's word.
-- GC.Sniper._PlaceVisit (UI/SniperFrame.lua) gives the plaque its place.
local Theme = GC.Theme

local Stats = {}
GC.SessionStats = Stats

local COINS = "Interface\\Icons\\INV_Misc_Coin_02"
local BEST = 3                       -- the finds the card shows
local W, PAD, GAP = 348, 18, 10      -- the card's width, its margin, what stands between two things in it
local CELLS = { 0, 104, 226 }        -- where its three figures begin
local NARROW = 22                    -- the plaque's height in the window's title strip
local SQUARE = 32                    -- its width as a coin alone, that of the square buttons beside it

local function tint(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
local function width(fs) return math.ceil(fs:GetUnboundedStringWidth() or 0) end
local function height(fs) return math.ceil(fs:GetStringHeight() or 0) end
local function scale() return Theme.Scale and Theme.Scale() or 1 end

local function money(copper)
  local text = GC.Util.Money(copper)
  local look = GC.SellUI and GC.SellUI.Look
  return look and look.Tight and look.Tight(text) or text
end
local function signed(copper) return (copper >= 0 and "+" or "") .. money(copper) end
local function gainColor(copper) return copper >= 0 and Theme.color.green or Theme.color.red end

local function buys(n) return n == 1 and GC.L["1 buy"] or GC.L["%d buys"]:format(n) end

---------------------------------------------------------------------------
-- The visit
---------------------------------------------------------------------------

-- What the buys make once sold: at the AH value for a market buy, by their own check for any other.
function Stats.Profit(session)
  return math.max(session.targetProfit or session.estProfit, session.estProfit)
end

-- A new visit to the auction house: the figures of the last one stay up until then, so a card can still be
-- shown once the auction house is closed.
function Stats.Begin(session, now)
  session.buys, session.spent, session.estProfit, session.targetProfit = 0, 0, 0, 0
  session.best, session.from, session.till = nil, now, nil
end

-- One buy among the visit's best finds, if it is one.
function Stats.Note(session, deal, paid, quantity, profit)
  local best = session.best or {}
  session.best = best
  local at = #best + 1
  while at > 1 and best[at - 1].profit < profit do at = at - 1 end
  table.insert(best, at, { deal = deal, itemID = deal.itemID, paid = paid, quantity = quantity, profit = profit })
  best[BEST + 1] = nil
end

---------------------------------------------------------------------------
-- The card
---------------------------------------------------------------------------

local function text(card, face, size, color, bold)
  local fs = Theme[face](card, size, bold)
  fs:SetJustifyH("LEFT")
  tint(fs, color)
  return fs
end

local function rule(card)
  local line = card:CreateTexture(nil, "ARTWORK")
  local c = Theme.color.border
  line:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  return line
end

local function build(owner)
  local c = Theme.color
  local gold = c.gold
  local card = Theme.Card(owner, { c.panelHi[1], c.panelHi[2], c.panelHi[3], 1 }, { gold[1], gold[2], gold[3], 0.6 })
  card:Hide()
  -- Over the rows, whose BUY buttons it must not let a click through to, and under Settings.
  card:SetFrameLevel((owner:GetFrameLevel() or 0) + 40)
  card:EnableMouse(true)
  card.logo = card:CreateTexture(nil, "ARTWORK")
  card.logo:SetTexture(Theme.MEDIA .. "GoldCap")
  card.logo:SetSize(24, 24)
  card.brand = text(card, "Heading", 13, c.fg)
  card.brand:SetText(GC.L["GoldCap Sniper"])
  card.when = text(card, "Label", 12, c.fgDim)
  card.when:SetJustifyH("RIGHT")
  card.coins = card:CreateTexture(nil, "ARTWORK")
  card.coins:SetTexture(COINS)
  card.coins:SetTexCoord(0.06, 0.94, 0.06, 0.94)
  card.coins:SetSize(54, 54)
  card.figure = text(card, "Num", 36, c.green, true)
  card.caption = text(card, "Label", 12, c.fgMuted)
  card.top, card.bottom = rule(card), rule(card)
  card.splits = { rule(card), rule(card) }
  card.cells = {}
  for i = 1, 3 do
    card.cells[i] = { value = text(card, "Num", 16, c.fg, true), word = text(card, "Label", 12, c.fgDim) }
  end
  card.title = text(card, "Label", 12, c.fgMuted)
  card.title:SetText(GC.L["Best finds"])
  card.rows = {}
  for i = 1, BEST do
    local row = { icon = card:CreateTexture(nil, "ARTWORK"), name = text(card, "Label", 13, c.fg),
      paid = text(card, "Label", 11, c.fgDim), profit = text(card, "Num", 14, c.green, true) }
    row.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    row.icon:SetSize(30, 30)
    row.name:SetWordWrap(true)
    row.profit:SetJustifyH("RIGHT")
    local look = GC.SellUI and GC.SellUI.Look
    if look and look.EdgeIcon then look.EdgeIcon(card, row.icon); row.edged = look.PaintIcon end
    card.rows[i] = row
  end
  -- Escape closes the card before the window, as it closes Settings (UI/SettingsFrame.lua says why it is
  -- asked at every key).
  card:EnableKeyboard(true)
  card:SetScript("OnKeyDown", function(self, key)
    local own = key == "ESCAPE"
    self:SetPropagateKeyboardInput(not own)
    if own then self:Hide() end
  end)
  return card
end

-- The day, in the client's own short form (both games have it; neither has month names in Forever), and how
-- long the visit lasted: "12/28/26, 46 min", "12/28/26, 1 h 5 min".
local function when(session)
  local now = date and date("*t") or nil
  local day = now and FormatShortDate and FormatShortDate(now.day, now.month, now.year) or ""
  if not session.from then return day end
  local minutes = math.max(1, math.floor(math.max(0, (session.till or GetTime()) - session.from) / 60))
  local spent = GC.L["%d min"]:format(minutes % 60)
  if minutes >= 60 then
    local hours = GC.L["%d h"]:format(math.floor(minutes / 60))
    spent = minutes % 60 == 0 and hours or hours .. " " .. spent
  end
  return day == "" and spent or day .. ", " .. spent
end

local function put(fs, card, x, y, room)
  fs:ClearAllPoints()
  fs:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
  if room then fs:SetWidth(room) end
end

local function layout(card, session)
  local k = scale()
  local w = math.floor(W * k)
  local room = w - 2 * PAD
  card:SetWidth(w)
  card.logo:ClearAllPoints()
  card.logo:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -14)
  card.brand:ClearAllPoints()
  card.brand:SetPoint("LEFT", card.logo, "RIGHT", 8, 0)
  card.when:SetText(when(session))
  card.when:ClearAllPoints()
  card.when:SetPoint("RIGHT", card, "TOPRIGHT", -PAD, -26)
  local profit = Stats.Profit(session)
  local y = 52
  card.coins:ClearAllPoints()
  card.coins:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -y)
  card.figure:SetText(signed(profit))
  tint(card.figure, gainColor(profit))
  put(card.figure, card, PAD + 54 + 14, y)
  card.caption:SetText(GC.L["profit once all of it sells"])
  put(card.caption, card, PAD + 54 + 14, y + height(card.figure) + 1, room - 54 - 14)
  y = y + math.max(54, height(card.figure) + 1 + height(card.caption)) + 14
  local function across(line, at)
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -at)
    line:SetPoint("TOPRIGHT", card, "TOPRIGHT", -PAD, -at)
    line:SetHeight(1)
  end
  across(card.top, y)
  y = y + GAP
  local back = session.spent > 0 and math.floor(profit * 100 / session.spent + 0.5) or nil
  local values = { tostring(session.buys), money(session.spent),
    back and (back >= 0 and "+" or "-") .. GC.Util.Grouped(math.abs(back)) .. "%" or "" }
  local words = { GC.L["deals sniped"], GC.L["spent"], back and GC.L["return"] or "" }
  local tall = 0
  for i, cell in ipairs(card.cells) do
    local x = PAD + math.floor(CELLS[i] * k)
    local cellW = (CELLS[i + 1] and math.floor(CELLS[i + 1] * k) or room) - math.floor(CELLS[i] * k) - 6
    cell.value:SetText(values[i])
    cell.word:SetText(words[i])
    put(cell.value, card, x, y)
    put(cell.word, card, x, y + height(cell.value) + 1, cellW)
    tall = math.max(tall, height(cell.value) + 1 + height(cell.word))
  end
  -- A hairline between two figures, from rule to rule.
  for i, line in ipairs(card.splits) do
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + math.floor(CELLS[i + 1] * k) - 12, -(y - GAP))
    line:SetSize(1, tall + 2 * GAP)
  end
  tint(card.cells[3].value, gainColor(profit))
  y = y + tall + GAP
  across(card.bottom, y)
  y = y + GAP + 2
  local best = session.best or {}
  card.title:SetShown(#best > 0)
  if #best > 0 then
    put(card.title, card, PAD, y)
    y = y + height(card.title) + 8
  end
  for i, row in ipairs(card.rows) do
    local find = best[i]
    for _, part in ipairs({ row.icon, row.name, row.paid, row.profit }) do part:SetShown(find ~= nil) end
    if row.icon.edge then row.icon.edge:SetShown(find ~= nil) end
    if find then
      row.profit:SetText(signed(find.profit))
      tint(row.profit, gainColor(find.profit))
      local left = PAD + 30 + GAP
      put(row.name, card, left, y, room - 30 - 2 * GAP - width(row.profit))
      row.deal = find.deal
      GC.Sniper._StampItem(row, find.deal, function(named) row.name:SetText(named) end)
      row.paid:SetText((find.quantity or 1) > 1 and GC.L["bought %d for %s"]:format(find.quantity, GC.Util.PlainMoney(find.paid))
        or GC.L["bought for %s"]:format(GC.Util.PlainMoney(find.paid)))
      put(row.paid, card, left, y + height(row.name) + 1, room - 30 - 2 * GAP - width(row.profit))
      row.icon:ClearAllPoints()
      row.icon:SetPoint("TOPLEFT", card, "TOPLEFT", PAD, -y)
      if row.edged then row.edged(row.icon, find.itemID, 32) end
      row.profit:ClearAllPoints()
      row.profit:SetPoint("RIGHT", card, "TOPRIGHT", -PAD, -(y + 16))
      y = y + math.max(32, height(row.name) + 1 + height(row.paid)) + 8
    end
  end
  card:SetHeight(y + 6)
end

local function hideTip() if GameTooltip then GameTooltip:Hide() end end

local function tip(box)
  local s = box.session
  if not (GameTooltip and s and s.buys > 0) or box.card and box.card:IsShown() then return end
  local head, body = GC.Kit.Tokens.blizzard.tipTitle, GC.Kit.Tokens.blizzard.tipBody
  local function line(words) GameTooltip:AddLine(GC.Util.ClientText(words), body[1], body[2], body[3], true) end
  GameTooltip:SetOwner(box, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:AddLine(GC.Util.ClientText(GC.L["This visit"]), head[1], head[2], head[3])
  line((GC.L["Bought: %d, spent: %s"]):format(s.buys, GC.Util.PlainMoney(s.spent or 0)))
  line((GC.L["What they should make once sold: %s"]):format("+" .. GC.Util.PlainMoney(math.max(0, Stats.Profit(s)))))
  line(GC.L["Click for your best finds."])
  GameTooltip:Show()
end

---------------------------------------------------------------------------
-- The plaque
---------------------------------------------------------------------------

function Stats.New(parent, tall)
  local box = Theme.Button(parent, "gain", "plaque")
  local green = Theme.color.green
  if box.SetRing then box:SetRing({ green[1], green[2], green[3], 0.36 }) end
  box.tall = tall
  box:SetHeight(tall)
  box.coins = box:CreateTexture(nil, "OVERLAY")
  box.coins:SetTexture(COINS)
  box.coins:SetTexCoord(0.06, 0.94, 0.06, 0.94)
  box.coins:SetPoint("LEFT", box, "LEFT", 4, 0)
  box.figure = Theme.Num(box, 14, true)
  box.figure:SetPoint("LEFT", box.coins, "RIGHT", 7, 0)
  box.word = Theme.Label(box, 12)
  box.word:SetPoint("LEFT", box.figure, "RIGHT", 9, 0)
  tint(box.word, Theme.color.fgMuted)
  for _, fs in ipairs({ box.figure, box.word }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  box:SetScript("OnClick", function() Stats.Toggle(box) end)
  box:HookScript("OnEnter", function() tip(box) end)
  box:HookScript("OnLeave", hideTip)
  box:HookScript("OnHide", function() if box.card then box.card:Hide() end end)
  box:Hide()
  return box
end

function Stats.Toggle(box)
  hideTip()
  if box.card and box.card:IsShown() then return box.card:Hide() end
  box.card = box.card or build(box:GetParent())
  local card = box.card
  card:ClearAllPoints()
  card:SetPoint("TOPRIGHT", box.edge or box, "BOTTOMRIGHT", 0, -8)
  layout(card, box.session)
  card:Show()
end

-- What the plaque takes with its word, with its figure alone, and as a coin alone: GC.Sniper._PlaceVisit picks
-- by the room there is.
function Stats.Widths(box)
  local bare = 4 + box.icon + 7 + box.figureWidth + 11
  return bare + 9 + box.wordWidth - 1, bare, SQUARE
end

-- `mode`: "full", with "10 buys" beside the figure; "bare", the figure alone; "coin", the coin alone, its
-- figures left to the tooltip and the card. `strip`: it stands in the window's title strip, a little lower.
function Stats.Fit(box, mode, strip)
  local full, bare, coin = Stats.Widths(box)
  box:SetSize(mode == "full" and full or mode == "bare" and bare or coin, strip and NARROW or box.tall)
  box.word:SetShown(mode == "full")
  box.figure:SetShown(mode ~= "coin")
  box.coins:ClearAllPoints()
  if mode == "coin" then
    box.coins:SetPoint("CENTER", box, "CENTER", 0, 0)
  else
    box.coins:SetPoint("LEFT", box, "LEFT", 4, 0)
  end
end

-- Writes them, and true when that changed anything. Four times a second off the auction house's clock.
function Stats.Paint(box, session)
  local profit = Stats.Profit(session)
  local minute = session.from and math.floor(((session.till or GetTime()) - session.from) / 60) or 0
  local key = table.concat({ session.buys, profit, session.spent, scale() }, "|")
  box.session = session
  local moved = box.painted ~= key
  if moved then
    box.painted = key
    box.icon = 20
    box.coins:SetSize(box.icon, box.icon)
    box.figure:SetText(signed(profit))
    tint(box.figure, gainColor(profit))
    box.word:SetText(buys(session.buys))
    box.figureWidth, box.wordWidth = width(box.figure), width(box.word)
  end
  if (moved or box.minute ~= minute) and box.card and box.card:IsShown() then layout(box.card, session) end
  box.minute = minute
  return moved
end
