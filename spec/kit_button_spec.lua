local helper = require("spec.spec_helper")
local W = require("spec.support.wow_frames")

describe("kit button", function()
  local GC, restore

  before_each(function()
    restore = W.install()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("UI/Theme.lua", GC)
    GC.Theme.RefreshFonts("enUS")
  end)

  after_each(function() restore() end)

  local function button(variant, rounded)
    return GC.Theme.Button(W.CreateFrame("Frame"), variant, rounded)
  end

  it("repaints its label in the variant's own colour, and leaves a disabled one dim", function()
    local K = GC.Kit.Tokens.color
    local b = button("primary", "plaque")
    b.text:SetTextColor(1, 0.35, 0.35)
    b:RepaintLabel()
    assert.same({ K.primaryText[1], K.primaryText[2], K.primaryText[3], 1 }, W.state(b.text).color)
    b:Disable()
    b:RepaintLabel()
    assert.same({ K.text3[1], K.text3[2], K.text3[3], 1 }, W.state(b.text).color)
  end)

  it("darkens while held through the engine's pushed state, not a mouse script", function()
    local b = button("ghost", "plaque")
    assert.equal(b.pressedTexture, W.state(b).pushed)
    assert.is_nil(W.state(b).scripts.OnMouseDown)
  end)

  -- The owner's recording of 22.12: BUY's button disables itself in its own click, and the held
  -- shade stood on it from the first purchase to the end. The client swaps a state's texture for the
  -- next state's, and these two states had none.
  it("gives the engine a clear texture to swap the held shade for, live and disabled", function()
    for _, b in ipairs({ button("primary", "plaque"), button("ghost") }) do
      for _, state in ipairs({ "normal", "disabled" }) do
        local t = W.state(b)[state]
        assert.is_not_nil(t, state)
        assert.equal(0, W.state(t).color[4])
      end
      assert.not_equal(W.state(b).normal, W.state(b).disabled)
    end
  end)

  -- The same recording: after a purchase the next item's "..." stood a second in the look of a live
  -- button. It had been enabled and disabled in one frame, and wore what OnEnable painted.
  it("wears the look of the state it was last put in, whichever script the client runs", function()
    local K = GC.Kit.Tokens.color
    local b = button("primary", "plaque")
    b:Disable()
    b:SetScript("OnDisable", nil)
    b:Enable()
    b:Disable()
    assert.same({ K.text3[1], K.text3[2], K.text3[3], 1 }, W.state(b.text).color)
    assert.is_true(math.abs(W.state(b.bg).vertex[4] - 0.45) < 1e-9)
    b:SetScript("OnEnable", nil)
    b:Enable()
    assert.equal(1, W.state(b.bg).vertex[4])
  end)

  it("labels in the condensed heading face: 10 rounded, 12 square", function()
    local rounded, square = button("ghost", "badge"), button("ghost")
    assert.same({ GC.Theme.FONT_HEAD, 10 }, { W.state(rounded.text).font[1], W.state(rounded.text).font[2] })
    assert.same({ GC.Theme.FONT_HEAD, 12 }, { W.state(square.text).font[1], W.state(square.text).font[2] })
  end)

  it("draws a trailing ▼ as the atlas caret and keeps the label as given", function()
    local b = button("ghost", "plaque")
    b:SetLabel("SHOW DETAILS ▼")
    assert.equal("SHOW DETAILS ▼", b.label)
    assert.equal("SHOW DETAILS", W.state(b.text).text)
    assert.same({ GC.Theme.IconCoords("caretDown") }, W.state(b.caret).texCoord)
    assert.is_true(W.state(b.caret).shown)
  end)

  it("takes the caret away again for a label without one, as a pooled row is rebound", function()
    local b = button("ghost", "plaque")
    b:SetLabel("All ▼")
    b:SetLabel("Post")
    assert.is_false(W.state(b.caret).shown)
    assert.equal("Post", W.state(b.text).text)
  end)

  -- The Sell dock's POST and SKIP (owner, 2026-10-10): as wide as their words, one width through
  -- every word the button takes, the spinner's room on the busy one.
  it("fits the widest of its labels, the spinner's room on the busy one, never under its least", function()
    local b = button("primary", "plaque")
    b.text.GetUnboundedStringWidth = function() return #W.state(b.text).text * 7 end
    b:SetLabel("POST")
    b:FitLabels({ "POST", "POSTING…", "CONFIRM" }, 40, "POSTING…")
    assert.equal(10 * 7 + 15 + 24, b:GetWidth()) -- "POSTING…" is ten bytes, the ring, 12 a side
    assert.equal("POST", W.state(b.text).text) -- the label it carries is drawn again
    b:FitLabels({ "OK" }, 72)
    assert.equal(72, b:GetWidth())
  end)

  it("glows only while primary and enabled", function()
    local b = button("primary", "plaque")
    assert.is_true(W.state(b.glow).shown)
    b:Disable()
    assert.is_false(W.state(b.glow).shown)
    b:Enable()
    assert.is_true(W.state(b.glow).shown)
    b:SetVariant("ghost")
    assert.is_false(W.state(b.glow).shown)
  end)

  it("builds no glow for a button that is never primary", function()
    assert.is_nil(button("ghost", "badge").glow)
  end)

  -- The Sell tab glows in one place, its dock's POST and CANCEL n (owner, 2026-10-09).
  it("glows red as danger only when asked, and not at all when told not to", function()
    local b = button("primary", "plaque")
    b:SetGlow(true)
    b:SetVariant("danger")
    assert.is_true(W.state(b.glow).shown)
    assert.same({ GC.Kit.Tokens.color.loss[1], GC.Kit.Tokens.color.loss[2], GC.Kit.Tokens.color.loss[3], 0.35 },
      W.state(b.glow).vertex)
    b:SetVariant("primary")
    assert.same({ GC.Kit.Tokens.color.gold[1], GC.Kit.Tokens.color.gold[2], GC.Kit.Tokens.color.gold[3], 0.35 },
      W.state(b.glow).vertex)
    local plain = button("danger", "plaque")
    assert.is_nil(plain.glow)
    local quiet = button("primary", "badge")
    quiet:SetGlow(false)
    assert.is_false(W.state(quiet.glow).shown)
  end)

  it("draws the bare half of a segmented switch with no ring, and gives it back when it is on", function()
    local b = button("segment", "plaque")
    assert.is_false(W.state(b.ring).shown)
    b:SetVariant("active")
    assert.is_true(W.state(b.ring).shown)
  end)

  -- A run's Stop (the GoldCap Hoard's): the loss colour as a faint tint and its words, no glow, as
  -- warn carries its own colour without a fill that shouts.
  it("draws Stop in a faint loss tint with loss words and no glow", function()
    local K = GC.Kit.Tokens.color
    local b = button("primary", "badge")
    b:SetGlow(false)
    b:SetVariant("stop")
    assert.same({ K.loss[1], K.loss[2], K.loss[3], 0.1 }, W.state(b.bg).vertex)
    assert.same({ K.loss[1], K.loss[2], K.loss[3], 1 }, W.state(b.text).color)
    assert.is_false(W.state(b.glow).shown)
    b:SetVariant("active")
    assert.same({ K.goldText[1], K.goldText[2], K.goldText[3], 1 }, W.state(b.text).color)
  end)

  -- What goes to another of the player's characters (the GoldCap Hoard's carry cards): the kit's
  -- "yours" blue as a faint tint and its words, as stop wears the loss colour.
  it("draws yours in a faint blue tint with blue words and no glow", function()
    local K = GC.Kit.Tokens.color
    local b = button("yours", "badge")
    assert.same({ K.yours[1], K.yours[2], K.yours[3], 0.14 }, W.state(b.bg).vertex)
    assert.same({ K.yours[1], K.yours[2], K.yours[3], 1 }, W.state(b.text).color)
    assert.is_nil(b.glow)
  end)

  it("draws a middle dot and an arrow in a label as written: the Fira faces have them", function()
    local b = button("primary", "plaque")
    b:SetLabel("AUTO · SCANNING → 12g")
    assert.equal("AUTO · SCANNING → 12g", W.state(b.text).text)
  end)

  it("still respells a Label that keeps the client's own face", function()
    local saved = _G.GetLocale
    _G.GetLocale = function() return "koKR" end
    GC.Theme.RefreshFonts("enUS") -- Latin addon on a Korean client: FONT_LABEL nil, face inherited
    local label = GC.Theme.Label(W.CreateFrame("Frame"), 11)
    label:SetText("a · b")
    _G.GetLocale = saved
    assert.is_nil(GC.Theme.FONT_LABEL)
    assert.equal("a, b", W.state(label).text)
  end)

  it("puts the primary button's glow under every fill", function()
    local b = button("primary", "plaque")
    local s = W.state(b.glow)
    assert.equal("BACKGROUND", s.layer)
    assert.equal(-7, s.sublevel)
  end)

  describe("disabled look", function()
    it("dims a rounded ghost's fill by tint and never above its enabled alpha", function()
      local b = button("ghost", "plaque")
      local on = W.state(b.bg).vertex[4]
      b:Disable()
      local off = W.state(b.bg).vertex[4]
      assert.is_true(off < on)
      assert.is_nil(W.state(b.bg).alpha)
      b:Enable()
      assert.equal(on, W.state(b.bg).vertex[4])
      assert.is_nil(W.state(b.bg).alpha)
    end)

    it("dims a primary's fill to 0.45 and a square one too", function()
      local b = button("primary", "plaque")
      b:Disable()
      assert.is_true(math.abs(W.state(b.bg).vertex[4] - 0.45) < 1e-9)
      local sq = button("primary")
      sq:Disable()
      assert.is_true(math.abs(W.state(sq.bg).color[4] - 0.45) < 1e-9)
      sq:Enable()
      assert.equal(1, W.state(sq.bg).color[4])
    end)

    it("keeps a fill dimmed when the variant changes while disabled", function()
      local b = button("ghost", "plaque")
      b:Disable()
      b:SetVariant("active")
      assert.is_true(W.state(b.bg).vertex[4] < 0.14)
    end)
  end)

  describe("SetBusy with a caret", function()
    local function rightInset(b)
      local last
      for _, p in ipairs(W.state(b.text).points) do
        if p[1] == "RIGHT" then last = p end
      end
      return last and last[4]
    end

    it("keeps the caret's room on the right and lets the spinner take the left", function()
      local b = button("ghost", "plaque")
      b:SetLabel("All ▼")
      assert.equal(-16, rightInset(b))
      b:SetBusy(true)
      assert.equal(-16, rightInset(b))
      local left
      for _, p in ipairs(W.state(b.text).points) do
        if p[1] == "LEFT" then left = p end
      end
      assert.equal(b.spinner, left[2])
      b:SetBusy(false)
      assert.equal(-16, rightInset(b))
    end)
  end)

  it("closes the title bar with the atlas cross, not a letter", function()
    local bar = GC.Theme.TitleBar(W.CreateFrame("Frame"), "GoldCap")
    assert.same({ GC.Theme.IconCoords("close") }, W.state(bar.close.icon).texCoord)
    assert.is_nil(bar.close.label)
    assert.equal(GC.Theme.FONT_HEAD, W.state(bar.title).font[1])
  end)
end)
