require("spec.spec_helper")

-- The Deals column headings (ITEM / TIER / DISC / UNIT / PRICE / PROFIT / TREND) were not
-- drawn at all in-game: the hairline under them was there, the cells were still live -- a
-- hover over DISC raised its tooltip -- and the labels themselves were blank space. Reported
-- 2026-08-28 with a screenshot of the band between the toolbar and the first deal row.
--
-- Every OTHER single-line cell in the kit is built with word wrap off and a one-line cap:
-- the deals ROW cells (buildRowCell), the Sold headings (UI/SoldFrame.lua) and the Sell
-- headings (UI/Sell/List.lua). The Deals headings were the one place that left the default
-- on -- and they are also the one place whose FontString is SetAllPoints() onto a cell that
-- is only CH.HEADER (16px) tall, so a wrapped line that does not fit that height is simply
-- not drawn rather than clipped.
--
-- What this spec can prove is the shape, not the pixels: busted has no font engine, so it
-- guards that every heading is built the way every other single-line cell in the addon is,
-- which is what went missing. The rendering itself is the in-game pass.
describe("Sniper deals column headings", function()
  local function stubFrame()
    local f
    f = {
      RegisterEvent = function() end,
      UnregisterEvent = function() end,
      -- Records every handler by name (fix wave addition) so a spec can fire the real
      -- OnSizeChanged closure createFrame installs on `f`, the same "scripts" idiom
      -- spec/sell_widget_behavior_spec.lua's stub already uses.
      scripts = {},
      SetScript = function(self, name, fn) self.scripts = self.scripts or {}; self.scripts[name] = fn end,
      SetSize = function() end,
      SetPoint = function() end,
      SetMovable = function() end,
      EnableMouse = function() end,
      RegisterForDrag = function() end,
      Show = function() end,
      Hide = function() end,
      IsShown = function() return false end,
      SetText = function(self, text) self.text = text end,
      SetTexture = function() end,
      SetTexCoord = function() end,
      SetDesaturated = function() end,
      SetGradient = function() end,
      SetTextColor = function() end,
      SetJustifyH = function() end,
      -- Check panel v3: the hero caption and the reconciliation note are fixed-height
      -- wrapped blocks, so they top-align their text rather than centring it in the slot.
      SetJustifyV = function() end,
      SetWidth = function() end,
      SetScrollChild = function() end,
      StartMoving = function() end,
      StopMovingOrSizing = function() end,
      CreateFontString = function() return stubFrame() end,
      CreateTexture = function() return stubFrame() end,
      TitleText = { SetText = function() end },
      EnableMouseWheel = function() end,
      SetVerticalScroll = function() end,
      GetVerticalScroll = function() return 0 end,
      GetVerticalScrollRange = function() return 0 end,
      SetWordWrap = function(self, on) self.wordWrap = on end,
      SetMaxLines = function(self, lines) self.maxLines = lines end,
      SetSpacing = function() end,
      Enable = function() end,
      Disable = function() end,
      GetFontString = function() return nil end,
      SetResizable = function() end,
      SetResizeBounds = function() end,
      StartSizing = function() end,
      ClearAllPoints = function() end,
      GetPoint = function() return nil end,
      GetHeight = function() return 0 end,
      GetFrameLevel = function() return 1 end,
      SetFrameLevel = function() end,
      SetColorTexture = function() end,
      SetBlendMode = function() end,
      SetTextureSliceMargins = function() end,
      SetVertexColor = function() end,
      SetAllPoints = function() end,
      SetHeight = function() end,
      SetFont = function() end,
      GetFont = function() return "Fonts\\FRIZQT__.TTF", 12, "" end,
      RegisterForClicks = function() end,
      SetPushedTexture = function() end,
      SetNormalTexture = function() end,
      SetDisabledTexture = function() end,
      SetFrameStrata = function() end,
      -- The window declares its own layering (SniperFrame's createFrame/SetDocked):
      -- HIGH + toplevel while floating, the host's strata while docked.
      SetToplevel = function() end,
      GetFrameStrata = function() return "MEDIUM" end,
      GetWidth = function() return 0 end,
      GetStringWidth = function(self) return #(self.text or "") * 6 end,
      HookScript = function() end,
      IsEnabled = function() return true end,
      SetAlpha = function() end,
      CreateAnimationGroup = function()
        return {
          CreateAnimation = function()
            return {
              SetFromAlpha = function() end,
              SetToAlpha = function() end,
              SetDuration = function() end,
              SetSmoothing = function() end,
              SetOrder = function() end,
              SetTarget = function() end,
            }
          end,
          SetLooping = function() end,
          SetScript = function() end,
          Play = function() end,
          Stop = function() end,
          IsPlaying = function() return false end,
        }
      end,
      EnableKeyboard = function() end,
      SetPropagateKeyboardInput = function() end,
      SetAutoFocus = function() end,
      SetNumeric = function() end,
      SetMaxLetters = function() end,
      GetText = function() return "" end,
      ClearFocus = function() end,
      SetChecked = function() end,
      GetChecked = function() return false end,
      SetCheckedTexture = function() end,
      SetOrientation = function() end,
      SetMinMaxValues = function() end,
      SetValueStep = function() end,
      SetObeyStepOnDrag = function() end,
      SetThumbTexture = function() end,
      SetValue = function() end,
      GetValue = function() return 0 end,
    }
    return f
  end

  local function buildFrame(prepare)
    _G.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
    _G.CreateFrame = function(_, name)
      local f = stubFrame()
      if name and name ~= "" then
        _G[name] = f
      end
      return f
    end
    _G.UISpecialFrames = _G.UISpecialFrames or {}
    _G.SlashCmdList = {}
    _G.C_AddOns = { GetAddOnMetadata = function() return "test" end }
    _G.hooksecurefunc = _G.hooksecurefunc or function() end
    _G.GetTime = _G.GetTime or function() return 0 end
    _G.PlaySound = _G.PlaySound or function() end
    _G.SOUNDKIT = _G.SOUNDKIT or { MAP_PING = 3175, RAID_WARNING = 1 }
    _G.C_Timer = _G.C_Timer or { After = function() end, NewTicker = function() return { Cancel = function() end } end }
    _G.GetCoinTextureString = _G.GetCoinTextureString or function(amount) return tostring(amount) .. "c" end

    local GC = {}
    local toc = assert(io.open("GoldCap/GoldCap.toc", "r"))
    local files = {}
    for rawLine in toc:lines() do
      local line = rawLine:gsub("%s+$", "")
      if line ~= "" and not line:match("^#") then
        files[#files + 1] = line
      end
    end
    toc:close()
    for _, rel in ipairs(files) do
      local chunk, err = loadfile("GoldCap/" .. rel:gsub("\\", "/"))
      assert(chunk, err)
      chunk("GoldCap", GC)
    end

    if prepare then prepare(GC) end
    GC.Sniper.Toggle() -- constructs and shows the real window; frame = frame or createFrame()
    local frame = _G.GoldCapSniperFrame
    assert(frame, "GC.Sniper.Toggle() did not publish _G.GoldCapSniperFrame")

    return frame, GC
  end

  after_each(function()
    for _, name in ipairs({ "CreateFrame", "CreateColor", "GoldCapSniperFrame", "UISpecialFrames", "SlashCmdList",
      "C_AddOns", "GoldCap_MarketData", "SLASH_GOLDCAP1", "SLASH_GOLDCAP2", "hooksecurefunc",
      "GetTime", "PlaySound", "SOUNDKIT", "C_Timer", "GetCoinTextureString", "GoldCapDB" }) do
      _G[name] = nil
    end
  end)

  -- ITEM is not in header.cells: the flex column has no themed cell of its own, so
  -- createHeaderRow builds it as its own hit frame beside them. It went blank with the rest,
  -- so it is asserted with the rest.
  local function everyLabel(frame)
    local labels = { frame.headerRow.itemCell.label }
    for key, cell in pairs(frame.headerRow.cells) do
      labels[#labels + 1] = cell.label
      assert.is_not_nil(cell.label, key .. " heading has no label")
    end
    return labels
  end

  it("names every column it draws", function()
    local frame = buildFrame()
    local seen = {}
    for key, cell in pairs(frame.headerRow.cells) do seen[key] = cell.label.text end
    assert.equal("ITEM", frame.headerRow.itemCell.label.text)
    assert.equal("VERDICT", seen.tier)
    assert.equal("DISC", seen.disc)
    assert.equal("UNIT", seen.unit)
    assert.equal("PRICE", seen.total)
    assert.equal("PROFIT", seen.profit)
    assert.equal("TREND", seen.trend)
    assert.equal("", seen.buy) -- the action column is deliberately unlabelled
  end)

  it("draws each heading as one non-wrapping line, like every other cell in the kit", function()
    local frame = buildFrame()
    for _, label in ipairs(everyLabel(frame)) do
      assert.is_false(label.wordWrap)
      assert.equal(1, label.maxLines)
    end
  end)

  -- Discord 2026-11-30 (ClickUp 1an60dzzvr7): ITEM puts the newest rows first (Core/BoardNew.lua),
  -- the usual order back on the next click, and the board keeps the choice for the next session.
  it("sorts the newest rows first on a click on ITEM, back on the next, and keeps the choice", function()
    local settings = { sniper = {} }
    local frame, GC = buildFrame(function(GC) GC.db = { settings = settings } end)
    local item = frame.headerRow.itemCell
    assert.equal("ITEM", item.label.text)
    item.scripts.OnMouseDown(item)
    assert.equal("ITEM ▼", item.label.text)
    assert.is_true(settings.sniper.newestFirst)
    item.scripts.OnMouseDown(item)
    assert.equal("ITEM", item.label.text)
    assert.is_nil(settings.sniper.newestFirst)
    -- Another column's sort is not kept, and ITEM turns it off.
    frame.headerRow.cells.profit.scripts.OnMouseDown(frame.headerRow.cells.profit)
    assert.is_nil(settings.sniper.newestFirst)
    item.scripts.OnMouseDown(item)
    assert.equal("ITEM ▼", item.label.text)
    assert.equal("PROFIT", frame.headerRow.cells.profit.label.text)
    assert.is_not_nil(GC.BoardNew)
  end)

  it("puts NEW after the name of a row that came onto the board after the first look, and no other", function()
    local _, GC = buildFrame()
    local board = GC.Sniper._Board()
    GC.BoardNew.Note(board, { 101 }, 0)
    GC.BoardNew.Note(board, { 101, 202 }, 1)
    assert.equal("", GC.Sniper._NewMark({ itemID = 101 }))
    local mark = GC.Sniper._NewMark({ itemID = 202 })
    assert.equal("  NEW", (mark:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    assert.equal("", GC.Sniper._NewMark({ itemID = 202, pinPlaceholder = true }))
    for t = 1, 61 do GC.BoardNew.Look(board, t, true) end
    assert.equal("", GC.Sniper._NewMark({ itemID = 202 }))
  end)

  -- Owner, 01.12: NEW in green read as part of an uncommon item's green name, so it is a small gold
  -- plaque. Owner, 28.12: before the name it moved every new row's name over; it goes after it.
  it("puts NEW on a gold plaque after a name of one line, and in the name where the plaque has no room", function()
    local _, GC = buildFrame()
    local parent = CreateFrame("Frame")
    local width, lines = 300, 1
    local text = { SetText = function(self, t) self.text = t end,
      GetStringWidth = function(self) return #self.text * 6 end,
      GetNumLines = function() return lines end, GetWidth = function() return width end }
    local row = { nameText = text, icon = parent:CreateTexture() }
    row.newTag = GC.Sniper._NewTag(row)
    local tag = row.newTag
    function tag:Show() self.shown = true end
    function tag:Hide() self.shown = false end
    function tag:SetPoint(...) self.point = { ... } end
    local mark = "  NEW"
    -- A name of one line with room after it: the plaque right after the name, the name as it was.
    assert.equal("Willow Bracers", GC.Sniper._PlaceNew(row, "Willow Bracers", mark))
    assert.is_true(tag.shown)
    assert.equal("NEW", tag.text.text)
    assert.equal(text, tag.point[2])
    assert.equal(#"Willow Bracers" * 6 + GC.Theme.pad.s, tag.point[4])
    -- No room after it, or a name of two lines: NEW in the name, where it wraps with it.
    width = #"Willow Bracers" * 6 + 10
    assert.equal("Willow Bracers" .. mark, GC.Sniper._PlaceNew(row, "Willow Bracers", mark))
    assert.is_false(tag.shown)
    width, lines = 300, 2
    assert.equal("Willow Bracers" .. mark, GC.Sniper._PlaceNew(row, "Willow Bracers", mark))
    -- A row not new: no plaque, no word.
    lines = 1
    assert.equal("Willow Bracers", GC.Sniper._PlaceNew(row, "Willow Bracers", ""))
    assert.is_false(tag.shown)
    -- A row with no plaque says NEW in the name.
    assert.equal("Willow Bracers" .. mark, GC.Sniper._PlaceNew({ nameText = text }, "Willow Bracers", mark))
  end)

  it("opens with the newest rows first when the player left it so", function()
    local frame = buildFrame(function(GC) GC.db = { settings = { sniper = { newestFirst = true } } } end)
    assert.equal("ITEM ▼", frame.headerRow.itemCell.label.text)
  end)
end)
