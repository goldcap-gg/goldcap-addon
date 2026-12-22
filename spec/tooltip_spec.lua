local helper = require("spec.spec_helper")

describe("Tooltip.BuildLines", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    -- Trigger before Tooltip, as the .toc loads them: a realm item's line is the region
    -- reference GC.Trigger.RealmReference picks, not a second copy of that rule here.
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  it("returns nil without a value", function()
    assert.is_nil(GC.Tooltip.BuildLines(nil, 0))
  end)

  it("builds money + sold lines for fresh commodity data", function()
    local lines = GC.Tooltip.BuildLines({ mv = 123400, sold = 52.34, ts = 1000 }, 2000)
    assert.equal(2, #lines)
    assert.equal("money", lines[1].kind)
    assert.equal("GoldCap value", lines[1].label)
    assert.equal(123400, lines[1].copper)
    assert.equal("Sold per day", lines[2].left)
    assert.equal("52", lines[2].right) -- a whole number from 10 up: see "counts" below
  end)

  it("falls back to listings for item data", function()
    local lines = GC.Tooltip.BuildLines({ mv = 990000, listings = 14, ts = 1000 }, 2000)
    assert.equal("Listings", lines[2].left)
    assert.equal("14", lines[2].right)
  end)

  -- currentQty and listings ride the import string's verification token, which the server
  -- writes for commodities only (routes/addon.ts). So the depth line is an imported-commodity
  -- line by construction: the bundled snapshot carries no verification at all, and a realm
  -- item from an I token has no depth to report.
  it("shows the shelf and how long it lasts for a verified commodity", function()
    local lines = GC.Tooltip.BuildLines(
      { mv = 12400, sold = 86, currentQty = 4210, listings = 68, ts = 1000, source = "import" }, 2000)
    assert.equal("Sold per day", lines[2].left)
    assert.equal("Listed", lines[3].left)
    assert.equal("4,210 · 48d", lines[3].right)
  end)

  it("shows the shelf alone when nothing is selling to divide by", function()
    local lines = GC.Tooltip.BuildLines(
      { mv = 12400, currentQty = 4210, listings = 68, ts = 1000, source = "import" }, 2000)
    assert.equal("Listed", lines[2].left)
    assert.equal("4,210", lines[2].right)
    for _, ln in ipairs(lines) do
      assert.not_equal("Listings", ln.left) -- the shelf count replaces the auction count
    end
  end)

  it("falls back to the auction count when the shelf is empty or unknown", function()
    for _, value in ipairs({
      { mv = 990000, listings = 14, ts = 1000 },
      { mv = 990000, listings = 14, currentQty = 0, ts = 1000, source = "import" },
    }) do
      local lines = GC.Tooltip.BuildLines(value, 2000)
      assert.equal("Listings", lines[2].left)
      assert.equal("14", lines[2].right)
    end
  end)

  -- The two lines were an if/elseif before the shelf line existed, so no item ever showed
  -- both. Nothing in the bundled table sets `s` and `l` together today, but the exclusivity
  -- is what the tooltip's width was drawn against -- keep it rather than rely on that.
  it("never shows the auction count next to a sales rate", function()
    local lines = GC.Tooltip.BuildLines({ mv = 12400, sold = 86, listings = 68, ts = 1000 }, 2000)
    assert.equal(2, #lines)
    assert.equal("Sold per day", lines[2].left)
  end)

  it("appends an age line when data is older than 48h", function()
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 3 * 86400)
    assert.equal("GoldCap data age", lines[#lines].left)
    assert.equal("3d", lines[#lines].right)
  end)

  it("omits the age line for fresh data", function()
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 3600)
    assert.equal(1, #lines)
  end)

  -- The tooltip kept a 48h threshold of its own while the Sniper's banner and the Sold tab
  -- called the same data stale at 6h (yellow) and 24h (red). A player who only ever mouses
  -- over items was the last to hear about it.
  it("shows the age from the same 6h boundary the rest of the addon turns yellow at", function()
    assert.equal(1, #GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 6 * 3600 - 1))
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 6 * 3600)
    assert.equal("GoldCap data age", lines[#lines].left)
    assert.equal("6h", lines[#lines].right)
  end)

  it("shows a signed trend when the import carries one", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, sold = 5, trend = -12, ts = 1000, source = "import" }, 2000)
    assert.equal("24h trend", lines[2].left)
    assert.equal("-12%", lines[2].right)
  end)

  it("signs a positive trend too", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, trend = 7, ts = 1000, source = "import" }, 2000)
    assert.equal("+7%", lines[2].right)
  end)

  it("omits the trend line when there is none or it is flat", function()
    for _, value in ipairs({ { mv = 1000, ts = 1000 }, { mv = 1000, trend = 0, ts = 1000 } }) do
      for _, ln in ipairs(GC.Tooltip.BuildLines(value, 2000)) do
        assert.not_equal("24h trend", ln.left)
      end
    end
  end)

  it("shows what you paid when stock is held", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, ts = 1000, source = "import" }, 2000, { unitCost = 640 })
    assert.equal("money", lines[#lines].kind)
    assert.equal("You paid", lines[#lines].label)
    assert.equal(640, lines[#lines].copper)
  end)

  it("always labels bundled data with its region and age", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, ts = 0, source = "bundled" }, 3600, { region = "kr" })
    assert.equal("Bundled KR data", lines[#lines].left)
    assert.equal("1h", lines[#lines].right) -- FormatAge: "<1h" is strictly under an hour
    local fresh = GC.Tooltip.BuildLines({ mv = 1000, ts = 0, source = "bundled" }, 60, { region = "us" })
    assert.equal("<1h", fresh[#fresh].right)
  end)

  it("labels bundled data sensibly when the region is unknown", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, ts = 0, source = "bundled" }, 3600)
    assert.equal("Bundled data", lines[#lines].left)
  end)

  it("reads the region without walking the item tables", function()
    local text = assert(io.open("GoldCap/UI/Tooltip.lua")):read("*a")
    assert.is_nil(text:find("GetStatus", 1, true),
      "the tooltip path must not call GetStatus -- it counts every bundled and imported item")
    assert.is_truthy(text:find("GC.Data.Region", 1, true))
  end)

  it("still hides the age line for fresh imported data", function()
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0, source = "import" }, 3600)
    assert.equal(1, #lines)
  end)

  -- The nudge. Prices that did not come from the Companion say so in one muted line --
  -- the tooltip is the only GoldCap surface a player sees without ever opening the AH
  -- tab, so this is where the largest audience learns the Companion exists. `origin` is
  -- GC.Data.OriginState()'s word, passed by the caller like `region` is: it describes
  -- the save as a whole, not this value, so it does not belong inside `v`.
  it("nudges toward the Companion under a bundled-data line", function()
    local lines = GC.Tooltip.BuildLines({ mv = 1000, ts = 0, source = "bundled" }, 3600,
      { region = "eu", origin = "none" })
    assert.equal("hint", lines[#lines].kind)
    assert.equal("Companion keeps prices fresh: /goldcap companion", lines[#lines].text)
  end)

  it("nudges when a manual import has gone stale", function()
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0, source = "import" }, 3 * 86400,
      { origin = "manual" })
    assert.equal("hint", lines[#lines].kind)
  end)

  it("never nudges a player whose prices already come from the Companion", function()
    for _, value in ipairs({
      { mv = 1000, ts = 0, source = "bundled" }, -- bundled fallback for one item
      { mv = 100, ts = 0, source = "import" },   -- app-synced data gone stale
    }) do
      for _, ln in ipairs(GC.Tooltip.BuildLines(value, 3 * 86400, { origin = "app" })) do
        assert.not_equal("hint", ln.kind)
      end
    end
  end)

  it("stays quiet on a fresh manual import", function()
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0, source = "import" }, 3600,
      { origin = "manual" })
    assert.equal(1, #lines)
  end)

  it("reads the origin from the one source of truth", function()
    local text = assert(io.open("GoldCap/UI/Tooltip.lua")):read("*a")
    assert.is_truthy(text:find("GC.Data.OriginState", 1, true))
  end)

  it("nudges from the same 24h boundary the Sniper calls an import stale at", function()
    local quiet = GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 24 * 3600 - 1, { origin = "manual" })
    for _, ln in ipairs(quiet) do assert.not_equal("hint", ln.kind) end
    local lines = GC.Tooltip.BuildLines({ mv = 100, ts = 0 }, 24 * 3600, { origin = "manual" })
    assert.equal("hint", lines[#lines].kind)
  end)

  -- An imported realm item's `mv` is this ONE realm's median, which Core/DealMath.lua and
  -- Core/Trigger.lua both refuse to price anything from (two listings make a median of
  -- whichever is the odd one out). The tooltip printed it as "GoldCap value" anyway, on the
  -- most-seen surface in the addon.
  describe("realm items", function()
    it("shows the region reference, with the item level it was measured on", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 2700000, ref = 190000, refIlvl = 623, ts = 1000, source = "import",
          kind = "realm_item" }, 2000)
      assert.equal("money", lines[1].kind)
      assert.equal("GoldCap region price (ilvl 623)", lines[1].label)
      assert.equal(190000, lines[1].copper)
    end)

    it("takes the realm's own median when it is the lower of the two", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 90000, ref = 190000, refIlvl = 0, ts = 1000, source = "import",
          kind = "realm_item" }, 2000)
      assert.equal("GoldCap region price", lines[1].label) -- no ilvl to name
      assert.equal(90000, lines[1].copper)
    end)

    -- The T section can name a reference for an item this realm has no median for at all.
    it("prices an item the realm has no median for", function()
      local lines = GC.Tooltip.BuildLines(
        { ref = 190000, refIlvl = 610, ts = 1000, source = "import", kind = "realm_item" }, 2000)
      assert.equal(190000, lines[1].copper)
    end)

    -- With no region reference the median is all there is. It is still shown -- a player
    -- looking at an item wants a figure -- but under its own name, and alone: a median of
    -- two listings has no sale speed or depth behind it, and a second number beside it
    -- would lend the first one authority it has not got.
    it("labels a median with no region reference for what it is", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 2700000, sold = 4, trend = -12, listings = 2, ts = 1000, source = "import",
          kind = "realm_item" }, 2000)
      assert.equal(1, #lines)
      assert.equal("money", lines[1].kind)
      assert.equal("GoldCap realm median (unverified)", lines[1].label)
      assert.equal(2700000, lines[1].copper)
    end)

    it("says nothing when the import knows neither a reference nor a median", function()
      assert.is_nil(GC.Tooltip.BuildLines(
        { ts = 1000, source = "import", kind = "realm_item" }, 2000))
    end)

    -- Nothing on the realm path may imply a sale rate that was never measured, reference or
    -- not: neither figure rides a realm item's token in the first place.
    it("shows no trend, sale speed or depth beside a region price either", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 190000, ref = 190000, refIlvl = 623, sold = 4, trend = -12, currentQty = 40,
          listings = 2, ts = 1000, source = "import", kind = "realm_item" }, 2000)
      assert.equal(1, #lines)
    end)

    it("still shows what you paid for stock you are holding", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 2700000, ts = 1000, source = "import", kind = "realm_item" }, 2000,
        { unitCost = 640 })
      assert.equal("You paid", lines[#lines].label)
      assert.equal(640, lines[#lines].copper)
    end)

    -- Bundled realm items are unaffected: their figure comes from item_region_snapshots,
    -- a region-wide median already (apps/api/src/lib/addonMarketData.ts).
    it("still reports a bundled realm item as a GoldCap value", function()
      local lines = GC.Tooltip.BuildLines(
        { mv = 990000, listings = 14, ts = 0, source = "bundled", kind = "realm_item" }, 3600,
        { region = "eu" })
      assert.equal("GoldCap value", lines[1].label)
      assert.equal(990000, lines[1].copper)
    end)
  end)

  -- An auction house item-GROUP row (one "Star Belt" standing for every listing of it) is an
  -- item key: its tooltip payload carries neither a hyperlink nor a guid, so the old two-way
  -- lookup gave up on the one screen this addon exists for.
  it("resolves the item from the payload id and the shown link, not only a hyperlink", function()
    local text = assert(io.open("GoldCap/UI/Tooltip.lua")):read("*a")
    assert.is_truthy(text:find("data.id", 1, true))
    assert.is_truthy(text:find("tooltip:GetItem()", 1, true))
  end)

  describe("the live line", function()
    local LIVE = { floor = 11500, qty = 40, age = 150 }

    it("says what the auction house showed this session, before what you paid", function()
      local lines = GC.Tooltip.BuildLines({ mv = 12400, sold = 86, ts = 1000, source = "region" }, 2000,
        { live = LIVE, unitCost = 640 })
      local live, paid
      for i, ln in ipairs(lines) do
        if ln.kind == "live" then live = i end
        if ln.label == "You paid" then paid = i end
      end
      assert.is_truthy(live)
      assert.equal("On the AH now", lines[live].left)
      assert.equal(11500, lines[live].copper)
      assert.equal("40 listed · 2 min ago", lines[live].detail)
      assert.is_true(live < paid)
    end)

    it("says just now under a minute", function()
      local lines = GC.Tooltip.BuildLines({ mv = 12400, ts = 1000 }, 2000,
        { live = { floor = 11500, qty = 3, age = 59 } })
      assert.equal("3 listed · just now", lines[#lines].detail)
    end)

    it("stands alone for an item nothing else prices", function()
      local lines = GC.Tooltip.BuildLines(nil, 2000, { live = LIVE })
      assert.equal(1, #lines)
      assert.equal("live", lines[1].kind)
      assert.is_nil(GC.Tooltip.BuildLines(nil, 2000))
    end)

    it("stands alone beside a realm figure too thin to print", function()
      local lines = GC.Tooltip.BuildLines({ source = "import", kind = "realm_item", ts = 1000 }, 2000,
        { live = LIVE })
      assert.equal(1, #lines)
      assert.equal("live", lines[1].kind)
    end)

    it("never prints an age below zero", function()
      local lines = GC.Tooltip.BuildLines(nil, 2000, { live = { floor = 11500, qty = 3, age = -600 } })
      assert.equal("3 listed · just now", lines[1].detail)
    end)

    it("is drawn with the coin string, from what the Sniper's book saw", function()
      local text = assert(io.open("GoldCap/UI/Tooltip.lua")):read("*a")
      assert.is_truthy(text:find("GC.Sniper.LiveFloor(itemID, now)", 1, true))
      assert.is_truthy(text:find('ln.kind == "live"', 1, true))
      assert.is_truthy(text:find('GC.Util.CoinText(ln.copper) .. " · " .. ln.detail', 1, true))
    end)
  end)

  describe("a region-payload price", function()
    it("prints as the GoldCap value with its sales and depth", function()
      local lines = GC.Tooltip.BuildLines({ mv = 12400, sold = 86, currentQty = 4210, listings = 68,
        ts = 1000, source = "region", kind = "region_commodity" }, 2000)
      assert.equal("GoldCap value", lines[1].label)
      assert.equal("Sold per day", lines[2].left)
      assert.equal("Listed", lines[3].left)
    end)

    it("is dated by the payload once it is six hours old, and not before", function()
      local fresh = GC.Tooltip.BuildLines({ mv = 100, ts = 0, source = "region" }, 6 * 3600 - 1)
      for _, ln in ipairs(fresh) do assert.not_equal("GoldCap data age", ln.left) end
      local old = GC.Tooltip.BuildLines({ mv = 100, ts = 0, source = "region" }, 7 * 3600)
      assert.equal("GoldCap data age", old[#old].left)
      assert.equal("7h", old[#old].right)
    end)

    it("prints a realm item's region reference like the bundled one, fresh", function()
      local lines = GC.Tooltip.BuildLines({ mv = 720, listings = 11, ts = 1000, source = "region",
        kind = "realm_item" }, 2000)
      assert.equal("GoldCap value", lines[1].label)
      assert.equal(720, lines[1].copper)
      assert.equal("Listings", lines[2].left)
      assert.equal(2, #lines)
    end)
  end)

  -- Counts. A region's staple commodity sells tens of thousands a day and lists a hundred
  -- thousand, and the tooltip printed them as "29728.0" and "98470": a trailing .0 that says
  -- nothing and five digits the eye has to count. A slow seller keeps its decimal, because
  -- there 3.5 against 3 a day is the decision.
  describe("counts", function()
    local function right(lines, left)
      for _, ln in ipairs(lines) do
        if ln.left == left then return ln.right end
      end
    end

    it("prints the typical day as sold per day, with the last 24 hours under it", function()
      local lines = GC.Tooltip.BuildLines({ mv = 6744, sold = 429417, typical = 380260, ts = 1000 }, 2000)
      assert.equal("380,260", right(lines, "Sold per day"))
      assert.equal("429,417", right(lines, "Sold in the last 24h"))
      local only = GC.Tooltip.BuildLines({ mv = 6744, sold = 429417, ts = 1000 }, 2000)
      assert.equal("429,417", right(only, "Sold per day"))
      assert.is_nil(right(only, "Sold in the last 24h"))
      assert.equal("0.0", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 5, typical = 0, ts = 1000 }, 2000), "Sold per day"))
    end)

    it("keeps one decimal on a seller under ten a day", function()
      assert.equal("3.5", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 3.5, ts = 1000 }, 2000), "Sold per day"))
      assert.equal("9.9", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 9.94, ts = 1000 }, 2000), "Sold per day"))
    end)

    it("prints a faster seller as a whole number, grouped in thousands", function()
      assert.equal("29,728", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 29728, ts = 1000 }, 2000), "Sold per day"))
      assert.equal("1,234,568", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 1234567.6, ts = 1000 }, 2000), "Sold per day"))
      assert.equal("10", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 10, ts = 1000 }, 2000), "Sold per day"))
    end)

    -- 9.96 rounds to "10.0" at one decimal, which is the very figure this rule exists to drop.
    it("never prints 10.0 for a rate that rounds up to ten", function()
      assert.equal("10", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 9.96, ts = 1000 }, 2000), "Sold per day"))
    end)

    it("groups the shelf, with its days of supply after it", function()
      local lines = GC.Tooltip.BuildLines({ mv = 1000, sold = 29728, currentQty = 98470, ts = 1000,
        source = "import" }, 2000)
      assert.equal("98,470 · 3d", right(lines, "Listed"))
    end)

    it("groups the auction count", function()
      assert.equal("1,234", right(GC.Tooltip.BuildLines({ mv = 1000, listings = 1234, ts = 1000 }, 2000), "Listings"))
      assert.equal("12,345", right(GC.Tooltip.BuildLines({ mv = 720, listings = 12345, ts = 1000,
        source = "region", kind = "realm_item" }, 2000), "Listings"))
    end)

    it("groups what the auction house showed this session", function()
      local now = GC.Tooltip.BuildLines(nil, 2000, { live = { floor = 11500, qty = 98470, age = 10 } })
      assert.equal("98,470 listed · just now", now[1].detail)
      local ago = GC.Tooltip.BuildLines(nil, 2000, { live = { floor = 11500, qty = 98470, age = 150 } })
      assert.equal("98,470 listed · 2 min ago", ago[1].detail)
    end)

    it("leaves a count under a thousand as it is", function()
      assert.equal("999", right(GC.Tooltip.BuildLines({ mv = 1000, listings = 999, ts = 1000 }, 2000), "Listings"))
    end)

    -- The client's own grouping follows the player's locale (a German client writes 29.728);
    -- the fallback above is only for a runtime without it, which is this spec suite. The stub
    -- keeps the client's quirk of handing a whole number under a thousand back as a number.
    describe("in the client", function()
      before_each(function()
        _G.BreakUpLargeNumbers = function(n)
          if n < 1000 then return n end
          return (tostring(n):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", ""))
        end
      end)
      after_each(function() _G.BreakUpLargeNumbers = nil end)

      it("groups with the client's separator", function()
        local lines = GC.Tooltip.BuildLines({ mv = 1000, sold = 29728, currentQty = 98470, ts = 1000,
          source = "import" }, 2000)
        assert.equal("29.728", right(lines, "Sold per day"))
        assert.equal("98.470 · 3d", right(lines, "Listed"))
        local live = GC.Tooltip.BuildLines(nil, 2000, { live = { floor = 11500, qty = 1500, age = 10 } })
        assert.equal("1.500 listed · just now", live[1].detail)
      end)

      it("still hands the tooltip a string for a small count", function()
        assert.equal("14", right(GC.Tooltip.BuildLines({ mv = 1000, listings = 14, ts = 1000 }, 2000), "Listings"))
        assert.equal("12", right(GC.Tooltip.BuildLines({ mv = 1000, sold = 12, ts = 1000 }, 2000), "Sold per day"))
      end)
    end)
  end)

end)

describe("Tooltip.BuildLines in WoW: Forever", function()
  local GC
  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverValue.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  local SCAN = { mv = 1000, currentQty = 4060, listings = 31, ts = 1000, source = "scan", kind = "own_scan" }

  local function find(lines, pred)
    for _, ln in ipairs(lines) do if pred(ln) then return ln end end
  end

  it("names the scan's value honestly, leaves the vendor price to the game, and gives the verdict", function()
    local lines = GC.Tooltip.BuildLines(SCAN, 1000 + 720, { forever = { vendorUnit = 100, depositUnit = 50 } })
    assert.equal("AH value", lines[1].label)
    assert.equal(1000, lines[1].copper)
    assert.truthy(find(lines, function(l) return l.left == "Listed" and l.right == "4,060" end))
    assert.is_nil(find(lines, function(l) return l.label == "Vendor" end))
    assert.is_nil(find(lines, function(l) return l.copper == 100 end))
    assert.truthy(find(lines, function(l) return l.kind == "verdict" and l.text == "Sell it on the AH" end))
    assert.truthy(find(lines, function(l) return l.left == "Source" and l.right == "your scan, 12m ago" end))
  end)

  -- Final review m10: the scan's age reads in the tooltip's language, units included.
  it("says how old the scan is in the player's language", function()
    local korean = { ["your scan, %s ago"] = "내 검색, %s 전", ["%dm"] = "%d분" }
    GC.L = setmetatable({}, { __index = function(_, key) return korean[key] or key end })
    local lines = GC.Tooltip.BuildLines(SCAN, 1000 + 720, { forever = { vendorUnit = 100, depositUnit = 50 } })
    assert.truthy(find(lines, function(l) return l.right == "내 검색, 12분 전" end))
  end)

  it("shows one listed count: the live one when the auction house is open", function()
    local lines = GC.Tooltip.BuildLines(SCAN, 1000, { forever = { vendorUnit = 100, depositUnit = 50 },
      live = { floor = 15, qty = 2313, age = 60 } })
    assert.is_nil(find(lines, function(l) return l.left == "Listed" end))
    assert.truthy(find(lines, function(l) return l.kind == "live" and l.copper == 15 end))
  end)

  it("still prints a retail item's depth beside a live line", function()
    local lines = GC.Tooltip.BuildLines({ mv = 123400, sold = 52, currentQty = 900, ts = 1000 }, 1000,
      { live = { floor = 120000, qty = 880, age = 60 } })
    assert.truthy(find(lines, function(l) return l.left == "Listed" end))
  end)

  -- Owner, 2026-11-12: the tooltip led with "AH value 72c" for an item the auction house had at 60c
  -- and goldcap.gg at 59c, then said "On the AH now" under it. The cheapest lot leads now, under the
  -- word the site's item page uses; the AH value follows only when it asks noticeably more.
  describe("the cheapest lot first", function()
    local FOREVER = { vendorUnit = 10, depositUnit = 1 }
    local ITEM = { mv = 72, min = 60, currentQty = 400, ts = 1000, source = "scan", kind = "own_scan" }

    local function count(lines, pred)
      local n = 0
      for _, ln in ipairs(lines) do if pred(ln) then n = n + 1 end end
      return n
    end

    it("leads with what the auction house showed, and the AH value under it", function()
      local lines = GC.Tooltip.BuildLines(ITEM, 1000, { forever = FOREVER, live = { floor = 60, qty = 400, age = 180 } })
      assert.equal("live", lines[1].kind)
      assert.equal("Cheapest", lines[1].left)
      assert.equal(60, lines[1].copper)
      assert.equal("400 listed · 3 min ago", lines[1].detail)
      assert.equal("AH value", lines[2].label)
      assert.equal(72, lines[2].copper)
      assert.equal(1, count(lines, function(l) return l.kind == "live" end))
      assert.equal(0, count(lines, function(l) return l.left == "On the AH now" end))
    end)

    it("leads with the scan's cheapest while the auction house is closed, dated by the Source line", function()
      local lines = GC.Tooltip.BuildLines(ITEM, 1000 + 720, { forever = FOREVER })
      assert.equal("money", lines[1].kind)
      assert.equal("Cheapest", lines[1].label)
      assert.equal(60, lines[1].copper)
      assert.equal("AH value", lines[2].label)
      assert.truthy(find(lines, function(l) return l.left == "Listed" and l.right == "400" end))
      assert.truthy(find(lines, function(l) return l.left == "Source" and l.right == "your scan, 12m ago" end))
    end)

    it("leaves the AH value out when it is within 5% of the cheapest, either way", function()
      for _, mv in ipairs({ 62, 58 }) do
        local close = { mv = mv, min = 60, ts = 1000, source = "scan", kind = "own_scan" }
        local lines = GC.Tooltip.BuildLines(close, 1000, { forever = FOREVER })
        assert.equal(60, lines[1].copper)
        assert.equal(0, count(lines, function(l) return l.label == "AH value" end), mv)
        assert.truthy(find(lines, function(l) return l.left == "Source" end))
      end
      local apart = { mv = 63, min = 60, ts = 1000, source = "scan", kind = "own_scan" }
      local lines = GC.Tooltip.BuildLines(apart, 1000, { forever = FOREVER })
      assert.equal(63, lines[2].copper)
    end)

    -- An earlier scan's AH value under a lot the auction house shows dearer now: the verdict still
    -- weighs the AH value, so a "Sell it to a vendor" under "Cheapest 80c" says what it rests on.
    it("shows an older AH value the cheapest lot has since climbed past, which the verdict rests on", function()
      local lines = GC.Tooltip.BuildLines(ITEM, 1000, { forever = { vendorUnit = 70, depositUnit = 1 },
        live = { floor = 80, qty = 12, age = 60 } })
      assert.equal(80, lines[1].copper)
      assert.equal("AH value", lines[2].label)
      assert.equal(72, lines[2].copper)
      assert.equal("Sell it to a vendor", find(lines, function(l) return l.kind == "verdict" end).text)
    end)

    it("still weighs the AH value for the verdict when it is left out", function()
      local close = { mv = 62, min = 60, ts = 1000, source = "scan", kind = "own_scan" }
      local lines = GC.Tooltip.BuildLines(close, 1000, { forever = { vendorUnit = 57, depositUnit = 0 } })
      -- After the 5% cut the AH value's 62 pays 58, over the vendor's 57; the cheapest 60 would pay
      -- 57, no more than the vendor. The verdict is the AH value's.
      assert.equal("Sell it on the AH", find(lines, function(l) return l.kind == "verdict" end).text)
      assert.equal(62, (GC.Tooltip.Headline(close)))
    end)

    it("says Cheapest for a live lot nothing else prices", function()
      local lines = GC.Tooltip.BuildLines(nil, 1000, { forever = FOREVER, live = { floor = 15, qty = 2, age = 0 } })
      assert.equal(1, #lines)
      assert.equal("Cheapest", lines[1].left)
    end)

    it("keeps the AH value first for a scan that names no cheapest lot", function()
      local lines = GC.Tooltip.BuildLines({ mv = 72, ts = 1000, source = "scan", kind = "crowd", scanners = 2 }, 1000,
        { forever = FOREVER })
      assert.equal("AH value", lines[1].label)
    end)

    it("keeps gear on its cheapest version's one line", function()
      local gear = { mv = 5000, min = 4000, ts = 1000, source = "scan", kind = "own_scan", gear = true }
      local lines = GC.Tooltip.BuildLines(gear, 1000, { forever = {} })
      assert.equal("AH, cheapest version", lines[1].label)
      assert.equal(0, count(lines, function(l) return l.label == "Cheapest" end))
    end)

    it("changes nothing on retail: the GoldCap value first, the live line under it", function()
      local lines = GC.Tooltip.BuildLines({ mv = 123400, min = 100000, sold = 52, ts = 1000 }, 1000,
        { live = { floor = 120000, qty = 880, age = 60 } })
      assert.equal("GoldCap value", lines[1].label)
      assert.equal("On the AH now", find(lines, function(l) return l.kind == "live" end).left)
    end)
  end)

  it("labels gear by its cheapest version", function()
    local gear = { mv = 5000, ts = 1000, source = "scan", kind = "own_scan", gear = true }
    assert.equal("AH, cheapest version", GC.Tooltip.BuildLines(gear, 1000, { forever = {} })[1].label)
  end)

  -- Its week is one version's sales (owner, 2026-12-23: 1.3 a day over "Listed 21", of which 2 were it).
  it("says gear's listed count is every version's", function()
    local gear = { mv = 5000, currentQty = 21, ts = 1000, source = "scan", kind = "own_scan", gear = true }
    local lines = GC.Tooltip.BuildLines(gear, 1000, { forever = {} })
    assert.truthy(find(lines, function(l) return l.left == "Listed, all versions" and l.right == "21" end))
    assert.is_nil(find(lines, function(l) return l.left == "Listed" end))
  end)

  it("says the deposit outweighs the gain of a slow seller the Sell queue would hold back", function()
    helper.loadModule("Core/PostQueue.lua", GC)
    local function verdict(forever)
      local lines = GC.Tooltip.BuildLines(SCAN, 1000, { forever = forever })
      return find(lines, function(l) return l.kind == "verdict" end).text
    end
    assert.equal("Sell it on the AH", verdict({ vendorUnit = 100, depositUnit = 120 }))
    assert.equal("Sell it on the AH", verdict({ vendorUnit = 100, depositUnit = 120, perDay = 500 }))
    assert.equal("The deposit outweighs the gain and is lost if unsold",
      verdict({ vendorUnit = 100, depositUnit = 120, perDay = 0.5 }))
  end)

  it("tells the deposit apart", function()
    local lines = GC.Tooltip.BuildLines(SCAN, 1000, { forever = { vendorUnit = 900, depositUnit = 60 } })
    assert.truthy(find(lines, function(l) return l.text == "The deposit outweighs the gain and is lost if unsold" end))
    lines = GC.Tooltip.BuildLines(SCAN, 1000, { forever = { vendorUnit = 900 } })
    assert.truthy(find(lines, function(l) return l.text == "Sell it on the AH (deposit not counted)" end))
    lines = GC.Tooltip.BuildLines(SCAN, 1000, { forever = { vendorUnit = 2000, depositUnit = 1 } })
    assert.truthy(find(lines, function(l) return l.text == "Sell it to a vendor" end))
  end)

  it("changes nothing without the Forever options", function()
    local plain = GC.Tooltip.BuildLines({ mv = 123400, sold = 52.34, ts = 1000 }, 2000)
    local withNil = GC.Tooltip.BuildLines({ mv = 123400, sold = 52.34, ts = 1000 }, 2000, { forever = nil })
    assert.same(plain, withNil)
    assert.equal("GoldCap value", plain[1].label)
    assert.equal(2, #plain)
  end)

  -- HERO plan, Task 9: whether the piece is an upgrade for the character looking
  -- (GC.ForeverUpgrades.TooltipVerdict) follows the verdict. Gear the auction house never priced, a
  -- quest reward or a bound drop, has no lines for it to follow and still gets it.
  it("puts the upgrade line after the verdict, and gives it to gear with no price", function()
    local UP = { { kind = "verdict", tone = "good", text = "Upgrade: +3 Agility over your Old Cap" },
      { kind = "verdict", tone = "dim", text = "You can wear it next level" } }
    local lines = GC.Tooltip.BuildLines(SCAN, 1000 + 720, { forever = { vendorUnit = 100, depositUnit = 50, upgrade = UP } })
    local at = {}
    for i, l in ipairs(lines) do at[l.text or l.left or l.label] = i end
    assert.equal(at["Sell it on the AH"] + 1, at[UP[1].text])
    assert.equal(at[UP[1].text] + 1, at[UP[2].text])
    assert.equal(at[UP[2].text] + 1, at["Source"])
    assert.same(UP, GC.Tooltip.BuildLines(nil, 1000, { forever = { upgrade = UP } }))
    -- Gear's disenchant lines come before it, with or without a price for the item itself.
    local DE = { { kind = "text", left = "Disenchant", right = "~5s" } }
    assert.same({ DE[1], UP[1], UP[2] }, GC.Tooltip.BuildLines(nil, 1000, { forever = { upgrade = UP, disenchant = DE } }))
    assert.same(DE, GC.Tooltip.BuildLines(nil, 1000, { forever = { disenchant = DE } }))
    local live = GC.Tooltip.BuildLines(nil, 1000, { forever = { upgrade = UP }, live = { floor = 15, qty = 2, age = 0 } })
    assert.equal("Cheapest", live[1].left)
    assert.same({ UP[1], UP[2] }, { live[2], live[3] })
    assert.is_nil(GC.Tooltip.BuildLines(nil, 1000, { forever = {} }))
  end)

  -- A player's ask (30.11.2026): sell now, or is the price down? Under "Sell it on the AH" only,
  -- from a cheapest lot and sales as fresh as the hour they were measured on.
  describe("whether to sell now", function()
    local NOW = 100000
    local FRESH = { mv = 1000, min = 1000, ts = NOW - 600, source = "scan", kind = "own_scan" }
    local function sales(extra)
      local fv = { vendorUnit = 100, depositUnit = 50, perDay = 30, usual = 1000, usualAt = NOW - 3600 }
      for k, x in pairs(extra or {}) do fv[k] = x end
      return fv
    end
    local function timingText(v, fv, live)
      local lines = GC.Tooltip.BuildLines(v, NOW, { forever = fv, live = live })
      local at, verdictAt
      for i, l in ipairs(lines) do
        if l.text == "Sell it on the AH" or l.text == "Sell it on the AH (deposit not counted)" then verdictAt = i end
        if l.text and l.text:find("recent sales", 1, true) then at = i end
      end
      if at then assert.equal(verdictAt + 1, at) end
      return at and lines[at].text or nil
    end

    it("says sell now when the cheapest lot is not under recent sales", function()
      assert.equal("Sell now: the price is not below recent sales", timingText(FRESH, sales()))
      assert.equal("Sell now: the price is not below recent sales",
        timingText(FRESH, sales({ depositUnit = false })))
    end)

    it("says how far under recent sales the cheapest lot is, and forecasts nothing", function()
      local v = { mv = 1000, min = 640, ts = NOW - 600, source = "scan", kind = "own_scan" }
      assert.equal("The price is 36% below recent sales", timingText(v, sales()))
    end)

    it("takes the live look's cheapest lot over the scan's", function()
      assert.equal("The price is 50% below recent sales",
        timingText(FRESH, sales(), { floor = 500, qty = 3, age = 60 }))
    end)

    it("says nothing from a scan over an hour old with no live look, or sales over 6 hours old", function()
      local old = { mv = 1000, min = 500, ts = NOW - 3601, source = "scan", kind = "own_scan" }
      assert.is_nil(timingText(old, sales()))
      assert.is_nil(timingText(FRESH, sales({ usualAt = NOW - 6 * 3600 - 1 })))
      assert.is_nil(timingText(FRESH, sales({ usualAt = false })))
    end)

    it("says nothing of gear, of items under 5 sold a day, or between 90 and 95%", function()
      local gear = { mv = 1000, min = 500, ts = NOW - 600, source = "scan", kind = "own_scan", gear = true }
      assert.is_nil(timingText(gear, sales()))
      assert.is_nil(timingText(FRESH, sales({ perDay = 4 })))
      local close = { mv = 1000, min = 920, ts = NOW - 600, source = "scan", kind = "own_scan" }
      assert.is_nil(timingText(close, sales()))
    end)

    it("says nothing under a vendor or deposit verdict", function()
      local function any(fv)
        for _, l in ipairs(GC.Tooltip.BuildLines(FRESH, NOW, { forever = fv })) do
          if l.text and l.text:find("recent sales", 1, true) then return true end
        end
        return false
      end
      assert.is_false(any(sales({ vendorUnit = 2000, depositUnit = 1 })))
      assert.is_false(any(sales({ vendorUnit = 900, depositUnit = 60 })))
    end)
  end)
end)

-- A player's ask (2026-12-22): the median price of the last days and how many sell, in the tooltip.
describe("Tooltip's week of sales in WoW: Forever", function()
  local GC, SALES, VERSIONS, VALUE
  local NOW = 1000000
  local LINK = "|cff1eff00|Hitem:15211::::::::17:1488:::1:12729::::::|h[Militant Shortsword of the Monkey]|h|r"

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("Core/Flips.lua", GC)
    helper.loadModule("Core/ForeverValue.lua", GC)
    helper.loadModule("Core/ForeverGear.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
    VALUE = { mv = 1000, min = 990, ts = NOW - 60, source = "scan", kind = "own_scan" }
    SALES = { units = 700, sales = 140, median = 1100, perDay = 100, hours = 168, at = NOW - 3600 }
    VERSIONS = nil
    GC.db = { settings = { tooltip = true, sniper = {} } }
    GC.ForeverScan = { Enabled = function() return true end }
    GC.ForeverValue.VendorUnit = function() return 10 end
    GC.ForeverValue.DepositUnit = function() return 1 end
    GC.Data = {
      GetItemValue = function() return VALUE end,
      ForeverSales = function() return SALES end,
      ForeverHasVersions = function() return VERSIONS ~= nil end,
      ForeverVersionSales = function(_, version)
        return VERSIONS[version] or { units = 0, sales = 0, perDay = 0, hours = 168, at = NOW - 3600 }
      end,
    }
  end)

  -- The lines marked as the week's, as "left = right" with money as its copper.
  local function week(link)
    local out = {}
    for _, ln in ipairs(GC.Tooltip.ItemLines(1, NOW, link) or {}) do
      if ln.week then out[#out + 1] = (ln.label or ln.left) .. " = " .. tostring(ln.copper or ln.right) end
    end
    return out
  end

  it("says the median price and how many sell a day, under the price and over the share that sells", function()
    GC.Data.SellChance = function() return 40 end
    local order = {}
    for _, ln in ipairs(GC.Tooltip.ItemLines(1, NOW)) do order[#order + 1] = ln.label or ln.left or ln.text end
    assert.same({ "Cheapest", "7-day median price", "Sold per day", "Sells from 40% of listings", "Sell it on the AH" },
      { order[1], order[2], order[3], order[4], order[5] })
    assert.same({ "7-day median price = 1100", "Sold per day = 100" }, week())
  end)

  it("names the days the site has, when they are fewer", function()
    SALES.hours = 49
    assert.equal("2-day median price = 1100", week()[1])
  end)

  it("says an item listed here did not sell all week, and not when the week is not whole or nothing is listed", function()
    SALES = { units = 0, sales = 0, perDay = 0, hours = 168, at = NOW - 3600 }
    assert.same({ "No sales this week = " }, week())
    SALES.hours = 72
    assert.same({}, week())
    SALES.hours, VALUE = 168, nil
    assert.is_nil(GC.Tooltip.ItemLines(1, NOW))
  end)

  it("says what an item sold for with none of it listed now", function()
    VALUE = nil
    assert.same({ "7-day median price = 1100", "Sold per day = 100" }, week())
  end)

  it("reads the version under the cursor, and nothing for one that did not sell or has no link", function()
    VERSIONS = { ["12729"] = { units = 14, sales = 14, median = 5000, perDay = 2, hours = 168, at = NOW - 3600 } }
    assert.same({ "7-day median price = 5000", "Sold per day = 2.0" }, week(LINK))
    assert.same({}, week())
    VERSIONS = { ["999"] = VERSIONS["12729"] }
    assert.same({}, week(LINK))
  end)

  it("says nothing from sales over a day old, with no sales data, on retail, or with its switch off", function()
    SALES.at = NOW - 24 * 3600
    assert.equal(2, #week())
    SALES.at = NOW - 24 * 3600 - 1
    assert.same({}, week())
    SALES.at = NOW
    GC.db.settings.sniper.tipSales = false
    assert.same({}, week())
    GC.db.settings.sniper.tipSales = true
    assert.equal(2, #week())
    GC.ForeverScan.Enabled = function() return false end
    assert.same({}, week())
    GC.ForeverScan.Enabled = function() return true end
    SALES = nil
    assert.same({}, week())
  end)

  it("prices a held-Shift stack's median too, and leaves the count a day as it is", function()
    local lines = GC.Tooltip.ForStack(GC.Tooltip.ItemLines(1, NOW), 20)
    assert.equal("7-day median price x20", lines[2].label)
    assert.equal(22000, lines[2].copper)
    assert.equal("100", lines[3].right)
  end)
end)

describe("Tooltip on a WoW: Forever item", function()
  local GC, postCall, lines, asked, enabled
  local RECIPE = 278333
  local LINK = "|cff1eff00|Hitem:15211::::::::17:1488:::1:12729::::::|h[Militant Shortsword of the Monkey]|h|r"
  local UP = { { kind = "verdict", tone = "good", text = "Upgrade: +7 Agility over your Hook Dagger" } }

  before_each(function()
    postCall, lines, asked, enabled = nil, {}, {}, true
    _G.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCall = fn end }
    _G.Enum = { TooltipDataType = { Item = 0 } }
    _G.GameTooltip = {
      GetOwner = function() return nil end,
      AddLine = function(_, text) lines[#lines + 1] = text end,
      AddDoubleLine = function(_, left, right) lines[#lines + 1] = left .. " = " .. right end,
    }
    -- As the client's: the id and the class (sixth), a recipe 9 and the sword a weapon (2).
    _G.C_Item = { GetItemInfoInstant = function(info)
      local id = type(info) == "number" and info or tonumber(tostring(info):match("item:(%d+)"))
      if id then return id, "", "", "", 0, id == RECIPE and 9 or 2, 7 end
    end }
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    GC.db = { settings = { tooltip = true } }
    GC.Data = { GetItemValue = function() return nil end }
    GC.ForeverScan = { Enabled = function() return enabled end }
    GC.ForeverValue = { VendorUnit = function() return nil end, DepositUnit = function() return nil end }
    GC.ForeverUpgrades = { TooltipVerdict = function(link) asked[#asked + 1] = link; return UP end }
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  after_each(function()
    _G.TooltipDataProcessor, _G.Enum, _G.GameTooltip, _G.C_Item = nil, nil, nil, nil
  end)

  it("says whether the hovered piece is an upgrade, from its own link, and nothing on retail", function()
    postCall(_G.GameTooltip, { hyperlink = LINK })
    assert.same({ LINK }, asked)
    assert.same({ UP[1].text }, lines)
    -- An auction house row stands for every version of an item: no link, no line.
    asked, lines = {}, {}
    postCall(_G.GameTooltip, { id = 15211 })
    assert.same({}, asked)
    -- A recipe's own block has no link of its own; the item it makes is judged by its link.
    postCall(_G.GameTooltip, { id = RECIPE, hyperlink = LINK })
    assert.same({ LINK }, asked)
    assert.same({ "Makes Militant Shortsword of the Monkey", UP[1].text }, lines)
    asked, lines = {}, {}
    enabled = false
    postCall(_G.GameTooltip, { hyperlink = LINK })
    assert.same({}, asked)
    assert.same({}, lines)
  end)

  -- A player's shaman (Discord, 2026-12-20): one line of 106 characters drew the whole tooltip that
  -- wide, the game's own lines and other addons' right-aligned ones with it.
  it("breaks a long upgrade line instead of stretching the tooltip", function()
    local red = function(text) return "|cffff1a1a" .. text .. "|r" end
    local long = "Upgrade: " .. red("-11.5 DPS") .. " (" .. red("-18 Strength") .. ", "
      .. red("-6.7 damage per second") .. "), +7 Stamina, +32 Intellect, +61 Spell Damage over your The Unstoppable Force"
    GC.ForeverUpgrades.TooltipVerdict = function() return { { kind = "verdict", tone = "good", text = long } } end
    postCall(_G.GameTooltip, { hyperlink = LINK })
    assert.equal(1, #lines)
    local n = 0
    for line in (lines[1] .. "\n"):gmatch("(.-)\n") do
      n = n + 1
      local visible = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
      assert.is_true(#visible <= 60, visible)
    end
    assert.equal(3, n)
    assert.equal(long, (lines[1]:gsub("\n", " ")))
  end)

  it("leaves the upgrade line out, and works none out, while its switch in Settings is off", function()
    GC.db.settings.sniper = { tipUpgrade = false }
    postCall(_G.GameTooltip, { hyperlink = LINK })
    assert.same({}, asked)
    assert.same({}, lines)
    GC.db.settings.sniper.tipUpgrade = true
    postCall(_G.GameTooltip, { hyperlink = LINK })
    assert.same({ LINK }, asked)
    assert.same({ UP[1].text }, lines)
  end)
end)

-- GC.Tooltip.Headline is the one answer to "what does the tooltip say this fetches": the quest
-- reward mark and the vendor note take their numbers from it. Each case also checks that it is
-- exactly the first line BuildLines prints.
describe("Tooltip.Headline", function()
  local GC
  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  local cases = {
    { "a commodity: its value", { mv = 1200, ts = 0, source = "import", kind = "region_commodity" }, 1200, "value" },
    { "bundled data: its value", { mv = 700, ts = 0, source = "bundled", kind = "realm_item" }, 700, "value" },
    { "an imported realm item: the region reference",
      { mv = 9000000, ref = 20000, ts = 0, source = "import", kind = "realm_item" }, 20000, "region" },
    { "an imported realm item under its reference: the lower of the two",
      { mv = 15000, ref = 20000, ts = 0, source = "import", kind = "realm_item" }, 15000, "region" },
    { "an imported realm item with no reference: its median, labelled unverified",
      { mv = 30000, ts = 0, source = "import", kind = "realm_item" }, 30000, "median" },
    { "WoW: Forever, every player's scans", { mv = 640, ts = 0, source = "scan", kind = "crowd", scanners = 4 }, 640, "value" },
    { "WoW: Forever gear: the cheapest version's", { mv = 5000, ts = 0, source = "scan", gear = true }, 5000, "value" },
    { "a realm item with only a reference", { ref = 20000, ts = 0, source = "import", kind = "realm_item" }, 20000, "region" },
    { "no price at all", { ts = 0, source = "import", kind = "region_commodity" }, nil, nil },
  }
  for _, c in ipairs(cases) do
    it(c[1], function()
      local copper, kind = GC.Tooltip.Headline(c[2])
      assert.equal(c[3], copper)
      assert.equal(c[4], kind)
      local lines = GC.Tooltip.BuildLines(c[2], 0)
      assert.equal(c[3], lines and lines[1].copper or nil)
    end)
  end

  it("answers nothing for no value", function()
    assert.is_nil(GC.Tooltip.Headline(nil))
  end)

  -- The craft cost fallback takes only what the deal maths trusts.
  -- A realm item's listed median, wherever it comes from (the import, the bundled table, the
  -- payload's M), is never a cost or a price: only its region reference is.
  it("TrustedHeadline refuses a realm item's listed median and keeps value and region", function()
    assert.is_nil(GC.Tooltip.TrustedHeadline({ mv = 30000, ts = 0, source = "import", kind = "realm_item" }))
    assert.is_nil(GC.Tooltip.TrustedHeadline(nil))
    assert.is_nil(GC.Tooltip.TrustedHeadline({ ts = 0, source = "import", kind = "region_commodity" }))
    assert.is_nil(GC.Tooltip.TrustedHeadline({ mv = 700, ts = 0, source = "bundled", kind = "realm_item" }))
    assert.is_nil(GC.Tooltip.TrustedHeadline({ mv = 20003600, ts = 0, source = "region", kind = "realm_item" }))
    assert.equal(20000, (GC.Tooltip.TrustedHeadline(
      { mv = 9000000, ref = 20000, ts = 0, source = "import", kind = "realm_item" })))
    assert.equal(700, (GC.Tooltip.TrustedHeadline({ mv = 700, ts = 0, source = "bundled", kind = "region_commodity" })))
    assert.equal(800, (GC.Tooltip.TrustedHeadline({ mv = 800, ts = 0, source = "region", kind = "region_commodity" })))
    assert.equal(900, (GC.Tooltip.TrustedHeadline({ mv = 900, ts = 0, source = "scan", kind = "crowd" })))
    assert.equal(950, (GC.Tooltip.TrustedHeadline({ mv = 950, ts = 0, source = "scan", kind = "own_scan" })))
  end)
end)

-- A crafted item sold per piece (the region payload's X names it): the tooltip speaks of the
-- version under the cursor, found by its link's item level, and names the region's listed median
-- for what it is, every version's. The silver rod's week, 2026-11-24, EU.
describe("Tooltip of a crafted item", function()
  local GC
  local SILVER = { [2] = { ilvl = 212, sales = 8, realms = 5, median = 5160000 },
    [3] = { ilvl = 218, sales = 17, realms = 9, median = 3000000 },
    [4] = { ilvl = 225, sales = 4, realms = 4, median = 5500000 },
    [5] = { ilvl = 232, sales = 1208, realms = 89, median = 11100000 } }
  local M = { mv = 20003600, ts = 1000, source = "region", kind = "realm_item" }

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("Core/CraftVersion.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
  end)

  local function build(versions, ilvl, v)
    local version, entry = GC.CraftVersion.ByLevel(versions, ilvl)
    return GC.Tooltip.BuildLines(v == nil and M or v or nil, 2000,
      { crafted = { versions = versions, version = version, entry = entry, ilvl = ilvl } })
  end

  local function shape(lines)
    local out = {}
    for i, ln in ipairs(lines or {}) do
      out[i] = ln.kind == "money" and (ln.label .. " = " .. ln.copper) or ln.left
    end
    return out
  end

  local LISTED = "Listed across the region, every version = 20003600"

  it("says what a proven version sold for", function()
    assert.same({ "Sold for = 11100000", "1208 sales this week, item level 232", LISTED }, shape(build(SILVER, 232)))
  end)

  it("gives a version that sold a few times no price, only how few and about what", function()
    assert.same({ ("Sold %d times this week, about %s"):format(4, GC.Util.Money(5500000)), LISTED },
      shape(build(SILVER, 225)))
  end)

  it("says a version no week's sale has the level of did not sell, never another's price", function()
    assert.same({ "This version (206) did not sell this week", LISTED }, shape(build(SILVER, 206)))
    -- Named with no sale at all, and an item without ranks has no level to look for.
    assert.same({ LISTED }, shape(build({}, 206)))
    assert.same({ LISTED }, shape(build({ [0] = { ilvl = 0, sales = 91, realms = 35, median = 880000 } }, 206)))
  end)

  it("has no version line without a link, only the relabelled median", function()
    assert.same({ LISTED }, shape(build(SILVER, nil)))
  end)

  it("says what the version sold for even with no median to print", function()
    assert.same({ "Sold for = 11100000", "1208 sales this week, item level 232" }, shape(build(SILVER, 232, false)))
  end)

  it("leaves a realm item X does not name, and a commodity, as they were", function()
    assert.same({ "GoldCap value = 20003600" }, shape(GC.Tooltip.BuildLines(M, 2000, {})))
    local commodity = { mv = 123400, sold = 52.34, ts = 1000, source = "region", kind = "region_commodity" }
    local version, entry = GC.CraftVersion.ByLevel(SILVER, 232)
    assert.same(shape(GC.Tooltip.BuildLines(commodity, 2000, {})), shape(GC.Tooltip.BuildLines(commodity, 2000,
      { crafted = { versions = SILVER, version = version, entry = entry, ilvl = 232 } })))
  end)

  it("reads the version from the link's item level, and none without a link", function()
    local LINK232, LINK206 = "|Hitem:244176::232|h[Silver Rod]|h", "|Hitem:244176::206|h[Silver Rod]|h"
    local savedItem = _G.C_Item
    _G.C_Item = { GetDetailedItemLevelInfo = function(link)
      local level = ({ [LINK232] = 232, [LINK206] = 206 })[link]
      return level, level, level
    end }
    GC.Data = { GetItemValue = function() return M end,
      CraftedVersions = function(id) return id == 244176 and SILVER or nil end }
    local ok, err = pcall(function()
      assert.same({ "Sold for = 11100000", "1208 sales this week, item level 232", LISTED },
        shape(GC.Tooltip.ItemLines(244176, 2000, LINK232)))
      assert.same({ "This version (206) did not sell this week", LISTED }, shape(GC.Tooltip.ItemLines(244176, 2000, LINK206)))
      assert.same({ LISTED }, shape(GC.Tooltip.ItemLines(244176, 2000, nil)))
      assert.same({ "GoldCap value = 20003600" }, shape(GC.Tooltip.ItemLines(7935, 2000, LINK232)))
      -- A client that cannot say the level: no version line.
      _G.C_Item = { GetDetailedItemLevelInfo = function() error("no item") end }
      assert.same({ LISTED }, shape(GC.Tooltip.ItemLines(244176, 2000, LINK232)))
    end)
    _G.C_Item = savedItem
    assert(ok, err)
  end)
end)
