local helper = require("spec.spec_helper")

describe("Sell positions", function()
  local GC
  local context = { char = "A-R", region = "eu" }

  local function batch(id, source, qty, total, at, char, region, itemID, positionKey)
    return { id = id, source = source, itemID = itemID or 42, positionKey = positionKey or "commodity:42",
      remainingQty = qty, remainingTotal = total, acquiredAt = at,
      character = char or context.char, region = region or context.region }
  end

  local function lot(positionKey, quantity, unitPrice, auctionID, firstSeenAt)
    return { itemID = 42, positionKey = positionKey or "commodity:42", quantity = quantity,
      unitPrice = unitPrice, auctionID = auctionID, firstSeenAt = firstSeenAt or 1 }
  end

  local function build(args)
    args = args or {}
    args.acquisitions = args.acquisitions or {}
    args.ownedLots = args.ownedLots or {}
    args.quotes = args.quotes or {}
    args.statsByItemID = args.statsByItemID or {}
    args.context = args.context or context
    args.now = args.now or 10
    return GC.SellPositions.Build(args)
  end

  before_each(function()
    GC = helper.loadModule("Core/Acquisitions.lua")
    GC = helper.loadModule("Core/Flips.lua", GC)
    GC = helper.loadModule("Core/QuoteCache.lua", GC)
    GC = helper.loadModule("Core/SellPositions.lua", GC)
  end)

  -- Retail. POST climbs to a rung above the cheapest ask when the queue under it is short, and
  -- the advice then called that very lot undercut and CANCEL offered it: a deposit and one of the
  -- client's throttled cancels a round, for a lot standing where the addon itself put it. Lots
  -- with up to two hours of sales queued under them sold inside a day more often than lots at the
  -- cheapest ask (prod, 2026-11-10: 63-76 in 100 against 54).
  describe("a lot standing on the rung POST would use", function()
    local ladder = {
      { unitPrice = 10000, quantity = 400 }, { unitPrice = 10500, quantity = 300 },
      { unitPrice = 11000, quantity = 300 }, { unitPrice = 12000, quantity = 2000 },
    }
    local function position(listedUnit, sold)
      GC.db = { settings = { sniper = {} } }
      GC = helper.loadModule("Core/CancelQueue.lua", GC)
      return build({
        acquisitions = { batch("acq:1", "goldcap", 50, 50 * 6000, 1) },
        ownedLots = { lot(nil, 50, listedUnit, 901, 5) },
        quotes = { [42] = { unit = 10000, at = 9, levels = ladder } },
        statsByItemID = { [42] = { mv = 12000, sold = sold or 12000, reach = 11000 } },
      })[1]
    end

    it("is held, and is not in the cancel queue", function()
      local p = position(11000)
      assert.equal("hold", p.recommendation.action)
      assert.equal("deposit", p.recommendation.reason)
      local entries, skipped = GC.CancelQueue.Build({ p }, { undercutPct = 0 })
      assert.equal(0, #entries)
      assert.equal("deposit", skipped[1].reason)
    end)

    it("is held on a lower rung of the climb too", function()
      assert.equal("hold", position(10500).recommendation.action)
    end)

    it("is still reposted from above that rung", function()
      local p = position(11500)
      assert.equal("repost", p.recommendation.action)
      assert.equal(1, #GC.CancelQueue.Build({ p }, { undercutPct = 0 }))
    end)

    it("is still reposted when the item sells too slowly for the climb", function()
      assert.equal("repost", position(11000, 1200).recommendation.action)
    end)
  end)

  -- The wiring, not just the capability. The first attempt at this fix worked in a spec that
  -- handed Build raw batches and did nothing at all in the client, because the client's own
  -- call site filters spent batches out before Build ever sees them.
  it("[wiring] the Sell tab actually supplies identity evidence to Build", function()
    local text = helper.sellSource()
    assert.is_truthy(text:find("GC.Acquisitions.GetIdentityEvidence(scope)", 1, true))
    assert.is_truthy(text:find("identityEvidence = identityEvidence", 1, true))
  end)

  -- Owner, 2026-11-23: two listed lots of an English client read in Russian, the name a sale mail
  -- had given their purchase. A listed lot is named by its own link: the client's language now,
  -- and the variant's own name (a suffix), which the item ID's name is not.
  it("names a listed lot by its own link before its purchase record", function()
    local bought = batch("b1", "auction_house", 5, 250, 1)
    bought.itemName = "Простой компресс"
    local listed = lot("commodity:42", 5, 60, 900)
    listed.itemLink = "|cffffffff|Hitem:42::::::::60:::::|h[Simple Compress]|h|r"
    local positions = build({ acquisitions = { bought }, ownedLots = { listed } })
    assert.equal("Simple Compress", positions[1].itemName)
    local suffixed = lot("item:42:0:0:0", 1, 900, 901)
    suffixed.itemLink = "|cff1eff00|Hitem:42::::::1019:::60:::::|h[Foo Helm of the Monkey]|h|r"
    assert.equal("Foo Helm of the Monkey", build({ ownedLots = { suffixed } })[1].itemName)
    -- With no link, the purchase record's name stands.
    assert.equal("Простой компресс", build({ acquisitions = { bought }, ownedLots = { lot("commodity:42", 5, 60, 902) } })[1].itemName)
  end)

  local function activity(positionKey, itemID, itemName, at)
    return { positionKey = positionKey, itemID = itemID or 42, itemName = itemName or "Herb",
      firstSeenAt = at or 1, character = context.char, region = context.region,
      scopeKey = table.concat({ context.region, context.char, positionKey }, "\1") }
  end

  local function sale(itemName, at, pending)
    return { kind = "sale", source = "mail", char = context.char, region = context.region,
      key = "mail:" .. (itemName or "Herb") .. ":" .. tostring(at or 5),
      itemName = itemName or "Herb", at = at or 5, pending = pending, qty = 1 }
  end

  -- A paid sale is the NORMAL end of owning something, not an anomaly. The merge branch used to
  -- require `pending == true`, so every settled sale fell through to a REPAIR_SALE row with no
  -- itemID, no icon and no numbers -- and they accumulate forever, because nothing ever makes a
  -- paid sale pending again.
  it("attaches a settled sale to its position instead of filing a repair row", function()
    local positions = build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
      sellerEvidence = { sale("Herb", 5, false) },
    })

    assert.equal(1, #positions)
    assert.is_nil(positions[1].unresolved)
    assert.equal(1, #positions[1].sellerEvidence)
    -- ...and it must not be mislabelled as still awaiting payment.
    assert.is_not_true(positions[1].facts.soldPending)
  end)

  -- The other half of the same rule: a settled sale attaches to a position that exists for
  -- another reason, but never conjures one. With nothing bought, held or listed, a paid sale
  -- from the ledger used to leave a permanent row with a dash in every column (the third
  -- in-game pass found dozens of "items I sold long ago").
  it("does not create a position for a settled sale of stock that is no longer held", function()
    local positions = build({
      activities = { activity("commodity:42", 42, "Herb", 1) },
      sellerEvidence = { sale("Herb", 5, false) },
    })
    assert.equal(0, #positions)
  end)

  -- A merchant purchase is cost basis for a craft. With none of it in the bags it is not stock to
  -- sell, so it is not a SELL row; once the player holds some (or lists it) it is a normal one.
  it("shows a vendor lot only while some of the item is in the bags or listed", function()
    local lots = { batch("acq:v", "vendor", 20, 200, 1) }
    assert.equal(0, #build({ acquisitions = lots }))
    local held = build({ acquisitions = lots,
      bagStock = { { itemID = 42, positionKey = "commodity:42", quantity = 5, stacks = {} } } })
    assert.equal(1, #held)
    assert.equal(5, held[1].bagQty)
    local listed = build({ acquisitions = lots, ownedLots = { lot("commodity:42", 3, 12, 900) } })
    assert.equal(1, #listed)
  end)

  -- The owner's NOT ON HAND rows (WoW: Forever, 2026-11-09): stock bought on DEALS and sold to a
  -- merchant stayed a position for good, because no sale to a merchant was ever booked.
  it("a DEALS purchase with nothing held is a not-on-hand position until its sale is booked", function()
    GC.Acquisitions.Init({})
    GC.Acquisitions.Record({ source = "goldcap", itemID = 42, positionKey = "commodity:42", itemName = "Herb",
      quantity = 4, total = 1440, acquiredAt = 1, evidenceKey = "deal:1",
      character = context.char, region = context.region })
    local positions = build({ acquisitions = GC.Acquisitions.GetActive(context) })
    assert.equal(1, #positions)
    assert.equal(0, positions[1].bagQty)
    assert.equal(0, positions[1].listedQty)
    assert.equal(4, positions[1].sources.goldcap)

    GC.Acquisitions.RecordVendorSale({ itemID = 42, quantity = 4, proceeds = 1600, at = 5, seq = 1,
      char = context.char, region = context.region })
    assert.equal(0, #build({ acquisitions = GC.Acquisitions.GetActive(context) }))
  end)

  it("keeps a position that has any non-vendor lot even with nothing in the bags", function()
    local positions = build({ acquisitions = {
      batch("acq:v", "vendor", 20, 200, 1), batch("acq:a", "auction_house", 3, 300, 2) } })
    assert.equal(1, #positions)
  end)

  it("still creates a position for a pending sale of stock that is no longer held", function()
    local positions = build({
      activities = { activity("commodity:42", 42, "Herb", 1) },
      sellerEvidence = { sale("Herb", 5, true) },
    })
    assert.equal(1, #positions)
    assert.is_true(positions[1].facts.soldPending)
    assert.equal(1, #positions[1].sellerEvidence)
  end)

  -- The wiring again: the absorb window and spike threshold are player settings, and this is
  -- the one place they cross from GC.db into the sell-side recommendation.
  it("hands the configured absorb window and spike threshold to the post recommendation", function()
    GC.db = { settings = { sniper = { wallAbsorbHours = 4, spikeTrendPct = 55 } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
    })
    assert.is_table(seen)
    assert.equal(4, seen.absorbHours)
    assert.equal(55, seen.spikePct)
  end)

  -- The cheap-quarter line crosses from the import (statsByItemID.p25) into the sell-side
  -- recommendation here and nowhere else, and only while the player has overcut on.
  it("hands the cheap-quarter line to the post recommendation while overcut is on", function()
    GC.db = { settings = { sniper = { overcut = true } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
      statsByItemID = { [42] = { mv = 20000, sold = 40, p25 = 21000 } },
    })
    assert.equal(21000, seen.quarterUnit)
  end)

  it("withholds the cheap-quarter line when overcut is off", function()
    GC.db = { settings = { sniper = { overcut = false } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
      statsByItemID = { [42] = { mv = 20000, sold = 40, p25 = 21000 } },
    })
    assert.is_nil(seen.quarterUnit)
  end)

  -- The reach line crosses the same seam, from statsByItemID.reach, and rides alongside the
  -- quarter line rather than replacing it: RecommendPost decides which one binds.
  it("hands the reach line to the post recommendation while overcut is on", function()
    GC.db = { settings = { sniper = { overcut = true } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
      statsByItemID = { [42] = { mv = 20000, sold = 40, p25 = 21000, reach = 20500 } },
    })
    assert.equal(20500, seen.reachUnit)
    assert.equal(21000, seen.quarterUnit)
  end)

  it("withholds the reach line when overcut is off", function()
    GC.db = { settings = { sniper = { overcut = false } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      activities = { activity("commodity:42", 42, "Herb", 1) },
      statsByItemID = { [42] = { mv = 20000, sold = 40, p25 = 21000, reach = 20500 } },
    })
    assert.is_nil(seen.reachUnit)
  end)

  it("hands the same cheap-quarter line to the repost advice for a listed lot", function()
    GC.db = { settings = { sniper = {} } }
    local seen
    GC.Flips.RepostAdvice = function(args) seen = args; return nil end
    build({
      acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
      ownedLots = { lot("commodity:42", 2, 20000, 1) },
      quotes = { [42] = { unit = 15000, at = 9, levels = { { unitPrice = 10000, quantity = 3 } } } },
      statsByItemID = { [42] = { sold = 4, p25 = 16000, reach = 15500 } },
    })
    assert.equal(16000, seen.quarterUnit)
    assert.equal(15500, seen.reachUnit)
  end)

  -- The displayed recommendation and the price Post uses must be one number. The plan already
  -- raises for the queue-at-exit mode; overcut is the same asymmetry (a raise can only delay a
  -- sale, never underprice one).
  it("lists bag stock at the overcut rung, not the cheapest ask", function()
    GC.db = { settings = { sniper = {} } }
    local ladder = {
      { unitPrice = 10000, quantity = 400 }, { unitPrice = 10500, quantity = 300 },
      { unitPrice = 11000, quantity = 300 }, { unitPrice = 12000, quantity = 2000 },
    }
    local p = build({
      bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 50,
        isCommodity = true } },
      quotes = { [42] = { unit = 10000, at = 9, levels = ladder } },
      statsByItemID = { [42] = { mv = 12000, sold = 12000, reach = 11000 } },
    })[1]
    assert.equal("overcut", p.postRecommendation.mode)
    assert.equal(11000, p.postRecommendation.unit)

    local plan, reason = GC.SellPositions.BuildPostPlan(p,
      { itemID = 42, exactQty = 50, positionKey = "commodity:42" }, { unit = 10000, fresh = true })
    assert.is_nil(reason)
    assert.equal(11000, plan.unitPrice)
  end)

  -- The same wiring, checked at the OTHER call site. `recommendation` (COMPLETE, nothing listed)
  -- and `postRecommendation` (bag stock, computed independently) both build a RecommendPost
  -- options table, and both carry a queue-at-exit targetUnit here -- so both must carry the
  -- SAME spikePct, or a player who set a custom settings.sniper.spikeTrendPct would see PROFIT
  -- / UNIT and the Post price agree on ordinary positions (single call site fires) and quietly
  -- disagree the moment a position has both a live listing (recommendation goes RepostAdvice-
  -- shaped, a path that never took a spikePct) AND bag stock (postRecommendation, which used to
  -- drop it). RepostAdvice's own internal RecommendPost call fires first here and is captured
  -- by `seen` same as before it is overwritten by postRecommendation's own call -- the one this
  -- test actually verifies, since it is the last to run.
  it("hands the same spike threshold to the bag-stock post recommendation as the listed-lot branch", function()
    GC.db = { settings = { sniper = { spikeTrendPct = 55 } } }
    local seen
    GC.Flips.RecommendPost = function(_, _, _, opts) seen = opts end
    build({
      acquisitions = { batch("acq:1", "goldcap", 100, 1000000, 1) },
      ownedLots = { lot("commodity:42", 50, 15000, 1) },
      bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 50,
        isCommodity = true } },
      quotes = { [42] = { unit = 20000, at = 9 } },
    })
    assert.is_table(seen)
    assert.equal(55, seen.spikePct)
  end)

  -- Two activity rows for ONE item, differing only in commodity-vs-item form, is bookkeeping
  -- damage rather than a real question about which item was sold. When the purchase record
  -- proves which key is the item's real identity, that settles it.
  it("resolves a sale whose only ambiguity is a stale duplicate key", function()
    local positions = build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1) },
      identityEvidence = { { itemID = 42, positionKey = "commodity:42" } },
      activities = {
        activity("commodity:42", 42, "Herb", 1),
        activity("item:42:23:0:0", 42, "Herb", 1),
      },
      sellerEvidence = { sale("Herb", 5, false) },
    })

    local unresolved = 0
    for _, position in ipairs(positions) do
      if position.unresolved then unresolved = unresolved + 1 end
    end
    assert.equal(0, unresolved)
  end)

  -- But a genuine variant question stays a question. Two different item variants of one itemID
  -- are two different things to sell, and guessing between them misreports what a sale earned.
  -- Pinned on a PENDING sale, because that is the only kind that still earns a row at all --
  -- see the settled case immediately below.
  it("still refuses a sale split across two genuine variants", function()
    local positions = build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1, nil, nil, nil, "item:42:23:0:0") },
      activities = {
        activity("item:42:23:0:0", 42, "Herb", 1),
        activity("item:42:80:0:0", 42, "Herb", 1),
      },
      sellerEvidence = { sale("Herb", 5, true) },
    })

    local ambiguous = 0
    for _, position in ipairs(positions) do
      if position.unresolvedKind == "ambiguous_sale" then ambiguous = ambiguous + 1 end
    end
    assert.equal(1, ambiguous)
  end)

  -- One itemID cannot be both a commodity and a variant item, so an activity set holding
  -- `commodity:X` beside `item:X:...` is provable corruption -- a fossil from before owned lots
  -- were classified, when GetOwnedAuctions reported no isCommodity and every lot was filed
  -- under an item-style key. The purchase record settles it when there is one. When there is
  -- not -- and on a live client there was not, for an item with no purchases at all -- the
  -- client's OWN answer settles it: `commodityByItem` is what C_AuctionHouse.GetItemKeyInfo
  -- said, cached in SavedVariables, and it is a better authority on this question than an
  -- inference from what happened to have been bought.
  it("settles a commodity-versus-item contradiction from the client's own item key info", function()
    local positions = build({
      activities = {
        activity("commodity:42", 42, "Herb", 1),
        activity("item:42:80:0:0", 42, "Herb", 1),
      },
      ownedLots = { lot("commodity:42", 1, 200, 1) },
      commodityKinds = { [42] = true },
      sellerEvidence = { sale("Herb", 5, true) },
    })
    for _, position in ipairs(positions) do
      assert.not_equal("ambiguous_sale", position.unresolvedKind)
    end
    local attached
    for _, position in ipairs(positions) do
      if position.positionKey == "commodity:42" and #(position.sellerEvidence or {}) > 0 then
        attached = position
      end
    end
    assert.is_not_nil(attached)
  end)

  -- Two genuine variants of one itemID do NOT contradict each other -- they are two different
  -- things to sell -- so the cache cannot settle that one, and it stays a question.
  it("does not let item key info choose between two genuine variants", function()
    local positions = build({
      activities = {
        activity("item:42:23:0:0", 42, "Herb", 1),
        activity("item:42:80:0:0", 42, "Herb", 1),
      },
      commodityKinds = { [42] = false },
      sellerEvidence = { sale("Herb", 5, true) },
    })
    local ambiguous = 0
    for _, position in ipairs(positions) do
      if position.unresolvedKind == "ambiguous_sale" then ambiguous = ambiguous + 1 end
    end
    assert.equal(1, ambiguous)
  end)

  -- The Sell tab has to reach the SAME answer the ledger reaches, or the two disagree about
  -- which position a sale belonged to. Same signal, same shape: the price it sold at.
  it("attributes a same-name sale to the position listed at that price", function()
    local listed = activity("commodity:42", 42, "Herb", 1)
    listed.listedUnits = { [345900] = 1 }
    local other = activity("commodity:43", 43, "Herb", 1)
    other.listedUnits = { [65500] = 1 }
    local positions = build({
      activities = { listed, other },
      ownedLots = { lot("commodity:42", 1, 345900, 1) },
      sellerEvidence = { { key = "mail:priced", kind = "sale", source = "mail", itemName = "Herb",
        qty = 1, total = 345900, at = 5, char = context.char, region = context.region,
        pending = true } },
    })
    for _, position in ipairs(positions) do
      assert.not_equal("ambiguous_sale", position.unresolvedKind)
    end
    local attached
    for _, position in ipairs(positions) do
      if position.positionKey == "commodity:42" and #(position.sellerEvidence or {}) > 0 then
        attached = position
      end
    end
    assert.is_not_nil(attached)
  end)

  -- ...and a SETTLED one that cannot be attributed makes no row at all, the same way a settled
  -- one that CAN be attributed never creates a position. A live client had seven of these --
  -- four of them the same reagent, whose quality ranks share one item name -- with no itemID,
  -- no icon, a dash in every column and no action that could ever clear them. "They were sold,
  -- and they are still sitting here." The sale is not lost: Sold still says `cost unknown` on
  -- that exact invoice, which is where an unattributable sale belongs.
  it("makes no row for a settled sale it cannot attribute", function()
    local positions = build({
      acquisitions = { batch("acq:1", "auction_house", 3, 300, 1, nil, nil, nil, "item:42:23:0:0") },
      activities = {
        activity("item:42:23:0:0", 42, "Herb", 1),
        activity("item:42:80:0:0", 42, "Herb", 1),
      },
      sellerEvidence = { sale("Herb", 5, false) },
    })
    for _, position in ipairs(positions) do
      assert.not_equal("ambiguous_sale", position.unresolvedKind)
      assert.not_equal("REPAIR_SALE", position.status)
    end
  end)

  it("normalizes every owned auction into an independently priced position lot", function()
    local lots = GC.SellPositions.NormalizeOwnedLots({
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 2, unitPrice = 90, auctionID = 2 },
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 3, unitPrice = 120, auctionID = 3 },
    }, 77)
    assert.same({
      { positionKey = "commodity:42", itemID = 42, quantity = 2, unitPrice = 90,
        auctionID = 2, firstSeenAt = 77, isCommodity = true },
      { positionKey = "commodity:42", itemID = 42, quantity = 3, unitPrice = 120,
        auctionID = 3, firstSeenAt = 77, isCommodity = true },
    }, lots)
  end)

  it("carries expiresAt as seenAt + timeLeftSeconds when the auction reports one", function()
    local lots = GC.SellPositions.NormalizeOwnedLots({
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 2, unitPrice = 90,
        auctionID = 2, timeLeftSeconds = 3600 },
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 3, unitPrice = 120,
        auctionID = 3 }, -- no timeLeftSeconds reported
    }, 1000)
    assert.equal(4600, lots[1].expiresAt)
    assert.is_nil(lots[2].expiresAt)
  end)

  it("does not treat a non-positive or fractional timeLeftSeconds as an expiry", function()
    local lots = GC.SellPositions.NormalizeOwnedLots({
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 1, unitPrice = 90,
        auctionID = 2, timeLeftSeconds = 0 },
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 1, unitPrice = 90,
        auctionID = 3, timeLeftSeconds = -5 },
      { itemKey = { itemID = 42 }, isCommodity = true, quantity = 1, unitPrice = 90,
        auctionID = 4, timeLeftSeconds = 12.5 },
    }, 1000)
    assert.is_nil(lots[1].expiresAt)
    assert.is_nil(lots[2].expiresAt)
    assert.is_nil(lots[3].expiresAt)
  end)

  it("does not attach accounting state to a caller-owned auction lot", function()
    local ownedLot = lot("commodity:42", 1, 200, 1)
    build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) }, ownedLots = { ownedLot } })
    assert.is_nil(ownedLot.allocation)
  end)

  it("groups mixed-source batches and counts one owned lot once", function()
    local positions = build({
      acquisitions = {
        batch("acq:1", "goldcap", 100, 1000, 1),
        batch("acq:2", "auction_house", 50, 600, 2),
      },
      ownedLots = { lot("commodity:42", 120, 20, 9001) },
    })
    assert.equal(1, #positions)
    assert.same({ auction_house = 50, goldcap = 100 }, positions[1].sources)
    assert.equal(120, positions[1].listedQty)
    assert.equal(120, positions[1].knownQty)
    assert.equal(1240, positions[1].knownCost)
    assert.equal("COMPLETE", positions[1].coverage)
  end)

  it("does not double project one listing across two purchase batches", function()
    local p = build({ acquisitions = {
      batch("acq:1", "goldcap", 100, 1000, 1), batch("acq:2", "auction_house", 50, 600, 2),
    }, ownedLots = { lot("commodity:42", 120, 20, 9001) } })[1]
    assert.equal(2280, p.projectedNet)
    assert.equal(1040, p.profit)
  end)

  it("renders partial cost without fabricated profit", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 100, 1000, 1) },
      ownedLots = { lot("commodity:42", 150, 20, 9001) } })[1]
    assert.equal("PARTIAL", p.coverage)
    assert.equal(100, p.knownQty)
    assert.equal(150, p.exposureQty)
    assert.is_nil(p.profit)
  end)

  -- The live incident (2026-08-18): a position held two cost tranches -- 24 units listed on
  -- the AH, bought first at 170g88s each, and 94 units sitting in the bags, bought later at
  -- 86g08s51c each. `accountedExposure` capped the allocation at the listed 24 the instant
  -- anything was listed, so the FIFO walk only ever reached the oldest (expensive) batch and
  -- the 94 cheap units in the bags were invisible to COST/UNIT -- the row read as a loss that
  -- was not real. The fix: the allocation quantity is everything the player physically holds
  -- right now (listed + bags), not whichever slice happens to be listed.
  describe("cost covers everything the player holds, not just the listed slice", function()
    it("blends both tranches once units are both listed and in the bags", function()
      local p = build({
        acquisitions = {
          batch("acq:listed", "auction_house", 24, 41011900, 1),
          batch("acq:bags", "goldcap", 94, 80920000, 2),
        },
        ownedLots = { lot("commodity:42", 24, 1708800, 9001) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 94, isCommodity = true } },
      })[1]
      assert.equal(24, p.listedQty)
      assert.equal(94, p.bagQty)
      -- knownQty must cover EVERYTHING held (24 + 94 = 118), not just the 24 that are listed.
      assert.equal(118, p.knownQty)
      -- 41011900 (the 24 listed) + 80920000 (the 94 in bags) = 121931900, the full blended
      -- cost across both tranches -- not just the expensive listed 24.
      assert.equal(121931900, p.knownCost)
      assert.equal("COMPLETE", p.coverage)
      -- 121931900 / 118 = 1033321 remainder 22 (floor, same rounding UI/Sell/Row.lua's COST/UNIT
      -- column already applies) -- the real blended per-unit cost, nowhere near the 1708800
      -- (170g88s) the incident showed by only ever costing the listed slice.
      assert.equal(1033321, math.floor(p.knownCost / p.knownQty))
    end)

    it("costs bag-only stock against what is actually in the bags, not the full tracked total", function()
      -- trackedQty is 150 (50 + 100 bought) but only 90 remain in the bags -- the other 60 are
      -- elsewhere (sold, mailed, whatever). The cost basis must stop at what is physically
      -- held, or a position that has partly moved on reports a cost basis wider than its stock.
      local p = build({
        acquisitions = {
          batch("acq:a", "goldcap", 50, 500000, 1),
          batch("acq:b", "goldcap", 100, 1500000, 2),
        },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 90, isCommodity = true } },
      })[1]
      assert.equal(0, p.listedQty)
      assert.equal(90, p.bagQty)
      assert.equal(150, p.trackedQty)
      assert.equal(90, p.knownQty)
      -- FIFO: 50 units @ 10000/unit (500000) + 40 units @ 15000/unit (600000) = 1100000.
      assert.equal(1100000, p.knownCost)
      assert.equal("COMPLETE", p.coverage)
    end)

    it("costs listed-only stock exactly as before when nothing sits in the bags", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 100, 1000, 1), batch("acq:2", "auction_house", 50, 600, 2) },
        ownedLots = { lot("commodity:42", 120, 20, 9001) },
      })[1]
      assert.equal(120, p.listedQty)
      assert.equal(0, p.bagQty)
      assert.equal(120, p.knownQty)
      assert.equal(1240, p.knownCost)
      assert.equal("COMPLETE", p.coverage)
    end)

    it("reports partial coverage when what is held exceeds what is tracked", function()
      -- 15 listed + 10 in the bags = 25 held, but only 20 units were ever tracked as bought.
      -- Held CAN exceed tracked (untracked/farmed stock sitting alongside a tracked purchase);
      -- coverage must say PARTIAL, not silently cap at whatever the batches can prove.
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 20, 200000, 1) },
        ownedLots = { lot("commodity:42", 15, 15000, 9001) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 10, isCommodity = true } },
      })[1]
      assert.equal(15, p.listedQty)
      assert.equal(10, p.bagQty)
      assert.equal(20, p.trackedQty)
      assert.equal(20, p.knownQty)
      assert.equal(200000, p.knownCost)
      assert.equal("PARTIAL", p.coverage)
      assert.is_nil(p.profit)
    end)

    -- PROFIT/UNIT must describe the same unit-set as the cost it was subtracted from: listed
    -- units project at their listed price, bag units at the row's post recommendation, and both
    -- join the SAME gross that knownCost (listed + bags) is compared against.
    it("projects bag revenue alongside listed revenue so profit is not priced against a narrower cost", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 2, 200, 1) },
        ownedLots = { lot("commodity:42", 1, 300, 1) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 1, isCommodity = true } },
        quotes = { [42] = { unit = 100, at = 9 } },
      })[1]
      assert.equal(2, p.knownQty)
      assert.equal(200, p.knownCost)
      assert.equal("COMPLETE", p.coverage)
      -- Listed unit projects at min(300, 100) = 100 (no queue-at-exit target on this batch).
      -- Bag unit has no postRecommendation.unit here (RecommendPost needs more to fire a
      -- candidate for a paid-basis row without levels/sold), so it falls back to the fresh
      -- quote, 100, same as the listed unit. Gross = (100 + 100) * 0.95 = 190.
      assert.equal(190, p.projectedNet)
      assert.equal(-10, p.profit)
    end)

    -- The bug this batch exists to fix: PostFloor (mv * 0.75) can hold postRecommendation.unit
    -- ABOVE the live ask, and the bag-only branch above prices PROFIT/UNIT at that held price --
    -- correctly, it IS the price GoldCap would post at -- but nothing on the row said so, and a
    -- seller reading a green number assumed it was ordinary market profit. mv = 20000 pushes the
    -- floor to 15000, well above the live ask of 10000, so RecommendPost's match candidate
    -- (10000) gets overridden to the floor (15000, already whole-silver) before this position's
    -- profit is ever computed.
    it("prices bag-only profit at the held recommendation and flags it, when PostFloor holds the price above the live ask", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 2, isCommodity = true } },
        quotes = { [42] = { unit = 10000, at = 9 } },
        statsByItemID = { [42] = { mv = 20000 } },
      })[1]
      assert.equal(0, p.listedQty)
      assert.equal(2, p.bagQty)
      assert.equal("COMPLETE", p.coverage)
      assert.equal(15000, p.postRecommendation.unit)
      -- Priced at the held 15000/unit, not the live 10000 ask: netFor(2, 15000) = 30000 * 0.95 = 28500.
      assert.equal(28500, p.projectedNet)
      assert.equal(8500, p.profit)
      assert.equal(15000, p.profitAtHold)
    end)

    -- Same shape, no mv: PostFloor refuses without one, so RecommendPost's own match candidate
    -- (10000, the live ask itself) stands unmodified -- the ordinary case, where the
    -- recommendation never rose above the market it is quoted against.
    it("leaves the hold flag absent when the recommendation never rises above the live ask", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 2, isCommodity = true } },
        quotes = { [42] = { unit = 10000, at = 9 } },
      })[1]
      assert.equal("COMPLETE", p.coverage)
      assert.equal(10000, p.postRecommendation.unit)
      assert.is_nil(p.profitAtHold)
      assert.is_not_nil(p.profit)
    end)

    -- The mixed branch prices bag units the same way the bag-only branch does -- at
    -- postRecommendation.unit, floor raises included -- so when PostFloor holds that price
    -- above the live ask, its PROFIT rests on the same hold and needs the same flag. Same
    -- inputs as the bag-only hold spec above, split 1 listed + 1 in the bags: the listed
    -- unit projects at the 10000 ask, the bag unit at the held 15000.
    it("flags the hold on a mixed listed+bag position when PostFloor holds the bag price above the live ask", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
        ownedLots = { lot("commodity:42", 1, 10000, 9001) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 1, isCommodity = true } },
        quotes = { [42] = { unit = 10000, at = 9 } },
        statsByItemID = { [42] = { mv = 20000 } },
      })[1]
      assert.equal(1, p.listedQty)
      assert.equal(1, p.bagQty)
      assert.equal("COMPLETE", p.coverage)
      assert.equal(15000, p.postRecommendation.unit)
      -- Gross = listed 10000 + bag at the held 15000 = 25000; net = 25000 * 0.95 = 23750.
      assert.equal(23750, p.projectedNet)
      assert.equal(3750, p.profit)
      assert.equal(15000, p.profitAtHold)
    end)

    -- And the mirror: same mixed split, no mv, so the recommendation (10000) matches the ask
    -- rather than rising above it, and the flag stays absent.
    it("leaves the hold flag absent on a mixed position when the recommendation stays under the ask", function()
      local p = build({
        acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
        ownedLots = { lot("commodity:42", 1, 10000, 9001) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 1, isCommodity = true } },
        quotes = { [42] = { unit = 10000, at = 9 } },
      })[1]
      assert.equal("COMPLETE", p.coverage)
      assert.equal(10000, p.postRecommendation.unit)
      assert.is_nil(p.profitAtHold)
      assert.is_not_nil(p.profit)
    end)
  end)

  it("[FINAL I2] applies the auction cut once to aggregate multi-lot gross", function()
    local tiny = build({ acquisitions = { batch("acq:1", "goldcap", 2, 1, 1) },
      ownedLots = { lot("commodity:42", 1, 1, 1), lot("commodity:42", 1, 1, 2) } })[1]
    assert.equal(1, tiny.projectedNet)

    local normal = build({ acquisitions = { batch("acq:2", "goldcap", 5, 100, 1) },
      ownedLots = { lot("commodity:42", 2, 101, 1), lot("commodity:42", 3, 202, 2) } })[1]
    assert.equal(math.floor((2 * 101 + 3 * 202) * 95 / 100), normal.projectedNet)

    local max = 9007199254740991
    local overflow = build({ acquisitions = { batch("acq:max", "goldcap", 2, 2, 1) },
      ownedLots = { lot("commodity:42", 1, max, 1), lot("commodity:42", 1, 1, 2) } })[1]
    assert.is_nil(overflow.projectedNet)
    assert.is_nil(overflow.profit)
  end)

  -- Selling out is not amnesia. `compatibleBatch` filters batches down to what is still HELD,
  -- and that same filtered set was also the only evidence pool for "what is this item's auction
  -- identity" -- two different questions. So the moment the last keyed batch reached zero, every
  -- keyless batch for that item was orphaned into its own REPAIR_IDENTITY row: one item, fourteen
  -- rows, no cost, no market, no Post. An item with a single leftover unit behaved correctly and
  -- an identical item with none did not.
  it("keeps an item's identity after every keyed batch is sold out", function()
    local spent = batch("acq:spent", "auction_house", 0, 0, 1)
    local keyless = batch("acq:keyless", "auction_house", 5, 500, 2)
    keyless.positionKey = nil
    local positions = build({ acquisitions = { spent, keyless } })

    assert.equal(1, #positions)
    assert.is_nil(positions[1].unresolved)
    assert.equal("commodity:42", positions[1].positionKey)
    assert.equal(5, positions[1].trackedQty)
  end)

  -- The real caller never hands Build a spent batch: GC.Acquisitions.GetActive drops it. So the
  -- evidence has to arrive by its own route, or the fix above is dead code in production --
  -- which is exactly what shipped the first time.
  it("adopts an identity supplied separately when the caller filtered the spent batch away", function()
    local keyless = batch("acq:keyless", "auction_house", 5, 500, 2)
    keyless.positionKey = nil
    local positions = build({
      acquisitions = { keyless },                       -- as GetActive would hand them over
      identityEvidence = { { itemID = 42, positionKey = "commodity:42" } },
    })

    assert.equal(1, #positions)
    assert.is_nil(positions[1].unresolved)
    assert.equal("commodity:42", positions[1].positionKey)
  end)

  it("still refuses to guess when supplied identities disagree", function()
    local keyless = batch("acq:keyless", "auction_house", 5, 500, 2)
    keyless.positionKey = nil
    local positions = build({
      acquisitions = { keyless },
      identityEvidence = {
        { itemID = 42, positionKey = "commodity:42" },
        { itemID = 42, positionKey = "item:42:23:0:0" },
      },
    })
    local unresolved = 0
    for _, position in ipairs(positions) do
      if position.unresolved then unresolved = unresolved + 1 end
    end
    assert.equal(1, unresolved)
  end)

  it("still refuses to guess when the sold-out batches disagree with each other", function()
    local spentA = batch("acq:a", "auction_house", 0, 0, 1)
    local spentB = batch("acq:b", "auction_house", 0, 0, 2, nil, nil, nil, "item:42:23:0:0")
    local keyless = batch("acq:keyless", "auction_house", 5, 500, 3)
    keyless.positionKey = nil
    local positions = build({ acquisitions = { spentA, spentB, keyless } })

    -- Two candidate identities and no way to choose: filing it under a guess is how one item
    -- becomes two positions, so it stays a repair row instead.
    local unresolved = 0
    for _, position in ipairs(positions) do
      if position.unresolved then unresolved = unresolved + 1 end
    end
    assert.equal(1, unresolved)
  end)

  -- A purchase made outside GoldCap of an item with several forms has no form of its own. With none
  -- of the item in the bags or listed, in any form, it is not on hand: disenchanted or used
  -- (2026-12-21), and SELL shows it no more than other stock in no bag and on no auction
  -- (Services/Sell/Compose.lua's onHand). With some of it there, it stays as it was.
  describe("an unassigned purchase's notOnHand", function()
    local function unassigned()
      local b = batch("acq:outside", "auction_house", 1, 2500, 1, nil, nil, 77)
      b.positionKey = nil
      return b
    end

    local function row(rows)
      for _, position in ipairs(rows) do
        if position.unresolvedKind == "unassigned_acquisition" then return position end
      end
    end

    it("is set when none of the item is in the bags or listed", function()
      local position = row(build({ acquisitions = { unassigned() } }))
      assert.is_true(position.facts.notOnHand)
      assert.is_true(position.facts.unassignedAcquisition)
    end)

    it("is not set while the bags hold the item in any form", function()
      local position = row(build({ acquisitions = { unassigned() },
        bagStock = { { itemID = 77, positionKey = "item:77:0:0:0:1:5", quantity = 1, stacks = {} },
          { itemID = 77, positionKey = "item:77:0:0:0:1:6", quantity = 1, stacks = {} } } }))
      assert.is_false(position.facts.notOnHand)
    end)

    it("is not set while some of the item is listed", function()
      local listed = lot("item:77:0:0:0:1:5", 1, 3000, 501)
      listed.itemID = 77
      local other = lot("item:77:0:0:0:1:6", 1, 3000, 502)
      other.itemID = 77
      local position = row(build({ acquisitions = { unassigned() }, ownedLots = { listed, other } }))
      assert.is_false(position.facts.notOnHand)
    end)
  end)

  it("[FINAL I1] keeps pending and unresolved evidence visible without inventing a position", function()
    local active = batch("acq:1", "goldcap", 1, 100, 1)
    active.itemName = "Sold Ore"
    local soldPending = build({ acquisitions = { active }, activities = {
      { scopeKey = "eu\1A-R\1commodity:42", positionKey = "commodity:42", itemID = 42,
        itemName = "Sold Ore", character = "A-R", region = "eu", firstSeenAt = 1 },
    }, sellerEvidence = {
      { key = "sale:pending", kind = "sale", source = "mail", itemName = "Sold Ore",
        qty = 1, total = 150, at = 5, char = "A-R", region = "eu", pending = true },
    } })
    assert.equal(1, #soldPending)
    assert.equal("SOLD_PENDING", soldPending[1].status)
    assert.is_true(soldPending[1].facts.soldPending)
    assert.equal(1, soldPending[1].trackedQty)

    local unassigned = batch("acq:item-only", "auction_house", 1, 75, 1, nil, nil, 77)
    unassigned.positionKey = nil
    local unresolved = build({ acquisitions = { unassigned }, pendingAcquisitions = {
      { id = "pending:1", itemID = 88, quantity = 2, completedAt = 2,
        character = "A-R", region = "eu", reason = "missing identity" },
    }, activities = {
      { scopeKey = "eu\1A-R\1item:1:0:0:0", positionKey = "item:1:0:0:0", itemID = 1,
        itemName = "Shared", character = "A-R", region = "eu", firstSeenAt = 1 },
      { scopeKey = "eu\1A-R\1item:2:0:0:0", positionKey = "item:2:0:0:0", itemID = 2,
        itemName = "Shared", character = "A-R", region = "eu", firstSeenAt = 1 },
    }, sellerEvidence = {
      -- Both pending: a settled sale makes no row at all now, attributable or not, so pinning
      -- the two unattributable SHAPES needs the one kind of sale that still earns one.
      { key = "sale:paid-unresolved", kind = "sale", source = "mail", itemName = "No Activity",
        qty = 1, total = 100, at = 5, char = "A-R", region = "eu", pending = true },
      { key = "sale:ambiguous", kind = "sale", source = "mail", itemName = "Shared",
        qty = 1, total = 100, at = 5, char = "A-R", region = "eu", pending = true },
    } })
    local kinds = {}
    for _, position in ipairs(unresolved) do
      assert.is_nil(position.positionKey)
      assert.is_true(position.unresolved)
      assert.is_false(position.protectedAction)
      kinds[position.unresolvedKind] = (kinds[position.unresolvedKind] or 0) + 1
      assert.is_nil(GC.SellPositions.BuildPostPlan(position, { itemID = position.itemID, exactQty = 1 }, 100))
      assert.is_nil(GC.SellPositions.BuildRepostPlan(position, 1, 100))
    end
    assert.equal(1, kinds.pending_purchase)
    assert.equal(1, kinds.unassigned_acquisition)
    assert.equal(1, kinds.pending_sale)
    assert.equal(1, kinds.ambiguous_sale)

    local resolvable = batch("acq:item-only", "auction_house", 1, 75, 1, nil, nil, 77)
    resolvable.positionKey = nil
    local resolved = build({ acquisitions = { resolvable }, ownedLots = {
      { itemID = 77, positionKey = "item:77:10:0:0", quantity = 1,
        unitPrice = 100, auctionID = 9, firstSeenAt = 1 },
    } })
    assert.equal(1, #resolved)
    assert.equal("item:77:10:0:0", resolved[1].positionKey)
    assert.equal(75, resolved[1].knownCost)
  end)

  it("keeps same-item variants and per-lot listing prices separate", function()
    local variants = build({ acquisitions = {
      batch("acq:1", "goldcap", 1, 100, 1, nil, nil, 42, "item:42:10:0:0"),
      batch("acq:2", "goldcap", 1, 200, 2, nil, nil, 42, "item:42:20:0:0"),
    }, ownedLots = {
      lot("item:42:10:0:0", 1, 300, 1), lot("item:42:20:0:0", 1, 400, 2),
    } })
    assert.equal(2, #variants)
    assert.equal(300, variants[1].listedValue)
    assert.equal(400, variants[2].listedValue)
  end)

  it("uses an item-only batch only when one compatible variant exists", function()
    local itemOnly = batch("acq:1", "manual", 1, 100, 1)
    itemOnly.positionKey = nil
    local one = build({ acquisitions = { itemOnly },
      ownedLots = { lot("item:42:10:0:0", 1, 200, 1) } })[1]
    assert.equal(100, one.knownCost)
    local ambiguous = batch("acq:1", "manual", 1, 100, 1)
    ambiguous.positionKey = nil
    local many = build({ acquisitions = { ambiguous },
      ownedLots = { lot("item:42:10:0:0", 1, 200, 1), lot("item:42:20:0:0", 1, 200, 2) } })
    assert.equal("UNKNOWN", many[1].coverage)
    assert.equal("UNKNOWN", many[2].coverage)
  end)

  it("uses a stale quote only for display and a fresh quote to cap each listed lot", function()
    local stale = build({ acquisitions = { batch("acq:1", "goldcap", 2, 200, 1) },
      ownedLots = { lot("commodity:42", 1, 300, 1), lot("commodity:42", 1, 200, 2) },
      quotes = { [42] = { unit = 100, at = 0 } }, now = 11 })[1]
    assert.equal(100, stale.displayMarketUnit)
    assert.is_nil(stale.freshMarketUnit)
    assert.equal(11, stale.quoteAge)
    assert.equal(475, stale.projectedNet)
    local fresh = build({ acquisitions = { batch("acq:1", "goldcap", 2, 200, 1) },
      ownedLots = { lot("commodity:42", 1, 300, 1), lot("commodity:42", 1, 200, 2) },
      quotes = { [42] = { unit = 100, at = 9 } } })[1]
    assert.equal(190, fresh.projectedNet)
  end)

  -- Queue-at-exit projection: the PROFIT column and the price Post uses must be one number.
  -- A lot listed at or under the position's underwritten exit (batch.targetUnit) projects at
  -- ITS price -- the addon queued it there on purpose; clamping it to the current floor showed
  -- a fresh queue post as an instant loss (in game: listed 11g19s, PROFIT read -45s off the
  -- 8g93s floor). A lot priced above the exit keeps the conservative min(list, market) clamp.
  it("projects a listed lot at its own price when it sits within the underwritten exit", function()
    local underwritten = batch("acq:1", "goldcap", 2, 200, 1)
    underwritten.targetUnit = 300
    local p = build({ acquisitions = { underwritten },
      ownedLots = { lot("commodity:42", 1, 300, 1), lot("commodity:42", 1, 200, 2) },
      quotes = { [42] = { unit = 100, at = 9 } } })[1]
    -- (300 + 200) * 0.95 = 475, not the floor-clamped 190.
    assert.equal(475, p.projectedNet)

    local overpriced = batch("acq:1", "goldcap", 2, 200, 1)
    overpriced.targetUnit = 250
    local q = build({ acquisitions = { overpriced },
      ownedLots = { lot("commodity:42", 1, 300, 1), lot("commodity:42", 1, 200, 2) },
      quotes = { [42] = { unit = 100, at = 9 } } })[1]
    -- 300 is above the 250 exit: nothing underwrites it, the clamp holds -> (100+200)*0.95.
    assert.equal(285, q.projectedNet)
  end)

  it("does not call a position undercut when its cheapest listed lot is still competitive", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 2, 200, 1) },
      ownedLots = { lot("commodity:42", 1, 300, 1), lot("commodity:42", 1, 80, 2) },
      quotes = { [42] = { unit = 100, at = 9 } } })[1]
    assert.equal("LISTED", p.status)
  end)

  it("requires a fresh quote before projecting an unlisted position", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) },
      quotes = { [42] = { unit = 200, at = 0 } }, now = 11 })[1]
    assert.is_nil(p.projectedNet)
    assert.is_nil(p.profit)
  end)

  -- WoW: Forever (Decision 11, 3c task 9): the player's own full scan IS the market there, and
  -- the live walk often waits on the throttle -- so with no fresh quote, the projection prices
  -- from the scan's value instead of sitting unknown. Posting and cancelling are untouched: they
  -- still wait for a live price (see Core/CancelQueue.lua and GC.PostQueue's own no_fresh_price).
  describe("WoW: Forever's scan fallback (args.scanProjects)", function()
    before_each(function()
      -- The copper-level grid a client with SupportsCopperValues true reports (GC.Flips.PriceStep)
      -- -- Forever's own book, unlike retail's whole-silver-only one.
      _G.C_AuctionHouse = { SupportsCopperValues = function() return true end }
    end)

    after_each(function() _G.C_AuctionHouse = nil end)

    it("projects bag stock at the scan's value when no live quote is fresh", function()
      local args = { acquisitions = { batch("acq:1", "goldcap", 10, 500, 1, nil, nil, 2589, "commodity:2589") },
        bagStock = { { positionKey = "commodity:2589", itemID = 2589, quantity = 10, isCommodity = true } },
        quotes = {}, statsByItemID = { [2589] = { mv = 70, source = "scan" } } }
      args.scanProjects = true
      local p = build(args)[1]
      assert.equal(math.floor(10 * 70 * 95 / 100), p.projectedNet)
      -- The figure is the whole fact: no field names where it came from (final review m9 -- one
      -- nothing read).
      assert.is_nil(p.projectedFromScan)

      args.scanProjects = nil
      -- Retail (or Forever before the flag is set): unchanged -- mv alone still never projects.
      assert.is_nil(build(args)[1].projectedNet)
    end)

    it("never projects from an imported value, only from the player's own scan", function()
      local args = { acquisitions = { batch("acq:1", "goldcap", 10, 500, 1, nil, nil, 2589, "commodity:2589") },
        bagStock = { { positionKey = "commodity:2589", itemID = 2589, quantity = 10, isCommodity = true } },
        quotes = {}, statsByItemID = { [2589] = { mv = 70, source = "import" } } }
      args.scanProjects = true
      assert.is_nil(build(args)[1].projectedNet)
    end)
  end)

  -- The figures here are scaled up from the original 150-copper fixture so the item is worth
  -- an ordinary couple of silver: at the very bottom of the grid the recommendation lands on
  -- the 100-copper clamp, under this fixture's breakeven, and the whole RepostAdvice outcome
  -- flips to hold/loss for a reason that has nothing to do with what the test is for --
  -- ahead/outlook flowing through into a repost recommendation.
  it("carries measured outlook and a pure recommendation rather than a status label", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
      ownedLots = { lot("commodity:42", 2, 20000, 1) },
      quotes = { [42] = { unit = 15000, at = 9, levels = { { unitPrice = 10000, quantity = 3 } } } },
      statsByItemID = { [42] = { sold = 4 } } })[1]
    assert.equal(3, p.ahead)
    assert.equal(4, p.soldPerDay)
    assert.equal("repost", p.recommendation.action)
    assert.equal(15000, p.recommendation.rec.unit)
    assert.equal(10527, p.recommendation.rec.breakeven)
  end)

  -- Same scaling as the test above, for the same reason.
  it("carries a direct RecommendPost decision for unlisted exact stock and no fallback without a quote", function()
    local advised = build({ acquisitions = { batch("acq:1", "goldcap", 2, 20000, 1) },
      quotes = { [42] = { unit = 15000, at = 9, levels = { { unitPrice = 15000, quantity = 3 } } } },
      statsByItemID = { [42] = { sold = 5 } } })[1]
    assert.equal(15000, advised.recommendation.unit)
    assert.equal("match", advised.recommendation.mode)
    assert.equal(10527, advised.recommendation.breakeven)
    assert.equal(5, advised.soldPerDay)
    local noQuote = build({ acquisitions = { batch("acq:2", "goldcap", 1, 100, 1) } })[1]
    assert.is_nil(noQuote.recommendation)
  end)

  -- `position.postRecommendation` answers a narrower, always-the-same question --
  -- "what would I list the stock in my BAGS at" -- independently of what
  -- `position.recommendation` says, which sometimes answers a different question
  -- entirely (RepostAdvice's "should I cancel and relist the lot that's already
  -- up", once coverage is COMPLETE and something is already listed). GC.PostQueue
  -- reads this field, not `recommendation`, precisely so a position that is BOTH
  -- partly listed AND still holds bag stock still gets a post price for the bags.
  describe("postRecommendation", function()
    it("is absent when there is no bag stock, even when recommendation is not", function()
      local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 20000, 1) },
        ownedLots = { lot("commodity:42", 1, 20000, 1) },
        quotes = { [42] = { unit = 20000, at = 9 } } })[1]
      assert.equal(0, p.bagQty)
      assert.is_not_nil(p.recommendation) -- RepostAdvice fires; the row still has something to say
      assert.is_nil(p.postRecommendation)
    end)

    -- The two cases where a branch already answers "what would I list the bag stock at" today:
    -- COMPLETE coverage with nothing listed yet (RecommendPost, no cost-basis gate), and bag
    -- stock GoldCap never bought at all (RecommendPost with a nil paidUnit). postRecommendation
    -- must compute the identical value in both, or the row and the queue could disagree about
    -- a position neither of these two new cases even touches.
    it("equals recommendation when coverage is COMPLETE and nothing is listed yet", function()
      local p = build({ acquisitions = { batch("acq:1", "goldcap", 50, 500000, 1) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 50,
          isCommodity = true } },
        quotes = { [42] = { unit = 20000, at = 9 } } })[1]
      assert.equal("COMPLETE", p.coverage)
      assert.equal(0, p.listedQty)
      assert.equal(50, p.bagQty)
      assert.is_not_nil(p.recommendation)
      assert.same(p.recommendation, p.postRecommendation)
    end)

    it("equals recommendation for untracked bag stock GoldCap never bought", function()
      local p = build({
        bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 40,
          isCommodity = true } },
        quotes = { [42] = { unit = 20000, at = 9 } } })[1]
      assert.not_equal("COMPLETE", p.coverage)
      assert.equal(40, p.bagQty)
      assert.is_not_nil(p.recommendation)
      assert.same(p.recommendation, p.postRecommendation)
    end)

    -- The defect this field exists to fix: COMPLETE coverage, some of the stock already
    -- listed, AND some still in the bags (bought 100, posted 50, 50 left to post).
    -- `recommendation` here is RepostAdvice-shaped ({action, reason, rec}, no top-level
    -- `.unit`) -- it answers "should I cancel and relist the 50 that are already up", not
    -- "what should the other 50 in my bags list at". postRecommendation answers the second
    -- question regardless of what the first one says.
    it("still answers 'what would I post the bags at' when recommendation is RepostAdvice-shaped", function()
      local p = build({ acquisitions = { batch("acq:1", "goldcap", 100, 1000000, 1) },
        ownedLots = { lot("commodity:42", 50, 15000, 1) },
        bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 50,
          isCommodity = true } },
        quotes = { [42] = { unit = 20000, at = 9 } } })[1]
      assert.equal("COMPLETE", p.coverage)
      assert.is_true(p.listedQty > 0)
      assert.equal(50, p.bagQty)
      assert.is_nil(p.recommendation.unit) -- RepostAdvice shape: no top-level .unit to copy
      assert.is_not_nil(p.postRecommendation)
      assert.is_true(p.postRecommendation.unit > 0)
      assert.equal(0, p.postRecommendation.unit % 100)
    end)
  end)

  it("keeps every batch and owned lot alongside bounded queue facts", function()
    local p = build({ acquisitions = {
      batch("acq:1", "goldcap", 1, 100, 1), batch("acq:2", "manual", 2, 400, 2),
    }, ownedLots = { lot("commodity:42", 1, 180, 11, 1), lot("commodity:42", 2, 220, 12, 2) },
      quotes = { [42] = { unit = 150, at = 9, levels = { { unitPrice = 120, quantity = 3 }, { unitPrice = 180, quantity = 4 } } } },
      statsByItemID = { [42] = { sold = 2 } } })[1]
    assert.equal(2, #p.batches)
    assert.equal(2, #p.ownedLots)
    assert.equal(3, p.ahead)
    assert.equal(2, p.soldPerDay)
    assert.equal(3, p.outlook.days)
    assert.equal(11, p.ownedLots[1].auctionID)
    assert.equal(12, p.ownedLots[2].auctionID)
    assert.equal("hold", p.recommendation.action)
    assert.equal("loss", p.recommendation.reason)
  end)

  it("never authorizes stale display data for post or repost plans", function()
    local unlisted = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) },
      quotes = { [42] = { unit = 200, at = 0 } }, now = 11 })[1]
    local listed = build({ acquisitions = { batch("acq:2", "goldcap", 1, 100, 1) },
      ownedLots = { lot("commodity:42", 1, 200, 1) },
      quotes = { [42] = { unit = 150, at = 0 } }, now = 11 })[1]

    assert.equal(200, unlisted.displayMarketUnit)
    assert.is_nil(unlisted.freshMarketUnit)
    assert.is_nil(unlisted.projectedNet)
    assert.is_nil(GC.SellPositions.BuildPostPlan(unlisted, { itemID = 42, exactQty = 1 },
      { unit = unlisted.displayMarketUnit, at = 0 }))
    assert.equal(150, listed.displayMarketUnit)
    assert.is_nil(listed.freshMarketUnit)
    assert.equal(190, listed.projectedNet)
    assert.is_nil(GC.SellPositions.BuildRepostPlan(listed, 1,
      { unit = listed.displayMarketUnit, at = 0 }))
  end)

  it("never treats a contradictory fresh-marked stale display quote as fresh", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) },
      ownedLots = { lot("commodity:42", 1, 200, 1) },
      quotes = { [42] = { unit = 150, at = 9, fresh = true, stale = true } } })[1]
    assert.equal(150, p.displayMarketUnit)
    assert.is_nil(p.freshMarketUnit)
    assert.equal(190, p.projectedNet)
  end)

  it("makes no cost outrank an undercut listing", function()
    local p = build({ ownedLots = { lot("commodity:42", 1, 200, 1) },
      quotes = { [42] = { unit = 100, at = 9 } } })[1]
    assert.equal("NO_COST", p.status)
  end)

  it("scopes positions to exactly one character and region", function()
    local legacy = batch("acq:legacy", "manual", 1, 1, 3)
    legacy.character, legacy.region = nil, nil
    local acquisitions = {
      batch("acq:a", "goldcap", 1, 100, 1, "A-R", "eu"),
      batch("acq:b", "auction_house", 1, 900, 2, "B-R", "eu"),
      legacy,
    }
    local p = build({ acquisitions = acquisitions, ownedLots = { lot("commodity:42", 1, 200, 1) } })[1]
    assert.same({ goldcap = 1 }, p.sources)
    assert.equal(100, p.knownCost)
    assert.equal(90, p.profit)
    local repost = GC.SellPositions.BuildRepostPlan(p, 1, 150)
    assert.equal(100, repost.cost)
  end)

  -- The dock's two totals (owner, 2026-10-10): what a set of listings brings in once the
  -- auction house has taken its 5%, and what that leaves after what the stock cost -- the second
  -- only while the cost of all of it is known.
  -- What one row's YOU GET and its margin say. Owner, 2026-10-15: two Frozen Spellthread bought at
  -- 600g, asked at 978g 99s each, read 1,957g and +63% -- the auction house's 5% left out, though
  -- the totals under the list took it.
  describe("Net and Margin", function()
    it("is what a sale brings in after the 5% cut, and what that makes over the cost", function()
      assert.equal(18600810, GC.SellPositions.Net(2, 9789900)) -- 1,860g 08s 10c, not 1,957g 98s
      assert.equal(55, GC.SellPositions.Margin(9789900, 6000000))
      assert.equal(-5, GC.SellPositions.Margin(6000000, 6000000)) -- at cost, the cut is the loss
      assert.equal(0, GC.SellPositions.Margin(GC.Flips.Breakeven(6000000), 6000000))
    end)

    -- To the nearest percent, and whether it is a loss at all said apart: a price a hair under the
    -- breakeven rounds to 0 and still loses money, and "+0%" beside the red "below the breakeven"
    -- would say it does not. Rounding down instead read 278g on 269g 99s paid as -3% (owner,
    -- 2026-10-16); it is -2.2%.
    it("rounds to the nearest percent and says a loss apart", function()
      assert.same({ 0, true }, { GC.SellPositions.Margin(630000, 600000) }) -- -0.25%
      assert.same({ -2, true }, { GC.SellPositions.Margin(2780000, 2699900) }) -- -2.18%
      assert.same({ 0, false }, { GC.SellPositions.Margin(GC.Flips.Breakeven(6000000), 6000000) })
      assert.equal(55, GC.SellPositions.Margin(9789900, 6000000)) -- +55.007%
      -- And a whole percent is that percent, never a float's hair under it.
      assert.equal(-5, GC.SellPositions.Margin(1000001, 1000001))
      assert.equal(29, GC.SellPositions.Margin(129, 95))
    end)

    it("is the figure Proceeds adds up, a line at a time", function()
      local paid = { coverage = "COMPLETE", knownQty = 1, knownCost = 6000000 }
      assert.equal(GC.SellPositions.Net(2, 9789900),
        GC.SellPositions.Proceeds({ { qty = 2, unit = 9789900, position = paid } }))
    end)

    -- floor(floor(qty * unit) * 95 / 100): each product goes straight while it is under 2^52, and bit
    -- by bit past it (mulDivFloor). The reference splits 95/100 = 19/20 at a multiple of 20, where no
    -- double rounds, so it holds on the 5.1 that CI runs as well as on a newer Lua.
    it("is exact on either side of where a product stops going straight", function()
      local function reference(qty, unit)
        local value = qty * unit
        if value > 9007199254740991 then return nil end
        local rest = value % 20
        return 19 * ((value - rest) / 20) + math.floor(19 * rest / 20)
      end
      local edge95 = math.floor(2 ^ 52 / 95)
      local cases = { { 0, 5 }, { 7, 0 }, { 1, 1 }, { 2, 9789900 }, { 3, 33 }, { 1, 2 ^ 52 - 1 }, { 1, 2 ^ 52 },
        { 1, 2 ^ 52 + 1 }, { 2, 2 ^ 51 + 1 }, { 1, 9007199254740991 }, { 3, 1501199875790165 } }
      for delta = -2, 2 do cases[#cases + 1] = { 1, edge95 + delta } end
      math.randomseed(1211)
      for _ = 1, 3000 do cases[#cases + 1] = { math.random(1, 2 ^ 23), math.random(1, 2 ^ 30) } end
      for _, case in ipairs(cases) do
        local net = GC.SellPositions.Net(case[1], case[2])
        assert.equal(reference(case[1], case[2]), net, ("Net(%.0f, %.0f)"):format(case[1], case[2]))
        -- A whole number, never "19000.0" on a Lua that tells the two apart.
        local mathType = rawget(math, "type") -- Lua 5.3 and later only
        if net and mathType then assert.equal("integer", mathType(net)) end
      end
    end)

    it("is nil without both figures, or past exact accounting", function()
      assert.is_nil(GC.SellPositions.Net(nil, 100))
      assert.is_nil(GC.SellPositions.Net(2, nil))
      assert.is_nil(GC.SellPositions.Net(9007199254740991, 2))
      assert.is_nil(GC.SellPositions.Margin(100, nil))
      assert.is_nil(GC.SellPositions.Margin(nil, 100))
      assert.is_nil(GC.SellPositions.Margin(100, 0))
    end)
  end)

  describe("Proceeds", function()
    local function line(qty, unit, position) return { qty = qty, unit = unit, position = position } end
    local paid = { coverage = "COMPLETE", knownQty = 10, knownCost = 1000 } -- 100 a unit

    it("adds up what each line brings in after the 5% cut, a line at a time", function()
      -- 2 x 1000 = 2000 -> 1900; 1 x 501 = 501 -> 475.95, floored per line
      assert.equal(1900 + 475, GC.SellPositions.Proceeds({ line(2, 1000, paid), line(1, 501, paid) }))
    end)

    it("takes what the stock cost from it, a loss as well as a gain", function()
      assert.equal(1900 - 200, select(2, GC.SellPositions.Proceeds({ line(2, 1000, paid) })))
      assert.equal(47 - 100, select(2, GC.SellPositions.Proceeds({ line(1, 50, paid) })))
    end)

    it("leaves the profit out when the cost of any line is not fully known", function()
      local partial = { coverage = "PARTIAL", knownQty = 1, knownCost = 10, exposureQty = 2 }
      local proceeds, profit = GC.SellPositions.Proceeds({ line(2, 1000, paid), line(1, 1000, partial) })
      assert.equal(2850, proceeds)
      assert.is_nil(profit)
      assert.is_nil(select(2, GC.SellPositions.Proceeds({ line(1, 1000, nil) })))
    end)

    it("is nil for nothing to add up, never a zero that reads as a result", function()
      assert.is_nil(GC.SellPositions.Proceeds({}))
      assert.is_nil(GC.SellPositions.Proceeds(nil))
    end)

    it("fails closed when a total would overflow exact accounting", function()
      local max = 9007199254740991
      local proceeds, profit = GC.SellPositions.Proceeds({ line(max, 2, paid) })
      assert.is_nil(proceeds)
      assert.is_nil(profit)
      assert.is_nil(GC.SellPositions.Proceeds({ line(1, max, paid), line(1, max, paid) }))
    end)
  end)

  it("fails closed when batch tracked and source quantities overflow exact accounting", function()
    local max = 9007199254740991
    local p = build({ acquisitions = {
      batch("acq:1", "goldcap", max, max, 1), batch("acq:2", "goldcap", 1, 1, 2),
    }, ownedLots = { lot("commodity:42", 1, 1, 1) } })[1]
    assert.not_equal("COMPLETE", p.coverage)
    assert.is_nil(p.trackedQty)
    assert.is_nil(p.sources.goldcap)
    assert.is_nil(p.projectedNet)
    assert.is_nil(GC.SellPositions.BuildRepostPlan(p, 1, 1))
  end)

  it("fails closed when owned-lot quantities, values, or FIFO skip ranges overflow", function()
    local max = 9007199254740991
    local first = lot("commodity:42", max, 1, 1, 1)
    local second = lot("commodity:42", 1, 1, 2, nil)
    local p = build({ acquisitions = { batch("acq:1", "goldcap", max, max, 1) },
      ownedLots = { first, second } })[1]
    assert.not_equal("COMPLETE", p.coverage)
    assert.is_nil(p.listedValue)
    assert.is_nil(GC.SellPositions.BuildRepostPlan(p, 1, 1))
    assert.is_nil(GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 1 }, 1))
  end)

  it("normalizes missing lot timestamps for stable FIFO sorting without mutating input", function()
    local undated = lot("commodity:42", 1, 100, 2, nil)
    undated.firstSeenAt = nil
    local dated = lot("commodity:42", 1, 100, 1, 1)
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 2, 200, 1) },
      ownedLots = { dated, undated } })[1]
    assert.equal(2, p.ownedLots[1].auctionID)
    assert.equal(1, p.ownedLots[2].auctionID)
    assert.is_nil(undated.firstSeenAt)
    assert.is_nil(undated.allocation)
  end)

  it("reserves listed FIFO quantity before allocating an exact post quantity", function()
    local p = build({ acquisitions = {
      batch("acq:1", "goldcap", 2, 101, 1), batch("acq:2", "manual", 2, 400, 2),
    }, ownedLots = { lot("commodity:42", 2, 200, 9) } })[1]
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 1 }, 300)
    assert.equal(1, plan.quantity)
    assert.equal(200, plan.cost)
    assert.equal("acq:2", plan.allocations[1].batchID)
  end)

  -- How many (owner, 2026-10-10): the seller's number lists fewer, never more than is here.
  it("lists the quantity the seller asked for, and never more than the bags hold", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    local function quantity(asked)
      return GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 300, { overrideQuantity = asked }).quantity
    end
    assert.equal(2, quantity(2))
    assert.equal(5, quantity(9))
    assert.equal(5, quantity(0))
    assert.equal(5, quantity(nil))
  end)

  -- F5 queue-at-exit: the plan must list at the same number the recommendation displayed --
  -- the raise mirrors the postFloor raise right above it in BuildPostPlan, and can only ever
  -- move the price UP, so a stale queue quote can delay a sale but never underprice one.
  it("lists at the queue price when the recommendation chose to queue at the exit", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    p.postRecommendation = { mode = "queue", unit = 27300 }
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 19800)
    assert.equal(27300, plan.unitPrice)
  end)

  it("ignores a queue recommendation that sits below the fresh quote", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    p.postRecommendation = { mode = "queue", unit = 15000 }
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 19800)
    assert.equal(19800, plan.unitPrice)
  end)

  it("leaves the plan price alone for non-queue recommendations", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    p.postRecommendation = { mode = "match", unit = 27300 }
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 19800)
    assert.equal(19800, plan.unitPrice)
  end)

  -- Posts what is in the bags, not what GoldCap has a receipt for. Listed units
  -- are on the auction house and not in the bags, so the bag count already IS
  -- "everything not yet listed" -- the old min(tracked - listed, bags) capped a
  -- real 9-unit stack at the 3 units GoldCap happened to know the price of, and
  -- refused outright for anything it had never seen bought.
  it("posts the whole bag quantity and reports how much of it is costed", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) },
      ownedLots = { lot("commodity:42", 2, 200, 1) } })[1]
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 9 }, 250)
    assert.equal(9, plan.quantity)
    -- Three of the nine are covered by the tracked purchase, so the cost of this
    -- post is not known exactly and is reported as unknown rather than guessed.
    assert.is_false(plan.costKnown)
    assert.is_nil(plan.cost)
  end)

  it("costs a post exactly when every unit of it is covered", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) },
      ownedLots = { lot("commodity:42", 2, 200, 1) } })[1]
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 3 }, 250)
    assert.equal(3, plan.quantity)
    assert.is_true(plan.costKnown)
    assert.equal(300, plan.cost)
  end)

  it("posts untracked bag stock that GoldCap never bought", function()
    local p = build({ bagStock = { { positionKey = "commodity:42", itemID = 42,
      itemName = "Ore", quantity = 40, isCommodity = true } } })[1]
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 40 }, 250)
    assert.equal(40, plan.quantity)
    assert.is_false(plan.costKnown)
    -- Part 0 (silver-grid fix): BuildPostPlan now normalizes its unitPrice to whole silver via
    -- SilverUp, so the raw 250-copper freshQuote used here rounds up to 300 rather than posting
    -- at a price PostCommodity would have silently rejected.
    assert.equal(300, plan.unitPrice)
  end)

  -- Everything farmed, crafted, milled or bought before GoldCap existed. It used
  -- to be invisible here: a position existed only if GoldCap had a purchase
  -- receipt for it or the player already had it listed.
  it("builds a position out of bag stock alone and still advises a price", function()
    local p = build({
      bagStock = { { positionKey = "commodity:42", itemID = 42, itemName = "Ore", quantity = 40,
        isCommodity = true } },
      quotes = { [42] = { unit = 500, at = 10 } },
      statsByItemID = { [42] = { sold = 100 } },
      now = 10,
    })[1]
    assert.equal(40, p.bagQty)
    assert.equal("Ore", p.itemName)
    assert.equal(500, p.freshMarketUnit)
    -- No cost basis means no breakeven and no below-cost warning, rather than a
    -- cost invented from the market price.
    assert.is_not_nil(p.recommendation)
    assert.is_nil(p.recommendation.breakeven)
    assert.is_false(p.recommendation.belowCost)
  end)

  it("folds bag stock into the position its purchases and listings already share", function()
    local p = build({
      acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) },
      ownedLots = { lot("commodity:42", 2, 200, 1) },
      bagStock = { { positionKey = "commodity:42", itemID = 42, quantity = 9, isCommodity = true } },
    })
    assert.equal(1, #p)
    assert.equal(9, p[1].bagQty)
    assert.equal(2, p[1].listedQty)
    assert.equal(5, p[1].trackedQty)
  end)

  it("fails closed on an ambiguous normal-item bag variant", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1, nil, nil, 42, "item:42:10:0:0") } })[1]
    local plan, reason = GC.SellPositions.BuildPostPlan(p,
      { itemID = 42, exactQty = 1, positionKey = "item:42:20:0:0" }, 200)
    assert.is_nil(plan)
    assert.equal("ambiguous_variant", reason)
  end)

  it("reposts one concrete auction and its precomputed FIFO slice", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1), batch("acq:2", "manual", 2, 500, 2) },
      ownedLots = { lot("commodity:42", 1, 200, 11, 1), lot("commodity:42", 2, 300, 12, 2) } })[1]
    local plan = GC.SellPositions.BuildRepostPlan(p, 12, 250)
    assert.equal(12, plan.auctionID)
    assert.equal(2, plan.quantity)
    assert.equal(500, plan.cost)
    assert.is_true(plan.costKnown)
    assert.equal("acq:2", plan.allocations[1].batchID)
  end)

  it("rejects an action without a fresh quote, but reposts stock it cannot cost", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) },
      ownedLots = { lot("commodity:42", 2, 200, 1) } })[1]
    local plan, reason = GC.SellPositions.BuildRepostPlan(p, 1, { unit = 150, stale = true })
    assert.is_nil(plan)
    assert.equal("stale_quote", reason)
    -- A repost CANCELS a live lot. What its units cost cannot make cancelling unsafe, and no
    -- caller reads plan.cost or plan.allocations for a repost at all -- so refusing on an
    -- incomplete FIFO slice guarded nothing and left Repost permanently dead on every listing
    -- GoldCap has no purchase record for: farmed, crafted, or bought before it was installed.
    -- BuildPostPlan, which spends and lists, has always returned costKnown = false instead of
    -- refusing; this is the pair being inconsistent in the more dangerous direction.
    plan = GC.SellPositions.BuildRepostPlan(p, 1, 150)
    assert.equal(1, plan.auctionID)
    assert.equal(2, plan.quantity)
    assert.equal(150, plan.unitPrice)
    assert.is_false(plan.costKnown)
    assert.is_nil(plan.cost)
    assert.same({}, plan.allocations)
  end)

  it("fails closed when an action receives a timestamped quote without fresh proof", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 1, 100, 1) },
      ownedLots = { lot("commodity:42", 1, 200, 1) } })[1]
    local plan, reason = GC.SellPositions.BuildRepostPlan(p, 1, { unit = 150, at = 0 })
    assert.is_nil(plan)
    assert.equal("stale_quote", reason)
    plan = GC.SellPositions.BuildRepostPlan(p, 1, { unit = 150, fresh = true })
    assert.equal(150, plan.unitPrice)
  end)

  it("fails malformed post positions closed instead of matching a missing variant key", function()
    -- No position key at all. The caller proves a plan belongs to the clicked row
    -- by comparing keys, and nil == nil passes that check, so this has to fail
    -- here rather than be caught downstream.
    local plan, reason = GC.SellPositions.BuildPostPlan({ itemID = 42, trackedQty = 1,
      listedQty = 0, batches = {} }, { itemID = 42, exactQty = 1 }, 150)
    assert.is_nil(plan)
    assert.equal("missing_position_key", reason)
  end)

  -- Pricing a sale off the cheapest row in the book prices it off the player's own auction as
  -- soon as they are the cheapest, so every repost walks their own price down against nobody.
  describe("CheapestCompetingUnit", function()
    it("ignores the player's own listings and returns the cheapest real competitor", function()
      assert.equal(60000, GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 55000, quantity = 240, ownerQty = 240, ownerItem = true },
        { unitPrice = 60000, quantity = 100 },
        { unitPrice = 65000, quantity = 2684 },
      }))
    end)

    -- The owner's real case: 110 competitor units already sat at 5g50s and his 130 joined the
    -- same price point. Matching that price was correct -- posting above it would have queued
    -- his stock behind someone else's -- so a shared level must still count as competition.
    it("keeps a level the player shares with real competitors", function()
      assert.equal(55000, GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 55000, quantity = 240, ownerQty = 130, ownerItem = true },
        { unitPrice = 60000, quantity = 100 },
      }))
    end)

    it("skips a level that is entirely the player's own", function()
      assert.equal(60000, GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 55000, quantity = 130, ownerQty = 130, ownerItem = true },
        { unitPrice = 60000, quantity = 100 },
      }))
    end)

    -- Without a count the level cannot be split, so it is skipped: erring high costs a match,
    -- erring low restarts the undercut spiral.
    it("skips an unsplittable owner level when the API reports no count", function()
      assert.equal(60000, GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 55000, quantity = 300, ownerItem = true },
        { unitPrice = 60000, quantity = 10 },
      }))
    end)

    it("returns nothing when the player is the only seller", function()
      assert.is_nil(GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 55000, quantity = 240, ownerQty = 240, ownerItem = true },
      }))
      assert.is_nil(GC.SellPositions.CheapestCompetingUnit({}))
      assert.is_nil(GC.SellPositions.CheapestCompetingUnit(nil))
    end)

    it("is not fooled by an unsorted book or an invalid price", function()
      assert.equal(60000, GC.SellPositions.CheapestCompetingUnit({
        { unitPrice = 90000, quantity = 5 },
        { unitPrice = 0, quantity = 5 },
        { unitPrice = 60000, quantity = 5 },
      }))
    end)
  end)

  -- PostItem pins ONE ItemLocation, so a normal item posts its largest stack and no more, while
  -- bagQty is the sum of every stack. The tab ranked and totalled on the sum, so five stacks of
  -- twenty promised a hundred units and the click listed twenty.
  it("[S11] carries the postable quantity: one stack for an item, the whole pool for a commodity", function()
    GC = helper.loadModule("Core/BagStock.lua", GC)
    local item = build({ bagStock = {
      { positionKey = "item:42:100:0:0", itemID = 42, quantity = 100, isCommodity = false,
        stacks = { { bag = 0, slot = 1, quantity = 20 }, { bag = 0, slot = 2, quantity = 80 } } },
    } })[1]
    assert.equal(100, item.bagQty)
    assert.equal(80, item.postableQty)
    local commodity = build({ bagStock = {
      { positionKey = "commodity:42", itemID = 42, quantity = 100, isCommodity = true,
        stacks = { { bag = 0, slot = 1, quantity = 20 }, { bag = 0, slot = 2, quantity = 80 } } },
    } })[1]
    assert.equal(100, commodity.postableQty)
  end)

  -- The row publishes postRecommendation.unit, and PRICE / UNIT, YOU GET, PROFIT and the posting
  -- queue's label are all computed from it. The plan re-rounded the RAW ask with SilverUp
  -- instead -- and RecommendPost normalises its match candidate with SilverDown -- so an
  -- off-grid ask (an item auction's unit price is buyoutAmount/quantity, which need not sit on
  -- the grid) gave one click two prices a silver apart.
  it("[S15] posts at the same grid price the recommendation published", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    p.postRecommendation = { mode = "match", unit = 19700 } -- SilverDown(19719): what the row shows
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 19719)
    assert.equal(19700, plan.unitPrice)
  end)

  -- ...but only ever the same candidate, rounded the other way. A recommendation computed
  -- against an older, cheaper book must not drag a post under today's ask: that would be a
  -- stale number causing an underpriced sale, which is the one failure the raises above are all
  -- shaped to avoid.
  it("[S15] never lets a recommendation below today's ask drag the post down", function()
    local p = build({ acquisitions = { batch("acq:1", "goldcap", 5, 500, 1) } })[1]
    p.postRecommendation = { mode = "match", unit = 9000 }
    local plan = GC.SellPositions.BuildPostPlan(p, { itemID = 42, exactQty = 5 }, 19719)
    assert.equal(19800, plan.unitPrice)
  end)
end)

-- A seller could see the price GoldCap picked and had no way to see it, question it or change
-- it -- the one number on the Sell tab that spends real gold was the one number they could not
-- touch. The floor and queue raises below it exist to stop the ADDON underpricing on its own,
-- against a thin cheap lot it cannot tell from a real market; they were never a veto on a
-- seller who has read the book. So a chosen price REPLACES them, and the plan reports what
-- that means instead of clamping it back.
describe("a price the seller chose", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/SellPositions.lua", GC)
  end)

  local function position(over)
    local p = {
      positionKey = "commodity:42", scopeKey = "eu\1A-R\1commodity:42", itemID = 42,
      coverage = "UNKNOWN", batches = {}, ownedLots = {}, listedQty = 0,
      knownQty = 0, knownCost = 0, postFloor = 500000,
    }
    for k, v in pairs(over or {}) do p[k] = v end
    return p
  end
  local BAGS = { itemID = 42, exactQty = 10, positionKey = "commodity:42" }
  local QUOTE = { unit = 300000, fresh = true }

  it("raises to the underprice floor when nobody has chosen a price", function()
    local plan = GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE)
    assert.equal(500000, plan.unitPrice)
    assert.is_false(plan.chosen)
    assert.is_false(plan.belowFloor)
  end)

  it("lists at the chosen price instead, floor and all", function()
    local plan = GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE, { overrideUnit = 420000 })
    assert.equal(420000, plan.unitPrice)
    assert.is_true(plan.chosen)
    -- Reported, not refused: the caller says it out loud before the second click.
    assert.is_true(plan.belowFloor)
  end)

  it("does not report a floor breach for a chosen price above it", function()
    local plan = GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE, { overrideUnit = 900000 })
    assert.equal(900000, plan.unitPrice)
    assert.is_false(plan.belowFloor)
  end)

  -- PostCommodity/PostItem silently reject a price with a non-zero copper remainder, so a
  -- typed number has to land on the same 100-copper grid every derived one does. SilverUp,
  -- never down: rounding a chosen price DOWN would list under what the seller asked for.
  it("rounds a typed price up onto the silver grid the auction house accepts", function()
    local plan = GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE, { overrideUnit = 420001 })
    assert.equal(0, plan.unitPrice % 100)
    assert.is_true(plan.unitPrice >= 420001)
  end)

  it("says when a chosen price lists below what the stock cost", function()
    local p = position({ coverage = "COMPLETE", knownQty = 10, knownCost = 6000000 }) -- 600000/unit
    local under = GC.SellPositions.BuildPostPlan(p, BAGS, QUOTE, { overrideUnit = 550000 })
    assert.is_true(under.belowCost)
    local over = GC.SellPositions.BuildPostPlan(p, BAGS, QUOTE, { overrideUnit = 650000 })
    assert.is_false(over.belowCost)
  end)

  -- The auction house keeps 5% of a sale, so a price between what a unit cost and that cost over
  -- 0.95 still loses money: the breakeven Core/Flips.lua's RecommendPost and the post queue
  -- already held back to, and that the price control's red and its COST fill did not.
  it("calls a price under the breakeven the 5% cut puts above the cost below cost", function()
    local p = position({ coverage = "COMPLETE", knownQty = 10, knownCost = 6000000 }) -- 600000/unit
    local risk = GC.SellPositions.PriceRisk(p, 620000)
    assert.equal(600000, risk.paidUnit)
    assert.equal(631579, risk.breakeven) -- 600000 / 0.95, rounded up
    assert.is_true(risk.belowCost)
    assert.is_false(GC.SellPositions.PriceRisk(p, 631579).belowCost)
    assert.is_true(GC.SellPositions.BuildPostPlan(p, BAGS, QUOTE, { overrideUnit = 620000 }).belowCost)
    assert.is_nil(GC.SellPositions.PriceRisk(position(), 620000).breakeven)
  end)

  -- Looted, farmed for free, or a cost under a copper a unit: nothing to break even against.
  it("has no breakeven for stock that cost nothing", function()
    local risk = GC.SellPositions.PriceRisk(position({ coverage = "COMPLETE", knownQty = 10, knownCost = 0 }), 620000)
    assert.equal(0, risk.paidUnit)
    assert.is_nil(risk.breakeven)
    assert.is_false(risk.belowCost)
  end)

  it("cannot be talked into a nonsense price", function()
    for _, bad in ipairs({ 0, -1, 0 / 0, math.huge }) do
      local plan = GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE, { overrideUnit = bad })
      assert.is_false(plan.chosen)
      assert.equal(500000, plan.unitPrice) -- the derived price, untouched
    end
    assert.is_false(GC.SellPositions.BuildPostPlan(position(), BAGS, QUOTE, {}).chosen)
  end)

  -- The freshness contract is untouched: a chosen price still needs a live quote behind it,
  -- because everything else about the post -- the pin, the requote check -- is built on one.
  it("still refuses without a fresh quote, chosen price or not", function()
    assert.is_nil(GC.SellPositions.BuildPostPlan(position(), BAGS, nil, { overrideUnit = 420000 }))
  end)
end)
