local helper = require("spec.spec_helper")

-- Regression lock for the audit that found ACTION_HELP's Repost/"Cancel lot?" text describing
-- something onRepostClick does not do: the confirming click calls C_AuctionHouse.CancelAuction
-- and stops there. It does not relist. GC.Sell.OnOwnedAuctions notices the lot is gone and says
-- "Lot cancelled; wait for it to return to bags" -- cancelled items come back by MAIL, and the
-- player posts them again themselves once they do. These tooltip strings never rendered before
-- the button exposed the label they were keyed on, so nobody caught the lie until now.
describe("Sell action help text", function()
  local GC

  before_each(function()
    GC = { Sell = {} }
    helper.loadSell(GC)
  end)

  local function helpBody(label)
    local actionHelp = GC.SellUI.Row.ACTION_HELP
    return table.concat(actionHelp[label][2], " ")
  end

  it("tells the truth about Repost's confirming click: cancel only, never an automatic relist", function()
    local repost = helpBody("Cancel lot")
    assert.matches("does NOT relist", repost, 1, true)
    assert.matches("forfeit", repost, 1, true)
    assert.matches("mail", repost, 1, true)
    assert.is_nil(repost:find("lists it again at the current market price", 1, true))
  end)

  it("tells the truth about the Cancel lot? confirming click: cancel only, never an automatic relist", function()
    local cancel = helpBody("Cancel lot?")
    assert.matches("does not relist", cancel, 1, true)
    assert.matches("forfeit", cancel, 1, true)
    assert.matches("mail", cancel, 1, true)
    assert.is_nil(cancel:find("immediately relists it at the shown price", 1, true))
  end)

  -- Post's help ran to four paragraphs -- twenty wrapped lines beside a button in a list, a
  -- block that covered the numbers of every row beneath it whichever side it opened on. A
  -- tooltip is the one-breath answer to "what does this button do"; the reasoning behind
  -- the behaviour lives in the code and the docs, not on the cursor.
  it("keeps every action's help short enough to sit beside the button", function()
    local actionHelp = GC.SellUI.Row.ACTION_HELP
    for label, help in pairs(actionHelp) do
      assert.is_true(#help[2] <= 2, ("%s: %d paragraphs"):format(label, #help[2]))
      local body = table.concat(help[2], " ")
      assert.is_true(#body <= 280, ("%s: %d characters"):format(label, #body))
    end
  end)

  it("says how old a price Post goes by, as the code has it", function()
    assert.equal(120, GC.Sell.SELL_QUOTE_ACTION_AGE)
    assert.matches("up to two minutes old", helpBody("Post"), 1, true)
  end)

  -- The owner's recording of 22.12: the lines were broken at 60 characters, then the client broke each
  -- again at its own narrower width, and the box read "the whole bag for a / commodity, one stack".
  it("breaks each line once: by its own breaks, or by the client where it has none", function()
    local added = {}
    _G.GameTooltip = { SetOwner = function() end, Show = function() end,
      AddLine = function(_, text, _, _, _, wrap) added[#added + 1] = { text = text, wrap = wrap } end }
    GC = { Sell = {}, Theme = { TooltipAnchor = function() return "ANCHOR_LEFT" end } }
    helper.loadSell(GC)
    GC.SellUI.ROW.actionTooltip({ helpKey = "Post" })
    assert.equal(3, #added)
    for i = 2, 3 do
      assert.is_truthy(added[i].text:find("\n", 1, true))
      assert.is_falsy(added[i].wrap)
    end
    -- Chinese has no spaces to break at: that line is still the client's to wrap.
    GC.Util.WrapText = function() return "\228\187\183" end
    added = {}
    GC.SellUI.ROW.actionTooltip({ helpKey = "Post" })
    assert.is_true(added[2].wrap)
    _G.GameTooltip = nil
  end)

  -- Every other tooltip string audited against the code it describes (onPostClick, decoratePosition's
  -- market/profit fields, the 5% AH cut in Flips.lua's breakeven math): all matched. This is not
  -- exhaustive proof, just a sentinel that the two most load-bearing numeric claims stay intact.
  it("keeps the AH cut and breakeven claims consistent with Flips.lua's own math", function()
    local headerHelp = GC.SellUI.List.HEADER_HELP
    local profit = table.concat(headerHelp.profit[2], " ")
    assert.matches("5%", profit, 1, true)
    local status = table.concat(headerHelp.status[2], " ")
    assert.matches("Breakeven", status, 1, true)
  end)

  -- The help is keyed by the ENGLISH action name. Before showRowAction carried that key, the
  -- lookup went through the button's visible label -- which meant translating the interface
  -- silently removed the help from every button that spends gold, in every language but
  -- English, with nothing failing anywhere to say so.
  it("keys the help by the English action, not the translated label", function()
    local actionHelp = GC.SellUI.Row.ACTION_HELP
    local showRowAction = GC.SellUI.Row.ShowRowAction

    GC.Locales = { deDE = { ["Post"] = "Einstellen" } }
    GC.ActivateLocale("deDE")

    local row = { action = { labels = {} } }
    function row.action:SetLabel(text) self.label = text end
    function row.action:SetScript() end
    function row.action:Show() end

    showRowAction(row, "Post")

    assert.equal("Einstellen", row.action.label)   -- the player reads their own language
    assert.equal("Post", row.action.helpKey)       -- the lookup still finds the help
    assert.is_not_nil(actionHelp[row.action.helpKey])

    GC.ActivateLocale(nil)
  end)
end)
