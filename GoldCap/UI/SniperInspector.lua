local _, GC = ...

-- The check panel's answer, drawn (UI/SniperFrame.lua's createDialog builds the panel and calls
-- Build; drawVerdict calls Paint on every stamp). What it shows is decided in Core/DealCard.lua and
-- Core/CheckVerdict.lua; this places it:
--
--   the hero: a small caps line with the answer and how long ago the live check gave it, one big
--     figure, and ONE sentence -- the reason a refusal is given once, never again below it;
--   CHEAPEST LISTINGS: the five cheapest price levels the check read, a bar per level against
--     its quantity, green under the buy limit, and a dashed gold line at the limit;
--   the stat tiles (retail), or on WoW: Forever the receipt: THE PRICE and HOW IT SELLS, every
--     figure once, a row each (Core/DealWeek.lua's Receipt decides them), with the return beside
--     the hero's figure. Under them, in the room they leave, the last 7 days' sale prices as a line
--     against this lot (UI/ForeverWeek_Camelot.lua), for an item the site sends them for;
--   the footer, pinned to the bottom: WATCH FOR UNDER ..., CHECK and HIDE ITEM on a refusal; the
--     quantity stepper, BUY and HIDE THIS ITEM on a buy.
--
-- BUY and CHECK are the panel's own primary button, its click handler untouched (the protected
-- purchase rules live there); this file only moves and restyles it. WATCH pins the item (the
-- board's own watch), HIDE hides it from the board (GC.Sniper._ToggleHidden). Neither posts or buys.
GC.SniperInspector = {}
local SI = GC.SniperInspector

local LADDER_ROW_H, LADDER_TITLE_H, LADDER_LINE_H = 16, 16, 16
local PRICE_W, QTY_W = 72, 52
local TILE_H, TILE_GAP = 40, 6
local DASHES = 28
local PRIMARY_H, SMALL_H, STEP_H, STATUS_H = 32, 22, 20, 32
-- The footer's three rows, bottom up: HIDE (and Cancel), the panel's own button (BUY or CHECK),
-- then WATCH or the quantity stepper. The panel's own button keeps one rectangle in every state,
-- so a verdict that changes under the cursor never puts BUY where WATCH or CHECK was.
local TOP_ROW_H = PRIMARY_H
local KICKER_H, FIGURE_H = 12, 28
-- How often the panel repaints the check's age and re-reads the purchase stage for its footer.
local TICK_SECONDS = 0.2

local function colour(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

local function measured(fs, fallback)
  local h = fs.GetStringHeight and fs:GetStringHeight()
  return math.ceil(type(h) == "number" and h > 0 and h or fallback)
end

-- ---------------------------------------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------------------------------------

-- Whether the amount can be set now: the stepper is up and live (refreshQtyRow enables it only for
-- a commodity the window may still change, UI/SniperFrame.lua).
local function picking(d)
  if d.inspect and d.inspect.pending then return false end -- the live check is on its way
  local flags = SI._Flags(d)
  return flags ~= nil and flags.qty == true and d.qtyPlus ~= nil and d.qtyPlus:IsEnabled() and true or false
end

local function buildLadder(d, act)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local block = CreateFrame("Frame", nil, d)
  block:Hide()
  block.title = T.Heading(block, 10)
  block.title:SetPoint("TOPLEFT", T.pad.m, -T.pad.s)
  block.title:SetText(GC.L["CHEAPEST LISTINGS"])
  colour(block.title, K.text3)
  block.rows = {}
  for i = 1, GC.DealCard.LADDER_ROWS do
    local row = {}
    row.price = T.Num(block, 10)
    row.price:SetJustifyH("LEFT")
    row.price:SetWidth(PRICE_W)
    row.price:SetWordWrap(false)
    row.track = T.Solid(block, "BACKGROUND", GC.Kit.Tokens.ink(0.05))
    row.track:SetHeight(6)
    row.fill = T.Solid(block, "ARTWORK", K.text4)
    row.fill:SetHeight(6)
    row.qty = T.Num(block, 10)
    row.qty:SetJustifyH("RIGHT")
    row.qty:SetWidth(QTY_W)
    row.qty:SetWordWrap(false)
    -- The row as a button (owner, 2026-12-01): a click sets the amount to every unit up to its
    -- price, past "your limit" too, as typing that number would. The buy is still Buy's click.
    local hit = CreateFrame("Button", nil, block)
    hit:SetHeight(LADDER_ROW_H)
    hit:Hide()
    hit.wash = T.Solid(hit, "BACKGROUND", GC.Kit.Tokens.ink(0.06))
    hit.wash:SetAllPoints(hit)
    hit.wash:Hide()
    hit:SetScript("OnEnter", function(self)
      if not (self.units and picking(d)) then return end
      self.wash:Show()
      if GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(GC.Util.ClientText((GC.L["Set the amount to every unit up to %s: %s."])
          :format(GC.Util.FormatMoney(self.price), GC.DealCard.Count(self.units))), 1, 1, 1, 1, true)
        GameTooltip:Show()
      end
    end)
    hit:SetScript("OnLeave", function(self)
      self.wash:Hide()
      if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hit:SetScript("OnClick", function(self)
      if self.units and picking(d) and act and act.through then act.through(self.units) end
    end)
    row.hit = hit
    block.rows[i] = row
  end
  -- The limit: a dashed gold line between the rows, and what it is.
  block.dashes = {}
  for i = 1, DASHES do block.dashes[i] = T.Solid(block, "OVERLAY", K.gold) end
  block.lineLabel = T.Label(block, 9)
  block.lineLabel:SetJustifyH("RIGHT")
  block.lineLabel:SetWordWrap(false)
  colour(block.lineLabel, K.gold)
  d.ladderBlock = block
end

local function buildTiles(d)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local block = CreateFrame("Frame", nil, d)
  block:Hide()
  block.tiles = {}
  for i = 1, 4 do
    local tile = T.Card(block, GC.Kit.Tokens.ink(0.04), GC.Kit.Tokens.ink(0.08), true)
    tile.label = T.Heading(tile, 8)
    tile.label:SetPoint("TOPLEFT", T.pad.s, -T.pad.xs - 2)
    tile.label:SetPoint("RIGHT", -T.pad.s, 0)
    -- Four tiles are narrow: a label like "ТОРГОВЕЦ ПЛАТИТ" takes a second line, never a cut.
    tile.label:SetWordWrap(true)
    colour(tile.label, K.text3)
    -- The figure under its label, both centred, as the owner's design draws them (2026-12-01).
    tile.value = T.Num(tile, 13, true)
    tile.value:SetJustifyH("CENTER")
    tile.value:SetPoint("BOTTOMLEFT", T.pad.s, T.pad.xs + 2)
    tile.value:SetPoint("RIGHT", -T.pad.s, 0)
    tile.value:SetWordWrap(false)
    -- Four tiles are narrow: the figure in a smaller size there, never cut.
    tile.small = T.Num(tile, 11, true)
    tile.small:SetJustifyH("CENTER")
    tile.small:SetWordWrap(false)
    tile.small:Hide()
    block.tiles[i] = tile
  end
  d.tilesBlock = block
end

-- `act`: { watch(), hide(), step(delta), all(), through(units) } -- the panel's owner wires them to
-- the board.
function SI.Build(d, act)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  d.inspect = {}
  -- WoW: Forever's line under the name is in the plain face (SI._plainKind, set by
  -- UI/SniperFrame_Camelot.lua): "Plate Feet · item level 52 · requires 47" fits one line.
  d.kindText = SI._plainKind and T.Label(d, 10) or T.Num(d, 9)
  d.kindText:SetJustifyH("LEFT")
  d.kindText:SetWordWrap(false)
  colour(d.kindText, K.text3)
  -- The caps line wraps: a piece of gear's (Core/DealWeek.lua's Header) runs long in German.
  d.kindText:SetWordWrap(true)
  buildLadder(d, act)
  buildTiles(d)
  SI._BuildReceipt(d)

  d.watchBtn = T.Button(d, "primary", "plaque")
  d.watchBtn:SetHeight(PRIMARY_H)
  d.watchBtn:SetScript("OnClick", function() act.watch() end)
  d.hideBtn = T.Button(d, "ghost", "badge")
  d.hideBtn:SetHeight(SMALL_H)
  d.hideBtn:SetScript("OnClick", function() act.hide() end)
  d.qtyMinus = T.Button(d, "ghost", "badge")
  d.qtyMinus:SetSize(STEP_H + 2, STEP_H)
  d.qtyMinus:SetLabel("-")
  d.qtyMinus:SetScript("OnClick", function() act.step(-1) end)
  d.qtyPlus = T.Button(d, "ghost", "badge")
  d.qtyPlus:SetSize(STEP_H + 2, STEP_H)
  d.qtyPlus:SetLabel("+")
  d.qtyPlus:SetScript("OnClick", function() act.step(1) end)
  d.qtyAll = T.Button(d, "ghost", "badge")
  d.qtyAll:SetHeight(STEP_H)
  d.qtyAll:SetScript("OnClick", function() act.all() end)
  -- The quantity box moves into the footer's stepper, between - and +.
  if d.qtyBox then d.qtyBox:SetParent(d) end
  -- The footer's height, which the status line and the requote banner sit on:
  -- margin + hide/cancel + gap + BUY or CHECK + gap + WATCH or stepper + gap = 114.
  d.footerH = T.pad.m + SMALL_H + T.pad.xs + PRIMARY_H + T.pad.xs + TOP_ROW_H + T.pad.s
  -- The requote banner's slot stays over the status line, as the panel reserves it.
  if d.banner then
    d.banner:ClearAllPoints()
    d.banner:SetPoint("BOTTOMLEFT", T.pad.m, d.footerH + STATUS_H + T.pad.xs)
    d.banner:SetPoint("BOTTOMRIGHT", -T.pad.m, d.footerH + STATUS_H + T.pad.xs)
  end

  -- Its own frame: the panel's slide-in drives the panel's OnUpdate.
  local tick, wait = CreateFrame("Frame", nil, d), 0
  tick:SetScript("OnUpdate", function(_, elapsed)
    wait = wait - (elapsed or 0)
    if wait > 0 then return end
    wait = TICK_SECONDS
    SI.Refresh(d)
  end)
  d.inspectTick = tick
end

-- ---------------------------------------------------------------------------------------------
-- Paint
-- ---------------------------------------------------------------------------------------------

-- The hero's three lines, top down, and the height they take.
local function paintHero(d, ctx, refusedHero)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local width = (d:GetWidth() or 320) - 2 - 2 * T.pad.m
  local y = -T.pad.s
  local figure = refusedHero and refusedHero.big or ctx.figure
  if d.heroText then d.heroText:Hide() end
  if d.verdictAmountNote then d.verdictAmountNote:Hide() end
  y = y - KICKER_H - T.pad.xs
  if figure then
    d.verdictAmount:SetText(figure)
    local c = refusedHero and K.loss or ctx.figureColor or K.text1
    colour(d.verdictAmount, c)
    d.verdictAmount:Show()
    y = y - FIGURE_H - T.pad.xs
  else
    d.verdictAmount:Hide()
  end
  -- ONE sentence: on a refusal the reason (or what would make it a deal); on a buy what the
  -- figure is, the vendor's exact price or the market's estimate.
  local sentence = refusedHero and refusedHero.sentence or ctx.warning
    or (ctx.state ~= "refuse" and ctx.caption ~= nil and ctx.caption ~= "" and ctx.caption) or ctx.sentence or ""
  local head = d.verdictHead
  head:ClearAllPoints()
  head:SetPoint("TOPLEFT", T.pad.m, y)
  head:SetWidth(width)
  head:SetText(sentence)
  colour(head, ctx.warning and not refusedHero and K.warn or K.text2)
  local h = sentence ~= "" and measured(head, 14) or 0
  head:SetHeight(math.max(1, h))
  -- The owner's screenshot (2026-11-21) caught the sentence cut to one line with an ellipsis: grow
  -- the box a line at a time while the client still says it is cut, up to eight lines (Buy
  -- anyway's warning says up to four sentences, longer in German and French).
  if sentence ~= "" and head.IsTruncated then
    local line = measured(head, 14)
    for _ = 1, 7 do
      if not head:IsTruncated() then break end
      h = h + math.max(14, math.floor(line))
      head:SetHeight(h)
    end
  end
  return -y + h + T.pad.s
end

local function paintLadder(d, ladder)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local block = d.ladderBlock
  if not ladder then return nil end
  local width = (d:GetWidth() or 320) - 2
  local barX = T.pad.m + PRICE_W + T.pad.s
  local barW = width - barX - T.pad.s - QTY_W - T.pad.m
  local y = -(T.pad.s + LADDER_TITLE_H)
  local function line(at)
    local gap = math.floor((width - 2 * T.pad.m) / DASHES)
    for i, dash in ipairs(block.dashes) do
      dash:ClearAllPoints()
      dash:SetSize(math.max(1, gap - 3), 1)
      dash:SetPoint("TOPLEFT", block, "TOPLEFT", T.pad.m + (i - 1) * gap, at - 3)
      dash:Show()
    end
    block.lineLabel:ClearAllPoints()
    block.lineLabel:SetPoint("TOPRIGHT", block, "TOPRIGHT", -T.pad.m, at - 5)
    block.lineLabel:SetText(ladder.label)
    block.lineLabel:Show()
  end
  local drawn = false
  for i, row in ipairs(block.rows) do
    local level = ladder.rows[i]
    if ladder.limitAt == 0 and i == 1 and level then
      line(y)
      drawn = true
      y = y - LADDER_LINE_H
    end
    if level then
      row.price:ClearAllPoints()
      row.price:SetPoint("TOPLEFT", block, "TOPLEFT", T.pad.m, y - 2)
      row.price:SetText(GC.Util.FormatMoney(level.price))
      -- Bought: green. Under the limit but past what the buy takes: green, dimmed.
      local bought = level.under and level.taken ~= false
      colour(row.price, bought and K.profit or K.text2)
      row.track:ClearAllPoints()
      row.track:SetPoint("TOPLEFT", block, "TOPLEFT", barX, y - 5)
      row.track:SetWidth(barW)
      row.fill:ClearAllPoints()
      row.fill:SetPoint("TOPLEFT", block, "TOPLEFT", barX, y - 5)
      row.fill:SetWidth(math.max(1, math.floor(barW * level.share + 0.5)))
      local c = level.under and K.profit or K.text4
      row.fill:SetColorTexture(c[1], c[2], c[3], (level.under and not bought) and 0.3 or 0.85)
      row.qty:ClearAllPoints()
      row.qty:SetPoint("TOPRIGHT", block, "TOPRIGHT", -T.pad.m, y - 2)
      row.qty:SetText("×" .. GC.DealCard.Count(level.qty))
      colour(row.qty, K.text3)
      for _, part in ipairs({ row.price, row.track, row.fill, row.qty }) do part:Show() end
      row.hit:ClearAllPoints()
      row.hit:SetPoint("TOPLEFT", block, "TOPLEFT", T.pad.xs, y)
      row.hit:SetPoint("TOPRIGHT", block, "TOPRIGHT", -T.pad.xs, y)
      row.hit.units, row.hit.price = level.through, level.price
      row.hit:Show()
      y = y - LADDER_ROW_H
      if ladder.limitAt == i and ladder.limitAt > 0 then
        line(y)
        drawn = true
        y = y - LADDER_LINE_H
      end
    else
      for _, part in ipairs({ row.price, row.track, row.fill, row.qty }) do part:Hide() end
      row.hit.units = nil
      row.hit:Hide()
    end
  end
  if not drawn then
    for _, dash in ipairs(block.dashes) do dash:Hide() end
    block.lineLabel:Hide()
  end
  return -y + T.pad.xs
end

local function paintTiles(d, tiles)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  if #tiles == 0 then return nil end
  local width = (d:GetWidth() or 320) - 2 - 2 * T.pad.m
  local each = math.floor((width - (#tiles - 1) * TILE_GAP) / #tiles)
  -- Four tiles hold a label of two lines, whichever labels they show: the tiles keep one height
  -- while the check runs and after it answers.
  local four = #tiles > 3
  local h = four and SI._DIM.TILE_TALL_H or TILE_H
  local inset = four and T.pad.xs or T.pad.s
  for i, tile in ipairs(d.tilesBlock.tiles) do
    local stat = tiles[i]
    if stat then
      tile:ClearAllPoints()
      tile:SetPoint("TOPLEFT", d.tilesBlock, "TOPLEFT", T.pad.m + (i - 1) * (each + TILE_GAP), -T.pad.s)
      tile:SetSize(each, h)
      tile.label:ClearAllPoints()
      tile.label:SetPoint("TOPLEFT", inset, -T.pad.xs - 2)
      tile.label:SetPoint("RIGHT", -inset, 0)
      tile.label:SetText(stat.label)
      local value, other = tile.value, tile.small
      if four then value, other = tile.small, tile.value end
      other:Hide()
      value:ClearAllPoints()
      value:SetPoint("BOTTOMLEFT", inset, T.pad.xs + 2)
      value:SetPoint("RIGHT", -inset, 0)
      value:SetText(stat.value)
      -- Never cut (owner's rule): an amount the tile cannot hold is said shorter, to the silver,
      -- then to the gold (GC.DealCard.MoneyForms).
      if stat.copper and value.IsTruncated then
        for _, form in ipairs(GC.DealCard.MoneyForms(stat.copper)) do
          if not value:IsTruncated() then break end
          value:SetText(form)
        end
      end
      colour(value, stat.tone == "profit" and K.profit or K.text1)
      value:Show()
      tile:Show()
    else
      tile:Hide()
    end
  end
  return T.pad.s + h + T.pad.xs
end

-- The panel's figures as Core/DealCard.lua's Tiles reads them.
local function facts(ctx)
  local decision, deal, market = ctx.decision or {}, ctx.deal or {}, ctx.market or {}
  local listed = deal.avail
  if not listed and ctx.levels then
    listed = 0
    for _, level in ipairs(ctx.levels) do listed = listed + (level.quantity or 0) end
  end
  return {
    marketValue = market.marketValue or deal.refUnit, listed = listed,
    soldPerDay = GC.SniperDecision.CapPerDay(market) or deal.soldPerDay,
    entryTotal = decision.entryTotal, quantity = decision.quantity,
    -- Forever's AH value or vendor price; retail's exit is a stress price, not a market value.
    refUnit = decision.refUnit or (deal.forever and decision.exitUnit) or deal.refUnit,
    profit = decision.stressProfit, forever = deal.forever, targets = ctx.targets,
    vendorUnit = deal.forever and GC.ForeverValue and GC.ForeverValue.VendorUnit(deal.itemID) or nil,
  }
end

--- Draws the verdict `ctx` holds: { cv (CheckVerdict.Build's answer), decision, deal, market,
-- levels (the book the check read), checkedAt() (GetTime of the board's verdict for the row, nil
-- before any check), figure, figureColor, caption, sentence (what drawVerdict worked out),
-- isPinned(), isHidden(), maxQty() }.
function SI.Paint(d, ctx)
  local DC = GC.DealCard
  local cv, decision, deal = ctx.cv or {}, ctx.decision or {}, ctx.deal or {}
  ctx.state = DC.State(cv.tone)
  -- WoW: Forever's window says every amount in the game's coins, its figure too: "99s" beside
  -- "5g50s" read as two kinds of money (owner, 2026-12-01).
  local fmt = deal.forever and GC.Util.Money or GC.Util.FormatMoney
  -- The figure's amount, for the return beside it: a buy's gold, or WoW: Forever's own figure
  -- (Core/CheckVerdict.lua's hero kind "forever", what the buy makes against the vendor or the AH value).
  local hero = type(cv.hero) == "table" and cv.hero or {}
  local figureCopper = (hero.kind == "gold" or hero.kind == "forever") and type(hero.copper) == "number"
    and hero.copper or nil
  if deal.forever and figureCopper then
    ctx.figure = (figureCopper >= 0 and "+" or "") .. fmt(figureCopper)
  end
  -- The live check is on its way for a row the board offers as a buy (GC.Sniper._BoardBuy): the
  -- panel is laid out as that buy from the board's own figures, dimmed, so the answer changes the
  -- figures and the button and nothing moves. Laid out as a refusal first, the panel jumped from
  -- WATCH and the market tiles to the stepper and BUY half a second later (owner, 2026-12-01).
  if ctx.board then
    ctx.state, decision = "buy", ctx.board
    ctx.decision = decision
    ctx.figure, ctx.caption = "+" .. fmt(decision.stressProfit or 0), nil
    figureCopper = decision.stressProfit
    ctx.figureColor = GC.Kit.Tokens.color.text3
  end
  local limit = decision.ceiling or decision.capUnit or deal.ceiling
  local cheapest = ctx.levels and ctx.levels[1] and ctx.levels[1].unitPrice or decision.entryUnitDisplay or deal.unitPrice
  local refusedHero = ctx.state == "refuse"
    and DC.RefusedHero(cheapest, limit, decision.refUnit or deal.refUnit, deal.forever) or nil
  -- A market buy: the target (sold at the AH value) is the figure, the stress exit the sentence.
  ctx.targets = ctx.state == "buy"
    and DC.Targets(deal, { quantity = decision.quantity, levels = ctx.levels }) or nil
  if ctx.targets and ctx.targets.upside > 0 then
    ctx.figure = "~+" .. fmt(ctx.targets.upside)
    figureCopper = ctx.targets.upside
    ctx.caption = not ctx.board and DC.TargetSentence(ctx.targets) or nil
  end
  -- A buy past the player's own limits: the warning is the sentence, in amber (Core/BuyOverLimit.lua).
  local BOL = GC.BuyOverLimit
  ctx.warning = BOL and BOL.Shown(decision) and BOL.Text(decision.over) or nil
  if ctx.warning == "" then ctx.warning = nil end
  -- "Checked against the live auction house" is what the label over the figure already says.
  local checked = GC.L["Checked against the live auction house a moment ago."]
  if ctx.caption == checked then ctx.caption = nil end
  if ctx.sentence == checked then ctx.sentence = nil end
  -- WoW: Forever: the receipt in place of the tiles, its return beside the figure.
  local f = facts(ctx)
  local tiles = DC.Tiles(ctx.state, f)
  local receipt = deal.forever and GC.DealWeek and GC.DealWeek.Receipt(SI._ReceiptFacts(ctx, f)) or nil
  if receipt and #receipt == 0 then receipt = nil end
  -- The receipt says what the sentence would (what it sells for, what a vendor pays): a buy's hero
  -- is its label, its figure and the return. A warning, and a refusal's reason, still speak.
  if receipt and ctx.state == "buy" then ctx.caption, ctx.sentence = nil, nil end
  d.inspect = {
    ctx = ctx, limit = limit,
    heroH = paintHero(d, ctx, refusedHero),
    ladderH = paintLadder(d, DC.Ladder(ctx.levels, limit, nil, ctx.state == "buy" and decision.quantity or nil)),
    tilesH = not receipt and paintTiles(d, tiles) or nil,
    receiptH = receipt and SI._PaintReceipt(d, receipt, SI._ItemInfo(deal.itemID)) or nil,
    figure = ctx.board and ctx.figure or nil,
    week = receipt and SI._Week(deal, f, cheapest) or nil, -- drawn by SI._FitReceipt
  }
  SI._PaintReturn(d, receipt and ctx.state == "buy" and figureCopper or nil, decision.entryTotal, ctx)
  -- The reason is said in the hero; the status line under it does not say it again.
  local quiet = {}
  for _, reason in ipairs(decision.reasons or {}) do quiet[GC.SniperDecision.ReasonText(reason)] = true end
  quiet[GC.L["live verification required"]] = true
  if type(decision.needsGold) == "number" then
    quiet[(GC.L["not enough gold on this character: you need %s"]):format(GC.Util.FormatGoldCeil(decision.needsGold))] = true
  end
  d.quietReasons = ctx.state ~= "buy" and quiet or nil
  if d.status and d.quietReasons and d.quietReasons[d.status:GetText() or ""] then d.status:SetText("") end
  SI.Refresh(d)
end

-- The header's caps line under the name: what kind of listing, and how many are up.
local function kindLine(deal, levels)
  local listed = deal.avail
  if not listed and levels then
    listed = 0
    for _, level in ipairs(levels) do listed = listed + (level.quantity or 0) end
  end
  local commodity = deal.isCommodity ~= false
  if type(listed) == "number" and listed > 0 then
    return (commodity and GC.L["COMMODITY · %s LISTED"] or GC.L["ITEM · %s LISTED"]):format(GC.DealCard.Count(listed))
  end
  return commodity and GC.L["COMMODITY"] or GC.L["ITEM"]
end

-- Lays the footer out for the verdict and the purchase stage: bottom-up from the panel's foot.
local function layoutFooter(d, flags)
  local T = GC.Theme
  local width = (d:GetWidth() or 320) - 2 * T.pad.m
  local half = math.floor((width - T.pad.xs) / 2)
  local y = T.pad.m
  local function put(btn, x, w, h)
    btn:ClearAllPoints()
    btn:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", T.pad.m + x, y)
    btn:SetSize(w, h)
    btn:Show()
  end
  -- The bottom row: HIDE, with Cancel beside it while a purchase is open on the server.
  if flags.cancel then
    put(d.cancelBtn, 0, half, SMALL_H)
    put(d.hideBtn, half + T.pad.xs, width - half - T.pad.xs, SMALL_H)
  else
    d.cancelBtn:Hide()
    put(d.hideBtn, 0, width, SMALL_H)
  end
  y = y + SMALL_H + T.pad.xs
  -- The panel's own button, always here: BUY (or Confirm) on a buy, CHECK as a secondary on a
  -- refusal. Switched only when it changes: the purchase flow colours its label (a red Confirm),
  -- and a variant change repaints it.
  local refusal = (flags.watch or flags.raise) and not flags.buy
  local variant = refusal and "ghost" or "primary"
  if d.inspectVariant ~= variant then
    d.inspectVariant = variant
    d.primaryBtn:SetVariant(variant)
  end
  put(d.primaryBtn, 0, width, PRIMARY_H)
  y = y + PRIMARY_H + T.pad.xs
  -- The top row: WATCH on a refusal, the quantity stepper on a buy.
  local steppers = { d.qtyMinus, d.qtyBox, d.qtyPlus, d.qtyAll }
  if refusal and not flags.raise then
    put(d.watchBtn, 0, width, TOP_ROW_H)
  else
    d.watchBtn:Hide()
  end
  if flags.qty and d.qtyBox and (flags.raise or not refusal) then
    local x = 0
    for _, w in ipairs(steppers) do
      local wide = w == d.qtyBox and 64 or w == d.qtyAll and 70 or STEP_H + 2
      put(w, x, wide, w == d.qtyBox and 18 or STEP_H)
      x = x + wide + T.pad.xs
    end
  else
    for _, w in ipairs(steppers) do if w then w:Hide() end end
  end
end

--- Repaints what moves while the panel is up: the check's age and the footer, which follows the
-- purchase stage (Cancel stays while a purchase is open on the server).
function SI.Refresh(d, force)
  local inspect = d.inspect
  local ctx = inspect and inspect.ctx
  if not ctx then return end
  local DC = GC.DealCard
  -- Read live: the board records the check's verdict after the panel is stamped with it.
  local at = ctx.checkedAt and ctx.checkedAt() or nil
  local age = at and GetTime and math.max(0, GetTime() - at) or nil
  local cv = ctx.cv or {}
  -- Past the player's own limits ("Buy anyway", Core/BuyOverLimit.lua): their call, not a verdict.
  local label = inspect.pending and GC.L["Checking..."] or ctx.warning and GC.L["YOUR CALL"]
    or DC.HeroLabel(cv.tone, age, cv.group)
  if d.verdictLabel:GetText() ~= label then d.verdictLabel:SetText(label) end
  local kind = SI._GearLine(ctx.deal or {}) or kindLine(ctx.deal or {}, ctx.levels)
  if d.kindText:GetText() ~= kind then
    d.kindText:SetText(kind)
    if d.fitHeader then d.fitHeader() end -- a second line moves the blocks down
  end

  local row = d.row
  local deal = ctx.deal or {}
  local single = deal.isCommodity == false
  local flags = DC.Footer(ctx.state, row and row.purchaseStage, deal.isCommodity and not single,
    ctx.raise and ctx.raise())
  local limit = inspect.limit
  local pinned = ctx.isPinned and ctx.isPinned() or false
  d.watchBtn:SetLabel(pinned and GC.L["STOP WATCHING"]
    or limit and (GC.L["WATCH FOR UNDER %s"]):format(GC.Util.FormatMoney(limit)) or GC.L["WATCH THIS ITEM"])
  local hidden = ctx.isHidden and ctx.isHidden() or false
  d.hideBtn:SetLabel(hidden and GC.L["SHOW THIS ITEM AGAIN"]
    or ctx.state == "buy" and GC.L["HIDE THIS ITEM"] or GC.L["HIDE ITEM"])
  local most = ctx.maxQty and ctx.maxQty() or nil
  d.qtyAll:SetLabel(most and (GC.L["ALL %s"]):format(GC.DealCard.Count(most)) or GC.L["ALL"])
  local sig = table.concat({ tostring(flags.watch), tostring(flags.check), tostring(flags.cancel),
    tostring(flags.buy), tostring(flags.qty), tostring(flags.raise), tostring(d:GetWidth()) }, "|")
  if force or sig ~= inspect.footerSig then
    inspect.footerSig = sig
    layoutFooter(d, flags)
  end
end

--- The panel was stamped with what the board knew, and the live check is on its way: the label
-- says so, and the figure waits for the answer (never a "-" in its place).
function SI.Pending(d)
  local inspect = d.inspect
  if not (inspect and inspect.ctx) then return end
  inspect.pending = true
  -- A board buy keeps the board's figure, dimmed, where the answer's will be (SI.Paint).
  if inspect.figure then
    d.verdictAmount:SetText(inspect.figure)
    colour(d.verdictAmount, GC.Kit.Tokens.color.text3)
    d.verdictAmount:Show()
  else
    d.verdictAmount:Hide()
  end
  SI.Refresh(d)
end

-- For the specs: the footer flags the panel last laid out.
function SI._Flags(d)
  local ctx = d.inspect and d.inspect.ctx
  if not ctx then return nil end
  local deal = ctx.deal or {}
  return GC.DealCard.Footer(ctx.state, d.row and d.row.purchaseStage, deal.isCommodity and deal.isCommodity ~= false,
    ctx.raise and ctx.raise())
end

-- ---------------------------------------------------------------------------------------------
-- WoW: Forever: the receipt
-- ---------------------------------------------------------------------------------------------

-- Fields, not locals: what this file adds sits in SI.
SI._DIM = {
  TILE_TALL_H = 50, -- a tile with a label of two lines
  TITLE_H = 16,     -- a section's caps title
  ROW_ICON = 20,    -- a row's icon
  ROW_PAD = 4,      -- over and under a row's text
  VALUE_GAP = 8,    -- between a row's words and its amount
}

-- The client's item info as Core/DealWeek.lua reads it; nil while the item is not loaded.
function SI._ItemInfo(itemID)
  if not (type(itemID) == "number" and C_Item and C_Item.GetItemInfo) then return nil end
  return GC.DealWeek.Info(C_Item.GetItemInfo(itemID))
end

--- The line under the name for a WoW: Forever lot of gear: its kind, item level and the level it
-- requires. nil for anything else, which keeps "COMMODITY · 412 LISTED".
function SI._GearLine(deal)
  if not (deal.forever and deal.isCommodity == false and GC.DealWeek) then return nil end
  return GC.DealWeek.Header(SI._ItemInfo(deal.itemID))
end

--- What Core/DealWeek.lua's Receipt reads, from the window's context and its facts (`f`, as
-- Core/DealCard.lua's Tiles reads them): the row's sales (its version's, else the item's), how many
-- listings sell, the version and the item's name, any version's middle, and how many are up.
function SI._ReceiptFacts(ctx, f)
  local deal, D, DW = ctx.deal or {}, GC.Data or {}, GC.DealWeek
  local itemID = deal.itemID
  local version = type(deal.version) == "string" and deal.version or nil
  local itemSales = D.ForeverSales and type(itemID) == "number" and D.ForeverSales(itemID) or nil
  local versionSales = version and D.ForeverVersionSales and D.ForeverVersionSales(itemID, version) or nil
  local suffixed = DW.Suffixed(version)
  local info = SI._ItemInfo(itemID)
  local single = deal.isCommodity == false
  local value = single and suffixed and D.ForeverValueFor and D.ForeverValueFor(itemID) or nil
  return {
    state = ctx.state, pay = f.entryTotal, qty = f.quantity, ref = f.refUnit, kind = deal.forever,
    vendorUnit = f.vendorUnit, sales = DW.Sales(version, versionSales, itemSales),
    chance = D.ForeverSellChance and type(itemID) == "number" and D.ForeverSellChance(itemID) or nil,
    suffixed = suffixed, base = info and info.name, whole = suffixed and itemSales and itemSales.median or nil,
    single = single, up = single and deal.avail or nil, total = type(value) == "table" and value.currentQty or nil,
  }
end

function SI._BuildReceipt(d)
  local T, K, ink = GC.Theme, GC.Kit.Tokens.color, GC.Kit.Tokens.ink
  local Z = SI._DIM
  local b = CreateFrame("Frame", nil, d)
  b:Hide()
  b.titles, b.rows = {}, {}
  for i = 1, 2 do
    local title = T.Heading(b, 10)
    colour(title, K.text3)
    b.titles[i] = title
  end
  for i = 1, 8 do
    local row = { icon = b:CreateTexture(nil, "ARTWORK") }
    row.icon:SetSize(Z.ROW_ICON, Z.ROW_ICON)
    row.label = T.Label(b, 11)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(true)
    colour(row.label, K.text1)
    row.sub = T.Label(b, 9)
    row.sub:SetJustifyH("LEFT")
    row.sub:SetWordWrap(true)
    colour(row.sub, K.text3)
    row.value = T.Num(b, 12, true)
    row.value:SetJustifyH("RIGHT")
    row.value:SetWordWrap(false)
    row.rule = T.Solid(b, "BACKGROUND", ink(0.06))
    row.rule:SetHeight(1)
    b.rows[i] = row
  end
  -- The return beside the hero's figure, right-aligned on its line, its label under it.
  local hero = d.verdictAmount and d.verdictAmount:GetParent()
  if hero then
    d.returnValue = T.Num(hero, 16, true)
    d.returnValue:SetJustifyH("RIGHT")
    d.returnValue:SetPoint("TOPRIGHT", hero, "TOPRIGHT", -T.pad.m, -(T.pad.s + KICKER_H + T.pad.xs))
    d.returnValue:Hide()
    d.returnLabel = T.Heading(hero, 8)
    d.returnLabel:SetJustifyH("RIGHT")
    d.returnLabel:SetPoint("TOPRIGHT", d.returnValue, "BOTTOMRIGHT", 0, -2)
    colour(d.returnLabel, K.text3)
    d.returnLabel:Hide()
  end
  d.receiptBlock = b
  if GC.ForeverWeekUI then d.weekChart = GC.ForeverWeekUI.Build(b) end
end

--- What the week's chart is drawn from: the item's last 7 days, what one unit costs here, and what a
-- day's price has to be to return it (green over it, red under). nil for a version with a suffix,
-- with no price, on retail.
function SI._Week(deal, f, cheapest)
  if not (GC.ForeverWeekUI and GC.Data and GC.Data.ForeverWeek) or GC.DealWeek.Suffixed(deal.version) then return nil end
  local week = type(deal.itemID) == "number" and GC.Data.ForeverWeek(deal.itemID) or nil
  local unit = type(f.entryTotal) == "number" and type(f.quantity) == "number" and f.quantity > 0
    and f.entryTotal / f.quantity or cheapest
  if not (week and type(unit) == "number" and unit > 0) then return nil end
  return { week = week, base = unit, goodFrom = GC.ForeverWeek.BreakEven(unit), soft = GC.Kit.Tokens.color.loss,
    note = GC.L["Green: that day's price covers this lot and the auction house's 5%."] }
end

local function rowParts(row, shown)
  for _, part in ipairs({ row.icon, row.label, row.sub, row.value, row.rule }) do
    if shown then part:Show() else part:Hide() end
  end
end

--- Draws the receipt (Core/DealWeek.lua's Receipt) and answers its height. Each title and row
-- keeps the height it ends at (b.parts), for SI.Stack to leave out the last rows on a short panel.
-- `info`: the item's (SI._ItemInfo), for its icon.
function SI._PaintReceipt(d, sections, info)
  local b = d.receiptBlock
  if not (b and sections and #sections > 0) then return nil end
  local T, K, Z = GC.Theme, GC.Kit.Tokens.color, SI._DIM
  local tones = { gold = K.goldText, profit = K.profit, dim = K.text2 }
  local itemIcon = info and info.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
  local inner = (d:GetWidth() or 320) - 2 - 2 * T.pad.m
  local x0, y = T.pad.m, -T.pad.xs
  for _, title in ipairs(b.titles) do title:Hide() end
  for _, row in ipairs(b.rows) do rowParts(row, false) end
  b.parts = {}
  local used = 0
  for si, section in ipairs(sections) do
    local title = b.titles[si]
    if title then
      if si > 1 then y = y - T.pad.s end
      title:ClearAllPoints()
      title:SetPoint("TOPLEFT", b, "TOPLEFT", x0, y - 2)
      title:SetText(section.title)
      title:Show()
      y = y - Z.TITLE_H
      b.parts[#b.parts + 1] = { title = title, bottom = -y }
    end
    for _, item in ipairs(section.rows) do
      used = used + 1
      local row = b.rows[used]
      if not row then break end
      row.value:SetText(item.value)
      colour(row.value, tones[item.tone] or K.text1)
      local textW = inner - Z.ROW_ICON - T.pad.s - math.ceil(row.value:GetStringWidth() or 0) - Z.VALUE_GAP
      row.label:SetWidth(textW)
      row.label:SetText(item.label)
      local h = measured(row.label, 12)
      -- Rows are reused from item to item: a row with no line under it clears the last one's.
      row.sub:SetWidth(textW)
      row.sub:SetText(item.sub or "")
      if item.sub then h = h + 1 + measured(row.sub, 10) end
      local rowH = math.max(Z.ROW_ICON, h) + 2 * Z.ROW_PAD
      local mid = y - rowH / 2
      row.icon:SetTexture((item.icon == "item" or item.icon == "itemDim") and itemIcon or item.icon)
      row.icon:SetAlpha(item.icon == "itemDim" and 0.55 or 1)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("LEFT", b, "TOPLEFT", x0, mid)
      row.label:ClearAllPoints()
      row.label:SetPoint("TOPLEFT", b, "TOPLEFT", x0 + Z.ROW_ICON + T.pad.s, y - (rowH - h) / 2)
      row.sub:ClearAllPoints()
      row.sub:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -1)
      row.value:ClearAllPoints()
      row.value:SetPoint("RIGHT", b, "TOPLEFT", x0 + inner, mid)
      y = y - rowH
      row.rule:ClearAllPoints()
      row.rule:SetPoint("TOPLEFT", b, "TOPLEFT", x0, y)
      row.rule:SetWidth(inner)
      rowParts(row, true)
      if not item.sub then row.sub:Hide() end
      b.parts[#b.parts + 1] = { row = row, bottom = -y }
    end
  end
  return -y + T.pad.s
end

--- The return beside the hero's figure: what the figure (`copper`) makes on what the buy costs
-- (`total`), so the two always agree; nothing without both. Dimmed while the live check is on its way.
function SI._PaintReturn(d, copper, total, ctx)
  if not d.returnValue then return end
  if not (type(copper) == "number" and copper > 0 and type(total) == "number" and total > 0) then
    d.returnValue:Hide()
    d.returnLabel:Hide()
    return
  end
  local K = GC.Kit.Tokens.color
  d.returnValue:SetText(("+%d%%"):format(math.floor(copper / total * 100 + 0.5)))
  colour(d.returnValue, ctx.board and K.text3 or K.profit)
  d.returnLabel:SetText(GC.L["RETURN"])
  d.returnValue:Show()
  d.returnLabel:Show()
end

--- The week's chart under the receipt's rows, as tall as `room` leaves it, and only with every row
-- above it shown (`all`): a figure never gives way to it. Answers where the receipt ends.
function SI._FitWeek(d, all, bottom, room)
  if not d.weekChart then return bottom end
  local T, WU = GC.Theme, GC.ForeverWeekUI
  local top = bottom + T.pad.xs
  local height = math.min(WU.MAX_H, type(room) == "number" and math.floor(room - top - T.pad.s) or WU.MAX_H)
  local week = all and height >= WU.MIN_H and d.inspect and d.inspect.week or nil
  if not WU.Paint(d.weekChart, week, (d:GetWidth() or 320) - 2 - 2 * T.pad.m, height) then return bottom end
  d.weekChart:ClearAllPoints()
  d.weekChart:SetPoint("TOPLEFT", d.receiptBlock, "TOPLEFT", T.pad.m, -top)
  return top + height
end

--- How much of the receipt fits `room` pixels: the week's chart goes first, then its last rows, and
-- a title with no row left under it goes with them. Answers the height shown, 0 when not even a
-- title fits.
function SI._FitReceipt(d, room)
  local b = d.receiptBlock
  local parts = b and b.parts or {}
  local pad = GC.Theme.pad.s
  local keep = #parts
  if type(room) == "number" then
    while keep > 0 and parts[keep].bottom + pad > room do keep = keep - 1 end
    -- A title is never the last thing shown.
    while keep > 0 and parts[keep].title do keep = keep - 1 end
  end
  for i, part in ipairs(parts) do
    if part.title then
      if i <= keep then part.title:Show() else part.title:Hide() end
    else
      rowParts(part.row, i <= keep)
      if i <= keep and (part.row.sub:GetText() or "") == "" then part.row.sub:Hide() end
    end
  end
  local bottom = SI._FitWeek(d, keep > 0 and keep == #parts, keep > 0 and parts[keep].bottom or 0, room)
  return keep > 0 and bottom + pad or 0
end

--- The inspector's blocks under the hero, in their order, as layoutBlocks (UI/SniperFrame.lua)
-- stacks them: each { block, height, on }. The receipt takes what room the panel has left: its
-- last rows go first (SI._FitReceipt). The panel never grows for it.
function SI.Stack(d)
  local inspect = d.inspect or {}
  local h = d:GetHeight() or 0
  local room = h > 0 and (h - (d.headerH or 0) - STATUS_H - (d.footerH or 0)) or nil
  -- A commodity's requote banner takes its slot over the status line (UI/SniperFrame.lua's createDialog).
  local deal = inspect.ctx and inspect.ctx.deal or {}
  if room and deal.isCommodity ~= false and d.banner then
    room = room - (d.banner:GetHeight() or 0) - GC.Theme.pad.xs
  end
  local fixed = (inspect.heroH or 0) + (inspect.ladderH or 0) + (inspect.tilesH or 0)
  local receiptH = 0
  if inspect.receiptH then receiptH = SI._FitReceipt(d, room and room - fixed or nil) end
  return {
    { block = d.ladderBlock, height = inspect.ladderH or 0, on = inspect.ladderH ~= nil },
    { block = d.tilesBlock, height = inspect.tilesH or 0, on = inspect.tilesH ~= nil },
    { block = d.receiptBlock, height = receiptH, on = receiptH > 0 },
  }
end
