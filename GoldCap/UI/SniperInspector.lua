local _, GC = ...

-- The check panel's answer, drawn (UI/SniperFrame.lua's createDialog builds the panel and calls
-- Build; drawVerdict calls Paint on every stamp). What it shows is decided in Core/DealCard.lua and
-- Core/CheckVerdict.lua; this places it:
--
--   the hero: a small caps line with the answer and how long ago the live check gave it, one big
--     figure, and ONE sentence -- the reason a refusal is given once, never again below it;
--   CHEAPEST LISTINGS: the five cheapest price levels the check read, a bar per level against
--     its quantity, green under the buy limit, and a dashed gold line at the limit;
--   SOLD THIS WEEK (WoW: Forever, when its payload has the item's sales): the price bar and three
--     figures (Core/DealWeek.lua decides them);
--   the stat tiles;
--   ON THE AUCTION HOUSE NOW (WoW: Forever, a single lot): how many of the version are up;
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
  d.kindText = T.Num(d, 9)
  d.kindText:SetJustifyH("LEFT")
  d.kindText:SetWordWrap(false)
  colour(d.kindText, K.text3)
  -- The caps line wraps: a piece of gear's (Core/DealWeek.lua's Header) runs long in German.
  d.kindText:SetWordWrap(true)
  buildLadder(d, act)
  buildTiles(d)
  SI._BuildWeek(d)
  SI._BuildUp(d)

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
  -- The live check is on its way for a row the board offers as a buy (GC.Sniper._BoardBuy): the
  -- panel is laid out as that buy from the board's own figures, dimmed, so the answer changes the
  -- figures and the button and nothing moves. Laid out as a refusal first, the panel jumped from
  -- WATCH and the market tiles to the stepper and BUY half a second later (owner, 2026-12-01).
  if ctx.board then
    ctx.state, decision = "buy", ctx.board
    ctx.decision = decision
    ctx.figure, ctx.caption = "+" .. GC.Util.FormatMoney(decision.stressProfit or 0), nil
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
    ctx.figure = "~+" .. GC.Util.FormatMoney(ctx.targets.upside)
    ctx.caption = not ctx.board and DC.TargetSentence(ctx.targets) or nil
  end
  -- A buy past the player's own limits: the warning is the sentence, in amber (Core/BuyOverLimit.lua).
  local BOL = GC.BuyOverLimit
  ctx.warning = BOL and BOL.Shown(decision) and BOL.Text(decision.over) or nil
  if ctx.warning == "" then ctx.warning = nil end
  -- WoW: Forever: what the item sold this week. A version priced on its own sales says so in the
  -- sentence, the same before the check answers and after it; "Checked against the live auction
  -- house" is what the label over the figure already says.
  local week = SI._Week(ctx, cheapest)
  local checked = GC.L["Checked against the live auction house a moment ago."]
  if ctx.caption == checked then ctx.caption = nil end
  if ctx.sentence == checked then ctx.sentence = nil end
  if week and week.sentence and ctx.state == "buy" then ctx.caption = week.sentence end
  local first, second, icon = SI._UpLines(ctx)
  d.inspect = {
    ctx = ctx, limit = limit,
    heroH = paintHero(d, ctx, refusedHero),
    ladderH = paintLadder(d, DC.Ladder(ctx.levels, limit, nil, ctx.state == "buy" and decision.quantity or nil)),
    tilesH = paintTiles(d, DC.Tiles(ctx.state, facts(ctx))),
    weekH = SI._PaintWeek(d, week),
    figure = ctx.board and ctx.figure or nil,
  }
  d.inspect.upH, d.inspect.upLine2H = SI._PaintUp(d, first, second, icon)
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
-- WoW: Forever: SOLD THIS WEEK and ON THE AUCTION HOUSE NOW
-- ---------------------------------------------------------------------------------------------

-- Fields, not locals: what this file adds sits in SI.
SI._DIM = {
  TILE_TALL_H = 50,  -- a tile with a label of two lines
  TITLE_H = 14,      -- a block's caps title
  LABEL_H = 12,      -- a line of the small labels around the bar
  BAR_H = 6, DOT = 8, TICK_H = 12,
  STAT_H = 16,       -- a figure under the bar
  ICON = 14,         -- the item's icon before each line of ON THE AUCTION HOUSE NOW
}

-- The client's item info as Core/DealWeek.lua reads it; nil while the item is not loaded.
function SI._ItemInfo(itemID)
  if not (type(itemID) == "number" and C_Item and C_Item.GetItemInfo) then return nil end
  return GC.DealWeek.Info(C_Item.GetItemInfo(itemID))
end

--- The caps line under the name for a WoW: Forever lot of gear: its kind, item level and the level
-- it requires. nil for anything else, which keeps "COMMODITY · 412 LISTED".
function SI._GearLine(deal)
  if not (deal.forever and deal.isCommodity == false and GC.DealWeek) then return nil end
  return GC.DealWeek.Header(SI._ItemInfo(deal.itemID))
end

--- What the window shows of the item's sales this week, from the Forever payload: nil without its
-- figures (always on retail, whose payload has none). `lot`: what one costs.
function SI._Week(ctx, lot)
  local deal, D, DW = ctx.deal or {}, GC.Data, GC.DealWeek
  if not (DW and D and D.ForeverSales and type(deal.itemID) == "number") then return nil end
  local itemSales = D.ForeverSales(deal.itemID)
  local version = type(deal.version) == "string" and deal.version or nil
  local versionSales = version and D.ForeverVersionSales and D.ForeverVersionSales(deal.itemID, version) or nil
  local sales = DW.Sales(version, versionSales, itemSales)
  if not sales then return nil end
  local suffixed = DW.Suffixed(version)
  local info = SI._ItemInfo(deal.itemID)
  local base = info and info.name
  local versionName = suffixed and GC.Sniper and GC.Sniper._DealVersion and GC.Sniper._DealVersion(deal) or nil
  local whole = suffixed and itemSales and itemSales.median or nil
  return {
    sales = sales, suffixed = suffixed, base = base,
    suffix = suffixed and DW.Suffix(versionName, base) or nil,
    bar = DW.Bar({ median = sales.median, p25 = sales.p25, lot = lot, whole = whole, word = DW.LastWord(base) }),
    stats = DW.Stats(sales, D.ForeverSellChance and D.ForeverSellChance(deal.itemID)),
    sentence = deal.forever == "market" and suffixed
      and DW.Sentence({ base = base, whole = whole, sales = sales.sales, median = sales.median }) or nil,
  }
end

--- ON THE AUCTION HOUSE NOW's two lines for a WoW: Forever single lot, and the item's icon; nil
-- for anything else. Read from the item and the lot, with or without the week's sales.
function SI._UpLines(ctx)
  local deal, DW = ctx.deal or {}, GC.DealWeek
  if not (deal.forever and deal.isCommodity == false and DW) then return nil, nil, nil end
  local suffixed = DW.Suffixed(deal.version)
  local value = suffixed and GC.Data and GC.Data.ForeverValueFor and GC.Data.ForeverValueFor(deal.itemID) or nil
  local info = SI._ItemInfo(deal.itemID)
  local base = info and info.name
  local versionName = suffixed and GC.Sniper and GC.Sniper._DealVersion and GC.Sniper._DealVersion(deal) or nil
  local first, second = DW.UpLines({ up = deal.avail, suffix = suffixed and DW.Suffix(versionName, base) or nil,
    suffixed = suffixed, base = base, total = type(value) == "table" and value.currentQty or nil })
  return first, second, info and info.icon
end

function SI._BuildWeek(d)
  local T, K, ink = GC.Theme, GC.Kit.Tokens.color, GC.Kit.Tokens.ink
  local Z = SI._DIM
  local b = CreateFrame("Frame", nil, d)
  b:Hide()
  b.title = T.Heading(b, 10)
  b.title:SetText(GC.L["SOLD THIS WEEK"])
  colour(b.title, K.text3)
  -- The version's suffix beside the title, on a small plaque with a ring.
  b.tag = T.Card(b, ink(0.04), ink(0.14), true)
  b.tag:SetHeight(Z.TITLE_H)
  b.tagText = T.Num(b.tag, 9)
  b.tagText:SetPoint("CENTER", b.tag, "CENTER", 0, 0)
  b.tagText:SetWordWrap(false)
  colour(b.tagText, K.text2)
  b.track = T.Solid(b, "BACKGROUND", ink(0.08))
  b.track:SetHeight(Z.BAR_H)
  b.range = T.Solid(b, "ARTWORK", K.profit)
  b.range:SetHeight(Z.BAR_H)
  b.tick = T.Solid(b, "OVERLAY", K.text3)
  b.tick:SetSize(2, Z.TICK_H)
  b.dot = T.Solid(b, "OVERLAY", K.goldText)
  b.dot:SetSize(Z.DOT, Z.DOT)
  b.payLabel = T.Num(b, 9)
  colour(b.payLabel, K.goldText)
  b.rangeLabel = T.Label(b, 10)
  colour(b.rangeLabel, K.profit)
  b.wholeLabel = T.Label(b, 10)
  colour(b.wholeLabel, K.text3)
  for _, fs in ipairs({ b.payLabel, b.rangeLabel, b.wholeLabel }) do fs:SetWordWrap(false) end
  b.stats = {}
  for i = 1, 3 do
    local value = T.Num(b, 13, true)
    value:SetJustifyH("LEFT")
    colour(value, K.text1)
    local label = T.Label(b, 9)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    colour(label, K.text3)
    b.stats[i] = { value = value, label = label }
  end
  d.weekBlock = b
end

-- A label over or under the bar, at share `at` of the bar `inner` wide that starts `x0` in, never
-- past either end of it (Core/DealWeek.lua's Place).
function SI._BarLabel(block, fs, text, at, x0, inner, y)
  fs:SetText(text)
  fs:ClearAllPoints()
  local w = math.ceil(fs:GetStringWidth() or 0)
  fs:SetPoint("TOPLEFT", block, "TOPLEFT", x0 + GC.DealWeek.Place(at, w, inner), y)
  fs:Show()
end

--- Draws SOLD THIS WEEK and answers its height; nil (and nothing drawn) without `week`.
function SI._PaintWeek(d, week)
  local b = d.weekBlock
  if not (b and week) then return nil end
  local T, Z = GC.Theme, SI._DIM
  local inner = (d:GetWidth() or 320) - 2 - 2 * T.pad.m
  local x0 = T.pad.m
  local y = -T.pad.s
  b.title:ClearAllPoints()
  b.title:SetPoint("TOPLEFT", b, "TOPLEFT", x0, y)
  if week.suffix then
    b.tagText:SetText(week.suffix)
    b.tag:SetWidth(math.ceil(b.tagText:GetStringWidth() or 0) + 2 * T.pad.xs)
    b.tag:ClearAllPoints()
    b.tag:SetPoint("LEFT", b.title, "RIGHT", T.pad.s, 0)
    b.tag:Show()
  else
    b.tag:Hide()
  end
  y = y - Z.TITLE_H - T.pad.xs
  local bar = week.bar
  local parts = { b.track, b.range, b.tick, b.dot, b.payLabel, b.rangeLabel, b.wholeLabel }
  for _, part in ipairs(parts) do part:Hide() end
  if bar then
    -- Over the bar: the lot, in gold.
    if bar.pay then SI._BarLabel(b, b.payLabel, bar.payLabel, bar.pay, x0, inner, y) end
    y = y - Z.LABEL_H
    local mid = y - Z.TICK_H / 2
    b.track:ClearAllPoints()
    b.track:SetPoint("LEFT", b, "TOPLEFT", x0, mid)
    b.track:SetWidth(inner)
    b.track:Show()
    b.range:ClearAllPoints()
    b.range:SetPoint("LEFT", b, "TOPLEFT", x0 + math.floor(inner * bar.from + 0.5), mid)
    b.range:SetWidth(math.max(2, math.floor(inner * (bar.to - bar.from) + 0.5)))
    b.range:Show()
    if bar.whole then
      b.tick:ClearAllPoints()
      b.tick:SetPoint("CENTER", b, "TOPLEFT", x0 + math.floor(inner * bar.whole + 0.5), mid)
      b.tick:Show()
    end
    if bar.pay then
      b.dot:ClearAllPoints()
      b.dot:SetPoint("CENTER", b, "TOPLEFT", x0 + math.floor(inner * bar.pay + 0.5), mid)
      b.dot:Show()
    end
    y = y - Z.TICK_H - 2
    -- Under it, a row each: where half of it sold, and where any version sits.
    SI._BarLabel(b, b.rangeLabel, bar.range, (bar.from + bar.to) / 2, x0, inner, y)
    y = y - Z.LABEL_H
    if bar.whole then
      SI._BarLabel(b, b.wholeLabel, bar.wholeLabel, bar.whole, x0, inner, y)
      y = y - Z.LABEL_H
    end
    y = y - T.pad.xs
  end
  local col = math.floor(inner / 3)
  local labelH = 0
  for i, stat in ipairs(b.stats) do
    local s = week.stats[i]
    if s then
      stat.value:ClearAllPoints()
      stat.value:SetPoint("TOPLEFT", b, "TOPLEFT", x0 + (i - 1) * col, y)
      stat.value:SetText(s.value)
      stat.label:ClearAllPoints()
      stat.label:SetPoint("TOPLEFT", b, "TOPLEFT", x0 + (i - 1) * col, y - Z.STAT_H)
      stat.label:SetWidth(col - T.pad.xs)
      stat.label:SetText(s.label)
      labelH = math.max(labelH, measured(stat.label, Z.LABEL_H))
      stat.value:Show()
      stat.label:Show()
    else
      stat.value:Hide()
      stat.label:Hide()
    end
  end
  if #week.stats > 0 then y = y - Z.STAT_H - labelH end
  return -y + T.pad.s
end

function SI._BuildUp(d)
  local T, K = GC.Theme, GC.Kit.Tokens.color
  local b = CreateFrame("Frame", nil, d)
  b:Hide()
  b.title = T.Heading(b, 10)
  b.title:SetText(GC.L["ON THE AUCTION HOUSE NOW"])
  colour(b.title, K.text3)
  b.lines = {}
  for i = 1, 2 do
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(SI._DIM.ICON, SI._DIM.ICON)
    local text = T.Label(b, 11)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    colour(text, i == 1 and K.text2 or K.text3)
    b.lines[i] = { icon = icon, text = text }
  end
  d.upBlock = b
end

--- Draws ON THE AUCTION HOUSE NOW: answers its height with the first line, and what the second
-- adds (0 without one). Nothing (nil) without a first line.
function SI._PaintUp(d, first, second, icon)
  local b = d.upBlock
  if not (b and first) then return nil, nil end
  local T, Z = GC.Theme, SI._DIM
  local inner = (d:GetWidth() or 320) - 2 - 2 * T.pad.m
  local y = -T.pad.s
  b.title:ClearAllPoints()
  b.title:SetPoint("TOPLEFT", b, "TOPLEFT", T.pad.m, y)
  y = y - Z.TITLE_H - T.pad.xs
  local heights = {}
  for i, line in ipairs(b.lines) do
    local text = i == 1 and first or second
    if text then
      line.icon:SetTexture(icon)
      line.icon:ClearAllPoints()
      line.icon:SetPoint("TOPLEFT", b, "TOPLEFT", T.pad.m, y)
      line.text:ClearAllPoints()
      line.text:SetPoint("TOPLEFT", b, "TOPLEFT", T.pad.m + Z.ICON + T.pad.xs, y - 1)
      line.text:SetWidth(inner - Z.ICON - T.pad.xs)
      line.text:SetText(text)
      heights[i] = math.max(Z.ICON, measured(line.text, Z.ICON)) + T.pad.xs
      y = y - heights[i]
      line.icon:Show()
      line.text:Show()
    else
      line.icon:Hide()
      line.text:Hide()
    end
  end
  return Z.TITLE_H + T.pad.s + T.pad.xs + heights[1] + T.pad.s, heights[2] or 0
end

--- The inspector's blocks under the hero, in their order, as layoutBlocks (UI/SniperFrame.lua)
-- stacks them: each { block, height, on }. All of them fit the panel as it is: the second line
-- of ON THE AUCTION HOUSE NOW goes first, then that block, then SOLD THIS WEEK (Core/DealWeek.lua's
-- Fit). The panel never grows for them.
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
  local weekShown, lines = true, 0
  if GC.DealWeek then
    weekShown, lines = GC.DealWeek.Fit(room, fixed, inspect.weekH, inspect.upH, inspect.upLine2H)
  end
  if d.upBlock then
    local second = d.upBlock.lines[2]
    if lines == 2 then
      second.icon:Show()
      second.text:Show()
    else
      second.icon:Hide()
      second.text:Hide()
    end
  end
  return {
    { block = d.ladderBlock, height = inspect.ladderH or 0, on = inspect.ladderH ~= nil },
    { block = d.weekBlock, height = inspect.weekH or 0, on = inspect.weekH ~= nil and weekShown },
    { block = d.tilesBlock, height = inspect.tilesH or 0, on = inspect.tilesH ~= nil },
    { block = d.upBlock, height = (inspect.upH or 0) + (lines == 2 and inspect.upLine2H or 0), on = lines > 0 },
  }
end
