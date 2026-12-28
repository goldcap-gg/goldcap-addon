local _, GC = ...
local B = GC.Kit.Tokens.blizzard
local Theme = GC.Theme
local SC = GC.SettingsControls

GC.SettingsUI = GC.SettingsUI or {}
GC.SettingsUI.ResetWindow = SC.ResetWindow

-- ============================================================================
-- Settings, as the owner's design has it (2026-12-28: "as if nobody had ever looked them over"; "so that it
-- is really clear there"): a sheet over the window's content, beside the rail, never a second window. The
-- sections down its left, in a player's words (Deals, Purchases, Posting, Start and sound, Tooltips, Loot and
-- farm, Window), and the rows of the one in view down its right: each a name, a sentence under it that says
-- what it does, its control at the right, and "Set back to ..." beside a value that is not the default. A row
-- whose whole rule is longer than its sentence says the rest on hover. Each game shows only the rows that do
-- something in it: retail's risk checks, vendor card and cancel threshold, WoW: Forever's tooltips, loot and
-- farm.
-- ============================================================================

local cfg = SC.cfg
local LY = {
  HEAD_H = 48, NAV_WIDE = 178, NAV_NARROW = 116, WIDE_AT = 860, ITEM_H = 34,
  ROW_MIN = 52, ROW_PAD = 7, GAP = 20, BACK_GAP = 12, MAX_W = 760, PAD_WIDE = 30, PAD_NARROW = 16,
  MIN_NAME = 150, UNDER_GAP = 6,
  GROUP_TOP = 16, GROUP_BOTTOM = 7, SCROLL_GUTTER = 22,
}
GC.SettingsUI.LY = LY

local function color(fs, c, a) fs:SetTextColor(c[1], c[2], c[3], a or c[4] or 1) end
local function heightOf(fs) return math.ceil(fs:GetStringHeight() or 0) end

-- A hairline across, in the glass's border colour at `alpha` of it.
local function hairline(parent, alpha)
  local t = parent:CreateTexture(nil, "ARTWORK")
  local c = Theme.color.border
  t:SetColorTexture(c[1], c[2], c[3], (c[4] or 1) * (alpha or 1))
  t:SetHeight(1)
  return t
end

-- Hours as the player's language writes them ("%d h": "%d ч", "%d 시간"): the box's unit is that without the
-- number.
local function hoursUnit() return (GC.L["%d h"]:gsub("%%d%s*", "")) end

-- A value as the back link says it: "15%", "50g", "2 h".
local function withUnit(text, unit)
  if not unit or unit == "" then return text end
  if unit == hoursUnit() then return GC.L["%d h"]:format(tonumber(text) or 0) end
  return text .. unit
end

local function build(sniperFrame)
  local panel = Theme.Panel(sniperFrame)
  -- Layering: the sheet stays in its parent's strata and wins on level, +50 over the scroll rows and the
  -- resize handle, under the check drawer a strata above. Derived again on every show and from
  -- GC.Sniper.SetDocked, as docking moves the window to the auction house's strata.
  local function raiseLevel()
    local base = (sniperFrame.GetFrameLevel and sniperFrame:GetFrameLevel()) or 0
    panel:SetFrameLevel(base + 50)
  end
  panel.raiseLevel = raiseLevel
  raiseLevel()
  -- Right of the rail, which stays live beside it, and over the window's title strip: the sheet's own header
  -- stands where the window's name was, as the design draws it. The header moves the window as the strip
  -- did (UI/SniperFrame.lua's title hit: never a docked window, which is not movable), and DONE or Escape
  -- closes the sheet where the strip's X would have closed the window. Classic's window wears the client's
  -- title plate over the middle of that strip, over every control (UI/Kit/Card.lua): there the sheet starts
  -- under the strip, as it always did.
  local plate = Theme.Plate and Theme.Plate()
  panel:SetPoint("TOPLEFT", sniperFrame, "TOPLEFT", Theme.RAIL_W, (plate and plate.client) and -32 or 0)
  panel:SetPoint("BOTTOMRIGHT", sniperFrame, "BOTTOMRIGHT", 0, 0)
  panel:EnableMouse(true) -- no click through to the deal rows under it

  -- Escape closes the sheet, never the window: asked at every key, so the rest still reach the game.
  panel:EnableKeyboard(true)
  panel:SetScript("OnKeyDown", function(self, key)
    if key == "ESCAPE" then
      self:SetPropagateKeyboardInput(false)
      GC.SettingsUI.Toggle()
    else
      self:SetPropagateKeyboardInput(true)
    end
  end)

  -- Header: "Settings", "Saved as you change them", DONE, and a hairline under them.
  local title = Theme.Heading(panel, 18)
  title:SetPoint("LEFT", panel, "TOPLEFT", 20, -LY.HEAD_H / 2)
  title:SetText(GC.L["Settings"])
  local subtitle = Theme.Label(panel, 12)
  color(subtitle, Theme.color.fgMuted)
  subtitle:SetJustifyH("LEFT")
  subtitle:SetWordWrap(true)
  subtitle:SetPoint("LEFT", title, "RIGHT", 12, 0)
  subtitle:SetText(GC.L["Saved as you change them"])
  local done = Theme.Button(panel, "primary", "plaque", 13)
  done:SetLabel(GC.L["DONE"])
  done:SetHeight(SC.CONTROL_H)
  if done.FitLabels then done:FitLabels({ GC.L["DONE"] }, 72) else done:SetWidth(72) end
  done:SetPoint("RIGHT", panel, "TOPRIGHT", -14, -LY.HEAD_H / 2)
  done:SetScript("OnClick", function() GC.SettingsUI.Toggle() end)
  panel.done = done
  local drag = CreateFrame("Frame", nil, panel)
  drag:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  drag:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", 0, -LY.HEAD_H)
  drag:EnableMouse(true)
  drag:RegisterForDrag("LeftButton")
  drag:SetScript("OnDragStart", function() if sniperFrame:IsMovable() then sniperFrame:StartMoving() end end)
  drag:SetScript("OnDragStop", function() sniperFrame:StopMovingOrSizing() end)
  done:SetFrameLevel(drag:GetFrameLevel() + 2)
  local headRule = hairline(panel)
  headRule:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -LY.HEAD_H)
  headRule:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, -LY.HEAD_H)

  -- The sections' column, and the rows' scroll right of it (the kit's scroll, as the Sold tab has it; its
  -- bar hidden while everything fits).
  local nav = CreateFrame("Frame", nil, panel)
  nav:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -LY.HEAD_H - 1)
  nav:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, 0)
  nav:SetWidth(LY.NAV_WIDE)
  local navRule = nav:CreateTexture(nil, "ARTWORK")
  do
    local c = Theme.color.border
    navRule:SetColorTexture(c[1], c[2], c[3], (c[4] or 1) * 0.8)
  end
  navRule:SetWidth(1)
  navRule:SetPoint("TOPRIGHT", nav, "TOPRIGHT", 0, 0)
  navRule:SetPoint("BOTTOMRIGHT", nav, "BOTTOMRIGHT", 0, 0)

  local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end
  scroll.scrollBarHideable = true
  if scroll.ScrollBar then scroll.ScrollBar:Hide() end
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(1, 1)
  scroll:SetScrollChild(content)
  panel.scroll, panel.content, panel.nav = scroll, content, nav

  local refreshers = {}
  local sections, byId = {}, {}
  local current -- the section in view
  local layout -- below

  -- Hover: the row's name and the whole of its rule, where that says more than the sentence under it.
  local function hoverTip(widget, nameText, tip)
    widget:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, Theme.TooltipAnchor(self))
      GameTooltip:AddLine(GC.Util.ClientText(nameText))
      GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(tip)), B.tipWhite[1], B.tipWhite[2], B.tipWhite[3], true)
      GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  ---------------------------------------------------------------------------
  -- Sections, groups and rows
  ---------------------------------------------------------------------------

  local function section(id, nameText, icon)
    local s = { id = id, name = nameText, icon = icon, groups = {} }
    s.frame = CreateFrame("Frame", nil, content)
    s.frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    s.frame:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, 0)
    s.frame:SetHeight(1)
    s.frame:Hide()
    sections[#sections + 1] = s
    byId[id] = s
    return s
  end

  local function group(s, titleText)
    local g = { rows = {} }
    g.title = Theme.Semibold(s.frame, 13)
    color(g.title, Theme.color.goldHi)
    g.title:SetText(titleText)
    g.rule = hairline(s.frame)
    s.groups[#s.groups + 1] = g
    return g
  end

  -- A row: its name, its sentence, `control` at the right. `bind` says what it holds: get() (what is in
  -- force), default (what ships), words(v) (a value as the back link says it), set(v) (writes it).
  -- `tip`: the whole rule, on hover. A row with no default has no back link.
  local function row(g, s, nameText, sentence, control, bind, tip)
    local r = { control = control, bind = bind, key = nameText }
    r.name = Theme.Semibold(s.frame, 13)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(true)
    r.name:SetText(nameText)
    color(r.name, Theme.color.fg)
    r.text = Theme.Label(s.frame, 12)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(true)
    if r.text.SetNonSpaceWrap then r.text:SetNonSpaceWrap(true) end
    color(r.text, Theme.color.fgMuted)
    r.text:SetText(sentence or "")
    r.rule = hairline(s.frame, 0.55)
    r.hit = CreateFrame("Frame", nil, s.frame)
    r.hit:EnableMouse(true)
    if r.hit.SetMouseClickEnabled then r.hit:SetMouseClickEnabled(false) end
    if tip then hoverTip(r.hit, nameText, tip) end
    if bind and bind.default ~= nil then
      r.back = SC.BackLink(s.frame, function()
        bind.set(bind.default)
        r.paint()
        SC.changed()
        layout()
      end)
      r.back:Hide()
    end
    -- The back link alone, from what is saved: shown while the value is not the default.
    function r.paintBack()
      if not r.back then return end
      -- Reload now stands where the link would while a skin waits for a reload: never both.
      local changed = bind.words(bind.get()) ~= bind.words(bind.default) and not (r.extra and r.extra:IsShown())
      local was, width = r.back:IsShown(), r.back:GetWidth()
      if changed then r.back:Write(bind.words(bind.default)) end
      r.back:SetShown(changed)
      if r.laidOut and (was ~= changed or (changed and width ~= r.back:GetWidth())) then layout() end
    end
    -- What the row shows of its value: its control's own painter, then the back link.
    function r.paint()
      if r.display then r.display() end
      r.paintBack()
    end
    g.rows[#g.rows + 1] = r
    s.rows = s.rows or {}
    s.rows[#s.rows + 1] = r
    refreshers[#refreshers + 1] = function() r.paint() end
    return r
  end

  -- A number row. `opts`: SC.BindNumber's, and unit ("%", "g", "h", or nil), hint (for an empty box).
  local function numberRow(g, s, nameText, sentence, key, opts, tip)
    local box = SC.NumberBox(s.frame, opts.unit, opts.hint)
    local d = SC.defaults()
    local function stored(v)
      if v == nil then
        if opts.defaultValue then return opts.defaultValue() end
        return d and d[key] or 0
      end
      return v
    end
    local toUI = opts.toUI or function(v) return v end
    local function words(v)
      if opts.format then
        local text = opts.format(v)
        return text ~= "" and text or (opts.hint or "")
      end
      return withUnit(string.format("%.0f", toUI(v)), opts.unit)
    end
    local bind = {
      get = function() local c = cfg() return stored(c and c[key]) end,
      default = stored(d and d[key] or nil),
      words = words,
      set = function(v) local c = cfg() if c then c[key] = v end end,
    }
    -- A key kept out of GC.DEFAULTS goes back to unset, which reads as its built-in value.
    if opts.defaultValue and not (d and d[key] ~= nil) then
      bind.default = opts.defaultValue()
      bind.set = function(v) local c = cfg() if c then c[key] = (v ~= bind.default) and v or nil end end
    end
    local r = row(g, s, nameText, sentence, box, bind, tip)
    r.settingKey = key
    -- The box paints itself after every commit: the link follows.
    local onDisplay = opts.onDisplay
    opts.onDisplay = function(v)
      if onDisplay then onDisplay(v) end
      r.paintBack()
    end
    r.display = SC.BindNumber(box, key, opts)
    return r
  end

  local function onOff(v) return v and GC.L["on"] or GC.L["off"] end

  -- A switch row; `onWhenUnset` for a key not in GC.DEFAULTS.
  local function switchRow(g, s, nameText, sentence, key, onWhenUnset, onChange, tip)
    local box = SC.Switch(s.frame)
    local d = SC.defaults()
    -- Unset reads as GC.DEFAULTS has it, or for a key kept out of them, as `onWhenUnset`.
    local unset = onWhenUnset
    if d and d[key] ~= nil then unset = d[key] end
    local function value(v) if v == nil then return unset and true or false end return v and true or false end
    local bind = {
      get = function() local c = cfg() return value(c and c[key]) end,
      default = value(d and d[key]),
      words = onOff,
      set = function(v) local c = cfg() if c then c[key] = v end if onChange then onChange(v) end end,
    }
    local r = row(g, s, nameText, sentence, box, bind, tip)
    r.settingKey = key
    r.display = SC.BindSwitch(box, key, unset, function(v)
      if onChange then onChange(v) end
      r.paint()
    end)
    return r
  end

  -- A row of choices in one track. `choices`: { { id, words } }; get/set read and write the id.
  local function choicesRow(g, s, nameText, sentence, choices, get, set, default, tip)
    local words = {}
    for _, c in ipairs(choices) do words[c[1]] = c[2] end
    local r
    local track = SC.Choices(s.frame, choices, function(id)
      set(id)
      SC.changed()
      r.paint()
    end)
    r = row(g, s, nameText, sentence, track, { get = get, default = default,
      words = function(id) return words[id] or "" end, set = set }, tip)
    r.display = function() track:Paint(get()) end
    r.fit = function() track:Fit() end
    return r
  end

  -- A menu row: a button with the value in force that opens a radio menu of `entries()` ({ { words, id } }).
  local function menuRow(g, s, nameText, sentence, entries, get, set, words, default, tip, tintOf)
    local btn = SC.MenuButton(s.frame)
    local r = row(g, s, nameText, sentence, btn, default ~= nil and { get = get, default = default, words = words, set = set }
      or nil, tip)
    r.display = function()
      btn:Write(words(get()), tintOf and tintOf(get()) or nil)
    end
    r.fit = function()
      local all = {}
      for _, e in ipairs(entries()) do all[#all + 1] = words(e[2]) end
      btn:Fit(all)
      r.display()
    end
    btn:SetScript("OnClick", function(self)
      local menu = _G.MenuUtil
      if not (menu and menu.CreateRadioContextMenu) then return end
      local list = {}
      for _, e in ipairs(entries()) do list[#list + 1] = { GC.Util.ClientText(e[1]), e[2] } end
      menu.CreateRadioContextMenu(self,
        function(id) return get() == id end,
        function(id)
          set(id)
          r.paint()
        end,
        unpack(list))
    end)
    return r
  end

  -- A row whose control does one thing (Put it back, Forget kept items).
  local function actionRow(g, s, nameText, sentence, words, onClick, tip)
    local btn = SC.MenuButton(s.frame, true)
    btn:Write(words)
    btn:SetScript("OnClick", onClick)
    local r = row(g, s, nameText, sentence, btn, nil, tip)
    r.fit = function() btn:Fit({ words }) btn:Write(words) end
    return r
  end

  local forever = SC.IsForever()
  local d = SC.defaults() or {}

  -- The Sell tab prices by a changed setting at once, where it is built.
  local function repriceSell()
    if GC.SellView and GC.SellView.attached and GC.SellView.attached() and GC.SellCompose
        and GC.SellCompose.Positions then
      GC.SellCompose.Positions()
      GC.SellView.render()
    end
  end

  ---------------------------------------------------------------------------
  -- Deals
  ---------------------------------------------------------------------------
  do
    local s = section("deals", GC.L["Deals"], "deals")
    local g = group(s, GC.L["Show a deal only if"])
    if forever then
      -- WoW: Forever's own minimums, one a DEALS board, typed as the game says money: never retail's
      -- minimumProfitCopper, and kept out of GC.DEFAULTS (unset is the built-in 20c).
      for _, board in ipairs({ "items", "commodities" }) do
        local key = GC.ForeverDeals.MINIMUM_KEYS[board]
        local isItems = board == "items"
        numberRow(g, s, isItems and GC.L["One item earns at least"] or GC.L["A whole stack earns at least"],
          isItems and GC.L["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."]
            or GC.L["Herbs, ore, cloth, potions and other goods."],
          key, { min = 0, max = 999999, format = GC.Util.PlainMoney, parse = SC.TypedMoney,
            defaultValue = function() return GC.ForeverDeals.C.MIN_PROFIT_COPPER end },
          isItems and (GC.L["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."]):format(GC.L["ITEMS"])
            or (GC.L["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."]):format(GC.L["COMMODITIES"]))
      end
    else
      numberRow(g, s, GC.L["It earns at least"], GC.L["In gold, after the auction house takes its cut."],
        "minimumProfitCopper", { min = 1, max = 100000, unit = "g",
          toUI = function(v) return v / 10000 end, toStorage = function(v) return v * 10000 end },
        GC.L["Skip a buy unless it clears at least this much after the AH cut."])
      -- 10% is Core/SniperDecision.lua's own floor for it.
      numberRow(g, s, GC.L["Its profit is at least"], GC.L["Of what you pay for it."], "minimumRoi",
        { min = 10, max = 200, unit = "%", toUI = function(v) return v * 100 end, toStorage = function(v) return v / 100 end },
        GC.L["Skip a buy unless the profit is at least this share of what you pay."])
    end
    numberRow(g, s, GC.L["It is cheaper than usual by"], GC.L["0 shows every deal, however small the discount."],
      "minDiscountPct", { min = 0, max = 99, unit = "%" },
      GC.L["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."])
    do
      -- The lowest quality DEALS finds under the market (GC.DealMath.QualityAdmits), its name in its colour.
      local NAMES = { [0] = GC.L["Poor"], GC.L["Common"], GC.L["Uncommon"], GC.L["Rare"], GC.L["Epic"] }
      local max = GC.DealMath and GC.DealMath.QUALITY_MAX or 4
      local function get()
        local c = cfg()
        local v = c and c.lowestQuality
        if type(v) ~= "number" or v ~= math.floor(v) or v < 0 or v > max then v = d.lowestQuality or 1 end
        return v
      end
      local function qualityColor(q)
        local c = Theme.QualityColor and Theme.QualityColor(q, true)
        return c and c.r and { c.r, c.g, c.b } or nil
      end
      local r = menuRow(g, s, GC.L["Its quality is at least"], GC.L["Worse items still show when a vendor pays more than they cost."],
        function()
          local options = {}
          for q = 0, max do
            local c = Theme.QualityColor and Theme.QualityColor(q, true)
            options[#options + 1] = { c and c.WrapTextInColorCode and c:WrapTextInColorCode(NAMES[q]) or NAMES[q], q }
          end
          return options
        end,
        get, function(q) local c = cfg() if c then c.lowestQuality = q SC.changed() end end,
        function(q) return NAMES[q] or tostring(q) end, d.lowestQuality or 1,
        GC.L["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."],
        qualityColor)
      r.settingKey = "lowestQuality"
    end

    g = group(s, GC.L["In one buy, take at most"])
    -- The wallet share says what it comes to with the gold on the character, and past
    -- GC.SniperDecision.RISKY_CAPITAL_SHARE, in amber, what that risks.
    local share
    share = numberRow(g, s, GC.L["Part of your gold"], "", "maxCapitalShare", {
      min = 1, max = GC.SniperDecision.MAX_CAPITAL_SHARE * 100, unit = "%",
      toUI = function(v) return v * 100 end, toStorage = function(v) return v / 100 end,
      onDisplay = function(v)
        if not share then return end
        local risky = type(v) == "number" and v > GC.SniperDecision.RISKY_CAPITAL_SHARE + 1e-9
        local text
        if risky then
          text = GC.L["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."]
            :format(math.floor(v * 100 + 0.5))
          color(share.text, Theme.color.amber)
        else
          color(share.text, Theme.color.fgMuted)
          local gold = GetMoney and GetMoney() or 0
          if gold > 0 and type(v) == "number" then
            text = GC.L["With %s on you, one buy costs up to %s."]:format(GC.Util.PlainMoney(gold),
              GC.Util.PlainMoney(math.floor(gold * v)))
          else
            text = GC.L["Of the gold on you."]
          end
        end
        share.risky = risky
        if share.text:GetText() ~= text then
          share.text:SetText(text)
          if share.laidOut then layout() end
        end
      end,
    }, GC.L["Never spend more than this share of your gold on one purchase."] .. (forever and (" "
      .. GC.L["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."]) or ""))
    share.display()
    numberRow(g, s, GC.L["Gold"], GC.L["Leave it empty for no limit."], "maxBuyCopper", {
      min = 0, max = 1000000, unit = "g", hint = GC.L["no limit"], empty = 0,
      toUI = function(v) return v / 10000 end, toStorage = function(v) return v * 10000 end,
      format = function(v) return (v or 0) > 0 and string.format("%.0f", v / 10000) or "" end,
    }, GC.L["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."])
    numberRow(g, s, GC.L["Units"], GC.L["For goods sold in stacks. GoldCap buys fewer when they sell slowly."], "maxQuantity",
      { min = 1, max = GC.SniperDecision.MAX_QUANTITY_CEILING or 200 },
      GC.L["The most units one purchase may take. How fast the item sells can still make it fewer."])

    -- Retail's checks on the data a deal stands on: WoW: Forever has no 24-hour trend for any of them.
    if not forever then
      g = group(s, GC.L["Risk checks"])
      numberRow(g, s, GC.L["Skip it if the price fell by more than"], GC.L["In the last 24 hours. A falling price may keep falling."],
        "dumpTrendPct", { min = 1, max = 99, unit = "%" },
        GC.L["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."])
      numberRow(g, s, GC.L["Treat a rise as a spike above"], GC.L["In 24 hours. The price to sell at is then lowered."],
        "spikeTrendPct", { min = 1, max = 500, unit = "%" },
        GC.L["Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down."])
      numberRow(g, s, GC.L["Hours a wall may take to sell"], GC.L["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."],
        "wallAbsorbHours", { min = 0, max = 6, unit = hoursUnit() },
        GC.L["How many hours of normal sales a wall under your exit may hold before the deal is refused."])
    end
  end

  ---------------------------------------------------------------------------
  -- Buying
  ---------------------------------------------------------------------------
  do
    local s = section("buying", GC.L["Purchases"], "buy")
    local g = group(s, GC.L["On the DEALS list"])
    if forever then
      switchRow(g, s, GC.L["BUY buys in one click"], GC.L["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."],
        "oneClickBuy", true, nil,
        GC.L["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."])
      -- Turned off, the wheel over the buy window goes with the button.
      switchRow(g, s, GC.L["Buy with the mouse wheel"],
        GC.L["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."],
        "wheelBuy", true, function(on)
          local settings = cfg()
          if settings and not on then settings.wheelStep = false end
        end)
    else
      switchRow(g, s, GC.L["Buy with the mouse wheel"],
        GC.L["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."], "wheelStep", false, nil,
        GC.L["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."])
      switchRow(g, s, GC.L["Stop at your own price"],
        GC.L["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."], "capStopAndOpen")
    end
    g = group(s, GC.L["On the BUY tab"])
    numberRow(g, s, GC.L["Highest price to pay"], GC.L["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."],
      "buyCapPct", { min = 100, max = 300, unit = "%" },
      GC.L["The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest."])
  end

  ---------------------------------------------------------------------------
  -- Selling
  ---------------------------------------------------------------------------
  do
    local s = section("selling", GC.L["Posting"], "sell")
    local g = group(s, GC.L["When you post"])
    local hours = SC.DurationHours()
    local durations = {}
    for i, h in ipairs(hours) do durations[i] = { i, GC.L["%d h"]:format(h) } end
    choicesRow(g, s, GC.L["How long"], GC.L["For items that have no time of their own."], durations, SC.DurationIndex,
      function(i) local c = cfg() if c then c.postDuration = i end end, d.postDuration or 2)
    -- What every item opens at: GoldCap's own price, the cheapest, just under it, or the market (the item
    -- panel's chips, never COST). A group's floor and GoldCap's own still hold (Core/SellPositions.lua).
    choicesRow(g, s, GC.L["Starting price"], GC.L["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."],
      { { "goldcap", "GoldCap" }, { "match", GC.L["Match"] }, { "under", GC.L["Undercut"] }, { "market", GC.L["Market"] } },
      function() return GC.Sell and GC.Sell.DefaultPrice and GC.Sell.DefaultPrice() or "goldcap" end,
      function(id)
        local c = cfg()
        if c then c.defaultPrice = id ~= "goldcap" and id or nil end
        repriceSell()
      end, "goldcap",
      GC.L["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."])
    if forever then
      switchRow(g, s, GC.L["Post slow sellers for 24 h"],
        GC.L["What sells less than once per post or came back twice, and gear “of the Bear” and the like."],
        "foreverSlowSellers24h", true, nil,
        GC.L["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."]
          .. " " .. GC.L["Weapons and armor with a suffix, as in \"of the Bear\", always do."])
      switchRow(g, s, GC.L["Lower the price of gear that keeps coming back"],
        GC.L["Never under what you paid for it. Needs the GoldCap Companion."], "foreverLowerReturned", true, repriceSell,
        GC.L["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."])
    end
    switchRow(g, s, GC.L["Post with the mouse wheel"],
      GC.L["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."],
      "wheelPost", true, function()
        if GC.SellView and GC.SellView.attached and GC.SellView.attached() then GC.SellView.paintQueue() end
      end, GC.L["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."])
    if not forever then
      -- Not in GC.DEFAULTS: unset is 0 in code (Core/CancelQueue.lua).
      numberRow(g, s, GC.L["Cancel when undercut by more than"],
        GC.L["At 0 any undercut counts. Lots far below their value are always queued."], "cancelUndercutPct",
        { min = 0, max = 20, unit = "%", defaultValue = function() return 0 end })
      switchRow(g, s, GC.L["Post above the cheapest"],
        GC.L["One step above the cheapest, when the auction house says it sells just as fast."], "overcut")
    end
    g = group(s, GC.L["The list on SELL"])
    choicesRow(g, s, GC.L["Each item takes"], GC.L["One line shows twice as many items. Two lines put the details under the name."],
      { { "dense", GC.L["One line"] }, { "two", GC.L["Two lines"] } },
      function() local c = cfg() return c and c.sellRows == "two" and "two" or "dense" end,
      function(id)
        local c = cfg()
        if c then c.sellRows = id end
        if GC.Sell and GC.Sell.ApplyRowLook then GC.Sell.ApplyRowLook() end
      end, "dense", GC.L["In a narrow window it is always two lines."])
  end

  ---------------------------------------------------------------------------
  -- Start and sound
  ---------------------------------------------------------------------------
  do
    local s = section("start", GC.L["Start and sound"], "clock")
    local g = group(s, GC.L["When you open the auction house"])
    switchRow(g, s, GC.L["Open GoldCap too"],
      GC.L["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."], "autoOpen", true)
    -- Only the next visit: a session already running is left as it is.
    switchRow(g, s, GC.L["Start looking for deals"], GC.L["Turns AUTO on for you."], "auto", false)
    g = group(s, GC.L["When a deal is found"])
    switchRow(g, s, GC.L["Play a sound"], GC.L["So you can look away while AUTO works."], "sound", true)
    local DS = GC.DealSound
    if DS then
      menuRow(g, s, GC.L["Which sound"], GC.L["Pick one to hear it."],
        function()
          local options = {}
          for _, choice in ipairs(DS.CHOICES) do options[#options + 1] = { DS.Name(choice.id), choice.id } end
          return options
        end,
        function() return DS.Chosen(cfg()) end,
        function(id)
          local c = cfg()
          if c then c.dealSound = id end
          DS.Play(c, id)
        end, DS.Name, DS.DEFAULT)
    end
    switchRow(g, s, GC.L["Play it even when sound effects are off"], GC.L["It then follows the game's master volume."],
      "soundMaster", true)
  end

  ---------------------------------------------------------------------------
  -- Tooltips and Loot and farm: WoW: Forever's
  ---------------------------------------------------------------------------
  if forever then
    local s = section("tips", GC.L["Tooltips"], "info")
    local g = group(s, GC.L["Show under an item"])
    switchRow(g, s, GC.L["What it sold for this week"],
      GC.L["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."], "tipSales", true)
    switchRow(g, s, GC.L["What disenchanting it is worth"], GC.L["On average, at today's prices."], "tipDisenchant", true)
    switchRow(g, s, GC.L["What disenchanting it gives"], GC.L["Each material with its price and its chance."], "tipDisenchantMats", true)
    switchRow(g, s, GC.L["Whether it is better than what you wear"], GC.L["By the stats that matter for you on the HERO tab."],
      "tipUpgrade", true)
  end

  if forever and GC.ForeverFarm then
    local FARM = GC.ForeverFarm
    local s = section("loot", GC.L["Loot and farm"], "bag")
    local g = group(s, GC.L["When you loot something valuable"])
    switchRow(g, s, GC.L["Show a card"], GC.L["It pops up with the price and plays your deal sound. Click it to close it."],
      "lootCard", true)
    numberRow(g, s, GC.L["From this price"], GC.L["For one item. Rare and better items always show."], "lootCardMin",
      { min = 0, max = 99999999, format = GC.Util.PlainMoney, parse = SC.TypedMoney,
        defaultValue = function() return FARM.C.CARD_MIN end },
      GC.L["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."])
    g = group(s, GC.L["While you farm"])
    if GC.FarmMini then
      switchRow(g, s, GC.L["Small window with your gold an hour"], GC.L["Drag it anywhere on the screen."], "farmMini", false,
        function(on) GC.FarmMini.SetOn(on) end,
        GC.L["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."])
    end
    choicesRow(g, s, GC.L["Count what you loot at"], GC.L["Best takes the vendor or the auction house, whichever pays more."],
      { { "best", GC.L["Best"] }, { "vendor", GC.L["Vendor"] }, { "ah", GC.L["Auction"] } },
      function() return FARM.Basis(cfg()) end,
      function(id)
        local c = cfg()
        if c then c.farmBasis = id ~= "best" and id or nil end
        if GC.Sold and GC.Sold.RefreshIfShown then GC.Sold.RefreshIfShown() end
      end, "best",
      GC.L["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."])
    -- Kept with the Forever save (forever.farmShare), not in settings.sniper.
    if GC.FarmClient then
      local r
      local box = SC.Switch(s.frame)
      r = row(g, s, GC.L["Share farm sessions"], GC.L["Helps Where to farm on goldcap.gg. Your character's name is never sent."], box,
        -- Undecided (nil) is off until GoldCap has said what it shares, then on (Services/FarmClient_Camelot.lua): only a
        -- player who turned it off has a default to go back to.
        { get = function() return GC.FarmClient.Share() ~= false end, default = true, words = onOff,
          set = function(v) GC.FarmClient.SetShare(v) end }, FARM.ShareText())
      r.display = function()
        box.checkButton:SetChecked(GC.FarmClient.Share() == true)
        box:Paint()
      end
      box.checkButton:SetScript("OnClick", function(self)
        GC.FarmClient.SetShare(self:GetChecked() and true or false)
        r.paint()
      end)
    end
  end

  ---------------------------------------------------------------------------
  -- Window
  ---------------------------------------------------------------------------
  do
    local s = section("window", GC.L["Window"], "pencil")
    local g = group(s, GC.L["How GoldCap looks"])
    -- The text size, typed: Theme.SetScale saves it (settings.sniper.fontScale) and re-fonts what is built.
    do
      local box = SC.NumberBox(s.frame, "%")
      local r = row(g, s, GC.L["Text size"], GC.L["From 90 to 130."], box, {
        get = function() return Theme.Scale() end, default = 1,
        words = function(v) return withUnit(string.format("%.0f", v * 100), "%") end,
        set = function(v) Theme.SetScale(v) end })
      r.settingKey = "fontScale"
      local eb = box.editBox
      r.display = function() eb:SetText(string.format("%.0f", Theme.Scale() * 100)) end
      eb:SetScript("OnEscapePressed", function(self) r.display() self:ClearFocus() end)
      eb:SetScript("OnEditFocusLost", function(self)
        box:SetFocusTint(false)
        local v = tonumber(self:GetText() or "")
        if v then
          Theme.SetScale(math.max(90, math.min(130, math.floor(v + 0.5))) / 100)
        end
        r.paint()
      end)
    end
    -- The skin is applied as GoldCap loads: a pick waits for a reload, and the row says so with a button.
    local Skins = GC.Kit and GC.Kit.Skins
    if Skins then
      local NAMES = { goldcap = "GoldCap", forever = "Forever", pixel = "Pixel", parchment = "Parchment", horde = "Horde",
        alliance = "Alliance", midnight = "Midnight", classic = "Classic", leather = "Leather" }
      local SWATCH = "|TInterface\\Buttons\\WHITE8X8:12:12:0:0:8:8:0:8:0:8:%d:%d:%d|t"
      local function skinName(id) return NAMES[id] or NAMES.goldcap end
      local function stored()
        local id = cfg() and cfg().skin
        if Skins.defs[id] then return id end
        return "goldcap"
      end
      -- A swatch in the skin's window colour and one in its gold, before the name: a name is a name in every
      -- language.
      local function entryWords(id)
        local c = Skins.defs[id].color
        local function swatch(x)
          return SWATCH:format(math.floor(x[1] * 255 + 0.5), math.floor(x[2] * 255 + 0.5), math.floor(x[3] * 255 + 0.5))
        end
        return swatch(c.windowTop) .. swatch(c.gold) .. " " .. skinName(id)
      end
      local reload = Theme.Button(s.frame, "primary", "plaque")
      reload:SetHeight(SC.CONTROL_H)
      reload:SetLabel(GC.L["Reload now"])
      if reload.FitLabels then reload:FitLabels({ GC.L["Reload now"] }, 96) end
      reload:SetScript("OnClick", function() ReloadUI() end)
      reload:Hide()
      local r = menuRow(g, s, GC.L["Skin"], GC.L["Nine to choose from. Changes after a reload."],
        function()
          local options = {}
          for _, id in ipairs(Skins.ORDER) do options[#options + 1] = { entryWords(id), id } end
          return options
        end,
        stored, function(id) local c = cfg() if c then c.skin = id end end, skinName, "goldcap")
      r.settingKey = "skin"
      -- While the pick is not the skin this session runs, Reload now stands where the back link would.
      r.extra = reload
      local display = r.display
      r.display = function()
        display()
        local waiting = stored() ~= Skins.Current().id
        if reload:IsShown() ~= waiting then
          reload:SetShown(waiting)
          if r.laidOut then layout() end
        end
      end
    end
    -- Language: Ukrainian cannot be told from the client (there is no Ukrainian WoW), so it is picked here.
    do
      local function stored() return (GC.db and GC.db.settings and GC.db.settings.locale) or "auto" end
      local function words(code)
        if code == "auto" then return GC.L["Game language"] end
        return GC.LocaleChoiceLabel(code)
      end
      local r = menuRow(g, s, GC.L["Language"], GC.L["The same as the game, or one of your own."],
        function()
          local options = {}
          for _, choice in ipairs(GC.LOCALE_CHOICES) do options[#options + 1] = { words(choice.code), choice.code } end
          return options
        end,
        stored,
        function(code)
          if not (GC.db and GC.db.settings) then return end
          GC.db.settings.locale = code
          GC.ApplyLocale()
          -- What is built keeps the language it was built in until a reload: said, not pretended.
          if GC.Print then
            GC.Print(GC.L["Language changed. Type /reload to apply it everywhere."])
            if GC.Theme and GC.Theme.LocaleIsDrawable and not GC.Theme.LocaleIsDrawable(code) then
              GC.Print(GC.L["your game client has no font for this language, so the text will show as empty boxes"])
            end
          end
        end, words, "auto")
      r.settingKey = "locale"
    end
    actionRow(g, s, GC.L["Size and place of the window"], GC.L["Puts it back in the middle, at its first size."],
      GC.L["Put it back"], SC.ResetWindow)

    g = group(s, GC.L["Beside the game's own windows"])
    switchRow(g, s, GC.L["Panel at professions"], GC.L["What is worth crafting, and your craft queue."], "craftWindow", true,
      function() if GC.CraftPanel then GC.CraftPanel.ApplySwitch() end end)
    if forever then
      switchRow(g, s, GC.L["Note at vendors"], GC.L["How many items in your bags fetch more on the auction house."],
        "vendorNote", true, function() if GC.MerchantNote then GC.MerchantNote.Refresh() end end)
    else
      -- Retail's Sell to vendor card (UI/VendorSellCard.lua), and the items the player keeps out of it.
      switchRow(g, s, GC.L["Sell to vendor card"],
        GC.L["At a vendor: the items a vendor pays as much for as the auction house would."], "vendorWorth", nil, nil,
        GC.L["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."])
      local forget
      forget = actionRow(g, s, GC.L["Items you chose to keep"], GC.L["The Sell to vendor card leaves them out."],
        GC.L["Forget kept items"], function()
          if GC.db then GC.db.vendorKeep = {} end
          forget.paint()
          if GC.VendorSellCard and GC.VendorSellCard.Refresh then GC.VendorSellCard.Refresh() end
        end)
      forget.display = function()
        if next(GC.db and GC.db.vendorKeep or {}) ~= nil then forget.control:Enable() else forget.control:Disable() end
      end
    end
  end

  ---------------------------------------------------------------------------
  -- The sections' column
  ---------------------------------------------------------------------------

  local navButtons = {}
  local function paintNav()
    for _, b in ipairs(navButtons) do
      local on = b.section == current
      b.bg:SetShown(on)
      color(b.text, on and Theme.color.goldHi or Theme.color.fgMuted)
      Theme.SetIcon(b.icon, b.section.icon, on and Theme.color.goldHi or Theme.color.fgMuted)
    end
  end

  local function show(s)
    if not s then return end
    for _, other in ipairs(sections) do other.frame:SetShown(other == s) end
    current = s
    GC.SettingsUI._section = s.id
    paintNav()
    if scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
    layout()
  end

  for i, s in ipairs(sections) do
    local b = CreateFrame("Button", nil, nav)
    b:RegisterForClicks("LeftButtonUp")
    b:EnableMouse(true)
    b:SetHeight(LY.ITEM_H) -- placed by layout(), a name in two lines making it taller
    b.bg = Theme.ShapeTexture(b, "BACKGROUND", "control", Theme.color.gold)
    b.bg:SetAllPoints()
    b.bg:SetVertexColor(Theme.color.gold[1], Theme.color.gold[2], Theme.color.gold[3], 0.13)
    b.wash = Theme.ShapeTexture(b, "HIGHLIGHT", "control", GC.Kit.Tokens.color.hoverWash)
    b.wash:SetAllPoints()
    b.wash:SetBlendMode("ADD")
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(16, 16)
    b.icon:SetPoint("LEFT", b, "LEFT", 10, 0)
    b.text = Theme.Semibold(b, 13)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(true)
    b.text:SetText(s.name)
    b.section = s
    b:SetScript("OnClick", function() show(s) end)
    navButtons[i] = b
  end
  panel.navButtons = navButtons

  ---------------------------------------------------------------------------
  -- Layout
  ---------------------------------------------------------------------------

  -- Everything in its place from the window's width: the sections' column, wide with icons or narrow
  -- without, a name that does not fit on one line taking two; the rows at most LY.MAX_W wide, each as tall
  -- as its name and sentence need, never under LY.ROW_MIN. A row's control stands at the right, in the
  -- middle of it, its back link (or Reload now) left of it; where that leaves the name too little room the
  -- link goes under the sentence, and where the control alone does, the control too. No word is ever cut.
  local laying = false
  layout = function()
    if laying or not current then return end
    laying = true
    local scale = Theme.Scale()
    local panelW = panel:GetWidth() or 0
    local window = panelW + Theme.RAIL_W
    local wide = window >= LY.WIDE_AT
    local navW = wide and LY.NAV_WIDE or LY.NAV_NARROW
    nav:SetWidth(navW)
    local navY = 12
    for _, b in ipairs(navButtons) do
      b.icon:SetShown(wide)
      local left = wide and 10 + 16 + 9 or 10
      b.text:ClearAllPoints()
      b.text:SetPoint("LEFT", b, "LEFT", left, 0)
      b.text:SetWidth(navW - 16 - left - 6)
      local h = math.max(LY.ITEM_H, heightOf(b.text) + 14)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", nav, "TOPLEFT", 8, -navY)
      b:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -8, -navY)
      b:SetHeight(h)
      navY = navY + h + 2
    end
    -- The header's second line takes what the title and DONE leave, in two lines if it must.
    subtitle:SetWidth(math.max(60, panelW - 20 - math.ceil(title:GetUnboundedStringWidth() or 0) - 12
      - (done:GetWidth() or 0) - 14 - 12))
    local pad = wide and LY.PAD_WIDE or LY.PAD_NARROW
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", navW + pad, -LY.HEAD_H - 1)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -LY.SCROLL_GUTTER, 0)
    local room = panelW - navW - pad - math.max(pad, LY.SCROLL_GUTTER)
    local width = math.max(1, math.floor(math.min(LY.MAX_W, room)))
    content:SetWidth(width)
    local minName = math.floor(LY.MIN_NAME * scale)
    local f = current.frame
    local y = 4
    for _, g in ipairs(current.groups) do
      g.title:ClearAllPoints()
      g.title:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(y + LY.GROUP_TOP))
      g.title:SetWidth(width)
      y = y + LY.GROUP_TOP + heightOf(g.title) + LY.GROUP_BOTTOM
      g.rule:ClearAllPoints()
      g.rule:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
      g.rule:SetWidth(width)
      for _, r in ipairs(g.rows) do
        if r.fit then r.fit() end
        local controlW, controlH = r.control:GetWidth() or 0, r.control:GetHeight() or SC.CONTROL_H
        local side = r.extra and r.extra:IsShown() and r.extra or (r.back and r.back:IsShown() and r.back) or nil
        local sideW, sideH = side and (side:GetWidth() or 0) or 0, side and (side:GetHeight() or 0) or 0
        local stacked = controlW + LY.GAP + minName > width
        local sideUnder = side and (stacked and controlW + LY.BACK_GAP + sideW > width
          or not stacked and controlW + LY.BACK_GAP + sideW + LY.GAP + minName > width)
        local textW = stacked and width or width - controlW - LY.GAP
          - ((side and not sideUnder) and sideW + LY.BACK_GAP or 0)
        r.name:SetWidth(textW)
        r.text:SetWidth(textW)
        local nameH = heightOf(r.name)
        local textH = (r.text:GetText() or "") ~= "" and heightOf(r.text) or 0
        -- What stands under the sentence: the control on a narrow row, the link where it has no room beside.
        local under = 0
        if stacked then under = under + LY.UNDER_GAP + controlH end
        if sideUnder then under = under + LY.UNDER_GAP + sideH end
        local block = nameH + textH + under
        local h = math.max(LY.ROW_MIN, LY.ROW_PAD + block + LY.ROW_PAD)
        local top = y + math.floor((h - block) / 2)
        r.name:ClearAllPoints()
        r.name:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -top)
        r.text:ClearAllPoints()
        r.text:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, 0)
        r.hit:ClearAllPoints()
        r.hit:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
        r.hit:SetSize(textW, h)
        local below = top + nameH + textH
        r.control:ClearAllPoints()
        if stacked then
          r.control:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(below + LY.UNDER_GAP))
          below = below + LY.UNDER_GAP + controlH
        else
          r.control:SetPoint("RIGHT", f, "TOPLEFT", width, -(y + h / 2))
        end
        if side then
          side:ClearAllPoints()
          if sideUnder then
            side:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(below + LY.UNDER_GAP))
          elseif stacked then
            side:SetPoint("LEFT", r.control, "RIGHT", LY.BACK_GAP, 0)
          else
            side:SetPoint("RIGHT", r.control, "LEFT", -LY.BACK_GAP, 0)
          end
        end
        y = y + h
        r.rule:ClearAllPoints()
        r.rule:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -y)
        r.rule:SetWidth(width)
        r.stacked, r.sideUnder = stacked, sideUnder and true or false
        r.laidOut = true
      end
    end
    f:SetHeight(y + 24)
    content:SetHeight(y + 24)
    laying = false
  end
  panel.layout = function() layout() end

  panel:HookScript("OnSizeChanged", function() layout() end)
  Theme.OnRescale(function() layout() end)

  -- Every row painted from what is saved each time the sheet shows: AUTO's own button writes sniper.auto,
  -- the gold on the character moves, and so on.
  panel:SetScript("OnShow", function()
    raiseLevel()
    for _, refresh in ipairs(refreshers) do refresh() end
    show(byId[GC.SettingsUI._section or ""] or current or sections[1])
  end)

  -- SETTINGS is the rail's tab lit while the sheet is up, and the others go dark and stay clickable (a
  -- click on one closes the sheet: UI/SniperFrame.lua's rail). Every way the sheet closes ends in
  -- panel:Hide(), so this one pair covers them all. SELL's first row, in the window's title strip over the
  -- sheet, goes while it is up.
  local function strip() if GC.SellUI and GC.SellUI.Toolbar then GC.SellUI.Toolbar.PaintStrip() end end
  panel:HookScript("OnShow", strip)
  local rail = sniperFrame.rail
  local gear = rail and rail.gear
  if gear and gear.SetActive then
    panel:HookScript("OnShow", function()
      gear:SetActive(true)
      gear:Enable()
      for _, b in pairs(rail.buttons or {}) do b:SetActive(false) end
    end)
    panel:SetScript("OnHide", function()
      gear:SetActive(false)
      if GC.Sniper and GC.Sniper.RefreshRailActive then GC.Sniper.RefreshRailActive() end
    end)
  end
  panel:HookScript("OnHide", strip)

  panel.Show_ = show
  panel.byId, panel.sections = byId, sections
  current = byId[GC.SettingsUI._section or ""] or sections[1]
  -- A frame is shown when made: hidden here, so the first Toggle opens it.
  panel:Hide()
  return panel
end

local panel

function GC.SettingsUI.Toggle()
  local sniperFrame = _G.GoldCapSniperFrame
  if not sniperFrame then return end -- nothing to lie over before the window exists
  panel = panel or build(sniperFrame)
  if panel:IsShown() then
    panel:Hide()
  else
    panel:Show()
  end
end

-- Opens the sheet at a section ("deals", "buying", "selling", "start", "tips", "loot", "window"): FARM's
-- button opens it at Loot and farm.
function GC.SettingsUI.Open(sectionId)
  GC.SettingsUI._section = sectionId
  if panel and panel:IsShown() then
    panel.Show_(panel.byId[sectionId])
    return
  end
  GC.SettingsUI.Toggle()
end

-- A rail click dismisses the sheet first. Never opens it.
function GC.SettingsUI.Hide()
  if panel and panel:IsShown() then panel:Hide() end
end

-- Whether the sheet is up: it lies over every deal row, so UI/SniperFrame.lua asks before it rings or opens
-- one under it.
function GC.SettingsUI.IsShown()
  return (panel and panel:IsShown()) and true or false
end

-- Docking moves the window's strata, and the engine every child's level with it: the sheet takes its own
-- again (GC.Sniper.SetDocked, both ways).
function GC.SettingsUI.Raise()
  if panel and panel.raiseLevel then panel.raiseLevel() end
end

-- The sheet, once built, for the specs and the drawings.
function GC.SettingsUI._Panel() return panel end
