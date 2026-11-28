require("spec.spec_helper")

-- GoldCap/Bindings.xml shipped to the live client malformed and the client rejected the whole
-- file on load: "Bindings.xml(3:31): error: not well-formed (invalid token)". The cause was a
-- Lua habit in an XML file -- a double hyphen inside an XML comment, which XML forbids outright.
-- The keybinding silently never registered and the player got a Lua Warning at login.
--
-- Nothing in the suite could have caught it. busted has no XML parser, and the one spec that
-- read this file read it as TEXT, to check it contained no protected call names -- a file can
-- pass that and still be unparseable. These checks are deliberately narrow and syntactic: they
-- cover the specific ways a hand-written Bindings.xml actually breaks, rather than pretending to
-- be a validator Lua cannot provide.
describe("Bindings.xml", function()
  local function source()
    local file = assert(io.open("GoldCap/Bindings.xml", "r"), "GoldCap/Bindings.xml is missing")
    local text = file:read("*a")
    file:close()
    return text
  end

  -- The one that bit. XML says a comment may not contain "--" anywhere, not even in prose.
  it("has no double hyphen inside an XML comment", function()
    local text = source()
    local from = 1
    while true do
      local open, afterOpen = text:find("<!%-%-", from)
      if not open then break end
      local close = text:find("%-%->", afterOpen + 1)
      assert.is_not_nil(close, "an XML comment is never closed")
      local body = text:sub(afterOpen + 1, close - 1)
      assert.is_nil(body:find("%-%-"),
        "an XML comment contains '--', which XML forbids: the client rejects the whole file " ..
        "and the keybinding never registers. Write it without the double hyphen.")
      from = close + 3
    end
  end)

  -- A Binding's body is character data, so a bare < or & is just as fatal as the comment was.
  it("has no unescaped < or & in a Binding body", function()
    local text = source()
    -- `<Binding%s`, not `<Binding`: the latter also matches the root `<Bindings>` element, whose
    -- "body" is every child tag and therefore always contains a `<`.
    for body in text:gmatch("<Binding%s[^>]*>(.-)</Binding>") do
      assert.is_nil(body:find("<"), "a Binding body contains a raw '<' -- escape it as &lt;")
      assert.is_nil(body:find("&[^;]"), "a Binding body contains a raw '&' -- escape it as &amp;")
    end
  end)

  -- The client's Key Bindings list draws a section per category, titled with the text of the
  -- global the category names (Blizzard_SettingsDefinitions_Frame/Keybindings.lua, as
  -- Blizzard_Commentator/Bindings.xml uses it). A binding with no category lands in Other, where a
  -- header="..." is drawn as a row of its own with its raw name and two key slots: WoW: Forever
  -- showed "HEADER_GOLDCAP" there (2026-11-28). So every binding names GoldCap's section, and none
  -- carries a header.
  it("declares at least one binding, each with a name, all in GoldCap's own section", function()
    local text = source()
    local found = 0
    for attrs in text:gmatch("<Binding%s([^>]*)>") do
      assert.is_not_nil(attrs:find('name="'), "a Binding has no name attribute")
      assert.is_not_nil(attrs:find('category="BINDING_HEADER_GOLDCAP"', 1, true),
        "a Binding names no category, so the game lists it under Other: " .. attrs)
      assert.is_nil(attrs:find("header=", 1, true), "a Binding carries a header: " .. attrs)
      found = found + 1
    end
    assert.is_true(found > 0, "Bindings.xml declares no bindings at all")

    local file = assert(io.open("GoldCap/UI/Sell/Frame.lua", "r"))
    local lua = file:read("*a")
    file:close()
    assert.is_not_nil(lua:find('_G.BINDING_HEADER_GOLDCAP = "GoldCap"', 1, true),
      "the section's title, BINDING_HEADER_GOLDCAP, is set nowhere")
  end)

  -- The Disenchant window's key: a CLICK binding, which hands the key to the secure button itself
  -- (its press and release as clicks), so the cast is the button's own and no Lua of ours runs in
  -- the binding. Its body stays empty, and UI/DisenchantFrame.lua must create the button by that
  -- global name, or the binding points at nothing.
  it("binds a key to the Disenchant button by a CLICK binding with no code of its own", function()
    local text = source()
    local body = text:match('<Binding%s+name="CLICK GoldCapDisenchantNext:LeftButton"[^>]*>(.-)</Binding>')
    assert.is_not_nil(body, "Bindings.xml has no CLICK GoldCapDisenchantNext:LeftButton binding")
    assert.is_nil(body:find("%S"), "the CLICK binding carries code: the click is the button's own")

    local file = assert(io.open("GoldCap/UI/DisenchantFrame.lua", "r"))
    local lua = file:read("*a")
    file:close()
    assert.is_not_nil(lua:find('DF.BUTTON = "GoldCapDisenchantNext"', 1, true),
      "UI/DisenchantFrame.lua does not name its button GoldCapDisenchantNext")
    assert.is_not_nil(lua:find('CreateFrame("Button", DF.BUTTON, card, "SecureActionButtonTemplate")', 1, true),
      "UI/DisenchantFrame.lua does not create GoldCapDisenchantNext from SecureActionButtonTemplate")
  end)

  -- The design forbids reaching the post through Button:Click(), which would carry this chunk's
  -- taint into a protected call. The binding must call the same function the button's OnClick
  -- calls, and UI/Sell/Dock.lua must actually publish it under that name.
  it("calls the published function, never a button's Click method", function()
    local text = source()
    -- Plain find, not a pattern: an unescaped `(` would open a capture group and error out.
    assert.is_nil(text:find(":Click(", 1, true),
      "Bindings.xml calls Click() -- see the design's keybinding section for why that is wrong")
    assert.is_not_nil(text:find("GoldCapSniperFrame.GoldCapPostNext", 1, true))

    local file = assert(io.open("GoldCap/UI/Sell/Dock.lua", "r"))
    local lua = file:read("*a")
    file:close()
    assert.is_not_nil(lua:find("GoldCapPostNext", 1, true),
      "Bindings.xml calls GoldCapPostNext but UI/Sell/Dock.lua never assigns it")
  end)

  -- The DEALS key: a Lua binding like the posting queue's, calling the field UI/SniperFrame.lua
  -- puts on the window, which hands the press to GC.Sniper.StepKey.
  it("binds DEALS' next step to the function the Sniper window publishes", function()
    local text = source()
    local body = text:match('<Binding%s+name="GOLDCAP_SNIPER_STEP"[^>]*>(.-)</Binding>')
    assert.is_not_nil(body, "Bindings.xml has no GOLDCAP_SNIPER_STEP binding")
    assert.is_not_nil(body:find("GoldCapSniperFrame.GoldCapSniperStep()", 1, true))

    local file = assert(io.open("GoldCap/UI/SniperFrame.lua", "r"))
    local lua = file:read("*a")
    file:close()
    assert.is_not_nil(lua:find("f.GoldCapSniperStep = function() return GC.Sniper.StepKey() end", 1, true),
      "Bindings.xml calls GoldCapSniperStep but UI/SniperFrame.lua never assigns it")
  end)

  -- The keys that choose the deal or the item to post (2026-11-29): each calls the field its
  -- window publishes, and that field is assigned where the binding says.
  it("binds the DEALS and SELL choosing keys to the functions their windows publish", function()
    local text = source()
    local function read(path)
      local file = assert(io.open(path, "r"))
      local lua = file:read("*a")
      file:close()
      return lua
    end
    local sniper, dock = read("GoldCap/UI/SniperFrame.lua"), read("GoldCap/UI/Sell/Dock.lua")
    for _, case in ipairs({
      { "GOLDCAP_DEALS_NEXT", "GoldCapDealsNext", sniper, "f.GoldCapDealsNext = function() return GC.Sniper.MovePick(1) end" },
      { "GOLDCAP_DEALS_PREV", "GoldCapDealsPrev", sniper, "f.GoldCapDealsPrev = function() return GC.Sniper.MovePick(-1) end" },
      { "GOLDCAP_DEALS_HIDE", "GoldCapDealsHide", sniper, "f.GoldCapDealsHide = function() return GC.Sniper.HideKey() end" },
      { "GOLDCAP_SELL_NEXT", "GoldCapSellNext", dock, "f.GoldCapSellNext = function() return Dock.MoveKey(1) end" },
      { "GOLDCAP_SELL_PREV", "GoldCapSellPrev", dock, "f.GoldCapSellPrev = function() return Dock.MoveKey(-1) end" },
      { "GOLDCAP_SELL_SKIP", "GoldCapSellSkip", dock, "f.GoldCapSellSkip = function() return Dock.SkipKey() end" },
    }) do
      local name, field, lua, assignment = case[1], case[2], case[3], case[4]
      local body = text:match('<Binding%s+name="' .. name .. '"[^>]*>(.-)</Binding>')
      assert.is_not_nil(body, "Bindings.xml has no " .. name .. " binding")
      assert.is_not_nil(body:find("GoldCapSniperFrame." .. field .. "()", 1, true), name)
      assert.is_not_nil(lua:find(assignment, 1, true), field .. " is never assigned")
    end
  end)
end)
