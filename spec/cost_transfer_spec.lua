local helper = require("spec.spec_helper")

-- A purchase's cost follows the units when one of the player's characters mails them to another
-- (Core/Acquisitions.lua's Park and Claim). Park, on the sender at the send, moves the cost off its
-- books into parked lots; Claim, on the character the mail was addressed to, books each lot as a
-- batch of its own. The module alone here; spec/cost_transfer_wiring_spec.lua plays the events.
describe("cost transfer by mail", function()
  local GC, A, db

  local THORA, YSOLDE, BRANN = "Thora-Tarren Mill", "Ysolde-Tarren Mill", "Brann-Tarren Mill"
  local SENT = 1800000000
  local DAY = 86400

  local function buy(overrides)
    local fields = { source = "auction_house", itemID = 42, positionKey = "commodity:42", quantity = 10,
      total = 1000, acquiredAt = 100, character = THORA, region = "eu" }
    for k, v in pairs(overrides or {}) do fields[k] = v end
    -- false: a batch with no key (a nil in the table above would keep the default).
    if fields.positionKey == false then fields.positionKey = nil end
    fields.evidenceKey = fields.evidenceKey or ("tx:" .. tostring(fields.acquiredAt) .. ":" .. tostring(fields.positionKey))
    return assert(A.Record(fields))
  end

  local function send(overrides)
    local s = { from = THORA, to = "Ysolde", region = "eu", at = SENT, seq = 1, forever = false,
      attachments = { { itemID = 42, positionKey = "commodity:42", count = 5 } } }
    for k, v in pairs(overrides or {}) do s[k] = v end
    return s
  end

  local function held(char, itemID)
    local qty, total = 0, 0
    for _, b in ipairs(A.GetActive({ char = char, region = "eu" })) do
      if b.itemID == (itemID or 42) then qty, total = qty + b.remainingQty, total + b.remainingTotal end
    end
    return qty, total
  end

  local function claim(char, shared, now, forever)
    return A.Claim({ char = char, region = "eu", forever = forever == true }, shared, now or SENT + 60)
  end

  local function batchesOf(char)
    local out = {}
    for _, b in ipairs(db.acquisitions) do if b.character == char then out[#out + 1] = b end end
    return out
  end

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    A = GC.Acquisitions
    db = { ledger = {} }
    A.Init(db)
  end)

  describe("Park", function()
    it("moves the oldest units first, one lot per source batch with its own key, date and source", function()
      buy({ acquiredAt = 200, total = 2000, source = "goldcap" })
      buy({ acquiredAt = 100, total = 1000 })
      local r = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:42", count = 15 } } }))
      assert.are.equal("parked", r.status)
      assert.are.equal(2, #r.lots)
      local first, second = r.lots[1], r.lots[2]
      assert.are.same({ 10, 1000, 100, "auction_house" }, { first.qty, first.total, first.acquiredAt, first.source })
      assert.are.same({ 5, 1000, 200, "goldcap" }, { second.qty, second.total, second.acquiredAt, second.source })
      assert.are_not.equal(first.key, second.key)
      for _, lot in ipairs(r.lots) do
        assert.are.same({ THORA, "Ysolde", "eu", 42, "commodity:42", SENT },
          { lot.from, lot.to, lot.region, lot.itemID, lot.positionKey, lot.at })
      end
      assert.are.same({ 5, 1000 }, { held(THORA) })
      assert.are.equal(2, #db.acquisitionTransfers.lots)
    end)

    it("writes no ledger row and no realized row", function()
      buy()
      A.Park(send())
      assert.are.same({}, db.ledger)
      assert.are.same({}, db.acquisitionRealized)
    end)

    it("moves nothing the second time the same send is parked", function()
      buy()
      local first = A.Park(send())
      local again = A.Park(send())
      assert.are.equal("parked", first.status)
      assert.are.equal("duplicate", again.status)
      assert.are.same({}, again.lots)
      assert.are.same({ 5, 500 }, { held(THORA) })
      assert.are.equal(1, #db.acquisitionTransfers.lots)
      assert.are.same({}, db.acquisitionTransfers.refused)
    end)

    it("refuses a second Consume under the same key, with the books as they were", function()
      buy()
      local key = "send\1eu\1" .. THORA .. "\1" .. SENT .. "\1" .. "1\1commodity:42"
      assert.is_table(A.Consume("commodity:42", 3, key, SENT, { char = THORA, region = "eu" }))
      assert.is_nil(A.Consume("commodity:42", 3, key, SENT, { char = THORA, region = "eu" }))
      assert.are.same({ 7, 700 }, { held(THORA) })
    end)

    it("tells two sends in one second apart by their number", function()
      buy()
      assert.are.equal("parked", A.Park(send({ seq = 1 })).status)
      assert.are.equal("parked", A.Park(send({ seq = 2 })).status)
      assert.are.same({ 0, 0 }, { held(THORA) })
    end)

    it("adds up stacks of one key into one move", function()
      buy()
      local r = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:42", count = 3 },
        { itemID = 42, positionKey = "commodity:42", count = 4 } } }))
      assert.are.equal(1, #r.lots)
      assert.are.equal(7, r.lots[1].qty)
    end)

    describe("units on the auction house", function()
      local function listed(itemID, quantity, extra)
        db.ownedLots = db.ownedLots or {}
        local row = { char = THORA, region = "eu", seenAt = SENT - 10, itemID = itemID, quantity = quantity }
        for k, v in pairs(extra or {}) do row[k] = v end
        db.ownedLots[#db.ownedLots + 1] = row
      end

      local cases = {
        -- books, listed, mailed -> moved, why
        { 10, 6, 8, 4, "only what the books hold beyond the listed units" },
        { 10, 0, 8, 8, "nothing listed" },
        { 10, 10, 3, 0, "everything listed" },
        { 10, 2, 20, 8, "more mailed than the books hold" },
      }
      for _, c in ipairs(cases) do
        it(("%d on the books, %d listed, %d mailed: %d move (%s)"):format(c[1], c[2], c[3], c[4], c[5]), function()
          buy({ quantity = c[1], total = c[1] * 100 })
          if c[2] > 0 then listed(42, c[2]) end
          local r = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:42", count = c[3] } } }))
          local moved = 0
          for _, lot in ipairs(r.lots) do moved = moved + lot.qty end
          assert.are.equal(c[4], moved)
          if c[4] == 0 then assert.are.equal("listed", r.refused[1].reason) end
        end)
      end

      it("does not count a listing that ran out or was cancelled before the send", function()
        buy()
        listed(42, 4, { expiresAt = SENT - 1 })
        listed(42, 3, { cancelledAt = SENT - 5 })
        local r = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:42", count = 10 } } }))
        assert.are.equal(10, r.lots[1].qty)
      end)

      -- The roster names the item, not the version: the listed unit may be the very version mailed,
      -- and its sale would then find nothing on the books. Every version of the item counts it.
      it("counts the item's listed units against each of its versions", function()
        buy({ itemID = 7, positionKey = "item:7:20:101:0", quantity = 1, total = 500 })
        buy({ itemID = 7, positionKey = "item:7:20:102:0", quantity = 2, total = 1800, acquiredAt = 150 })
        listed(7, 1)
        local one = A.Park(send({ attachments = { { itemID = 7, positionKey = "item:7:20:101:0", count = 1 } } }))
        assert.are.equal("listed", one.refused[1].reason)
        local other = A.Park(send({ seq = 2, attachments = { { itemID = 7, positionKey = "item:7:20:102:0", count = 2 } } }))
        assert.are.same({ 1, 900 }, { other.lots[1].qty, other.lots[1].total })
        assert.are.same({ 2, 1400 }, { held(THORA, 7) })
      end)
    end)

    describe("an attachment that came without a key", function()
      local function park(itemID)
        return A.Park(send({ attachments = { { itemID = itemID or 42, count = 2 } } }))
      end

      it("takes the item's only key", function()
        buy({ itemID = 7, positionKey = "item:7:20:101:0", quantity = 2, total = 400 })
        local r = park(7)
        assert.are.equal("item:7:20:101:0", r.lots[1].positionKey)
      end)

      local refusals = {
        { "two keys", function()
          buy({ itemID = 7, positionKey = "item:7:20:101:0" })
          buy({ itemID = 7, positionKey = "item:7:20:102:0" })
        end, 7, "ambiguous_position" },
        { "a keyless batch beside a version's key", function()
          buy({ itemID = 7, positionKey = "item:7:20:101:0" })
          buy({ itemID = 7, positionKey = false, evidenceKey = "tx:keyless" })
        end, 7, "ambiguous_position" },
        { "keyless batches alone", function()
          buy({ itemID = 7, positionKey = false, evidenceKey = "tx:keyless" })
        end, 7, "no_key" },
        { "no batch of the item", function() buy() end, 7, "no_cost" },
      }
      for _, c in ipairs(refusals) do
        it(("moves nothing with %s (%s), and keeps why"):format(c[1], c[4]), function()
          c[2]()
          local before = { held(THORA, c[3]) }
          local r = park(c[3])
          assert.are.equal("nothing", r.status)
          assert.are.equal(c[4], r.refused[1].reason)
          assert.are.same(before, { held(THORA, c[3]) })
          assert.are.equal(c[4], db.acquisitionTransfers.refused[1].reason)
        end)
      end

      it("takes the commodity's key beside a keyless batch of it, and draws on both oldest first", function()
        buy({ positionKey = false, evidenceKey = "tx:keyless", acquiredAt = 50, quantity = 1, total = 70 })
        buy({ acquiredAt = 100 })
        local r = park(42)
        assert.are.equal(2, #r.lots)
        assert.are.same({ "commodity:42", 1, 70, 50 }, { r.lots[1].positionKey, r.lots[1].qty, r.lots[1].total, r.lots[1].acquiredAt })
        assert.are.same({ "commodity:42", 1, 100, 100 }, { r.lots[2].positionKey, r.lots[2].qty, r.lots[2].total, r.lots[2].acquiredAt })
      end)
    end)

    it("moves nothing for a key the sender's books do not hold", function()
      buy()
      local r = A.Park(send({ attachments = { { itemID = 7, positionKey = "item:7:20:101:0", count = 1 } } }))
      assert.are.equal("no_cost", r.refused[1].reason)
    end)

    it("refuses an attachment whose key names another item", function()
      buy()
      local r = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:43", count = 1 } } }))
      assert.are.equal("invalid_attachment", r.refused[1].reason)
      assert.are.same({ 10, 1000 }, { held(THORA) })
    end)

    it("moves nothing for a mail addressed to the sender itself", function()
      buy()
      local r = A.Park(send({ to = "thora" }))
      assert.are.equal("nothing", r.status)
      assert.are.equal("self", r.refused[1].reason)
      assert.are.same({ 10, 1000 }, { held(THORA) })
    end)

    it("refuses a send it cannot read, and makes no store for it", function()
      buy()
      for _, broken in ipairs({ { "seq" }, { "seq", 0 }, { "at", "now" }, { "from", "" }, { "to" }, { "region" },
          { "attachments" } }) do
        local s = send()
        s[broken[1]] = broken[2]
        assert.are.equal("invalid", A.Park(s).status, broken[1])
      end
      assert.is_nil(db.acquisitionTransfers)
      assert.are.same({ 10, 1000 }, { held(THORA) })
    end)

    it("leaves a store a newer GoldCap wrote as it is, and moves nothing", function()
      buy()
      db.acquisitionTransfers = { v = 2, whatever = true }
      assert.are.equal("invalid", A.Park(send()).status)
      assert.are.same({ v = 2, whatever = true }, db.acquisitionTransfers)
      assert.are.same({ 10, 1000 }, { held(THORA) })
    end)

    it("drops lots, marks and refusals older than 90 days, and keeps the newest past each cap", function()
      buy({ quantity = 1000, total = 100000 })
      A.Park(send({ at = SENT - 91 * DAY }))
      A.Park(send({ at = SENT - 91 * DAY, seq = 2, to = "thora" }))
      db.acquisitionTransfers.claimed["old"] = SENT - 91 * DAY
      db.acquisitionTransfers.claimed["new"] = SENT - DAY
      A.Park(send())
      assert.are.equal(1, #db.acquisitionTransfers.lots)
      assert.are.equal(SENT, db.acquisitionTransfers.lots[1].at)
      assert.are.same({ new = SENT - DAY }, db.acquisitionTransfers.claimed)
      assert.are.same({}, db.acquisitionTransfers.refused)

      local max = A.TRANSFERS.MAX_LOTS
      for i = 1, max + 3 do A.Park(send({ seq = 10 + i, attachments = { { itemID = 42, positionKey = "commodity:42", count = 1 } } })) end
      assert.are.equal(max, #db.acquisitionTransfers.lots)
    end)
  end)

  describe("Claim", function()
    local function parkAndGet(overrides)
      buy({ acquiredAt = 100, total = 1000, source = "goldcap" })
      return A.Park(send(overrides)).lots
    end

    it("books the lot as a batch of the receiver's own, at the cost, date and source it carried", function()
      local lots = parkAndGet()
      local r = claim(YSOLDE)
      assert.are.equal(1, #r.claimed)
      local mine = batchesOf(YSOLDE)
      assert.are.equal(1, #mine)
      local b = mine[1]
      assert.are.same({ 42, "commodity:42", 5, 500, 100, "goldcap", "eu", lots[1].key },
        { b.itemID, b.positionKey, b.originalQty, b.originalTotal, b.acquiredAt, b.source, b.region, b.transferKey })
      assert.is_true(b.evidenceKeys[lots[1].key])
      assert.are.same({}, db.acquisitionTransfers.lots)
      assert.are.equal(SENT, db.acquisitionTransfers.claimed[lots[1].key])
    end)

    it("moves the cost once: the sender's and the receiver's books add up to the purchase", function()
      parkAndGet()
      claim(YSOLDE)
      local q1, t1 = held(THORA)
      local q2, t2 = held(YSOLDE)
      assert.are.same({ 5, 500, 5, 500 }, { q1, t1, q2, t2 })
    end)

    it("books nothing the second time, nor for the same lot offered again from a shared file", function()
      local lots = parkAndGet()
      claim(YSOLDE)
      assert.are.same({}, claim(YSOLDE).claimed)
      assert.are.same({}, claim(YSOLDE, lots).claimed)
      assert.are.equal(1, #batchesOf(YSOLDE))
    end)

    it("makes one batch of a lot it reads in its own save and in a shared file at once", function()
      local lots = parkAndGet()
      local copy = {}
      for k, v in pairs(lots[1]) do copy[k] = v end
      local r = claim(YSOLDE, { copy })
      assert.are.equal(1, #r.claimed)
      assert.are.equal(1, #batchesOf(YSOLDE))
    end)

    it("claims a lot only from a shared file, from another account's save", function()
      local lots = parkAndGet()
      db.acquisitionTransfers = nil
      local r = claim(YSOLDE, lots)
      assert.are.equal(1, #r.claimed)
      assert.are.equal(1, #batchesOf(YSOLDE))
      assert.are.equal(SENT, db.acquisitionTransfers.claimed[lots[1].key])
    end)

    it("does not book a hand-entered lot again after the receiver removed its batch", function()
      buy({ source = "manual", evidenceKey = "manual:1" })
      local lots = A.Park(send()).lots
      claim(YSOLDE)
      local batch = batchesOf(YSOLDE)[1]
      assert.are.equal("manual", batch.source)
      assert.is_true(A.RemoveManual(batch.id))
      assert.are.same({}, claim(YSOLDE, lots).claimed)
      assert.are.same({}, batchesOf(YSOLDE))
    end)

    it("hands back the batch it made when the mark is gone but the batch stands", function()
      local lots = parkAndGet()
      claim(YSOLDE)
      db.acquisitionTransfers.claimed = {}
      local r = claim(YSOLDE, lots)
      assert.are.equal(1, #r.claimed)
      assert.are.equal(1, #batchesOf(YSOLDE))
    end)

    local others = {
      { "another character", function() return claim(BRANN) end },
      { "the sender", function() return claim(THORA) end },
      { "another region", function() return A.Claim({ char = YSOLDE, region = "us" }, nil, SENT + 60) end },
      { "a lot older than 90 days", function() return claim(YSOLDE, nil, SENT + 91 * DAY) end },
    }
    for _, c in ipairs(others) do
      it("leaves the lot alone for " .. c[1], function()
        parkAndGet()
        assert.are.same({}, c[2]().claimed)
        assert.are.equal(1, #batchesOf(THORA))
        assert.are.same({}, batchesOf(YSOLDE))
      end)
    end

    it("leaves the lot parked while no character claims it", function()
      parkAndGet()
      claim(BRANN)
      assert.are.equal(1, #db.acquisitionTransfers.lots)
      assert.are.same({ 5, 500 }, { held(THORA) })
    end)

    it("marks a lot whose cost floors to nothing, and books no batch for it", function()
      buy({ quantity = 1000, total = 1 })
      local lots = A.Park(send({ attachments = { { itemID = 42, positionKey = "commodity:42", count = 1 } } })).lots
      assert.are.equal(0, lots[1].total)
      local r = claim(YSOLDE)
      assert.are.equal(1, #r.claimed)
      assert.is_nil(r.claimed[1].batchID)
      assert.are.same({}, batchesOf(YSOLDE))
      assert.are.same({}, db.acquisitionTransfers.lots)
    end)

    it("puts the units into the receiver's FIFO at their purchase date", function()
      parkAndGet()
      buy({ character = YSOLDE, acquiredAt = 500, total = 3000, evidenceKey = "tx:ysolde" })
      claim(YSOLDE)
      local plan = A.Allocate(A.GetActive({ char = YSOLDE, region = "eu" }), 6)
      assert.are.same({ 5, 500 }, { plan.allocations[1].quantity, plan.allocations[1].cost })
      assert.are.same({ 1, 300 }, { plan.allocations[2].quantity, plan.allocations[2].cost })
    end)

    it("keeps a purchase mail of the same item, quantity and total apart from a claimed batch", function()
      parkAndGet()
      claim(YSOLDE)
      local batch, isNew = A.ReconcileBuy({ kind = "buy", source = "mail", key = "mail:ysolde:1", itemID = 42,
        itemName = "Leaf", qty = 5, total = 500, at = SENT + 120, char = YSOLDE, region = "eu" })
      assert.is_true(isNew)
      assert.is_nil(batch.transferKey)
      assert.are.equal(2, #batchesOf(YSOLDE))
      assert.are.same({ 10, 1000 }, { held(YSOLDE) })
    end)

    it("refuses lots it cannot read and lots of an unknown source", function()
      parkAndGet()
      local good = db.acquisitionTransfers.lots[1]
      local broken = {}
      for _, change in ipairs({ { source = "gift" }, { qty = 0 }, { positionKey = "commodity:43" }, { key = "" } }) do
        local lot = {}
        for k, v in pairs(good) do lot[k] = v end
        for k, v in pairs(change) do lot[k] = v end
        lot.key = change.key or (good.key .. tostring(#broken))
        broken[#broken + 1] = lot
      end
      db.acquisitionTransfers.lots = {}
      assert.are.same({}, claim(YSOLDE, broken).claimed)
    end)

    describe("WoW: Forever", function()
      local ILSA, VORNE = "Ilsa Vorn-6949", "Ilsa Vorne-6946"

      it("claims by the full name on any server number, and not by a first name alone", function()
        buy({ character = ILSA })
        A.Park(send({ from = ILSA, to = "Ilsa Vorne", forever = true }))
        A.Park(send({ from = ILSA, to = "Ilsa", forever = true, seq = 2 }))
        local r = claim(VORNE, nil, nil, true)
        assert.are.equal(1, #r.claimed)
        assert.are.same({ 5, 500 }, { held(VORNE) })
        assert.are.equal(1, #db.acquisitionTransfers.lots)
        assert.are.equal("Ilsa", db.acquisitionTransfers.lots[1].to)
      end)

      it("claims nothing while its own key has no surname yet, and claims once it has", function()
        buy({ character = ILSA })
        A.Park(send({ from = ILSA, to = "Ilsa Vorne", forever = true }))
        assert.are.same({}, claim("Ilsa-6946", nil, nil, true).claimed)
        assert.are.equal(1, #claim(VORNE, nil, nil, true).claimed)
      end)
    end)
  end)
end)
