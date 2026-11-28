local _, GC = ...

-- GoldCap's page in the game's own Options window, under AddOns: the mark, the name and the
-- version, one line about what GoldCap is, two buttons that open GoldCap's window and its
-- settings sheet (every setting lives there), and GoldCap's key bindings with the key each one is
-- on. The page is the same in both games: the Settings API it registers with is the same
-- file in both (Blizzard_Settings_Shared/Blizzard_Settings.lua, live 12.1.5 and forever 1.60.1).
--
-- Mastercraft's page (its Tabs/Settings.lua, OptionsEntry) is the model, measured where it shipped
-- on WoW: Forever: addon code on the Options window's path got Log Out and Exit blocked. So the
-- page is built whole at PLAYER_LOGIN and gives the Options window nothing of ours to run while it
-- shows, hides or closes: no script on the page or on anything in it but the buttons' clicks, and
-- no OnCommit, OnRefresh or OnDefault, which it calls on every canvas when it applies, opens or
-- resets. A click on one of our buttons is the player's own input. Nothing here closes or opens
-- the Options window either: its Close commits the game's settings, which addon code would do
-- tainted, and opening it goes through C_SettingsUtil.OpenSettingsPanel, a restricted call.
--
-- GC.L settles the player's language at ADDON_LOADED (Core/Init.lua, GC.ApplyLocale), before
-- PLAYER_LOGIN, so the page is written in it. A language picked later in GoldCap's settings
-- reaches the page after /reload, as it reaches every other window: the picker says so.
--
-- The keys are read when the page is built and again on UPDATE_BINDINGS, which the client sends
-- when a binding changes, to this file's own event frame.
--
-- WoW: Forever's controller interface hooks CreateFrame and, for a frame made with a parent
-- inside an open Blizzard panel, rebuilds that panel's navigation in the creating addon's code
-- (Blizzard_GamepadSmartNavigation/SmartNavigation.lua, SetupFrameHooks and UpdateParent). The page
-- is made with no parent, and everything on it before it is handed to the Settings API, so no
-- frame of the page is ever made inside a panel.
GC.OptionsPage = GC.OptionsPage or {}
local P = GC.OptionsPage

local Theme = GC.Theme
-- The page stands on the Options window's own dark ground, not on GoldCap's window, so its text
-- is in the palette GoldCap keeps for Blizzard's surfaces, which no skin changes.
local B = GC.Kit.Tokens.blizzard
local K = GC.Kit.Tokens.color

-- The mark's side and how far down the page it starts; the width every long line wraps at; the
-- buttons' height and least width; half the gap between the two columns of the centred pairs;
-- the width of a key binding's name and of its key.
local G = { LOGO = 64, TOP = 48, WRAP = 480, BTN_H = 28, BTN_W = 150, HALF = 6, KEY_W = 230 }

-- GoldCap's key bindings (Bindings.xml), every one of them, with the names the game's Key
-- Bindings list shows for them (GC.Sniper.RefreshBindingName, GC.SellUI_RefreshBindingName and
-- UI/DisenchantFrame.lua set those). DEALS, then SELL, then the disenchant key, as a player goes.
local KEYS = {
  { action = "GOLDCAP_SNIPER_STEP", name = function() return GC.L["DEALS: next step"] end },
  { action = "GOLDCAP_DEALS_NEXT", name = function() return GC.L["DEALS: next deal"] end },
  { action = "GOLDCAP_DEALS_PREV", name = function() return GC.L["DEALS: previous deal"] end },
  { action = "GOLDCAP_DEALS_HIDE", name = function() return GC.L["DEALS: hide deal"] end },
  { action = "GOLDCAP_POST_NEXT", name = function() return GC.L["SELL: post next"] end },
  { action = "GOLDCAP_SELL_NEXT", name = function() return GC.L["SELL: next item"] end },
  { action = "GOLDCAP_SELL_PREV", name = function() return GC.L["SELL: previous item"] end },
  { action = "GOLDCAP_SELL_SKIP", name = function() return GC.L["SELL: skip item"] end },
  -- UI/DisenchantFrame.lua loads on retail only (GoldCap.toc), so on WoW: Forever the key does
  -- nothing and the page leaves it off.
  { action = "CLICK GoldCapDisenchantNext:LeftButton", name = function() return GC.L["Disenchant next"] end,
    available = function() return GC.DisenchantFrame ~= nil end },
}
P.KEYS = KEYS

local function paint(fs, c)
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

-- A line in the client's face, `justify`ed, holding `text`. With a `width` it wraps at that width,
-- and a word wider than the line breaks, so no translation is ever cut.
local function label(parent, size, color, text, width, justify)
  local fs = Theme.Label(parent, size)
  paint(fs, color)
  fs:SetJustifyH(justify or "CENTER")
  if width then
    fs:SetWidth(width)
    fs:SetWordWrap(true)
    fs:SetNonSpaceWrap(true)
    fs:SetMaxLines(0)
  end
  fs:SetText(text or "")
  return fs
end

-- The version as a player reads it, or nil for none. A build straight from the repository still
-- carries the packager's "@project-version@" token, which Core/Init.lua turns into "dev"; a
-- release's TOC carries its tag, "addon-v0.40.0" (scripts/build-addon-manifest.sh), shown here
-- without the tag's prefix.
local function versionText(version)
  if type(version) ~= "string" or version == "" or version == "dev" or version:sub(1, 1) == "@" then
    return nil
  end
  return (version:gsub("^addon%-v", ""))
end

-- The key or keys an action is bound to, in the client's own words for them (GetBindingText, as
-- Blizzard's action buttons write theirs), or "Not bound".
local function keyText(action)
  local first, second
  if GetBindingKey then first, second = GetBindingKey(action) end
  if not first then return GC.L["Not bound"] end
  local function shown(key)
    return GetBindingText and GetBindingText(key) or key
  end
  if second then return shown(first) .. ", " .. shown(second) end
  return shown(first)
end

-- A button of the pair under the two lines: its label, its colours, its click.
local function button(p, variant, text, onClick)
  local b = Theme.Button(p, variant, "plaque")
  b:SetGlow(false)
  b:SetHeight(G.BTN_H)
  b:SetLabel(text)
  b:FitLabels({ text }, G.BTN_W)
  b:SetScript("OnClick", onClick)
  return b
end

-- Draws the whole page on `p`, which has no parent yet.
local function build(p)
  -- The GoldCap mark with the window's one warm light, as UI/WelcomeFrame.lua draws it (none in a
  -- skin without a glow); the halo's reach grows with the mark, 10 px at 40 there.
  p.logo = CreateFrame("Frame", nil, p)
  p.logo:SetSize(G.LOGO, G.LOGO)
  p.logo:SetPoint("TOP", p, "TOP", 0, -G.TOP)
  p.logo.mark = p.logo:CreateTexture(nil, "ARTWORK")
  p.logo.mark:SetTexture(Theme.MEDIA .. "GoldCap")
  p.logo.mark:SetAllPoints()
  if GC.Kit.Skins.Current().glow then
    p.logo.glow = Theme.Glow(p.logo, { K.gold[1], K.gold[2], K.gold[3], 0.22 }, 16)
  end

  p.title = Theme.Heading(p, 26)
  paint(p.title, B.goldText)
  p.title:SetText("GoldCap")
  p.title:SetPoint("TOP", p.logo, "BOTTOM", 0, -10)
  -- No version, no line and no gap: the line about GoldCap goes under the name.
  local version = versionText(GC.version)
  local above = p.title
  if version then
    p.version = label(p, 12, B.text3, GC.L["Version %s"]:format(version))
    p.version:SetPoint("TOP", p.title, "BOTTOM", 0, -6)
    above = p.version
  end
  p.what = label(p, 13, B.text1, GC.L["Auction house deals, selling and your gold in one window."], G.WRAP)
  p.what:SetPoint("TOP", above, "BOTTOM", 0, -18)
  p.where = label(p, 12, B.text3,
    GC.L["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."], G.WRAP)
  p.where:SetPoint("TOP", p.what, "BOTTOM", 0, -12)

  -- Gold without the halo, as the welcome window's Got it: the glow belongs to the Sell dock's POST
  -- and CANCEL alone (the owner's call of 2026-10-09). The second button is the quiet one, except
  -- in a paper skin: a ghost button has no fill and wears the skin's own ink, the paper's dark
  -- brown there, which does not read on the Options window's dark ground. Each is as wide as its
  -- own label in this language, then both as wide as the wider one.
  p.open = button(p, "primary", GC.L["Open GoldCap"], function() P.OpenWindow() end)
  p.settings = button(p, GC.Kit.Skins.Current().paper and "primary" or "ghost", GC.L["Settings"],
    function() P.OpenSettings() end)
  local width = math.max(p.open:GetWidth() or 0, p.settings:GetWidth() or 0)
  p.open:SetWidth(width)
  p.settings:SetWidth(width)
  p.open:SetPoint("TOPRIGHT", p.where, "BOTTOM", -G.HALF, -22)
  p.settings:SetPoint("TOPLEFT", p.where, "BOTTOM", G.HALF, -22)

  -- The keys: each binding's name right-aligned under the left button, its key left-aligned under
  -- the right one, a row under the other. The keys themselves are written by P.RefreshKeys.
  p.keys = {}
  for _, binding in ipairs(KEYS) do
    if not binding.available or binding.available() then
      local i = #p.keys + 1
      local row = { action = binding.action, name = label(p, 12, B.text2, binding.name(), G.KEY_W, "RIGHT"),
        key = label(p, 12, B.goldText, nil, G.KEY_W, "LEFT") }
      if i == 1 then
        row.name:SetPoint("TOPRIGHT", p.open, "BOTTOMRIGHT", 0, -20)
      else
        row.name:SetPoint("TOPRIGHT", p.keys[i - 1].name, "BOTTOMRIGHT", 0, -6)
      end
      row.key:SetPoint("TOPLEFT", row.name, "TOPRIGHT", 2 * G.HALF, 0)
      p.keys[i] = row
    end
  end
  -- Centred again: the names end HALF short of the middle.
  p.keysHint = label(p, 11, B.text3, GC.L["Change them in the game's Key Bindings, in the GoldCap section."], G.WRAP)
  p.keysHint:SetPoint("TOP", p.keys[#p.keys].name, "BOTTOMRIGHT", G.HALF, -10)
end

--- Writes the key each binding is on now. Nothing before the page is built.
function P.RefreshKeys()
  local p = P.panel
  if not (p and p.keys) then return end
  for _, row in ipairs(p.keys) do
    row.key:SetText(keyText(row.action))
  end
end

--- GoldCap's window, opened and never closed from here: GC.Sniper.Toggle hides a window that is
--- up, so it is called only while the window is not. Then in front of the Options window: both
--- are HIGH and top-level (UI/SniperFrame.lua's createFrame, Blizzard_SettingsPanel.xml), and the
--- click that got here has just raised the Options window. Raise moves the window's level, and the
--- settings sheet takes its own from the window's (GC.SettingsUI.Raise), as GC.Sniper.SetDocked
--- asks it to after moving the window's strata.
--- Docked into the auction house (GC.Sniper.SetDocked), the window is a child of the auction
--- house's dock and stacks with it, so it is not raised. It is not toggled either: docked, it is
--- hidden only while the player is on one of Blizzard's own tabs, with the dock hidden too, and
--- Toggle would mark it shown with nothing on screen, the state UI/AuctionHouseTab.lua's
--- detachWindow exists to prevent. Answers whether the window is on screen.
function P.OpenWindow()
  local sniper = GC.Sniper
  if not (sniper and sniper.Toggle and sniper.IsWindowShown) then return false end
  local window = _G.GoldCapSniperFrame
  if window and window:GetParent() ~= UIParent then
    return window:IsVisible() and true or false
  end
  if not sniper.IsWindowShown() then sniper.Toggle() end
  window = _G.GoldCapSniperFrame
  if not window then return false end
  window:Raise()
  if GC.SettingsUI and GC.SettingsUI.Raise then GC.SettingsUI.Raise() end
  return window:IsShown() and true or false
end

--- The window as P.OpenWindow opens it, then its settings sheet. GC.SettingsUI.Toggle hides a
--- sheet that is up, so it is called only while the sheet is not.
function P.OpenSettings()
  if not P.OpenWindow() then return end
  local sheet = GC.SettingsUI
  if sheet and sheet.IsShown and sheet.Toggle and not sheet.IsShown() then sheet.Toggle() end
end

--- Builds the page and registers it with the game's Options window, once. Nothing on a client
--- without the Settings API. The category and the page stay on GC.OptionsPage for later use.
function P.Register()
  if P.category then return P.category end
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return nil end
  local panel = CreateFrame("Frame")
  -- Hidden until the Options window shows it with the rest of the page's category.
  panel:Hide()
  build(panel)
  P.panel = panel
  P.RefreshKeys()
  local category = Settings.RegisterCanvasLayoutCategory(panel, "GoldCap")
  Settings.RegisterAddOnCategory(category)
  P.category = category
  return category
end

--- PLAYER_LOGIN: the page is built and registered. UPDATE_BINDINGS: its keys are written again.
function P.OnEvent(event)
  if event == "PLAYER_LOGIN" then
    P.Register()
  elseif event == "UPDATE_BINDINGS" then
    P.RefreshKeys()
  end
end

if type(CreateFrame) == "function" then
  local events = CreateFrame("Frame")
  pcall(events.RegisterEvent, events, "PLAYER_LOGIN")
  pcall(events.RegisterEvent, events, "UPDATE_BINDINGS")
  events:SetScript("OnEvent", function(_, event, ...) P.OnEvent(event, ...) end)
end
