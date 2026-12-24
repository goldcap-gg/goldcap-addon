local helper = require("spec.spec_helper")

-- Purchases no place holds any more (Core/GoneStock.lua): judged short twice, three days apart, the
-- bags and the mailbox read again an auction's length after the first, then written off oldest
-- first. Whenever a place is unread, partly read or read too early, it waits.
describe("gone stock", function()
  local NOW, DAY, HOUR = 1800000000, 86400, 3600
  local GC, G

  before_each(function()
    GC = helper.loadModule("Core/GoneStock.lua")
    G = GC.GoneStock
  end)

  local function reading(at, items, full)
    return { at = at, full = full ~= false, items = items or {} }
  end

  -- One item, 10 units bought a day ago, none of them anywhere; every place read just now.
  local function input(overrides)
    local base = {
      now = NOW,
      open = { [7] = { units = 10, newest = NOW - DAY, oldest = NOW - DAY } },
      readings = { bags = reading(NOW), mail = reading(NOW), bank = reading(NOW - 30 * DAY),
        auctions = reading(NOW - 10 * DAY) },
      elsewhere = {},
      state = {},
    }
    for key, value in pairs(overrides or {}) do base[key] = value end
    return base
  end

  local function verdict(overrides)
    local d = G.Decide(input(overrides))[7]
    return d.verdict, d.why, d.short, d.amount
  end

  describe("Decide", function()
    it("judges an item none of whose units any place holds, the first time", function()
      local v, why, short = verdict()
      assert.equal("first", v)
      assert.equal("first", why)
      assert.equal(10, short)
    end)

    -- What the places hold counts against the open units, whichever place it is.
    it("counts the bags, the mailbox, the bank and the auctions", function()
      local v, _, short = verdict({ readings = { bags = reading(NOW, { [7] = 1 }),
        mail = reading(NOW, { [7] = 2 }), bank = reading(NOW - 30 * DAY, { [7] = 3 }),
        auctions = reading(NOW - 10 * DAY, { [7] = 1 }) } })
      assert.equal("first", v)
      assert.equal(3, short)
      assert.equal("clear", (verdict({ readings = { bags = reading(NOW, { [7] = 10 }),
        mail = reading(NOW), bank = reading(NOW) } })))
    end)

    local waits = {
      { "the bags never read", { bags = false }, "unread:bags" },
      { "the bags read partly", { bags = reading(NOW, {}, false) }, "partial:bags" },
      { "the mailbox never read", { mail = false }, "unread:mail" },
      { "the mailbox read partly (more mail than the inbox shows)", { mail = reading(NOW, {}, false) }, "partial:mail" },
      -- The won mail may still be in the inbox: a mailbox reading older than the purchase says nothing.
      { "the mailbox read before the newest purchase", { mail = reading(NOW - 2 * DAY) }, "stale:mail" },
      { "the bags read before the newest purchase", { bags = reading(NOW - 2 * DAY) }, "stale:bags" },
      { "the bank never read", { bank = false }, "unread:bank" },
      { "the bank read partly", { bank = reading(NOW, {}, false) }, "partial:bank" },
      { "the auctions read partly", { auctions = reading(NOW, {}, false) }, "partial:auctions" },
    }
    for _, case in ipairs(waits) do
      it("waits with " .. case[1], function()
        local readings = input().readings
        for place, value in pairs(case[2]) do readings[place] = value or nil end
        local v, why = verdict({ readings = readings })
        assert.equal("wait", v)
        assert.equal(case[3], why)
      end)
    end

    -- The client sees every visit to the bank and reads it on every change while it is open.
    it("takes the bank's last full reading whatever its age", function()
      local readings = input().readings
      readings.bank = reading(NOW - 300 * DAY)
      assert.equal("first", (verdict({ readings = readings })))
    end)

    -- Nothing enters the bank unseen: a bank never read is empty of what was bought after the client
    -- first found it unread, and says nothing of what was bought before.
    it("takes a bank never read as empty of what was bought after it was first found unread", function()
      local readings = input().readings
      readings.bank = nil
      assert.equal("first", (verdict({ readings = readings, bankUnreadSince = NOW - 2 * DAY })))
      local v, why = verdict({ readings = readings, bankUnreadSince = NOW - 2 * DAY,
        open = { [7] = { units = 10, newest = NOW - DAY, oldest = NOW - 3 * DAY } } })
      assert.equal("wait", v)
      assert.equal("unread:bank", why)
    end)

    -- A lot posted after the last read of the auctions is sold or back in the mail within an
    -- auction's length, which the second judgement waits for.
    it("needs no reading of the auctions", function()
      local readings = input().readings
      readings.auctions = nil
      assert.equal("first", (verdict({ readings = readings })))
    end)

    it("leaves an item another place holds, and forgets its first judgement", function()
      local v, why = verdict({ elsewhere = { [7] = true }, state = { [7] = { at = NOW - 5 * DAY, short = 10 } } })
      assert.equal("clear", v)
      assert.equal("elsewhere", why)
    end)

    it("forgets the first judgement of an item held again", function()
      local v, why = verdict({ readings = { bags = reading(NOW, { [7] = 10 }), mail = reading(NOW),
        bank = reading(NOW) }, state = { [7] = { at = NOW - 5 * DAY, short = 10 } } })
      assert.equal("clear", v)
      assert.equal("held", why)
    end)

    it("forgets the first judgement of an item with no open units left", function()
      local d = G.Decide(input({ open = {}, state = { [7] = { at = NOW - 5 * DAY, short = 4 } } }))[7]
      assert.equal("clear", d.verdict)
      assert.equal("no_open", d.why)
    end)

    it("keeps a first judgement younger than three days", function()
      local v, why = verdict({ state = { [7] = { at = NOW - 3 * DAY + 1, short = 10 } } })
      assert.equal("keep", v)
      assert.equal("gap", why)
    end)

    -- A lot that expires comes back by mail: the second judgement needs the mailbox and the bags read
    -- again at least an auction's length after the first.
    it("keeps it while the mailbox was last read within 48 hours of the first judgement", function()
      local first = NOW - 4 * DAY
      local readings = input().readings
      readings.mail = reading(first + 48 * HOUR)
      local v, why = verdict({ readings = readings, open = { [7] = { units = 10, newest = first - DAY } },
        state = { [7] = { at = first, short = 10 } } })
      assert.equal("keep", v)
      assert.equal("before_auction_end:mail", why)
    end)

    it("keeps it while the bags were last read within 48 hours of the first judgement", function()
      local first = NOW - 4 * DAY
      local readings = input().readings
      readings.bags = reading(first + HOUR)
      local v, why = verdict({ readings = readings, open = { [7] = { units = 10, newest = first - DAY } },
        state = { [7] = { at = first, short = 10 } } })
      assert.equal("keep", v)
      assert.equal("before_auction_end:bags", why)
    end)

    it("writes off the smaller shortfall of the two judgements", function()
      local v, why, short, amount = verdict({ state = { [7] = { at = NOW - 3 * DAY, short = 6 } } })
      assert.equal("write_off", v)
      assert.equal("second", why)
      assert.equal(10, short)
      assert.equal(6, amount)
    end)
  end)

  -- The whole path on the real stores: purchases booked, the places read, and the run at two logins.
  describe("Run", function()
    local context, clock

    before_each(function()
      helper.loadModule("Core/Acquisitions.lua", GC)
      helper.loadModule("Core/MailClassify.lua", GC)
      helper.loadModule("Core/CraftQueue.lua", GC)
      helper.loadModule("Core/HoldingsRecord.lua", GC)
      GC.db = {}
      GC.Acquisitions.Init(GC.db)
      context = { char = "Bob-Argent Dawn", region = "eu" }
      GC.Ledger = { Context = function() return context end }
      GC.printed = {}
      GC.Print = function(text) GC.printed[#GC.printed + 1] = text end
      clock = NOW
    end)

    local function buy(itemID, qty, total, at, key)
      return GC.Acquisitions.Record({ source = "auction_house", itemID = itemID, quantity = qty, total = total,
        acquiredAt = at, evidenceKey = key, character = context.char, region = context.region })
    end

    -- The places as they are now: the bags and the mailbox as given, the bank empty and read long ago.
    local function read(bags, mail)
      GC.HoldingsRecord.Record(context.char, "eu", "bags", bags or {}, true, clock)
      GC.HoldingsRecord.Record(context.char, "eu", "mail", mail or {}, true, clock)
    end

    local function open(itemID)
      local units = 0
      for _, batch in ipairs(GC.Acquisitions.GetActive(context)) do
        if batch.itemID == itemID then units = units + batch.remainingQty end
      end
      return units
    end

    it("writes off a disenchanted purchase after two judgements, and says so once", function()
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, NOW - 40 * DAY)
      buy(7, 1, 500, NOW - DAY, "mail:a")
      buy(7, 1, 700, NOW - DAY + 60, "mail:b")
      buy(9, 4, 400, NOW - DAY, "mail:c")
      read({ [9] = 4 })
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.equal(2, open(7))
      assert.is_table(GC.db.goneStock.chars[context.char][7])
      assert.is_nil(GC.db.goneStock.chars[context.char][9])

      clock = NOW + 3 * DAY
      read({ [9] = 4 })
      assert.equal(2, GC.GoneStock.Run(clock))
      assert.equal(0, open(7))
      assert.equal(4, open(9))
      assert.is_nil(GC.db.goneStock.chars[context.char])
      assert.equal(1, #GC.printed)
      assert.truthy(GC.printed[1]:find("2", 1, true))
    end)

    -- Two units still in the bags of five bought: the three gone go, from the oldest purchase on.
    it("writes off only the shortfall, oldest first", function()
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, NOW - 40 * DAY)
      buy(7, 3, 300, NOW - 2 * DAY, "mail:old")
      buy(7, 2, 1000, NOW - DAY, "mail:new")
      read({ [7] = 2 })
      GC.GoneStock.Run(clock)
      clock = NOW + 3 * DAY
      read({ [7] = 2 })
      assert.equal(3, GC.GoneStock.Run(clock))
      local left = GC.Acquisitions.GetActive(context)
      assert.equal(1, #left)
      assert.equal(2, left[1].remainingQty)
      assert.equal(1000, left[1].remainingTotal)
    end)

    -- Two versions of a glove, the older one still in the bags: a reading counts them as one item, and
    -- the bags themselves say which is which.
    it("writes off the version that is gone, not the older one in the bags", function()
      local BEAR, OWL = "item:7:37:14305:0", "item:7:37:14299:0"
      local slots = { { itemID = 7, stackCount = 1, hyperlink = "bear" }, { itemID = 9, stackCount = 1, hyperlink = "x" } }
      _G.C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
        GetContainerItemInfo = function(_, slot) return slots[slot] end,
      }
      GC.Sell = { _SlotKey = function(itemID, link, bag, slot)
        assert.same({ 7, "bear", 0, 1 }, { itemID, link, bag, slot })
        return BEAR
      end }
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, NOW - 40 * DAY)
      local function glove(key, at, evidence)
        return GC.Acquisitions.Record({ source = "goldcap", itemID = 7, positionKey = key, quantity = 1, total = 500,
          acquiredAt = at, evidenceKey = evidence, character = context.char, region = context.region })
      end
      local bear, owl = glove(BEAR, NOW - 2 * DAY, "deal:1"), glove(OWL, NOW - DAY, "deal:2")
      read({ [7] = 1 })
      GC.GoneStock.Run(clock)
      clock = NOW + 3 * DAY
      read({ [7] = 1 })
      assert.equal(1, GC.GoneStock.Run(clock))
      _G.C_Container = nil
      assert.equal(1, bear.remainingQty)
      assert.equal(0, owl.remainingQty)
    end)

    it("waits while the mailbox goes unread", function()
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, NOW - 40 * DAY)
      buy(7, 1, 500, NOW - DAY, "mail:a")
      read()
      GC.GoneStock.Run(clock)
      clock = NOW + 10 * DAY
      GC.HoldingsRecord.Record(context.char, "eu", "bags", {}, true, clock)
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.equal(1, open(7))
    end)

    it("leaves a purchase another character was seen with", function()
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, NOW - 40 * DAY)
      buy(7, 1, 500, NOW - DAY, "mail:a")
      read()
      GC.GoneStock.Run(clock)
      GC.HoldingsRecord.Record("Alt-Argent Dawn", "eu", "bags", { [7] = 1 }, true, clock)
      clock = NOW + 3 * DAY
      read()
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.equal(1, open(7))
    end)

    -- A character whose saved variables were deleted, or who never opens the bank: what is bought
    -- after the client first found the bank unread goes like the rest, and the mark goes with the
    -- bank's first reading.
    it("judges without a bank reading what was bought after the bank was found unread", function()
      read()
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.equal(NOW, GC.db.goneStock.bankUnread[context.char])
      clock = NOW + 60
      buy(7, 1, 500, clock, "mail:a")
      read()
      GC.GoneStock.Run(clock)
      clock = NOW + 4 * DAY
      read()
      assert.equal(1, GC.GoneStock.Run(clock))
      assert.equal(0, open(7))
      assert.equal(NOW, GC.db.goneStock.bankUnread[context.char])
      GC.HoldingsRecord.Record(context.char, "eu", "bank", {}, true, clock)
      GC.GoneStock.Run(clock)
      assert.is_nil(GC.db.goneStock.bankUnread[context.char])
    end)

    it("waits for the bank for what was bought before it was found unread", function()
      buy(7, 1, 500, NOW - DAY, "mail:a")
      read()
      GC.GoneStock.Run(clock)
      clock = NOW + 4 * DAY
      read()
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.equal(1, open(7))
    end)

    it("does nothing without a character", function()
      context = {}
      assert.equal(0, GC.GoneStock.Run(clock))
      assert.is_nil(GC.db.goneStock)
    end)
  end)
end)
