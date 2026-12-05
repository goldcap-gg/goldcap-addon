local helper = require("spec.spec_helper")

-- The Sell tab's journal (Services/Sell/State.lua's GC.SellJournal): the last few hundred things the
-- tab did, in the save, to be read after a posting session. Owner, 2026-12-04: POST took two or
-- three presses on rows the walk had not reached, and /gc board's timeline holds only seconds.
describe("GC.SellJournal", function()
  local GC, clock, savedGetTime

  before_each(function()
    GC = { Sell = {} }
    helper.loadModule("Core/QuoteCache.lua", GC)
    helper.loadSell(GC)
    GC.db = {}
    clock = 100
    savedGetTime = _G.GetTime
    _G.GetTime = function() return clock end
  end)

  after_each(function()
    _G.GetTime = savedGetTime
  end)

  it("writes one line per entry: the time, the client's clock to the hundredth, what, and its fields", function()
    clock = 12.3456
    GC.SellJournal.Note("press", "item:1:2:3:0", "fetch age=50")
    local line = GC.db.sellJournal[1]
    local at, rest = line:match("^(%d+) (.*)$")
    assert.is_truthy(tonumber(at))
    assert.equal("12.35 press item:1:2:3:0 fetch age=50", rest)
  end)

  it("keeps only the last KEEP lines", function()
    for i = 1, GC.SellJournal.KEEP + 5 do GC.SellJournal.Note("check", i) end
    assert.equal(GC.SellJournal.KEEP, #GC.db.sellJournal)
    assert.truthy(GC.db.sellJournal[1]:find(" check 6$"))
  end)

  it("writes nothing before the save has loaded", function()
    GC.db = nil
    assert.has_no.errors(function() GC.SellJournal.Note("press", "x") end)
  end)

  it("names a position by the key the walk searches by", function()
    assert.equal("item:5:10:0:0", GC.SellJournal.Key({ quoteKey = "item:5:10:0:0", itemID = 5 }))
    assert.equal("7", GC.SellJournal.Key({ itemID = 7 }))
    assert.equal("?", GC.SellJournal.Key(nil))
  end)

  -- WoW: Forever blocks a post once the same click has run certain GoldCap code ahead of the call
  -- (spec/forever_clean_click_order_spec.lua). A press that posts is noted after the call; the
  -- only note ahead of it is the refused press's, which makes no call at all.
  it("is never written in a press ahead of its protected call", function()
    local f = assert(io.open("GoldCap/UI/Sell/Dock.lua", "r"))
    local click = helper.functionBody(f:read("*a"), "local function onPostClick(row)")
    f:close()
    local refusedAt = assert(click:find("if not step then", 1, true))
    local refusedEnd = assert(click:find("\n    return\n  end", refusedAt, true))
    local firstCall = assert(click:find("C_AuctionHouse.ConfirmPostCommodity(", 1, true))
    local before = click:sub(1, refusedAt - 1) .. click:sub(refusedEnd, firstCall - 1)
    assert.is_nil(before:find("SellJournal", 1, true))
    local postAt = assert(click:find("C_AuctionHouse.PostItem(", 1, true))
    local between = click:sub(assert(click:find("local needsConfirmation", 1, true)), postAt)
    assert.is_nil(between:find("SellJournal", 1, true))
    local prepare = helper.functionBody(helper.sellSource(), "function Post.PreparePost(row)")
    local armAt = assert(prepare:find('row.postStage = "posting"\n', 1, true))
    local handAt = assert(prepare:find("return { pin = S.postingPin }", armAt, true))
    assert.is_nil(prepare:sub(armAt, handAt):find("SellJournal", 1, true))
    local confirmArm = assert(prepare:find('row.postStage = "confirming"\n', 1, true))
    local confirmHand = assert(prepare:find("return { confirm = true, pin = pin }", confirmArm, true))
    assert.is_nil(prepare:sub(confirmArm, confirmHand):find("SellJournal", 1, true))
  end)
end)
