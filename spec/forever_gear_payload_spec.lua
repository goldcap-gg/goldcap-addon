local helper = require("spec.spec_helper")

-- WoW: Forever: GCF1's G section, the blue and purple gear goldcap.gg's gear flips strategy buys on
-- the market today (ClickUp 1an60dzzfbw). The figures are the site's own test: a usual price of
-- 200g, a buy line of floor(70%) and a post price of ceil(95%).
describe("GCF1 G", function()
  local HEAD = "GCF1;s;91;All Normal realms;Horde;1795371900;I:2589=68=70=69=79=7000=2=0"

  local function parse(g)
    local GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Core/ImportString.lua", GC)
    return GC.ImportString.ParseForever(HEAD .. g)
  end

  it("reads the rule and each item, whole copper", function()
    local p = parse(";G:70=95=5,30001=2000000=1400000=1900000,14554=1950000=1365000=1852500")
    assert.same({ buyPct = 70, postPct = 95, holdDays = 5, items = {
      [30001] = { usual = 2000000, buy = 1400000, post = 1900000 },
      [14554] = { usual = 1950000, buy = 1365000, post = 1852500 },
    } }, p.gear)
  end)

  it("drops a bad item token and keeps the rest", function()
    local p = parse(";G:70=95=5,30001=2000000=1400000=1900000,14554=1950000=1365000,x=1=2=3,7=0=1=1")
    assert.same({ [30001] = { usual = 2000000, buy = 1400000, post = 1900000 } }, p.gear.items)
  end)

  it("drops the whole section for a bad rule", function()
    for _, g in ipairs({ ";G:70=95,30001=2000000=1400000=1900000", ";G:0=95=5,30001=2000000=1400000=1900000",
        ";G:70=101=5,30001=2000000=1400000=1900000", ";G:x,30001=2000000=1400000=1900000" }) do
      local p = parse(g)
      assert.is_nil(p.gear, g)
      assert.equal(1, p.count, g) -- the rest of the payload stands
    end
  end)

  it("keeps a rule with no item: the strategy passed and nothing is under its line today", function()
    assert.same({ buyPct = 70, postPct = 95, holdDays = 5, items = {} }, parse(";G:70=95=5").gear)
  end)

  it("reads G at the end, after V and P, where the Companion appends it", function()
    local p = parse(";V:30001=0=4=3=1500000=1400000;P:2589=40;G:70=95=5,30001=2000000=1400000=1900000")
    assert.same({ units = 4, sales = 3, median = 1500000, p25 = 1400000 }, p.versions[30001]["0"])
    assert.equal(40, p.sellChance[2589])
    assert.same({ buyPct = 70, postPct = 95, holdDays = 5, items = {
      [30001] = { usual = 2000000, buy = 1400000, post = 1900000 },
    } }, p.gear)
  end)

  it("leaves the sections around it as they were", function()
    local p = parse(";H:48;S:2589=300=41=75=71;G:70=95=5,30001=2000000=1400000=1900000;P:2589=40")
    assert.equal(48, p.salesHours)
    assert.equal(300, p.sales[2589].units)
    assert.equal(1900000, p.gear.items[30001].post)
  end)

  describe("through Data", function()
    local GC
    local NOW = 1795372000

    local function adopt(g)
      GC = helper.loadModule("Core/Util.lua")
      helper.loadModule("Core/Game.lua", GC)
      GC.Game.Passport = function() return { interface = 16001, build = "x", regionId = 91 } end
      helper.loadModule("Core/ImportString.lua", GC)
      helper.loadModule("Core/Data.lua", GC)
      helper.loadModule("Core/ForeverFold.lua", GC)
      helper.loadModule("Core/ForeverScan.lua", GC)
      local db = { settings = {} }
      GC.db = db
      GC.ForeverScan.Init(db, { passport = function()
        return { interface = 16001, region = 91, realm = "All Normal realms", faction = "Horde" }
      end })
      GC.Data.Init(db)
      _G.GoldCap_AppData = { foreverString = HEAD .. g }
      GC.Data.AdoptAppData()
    end

    before_each(function() _G.time = function() return NOW end end)
    after_each(function() _G.GoldCap_AppData = nil; _G.time = os.time end)

    it("hands out the rule and one item's figures, a copy each time", function()
      adopt(";G:70=95=5,30001=2000000=1400000=1900000")
      assert.same({ buyPct = 70, postPct = 95, holdDays = 5 }, GC.Data.ForeverGearRule())
      local item = GC.Data.ForeverGear(30001)
      assert.same({ usual = 2000000, buy = 1400000, post = 1900000 }, item)
      item.buy = 1
      assert.equal(1400000, GC.Data.ForeverGear(30001).buy)
      assert.is_nil(GC.Data.ForeverGear(2589))
    end)

    it("has nothing without G: an older site, or a market where the strategy did not pass", function()
      adopt(";H:48;S:2589=300=41=75=71")
      assert.is_nil(GC.Data.ForeverGearRule())
      assert.is_nil(GC.Data.ForeverGear(30001))
    end)
  end)
end)
