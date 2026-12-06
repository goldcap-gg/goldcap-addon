local helper = require("spec.spec_helper")

-- The character key (Core/Game.lua CharacterKey). WoW: Forever's client 1.60.1 names no realm, so
-- there a character is "Name Surname-<server>": full names are unique in the region, and the GUID
-- carries the server number. UnitNameUnmodified and UnitName answer (name, surname), and Blizzard's
-- own NameUtil allows for the first value already being "Name Surname".
local FOREVER, RETAIL = { interface = 16001 }, { interface = 120100 }

local function client(over)
  local api = {
    Passport = function() return FOREVER end,
    UnitGUID = function() return "Player-6949-00C1ADCA" end,
    UnitName = function() return "Jimar", "Scorpy" end,
    UnitNameUnmodified = function() return "Jimar", "Scorpy" end,
    GetRealmName = function() return "" end,
    GetNormalizedRealmName = function() return nil end,
    db = function() return nil end,
  }
  for k, v in pairs(over or {}) do api[k] = v end
  return api
end

describe("Character key", function()
  local GC, db

  before_each(function()
    GC = helper.loadModule("Core/Game.lua")
    db = {}
  end)

  local function key(over)
    over = over or {}
    over.db = over.db or function() return db end
    return GC.Game.CharacterKey(client(over))
  end

  it("is on retail exactly what it was: UnitName, a hyphen and the realm", function()
    local function old(name, realm) return (name and realm) and (name .. "-" .. realm) or name end
    for _, case in ipairs({ { "Belarsa", "Dentarg" }, { "Bob", "Azjol-Nerub" }, { "Bob", nil }, { nil, "Dentarg" } }) do
      db = {}
      local got = key({ Passport = function() return RETAIL end,
        UnitName = function() return case[1] end,
        UnitNameUnmodified = function() return "Other", "Name" end,
        GetRealmName = function() return case[2] end })
      assert.equal(old(case[1], case[2]), got)
      assert.is_nil(db.charKeyByGuid)
    end
  end)

  it("is on WoW: Forever the full name and the server, remembered by GUID", function()
    assert.equal("Jimar Scorpy-6949", key())
    assert.same({ ["Player-6949-00C1ADCA"] = "Jimar Scorpy-6949" }, db.charKeyByGuid)
  end)

  it("takes UnitName when the client has no UnitNameUnmodified, or it has no answer", function()
    assert.equal("Jimar Scorpy-6949", key({ UnitNameUnmodified = false }))
    assert.equal("Jimar Scorpy-6949", key({ UnitNameUnmodified = function() return nil end }))
  end)

  it("takes a first value that already holds the full name as it is", function()
    assert.equal("Jimar Scorpy-6949", key({ UnitNameUnmodified = function() return "Jimar Scorpy", "Scorpy" end }))
    GC.Game._charKey, db = nil, {}
    assert.equal("Jimar Scorpy-6949", key({ UnitNameUnmodified = function() return "Jimar Scorpy" end }))
  end)

  it("hands out a key without a surname but does not remember it", function()
    assert.equal("Jimar-6949", key({ UnitNameUnmodified = function() return "Jimar", "" end }))
    assert.equal("Jimar-6949", key({ UnitNameUnmodified = function() return "Jimar" end }))
    assert.is_nil(db.charKeyByGuid)
    assert.is_nil(GC.Game._charKey)
  end)

  it("gives the remembered key while the client no longer answers, and nil before it ever did", function()
    local silent = { UnitGUID = function() return nil end, UnitNameUnmodified = function() return nil end,
      UnitName = function() return nil end }
    assert.is_nil(key(silent))
    assert.equal("Jimar Scorpy-6949", key())
    assert.equal("Jimar Scorpy-6949", key(silent))
    -- A new session on the same save: the GUID still answers, the surname not yet.
    GC = helper.loadModule("Core/Game.lua")
    assert.equal("Jimar Scorpy-6949", key({ UnitNameUnmodified = function() return "Jimar" end }))
    assert.equal("Jimar Scorpy-6949", key(silent))
  end)

  it("is nil with no GUID, or a server number that is not one", function()
    assert.is_nil(key({ UnitGUID = function() return nil end }))
    assert.is_nil(key({ UnitGUID = function() return "Player-12345678901-1" end }))
  end)

  it("is nil when longer than goldcap.gg keeps (64 bytes)", function()
    local long = string.rep("a", 30)
    assert.is_nil(key({ UnitNameUnmodified = function() return long, long end }))
    assert.is_nil(db.charKeyByGuid)
    local fits = string.rep("a", 29)
    assert.equal(64, #key({ UnitNameUnmodified = function() return fits, fits end }))
  end)
end)

describe("Realm name with WoW: Forever's keys in the save", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Game.lua")
  end)

  local function realm(db, first, guid)
    return GC.Game.RealmName(client({ db = function() return db end,
      UnitName = function() return first or "Jimar", "Scorpy" end,
      UnitGUID = function() return guid or "Player-6949-00C1ADCA" end }))
  end

  it("takes no server number for a realm, and remembers none", function()
    local db = { ledger = { { char = "Jimar-6949" }, { char = "Jimar Scorpy-6949" } } }
    assert.is_nil(realm(db))
    GC.Game._historyMissed = {}
    assert.is_nil(realm(db, "Jimar Scorpy"))
    assert.is_nil(db.realmByServer)
  end)

  it("still finds the realm of the old keys beside the new ones, by first name", function()
    local db = { ledger = { { char = "Jimar-6949" }, { char = "Jimar-CAMWOW EU4 Realm 2 PvP" } } }
    assert.equal("CAMWOW EU4 Realm 2 PvP", realm(db, "Jimar Scorpy"))
    assert.same({ ["6949"] = "CAMWOW EU4 Realm 2 PvP" }, db.realmByServer)
  end)

  it("leaves a realm the save knows for another server to that server's character", function()
    local db = { realmByServer = { ["6949"] = "R" }, ledger = { { char = "Jimar-R" } } }
    assert.is_nil(realm(db, "Jimar", "Player-7000-00000001"))
    assert.same({ ["6949"] = "R" }, db.realmByServer)
  end)
end)

describe("Moving a WoW: Forever character to its new key", function()
  local GC
  local NEW = "Jimar Scorpy-6949"

  before_each(function()
    GC = helper.loadModule("Core/Game.lua")
  end)

  local function save()
    return {
      ledger = {
        { key = "mail\1eu\1Jimar-R\1sale\1fp\1100\11", char = "Jimar-R", region = "eu" },
        { key = "mail\1eu\1Jimar-\1sale\1fp\1200\12", char = "Jimar-", region = "eu" },
        { key = "deposit\1mail\1Jimar\1190316\1500", char = "Jimar", region = "eu" },
        { key = "other", char = "Jimar-", region = "us" },   -- another region's "Jimar-" is someone else
        { key = "alt", char = "Ana-R", region = "eu" },
      },
      gold = { { char = "Jimar", region = "eu", copper = 5 } },
      ownedLots = { { auctionID = 1, char = "Jimar-R", region = "eu" } },
      mailReturnsSeen = { { char = "Jimar", region = "eu", itemID = 190316, expiresAt = 500 } },
      mailOccurrences = { { char = "Jimar-", region = "eu", identity = "eu\1Jimar-\1sale\1fp",
        key = "mail\1eu\1Jimar-\1sale\1fp\1200\12" } },
      realmSalesReconciled = { ["Jimar-R"] = true, ["Ana-R"] = true },
      craft = { chars = { ["Jimar-R"] = { old = 1, new = 0 }, Jimar = { new = 1 } } },
      mailStock = { chars = { Jimar = { s = 1 } } },
      holdings = { chars = { ["Jimar-R"] = { bags = 1 } },
        sends = { { from = "Jimar-R", to = "Ana-R", region = "eu" } } },
      buyProgress = { ["Jimar-"] = { x = 2 } },
      hoard = { room = { Jimar = { items = {} } } },
      foreverDeposits = { posts = { [9] = { char = "Jimar", itemID = 1 } },
        streaks = { ["Jimar\1eu"] = { s = 1 }, ["Jimar-R\1us"] = { s = 2 } } },
      acquisitions = { { character = "Jimar-R", scopeKey = "eu\1Jimar-R\1commodity:1",
        positionBinding = { character = "Jimar-R", scopeKey = "eu\1Jimar-R\1commodity:1" },
        evidenceKeys = { ["mail\1eu\1Jimar-R\1sale\1fp\1100\11"] = true },
        mailEvidenceKey = "mail\1eu\1Jimar-R\1sale\1fp\1100\11" } },
      acquisitionActivity = {
        ["eu\1Jimar-R\1commodity:1"] = { character = "Jimar-R", scopeKey = "eu\1Jimar-R\1commodity:1",
          firstSeenAt = 100, lastSeenAt = 500, lastPostedQty = 3 },
        ["eu\1Jimar\1commodity:1"] = { character = "Jimar", scopeKey = "eu\1Jimar\1commodity:1",
          firstSeenAt = 300, lastSeenAt = 900, lastPostedQty = 15 },
      },
      acquisitionConsumptionEvidence = { ["mail\1eu\1Jimar-\1sale\1fp\1200\12"] = true },
      acquisitionRealized = { { character = "Jimar-", scopeKey = "eu\1Jimar-\1commodity:1",
        evidenceKey = "mail\1eu\1Jimar-\1sale\1fp\1200\12" } },
      ForeverNames = { Jimar = "an item named like the character" },
    }
  end

  local function olds(db) return GC.Game.OldCharacterKeys(db, NEW, "R", "eu") end

  it("lists the old keys oldest first: the realm's, the realmless, the bare, the surname's, the surnameless",
      function()
    assert.same({ "Jimar-R", "Jimar-", "Jimar", "Jimar-Scorpy", "Jimar-6949" }, olds({}))
    assert.same({ "Jimar-", "Jimar" }, GC.Game.OldCharacterKeys({}, "Jimar-6949", nil, "eu"))
    assert.is_nil(GC.Game.OldCharacterKeys({}, "Jimar-Dentarg", "Dentarg", "eu"))  -- a retail key
  end)

  -- 2026-11-30: a client answered the realm with the surname, and the rows went out "Kertain-Calyon".
  it("moves the keys written with the surname for the realm, whatever the client remembers", function()
    local key = "Kertain Calyon-6928"
    -- Remembered as the realm (0.41.1's save) or already forgotten: one old key, after the bare ones.
    assert.same({ "Kertain-", "Kertain", "Kertain-Calyon", "Kertain-6928" },
      GC.Game.OldCharacterKeys({}, key, "Calyon", "us"))
    assert.same({ "Kertain-", "Kertain", "Kertain-Calyon", "Kertain-6928" },
      GC.Game.OldCharacterKeys({}, key, nil, "us"))
    local db = { ledger = { { char = "Kertain", region = "us" }, { char = "Kertain-Calyon", region = "us" } } }
    assert.is_true(GC.Game.MoveCharacter(db, key, nil, "us") > 0)
    assert.same({ key, key }, { db.ledger[1].char, db.ledger[2].char })
    -- Another character of the first name withholds the shared keys, never the one with the surname.
    local shared = { charKeyByGuid = { ["Player-6928-1"] = "Kertain Calyon-6928", ["Player-6928-2"] = "Kertain Mord-6928" },
      forever = { road = { ["Player-6928-1"] = { played = 10 }, ["Player-6928-2"] = { played = 99 } } } }
    assert.same({ "Kertain-Calyon", "Kertain-6928" },
      GC.Game.OldCharacterKeys(shared, key, nil, "us", "Player-6928-1"))
  end)

  it("moves HERO's spec, role and weights for the character with it", function()
    local db = { forever = { heroChars = { ["Jimar-6949"] = { spec = "fury" }, Jimar = { role = "tank" },
      ["Ana-R"] = { spec = "holy" } } } }
    assert.is_true(GC.Game.MoveCharacter(db, NEW, "R", "eu") > 0)
    assert.same({ [NEW] = { spec = "fury", role = "tank" }, ["Ana-R"] = { spec = "holy" } }, db.forever.heroChars)
  end)

  it("moves every place the save keeps the character, this region only", function()
    local db = save()
    assert.is_true(GC.Game.MoveCharacter(db, NEW, "R", "eu") > 0)
    assert.same({ NEW, NEW, NEW, "Jimar-", "Ana-R" },
      { db.ledger[1].char, db.ledger[2].char, db.ledger[3].char, db.ledger[4].char, db.ledger[5].char })
    assert.equal(NEW, db.gold[1].char)
    assert.equal(NEW, db.ownedLots[1].char)
    assert.equal(NEW, db.mailReturnsSeen[1].char)
    assert.same({ NEW, "eu\1" .. NEW .. "\1sale\1fp" }, { db.mailOccurrences[1].char, db.mailOccurrences[1].identity })
    assert.same({ [NEW] = { old = 1, new = 1 } }, db.craft.chars)    -- merged, the later old key winning
    assert.same({ [NEW] = { s = 1 } }, db.mailStock.chars)
    assert.same({ [NEW] = { bags = 1 } }, db.holdings.chars)
    assert.same({ { from = NEW, to = "Ana-R", region = "eu" } }, db.holdings.sends)
    assert.same({ [NEW] = { x = 2 } }, db.buyProgress)
    assert.same({ [NEW] = { items = {} } }, db.hoard.room)
    assert.equal(NEW, db.foreverDeposits.posts[9].char)
    assert.same({ [NEW .. "\1eu"] = { s = 1 }, ["Jimar-R\1us"] = { s = 2 } }, db.foreverDeposits.streaks)
    local scope = "eu\1" .. NEW .. "\1commodity:1"
    assert.same({ character = NEW, scopeKey = scope }, db.acquisitions[1].positionBinding)
    assert.same({ character = NEW, scopeKey = scope, firstSeenAt = 100, lastSeenAt = 900, lastPostedQty = 15 },
      db.acquisitionActivity[scope])
    assert.is_nil(next(db.acquisitionActivity, next(db.acquisitionActivity)))
    assert.same({ NEW, scope }, { db.acquisitionRealized[1].character, db.acquisitionRealized[1].scopeKey })
    -- Its sales are offered again under the new key; another character's mark stays.
    assert.same({ ["Ana-R"] = true, }, db.realmSalesReconciled)
    assert.same({ [NEW] = true }, db.charKeyMoved)
    -- A table that is not keyed by character keeps a word that reads like the name.
    assert.equal("an item named like the character", db.ForeverNames.Jimar)
  end)

  it("never rewrites a row's key, nor the keys that point at one", function()
    local db, before = save(), save()
    GC.Game.MoveCharacter(db, NEW, "R", "eu")
    for i, row in ipairs(db.ledger) do assert.equal(before.ledger[i].key, row.key) end
    assert.equal(before.mailOccurrences[1].key, db.mailOccurrences[1].key)
    assert.same(before.acquisitions[1].evidenceKeys, db.acquisitions[1].evidenceKeys)
    assert.equal(before.acquisitions[1].mailEvidenceKey, db.acquisitions[1].mailEvidenceKey)
    assert.same(before.acquisitionConsumptionEvidence, db.acquisitionConsumptionEvidence)
    assert.equal(before.acquisitionRealized[1].evidenceKey, db.acquisitionRealized[1].evidenceKey)
  end)

  it("keeps what the new key already holds over the old keys' fields", function()
    local db = { craft = { chars = { ["Jimar-"] = { bags = "old", bank = "old", firstSeenAt = 100, seenAt = 300 },
      [NEW] = { bags = "new", firstSeenAt = 200, seenAt = 250 } } } }
    GC.Game.MoveCharacter(db, NEW, "R", "eu")
    assert.same({ [NEW] = { bags = "new", bank = "old", firstSeenAt = 100, seenAt = 300 } }, db.craft.chars)
    -- The retail realm repair keeps its rule: the realmless side wins.
    db = { craft = { chars = { ["Bob-"] = { bags = "realmless" }, ["Bob-R"] = { bags = "realm" } } } }
    GC.Game.RepairRealmless(db, "Bob", "R", "eu")
    assert.same({ ["Bob-R"] = { bags = "realmless" } }, db.craft.chars)
  end)

  it("still moves the realm's old key after the client names the realm anew", function()
    -- Init passes the realm the save knows for the server, read after RealmName has run.
    local db = save()
    db.realmByServer = { ["6949"] = "R" }
    local live = GC.Game.RealmName(client({ db = function() return db end,
      GetRealmName = function() return "Calyon" end }))
    assert.equal("Calyon", live)
    assert.is_true(GC.Game.MoveCharacter(db, NEW, db.realmByServer["6949"], "eu") > 0)
    assert.same({ NEW, NEW, NEW }, { db.ledger[1].char, db.ledger[2].char, db.ledger[3].char })
    assert.equal(NEW, db.ownedLots[1].char)
  end)

  it("moves the surnameless key once the surname is known", function()
    local db = { ledger = { { char = "Jimar-6949", region = "eu" } }, craft = { chars = { ["Jimar-6949"] = { a = 1 } } } }
    GC.Game.MoveCharacter(db, NEW, nil, "eu")
    assert.equal(NEW, db.ledger[1].char)
    assert.same({ [NEW] = { a = 1 } }, db.craft.chars)
  end)

  it("leaves the bare keys alone while the save knows another character with this first name", function()
    local function moved(db)
      GC.Game.MoveCharacter(db, NEW, "R", "eu")
      return { db.ledger[1].char, db.ledger[2].char, db.ledger[3].char }
    end
    local rows = function() return { { char = "Jimar", region = "eu" }, { char = "Jimar-", region = "eu" },
      { char = "Jimar-R", region = "eu" } } end
    local db = { ledger = rows() }
    db.ledger[4] = { char = "Jimar-Another Realm", region = "eu" }
    assert.same({ "Jimar", "Jimar-", NEW }, moved(db))
    -- A namesake in another region is not this region's.
    db = { ledger = rows() }
    db.ledger[4] = { char = "Jimar-Another Realm", region = "us" }
    assert.same({ NEW, NEW, NEW }, moved(db))
  end)

  -- The owner's save (2026-11-30): Meolys Scorpy (6949, 322567 s played) and Meolys Scorpys (6946,
  -- 110 s), both "Meolys" to the client before it named surnames; 5427 rows under "Meolys-<realm>",
  -- and the realm of 6946 learned from those rows by the first name alone.
  describe("with two characters of one first name", function()
    local MAIN, ALT = "Player-6949-00C1ADCA", "Player-6946-077D6C54"
    local REALM = "CAMWOW EU5 Realm 7 PvE"
    local function owners()
      return { ledger = { { key = "a", char = "Meolys-" .. REALM, region = "eu" }, { key = "b", char = "Meolys", region = "eu" } },
        foreverDeposits = { streaks = { ["Meolys-\1eu"] = { s = 1 } } },
        forever = { road = { [MAIN] = { played = 322567 }, [ALT] = { played = 110 } } } }
    end
    local function chars(db) return { db.ledger[1].char, db.ledger[2].char, db.ledger[1].key, db.ledger[2].key } end
    local main, alt = "Meolys Scorpy-6949", "Meolys Scorpys-6946"

    it("gives the shared keys to the one that played longest, whichever logs in first", function()
      local db = owners()
      GC.Game.MoveCharacter(db, alt, REALM, "eu", ALT)
      assert.same({ "Meolys-" .. REALM, "Meolys", "a", "b" }, chars(db))
      assert.is_nil(db.charKeyMoved)  -- held back: asked again next session
      db.charKeyByGuid = { [ALT] = alt }
      assert.is_true(GC.Game.MoveCharacter(db, main, REALM, "eu", MAIN) > 0)
      assert.same({ main, main, "a", "b" }, chars(db))
      assert.same({ [main .. "\1eu"] = { s = 1 } }, db.foreverDeposits.streaks)
      assert.equal(0, GC.Game.MoveCharacter(db, main, REALM, "eu", MAIN))
      assert.equal(0, GC.Game.MoveCharacter(db, alt, REALM, "eu", ALT))
      assert.same({ main, main, "a", "b" }, chars(db))

      db = owners()
      GC.Game.MoveCharacter(db, main, REALM, "eu", MAIN)
      db.charKeyByGuid = { [MAIN] = main }
      GC.Game.MoveCharacter(db, alt, REALM, "eu", ALT)
      assert.same({ main, main, "a", "b" }, chars(db))
    end)

    it("holds them back while a rival's time, or its own, is not known", function()
      local db = owners()
      db.forever.road[ALT] = nil
      db.charKeyByGuid = { [ALT] = alt }
      GC.Game.MoveCharacter(db, main, REALM, "eu", MAIN)
      assert.same({ "Meolys-" .. REALM, "Meolys", "a", "b" }, chars(db))
      db = owners()
      GC.Game.MoveCharacter(db, main, REALM, "eu", nil)
      assert.same({ "Meolys-" .. REALM, "Meolys", "a", "b" }, chars(db))
      -- Another character of another first name is no rival once its name is known.
      db = owners()
      db.charKeyByGuid = { [ALT] = "Ana Vell-6946" }
      GC.Game.MoveCharacter(db, main, REALM, "eu", MAIN)
      assert.same({ main, main, "a", "b" }, chars(db))
    end)
  end)

  it("writes nothing when there is nothing to move, and nothing the second time", function()
    assert.equal(0, GC.Game.RenameCharacter({ ledger = { { char = "Ana-R" } } }, olds({}), NEW, "eu"))
    local db = save()
    assert.is_true(GC.Game.RenameCharacter(db, olds(db), NEW, "eu") > 0)
    assert.equal(0, GC.Game.RenameCharacter(db, olds(db), NEW, "eu"))
    -- MoveCharacter runs once per key.
    db = save()
    GC.Game.MoveCharacter(db, NEW, "R", "eu")
    db.ledger[#db.ledger + 1] = { char = "Jimar-R", region = "eu" }
    assert.equal(0, GC.Game.MoveCharacter(db, NEW, "R", "eu"))
  end)

  it("changes nothing for a retail key, or without a region", function()
    local db = save()
    assert.equal(0, GC.Game.MoveCharacter(db, "Jimar-R", "R", "eu"))
    assert.equal(0, GC.Game.MoveCharacter(db, NEW, "R", nil))
    assert.same(save(), db)
  end)
end)

-- Across the rename, a mail still in the box and a lot already seen coming back stay the rows they
-- were: one row each, under the key the Companion already knows.
describe("Mail read again after the move", function()
  local GC, db
  local OLD, NEW = { char = "Jimar-", region = "eu" }, { char = "Jimar Scorpy-6949", region = "eu" }

  before_each(function()
    GC = helper.loadModule("Core/Game.lua")
    helper.loadModule("Core/Acquisitions.lua", GC)
    helper.loadModule("Core/Ledger.lua", GC)
    helper.loadModule("Core/MailReturns.lua", GC)
    db = {}
    GC.Acquisitions.Init(db)
    GC.Ledger.Init(db)
    GC.MailReturns.Init(db)
  end)

  local sale = {
    GetInboxNumItems = function() return 1 end,
    GetInboxHeaderInfo = function() return nil, nil, "Auction House", "Auction successful", 0, 0, 30, false,
      false, false, false, nil end,
    GetInboxInvoiceInfo = function() return "seller", "Ironclaw Ore", "Buyerguy", 500000, 500000, 1000, 25000,
      0, 0, 0, 20, true end,
    GetInboxItem = function() return nil end,
  }

  it("keeps a sale still in the box one row, with its key", function()
    assert.equal(1, GC.Ledger.ScanInbox(sale, OLD, 1000))
    local key = GC.Ledger.GetEntries()[1].key
    GC.Game.MoveCharacter(db, NEW.char, nil, "eu")
    assert.equal(0, GC.Ledger.ScanInbox(sale, NEW, 1060))
    assert.equal(1, #GC.Ledger.GetEntries())
    assert.same({ key, NEW.char }, { GC.Ledger.GetEntries()[1].key, GC.Ledger.GetEntries()[1].char })
  end)

  it("keeps a lot that came back already seen", function()
    local lots = { { itemID = 190316, count = 20, reason = "expired", expiresAt = 90000 } }
    assert.equal(1, (GC.MailReturns.Observe(lots, OLD, 1000, true)))
    GC.Game.MoveCharacter(db, NEW.char, nil, "eu")
    assert.equal(0, (GC.MailReturns.Observe(lots, NEW, 1060, true)))
  end)
end)
