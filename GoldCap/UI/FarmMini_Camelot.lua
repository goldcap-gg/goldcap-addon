local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc): the farm window over the game, the owner's mockup of
-- 07.12, two sizes on one toggle. Small: gold an hour (before five minutes, how long until it), the
-- session's clock and what it earned, and a bag pill once LOW_BAGS or fewer slots are free; its hover
-- is the SOLD card's farm tooltip (UI/SoldFarm_Camelot.lua). Bigger: the zone, NOW / PAUSED / LAST
-- FARM and the clock, gold an hour and the player's usual, coin, items and earned, the best loot with
-- where each sells better, the free bag slots, the items without an AH price, New session and Open
-- FARM. What it shows is Core/FarmView.lua's Mini, read through GC.FarmClient.Mini: this file only
-- paints it, and every widget is made once.
--
-- Off until the player turns it on (settings.sniper.farmMini): the X on it, /gc farm mini, the
-- minimap button's menu, Settings > Loot and farm and the FARM tab all go through SetOn. Its size is
-- settings.sniper.farmMiniBig, its place settings.sniper.farmMiniAt (its top left over the screen's
-- bottom left, as the loot card's lootCardAt), dragged by its body and kept on the screen; until the
-- first drag, the left of the screen a little above the middle, clear of the loot card at the top
-- centre. While it shows, a ticker reads the model once a second and a read that changes no word
-- paints nothing. Labels wrap and the window grows: nothing is cut. No protected call: a plain frame
-- on UIParent, so Alt+Z hides it with the rest of the interface.
GC.FarmMini = GC.FarmMini or {}
local M = GC.FarmMini

local C = {
  PAD = 10, GAP = 8, SMALL = 4, COL_GAP = 14,
  MIN_W = 200, LEFT_MAX = 130, RIGHT_MAX = 150, NONE_W = 190,  -- the small window
  BIG_W = 300, HEAD_H = 30, PX = 8,                              -- the bigger one
  BTN = 18, ICON_GLYPH = 10, DOT = 8, LOGO = 16, PILL_H = 16, PILL_ICON = 12,
  ICON = 20, CHIP_H = 16, CHIP_PAD = 5, CHIP_MIN = 28, ACTION_H = 24, BAG_ICON = 16,
  LOW_BAGS = 5,       -- free slots from which the small window shows its bag pill
  TICK = 1,           -- seconds between two reads while it shows
  DEFAULT_X = 16, DEFAULT_Y = 60,
}
M.C = C

-- The window and its widgets (fields here so the spec reads them); state: the last paint's words,
-- the ticker, whether the hidden line was said.
local view = {}
M._view = view
local state = {}
M._state = state

local Theme, KP, Tokens, B
-- The tints a paint picks from, made once at build (a derived token is registered each time it is
-- made, so a paint must not make them).
local TINT

local function settings() return GC.db and GC.db.settings and GC.db.settings.sniper or nil end
local function isOn() local cfg = settings(); return cfg ~= nil and cfg.farmMini == true end
local function isBig() local cfg = settings(); return cfg ~= nil and cfg.farmMiniBig == true end

-- Text ---------------------------------------------------------------------------------------------

local function track(fs) return KP.track(view.frame, fs) end

-- Writes `text` only when the string holds other text: a tick that moves nothing writes nothing.
local function put(fs, text)
  text = text or ""
  if fs:GetText() ~= text then KP.setText(fs, text) end
  fs:Show()
end

local function widthOf(fs)
  return fs.GetUnboundedStringWidth and math.ceil(fs:GetUnboundedStringWidth() or 0) + 1 or 0
end

local function heightOf(fs) return math.ceil(KP.heightOf(fs, 0) or 0) end

-- One line, exactly as wide as its text.
local function hug(fs)
  fs:SetWordWrap(false)
  if fs.SetMaxLines then fs:SetMaxLines(1) end
  local w = widthOf(fs)
  fs:SetWidth(math.max(1, w))
  return w
end

-- Wrapped inside `width`, at word breaks and inside a word longer than the line: its height.
local function wrapTo(fs, width)
  width = math.max(1, width)
  fs:SetWidth(width)
  fs:SetWordWrap(true)
  if fs.SetMaxLines then fs:SetMaxLines(0) end
  if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  fs:SetHeight(0)
  KP.setText(fs, fs:GetText())
  return heightOf(fs)
end

-- One line when it fits `room`, else wrapped inside it: the width it takes and its height.
local function fitTo(fs, room)
  local w = hug(fs)
  if w <= room then return w, heightOf(fs) end
  return room, wrapTo(fs, room)
end

local function coins(copper) return GC.Util.CoinText(math.max(0, math.floor(tonumber(copper) or 0))) end
local function upper(text) return GC.Util.Upper(text) end

-- Shows a frame, noting when it was hidden: its lines are written again once the paint is done
-- (docs/addon/AGENTS.md "Text").
local function show(f)
  if not f:IsShown() then state.revealed = true end
  f:Show()
end

-- `region` at `x`, `y` (down) from `parent`'s top left, `w` by `h` when given.
local function at(region, parent, x, y, w, h)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  if w and h then region:SetSize(w, h) elseif w then region:SetWidth(w) end
end

-- `fs`'s right edge at `x`, its top `y` down, in `parent`.
local function rightAt(fs, parent, x, y)
  fs:ClearAllPoints()
  fs:SetPoint("TOPRIGHT", parent, "TOPLEFT", x, -y)
end

local function tip(owner, title, line)
  if not GameTooltip then return end
  GameTooltip:SetOwner(owner, Theme.TooltipAnchor and Theme.TooltipAnchor(owner) or "ANCHOR_RIGHT")
  GameTooltip:SetText(GC.Util.ClientText(title), 1, 1, 1)
  local c = Theme.color.fgMuted
  if line then GameTooltip:AddLine(GC.Util.ClientText(line), c[1], c[2], c[3], true) end
  GameTooltip:Show()
end

-- What the paint shows ------------------------------------------------------------------------------

local function zoneName(map)
  local names = GC.FarmClient and GC.FarmClient.NAMES
  return map and names and names.zone(map) or nil
end

local function iconOf(itemID)
  local item = _G.C_Item
  local ok, file = pcall(function() return item.GetItemIconByID(itemID) end)
  return ok and file or nil
end

-- An item's name in its quality's colour (common in the window's own foreground) and its count.
local function itemWords(row)
  local name = GC.Util.ItemName(row.id) or GC.L["Item %d"]:format(row.id)
  local q = row.q ~= 1 and row.q and Theme.QualityColor(row.q, true) or nil
  local c = q and { q.r, q.g, q.b } or Theme.color.fg
  local hex = ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
    math.floor(c[3] * 255 + 0.5))
  return GC.L["%s x%d"]:format(hex .. name .. "|r", row.n)
end

-- Gold an hour against the player's usual: within 10% it is about the usual.
local function usualWords(u)
  local money = coins(u.perHour)
  if math.abs(u.pct) < 10 then return GC.L["About your usual %s"]:format(money), "about" end
  if u.pct > 0 then return GC.L["%d%% over your usual %s"]:format(u.pct, money), "over" end
  return GC.L["%d%% under your usual %s"]:format(-u.pct, money), "under"
end

-- The words of model `m` (GC.FarmClient.Mini; nil reads as before any loot): two reads that give
-- the same words paint nothing.
local function words(m)
  local d = { state = m and m.state or "none", big = isBig() }
  local bags = m and m.bags
  if type(bags) == "number" then
    d.bags = bags
    d.bagText = bags == 0 and GC.L["Bags full"] or GC.L["%d free"]:format(bags)
    d.bagLevel = bags == 0 and "full" or (bags <= C.LOW_BAGS and "low" or "ok")
  end
  if d.state == "none" then
    d.none = GC.L["No farm session yet: your next loot starts one."]
    d.noneSub = GC.L["Gold an hour, best loot and where you farm show here while you farm."]
    return d
  end
  local t = m.t
  local running = m.state == "running"
  d.running, d.paused = running, running and m.paused == true
  -- The small window: a label, the clock (when it ended, how long ago), a value and a line under it.
  d.label = upper(running and GC.L["Gold an hour"] or GC.L["LAST FARM"])
  d.clock = running and m.clock or (m.ago or "")
  if t.perHour then
    d.value = running and coins(t.perHour) or GC.L["%s an hour"]:format(coins(t.perHour))
    d.sub = running and GC.L["%s earned"]:format(coins(t.total)) or GC.L["%s in %s"]:format(coins(t.total), m.time)
  elseif running then
    d.value, d.waiting = m.wait or "", true
    d.sub = GC.L["%s earned"]:format(coins(t.total))
  else
    d.value, d.sub = coins(t.total), m.under or ""
  end
  -- The bigger one.
  d.zone = zoneName(m.map) or ""
  d.status = upper(d.paused and GC.L["Paused"] or (running and GC.L["NOW"] or GC.L["LAST FARM"]))
  d.heroLabel = upper(GC.L["Gold an hour"])
  d.hero = t.perHour and coins(t.perHour) or (running and (m.wait or "") or (m.under or ""))
  if not t.perHour and running then
    d.heroSub = GC.L["shows after %d min"]:format(math.floor(GC.ForeverFarm.C.RATE_SECONDS / 60))
  end
  if m.usual then d.usual, d.usualKind = usualWords(m.usual) end
  d.coin, d.items, d.earned = coins(t.coin), coins(t.value), coins(t.total)
  d.loot = {}
  for _, r in ipairs(m.loot or {}) do
    d.loot[#d.loot + 1] = { id = r.id, icon = iconOf(r.id) or 134400, name = itemWords(r), value = coins(r.worth), at = r.at }
  end
  if running and (t.unpriced or 0) > 0 then
    d.unpriced = GC.L["%d items have no AH price yet: scan the auction house."]:format(t.unpriced)
  end
  return d
end

-- The words as one string, keys in order.
local function sigOf(v, out)
  if type(v) ~= "table" then
    out[#out + 1] = tostring(v)
    return
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  out[#out + 1] = "{"
  for _, k in ipairs(keys) do
    out[#out + 1] = tostring(k) .. "="
    sigOf(v[k], out)
  end
  out[#out + 1] = "}"
end

-- Building -------------------------------------------------------------------------------------------

local function label(parent, size, c)
  local fs = track(Theme.Label(parent, size))
  KP.colour(fs, c)
  fs:SetJustifyH("LEFT")
  return fs
end

local function num(parent, size, c, bold)
  local fs = track(Theme.Num(parent, size, bold))
  KP.colour(fs, c)
  fs:SetJustifyH("LEFT")
  return fs
end

-- A small square button of a kit glyph on the engine's hover wash, with a tooltip of `tipWords()`.
local function glyphButton(parent, glyph, tipWords, onClick)
  local b = KP.plate(parent, Tokens.ink(0.16), "badge")
  b:SetSize(C.BTN, C.BTN)
  b.glyph = b:CreateTexture(nil, "ARTWORK")
  b.glyph:SetSize(C.ICON_GLYPH, C.ICON_GLYPH)
  b.glyph:SetPoint("CENTER", b, "CENTER", 0, 0)
  Theme.SetIcon(b.glyph, glyph, Theme.color.fgMuted)
  b:SetScript("OnClick", onClick)
  b:SetScript("OnEnter", function(self) tip(self, tipWords()) end)
  b:SetScript("OnLeave", KP.hideTip)
  return b
end

-- A chip of the kit's small art: the bag pill and where an item sells better.
local function chip(parent)
  local c = CreateFrame("Frame", nil, parent)
  local file, ring, margin = Theme.SmallArt(GC.Kit.Skins.Current().radius[4], 8)
  c.bg = Theme.SlicedTexture(c, "BACKGROUND", file, Tokens.ink(0.08), margin)
  c.bg:SetAllPoints()
  c.ring = Theme.SlicedTexture(c, "BORDER", ring, Tokens.ink(0.3), margin)
  c.ring:SetAllPoints()
  return c
end

local function tint(c, fill, ring)
  c.bg:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1)
  c.ring:SetVertexColor(ring[1], ring[2], ring[3], ring[4] or 1)
end

-- A row of best loot: the item's icon (its tooltip on hover), name and count, worth, and a chip that
-- says where it sells better.
local function newLootRow(parent)
  local r = { frame = CreateFrame("Frame", nil, parent) }
  r.frame:EnableMouse(true)
  r.frame:SetScript("OnEnter", function(self)
    if not (GameTooltip and self.itemID) then return end
    GameTooltip:SetOwner(self, Theme.TooltipAnchor and Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.itemID) end
    GameTooltip:Show()
  end)
  r.frame:SetScript("OnLeave", KP.hideTip)
  r.icon = KP.NewIcon(r.frame, C.ICON)
  r.name = label(r.frame, 11, Theme.color.fgDim)
  r.value = num(r.frame, 11, Theme.color.fg, true)
  r.chip = chip(r.frame)
  r.chip.text = num(r.chip, 9, Theme.color.fgMuted, true)
  r.chip.text:SetJustifyH("CENTER")
  r.chip.text:SetPoint("CENTER", r.chip, "CENTER", 0, 0)
  r.chip:EnableMouse(true)
  r.chip:SetScript("OnEnter", function(self) if self.tip then tip(self, self.tip) end end)
  r.chip:SetScript("OnLeave", KP.hideTip)
  return r
end

local function build()
  if view.frame then return view.frame end
  Theme, KP, Tokens, B = GC.Theme, GC.Theme.Parts, GC.Kit.Tokens, GC.Kit.Tokens.blizzard
  TINT = {
    full = { Theme.color.red, Tokens.alpha("loss", 0.12), Tokens.alpha("loss", 0.45) },
    low = { Theme.color.amber, Tokens.alpha("warn", 0.12), Tokens.alpha("warn", 0.45) },
    ok = { Theme.color.fg, Tokens.ink(0.03), Tokens.ink(0.07) },
    ah = { Theme.color.goldHi, Tokens.alpha("gold", 0.12), Tokens.alpha("gold", 0.40) },
    vendor = { Theme.color.fgMuted, Tokens.ink(0.08), Tokens.ink(0.30) },
  }
  local f = CreateFrame("Frame", "GoldCapFarmMini", UIParent)
  view.frame = f
  f:Hide()
  f:SetFrameStrata("MEDIUM")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  -- The loot card's ground: the popup fill, its edge, a gold line on top.
  f.bg = Theme.Solid(f, "BACKGROUND", B.popup)
  f.bg:SetAllPoints()
  Theme.EdgeBorder(f, B.popupBorder)
  f.edge = Theme.Solid(f, "ARTWORK", B.gold)
  f.edge:SetPoint("TOPLEFT")
  f.edge:SetPoint("TOPRIGHT")
  f.edge:SetHeight(2)
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y, cfg = self:GetLeft(), self:GetTop(), settings()
    if cfg and type(x) == "number" and type(y) == "number" then
      cfg.farmMiniAt = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
    end
    M.Anchor()
  end)
  -- The small window's hover: the farm tooltip of the SOLD card.
  f:SetScript("OnEnter", function(self)
    if isBig() then return end
    local t = GC.FarmClient and GC.FarmClient.Totals and GC.FarmClient.Totals() or nil
    if t and GC.Sold and GC.Sold.Farm and GC.Sold.Farm.Hover then
      GC.Sold.Farm.Hover(self, t)
    else
      tip(self, "GoldCap", GC.L["No farm session yet: your next loot starts one."])
    end
  end)
  f:SetScript("OnLeave", KP.hideTip)
  -- Shown again with the interface (Alt+Z): its lines are written again (docs/addon/AGENTS.md "Text").
  f:HookScript("OnShow", function() if not state.showing then M._Open() end end)
  f:HookScript("OnHide", function() M._StopTicker() end)

  -- Shared: the mark and FARM (the small window's when nothing was farmed, the bigger one's header).
  KP.newBrand(f, C.LOGO, 12, 5)
  f.brand:SetText("FARM")
  f.dot = Theme.LiveDot(f)

  local s = {}
  s.label = num(f, 9, Theme.color.fgDim, true)
  s.clock = num(f, 11, Theme.color.fgMuted)
  s.value = num(f, 15, Theme.color.goldHi, true)
  s.sub = label(f, 10, Theme.color.fgDim)
  s.none = label(f, 11, Theme.color.fgMuted)
  s.pill = chip(f)
  s.pill.icon = s.pill:CreateTexture(nil, "ARTWORK")
  s.pill.icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
  s.pill.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  s.pill.icon:SetSize(C.PILL_ICON, C.PILL_ICON)
  s.pill.icon:SetPoint("LEFT", s.pill, "LEFT", 2, 0)
  s.pill.text = num(s.pill, 10, Theme.color.amber, true)
  s.more = glyphButton(f, "plus", function() return GC.L["Show more"] end, function() M.SetBig(true) end)
  view.small = s

  local g = {}
  g.zone = label(f, 12, Theme.color.fg)
  g.rule = Theme.Solid(f, "ARTWORK", Tokens.ink(0.07))
  g.rule:SetHeight(1)
  g.less = glyphButton(f, "minus", function() return GC.L["Show less"] end, function() M.SetBig(false) end)
  g.close = glyphButton(f, "close", function() return GC.L["Hide"] end, function() M.Close() end)
  g.status = num(f, 9, Theme.color.green, true)
  g.clock = num(f, 11, Theme.color.fgMuted)
  g.noneCard = Theme.Card(f, Tokens.ink(0), Tokens.ink(0.16), true)
  g.noneTitle = label(g.noneCard, 12, Theme.color.fg)
  g.noneSub = label(g.noneCard, 10, Theme.color.fgDim)
  g.hero = Theme.Card(f, Tokens.alpha("gold", 0.06), Tokens.alpha("gold", 0.28), true)
  g.heroLabel = num(g.hero, 9, Theme.color.fgDim, true)
  g.heroValue = num(g.hero, 18, Theme.color.goldHi, true)
  g.heroSub = label(g.hero, 10, Theme.color.fgDim)
  g.usual = label(g.hero, 10, Theme.color.fgMuted)
  g.rows = {}
  for i = 1, 3 do
    g.rows[i] = { name = label(f, 11, i == 3 and Theme.color.fg or Theme.color.fgMuted),
      value = num(f, 11, i == 3 and Theme.color.goldHi or Theme.color.fg, i == 3) }
  end
  g.divider = Theme.Solid(f, "ARTWORK", Tokens.ink(0.08))
  g.divider:SetHeight(1)
  g.lootHead = num(f, 9, Theme.color.fgDim, true)
  g.loot = {}
  g.bagCard = Theme.Card(f, Tokens.ink(0.03), Tokens.ink(0.07), true)
  g.bagIcon = g.bagCard:CreateTexture(nil, "ARTWORK")
  g.bagIcon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
  g.bagIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  g.bagIcon:SetSize(C.BAG_ICON, C.BAG_ICON)
  g.bagLabel = label(g.bagCard, 11, Theme.color.fgMuted)
  g.bagValue = num(g.bagCard, 11, Theme.color.fg, true)
  g.unpriced = label(f, 10, Theme.color.amber)
  g.reset = Theme.Button(f, "active", "badge")
  g.reset:SetScript("OnClick", function() M.NewSession() end)
  g.open = Theme.Button(f, "ghost", "badge")
  g.open:SetScript("OnClick", function() if GC.Farm and GC.Farm.Open then GC.Farm.Open() end end)
  if g.reset.text then track(g.reset.text) end
  if g.open.text then track(g.open.text) end
  view.big = g
  return f
end

-- Laying out ------------------------------------------------------------------------------------------

-- The dot: set only when its state moves, so its breathing is not restarted every second.
local function setDot(s)
  if state.dot == s then return end
  state.dot = s
  view.frame.dot:SetState(s)
end

-- Everything hidden: only when the window turns to another size or state, so a tick leaves what
-- shows on screen (and under the cursor) where it is.
local function hideAll()
  local f, s, g = view.frame, view.small, view.big
  f.logo:Hide(); f.brand:Hide(); setDot(nil)
  for _, w in ipairs({ s.label, s.clock, s.value, s.sub, s.none, s.pill, s.more, g.zone, g.rule, g.less, g.close,
      g.status, g.clock, g.noneCard, g.hero, g.divider, g.lootHead, g.bagCard, g.unpriced, g.reset, g.open }) do
    w:Hide()
  end
  for _, r in ipairs(g.rows) do r.name:Hide(); r.value:Hide() end
  for _, r in ipairs(g.loot) do r.frame:Hide() end
end

-- The dot: green and breathing while the session runs, amber while it is paused, out once it ended.
local function dotState(d)
  if d.state == "none" or not d.running then return nil end
  return d.paused and "held" or "live"
end

local function bagColours(level)
  local t = TINT[level] or TINT.ok
  return t[1], t[2], t[3]
end

local function layoutSmall(d)
  local f, s = view.frame, view.small
  local P = C.PAD
  local w, h
  if d.state == "none" then
    local brandW = hug(f.brand)
    put(s.none, d.none)
    local textW, textH = fitTo(s.none, C.NONE_W)
    local colW = math.max(C.LOGO + 5 + brandW, textW)
    w = math.max(C.MIN_W, P + colW + C.GAP + C.BTN + P)
    h = P + C.LOGO + C.SMALL + textH + P
    show(f.logo); show(f.brand)
    at(f.logo, f, P, P)
    at(s.none, f, P, P + C.LOGO + C.SMALL)
  else
    put(s.label, d.label)
    put(s.clock, d.clock)
    put(s.value, d.value)
    put(s.sub, d.sub)
    KP.colour(s.value, d.waiting and Theme.color.amber or (d.running and Theme.color.goldHi or Theme.color.fg))
    local labelW, labelH = fitTo(s.label, C.LEFT_MAX)
    local clockW, clockH = hug(s.clock), heightOf(s.clock)
    local pillW = 0
    if d.bagLevel == "low" or d.bagLevel == "full" then
      put(s.pill.text, tostring(d.bags))
      local textC, fill, ring = bagColours(d.bagLevel)
      KP.colour(s.pill.text, textC)
      tint(s.pill, fill, ring)
      pillW = 2 + C.PILL_ICON + 3 + hug(s.pill.text) + 5
    end
    local leftW = math.max(labelW, C.DOT + C.SMALL + clockW + (pillW > 0 and C.SMALL + pillW or 0))
    local valueW, valueH = hug(s.value), heightOf(s.value)
    local subW, subH = fitTo(s.sub, C.RIGHT_MAX)
    s.sub:SetJustifyH("RIGHT")
    local rightW = math.max(valueW, subW)
    w = math.max(C.MIN_W, P + leftW + C.COL_GAP + rightW + C.GAP + C.BTN + P)
    local leftH = labelH + C.SMALL + math.max(clockH, pillW > 0 and C.PILL_H or 0)
    local rightH = valueH + 2 + subH
    local inner = math.max(leftH, rightH, C.BTN)
    h = P + inner + P
    at(s.label, f, P, P + math.floor((inner - leftH) / 2))
    local cy = P + math.floor((inner - leftH) / 2) + labelH + C.SMALL
    f.dot:SetPoint("CENTER", f, "TOPLEFT", P + C.DOT / 2, -(cy + math.floor(clockH / 2)))
    setDot(dotState(d))
    at(s.clock, f, P + C.DOT + C.SMALL, cy)
    if pillW == 0 then s.pill:Hide() end
    if pillW > 0 then
      show(s.pill)
      at(s.pill, f, P + C.DOT + C.SMALL + clockW + C.SMALL, cy + math.floor((clockH - C.PILL_H) / 2), pillW, C.PILL_H)
      s.pill.text:ClearAllPoints()
      s.pill.text:SetPoint("LEFT", s.pill.icon, "RIGHT", 3, 0)
    end
    local right = w - P - C.BTN - C.GAP
    local vy = P + math.floor((inner - rightH) / 2)
    rightAt(s.value, f, right, vy)
    rightAt(s.sub, f, right, vy + valueH + 2)
  end
  show(s.more)
  at(s.more, f, w - P - C.BTN + 4, P - 4)
  f:SetSize(w, h)
end

-- A label left and its amount right on one row `w` wide at `y`: the row's height.
local function pair(row, nameText, valueText, x, y, w)
  put(row.name, nameText)
  put(row.value, valueText)
  local vw = hug(row.value)
  local nh = wrapTo(row.name, math.max(1, w - vw - C.GAP))
  at(row.name, view.frame, x, y)
  rightAt(row.value, view.frame, x + w, y)
  return math.max(nh, heightOf(row.value))
end

-- Best loot from `y`, `w` wide at `x`: the height the rows take.
local function layoutLoot(rows, x, y, w)
  local g, f = view.big, view.frame
  local chipW = C.CHIP_MIN
  for i, r in ipairs(rows) do
    local row = g.loot[i] or newLootRow(f)
    g.loot[i] = row
    put(row.chip.text, r.at == "ah" and GC.L["AH"] or GC.L["Vendor"])
    chipW = math.max(chipW, hug(row.chip.text) + 2 * C.CHIP_PAD)
  end
  local top = y
  for i, r in ipairs(rows) do
    local row = g.loot[i]
    show(row.frame)
    row.frame.itemID = r.id
    KP.PaintIcon(row.icon, r.id, r.icon)
    put(row.value, r.value)
    local valueW = hug(row.value)
    put(row.name, r.name)
    local nameX = C.ICON + C.GAP
    local nameH = wrapTo(row.name, math.max(1, w - nameX - valueW - chipW - 2 * C.GAP))
    local h = math.max(C.ICON, nameH)
    at(row.frame, f, x, y, w, h)
    at(row.icon.edge, row.frame, 0, math.floor((h - C.ICON) / 2))
    at(row.name, row.frame, nameX, math.floor((h - nameH) / 2))
    row.value:ClearAllPoints()
    row.value:SetPoint("RIGHT", row.frame, "RIGHT", -(chipW + C.GAP), 0)
    local ah = r.at == "ah"
    local c = ah and TINT.ah or TINT.vendor
    KP.colour(row.chip.text, c[1])
    tint(row.chip, c[2], c[3])
    row.chip.tip = ah and GC.L["Sells better on the AH"] or GC.L["Sells better at a vendor"]
    row.chip:ClearAllPoints()
    row.chip:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
    row.chip:SetSize(chipW, C.CHIP_H)
    show(row.chip)
    y = y + h + C.SMALL + 2
  end
  for i = #rows + 1, #g.loot do g.loot[i].frame:Hide() end
  return #rows > 0 and (y - top - C.SMALL - 2) or 0
end

local function layoutBig(d)
  local f, g = view.frame, view.big
  local P, W = C.PAD, C.BIG_W
  local inner = W - 2 * P
  -- The header: the mark, FARM, the zone; show less and hide on the right.
  show(f.logo); show(f.brand)
  at(f.logo, f, P, math.floor((C.HEAD_H - C.LOGO) / 2) + 1)
  local brandW = hug(f.brand)
  show(g.less); show(g.close)
  at(g.close, f, W - P - C.BTN + 4, math.floor((C.HEAD_H - C.BTN) / 2) + 1)
  at(g.less, f, W - P - 2 * C.BTN - C.SMALL + 4, math.floor((C.HEAD_H - C.BTN) / 2) + 1)
  local headH = C.HEAD_H
  if d.zone and d.zone ~= "" then
    put(g.zone, d.zone)
    local zx = P + C.LOGO + 5 + brandW + C.GAP
    local _, zh = fitTo(g.zone, math.max(1, W - P - 2 * C.BTN - C.SMALL - C.GAP - zx))
    headH = math.max(headH, zh + 12)
    at(g.zone, f, zx, math.floor((headH - zh) / 2) + 1)
  else
    g.zone:Hide()
  end
  show(g.rule)
  at(g.rule, f, 0, headH, W)
  local y = headH + C.GAP

  if d.state == "none" then
    put(g.noneTitle, d.none)
    put(g.noneSub, d.noneSub)
    local th = wrapTo(g.noneTitle, inner - 2 * C.PX)
    local sh = wrapTo(g.noneSub, inner - 2 * C.PX)
    local ch = C.PX + th + C.SMALL + sh + C.PX
    show(g.noneCard)
    at(g.noneCard, f, P, y, inner, ch)
    at(g.noneTitle, g.noneCard, C.PX, C.PX)
    at(g.noneSub, g.noneCard, C.PX, C.PX + th + C.SMALL)
    y = y + ch + C.GAP
  else
    -- NOW / PAUSED / LAST FARM and the clock.
    put(g.status, d.status)
    KP.colour(g.status, d.paused and Theme.color.amber or (d.running and Theme.color.green or Theme.color.fgDim))
    put(g.clock, d.clock)
    local sw, sh = fitTo(g.status, inner - C.DOT - C.SMALL - hug(g.clock) - C.GAP)
    local ch = heightOf(g.clock)
    local rowH = math.max(sh, ch, C.DOT)
    f.dot:SetPoint("CENTER", f, "TOPLEFT", P + C.DOT / 2, -(y + math.floor(rowH / 2)))
    setDot(dotState(d))
    at(g.status, f, P + C.DOT + C.SMALL, y + math.floor((rowH - sh) / 2))
    at(g.clock, f, P + C.DOT + C.SMALL + sw + C.GAP, y + math.floor((rowH - ch) / 2))
    y = y + rowH + C.GAP

    -- Gold an hour, and the player's usual.
    put(g.heroLabel, d.heroLabel)
    put(g.heroValue, d.hero)
    KP.colour(g.heroValue, d.waiting and Theme.color.amber or (d.running and Theme.color.goldHi or Theme.color.fg))
    local cw = inner - 2 * C.PX
    local hl = wrapTo(g.heroLabel, cw)
    local _, hv = fitTo(g.heroValue, cw)
    local hy = C.PX + hl + C.SMALL + hv
    local subParts = {}
    if d.heroSub then put(g.heroSub, d.heroSub); subParts[#subParts + 1] = g.heroSub else g.heroSub:Hide() end
    if d.usual then
      put(g.usual, d.usual)
      KP.colour(g.usual, d.usualKind == "over" and Theme.color.green or (d.usualKind == "under" and Theme.color.amber or Theme.color.fgMuted))
      subParts[#subParts + 1] = g.usual
    else
      g.usual:Hide()
    end
    local ys = {}
    for i, fs in ipairs(subParts) do
      ys[i] = hy + C.SMALL
      hy = ys[i] + wrapTo(fs, cw)
    end
    local heroH = hy + C.PX
    show(g.hero)
    at(g.hero, f, P, y, inner, heroH)
    at(g.heroLabel, g.hero, C.PX, C.PX)
    at(g.heroValue, g.hero, C.PX, C.PX + hl + C.SMALL)
    for i, fs in ipairs(subParts) do at(fs, g.hero, C.PX, ys[i]) end
    y = y + heroH + C.GAP

    -- Coin, items, and what the session earned.
    y = y + pair(g.rows[1], GC.L["Coin"], d.coin, P, y, inner) + C.SMALL
    y = y + pair(g.rows[2], GC.L["Items"], d.items, P, y, inner) + C.SMALL
    show(g.divider)
    at(g.divider, f, P, y, inner)
    y = y + 1 + C.SMALL
    y = y + pair(g.rows[3], GC.L["Earned"], d.earned, P, y, inner) + C.GAP

    -- Best loot.
    if #d.loot > 0 then
      put(g.lootHead, upper(GC.L["Best loot"]))
      local lh = wrapTo(g.lootHead, inner)
      at(g.lootHead, f, P, y)
      y = y + lh + C.SMALL + 2
      y = y + layoutLoot(d.loot, P, y, inner) + C.GAP
    else
      g.lootHead:Hide()
      layoutLoot({}, P, y, inner)
    end
  end

  -- The free bag slots.
  if d.bags then
    put(g.bagLabel, GC.L["Bags"])
    put(g.bagValue, d.bagText)
    local textC, fill, ring = bagColours(d.bagLevel)
    KP.colour(g.bagValue, textC)
    g.bagCard:SetTint(fill, ring)
    local vw = hug(g.bagValue)
    local lx = C.PX + C.BAG_ICON + C.SMALL + 2
    local lh = wrapTo(g.bagLabel, math.max(1, inner - lx - vw - C.GAP - C.PX))
    local bh = math.max(C.BAG_ICON, lh, heightOf(g.bagValue)) + 2 * 6
    show(g.bagCard)
    at(g.bagCard, f, P, y, inner, bh)
    at(g.bagIcon, g.bagCard, C.PX, math.floor((bh - C.BAG_ICON) / 2))
    at(g.bagLabel, g.bagCard, lx, math.floor((bh - lh) / 2))
    rightAt(g.bagValue, g.bagCard, inner - C.PX, math.floor((bh - heightOf(g.bagValue)) / 2))
    y = y + bh + C.GAP
  else
    g.bagCard:Hide()
  end

  -- The items without an AH price: gold an hour counts less than it will.
  if d.unpriced then
    put(g.unpriced, d.unpriced)
    local uh = wrapTo(g.unpriced, inner)
    at(g.unpriced, f, P, y)
    y = y + uh + C.GAP
  else
    g.unpriced:Hide()
  end

  -- New session while one runs, and Open FARM.
  -- Sized first: a label is fitted to its button's width as it is set.
  show(g.open)
  if d.running then
    local bw = math.floor((inner - C.GAP) / 2)
    at(g.reset, f, P, y, bw, C.ACTION_H)
    at(g.open, f, P + bw + C.GAP, y, inner - bw - C.GAP, C.ACTION_H)
    g.reset:SetLabel(GC.L["New session"])
    show(g.reset)
  else
    g.reset:Hide()
    at(g.open, f, P, y, inner, C.ACTION_H)
  end
  g.open:SetLabel(GC.L["Open FARM"])
  y = y + C.ACTION_H + P
  f:SetSize(W, y)
end

local function layout(d)
  local key = (d.big and "big:" or "small:") .. d.state
  if key ~= state.key then
    state.key = key
    hideAll()
  end
  state.revealed = false
  if d.big then layoutBig(d) else layoutSmall(d) end
  if state.revealed then KP.restamp(view.frame) end
end

-- Painting --------------------------------------------------------------------------------------------

-- Reads the model and paints it when its words moved since the last paint, or always when `force`.
local function paint(force)
  local f = view.frame
  if not (f and f:IsVisible()) then return end
  local FC = GC.FarmClient
  local m = FC and FC.Mini and FC.Mini(time()) or nil
  local d = words(m)
  local out = {}
  sigOf(d, out)
  local sig = table.concat(out, " ")
  if not force and sig == state.sig then return end
  state.sig = sig
  layout(d)
end
M._Paint = paint

function M._StopTicker()
  if state.ticker and state.ticker.Cancel then state.ticker:Cancel() end
  state.ticker = nil
end

local function startTicker()
  M._StopTicker()
  local timer = _G.C_Timer
  if timer and timer.NewTicker then state.ticker = timer.NewTicker(C.TICK, function() paint(false) end) end
end

-- On screen: painted whole, every line written again, the clock started.
function M._Open()
  paint(true)
  KP.restamp(view.frame)
  -- Once more a frame later: the first frame after the loading screen may be the one that loads a
  -- font, and text laid out in it is not drawn (docs/addon/AGENTS.md "Text").
  local timer = _G.C_Timer
  if timer and timer.After then
    timer.After(0, function() if M.IsShown() then KP.restamp(view.frame) end end)
  end
  startTicker()
end

-- The contract ----------------------------------------------------------------------------------------

--- Puts the window where the player left it, else at the left of the screen.
function M.Anchor()
  local f = view.frame
  if not f then return end
  local cfg = settings()
  local spot = cfg and cfg.farmMiniAt
  f:ClearAllPoints()
  if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" then
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", spot.x, spot.y)
  else
    f:SetPoint("LEFT", UIParent, "LEFT", C.DEFAULT_X, C.DEFAULT_Y)
  end
end

--- Shows the window when the player keeps it on, else hides it. Whether it shows.
function M.Apply()
  if not isOn() then
    if view.frame then view.frame:Hide() end
    M._StopTicker()
    return false
  end
  local f = build()
  M.Anchor()
  state.showing = true -- the OnShow hook above leaves the first paint to this
  f:Show()
  state.showing = nil
  M._Open()
  return true
end

--- The player's switch, from every way in: kept, then applied.
function M.SetOn(on)
  local cfg = settings()
  if not cfg then return false end
  cfg.farmMini = on and true or false
  local shown = M.Apply()
  if GC.Farm and GC.Farm.RefreshIfShown then pcall(GC.Farm.RefreshIfShown) end
  return shown
end

function M.Toggle() return M.SetOn(not isOn()) end

function M.IsOn() return isOn() end

function M.IsShown() return view.frame ~= nil and view.frame:IsVisible() == true end

--- The X: off, and once a login a line in chat that says how to bring it back.
function M.Close()
  M.SetOn(false)
  if not state.saidHidden then
    state.saidHidden = true
    GC.Print(GC.L["Farm window hidden. /gc farm mini or the minimap button brings it back."])
  end
end

--- + and -: the bigger window or the small one, kept.
function M.SetBig(big)
  local cfg = settings()
  if cfg then cfg.farmMiniBig = big and true or nil end
  GC.Theme.Parts.hideTip()
  paint(true)
end

--- New session: the open session ends, and the next loot starts another.
function M.NewSession()
  if GC.FarmClient and GC.FarmClient.Reset then GC.FarmClient.Reset() end
  paint(false)
end

--- A loot or the bags moved: painted at once while it shows.
function M.RefreshIfShown()
  if M.IsShown() then paint(false) end
end
