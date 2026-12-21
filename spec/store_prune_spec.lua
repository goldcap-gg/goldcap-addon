local helper = require("spec.spec_helper")

-- The login's housekeeping (GC.Ledger.PruneOccurrences, GC.Acquisitions.Prune): what no mail and no
-- ledger row can ask about any more leaves the save, and nothing that left ever comes back. A player
-- who buys a thousand items a night kept every purchase, every mail's occurrence and every sale's
-- realized row for good.
describe("the login's housekeeping", function()
  local DAY = 86400
  local T0 = 1800000000
  local GC, db, context, maxEntries

  local function boughtMail(itemID, name, total)
    return { sender = "Auction House", subject = "Auction won: " .. name, daysLeft = 30,
      invoice = { invoiceType = "buyer", itemName = name, playerName = "Seller", bid = total, buyout = total,
        deposit = 0, consignment = 0, moneyDelay = 0, etaHour = 0, etaMin = 0, count = 1, commerceAuction = true },
      item = { name = name, itemID = itemID } }
  end

  local function apiFor(mails)
    return {
      GetInboxNumItems = function() return #mails end,
      GetInboxHeaderInfo = function(i)
        local m = mails[i]
        if not m then return nil end
        return nil, nil, m.sender, m.subject, 0, 0, m.daysLeft, m.item ~= nil, false, false, false, m.canReply
      end,
      GetInboxInvoiceInfo = function(i)
        local inv = mails[i] and mails[i].invoice
        if not inv then return nil end
        return inv.invoiceType, inv.itemName, inv.playerName, inv.bid, inv.buyout, inv.deposit,
          inv.consignment, inv.moneyDelay, inv.etaHour, inv.etaMin, inv.count, inv.commerceAuction
      end,
      GetInboxItem = function(i)
        local it = mails[i] and mails[i].item
        if not it then return nil end
        return it.name, it.itemID
      end,
    }
  end

  -- A mail that is no auction house's, so a scan of it alone is a whole inbox without the others.
  local letter = { sender = "Guildmate", subject = "Hello", daysLeft = 30, canReply = true, invoice = {} }

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    helper.loadModule("Core/Ledger.lua", GC)
    db = {}
    GC.Acquisitions.Init(db)
    GC.Ledger.Init(db)
    context = { char = "Belarsa-Dentarg", region = "eu" }
    GC.Ledger.Context = function() return context end
    maxEntries = GC.Ledger.MAX_ENTRIES
  end)

  after_each(function() GC.Ledger.MAX_ENTRIES = maxEntries end)

  local function prune(now)
    local occurrences = GC.Ledger.PruneOccurrences(now)
    local batches, realized = GC.Acquisitions.Prune(GC.Ledger.GetEntries(), now)
    return occurrences, batches, realized
  end

  -- What a login does with the ledger: books every bought row it has no batch for.
  local function login()
    GC.Acquisitions.MigrateLegacy({}, GC.Ledger.GetEntries())
  end

  -- Bought, looted (the inbox read whole without it), disenchanted and written off, then pushed out
  -- of the ledger by a hundred newer rows.
  local function boughtAndGone()
    assert.equal(1, GC.Ledger.ScanInbox(apiFor({ boughtMail(7001, "Bracers", 500) }), context, T0))
    GC.Ledger.ScanInbox(apiFor({ letter }), context, T0 + 60)
    assert.is_false(db.mailOccurrences[1].present)
    assert.equal(1, GC.Acquisitions.WriteOff(7001, 1, T0 + 4 * DAY, context))
    return GC.Acquisitions.GetAll()[1]
  end

  local function pushOut(rows)
    GC.Ledger.MAX_ENTRIES = rows
    for i = 1, rows do
      GC.Ledger.Append({ key = "filler:" .. i, kind = "gold", source = "test", at = T0 + 5 * DAY + i })
    end
  end

  it("drops a finished purchase once neither the ledger nor the inbox carries it, for good", function()
    local batch = boughtAndGone()
    local goneKey = next(batch.consumedEvidenceKeys)
    pushOut(100)
    local occurrences, batches = prune(T0 + 6 * DAY)
    assert.equal(1, occurrences)
    assert.equal(1, batches)
    assert.same({}, GC.Acquisitions.GetAll())
    assert.same({}, db.mailOccurrences)
    assert.is_nil(db.acquisitionConsumptionEvidence[goneKey])
    login()
    assert.same({}, GC.Acquisitions.GetAll())
  end)

  it("keeps a finished purchase while its ledger row is there, and the login finds it", function()
    boughtAndGone()
    local occurrences, batches = prune(T0 + 6 * DAY)
    assert.equal(0, occurrences)
    assert.equal(0, batches)
    login()
    assert.equal(1, #GC.Acquisitions.GetAll())
    assert.equal(0, GC.Acquisitions.GetAll()[1].remainingQty)
  end)

  -- The won mail is still in the inbox, though its row left the ledger: the next visit gives it its
  -- old key back, its row returns, and the purchase it books is the one already there.
  it("keeps a purchase and its occurrence while the mail is still in the inbox", function()
    local mails = { boughtMail(7001, "Bracers", 500) }
    GC.Ledger.ScanInbox(apiFor(mails), context, T0)
    assert.equal(1, GC.Acquisitions.WriteOff(7001, 1, T0 + 4 * DAY, context))
    pushOut(100)
    local occurrences, batches = prune(T0 + 6 * DAY)
    assert.equal(0, occurrences)
    assert.equal(0, batches)
    GC.Ledger.MAX_ENTRIES = maxEntries
    mails[1].daysLeft = 30 - (6 * DAY + 10) / DAY
    assert.equal(1, GC.Ledger.ScanInbox(apiFor(mails), context, T0 + 6 * DAY + 10))
    assert.equal(1, #GC.Acquisitions.GetAll())
    assert.equal(0, GC.Acquisitions.GetAll()[1].remainingQty)
  end)

  -- Past its expiry a mail is in no inbox, whatever the last scan said.
  it("drops an occurrence a day past its mail's expiry", function()
    GC.Ledger.ScanInbox(apiFor({ boughtMail(7001, "Bracers", 500) }), context, T0)
    pushOut(100)
    assert.equal(0, (prune(T0 + 30 * DAY)))
    assert.equal(1, (prune(T0 + 31 * DAY + 1)))
  end)

  it("keeps a purchase two days, and one that still holds units", function()
    GC.Ledger.ScanInbox(apiFor({ boughtMail(7001, "Bracers", 500) }), context, T0)
    GC.Ledger.ScanInbox(apiFor({ boughtMail(7002, "Gloves", 700) }), context, T0 + 1)
    GC.Ledger.ScanInbox(apiFor({ letter }), context, T0 + 60)
    assert.equal(1, GC.Acquisitions.WriteOff(7001, 1, T0 + DAY, context))
    pushOut(100)
    local _, batches = prune(T0 + 2 * DAY - 1)
    assert.equal(0, batches)
    _, batches = prune(T0 + 2 * DAY)
    assert.equal(1, batches)
    assert.equal(7002, GC.Acquisitions.GetAll()[1].itemID)
  end)

  -- A sale still in the ledger reads where its stock came from off the batches it drew on.
  it("keeps a purchase a sale in the ledger drew on", function()
    local batch = GC.Acquisitions.Record({ source = "goldcap", itemID = 42, positionKey = "commodity:42", quantity = 1,
      total = 100, acquiredAt = T0, evidenceKey = "deal:1", character = context.char, region = context.region })
    assert.truthy(GC.Acquisitions.Consume("commodity:42", 1, "sale:1", T0 + 1, context))
    GC.Ledger.Append({ key = "sale:1", kind = "sale", source = "mail", at = T0 + 1, char = context.char, region = "eu" })
    GC.Acquisitions.Record({ source = "goldcap", itemID = 42, positionKey = "commodity:42", quantity = 1,
      total = 100, acquiredAt = T0 + 2, evidenceKey = "deal:2", character = context.char, region = context.region })
    assert.truthy(GC.Acquisitions.Consume("commodity:42", 1, "sale:2", T0 + 3, context))
    local batches = GC.Acquisitions.Prune(GC.Ledger.GetEntries(), T0 + 9 * DAY)
    assert.equal(0, batches)
    assert.equal(batch, GC.Acquisitions.GetAll()[1])
    assert.same({ "goldcap" }, GC.Acquisitions.SourcesOf("sale:1"))
  end)

  -- The newest finished batch of a version tells the version of what is bought elsewhere.
  it("keeps the newest finished batch of each version a character bought", function()
    for i = 1, 3 do
      GC.Acquisitions.Record({ source = "goldcap", itemID = 42, positionKey = "item:42:600:0:0", quantity = 1,
        total = 100, acquiredAt = T0 + i, evidenceKey = "deal:" .. i, character = context.char, region = "eu" })
    end
    assert.truthy(GC.Acquisitions.Consume("item:42:600:0:0", 3, "sale:x", T0 + 10, context))
    local batches = GC.Acquisitions.Prune({}, T0 + 9 * DAY)
    assert.equal(2, batches)
    local left = GC.Acquisitions.GetAll()
    assert.equal(1, #left)
    assert.equal(T0 + 3, left[1].acquiredAt)
    assert.same({ { itemID = 42, positionKey = "item:42:600:0:0" } }, GC.Acquisitions.GetIdentityEvidence(context))
    -- The sale's key stays: a sale mail read again books nothing twice.
    assert.is_true(db.acquisitionConsumptionEvidence["sale:x"])
  end)

  it("keeps the batches of a hand repair and of a mail between characters", function()
    local repaired = GC.Acquisitions.Record({ source = "manual", itemID = 42, quantity = 1, total = 100,
      acquiredAt = T0, character = context.char, region = "eu" })
    repaired.repairedPendingID = "pending:1"
    repaired.remainingQty, repaired.remainingTotal = 0, 0
    local claimed = GC.Acquisitions.Record({ source = "auction_house", itemID = 43, quantity = 1, total = 100,
      acquiredAt = T0, transferKey = "send:1", character = context.char, region = "eu" })
    claimed.remainingQty, claimed.remainingTotal = 0, 0
    local batches = GC.Acquisitions.Prune({}, T0 + 9 * DAY)
    assert.equal(0, batches)
  end)

  it("drops a sale's realized row once the ledger no longer has the sale, not a merchant sale's", function()
    db.acquisitionRealized = {
      { evidenceKey = "sale:old", at = T0 },
      { evidenceKey = "sale:new", at = T0 + 1 },
      { evidenceKey = "vendorsale:1", at = T0 + 2, source = "vendor_sale" },
    }
    GC.Ledger.Append({ key = "sale:new", kind = "sale", source = "mail", at = T0 + 1, char = context.char, region = "eu" })
    local _, realized = GC.Acquisitions.Prune(GC.Ledger.GetEntries(), T0 + 9 * DAY)
    assert.equal(1, realized)
    assert.same({ "sale:new", "vendorsale:1" }, { db.acquisitionRealized[1].evidenceKey, db.acquisitionRealized[2].evidenceKey })
    assert.is_nil(db.acquisitionRealized[3])
  end)
end)
