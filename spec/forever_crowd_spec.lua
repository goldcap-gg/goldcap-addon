local helper = require("spec.spec_helper")

-- WoW: Forever crowd prices: the Companion's GCF1 payload (the site's plan 2a, Task 9), read
-- into the tooltip and the Deals board (plan 3d, Part A).
describe("GCF1, the WoW: Forever crowd payload", function()
  local GC
  local TS = 1790000000
  local BODY = "GCF1;us-beta-classic-beta-pve-2-horde;90;Classic Beta PvE 2;Horde;" .. TS
    .. ";I:2589=68=70=69=79=7000=2=0=g,2592=255=269===2029=1=20"

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ImportString.lua", GC)
  end)

  it("reads the header and every token", function()
    local p = GC.ImportString.ParseForever(BODY)
    assert.equal("us-beta-classic-beta-pve-2-horde", p.slug)
    assert.equal(90, p.regionId)
    assert.equal("Classic Beta PvE 2", p.realm)
    assert.equal("Horde", p.faction)
    assert.equal(TS, p.ts)
    assert.equal(2, p.count)
    assert.same({ min = 68, ah = 70, mv = 69, p50 = 79, qty = 7000, w = 2, age = 0, gear = true }, p.items[2589])
    assert.same({ min = 255, ah = 269, qty = 2029, w = 1, age = 20 }, p.items[2592])
  end)

  it("unescapes the realm and reads a dash as no faction", function()
    local p = GC.ImportString.ParseForever("GCF1;s;90;Odd%3BRealm%25;-;" .. TS .. ";I:1=2=2===3=1=0")
    assert.equal("Odd;Realm%", p.realm)
    assert.is_nil(p.faction)
  end)

  it("drops a malformed token alone, skips a section it does not know", function()
    local p = GC.ImportString.ParseForever("GCF1;s;90;R;Horde;" .. TS .. ";I:1=2=2===3=1=0,oops,3=x;Z:whatever")
    assert.equal(1, p.count)
    assert.is_not_nil(p.items[1])
  end)

  -- ClickUp 869fpab6a: what sold, as sections of their own. An I token never gains a field: an
  -- older addon anchors on its exact count and would drop every item.
  it("reads the sales tape's hours and what sold, and skips a malformed sales token alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;S:2589=300=41=75=71,oops,2592=4=2=260=255")
    assert.equal(2, p.count)
    assert.equal(72, p.salesHours)
    assert.same({ units = 300, sales = 41, median = 75, p25 = 71 }, p.sales[2589])
    assert.same({ units = 4, sales = 2, median = 260, p25 = 255 }, p.sales[2592])
    assert.same({ min = 68, ah = 70, mv = 69, p50 = 79, qty = 7000, w = 2, age = 0, gear = true }, p.items[2589])
    local none = GC.ImportString.ParseForever(BODY)
    assert.is_nil(none.salesHours)
    assert.is_nil(none.sales)
  end)

  -- ClickUp 1an60dzww4h: what a crafted item sells for now, a section of its own after S.
  it("reads what a crafted item sells for now, and skips a malformed one alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;S:2589=300=41=75=71;R:2589=90,oops,2592=x,5996=590")
    assert.same({ [2589] = 90, [5996] = 590 }, p.recent)
    assert.same({ units = 300, sales = 41, median = 75, p25 = 71 }, p.sales[2589])
    assert.equal(2, p.count)
    assert.is_nil(GC.ImportString.ParseForever(BODY .. ";H:72;S:2589=300=41=75=71").recent)
  end)

  -- ClickUp 1an60dzy5r4: the neutral Blackwater house's flips, a section of their own after R. The
  -- first token is the snapshot's time; a B without one is not read at all.
  it("reads the Blackwater flips with their snapshot time, and skips a malformed one alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;S:2589=300=41=75=71;R:2589=90;"
      .. "B:1790000300,13493=500000=1=1300000=10,oops,10822=230000=2=450000=4,9433=x=1=2=3")
    assert.equal(1790000300, p.blackwater.at)
    assert.same({ bw = 500000, bwQty = 1, home = 1300000, homeQty = 10 }, p.blackwater.items[13493])
    assert.same({ bw = 230000, bwQty = 2, home = 450000, homeQty = 4 }, p.blackwater.items[10822])
    assert.is_nil(p.blackwater.items[9433])
    assert.same({ [2589] = 90 }, p.recent)
    assert.equal(2, p.count)
    assert.is_nil(GC.ImportString.ParseForever(BODY).blackwater)
    assert.is_nil(GC.ImportString.ParseForever(BODY .. ";B:13493=500000=1=1300000=10").blackwater)
  end)

  -- ClickUp 1an60dzy9nt: what each version of a piece with random suffixes sold for, its bonus key
  -- ("0" for the plain one, several bonus IDs joined by "."), a section of its own after S.
  it("reads each version's sales, and skips a malformed one alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;S:15210=9=9=5000=4000;"
      .. "V:15210=12729=4=4=6000=5500,15210=0=5=5=4000=3900,oops,15211=12718.12745=2=2=900=800,15212=x=1=1=1=1")
    assert.same({ units = 4, sales = 4, median = 6000, p25 = 5500 }, p.versions[15210]["12729"])
    assert.same({ units = 5, sales = 5, median = 4000, p25 = 3900 }, p.versions[15210]["0"])
    assert.same({ units = 2, sales = 2, median = 900, p25 = 800 }, p.versions[15211]["12718.12745"])
    assert.is_nil(p.versions[15212])
    assert.same({ units = 9, sales = 9, median = 5000, p25 = 4000 }, p.sales[15210])
    assert.equal(2, p.count)
    assert.is_nil(GC.ImportString.ParseForever(BODY .. ";H:72;S:15210=9=9=5000=4000").versions)
  end)

  -- V in short, which the Companion asks for once the TOC says this build reads it: every number in
  -- base 36, one token an item. The site keeps in V what K cannot say, so both may come at once.
  it("reads K as the V it stands for, and a V beside it", function()
    local long = GC.ImportString.ParseForever(BODY .. ";H:72;V:6267=0=1=1=900=900,6267=12744=7=7=200=156,"
      .. "15226=12744=196=196=99999999=1,6267=12744.12801=2=2=5=4")
    local short = GC.ImportString.ParseForever(BODY .. ";H:72;K:4u3=0001.p0/9u07.5k.4c,bqy=9u05g.1njchr.1;V:6267=12744.12801=2=2=5=4")
    assert.same(long.versions, short.versions)
    assert.same({ units = 1, sales = 1, median = 900, p25 = 900 }, short.versions[6267]["0"])
    assert.same({ units = 7, sales = 7, median = 200, p25 = 156 }, short.versions[6267]["12744"])
    assert.same(long, short)
  end)

  it("skips a malformed version of K alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;K:4u3=9u0/9u17.5k.4c/9u2-.1/9u33.a.b.c,oops,=9u01.1,bqy=")
    assert.same({ [6267] = { ["12745"] = { units = 7, sales = 7, median = 200, p25 = 156 } } }, p.versions)
    assert.equal(2, p.count)
  end)

  -- What a crafted item sold for on the nearest markets when its own house sold it fewer than N
  -- times, a section of its own after R: N first, then a token per item.
  it("reads the pooled crafting sales, and skips a malformed one alone", function()
    local p = GC.ImportString.ParseForever(BODY .. ";H:72;E:5,7=f=1=6=0=28000==,9=-=1=1=1==o500.f900.r1200=us:7:150000")
    assert.same({ n = 5, items = {
      [7] = { from = "f", own = 1, sib = 6, rest = 0, median = 28000, sales = {} },
      [9] = { from = "-", own = 1, sib = 1, rest = 1, sales = {
        { where = "o", copper = 500 }, { where = "f", copper = 900 }, { where = "r", copper = 1200 } },
        xregion = { region = "us", sales = 7, median = 150000 } },
    } }, p.pool)
    assert.equal(2, p.count)
    local bad = GC.ImportString.ParseForever(BODY .. ";E:5,7=x=1=6=0=28000==,8=r=0=0=9=1500==,9=f=1=6=0===,10=-=1=0=0==z5=")
    assert.same({ 8 }, (function()
      local ids = {}
      for id in pairs(bad.pool.items) do ids[#ids + 1] = id end
      return ids
    end)())
    assert.is_nil(GC.ImportString.ParseForever(BODY .. ";E:x,7=f=1=6=0=28000==").pool)
    assert.is_nil(GC.ImportString.ParseForever(BODY .. ";H:72").pool)
  end)

  it("refuses what is not a Forever payload", function()
    assert.same({ nil, "empty" }, { GC.ImportString.ParseForever(nil) })
    assert.same({ nil, "bad_header" }, { GC.ImportString.ParseForever("GCM1;eu;1;I:1=2") })
    assert.same({ nil, "bad_header" }, { GC.ImportString.ParseForever("GCS1;eu;x;1;I:1=2") })
    assert.same({ nil, "no_items" }, { GC.ImportString.ParseForever("GCF1;s;90;R;Horde;1;I:") })
    assert.same({ nil, "too_long" }, { GC.ImportString.ParseForever(("x"):rep(GC.ImportString.FOREVER_MAX_LEN + 1)) })
  end)
end)

describe("adopting the crowd payload", function()
  local GC, db
  local NOW = 1790000600
  local TS = 1790000000
  local function body(realm, faction, region)
    return ("GCF1;s;%d;%s;%s;%d;I:2589=68=70=69=79=7000=2=0"):format(region or 90, realm or "Classic Beta PvE 2", faction or "Horde", TS)
  end

  local function load(interface, realm, faction)
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Game.lua", GC)
    GC.Game.Passport = function() return { interface = interface, build = "x", regionId = 90 } end
    helper.loadModule("Core/ImportString.lua", GC)
    helper.loadModule("Core/Data.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    db = { settings = {} }
    GC.db = db
    GC.ForeverScan.Init(db, { passport = function()
      return { interface = interface, region = 90, realm = realm or "Classic Beta PvE 2", faction = faction or "Horde" }
    end })
    GC.Data.Init(db)
  end

  before_each(function() _G.time = function() return NOW end end)
  after_each(function() _G.GoldCap_AppData = nil; _G.time = os.time end)

  it("adopts the Forever payload in WoW: Forever and drops the raw string once read", function()
    load(16001)
    _G.GoldCap_AppData = { foreverString = body(), foreverUpload = true, writtenAt = NOW }
    GC.Data.AdoptAppData()
    assert.equal(1, GC.Data.ForeverPayload().count)
    assert.is_nil(_G.GoldCap_AppData.foreverString)
    assert.is_true(GC.Data.CompanionShares())
  end)

  it("tells a Companion that sends the scan of Blackwater too from an older one", function()
    load(16001)
    local cases = {
      { "both", { foreverUpload = true, foreverBlackwaterUpload = true }, true },
      { "older than 1.35.0", { foreverUpload = true }, false },
      { "not paired", { writtenAt = NOW }, false },
      { "none", nil, false },
    }
    for _, c in ipairs(cases) do
      _G.GoldCap_AppData = c[2]
      assert.equal(c[3], GC.Data.CompanionSharesBlackwater(), c[1])
    end
  end)

  it("says what an item sold for with a day of tape or more, and nothing with less", function()
    load(16001)
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71" }
    GC.Data.AdoptAppData()
    local at = GC.Data.ForeverPayload().ts -- the tape's newest hour, which SELL's pace ages it by
    assert.same({ units = 300, sales = 41, median = 75, p25 = 71, perDay = 150, hours = 48, at = at },
      GC.Data.ForeverSales(2589))
    assert.same({ units = 0, sales = 0, perDay = 0, hours = 48, at = at }, GC.Data.ForeverSales(2592)) -- sold nothing
    -- What a crafted item sells for now rides along where the site sends it.
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71;R:2589=90" }
    GC.Data.AdoptAppData()
    assert.equal(90, GC.Data.ForeverSales(2589).recent)
    assert.equal(75, GC.Data.ForeverSales(2589).median)
    _G.GoldCap_AppData = { foreverString = body() .. ";H:23;S:2589=300=41=75=71" }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverSales(2589))
    _G.GoldCap_AppData = { foreverString = body() }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverSales(2589))
  end)

  it("hands out the pooled crafting sales per item, with a day of tape or more", function()
    load(16001)
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71;E:5,7=f=1=6=0=28000==" }
    GC.Data.AdoptAppData()
    assert.equal(5, GC.Data.ForeverPoolMin())
    assert.equal("f", GC.Data.ForeverPool(7).from)
    assert.equal(28000, GC.Data.ForeverPool(7).median)
    assert.is_nil(GC.Data.ForeverPool(2589))
    _G.GoldCap_AppData = { foreverString = body() .. ";H:23;E:5,7=f=1=6=0=28000==" }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPoolMin())
    assert.is_nil(GC.Data.ForeverPool(7))
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71" }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPoolMin())
    assert.is_nil(GC.Data.ForeverPool(7))
  end)

  it("says what one version of a piece sold for, with a day of tape or more", function()
    load(16001)
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71;V:15210=12729=4=4=6000=5500,15210=0=6=5=4000=3900" }
    GC.Data.AdoptAppData()
    local at = GC.Data.ForeverPayload().ts
    assert.same({ units = 4, sales = 4, median = 6000, p25 = 5500, perDay = 2, hours = 48, at = at },
      GC.Data.ForeverVersionSales(15210, "12729"))
    assert.same({ units = 6, sales = 5, median = 4000, p25 = 3900, perDay = 3, hours = 48, at = at },
      GC.Data.ForeverVersionSales(15210, "0"))
    -- A version V does not list sold nothing; an item V does not list has no versions to tell apart.
    assert.same({ units = 0, sales = 0, perDay = 0, hours = 48, at = at }, GC.Data.ForeverVersionSales(15210, "12730"))
    assert.is_true(GC.Data.ForeverHasVersions(15210))
    assert.is_false(GC.Data.ForeverHasVersions(2589))
    assert.is_true(GC.Data.ForeverVersionsKnown())
    assert.is_nil(GC.Data.ForeverVersionSales(2589, "0"))
    -- The highest median of any version, what a browse key is screened against before its version is read.
    assert.equal(6000, GC.Data.ForeverVersionTop(15210))
    assert.is_nil(GC.Data.ForeverVersionTop(2589))
    _G.GoldCap_AppData = { foreverString = body() .. ";H:23;V:15210=12729=4=4=6000=5500" }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverVersionSales(15210, "12729"))
    assert.is_false(GC.Data.ForeverHasVersions(15210))
    assert.is_false(GC.Data.ForeverVersionsKnown())
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48;S:2589=300=41=75=71" }
    GC.Data.AdoptAppData()
    assert.is_false(GC.Data.ForeverVersionsKnown()) -- a site from before V
  end)

  it("says what a version its house seldom sells is worth, where the site does", function()
    load(16001)
    local V = ";H:48;V:15210=12729=4=4=6000=5500,15210=0=6=5=4000=3900,15211=7.12=3=3=900=800"
    _G.GoldCap_AppData = { foreverString = body() .. V .. ";P:2589=42;W:15210=12729:4500/bad/0:x,15211=7.12:850,nope" }
    GC.Data.AdoptAppData()
    assert.equal(4500, GC.Data.ForeverVersionSales(15210, "12729").rare)
    assert.equal(6000, GC.Data.ForeverVersionSales(15210, "12729").median)
    assert.is_nil(GC.Data.ForeverVersionSales(15210, "0").rare)   -- a malformed one drops itself
    assert.equal(850, GC.Data.ForeverVersionSales(15211, "7.12").rare)
    assert.equal(42, GC.Data.ForeverSellChance(2589))
    _G.GoldCap_AppData = { foreverString = body() .. V }           -- a site from before W
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverVersionSales(15210, "12729").rare)
  end)

  -- Q: what players really paid for a version, from their own sale mails. A version is the bonus IDs of
  -- a piece joined by ".", and the site names it by the one of them that is its suffix.
  it("says what players really paid for a version, by any of its bonus IDs", function()
    load(16001)
    local Q = ";H:48;Q:4u3=9u0b4/bad/9uh-,bqi=9tl5sc,nope;V:6267=12744=9=9=15020000=70000"
    _G.GoldCap_AppData = { foreverString = body() .. Q }
    GC.Data.AdoptAppData()
    assert.equal(400, GC.Data.ForeverRealSale(6267, "12744"))
    assert.equal(7500, GC.Data.ForeverRealSale(15210, "6654.12729"))
    assert.is_nil(GC.Data.ForeverRealSale(6267, "12761"))   -- a malformed one drops itself
    assert.is_nil(GC.Data.ForeverRealSale(6267, "0"))
    assert.is_nil(GC.Data.ForeverRealSale(6267, nil))
    assert.is_nil(GC.Data.ForeverRealSale(2589, "12744"))
    assert.equal(9, GC.Data.ForeverVersionSales(6267, "12744").sales)
    _G.GoldCap_AppData = { foreverString = body() .. ";H:48" }      -- a site from before Q
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverRealSale(6267, "12744"))
  end)

  it("says nothing of what players paid once the payload is three days old", function()
    load(16001)
    _G.GoldCap_AppData = { foreverString = body() .. ";Q:4u3=9u0b4" }
    GC.Data.AdoptAppData()
    local at = GC.Data.ForeverPayload().ts
    _G.time = function() return at + 72 * 3600 end
    assert.equal(400, GC.Data.ForeverRealSale(6267, "12744"))
    _G.time = function() return at + 72 * 3600 + 1 end
    assert.is_nil(GC.Data.ForeverRealSale(6267, "12744"))
  end)

  it("never adopts another market's prices as this character's", function()
    for _, case in ipairs({
      { "Classic Beta PvP 1", "Horde" },   -- another realm
      { "Classic Beta PvE 2", "Alliance" }, -- the other faction
    }) do
      load(16001, case[1], case[2])
      _G.GoldCap_AppData = { foreverString = body() }
      GC.Data.AdoptAppData()
      assert.is_nil(GC.Data.ForeverPayload(), case[1] .. " " .. case[2])
    end
    load(16001)
    _G.GoldCap_AppData = { foreverString = body(nil, nil, 1) } -- another region id
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPayload())
  end)

  -- Night review 10.10: the client may not name the character's realm or faction yet at
  -- ADDON_LOADED, where the payload is read, and a check that skipped what was unnamed let an
  -- Alliance character keep the Horde prices of the same realm for the whole session.
  local function unnamedAtLoad()
    load(16001)
    local named = {}
    GC.ForeverScan.Init(db, { passport = function()
      return { interface = 16001, region = 90, realm = named.realm, faction = named.faction }
    end })
    _G.GoldCap_AppData = { foreverString = body() } -- Classic Beta PvE 2, Horde
    GC.Data.AdoptAppData()
    return named
  end

  it("checks the realm and faction again once the client names them", function()
    local named = unnamedAtLoad()
    assert.is_not_nil(GC.Data.ForeverPayload())    -- nothing named yet: nothing to refuse it on
    named.realm = "Classic Beta PvE 2"
    assert.is_not_nil(GC.Data.ForeverPayload())    -- the realm matches; the faction is still unnamed
    named.faction = "Alliance"
    assert.is_nil(GC.Data.ForeverPayload())
    assert.is_nil(GC.Data.ForeverValueFor(2589))
    assert.equal("own", GC.Data.ForeverReference(2589, 0, nil).source)
  end)

  it("keeps the payload once the client names this same house", function()
    local named = unnamedAtLoad()
    named.realm, named.faction = "Classic Beta PvE 2", "Horde"
    assert.is_not_nil(GC.Data.ForeverPayload())
    assert.equal("crowd", GC.Data.ForeverValueFor(2589).kind)
  end)

  it("a payload naming no faction serves both", function()
    load(16001, nil, "Alliance")
    _G.GoldCap_AppData = { foreverString = body(nil, "-") }
    GC.Data.AdoptAppData()
    assert.is_not_nil(GC.Data.ForeverPayload())
  end)

  -- majos3, 27.12.2026: Horde on one realm, Alliance on another, and the Companion's file held the
  -- prices of the last one scanned alone: after every change of side DEALS had none until a scan and
  -- two /reloads. The Companion writes the others beside it now (foreverOthers).
  describe("with the prices of the player's other auction houses beside them", function()
    local ALLIANCE = { "Other Realm 7", "Alliance" }

    it("takes its own house's, whichever place they are in, and drops every string", function()
      for _, others in ipairs({ { body(ALLIANCE[1], ALLIANCE[2]) }, { body("Third Realm"), body(ALLIANCE[1], ALLIANCE[2]) } }) do
        load(16001, ALLIANCE[1], ALLIANCE[2])
        _G.GoldCap_AppData = { foreverString = body(), foreverOthers = others, writtenAt = NOW }
        GC.Data.AdoptAppData()
        assert.equal("Alliance", GC.Data.ForeverPayload().faction)
        assert.equal("crowd", GC.Data.ForeverValueFor(2589).kind)
        assert.is_nil(GC.Data.ForeverPayloadElsewhere())
        assert.is_nil(_G.GoldCap_AppData.foreverString)
        assert.is_nil(_G.GoldCap_AppData.foreverOthers)
      end
    end)

    it("reads only its own house's through: the others are known by their header", function()
      load(16001, ALLIANCE[1], ALLIANCE[2])
      local read, parse = {}, GC.ImportString.ParseForever
      GC.ImportString.ParseForever = function(str) read[#read + 1] = str; return parse(str) end
      _G.GoldCap_AppData = { foreverString = body(), foreverOthers = { body("Third Realm"), body(ALLIANCE[1], ALLIANCE[2]) } }
      GC.Data.AdoptAppData()
      assert.same({ body(ALLIANCE[1], ALLIANCE[2]) }, read)
    end)

    it("goes on past one it cannot read, and past what is no string", function()
      load(16001)
      _G.GoldCap_AppData = { foreverString = "GCF1;s;90;Classic Beta PvE 2;Horde;" .. TS .. ";I:", foreverOthers = { 7, body() } }
      GC.Data.AdoptAppData()
      assert.equal(1, GC.Data.ForeverPayload().count)
      load(16001)
      _G.GoldCap_AppData = { foreverOthers = { body() } } -- the last one scanned had no prices to write
      GC.Data.AdoptAppData()
      assert.is_not_nil(GC.Data.ForeverPayload())
      load(16001)
      _G.GoldCap_AppData = { foreverString = body(), foreverOthers = "x" }
      GC.Data.AdoptAppData()
      assert.is_not_nil(GC.Data.ForeverPayload())
    end)

    it("waits with them for the client to name the character, and takes the right one then", function()
      load(16001)
      local named = {}
      GC.ForeverScan.Init(db, { passport = function()
        return { interface = 16001, region = 90, realm = named.realm, faction = named.faction }
      end })
      _G.GoldCap_AppData = { foreverString = body(), foreverOthers = { body(nil, "Alliance"), body(ALLIANCE[1], ALLIANCE[2]) } }
      GC.Data.AdoptAppData()
      assert.equal("Horde", GC.Data.ForeverPayload().faction) -- nothing named yet: the last one scanned
      named.faction = "Alliance"
      assert.equal("Classic Beta PvE 2", GC.Data.ForeverPayload().realm)
      named.realm = ALLIANCE[1]
      assert.equal(ALLIANCE[1], GC.Data.ForeverPayload().realm)
      assert.equal("Alliance", GC.Data.ForeverPayload().faction)
      assert.is_nil(GC.Data.ForeverPayloadElsewhere())
    end)
  end)

  it("says whose prices it was given when none are this house's", function()
    load(16001, "Classic Beta PvE 2", "Alliance")
    _G.GoldCap_AppData = { foreverString = body() }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPayload())
    assert.same({ realm = "Classic Beta PvE 2", faction = "Horde" }, GC.Data.ForeverPayloadElsewhere())

    local named = unnamedAtLoad() -- found out only once the client names the character
    assert.is_nil(GC.Data.ForeverPayloadElsewhere())
    named.realm, named.faction = "Classic Beta PvE 2", "Alliance"
    assert.same({ realm = "Classic Beta PvE 2", faction = "Horde" }, GC.Data.ForeverPayloadElsewhere())

    for _, str in ipairs({ body(nil, nil, 1), "x" }) do -- another region's client, and no payload at all
      load(16001)
      _G.GoldCap_AppData = { foreverString = str }
      GC.Data.AdoptAppData()
      assert.is_nil(GC.Data.ForeverPayloadElsewhere())
    end
    load(16001)
    _G.GoldCap_AppData = { writtenAt = NOW }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPayloadElsewhere())
  end)

  -- The code review, 02.01.2027: advice to scan that no scan could ever satisfy.
  it("does not say so where its own prices came and were refused, or the site has none", function()
    local ahead = (body():gsub(tostring(TS), tostring(NOW + 7200))) -- this computer's clock is behind
    load(16001)
    _G.GoldCap_AppData = { foreverString = ahead, foreverOthers = { body(nil, "Alliance") } }
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPayload())
    assert.is_nil(GC.Data.ForeverPayloadElsewhere())

    local function asked(none)
      load(16001, nil, "Alliance")
      _G.GoldCap_AppData = { foreverOthers = { body() }, foreverNone = none }
      GC.Data.AdoptAppData()
      assert.is_nil(_G.GoldCap_AppData.foreverNone)
      return GC.Data.ForeverPayloadElsewhere()
    end
    assert.is_nil(asked({ realm = "Classic Beta PvE 2", faction = "Alliance" }))
    assert.is_not_nil(asked({ realm = "Third Realm", faction = "Alliance" }))
    assert.is_not_nil(asked("x"))
    assert.is_not_nil(asked(nil))
  end)

  it("refuses a payload dated more than an hour ahead of this clock", function()
    load(16001)
    local p, why = GC.Data.AdoptForeverPayload(body():gsub(tostring(TS), tostring(NOW + 7200)),
      { region = 90, realm = "Classic Beta PvE 2", faction = "Horde" })
    assert.is_nil(p)
    assert.equal("future", why)
  end)

  it("in WoW: Forever a retail string is still refused, as before", function()
    load(16001)
    _G.GoldCap_AppData = { importString = "GCS1;eu;silvermoon;2000;I:190396=123400=52.3;W:190396", foreverString = body() }
    GC.Data.AdoptAppData()
    assert.is_nil(db.imported)
    assert.is_nil(db.appDataError)
    assert.is_not_nil(GC.Data.ForeverPayload())
  end)

  it("on retail nothing changes: the import is adopted, a stray foreverString is ignored", function()
    load(120100)
    _G.GoldCap_AppData = { importString = "GCS1;eu;silvermoon;2000;I:190396=123400=52.3;W:190396", foreverString = body() }
    GC.Data.AdoptAppData()
    assert.equal("app", db.imported.origin)
    assert.is_nil(GC.Data.ForeverPayload())
    assert.equal(body(), _G.GoldCap_AppData.foreverString, "retail does not even read it")
  end)

  it("an older companion writes nothing into the Forever install: no payload, no sharing, no error", function()
    load(16001)
    _G.GoldCap_AppData = nil
    GC.Data.AdoptAppData()
    assert.is_nil(GC.Data.ForeverPayload())
    assert.is_false(GC.Data.CompanionShares())
  end)
end)

describe("the fresher look prices the tooltip", function()
  local GC, db
  local NOW = 1790003600
  local TS = 1790000000 -- the crowd's newest scan; item 2589 scanned then (age 0)

  local function load(foldAt)
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Game.lua", GC)
    GC.Game.Passport = function() return { interface = 16001, build = "x", regionId = 90 } end
    helper.loadModule("Core/ImportString.lua", GC)
    helper.loadModule("Core/Data.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    helper.loadModule("Core/Trigger.lua", GC)
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("UI/Tooltip.lua", GC)
    db = { settings = {}, foreverScan = { fold = { region = 90, realm = "R", at = foldAt,
      items = { [2589] = "67,4060,31,;0x936 3x3000" } } } }
    GC.db = db
    GC.ForeverScan.Init(db, { passport = function() return { interface = 16001, region = 90, realm = "R", faction = "Horde" } end })
    GC.Data.Init(db)
    GC.Data.AdoptForeverPayload(("GCF1;s;90;R;Horde;%d;I:2589=68=75=74=79=7000=3=0,2592=255=269===2029=1=20"):format(TS),
      { region = 90, realm = "R", faction = "Horde" })
  end

  before_each(function() _G.time = function() return NOW end end)
  after_each(function() _G.time = os.time end)

  it("the crowd answers when it looked more recently than the player", function()
    load(TS - 600)
    local v = GC.Data.GetItemValue(2589)
    assert.equal("crowd", v.kind)
    assert.equal("scan", v.source)
    assert.equal(75, v.mv)
    assert.equal(3, v.scanners)
    assert.equal(TS, v.ts)
    assert.equal(79, v.p50)
  end)

  it("the player's own newer scan wins for their own tooltip", function()
    load(TS + 60)
    local v = GC.Data.GetItemValue(2589)
    assert.equal("own_scan", v.kind)
  end)

  it("an item only the crowd has is still priced, dated by its own age", function()
    load(TS + 60)
    local v = GC.Data.GetItemValue(2592)
    assert.equal("crowd", v.kind)
    assert.equal(TS - 20 * 60, v.ts)
    assert.is_nil(v.marketValue)
  end)

  it("a crowd price is not a market either: no deal is measured against it", function()
    load(TS - 600)
    assert.is_nil(GC.DealMath.Measure(10, 1, GC.Data.GetItemValue(2589)))
  end)

  it("the tooltip says how many players scanned it and when", function()
    load(TS - 600)
    local lines = GC.Tooltip.BuildLines(GC.Data.GetItemValue(2589), NOW, {})
    -- The crowd's cheapest lot first, its AH value under it (UI/Tooltip.lua, owner 2026-11-12).
    assert.equal("Cheapest", lines[1].label)
    assert.equal(68, lines[1].copper)
    assert.equal("AH value", lines[2].label)
    assert.equal(75, lines[2].copper)
    local source
    for _, l in ipairs(lines) do if l.left == "Source" then source = l.right end end
    assert.equal("3 scanners, 1h ago", source)
    local one = GC.Tooltip.BuildLines({ mv = 5, ts = NOW - 300, source = "scan", kind = "crowd", scanners = 1 }, NOW, {})
    assert.equal("1 scanner, 5m ago", one[#one].right)
  end)

  it("the player's own scan still says so, exactly as before", function()
    load(TS + 60)
    local lines = GC.Tooltip.BuildLines(GC.Data.GetItemValue(2589), NOW, {})
    assert.equal("your scan, 59m ago", lines[#lines].right)
  end)
end)

describe("the Deals board's market reference", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Game.lua", GC)
    GC.Game.Passport = function() return { interface = 16001, build = "x", regionId = 90 } end
    helper.loadModule("Core/ImportString.lua", GC)
    helper.loadModule("Core/Data.lua", GC)
    GC.Data.Init({ settings = {} })
    _G.time = function() return 1790003600 end
    GC.Data.AdoptForeverPayload("GCF1;s;90;R;Horde;1790000000;I:2589=68=75=74=120=7000=3=0,2592=255=269===2029=1=0,"
      .. "2594=10=20=20=25=100=2=12",
      { region = 90, realm = "R", faction = "Horde" })
  end)
  after_each(function() _G.time = os.time end)

  it("is every player's AH value and half-way price when the crowd looked more recently", function()
    assert.same({ value = 75, p50 = 120, source = "crowd", scanners = 3, at = 1790000000, qty = 7000 },
      GC.Data.ForeverReference(2589, 1789999000, 70, 79))
    -- A crowd with no half-way price still has its AH value.
    assert.same({ value = 269, source = "crowd", scanners = 1, at = 1790000000, qty = 2029 },
      GC.Data.ForeverReference(2592, 1, 35, 40))
  end)

  -- BUY 2.0's tooltip says how old a crowd price is ("Source · 3 scanners, 12m ago"): the moment
  -- the crowd saw it is the payload's own time less the item's age in minutes.
  it("says when the crowd saw its price", function()
    local ref = GC.Data.ForeverReference(2594, 0)
    assert.equal("crowd", ref.source)
    assert.equal(1790000000 - 12 * 60, ref.at)
  end)

  it("is the player's own when their scan is newer, or the crowd has not seen the item", function()
    assert.same({ value = 70, p50 = 79, source = "own" }, GC.Data.ForeverReference(2589, 1790000500, 70, 79))
    assert.same({ value = 35, p50 = 40, source = "own" }, GC.Data.ForeverReference(9999, 1, 35, 40))
  end)

  it("a market row built on it carries whose reference it is", function()
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/SniperDecision.lua", GC)
    helper.loadModule("Core/DealMath.lua", GC)
    helper.loadModule("Core/FullScan.lua", GC)
    helper.loadModule("Core/ForeverDeals.lua", GC)
    -- 40 units at 30c, then more up to a half-way price of 79 in the player's own (older) fold;
    -- the crowd's newer look (AH value 75c, half-way 1s20c) is the reference.
    local fold = { at = 1789999000, items = { [2589] = "30,400,20,;0x40 20x40 25x40 3x40 1x40|40,49,12" } }
    local rows = GC.ForeverDeals.Build(fold, {
      vendorFor = function() return nil end, isCommodity = function() return true end,
      depositFor = function() return 1 end, minimumProfit = 20, watchPins = nil,
      referenceFor = function(itemID, e) return GC.Data.ForeverReference(itemID, fold.at, e.value, e.p50) end,
    })
    assert.equal(1, #rows)
    assert.equal("market", rows[1].forever)
    assert.equal(75, rows[1].refUnit)       -- the crowd's AH value, not its half-way 1s20c
    assert.equal("crowd", rows[1].refSource)
    assert.equal(3, rows[1].refScanners)
  end)
end)

describe("what a Forever scan tells the player about sharing", function()
  local GC, printed

  local function load(appData)
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/Game.lua", GC)
    GC.Game.Passport = function() return { interface = 16001, build = "x", regionId = 90 } end
    helper.loadModule("Core/ImportString.lua", GC)
    helper.loadModule("Core/Data.lua", GC)
    helper.loadModule("Core/ForeverFold.lua", GC)
    helper.loadModule("Core/ForeverScan.lua", GC)
    printed = {}
    GC.Print = function(msg) printed[#printed + 1] = msg end
    local db = { settings = {} }
    GC.ForeverScan.Init(db, { passport = function() return { interface = 16001, region = 90, realm = "R" } end })
    _G.GoldCap_AppData = appData
  end
  after_each(function() _G.GoldCap_AppData = nil end)

  local function said(text)
    for _, p in ipairs(printed) do if p == text then return true end end
    return false
  end

  it("with a paired Companion writing this install: shared on the next /reload", function()
    load({ foreverUpload = true, writtenAt = 1 })
    GC.ForeverScan._SayDone({ replicated = true, rows = 72080 })
    assert.is_true(said("Shared with goldcap.gg on your next /reload"))
    GC.ForeverScan.MaybeIntro()
    assert.is_true(said("The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."))
  end)

  it("without one — no Companion, an older one, or an unpaired one — the scan stays here, and says so", function()
    for _, appData in ipairs({ false, { writtenAt = 1 } }) do
      load(appData or nil)
      GC.ForeverScan._SayDone({ replicated = true, rows = 72080 })
      assert.is_false(said("Shared with goldcap.gg on your next /reload"))
      GC.ForeverScan.MaybeIntro()
      assert.is_true(said("Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."))
    end
  end)
end)
