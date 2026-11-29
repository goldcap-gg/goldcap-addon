local helper = require("spec.spec_helper")
local Mailbox = require("spec.support.mail_inbox")

-- WoW: Forever's gear flips (Core/ForeverGearFlips.lua) at the mailbox: the ledger's inbox scan
-- (Core/Ledger.lua's ScanInbox) reads a sale of the piece, and the record of it ends, so the next
-- piece of the item may be offered. A sale by another character, or of a piece sold before this
-- one was bought, leaves it.
describe("gear flips at the mailbox", function()
  local GC, db, box
  local CONTEXT = { char = "Aya-Firemaw", region = "eu" }
  local SUBJECTS = { expired = "Auction expired: %s", cancelled = "Auction cancelled: %s", outbid = "Outbid on %s" }

  local function sale(name)
    return { sender = "Auction House", subject = "Auction successful: " .. name, money = 1805000, auction = true,
      daysLeft = 30, invoice = { invoiceType = "seller", itemName = name, bid = 1900000, buyout = 1900000, count = 1 } }
  end

  local function scan(context, now)
    local api = box.api
    return GC.Ledger.ScanInbox({ GetInboxNumItems = api.GetInboxNumItems, GetInboxHeaderInfo = api.GetInboxHeaderInfo,
      GetInboxInvoiceInfo = api.GetInboxInvoiceInfo, GetInboxItem = api.GetInboxItem, noInvoiceSubjects = SUBJECTS },
      context, now, true)
  end

  before_each(function()
    GC = helper.loadModule("Core/Ledger.lua")
    db = {}
    GC.Ledger.Init(db)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/SoldView.lua", GC)
    GC.Acquisitions.Init(db)
    GC.ForeverScan = { Root = function() return db end }
    helper.loadModule("Core/ForeverGearFlips.lua", GC)
    GC.Acquisitions.RecordPost("item:30001:60:0:0", 30001, "Gleaming Blade", CONTEXT.char, CONTEXT.region, 1, 950)
  end)

  it("ends the record of a piece when its sale is read", function()
    GC.ForeverGearFlips.Record(CONTEXT.char, 30001, 1900000, 5, 900)
    box = Mailbox.new({ sale("Gleaming Blade") })
    scan(CONTEXT, 1000)
    assert.is_nil(GC.ForeverGearFlips.Live(CONTEXT.char, 30001, 1000))
  end)

  it("leaves the record of a piece bought after the sale was read", function()
    box = Mailbox.new({ sale("Gleaming Blade") })
    scan(CONTEXT, 1000)
    GC.ForeverGearFlips.Record(CONTEXT.char, 30001, 1900000, 5, 1100)
    scan(CONTEXT, 1200)
    assert.is_not_nil(GC.ForeverGearFlips.Live(CONTEXT.char, 30001, 1200))
  end)
end)
