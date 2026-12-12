local _, GC = ...

-- GoldCap's button on the minimap's edge (the owner, 2026-10-27 00:30: the Disenchant entry above
-- the bags blended in, and he asked for a button of GoldCap's by the minimap; on WoW: Forever since
-- 2026-11-16, where there is no Disenchant window and the button is the deals board's alone: every
-- Disenchant read below answers nothing there).
-- It replaces that entry. A left click opens a menu: the deals board (what the addon compartment's
-- entry opens, which stays as it is), Disenchant for an enchanter, the farm window on WoW: Forever,
-- and Hide this button; a left drag moves it round the minimap's edge. For a character that knows Disenchant it counts, in a gold pill,
-- the items queued to disenchant (UI/DisenchantFrame.lua's Counts), painted whenever the window's plan
-- is read (DisenchantFrame calls Refresh), in combat too: nothing here is protected.
--
-- LibDBIcon-1.0 (GoldCap/Libs) draws it, places it and drags it, from a LibDataBroker launcher. Until
-- 0.57.0 GoldCap drew its own, and a button drawer (FlareUI's; a player's report, 2026-12-12) restyles
-- that library's buttons alone, so GoldCap's stayed round among square ones. A drawer makes its own
-- button from the launcher and calls the handlers here with it, while the library's button is out of
-- sight: a handler works on the frame it is given, never on `button`.
--
-- Where it stands: GC.db.minimap = { minimapPos = degrees, hide = true | nil }, the library's own
-- table, for the account (GoldCapDB is account-wide), made on first use. Degrees from the minimap's
-- right, 225 (the lower left) until it is moved. /gc minimap shows or hides it.
GC.MinimapButton = {}
local MB = GC.MinimapButton

-- The name it is registered under. The addon compartment's entry has the same one, and the same icon
-- (the TOC's): a drawer shows the two as one.
MB.NAME = "GoldCap"

-- The count's pill: badge.png (the kit's), its height and its least width.
local PILL_H, PILL_MIN = 14, 14

-- The library's button, and the frame over it that carries the count's pill.
local button, badge
-- The button the tooltip was last opened on: the library's, or a drawer's.
local tipOwner

local function icons() return _G.LibStub("LibDBIcon-1.0") end

local function store()
  if type(GC.db) ~= "table" then return {} end
  if type(GC.db.minimap) ~= "table" then GC.db.minimap = {} end
  local saved = GC.db.minimap
  -- Up to 0.57.0 the same degrees were kept under `angle`.
  if saved.angle ~= nil then
    if saved.minimapPos == nil and type(saved.angle) == "number" then saved.minimapPos = saved.angle end
    saved.angle = nil
  end
  return saved
end

-- The Disenchant window's counts (nil for a character without Disenchant, and while no plan was
-- read); `readNow`: with none read yet, the window reads one now, out of combat.
local function counts(readNow)
  local DF = GC.DisenchantFrame
  if not (DF and DF.Counts) then return nil end
  return DF.Counts(readNow)
end

local function knows()
  local DF = GC.DisenchantFrame
  return DF ~= nil and DF.Known ~= nil and DF.Known() == true
end

-- The count's pill from the Disenchant window's last plan: the items queued to disenchant, for a
-- character that knows Disenchant, only above 0.
local function paintPill()
  if not badge then return end
  local n = counts()
  local on = type(n) == "number" and n > 0
  badge:SetShown(on)
  if not on then return end
  -- Cleared and set again: a one-line FontString shown again can come back undrawn (the addon
  -- notes, "Text").
  badge.count:SetText("")
  badge.count:SetText(tostring(n))
  badge:SetSize(math.max(PILL_MIN, math.ceil(badge.count:GetStringWidth() or 0) + 6), PILL_H)
end

-- Its tooltip: GoldCap; for an enchanter how many are worth disenchanting (their learned mats pay
-- more than a vendor), how many GoldCap has not learned yet, and how many the auction house and a
-- vendor pay more for (with none of them, that nothing is in the bags); then how to use it, in grey.
-- The window reads its bags at once if they changed or none were read (out of combat), and the pill
-- follows; in combat then, no count is claimed.
local function showTip(self)
  local tooltip = _G.GameTooltip
  if not tooltip then return end
  local n, ah, vendor, worth, learning = counts(true)
  paintPill()
  tipOwner = self
  tooltip:SetOwner(self, "ANCHOR_LEFT")
  local text = GC.Util.ClientText
  local KB = GC.Kit.Tokens.blizzard
  tooltip:AddLine("GoldCap", KB.goldText[1], KB.goldText[2], KB.goldText[3])
  local c = KB.text1
  if n and n + ah + vendor == 0 then
    tooltip:AddLine(text(GC.L["Nothing in your bags to disenchant."]), c[1], c[2], c[3])
  elseif n then
    -- "Worth disenchanting: 0" beside what is not learned yet says nothing (the re-review, 2026-10-27).
    if worth > 0 or learning == 0 then
      tooltip:AddLine(text(GC.L["Worth disenchanting: %d"]:format(worth)), c[1], c[2], c[3])
    end
    if learning > 0 then tooltip:AddLine(text(GC.L["Not learned yet: %d"]:format(learning)), c[1], c[2], c[3]) end
    if ah > 0 then tooltip:AddLine(text(GC.L["The auction house pays more: %d"]:format(ah)), c[1], c[2], c[3]) end
    if vendor > 0 then tooltip:AddLine(text(GC.L["A vendor pays more: %d"]:format(vendor)), c[1], c[2], c[3]) end
  end
  tooltip:AddLine(text(GC.L["Click for GoldCap. Drag to move it."]), KB.text3[1], KB.text3[2], KB.text3[3])
  tooltip:Show()
end

local function hideTip()
  if _G.GameTooltip then _G.GameTooltip:Hide() end
end

--- Hides or shows the button for good (GC.db.minimap.hide); hidden, it says how to bring it back.
--- Shown again, it asks the Disenchant window for a fresh count (nothing read the bags for it while
--- it was hidden), which tells it back through Refresh.
function MB.SetHidden(hide)
  store().hide = hide and true or false
  if hide then
    if button then icons():Hide(MB.NAME) end
    GC.Print(GC.L["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."])
    return
  end
  if not MB.Build() then return end
  icons():Show(MB.NAME)
  MB.Refresh()
  local DF = GC.DisenchantFrame
  if DF and DF.Refresh then DF.Refresh() end
end

local function openMenu(self)
  local menu = _G.MenuUtil
  if not (menu and menu.CreateContextMenu) then return end
  menu.CreateContextMenu(self, function(_, root)
    local text = GC.Util.ClientText
    root:CreateTitle("GoldCap")
    root:CreateButton(text(GC.L["Deals board"]), function() GC.Sniper.Toggle() end)
    if knows() then
      local n = counts(true)
      paintPill()
      local label = n and n > 0 and GC.L["Disenchant (%d)"]:format(n) or GC.L["Disenchant"]
      root:CreateButton(text(label), function() GC.DisenchantFrame.Toggle() end)
    end
    -- The farm window over the game, where it is loaded (WoW: Forever, UI/FarmMini_Camelot.lua).
    if GC.FarmMini then root:CreateButton(text(GC.L["Farm window"]), function() GC.FarmMini.Toggle() end) end
    root:CreateDivider()
    root:CreateButton(text(GC.L["Hide this button"]), function() MB.SetHidden(true) end)
  end)
end

-- Where the Disenchant window is not loaded (WoW: Forever) the menu would offer the deals board
-- alone: a left click opens it straight, and the menu, with Hide, is the right click's.
local function onClick(self, mouse)
  if GC.DisenchantFrame == nil and mouse ~= "RightButton" then return GC.Sniper.Toggle() end
  openMenu(self)
end

-- The count: the kit's badge in gold, its figure in the lettering on gold above it, at the button's
-- top right. A frame of its own, so that it stands over the library's ring.
local function buildBadge()
  local T = GC.Theme
  local K = GC.Kit.Tokens.blizzard
  local f = CreateFrame("Frame", nil, button)
  f:SetSize(PILL_MIN, PILL_H)
  f:SetPoint("CENTER", button, "TOPRIGHT", -5, -5)
  f.pill = f:CreateTexture(nil, "ARTWORK")
  f.pill:SetTexture(T.MEDIA .. "badge.png")
  f.pill:SetTextureSliceMargins(T.SLICE.badge, T.SLICE.badge, T.SLICE.badge, T.SLICE.badge)
  f.pill:SetVertexColor(K.gold[1], K.gold[2], K.gold[3], 1)
  f.pill:SetAllPoints()
  f.count = T.Num(f, 9, true)
  f.count:SetWordWrap(false)
  f.count:SetJustifyH("CENTER")
  f.count:SetTextColor(K.onGold[1], K.onGold[2], K.onGold[3], 1)
  f.count:SetPoint("CENTER", f, "CENTER", 0, 0)
  f:Hide()
  return f
end

--- Registers the button with the library, once.
function MB.Build()
  if button or not _G.Minimap then return button end
  local launcher = _G.LibStub("LibDataBroker-1.1"):NewDataObject(MB.NAME, {
    type = "launcher",
    icon = GC.Theme.MEDIA .. "GoldCap",
    OnClick = onClick,
    OnEnter = showTip,
    OnLeave = hideTip,
  })
  icons():Register(MB.NAME, launcher, store())
  button = icons():GetMinimapButton(MB.NAME)
  badge = buildBadge()
  MB._button, MB._badge = button, badge
  return button
end

--- Whether the button shows on the minimap.
function MB.Shown()
  return button ~= nil and button:IsShown()
end

-- Its tooltip again, while it shows: the counts it names changed.
local function repaintTip()
  local tooltip = _G.GameTooltip
  if tipOwner and tooltip and tooltip.IsOwned and tooltip:IsOwned(tipOwner) and tooltip:IsShown() then
    showTip(tipOwner)
  end
end

--- Paints the count from the Disenchant window's last plan: the items queued to disenchant, for a
--- character that knows Disenchant, only above 0; and the tooltip again while it shows.
function MB.Refresh()
  if not button then return end
  paintPill()
  repaintTip()
end

--- PLAYER_LOGIN: built unless the player hid it (GC.db exists by then). Hidden, it is not even
--- registered: a button drawer shows every registered button, the hidden ones too.
function MB.OnEvent(event)
  if event == "PLAYER_LOGIN" then
    if store().hide then return end
    MB.Build()
    MB.Refresh()
  end
end

GC.slashHandlers = GC.slashHandlers or {}
GC.slashHandlers.minimap = function()
  MB.SetHidden(MB.Shown())
end

if type(CreateFrame) == "function" then
  local events = CreateFrame("Frame")
  pcall(events.RegisterEvent, events, "PLAYER_LOGIN")
  events:SetScript("OnEvent", function(_, event, ...) MB.OnEvent(event, ...) end)
end
