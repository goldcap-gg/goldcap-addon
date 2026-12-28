local _, GC = ...

-- WoW: Forever's FARM tab: what farming brings in, on one screen (the owner's mockup, 07.12). Top
-- to bottom: the session running (NOW, the zone, how long, New session), four tiles (gold an hour,
-- coin, the items at a vendor and on the AH after its cut) and what gold an hour counts, the best
-- loot with where each sells better and the zones with their share of the time; then the last ten
-- sessions, a row each that opens its best loot. Before any loot, a page that says what the tab
-- will show. Only GoldCap_Camelot.toc loads this file, and it adds its own rail entry as it loads,
-- after HERO's, so retail's rail keeps its four tabs.
--
-- What it shows is Core/FarmView.lua's model of the farm record (Services/FarmClient_Camelot.lua's
-- View), every figure Core/ForeverFarm.lua's: this file only paints it. While the tab is up a
-- ticker reads the model once a second, so the time and gold an hour run on and a session idle
-- past ten minutes ends on screen; a loot asks at once (FarmClient's refresh). A read that changes
-- nothing on screen paints nothing, and a paint writes only the strings that changed. Every widget
-- is made once and kept (the rows in pools); names and words wrap and their row or card grows,
-- nothing is cut.
--
-- A tab of the GoldCap window as HERO is (UI/HeroFrame.lua): Attach builds its container over the
-- same region, Show and Hide follow the rail, RefreshIfShown repaints it while it is on screen, and
-- a re-show writes every string again (docs/addon/AGENTS.md "Text"). It makes no auction-house call.
GC.Farm = GC.Farm or {}
local Tab = GC.Farm

-- The rail's sixth tab (UI/Theme.lua's RAIL_ORDER): the kit's bag glyph, and in the Classic skin a
-- bag icon both clients have (UI/Kit/Textures.lua's T.CLASSIC.icons).
GC.Theme.RAIL_ORDER[#GC.Theme.RAIL_ORDER + 1] = { key = "farm", icon = "bag", label = "FARM" }
GC.Theme.CLASSIC.icons.bag = GC.Theme.CLASSIC.icons.bag or "Interface\\Icons\\INV_Misc_Bag_08"

local FD = {
  GAP = 10, PX = 10, PY = 8, SMALL = 4, TILE_GAP = 8, TILES = 4,
  -- The session strip: its least height, the live dot, New session's height.
  STRIP_MIN = 42, DOT = 8, BTN_H = 28,
  -- Best loot and where: the share of the width best loot takes, an icon, a chip's least width and
  -- its height, a zone's bar.
  LOOT_SHARE = 1.65 / 2.65, ICON = 26, ICON_SMALL = 20, CHIP_MIN = 44, CHIP_H = 18, CHIP_PAD = 6, BAR_H = 6,
  ROW_GAP_LOOT = 6,
  -- The last sessions: a row's least height, the caret, the open row's loot inset, a column's least
  -- width when the headings must wrap.
  ROW_MIN = 34, CARET = 12, OPEN_INSET = 30, COL_MIN = 40, WHERE_MIN = 60,
  -- The page before any loot.
  EMPTY_W = 420, MARK = 64, GLYPH = 32, GEAR = 14,
  -- The container at the default window (720 x 600) until the client has laid it out (HERO's).
  WIDTH = 600, HEIGHT = 552,
  TICK = 1, -- seconds between two reads of the model while the tab is up
}
Tab.C = FD

-- Every widget the tab owns: fields on GC.Farm so the spec reads them without reaching into
-- upvalues. rects: where the last paint put each block, from the container's top left (y down).
local view = { rects = {} }
Tab._view = view
-- sig: what the last paint showed, so a read that changes nothing paints nothing; open: the start of
-- the past session whose loot is open; ticker: the clock while the tab is up.
local state = {}
Tab._state = state

local Theme, KP, Tokens

-- Text -------------------------------------------------------------------------------------------

local function track(fs) return KP.track(view, fs) end

-- Writes `text` only when the string holds other text: a tick that changes nothing writes nothing.
-- A string coming back from a hide is written again by restampIfRevealed below.
local function put(fs, text)
  text = text or ""
  if fs:GetText() ~= text then KP.setText(fs, text) end
  fs:Show()
end

local function widthOf(fs)
  return fs.GetUnboundedStringWidth and math.ceil(fs:GetUnboundedStringWidth() or 0) + 1 or 0
end

local function heightOf(fs) return math.ceil(KP.heightOf(fs, 0) or 0) end

-- A line that wraps inside `width`, at word breaks and anywhere in a word longer than the line; the
-- height is read after the text is written again at the new width. A line already wrapped to the
-- same words at the same width is left as it is: a tick that moves the time rewrites nothing else.
local wrapped = setmetatable({}, { __mode = "k" })
local function wrapTo(fs, width)
  width = math.max(1, width)
  local text = fs:GetText()
  local last = wrapped[fs]
  if last and last.text == text and last.width == width and fs:GetWidth() == width then return heightOf(fs) end
  fs:SetWidth(width)
  fs:SetWordWrap(true)
  if fs.SetMaxLines then fs:SetMaxLines(0) end
  if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  fs:SetHeight(0)
  KP.setText(fs, text)
  wrapped[fs] = { text = text, width = width }
  return heightOf(fs)
end

-- One line, exactly as wide as its text.
local function hug(fs)
  fs:SetWordWrap(false)
  if fs.SetMaxLines then fs:SetMaxLines(1) end
  local w = widthOf(fs)
  fs:SetWidth(math.max(1, w))
  return w
end

-- One line when it fits `room`, else wrapped inside it: the width it takes and its height.
local function fitTo(fs, room)
  local w = hug(fs)
  if w <= room then return w, heightOf(fs) end
  return room, wrapTo(fs, room)
end

local function coins(copper) return GC.Util.CoinText(math.max(0, math.floor(tonumber(copper) or 0))) end

local function upper(text) return GC.Util.Upper(text) end

-- Placing ----------------------------------------------------------------------------------------

local function record(name, x, y, w, h) view.rects[name] = { x = x, y = y, w = w, h = h } end

-- `region` at `x`, `y` (down) from `parent`'s top left, `w` by `h` when given.
local function at(region, parent, x, y, w, h)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  if w and h then region:SetSize(w, h) elseif w then region:SetWidth(w) end
end

-- Shows `f`, noting when it was hidden: its strings are written again once the paint is done.
local function reveal(f)
  if not f:IsShown() then state.revealed = true end
  f:Show()
end

local function shown()
  return view.container ~= nil and view.now ~= nil and view.container:IsVisible() == true
end

function Tab.IsShown() return shown() end

-- The client ---------------------------------------------------------------------------------------

local function iconOf(itemID)
  local item = _G.C_Item
  local ok, file = pcall(function() return item.GetItemIconByID(itemID) end)
  return ok and file or nil
end

local function zoneName(map)
  local names = GC.FarmClient and GC.FarmClient.NAMES
  return map and names and names.zone(map) or nil
end

-- An item's name in its quality's colour (common in the window's own foreground) and its count,
-- in the row's dim colour: "Light Leather x3".
local function itemWords(row)
  local name = GC.Util.ItemName(row.id) or GC.L["Item %d"]:format(row.id)
  local q = row.q ~= 1 and row.q and Theme.QualityColor(row.q, true) or nil
  local c = q and { q.r, q.g, q.b } or Theme.color.fg
  local hex = ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5),
    math.floor(c[3] * 255 + 0.5))
  return GC.L["%s x%d"]:format(hex .. name .. "|r", row.n)
end

-- What the paint draws for `vm` (Core/FarmView.lua's), every name and amount in words: two reads
-- that give the same words paint nothing.
local function lootWords(rows)
  local out = {}
  for _, r in ipairs(rows) do
    out[#out + 1] = { id = r.id, icon = iconOf(r.id) or 134400, name = itemWords(r), value = coins(r.worth), at = r.at }
  end
  return out
end

local function words(vm)
  local d = { empty = vm.empty, past = {}, mini = GC.FarmMini ~= nil and GC.FarmMini.IsOn() or nil }
  if vm.empty then
    d.card = vm.card.on and GC.L["A loot card pops up for an item worth %s or more, or of rare quality or better."]:format(
      coins(vm.card.min)) or GC.L["Loot cards are off."]
    return d
  end
  d.share = not vm.share and GC.L["Sharing off"] or nil
  local n = vm.now
  if n then
    local t = n.t
    d.now = {
      zone = zoneName(n.here) or "", time = GC.L["farming for %s"]:format(n.time),
      rate = n.wait or coins(t.perHour), rateSub = n.wait and n.after or GC.L["%s in %s"]:format(coins(t.total), n.time),
      coin = coins(t.coin), vendor = coins(t.vendor), ah = coins(t.ah), basis = n.basis, loot = lootWords(n.loot),
      zones = {}, mini = d.mini,
    }
    for _, z in ipairs(n.zones) do
      local name = zoneName(z.map)
      if name then d.now.zones[#d.now.zones + 1] = { name = name, time = z.time, share = z.share } end
    end
  end
  for _, p in ipairs(vm.past) do
    d.past[#d.past + 1] = { key = p.key, when = p.when, where = zoneName(p.map) or "", time = p.time,
      earned = coins(p.t.total), rate = p.under or coins(p.t.perHour), dim = p.under ~= nil,
      loot = state.open == p.key and lootWords(p.loot) or nil }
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

-- Building ---------------------------------------------------------------------------------------

local function label(parent, size, c, bold)
  local fs = track(bold == nil and Theme.Label(parent, size) or Theme.Num(parent, size, bold))
  KP.colour(fs, c)
  fs:SetJustifyH("LEFT")
  return fs
end

local function heading(parent) return label(parent, 9, Theme.color.fgDim, true) end

-- A card of the kit: the tiles, best loot, where and the list.
local function card(parent, fill, ring)
  return Theme.Card(parent, fill or Tokens.ink(0.03), ring or Tokens.ink(0.08), true)
end

local function createNow(c)
  local green = Tokens.color.profit
  local n = { frame = card(c, Tokens.alpha("profit", 0.05), Tokens.alpha("profit", 0.22)) }
  n.dot = Theme.LiveDot(n.frame)
  n.label = label(n.frame, 9, green, true)
  n.zone = label(n.frame, 14, Theme.color.fg)
  n.time = label(n.frame, 13, Theme.color.fgMuted)
  n.button = Theme.Button(n.frame, "active", "badge")
  n.button:SetHeight(FD.BTN_H)
  n.button:SetScript("OnClick", function() Tab.NewSession() end)
  n.mini = Theme.Button(n.frame, "ghost", "badge")
  n.mini:SetHeight(FD.BTN_H)
  n.mini:SetScript("OnClick", function() Tab.ToggleMini() end)
  n.tiles = {}
  for i = 1, FD.TILES do
    local gold = i == FD.TILES
    local t = { frame = card(c, gold and Tokens.alpha("gold", 0.06), gold and Tokens.alpha("gold", 0.28)) }
    t.label = heading(t.frame)
    t.value = label(t.frame, 16, (i == 1 or gold) and Theme.color.goldHi or Theme.color.fg, true)
    t.sub = label(t.frame, 10, Theme.color.fgDim, false)
    n.tiles[i] = t
  end
  n.basis = label(c, 10, Theme.color.fgDim, false)
  n.loot = { frame = card(c), rows = {} }
  n.loot.head = heading(n.loot.frame)
  n.loot.none = label(n.loot.frame, 11, Theme.color.fgMuted)
  n.where = { frame = card(c), rows = {} }
  n.where.head = heading(n.where.frame)
  return n
end

-- A row of best loot: the item's icon in its quality's edge, its name and count, what it is worth
-- and a chip that says where it sells better.
local function newLootRow(parent, size)
  local r = { frame = CreateFrame("Frame", nil, parent), size = size }
  r.icon = KP.NewIcon(r.frame, size)
  r.name = label(r.frame, size > FD.ICON_SMALL and 12 or 11, Theme.color.fgDim)
  r.value = label(r.frame, 11, Theme.color.fg, true)
  local chip = CreateFrame("Frame", nil, r.frame)
  local file, ring, margin = Theme.SmallArt(GC.Kit.Skins.Current().radius[4], 8)
  chip.bg = Theme.SlicedTexture(chip, "BACKGROUND", file, Tokens.ink(0.08), margin)
  chip.bg:SetAllPoints()
  chip.ring = Theme.SlicedTexture(chip, "BORDER", ring, Tokens.ink(0.3), margin)
  chip.ring:SetAllPoints()
  chip.text = label(chip, 9, Theme.color.fgMuted, true)
  chip.text:SetJustifyH("CENTER")
  chip.text:SetPoint("CENTER", chip, "CENTER", 0, 0)
  chip:EnableMouse(true)
  chip:SetScript("OnEnter", function(self)
    if not (GameTooltip and self.tip) then return end
    GameTooltip:SetOwner(self, Theme.TooltipAnchor and Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(self.tip), 1, 1, 1)
    GameTooltip:Show()
  end)
  chip:SetScript("OnLeave", KP.hideTip)
  r.chip = chip
  return r
end

local function createIdle(c)
  local i = { frame = card(c, Tokens.ink(0), Tokens.ink(0.16)) }
  i.dot = i.frame:CreateTexture(nil, "ARTWORK")
  i.dot:SetTexture(Theme.MEDIA .. "badge_ring.png")
  local dim = Theme.color.fgDim
  i.dot:SetVertexColor(dim[1], dim[2], dim[3], 1)
  i.dot:SetSize(FD.DOT, FD.DOT)
  i.title = label(i.frame, 14, Theme.color.fg)
  i.sub = label(i.frame, 11, Theme.color.fgDim)
  i.mini = Theme.Button(i.frame, "ghost", "badge")
  i.mini:SetHeight(FD.BTN_H)
  i.mini:SetScript("OnClick", function() Tab.ToggleMini() end)
  return i
end

-- Settings, at its Loot and farm section.
local function openSettings()
  local S = GC.SettingsUI
  if S and S.Open then S.Open("loot") end
end

local function createList(c)
  local l = { head = heading(c), frame = card(c, Tokens.ink(0.02)), rows = {}, loot = {} }
  l.band = Theme.Solid(l.frame, "ARTWORK", Tokens.color.railTop) -- the headings on the rail's shade
  l.cols = {}
  for i = 1, 5 do l.cols[i] = heading(l.frame) end
  l.scroll = CreateFrame("ScrollFrame", nil, l.frame, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(l.scroll) end
  l.content = CreateFrame("Frame", nil, l.scroll)
  l.content:SetSize(FD.WIDTH, 1)
  l.scroll:SetScrollChild(l.content)
  l.none = label(l.content, 12, Theme.color.fgMuted)
  -- Only while these sessions are not shared: what sharing means on hover, the switch on a click.
  l.share = CreateFrame("Button", nil, c)
  l.share.text = label(l.share, 11, Theme.color.fgDim)
  l.share.text:SetPoint("TOPLEFT", l.share, "TOPLEFT", 0, 0)
  l.share:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, Theme.TooltipAnchor and Theme.TooltipAnchor(self) or "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(GC.L["Share farm sessions"]), 1, 1, 1)
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(GC.ForeverFarm.ShareText())), nil, nil, nil, true)
    GameTooltip:Show()
  end)
  l.share:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  l.share:SetScript("OnClick", openSettings)
  -- The open row's best loot, under it.
  l.open = CreateFrame("Frame", nil, l.content)
  l.open.bg = Theme.Solid(l.open, "BACKGROUND", Tokens.ink(0.03))
  l.open.bg:SetAllPoints()
  l.open.head = heading(l.open)
  l.footRule = Theme.Solid(l.frame, "ARTWORK", Tokens.ink(0.06))
  l.footRule:SetHeight(1)
  l.foot = label(l.frame, 10, Theme.color.fgDim, false)
  return l
end

local function newSessionRow(parent)
  local row = KP.plate(parent, nil, "plaque")
  row.sel = Theme.Solid(row, "BACKGROUND", Tokens.alpha("gold", 0.08))
  row.sel:SetAllPoints()
  row.rule = Theme.Solid(row, "ARTWORK", Tokens.ink(0.06))
  row.rule:SetHeight(1)
  row.rule:SetPoint("BOTTOMLEFT")
  row.rule:SetPoint("BOTTOMRIGHT")
  row.caret = row:CreateTexture(nil, "ARTWORK")
  row.caret:SetSize(FD.CARET, FD.CARET)
  row.cells = {}
  for i = 1, 5 do row.cells[i] = label(row, 12, Theme.color.fg) end
  row:SetScript("OnClick", function(self) Tab.ToggleSession(self.key) end)
  return row
end

local function createEmpty(c)
  local e = { frame = CreateFrame("Frame", nil, c) }
  e.mark = card(e.frame, Tokens.alpha("gold", 0.08), Tokens.alpha("gold", 0.40))
  e.glyph = e.mark:CreateTexture(nil, "ARTWORK")
  Theme.SetIcon(e.glyph, "bag", Theme.color.goldHi)
  e.glyph:SetSize(FD.GLYPH, FD.GLYPH)
  e.glyph:SetPoint("CENTER", e.mark, "CENTER", 0, 0)
  e.title = label(e.frame, 18, Theme.color.fg)
  e.body = label(e.frame, 13, Theme.color.fgMuted)
  e.rule = label(e.frame, 12, Theme.color.fgDim)
  e.card = card(e.frame)
  e.cardText = label(e.card, 12, Theme.color.fgMuted)
  e.settings = Theme.Button(e.card, "ghost", "badge")
  e.settings:SetHeight(FD.BTN_H)
  e.gear = e.settings:CreateTexture(nil, "OVERLAY")
  Theme.SetIcon(e.gear, "gear", Theme.color.fgMuted)
  e.gear:SetSize(FD.GEAR, FD.GEAR)
  e.settings:SetScript("OnClick", openSettings)
  return e
end

local function build()
  if view.now then return end
  local c = view.container
  view.now = createNow(c)
  view.idle = createIdle(c)
  view.list = createList(c)
  view.empty = createEmpty(c)
end

-- Laying out ---------------------------------------------------------------------------------------

local function currentWidth()
  local w = view.container:GetWidth()
  if w and w > 0 then view.width = w end
  return view.width or FD.WIDTH
end

local function currentHeight()
  local h = view.container:GetHeight()
  if h and h > 0 then view.height = h end
  return view.height or FD.HEIGHT
end

-- A button's words, and the button as wide as them.
local function buttonLabel(b, text, extra)
  b:SetLabel(text)
  put(b.text, b.uppercase and upper(text) or text)
  if b.FitLabels then b:FitLabels({ text }, 0) end
  if extra then b:SetWidth((b:GetWidth() or 0) + extra) end
  return b:GetWidth() or 0
end

-- Rows of best loot `rows` (words) from `y` in `parent`, `w` wide, from pool `pool`, icons `size`:
-- the height they take.
local function layoutLoot(parent, pool, rows, x, y, w, size)
  -- Each row's chip words first: the chips are as wide as the widest.
  local chipW = FD.CHIP_MIN
  for i, r in ipairs(rows) do
    local row = pool[i] or newLootRow(parent, size)
    pool[i] = row
    put(row.chip.text, r.at == "ah" and GC.L["AH"] or GC.L["Vendor"])
    chipW = math.max(chipW, hug(row.chip.text) + 2 * FD.CHIP_PAD)
  end
  local top = y
  for i, r in ipairs(rows) do
    local row = pool[i]
    reveal(row.frame)
    KP.PaintIcon(row.icon, r.id, r.icon)
    put(row.value, r.value)
    local valueW = hug(row.value)
    put(row.name, r.name)
    local nameX = size + FD.TILE_GAP
    local nameW = w - nameX - valueW - chipW - 2 * FD.TILE_GAP
    local nameH = wrapTo(row.name, math.max(1, nameW))
    local h = math.max(size, nameH)
    at(row.frame, parent, x, y, w, h)
    at(row.icon.edge, row.frame, 0, math.floor((h - size) / 2))
    at(row.name, row.frame, nameX, math.floor((h - nameH) / 2))
    row.value:ClearAllPoints()
    row.value:SetPoint("RIGHT", row.frame, "RIGHT", -(chipW + FD.TILE_GAP), 0)
    local ah = r.at == "ah"
    local gold = Tokens.color.goldText
    local chip = row.chip
    KP.colour(chip.text, ah and gold or Theme.color.fgMuted)
    local fill = ah and Tokens.alpha("gold", 0.12) or Tokens.ink(0.08)
    local ring = ah and Tokens.alpha("gold", 0.40) or Tokens.ink(0.30)
    chip.bg:SetVertexColor(fill[1], fill[2], fill[3], fill[4])
    chip.ring:SetVertexColor(ring[1], ring[2], ring[3], ring[4])
    chip.tip = ah and GC.L["Sells better on the AH"] or GC.L["Sells better at a vendor"]
    chip:ClearAllPoints()
    chip:SetPoint("RIGHT", row.frame, "RIGHT", 0, 0)
    chip:SetSize(chipW, FD.CHIP_H)
    y = y + h + FD.ROW_GAP_LOOT
  end
  for i = #rows + 1, #pool do pool[i].frame:Hide() end
  return #rows > 0 and (y - top - FD.ROW_GAP_LOOT) or 0
end

-- The farm window's switch on a strip (UI/FarmMini_Camelot.lua: gold while the window is on), as
-- wide as its words; 0 where the window is not loaded.
local function miniButton(b, on)
  if not GC.FarmMini then
    b:Hide()
    return 0
  end
  b:SetVariant(on and "active" or "ghost")
  b:Show()
  return buttonLabel(b, GC.L["Farm window"], 2 * FD.PX)
end

local function layoutNow(d, W, y)
  local n = view.now
  -- The strip: NOW, the zone, how long; the farm window and New session on the right.
  reveal(n.frame)
  local btnW = buttonLabel(n.button, GC.L["New session"], 2 * FD.PX)
  local miniW = miniButton(n.mini, d.mini)
  if miniW > 0 then btnW = btnW + FD.TILE_GAP + miniW end
  put(n.label, upper(GC.L["NOW"]))
  local labelW = hug(n.label)
  local x0 = FD.PX + FD.DOT + FD.TILE_GAP
  local room = W - x0 - labelW - FD.GAP - btnW - 2 * FD.PX
  put(n.zone, d.zone)
  put(n.time, d.time)
  local zoneW, zoneH = fitTo(n.zone, math.max(1, math.floor(room * 0.6)))
  if d.zone == "" then zoneW, zoneH = 0, 0 end
  local _, timeH = fitTo(n.time, math.max(1, room - zoneW - (zoneW > 0 and FD.TILE_GAP or 0)))
  local h = math.max(FD.STRIP_MIN, math.max(zoneH, timeH) + 2 * FD.PY)
  at(n.frame, view.container, 0, y, W, h)
  record("now", 0, y, W, h)
  n.dot:SetPoint("LEFT", n.frame, "LEFT", FD.PX + FD.DOT / 2, 0)
  n.dot:SetState("live")
  n.label:ClearAllPoints()
  n.label:SetPoint("LEFT", n.frame, "LEFT", x0, 0)
  at(n.zone, n.frame, x0 + labelW + FD.GAP, math.floor((h - zoneH) / 2))
  at(n.time, n.frame, x0 + labelW + FD.GAP + zoneW + (zoneW > 0 and FD.TILE_GAP or 0), math.floor((h - timeH) / 2))
  n.button:ClearAllPoints()
  n.button:SetPoint("RIGHT", n.frame, "RIGHT", -FD.PY, 0)
  n.mini:ClearAllPoints()
  n.mini:SetPoint("RIGHT", n.button, "LEFT", -FD.TILE_GAP, 0)
  y = y + h + FD.GAP

  -- The tiles, as tall as the tallest.
  local tileW = math.floor((W - (FD.TILES - 1) * FD.TILE_GAP) / FD.TILES)
  local inner = tileW - 2 * FD.PX
  local words4 = {
    { GC.L["Gold an hour"], d.rate, d.rateSub },
    { GC.L["Coin"], d.coin, GC.L["looted"] },
    { GC.L["Items at a vendor"], d.vendor, GC.L["if you sell it all there"] },
    { GC.L["Items on the AH"], d.ah, GC.L["after the AH's %d%% cut"]:format(GC.ForeverValue.CutPercent()) },
  }
  local tallest, heights = 0, {}
  for i, t in ipairs(n.tiles) do
    local w = words4[i]
    put(t.label, upper(w[1]))
    put(t.value, w[2])
    put(t.sub, w[3])
    local hl, hv, hs = wrapTo(t.label, inner), wrapTo(t.value, inner), wrapTo(t.sub, inner)
    heights[i] = { hl, hv, hs }
    tallest = math.max(tallest, FD.PY + hl + FD.SMALL + hv + FD.SMALL + hs + FD.PY)
  end
  for i, t in ipairs(n.tiles) do
    local x = (i - 1) * (tileW + FD.TILE_GAP)
    reveal(t.frame)
    at(t.frame, view.container, x, y, tileW, tallest)
    at(t.label, t.frame, FD.PX, FD.PY)
    at(t.value, t.frame, FD.PX, FD.PY + heights[i][1] + FD.SMALL)
    at(t.sub, t.frame, FD.PX, FD.PY + heights[i][1] + FD.SMALL + heights[i][2] + FD.SMALL)
    record("tile" .. i, x, y, tileW, tallest)
  end
  y = y + tallest + FD.SMALL + 2
  put(n.basis, d.basis)
  local hb = wrapTo(n.basis, W)
  at(n.basis, view.container, 0, y)
  y = y + hb + FD.GAP

  -- Best loot and where, side by side, as tall as the taller.
  local lootW = math.floor((W - FD.GAP) * FD.LOOT_SHARE)
  local whereW = W - FD.GAP - lootW
  local L, Z = n.loot, n.where
  put(L.head, upper(GC.L["Best loot"]))
  put(Z.head, upper(GC.L["Where"]))
  local headH = math.max(wrapTo(L.head, lootW - 2 * FD.PX), wrapTo(Z.head, whereW - 2 * FD.PX))
  local lootH = layoutLoot(L.frame, L.rows, d.loot, FD.PX, FD.PY + headH + FD.SMALL + 2, lootW - 2 * FD.PX, FD.ICON)
  if #d.loot == 0 then
    put(L.none, GC.L["No items with a price yet."])
    lootH = wrapTo(L.none, lootW - 2 * FD.PX)
    at(L.none, L.frame, FD.PX, FD.PY + headH + FD.SMALL + 2)
  else
    L.none:Hide()
  end
  local zy = FD.PY + headH + FD.SMALL + 2
  for i, z in ipairs(d.zones) do
    local row = Z.rows[i]
    if not row then
      row = { name = label(Z.frame, 13, Theme.color.fg), time = label(Z.frame, 12, Theme.color.fgMuted),
        bar = Theme.Bar(Z.frame, FD.BAR_H, Theme.color.gold) }
      Z.rows[i] = row
    end
    put(row.name, z.name)
    put(row.time, z.time)
    local tw = hug(row.time)
    local nh = wrapTo(row.name, whereW - 2 * FD.PX - tw - FD.TILE_GAP)
    at(row.name, Z.frame, FD.PX, zy)
    row.time:ClearAllPoints()
    row.time:SetPoint("TOPRIGHT", Z.frame, "TOPLEFT", whereW - FD.PX, -zy)
    zy = zy + math.max(nh, heightOf(row.time)) + FD.SMALL
    reveal(row.bar)
    at(row.bar, Z.frame, FD.PX, zy, whereW - 2 * FD.PX)
    row.bar:SetShare(z.share)
    zy = zy + FD.BAR_H + FD.ROW_GAP_LOOT
  end
  for i = #d.zones + 1, #Z.rows do
    Z.rows[i].name:Hide(); Z.rows[i].time:Hide(); Z.rows[i].bar:Hide()
  end
  local zonesH = zy - (FD.PY + headH + FD.SMALL + 2)
  local cardH = FD.PY + headH + FD.SMALL + 2 + math.max(lootH, zonesH) + FD.PY
  reveal(L.frame)
  reveal(Z.frame)
  at(L.frame, view.container, 0, y, lootW, cardH)
  at(Z.frame, view.container, lootW + FD.GAP, y, whereW, cardH)
  at(L.head, L.frame, FD.PX, FD.PY)
  at(Z.head, Z.frame, FD.PX, FD.PY)
  record("loot", 0, y, lootW, cardH)
  record("where", lootW + FD.GAP, y, whereW, cardH)
  return y + cardH
end

local function layoutIdle(d, W, y)
  local i = view.idle
  reveal(i.frame)
  put(i.title, GC.L["No farm session yet: your next loot starts one."])
  put(i.sub, GC.L["Gold an hour, best loot and where you farm show here while you farm."])
  local x = FD.PX + FD.DOT + FD.GAP
  local miniW = miniButton(i.mini, d.mini)
  local room = W - x - FD.PX - (miniW > 0 and miniW + FD.GAP or 0)
  local ht = wrapTo(i.title, room)
  local hs = wrapTo(i.sub, room)
  local h = math.max(FD.PX + ht + 3 + hs + FD.PX, FD.BTN_H + 2 * FD.PY)
  i.mini:ClearAllPoints()
  i.mini:SetPoint("RIGHT", i.frame, "RIGHT", -FD.PY, 0)
  at(i.frame, view.container, 0, y, W, h)
  at(i.title, i.frame, x, FD.PX)
  at(i.sub, i.frame, x, FD.PX + ht + 3)
  i.dot:ClearAllPoints()
  i.dot:SetPoint("LEFT", i.frame, "LEFT", FD.PX + 2, 0)
  record("idle", 0, y, W, h)
  return y + h
end

-- The columns of the last sessions: WHEN, WHERE, TIME, EARNED, GOLD AN HOUR. Each but WHERE as wide
-- as its widest word; WHERE takes the rest and wraps. When that leaves WHERE too little, the
-- headings wrap down to their cells' width.
local function columns(l, d, inner)
  local heads = { GC.L["When"], GC.L["Where"], GC.L["Time"], GC.L["Earned"], GC.L["Gold an hour"] }
  local cellW, headW = { FD.CARET + 6, 0, 0, 0, 0 }, {}
  for r = 1, #d.past do
    for i = 1, 5 do
      if i ~= 2 then cellW[i] = math.max(cellW[i], (i == 1 and FD.CARET + 6 or 0) + widthOf(l.rows[r].cells[i])) end
    end
  end
  for i, h in ipairs(heads) do
    put(l.cols[i], upper(h))
    headW[i] = widthOf(l.cols[i])
  end
  local w = {}
  local function sum()
    local s = 0
    for i = 1, 5 do if i ~= 2 then s = s + w[i] end end
    return s + 4 * FD.TILE_GAP
  end
  for i = 1, 5 do w[i] = math.max(cellW[i], headW[i]) end
  if inner - sum() < FD.WHERE_MIN then
    for i = 1, 5 do if i ~= 2 then w[i] = math.max(cellW[i], FD.COL_MIN) end end
  end
  w[2] = math.max(FD.WHERE_MIN, inner - sum())
  return w
end

local function layoutList(d, W, y, H)
  local l = view.list
  put(l.head, upper(GC.L["Last sessions"]))
  local sw, sh = 0, 0
  if d.share then
    put(l.share.text, d.share)
    sw, sh = hug(l.share.text), heightOf(l.share.text)
    reveal(l.share)
    at(l.share, view.container, W - sw, y, sw, sh)
  else
    l.share:Hide()
  end
  local hh = wrapTo(l.head, W - sw - FD.TILE_GAP)
  at(l.head, view.container, 0, y)
  y = y + math.max(hh, sh) + FD.SMALL + 2
  local inner = W - 2 * FD.PX
  -- Each row's words first: the columns are as wide as their widest.
  for i, p in ipairs(d.past) do
    local row = l.rows[i] or newSessionRow(l.content)
    l.rows[i] = row
    local texts = { p.when, p.where, p.time, p.earned, p.rate }
    for c = 1, 5 do put(row.cells[c], texts[c]) end
  end
  local w = columns(l, d, inner)
  -- The headings' band.
  local bandH, x = 0, FD.PX
  for i = 1, 5 do
    local hc = wrapTo(l.cols[i], w[i])
    at(l.cols[i], l.frame, x, 6)
    x = x + w[i] + FD.TILE_GAP
    bandH = math.max(bandH, hc)
  end
  bandH = bandH + 12
  l.band:ClearAllPoints()
  l.band:SetPoint("TOPLEFT", l.frame, "TOPLEFT", 1, -1)
  l.band:SetPoint("TOPRIGHT", l.frame, "TOPRIGHT", -1, -1)
  l.band:SetHeight(bandH - 1)
  -- The foot.
  put(l.foot, GC.L["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."])
  local footH = wrapTo(l.foot, inner) + 14
  local h = math.max(bandH + footH + FD.ROW_MIN, H - y)
  reveal(l.frame)
  at(l.frame, view.container, 0, y, W, h)
  record("list", 0, y, W, h)
  l.footRule:ClearAllPoints()
  l.footRule:SetPoint("BOTTOMLEFT", l.frame, "BOTTOMLEFT", 1, footH)
  l.footRule:SetPoint("BOTTOMRIGHT", l.frame, "BOTTOMRIGHT", -1, footH)
  at(l.foot, l.frame, FD.PX, h - footH + 7)
  l.scroll:ClearAllPoints()
  l.scroll:SetPoint("TOPLEFT", l.frame, "TOPLEFT", 0, -bandH)
  l.scroll:SetPoint("BOTTOMRIGHT", l.frame, "BOTTOMRIGHT", 0, footH)
  -- The rows, and the open one's loot under it.
  local cy = 0
  if #d.past == 0 then
    put(l.none, GC.L["No finished sessions yet."])
    at(l.none, l.content, FD.PX, 14)
    cy = 14 + wrapTo(l.none, inner) + 14
  else
    l.none:Hide()
  end
  local openShown = false
  for i, p in ipairs(d.past) do
    local row = l.rows[i]
    row.key = p.key
    reveal(row)
    local rh = 0
    x = FD.PX
    for c = 1, 5 do
      local cell = row.cells[c]
      KP.colour(cell, (c == 5 and p.dim) and Theme.color.fgDim or Theme.color.fg)
      local indent = c == 1 and FD.CARET + 6 or 0
      local ch = c == 2 and wrapTo(cell, w[2]) or (hug(cell) > 0 and heightOf(cell) or 0)
      rh = math.max(rh, ch)
      cell.x = x + indent
      x = x + w[c] + FD.TILE_GAP
    end
    rh = math.max(FD.ROW_MIN, rh + 12)
    for c = 1, 5 do
      local cell = row.cells[c]
      at(cell, row, cell.x, math.floor((rh - heightOf(cell)) / 2))
    end
    at(row, l.content, 0, cy, inner + 2 * FD.PX, rh)
    local open = p.loot ~= nil
    Theme.SetIcon(row.caret, open and "caretDown" or "caretRight", Theme.color.fgDim)
    row.caret:ClearAllPoints()
    row.caret:SetPoint("LEFT", row, "LEFT", FD.PX, 0)
    row.sel:SetShown(open)
    cy = cy + rh
    if open then
      openShown = true
      local o = l.open
      reveal(o)
      put(o.head, upper(GC.L["Best loot"]))
      local oh = wrapTo(o.head, inner - FD.OPEN_INSET)
      at(o.head, o, FD.OPEN_INSET, 4)
      local lh = layoutLoot(o, l.loot, p.loot, FD.OPEN_INSET, 4 + oh + 5, inner + FD.PX - FD.OPEN_INSET, FD.ICON_SMALL)
      local total = 4 + oh + 5 + lh + 10
      at(o, l.content, 0, cy, inner + 2 * FD.PX, total)
      cy = cy + total
    end
  end
  for i = #d.past + 1, #l.rows do l.rows[i]:Hide() end
  if not openShown then l.open:Hide() end
  l.content:SetSize(inner + 2 * FD.PX, math.max(1, cy))
end

local function layoutEmpty(d, W, H)
  local e = view.empty
  reveal(e.frame)
  local w = math.min(W, FD.EMPTY_W)
  put(e.title, GC.L["Nothing farmed yet"])
  put(e.body, GC.L["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."])
  put(e.rule, GC.L["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."])
  put(e.cardText, d.card)
  local parts, y = {}, FD.MARK + 14
  for _, fs in ipairs({ e.title, e.body, e.rule }) do
    local h = wrapTo(fs, w)
    fs:SetJustifyH("CENTER")
    parts[#parts + 1] = { fs = fs, y = y }
    y = y + h + 14
  end
  local btnW = buttonLabel(e.settings, GC.L["Settings"] .. " > " .. GC.L["Loot and farm"], FD.GEAR + 6)
  local th = wrapTo(e.cardText, w - 3 * FD.PX - btnW)
  local ch = math.max(FD.BTN_H, th) + 2 * FD.PX
  local total = y + ch
  local top = math.max(0, math.floor((H - total) / 2))
  at(e.frame, view.container, math.floor((W - w) / 2), top, w, total)
  at(e.mark, e.frame, math.floor((w - FD.MARK) / 2), 0, FD.MARK, FD.MARK)
  for _, part in ipairs(parts) do at(part.fs, e.frame, 0, part.y) end
  at(e.card, e.frame, 0, y, w, ch)
  at(e.cardText, e.card, FD.PX, math.floor((ch - th) / 2))
  e.settings:ClearAllPoints()
  e.settings:SetPoint("RIGHT", e.card, "RIGHT", -FD.PX, 0)
  e.gear:ClearAllPoints()
  e.gear:SetPoint("LEFT", e.settings, "LEFT", FD.PX - 2, 0)
  e.settings.text:ClearAllPoints()
  e.settings.text:SetPoint("LEFT", e.gear, "RIGHT", 4, 0)
  record("empty", math.floor((W - w) / 2), top, w, total)
end

local function hideNow()
  local n = view.now
  n.frame:Hide(); n.basis:Hide(); n.loot.frame:Hide(); n.where.frame:Hide()
  for _, t in ipairs(n.tiles) do t.frame:Hide() end
  n.dot:SetState(nil)
end

local function layout(d)
  local W, H = currentWidth(), currentHeight()
  view.rects = {}
  if d.empty then
    hideNow(); view.idle.frame:Hide(); view.list.frame:Hide(); view.list.head:Hide(); view.list.share:Hide()
    layoutEmpty(d, W, H)
    return
  end
  view.empty.frame:Hide()
  local y
  if d.now then
    view.idle.frame:Hide()
    y = layoutNow(d.now, W, 0)
  else
    hideNow()
    y = layoutIdle(d, W, 0)
  end
  layoutList(d, W, y + FD.GAP, H)
end

-- Painting -----------------------------------------------------------------------------------------

-- Reads the model and paints it when its words or the tab's size moved since the last paint, or
-- always when `force`.
local function paint(force)
  if not shown() then return end
  local L = GC.FarmClient
  local vm = L and L.View and L.View(time()) or nil
  if not vm then return end
  local d = words(vm)
  state.words = d
  local out = {}
  sigOf(d, out)
  local sig = table.concat(out, " ") .. ("|%dx%d"):format(currentWidth(), currentHeight())
  if not force and sig == state.sig then return end
  state.sig = sig
  state.revealed = false
  layout(d)
  if state.revealed then KP.restamp(view) end
end
Tab._Paint = paint
function Tab._Words() return state.words end

local function stopTicker()
  if state.ticker and state.ticker.Cancel then state.ticker:Cancel() end
  state.ticker = nil
end

local function startTicker()
  stopTicker()
  local timer = _G.C_Timer
  if timer and timer.NewTicker then state.ticker = timer.NewTicker(FD.TICK, function() paint(false) end) end
end

local function open()
  paint(true)
  KP.restamp(view)
  startTicker()
end

-- The tab contract ---------------------------------------------------------------------------------

-- Builds the tab's container, hidden, over the same region the Deals list occupies (the geometry
-- UI/SniperFrame.lua hands every tab). Its blocks wait for the first Show.
function Tab.Attach(f, geo)
  Theme, KP, Tokens = GC.Theme, GC.Theme.Parts, GC.Kit.Tokens
  local container = CreateFrame("Frame", nil, f)
  container:SetPoint("TOPLEFT", f, "TOPLEFT", geo.panelLeft, geo.top)
  container:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -geo.panelRightInset, geo.bottom)
  container:Hide()
  view.container, view.width = container, geo.rowWidth
  local fh = f.GetHeight and f:GetHeight() or nil
  if type(fh) == "number" and fh > 0 then view.height = fh + (geo.top or 0) - (geo.bottom or 0) end
  -- A resize, a dock reparent or a font-scale change moves every measured width: laid out again.
  container:HookScript("OnSizeChanged", function(_, width, height)
    if width and width > 0 then view.width = width end
    if height and height > 0 then view.height = height end
    if shown() then paint(true) end
  end)
  if Theme.OnRescale then Theme.OnRescale(function() if shown() then paint(true) end end) end
  -- The GoldCap window closed while FARM is its view (the rail calls Hide only on another view):
  -- the clock stops, and when the window comes back on FARM it starts again.
  container:HookScript("OnHide", stopTicker)
  container:HookScript("OnShow", function()
    if not state.showing and view.now then open() end
  end)
end

function Tab.Show()
  if not view.container then return end
  state.showing = true -- the container's OnShow above leaves this open to Show
  view.container:Show()
  state.showing = nil
  build()
  open()
end

function Tab.Hide()
  if view.container then view.container:Hide() end
  stopTicker()
end

-- A loot, a reset or the settings moved: painted at once while the tab is up.
function Tab.RefreshIfShown()
  if shown() then paint(false) end
end

-- New session: the open session ends (as /gc farm reset), and the next loot starts another.
function Tab.NewSession()
  if GC.FarmClient and GC.FarmClient.Reset then GC.FarmClient.Reset() end
  paint(false)
end

-- The farm window over the game (UI/FarmMini_Camelot.lua) on or off; its button follows.
function Tab.ToggleMini()
  if GC.FarmMini and GC.FarmMini.Toggle then GC.FarmMini.Toggle() end
  paint(false)
end

-- A row of the last sessions opens its best loot under it, or shuts it; one open at a time.
function Tab.ToggleSession(key)
  state.open = state.open ~= key and key or nil
  paint(false)
end

--- /gc farm: the GoldCap window, shown if it is hidden, on FARM, away from the auction house too.
--- Whether the tab is on screen after.
function Tab.Open()
  local S = GC.Sniper
  if not (S and S.ShowView) then return false end
  if S.IsWindowShown and not S.IsWindowShown() and S.Toggle then S.Toggle() end
  S.ShowView("farm")
  return shown()
end
