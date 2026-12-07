local _, GC = ...

-- WoW: Forever only (GoldCap_Camelot.toc): the card for valuable loot (decision 9 of the farm
-- design). Services/FarmClient_Camelot.lua pushes an item the player took that is rare or better,
-- or whose one unit is worth the player's threshold; the queue's rules are Core/ForeverFarm.lua's
-- (one card on screen, a second of the same item joins it, at most QUEUE_MAX waiting). The card
-- draws as the DEALS card does (UI/DealCard.lua): the dark popup ground with its gold top edge, the
-- GoldCap mark, the item's icon and name in its quality's colour, its worth, and the verdict the
-- item's tooltip gives (GC.Tooltip.ItemLines). It plays the player's deal sound, stays HOLD
-- seconds (while the pointer is not on it), fades, and a click closes it. The player can drag it
-- elsewhere: it shows there from then on (settings.sniper.lootCardAt). No protected call.
GC.LootCard = GC.LootCard or {}
local LC = GC.LootCard

local W, PAD, ICON, GAP, HOLD, FADE, NEXT = 280, 10, 36, 6, 6, 0.5, 0.3
LC.HOLD = HOLD

local queue = { waiting = {} }
LC._queue = queue
local card

local function settings() return GC.db and GC.db.settings and GC.db.settings.sniper or nil end

local function paint(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end

-- Where the player put the card: its top left corner over the screen's bottom left, so a taller
-- card grows downwards from that spot. Until the first drag, the top centre of the screen.
local function anchor(f)
  local cfg = settings()
  local at = cfg and cfg.lootCardAt
  f:ClearAllPoints()
  if type(at) == "table" and type(at.x) == "number" and type(at.y) == "number" then
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at.x, at.y)
  else
    f:SetPoint("TOP", UIParent, "TOP", 0, -200)
  end
end

local function line(f, size, num)
  local T = GC.Theme
  local fs = num and T.Num(f, size) or T.Label(f, size)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(true)
  if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
  return fs
end

local function build()
  local T, B, KP = GC.Theme, GC.Kit.Tokens.blizzard, GC.Theme.Parts
  local f = CreateFrame("Frame", nil, UIParent)
  f:Hide()
  f:SetFrameStrata("HIGH")
  f:SetWidth(W)
  anchor(f)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f.bg = T.Solid(f, "BACKGROUND", B.popup)
  f.bg:SetAllPoints()
  T.EdgeBorder(f, B.popupBorder)
  f.edge = T.Solid(f, "ARTWORK", B.gold)
  f.edge:SetPoint("TOPLEFT")
  f.edge:SetPoint("TOPRIGHT")
  f.edge:SetHeight(2)
  KP.newBrand(f, 14, 11, 5)
  f.logo:SetPoint("TOPLEFT", PAD, -PAD - 2)
  f.brand:SetText("GOLDCAP")
  f.pill = T.Chip(f)
  f.pill:SetPoint("TOPRIGHT", -PAD, -PAD)
  f.icon = KP.NewIcon(f, ICON, true)
  f.name = line(f, 12)
  f.facts = {}
  for i = 1, 2 do
    local left, right = line(f, 10), T.Num(f, 10)
    paint(left, B.text3)
    paint(right, B.text1)
    right:SetJustifyH("RIGHT")
    f.facts[i] = { left = left, right = right }
  end
  f.notes = {}
  -- A press that turns into a drag moves the card and keeps it; only a plain click closes it.
  local dragged = false
  f:SetScript("OnMouseDown", function() dragged = false end)
  f:SetScript("OnDragStart", function(self)
    dragged = true
    self:StartMoving()
  end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local x, y, cfg = self:GetLeft(), self:GetTop(), settings()
    if cfg and type(x) == "number" and type(y) == "number" then
      cfg.lootCardAt = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
    end
    anchor(self)
  end)
  f:SetScript("OnMouseUp", function() if not dragged then LC.Dismiss() end end)
  f:SetScript("OnUpdate", function(self, elapsed)
    if self.IsMouseOver and self:IsMouseOver() then
      self.left = HOLD
      self:SetAlpha(1)
      return
    end
    self.left = (self.left or HOLD) - (elapsed or 0)
    if self.left <= 0 then return LC.Dismiss() end
    self:SetAlpha(math.min(1, self.left / FADE))
  end)
  return f
end

local function place(fs, x, y, width, text)
  fs:ClearAllPoints()
  fs:SetPoint("TOPLEFT", card, "TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetText(text)
  fs:Show()
  local h = fs.GetStringHeight and fs:GetStringHeight()
  return math.ceil(type(h) == "number" and h > 0 and h or 12)
end

-- What the item's own tooltip concludes about it: its verdict lines, and gear's disenchant line.
local function verdicts(c)
  local ok, lines = pcall(GC.Tooltip.ItemLines, c.id, time(), c.link)
  local out = {}
  if not ok or type(lines) ~= "table" then return out end
  local B, colours = GC.Kit.Tokens.blizzard, GC.Tooltip.VERDICT_COLOR or {}
  for _, ln in ipairs(lines) do
    if ln.kind == "verdict" and #out < 3 then
      out[#out + 1] = { text = ln.text, color = B[colours[ln.tone] or "tipGrey"] or B.text2 }
    elseif ln.kind == "text" and ln.left == GC.L["Disenchant"] and #out < 3 then
      out[#out + 1] = { text = ln.left .. ": " .. tostring(ln.right), color = B.text2 }
    end
  end
  return out
end

-- Draws card `c` (a Farm.Worth with id, link, texture, quality, units).
function LC.Layout(c)
  local f, T, B = card, GC.Theme, GC.Kit.Tokens.blizzard
  local tip = GC.Util.ClientText
  f.pill:SetLabel(tip(GC.L["LOOT"]), B.goldText)
  f.pill:SetWidth(math.ceil(f.pill.text:GetStringWidth() or 30) + 14)
  local y = -PAD - 18 - GAP
  f.icon.edge:ClearAllPoints()
  f.icon.edge:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, y)
  GC.Theme.Parts.PaintIcon(f.icon, c.id, c.texture, (c.units or 1) > 1 and c.units or nil)
  local x = PAD + ICON + GAP
  local inner = W - x - PAD
  local q = T.QualityColor(c.quality, true, true)
  local name = c.link and c.link:match("|h%[(.-)%]|h") or GC.Util.ItemName(c.id) or GC.L["Item %d"]:format(c.id)
  if (c.units or 1) > 1 then name = GC.L["%s x%d"]:format(name, c.units) end
  f.name:SetTextColor(q and q.r or 1, q and q.g or 1, q and q.b or 1, 1)
  local top = y
  y = y - place(f.name, x, y, inner, name) - 4
  local facts = {}
  if c.ah then facts[#facts + 1] = { GC.L["On the AH after its cut"], c.ah } end
  if (c.vendor or 0) > 0 then facts[#facts + 1] = { GC.L["At a vendor"], c.vendor } end
  for i, row in ipairs(f.facts) do
    local fact = facts[i]
    if fact then
      row.right:ClearAllPoints()
      row.right:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, y)
      row.right:SetText(GC.Util.CoinText(fact[2]))
      row.right:Show()
      local rw = math.ceil(row.right:GetStringWidth() or 40)
      y = y - math.max(14, place(row.left, x, y, math.max(40, inner - rw - 6), tip(fact[1])))
    else
      row.left:Hide()
      row.right:Hide()
    end
  end
  local notes = verdicts(c)
  for i, note in ipairs(notes) do
    local fs = f.notes[i] or line(f, 10)
    f.notes[i] = fs
    paint(fs, note.color)
    y = y - place(fs, x, y - 2, inner, tip(note.text)) - 2
  end
  for i = #notes + 1, #f.notes do f.notes[i]:Hide() end
  y = math.min(y, top - ICON)
  f:SetHeight(-y + PAD)
end

local function showNext()
  if card and card:IsShown() then return end
  local c = GC.ForeverFarm.NextCard(queue)
  if not c then return end
  card = card or build()
  LC.Layout(c)
  card.left = HOLD
  card:SetAlpha(1)
  card:Show()
  if GC.DealSound then pcall(GC.DealSound.Play, GC.db and GC.db.settings and GC.db.settings.sniper) end
end

--- A card for `c`, now or after the cards before it.
function LC.Push(c)
  local where = GC.ForeverFarm.Enqueue(queue, c)
  if where == "showing" and card and card:IsShown() then
    LC.Layout(queue.showing)
    card.left = HOLD
    return
  end
  if not (card and card:IsShown()) then showNext() end
end

--- Closes the card on screen; the next one waiting follows a moment later.
function LC.Dismiss()
  if card then card:Hide() end
  queue.showing = nil
  if #queue.waiting == 0 then return end
  if _G.C_Timer and _G.C_Timer.After then _G.C_Timer.After(NEXT, showNext) else showNext() end
end

-- For the specs: the card frame, once built.
function LC._Frame() return card end
