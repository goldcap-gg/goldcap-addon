local helper = require("spec.spec_helper")

-- Whom a mail reaches (Core/Game.lua's IsAddressee): the To field as the player typed it, against
-- a character key, so a parked lot is claimed by the character it was mailed to and no other.
-- Retail compares the name and the realm whatever their case and spacing; WoW: Forever compares the
-- full name and ignores the server number; a first name typed alone reaches no one, since Forever's
-- client refuses to send it (probe 07.12).
describe("IsAddressee", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Game.lua")
  end)

  describe("retail", function()
    local SENDER = "Thora-Tarren Mill"
    local cases = {
      -- typed To, receiver key, reached?, why
      { "Ysolde", "Ysolde-Tarren Mill", true, "a name alone is on the sender's realm" },
      { "Ysolde-TarrenMill", "Ysolde-Tarren Mill", true, "the realm as the client normalizes it" },
      { "ysolde-tarren mill", "Ysolde-Tarren Mill", true, "case and spaces" },
      { "  Ysolde  ", "Ysolde-Tarren Mill", true, "white space around the name" },
      { "YSOLDE", "Ysolde-Tarren Mill", true, "all capitals" },
      { "Ysolde", "Ysolde-Draenor", false, "the same name on another realm" },
      { "Ysolde-Draenor", "Ysolde-Draenor", true, "another realm, typed" },
      { "Ysolde-Draenor", "Ysolde-Tarren Mill", false, "another realm typed, this one keyed" },
      { "Ysold", "Ysolde-Tarren Mill", false, "a name it only starts" },
      { "Ysolde-AzjolNerub", "Ysolde-Azjol-Nerub", true, "a realm with a hyphen in its name" },
      { "Ysolde-Malganis", "Ysolde-Mal'Ganis", true, "a realm with an apostrophe" },
      { "МИРЕЛЛА", "Мирелла-Гордунни", false, "a Cyrillic name on another realm" },
      { "МИРЕЛЛА-гордунни", "Мирелла-Гордунни", true, "Cyrillic capitals fold" },
      { "élise", "Élise-Tarren Mill", true, "an accented capital folds" },
      { "Elise", "Élise-Tarren Mill", false, "an accent is part of the name" },
      { "Ysolde Vane", "Ysolde-Tarren Mill", false, "a retail name holds no space" },
      { "", "Ysolde-Tarren Mill", false, "nothing typed" },
      { "-Tarren Mill", "Ysolde-Tarren Mill", false, "a realm with no name" },
      { "Ysolde-", "Ysolde-Tarren Mill", false, "a hyphen with no realm" },
      { "Ysolde", "Ysolde", false, "a key without its realm" },
    }
    for _, c in ipairs(cases) do
      it(("%q reaches %s: %s (%s)"):format(c[1], c[2], tostring(c[3]), c[4]), function()
        assert.are.equal(c[3], GC.Game.IsAddressee(c[1], SENDER, c[2], false))
      end)
    end

    it("takes the realm of a name typed alone from the sender's key", function()
      assert.is_true(GC.Game.IsAddressee("Ysolde", "Thora-Draenor", "Ysolde-Draenor", false))
      assert.is_false(GC.Game.IsAddressee("Ysolde", "Thora-Draenor", "Ysolde-Tarren Mill", false))
      assert.is_false(GC.Game.IsAddressee("Ysolde", "Thora", "Ysolde-Tarren Mill", false))
    end)

    it("knows the sender itself", function()
      assert.is_true(GC.Game.IsAddressee("Thora", SENDER, SENDER, false))
      assert.is_true(GC.Game.IsAddressee("thora-tarrenmill", SENDER, SENDER, false))
    end)
  end)

  describe("WoW: Forever", function()
    local SENDER = "Ilsa Vorn-6949"
    local cases = {
      { "Ilsa Vorne", "Ilsa Vorne-6946", true, "the full name, on another server number" },
      { "ilsa vorne", "Ilsa Vorne-6946", true, "case" },
      { "  Ilsa   Vorne ", "Ilsa Vorne-6946", true, "white space" },
      { "Ilsa Vorne-6946", "Ilsa Vorne-6946", true, "the server number typed" },
      { "Ilsa Vorne-6949", "Ilsa Vorne-6946", true, "a wrong server number typed" },
      { "Ilsa Vorn", "Ilsa Vorne-6946", false, "another surname" },
      { "Ilsa Vorne", "Ilsa-6946", false, "a key whose surname is not known yet" },
      { "Ilsa", "Ilsa Vorne-6946", false, "a first name alone: the client refuses it" },
      { "Ilsa", "Ilsa-6946", false, "a first name alone, a key without its surname" },
      { "", "Ilsa Vorne-6946", false, "nothing typed" },
      { "Ilsa Vorne", "Ilsa Vorne", false, "a key without its server" },
    }
    for _, c in ipairs(cases) do
      it(("%q reaches %s: %s (%s)"):format(c[1], c[2], tostring(c[3]), c[4]), function()
        assert.are.equal(c[3], GC.Game.IsAddressee(c[1], SENDER, c[2], true))
      end)
    end

    it("knows the sender itself by its full name, and not by its first name alone", function()
      assert.is_true(GC.Game.IsAddressee("Ilsa Vorn", SENDER, SENDER, true))
      assert.is_false(GC.Game.IsAddressee("Ilsa", SENDER, SENDER, true))
    end)
  end)

  it("answers false for anything that is not a name", function()
    assert.is_false(GC.Game.IsAddressee(nil, "Thora-Draenor", "Ysolde-Draenor", false))
    assert.is_false(GC.Game.IsAddressee("Ysolde", "Thora-Draenor", nil, false))
    assert.is_false(GC.Game.IsAddressee(42, "Ilsa Vorn-6949", "Ilsa Vorne-6946", true))
  end)
end)

describe("RealmKey", function()
  it("drops case, spaces, hyphens and apostrophes", function()
    local GC = helper.loadModule("Core/Game.lua")
    assert.are.equal("tarrenmill", GC.Game.RealmKey("Tarren Mill"))
    assert.are.equal("azjolnerub", GC.Game.RealmKey("Azjol-Nerub"))
    assert.are.equal("malganis", GC.Game.RealmKey("Mal\226\128\153Ganis"))
    assert.are.equal("гордунни", GC.Game.RealmKey("Гордунни"))
  end)
end)
