local helper = require("spec.spec_helper")
local Mailbox = require("spec.support.mail_inbox")

-- A full mailbox is scanned on MAIL_SHOW and again on every MAIL_INBOX_UPDATE, and each pass offers
-- every sale in it to the purchase books again. A pass reads those books once, however many sales
-- already recorded wait in the inbox, and books every sale exactly as reading them one by one did.
describe("Ledger inbox pass", function()
  local GC, db, context

  local function sale(name, total, qty)
    qty = qty or 1
    return { sender = "Auction House", subject = "Auction successful: " .. name, auction = true, daysLeft = 29,
      money = total, invoice = { invoiceType = "seller", itemName = name, bid = total, buyout = total, count = qty } }
  end

  local function buy(name, itemID, total, qty)
    qty = qty or 1
    return { sender = "Auction House", subject = "Auction won: " .. name, auction = true, daysLeft = 29,
      invoice = { invoiceType = "buyer", itemName = name, bid = total, buyout = total, count = qty },
      items = { [1] = { name = name, itemID = itemID, count = qty } } }
  end

  local function position(itemID, name, quantity, unit, n)
    local positionKey = ("commodity:%d"):format(itemID)
    assert.truthy(GC.Acquisitions.Record({ source = "auction_house", itemID = itemID, positionKey = positionKey,
      itemName = name, quantity = quantity, total = quantity * 10, acquiredAt = 100 + n,
      evidenceKey = "buy:" .. itemID .. ":" .. n, character = context.char, region = context.region }))
    assert.truthy(GC.Acquisitions.RecordPost(positionKey, itemID, name, context.char, context.region,
      quantity, 200 + n, unit))
    return positionKey
  end

  -- The positions the booked sales drew on, in the order they were booked.
  local function realizedKeys()
    local keys = {}
    for _, row in ipairs(db.acquisitionRealized) do keys[#keys + 1] = row.positionKey end
    return keys
  end

  local function fresh()
    GC = helper.loadModule("Core/Acquisitions.lua")
    helper.loadModule("Core/Ledger.lua", GC)
    db = {}
    GC.Acquisitions.Init(db)
    GC.Ledger.Init(db)
    context = { char = "Belarsa-Dentarg", region = "eu" }
  end

  before_each(fresh)

  -- The books every pass reads, counted through the functions a sale is matched with: the batches
  -- held (GetActive) and the scope of each batch and activity record (ScopeKey). The second pass is
  -- an opening one, which offers every mail again: one that finds nothing new offers none
  -- ("a pass with nothing new" below).
  local function passReads(waiting)
    fresh()
    for n = 1, 30 do position(1000 + n, "Held Ore " .. n, 5, 40 + n, n) end
    local rows = {}
    for n = 1, waiting do rows[#rows + 1] = sale("Looted Cloth " .. n, 500 + n) end
    local box = Mailbox.new(rows)
    assert.equal(waiting, GC.Ledger.ScanInbox(box.api, context, 1000, true))

    local reads = 0
    local getActive, scopeKey = GC.Acquisitions.GetActive, GC.Acquisitions.ScopeKey
    GC.Acquisitions.GetActive = function(...) reads = reads + 1 return getActive(...) end
    GC.Acquisitions.ScopeKey = function(...) reads = reads + 1 return scopeKey(...) end
    assert.equal(0, GC.Ledger.ScanInbox(box.api, context, 1002, true))
    GC.Acquisitions.GetActive, GC.Acquisitions.ScopeKey = getActive, scopeKey
    assert.same({}, realizedKeys())
    return reads
  end

  it("reads the purchase books once a pass, however many recorded sales wait in the inbox", function()
    local few = passReads(3)
    local many = passReads(60)
    assert.is_true(few > 0)
    assert.equal(few, many)
  end)

  -- Two positions under one name. The first sale's price was listed on the second position only, so
  -- it takes that one, whole; the next sale's price was listed on neither, and with the second
  -- position spent in this same pass the first is the only one left to take it.
  it("matches a later sale of the pass against the books an earlier sale of it left", function()
    local first = position(1, "Shared Ore", 1, 100, 1)
    local second = position(2, "Shared Ore", 1, 200, 2)
    local box = Mailbox.new({ sale("Shared Ore", 200), sale("Shared Ore", 7) })
    GC.Ledger.ScanInbox(box.api, context, 1000, true)
    assert.same({ second, first }, realizedKeys())
    -- The next pass finds both booked.
    GC.Ledger.ScanInbox(box.api, context, 1002, false)
    assert.same({ second, first }, realizedKeys())
  end)

  -- A buy mail read earlier in the same pass turns a pending purchase into stock of the position the
  -- sale after it in the inbox draws on.
  it("matches a sale against stock a buy mail earlier in the same pass booked", function()
    local positionKey = "commodity:42"
    assert.truthy(GC.Acquisitions.RecordPending({ itemID = 42, positionKey = positionKey, itemName = "Copper Ore",
      quantity = 1, completedAt = 900, character = context.char, region = context.region,
      reason = "awaiting_mail", evidenceKey = "snipe:42" }))
    assert.truthy(GC.Acquisitions.RecordPost(positionKey, 42, "Copper Ore", context.char, context.region, 1, 800, 50))
    local box = Mailbox.new({ sale("Looted Cloth", 300), buy("Copper Ore", 42, 30), sale("Copper Ore", 50) })
    GC.Ledger.ScanInbox(box.api, context, 1000, true)
    assert.same({ positionKey }, realizedKeys())
  end)

  -- A sale no stock was found for is matched once a purchase of it is booked between two passes.
  it("matches a waiting sale once its purchase is booked between passes", function()
    local box = Mailbox.new({ sale("Tin Ore", 60) })
    GC.Ledger.ScanInbox(box.api, context, 1000, true)
    GC.Ledger.ScanInbox(box.api, context, 1002, false)
    assert.same({}, realizedKeys())
    local positionKey = position(43, "Tin Ore", 2, 60, 3)
    GC.Ledger.ScanInbox(box.api, context, 1004, false)
    assert.same({ positionKey }, realizedKeys())
  end)

  -- "Open all" takes one mail per MAIL_INBOX_UPDATE (the owner's save, 2026-12-11: 52 passes of
  -- ~30 ms over a 49-mail inbox, each one naming every sale and offering it to the books again,
  -- over 5000 ledger rows and every purchase record). A pass that finds only the mails the last
  -- pass wrote, fewer of them and none changed, with the books and the ledger as that pass left
  -- them, has nothing to name, write or match: it offers nothing.
  describe("a pass with nothing new", function()
    local offered

    local function count()
      offered = 0
      local saleItemID, getActive = GC.Acquisitions.SaleItemID, GC.Acquisitions.GetActive
      GC.Acquisitions.SaleItemID = function(...) offered = offered + 1 return saleItemID(...) end
      GC.Acquisitions.GetActive = function(...) offered = offered + 1 return getActive(...) end
    end

    local function inbox()
      for n = 1, 3 do position(1000 + n, "Held Ore " .. n, 5, 40 + n, n) end
      local box = Mailbox.new({ sale("Looted Cloth 1", 501), sale("Looted Cloth 2", 502), sale("Looted Cloth 3", 503) })
      assert.equal(3, GC.Ledger.ScanInbox(box.api, context, 1000, true))
      count()
      return box
    end

    it("offers nothing once a mail is taken", function()
      local box = inbox()
      box.api.TakeInboxMoney(1)
      box:advance()
      assert.equal(2, box:rowCount())
      assert.equal(0, GC.Ledger.ScanInbox(box.api, context, 1002, false))
      assert.equal(0, offered)
    end)

    -- The owner's save, 2026-12-11: a bought item taken from its mail leaves the mail in the inbox
    -- one update longer with nothing attached, so the id read off the attachment is gone. The row
    -- keeps its own (a missing id overwrites nothing): 17 of 44 passes still cost ~27 ms, each one
    -- the update an item was taken in.
    it("offers nothing when a bought item is taken and its mail stays a moment empty", function()
      for n = 1, 3 do position(1000 + n, "Held Ore " .. n, 5, 40 + n, n) end
      local box = Mailbox.new({ buy("Copper Ore", 42, 30), sale("Looted Cloth 1", 501) })
      GC.Ledger.ScanInbox(box.api, context, 1000, true)
      count()
      box:row(1).items = {}
      assert.equal(0, GC.Ledger.ScanInbox(box.api, context, 1002, false))
      assert.equal(0, offered)
    end)

    it("offers every mail again when a new one arrives", function()
      local box = inbox()
      box:addRow(sale("Looted Cloth 4", 504))
      assert.equal(1, GC.Ledger.ScanInbox(box.api, context, 1002, false))
      assert.is_true(offered >= 4)
    end)

    it("offers every mail again on the pass that opens the mailbox", function()
      local box = inbox()
      GC.Ledger.ScanInbox(box.api, context, 1002, true)
      assert.is_true(offered >= 3)
    end)

    it("books a pending sale the pass its money lands, with nothing else new", function()
      local positionKey = position(44, "Iron Ore", 1, 70, 4)
      local pending = sale("Iron Ore", 70)
      pending.invoice.invoiceType = "seller_temp_invoice"
      local box = Mailbox.new({ pending, sale("Looted Cloth", 300) })
      GC.Ledger.ScanInbox(box.api, context, 1000, true)
      assert.same({}, realizedKeys())
      box:refreshNow({ sale("Iron Ore", 70), sale("Looted Cloth", 300) })
      GC.Ledger.ScanInbox(box.api, context, 1002, false)
      assert.same({ positionKey }, realizedKeys())
    end)
  end)

  -- The ledger is full: a new mail read first in a pass evicts the oldest row, and the mail read
  -- after it, recorded on the last pass, still updates its own row and no other.
  it("keeps each mail on its own row when a new mail evicts one in the same pass", function()
    local max = GC.Ledger.MAX_ENTRIES
    GC.Ledger.MAX_ENTRIES = 3
    db.ledger[1] = { key = "old:1", kind = "buy", source = "manual", itemName = "Old One", at = 1 }
    db.ledger[2] = { key = "old:2", kind = "buy", source = "manual", itemName = "Old Two", at = 2 }
    local box = Mailbox.new({ sale("Linen Cloth", 80) })
    assert.equal(1, GC.Ledger.ScanInbox(box.api, context, 1000, true))
    box:refreshNow({ sale("Wool Cloth", 90) })
    local created = GC.Ledger.ScanInbox(box.api, context, 1002, false)
    GC.Ledger.MAX_ENTRIES = max
    assert.equal(1, created)
    local names, keys = {}, {}
    for _, row in ipairs(db.ledger) do
      names[#names + 1] = row.itemName
      assert.is_nil(keys[row.key])
      keys[row.key] = true
    end
    assert.same({ "Old Two", "Linen Cloth", "Wool Cloth" }, names)
  end)
end)
