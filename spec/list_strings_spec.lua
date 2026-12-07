local helper = require("spec.spec_helper")

-- Core/ListStrings.lua: the two shopping-list strings other addons write, read and written as
-- plain data. The grammars are TSM's and Auctionator's own (the file's header says where each was
-- read); goldcap.gg reads the same two in packages/tsm's parseItemList.
describe("ListStrings", function()
  local LS

  before_each(function()
    local GC = helper.loadModule("Core/ListStrings.lua")
    LS = GC.ListStrings
  end)

  describe("a TSM string", function()
    it("reads item tokens, bare ids and the base item of a bonus-id token", function()
      local parsed = LS.Parse("i:2589, i:2592,2996, i:190395::2:1798:1810")
      assert.equal("tsm", parsed.format)
      assert.same({ { itemID = 2589, qty = 1 }, { itemID = 2592, qty = 1 }, { itemID = 2996, qty = 1 },
        { itemID = 190395, qty = 1 } }, parsed.lists[1].items)
      assert.is_nil(parsed.lists[1].name)
    end)

    it("names the list after its group, the last step of a sub-group's path, and skips pets", function()
      local parsed = LS.Parse("group:Leveling`Alchemy,i:1,p:2,group:Leveling`Alchemy`Herbs,i:3")
      assert.equal("Alchemy", parsed.lists[1].name)
      assert.same({ { itemID = 1, qty = 1 }, { itemID = 3, qty = 1 } }, parsed.lists[1].items)
      assert.same({ pets = 1, groups = 2 }, parsed.skipped)
    end)

    it("names the list after the common root of its paths, so goldcap.gg's Copy for TSM keeps its group's name", function()
      local parsed = LS.Parse("group:GoldCap Plate Transmog`Classic,i:1,i:2,group:GoldCap Plate Transmog`The Burning Crusade,i:3")
      assert.equal("GoldCap Plate Transmog", parsed.lists[1].name)
      assert.equal(3, #parsed.lists[1].items)
    end)
    it("has no name when an item comes before any group, or the paths share no first step", function()
      assert.is_nil(LS.Parse("i:1,group:Herbs,i:2").lists[1].name)
      assert.is_nil(LS.Parse("group:A,i:1,group:B,i:2").lists[1].name)
    end)
    it("reads a doubled backtick in a group's name as a comma", function()
      assert.equal("Herbs,Ore", LS.Parse("group:Herbs``Ore,i:1").lists[1].name)
    end)
    it("offers one list per subgroup, each named after the root and its subgroup", function()
      local parsed = LS.Parse("group:R,i:1,group:R`A,i:2,group:R`A`Deep,i:3,group:R`B,i:4")
      assert.same({ { name = "R", items = { { itemID = 1, qty = 1 } } }, { name = "R: A", items = { { itemID = 2, qty = 1 } } },
        { name = "R: A: Deep", items = { { itemID = 3, qty = 1 } } }, { name = "R: B", items = { { itemID = 4, qty = 1 } } } }, parsed.subgroups)
    end)
    -- The prefix ends at the first step that differs: a step that matches again further down
    -- (both paths end in "Mats") is not part of it, whatever `#` makes of a table with a hole.
    it("ends the common prefix at the first step that differs, even when a later step matches", function()
      local parsed = LS.Parse("group:Professions`Alchemy`Mats,i:1,group:Professions`Tailoring`Mats,i:2")
      assert.equal("Professions", parsed.lists[1].name)
      assert.same({ { name = "Professions: Alchemy: Mats", items = { { itemID = 1, qty = 1 } } },
        { name = "Professions: Tailoring: Mats", items = { { itemID = 2, qty = 1 } } } }, parsed.subgroups)
      parsed = LS.Parse("group:A`Mats,i:1,group:B`Mats,i:2")
      assert.is_nil(parsed.lists[1].name)
      assert.same({ { name = "A: Mats", items = { { itemID = 1, qty = 1 } } },
        { name = "B: Mats", items = { { itemID = 2, qty = 1 } } } }, parsed.subgroups)
    end)
    it("puts an item named in two groups in the last one, and makes no list of a group of pets", function()
      local parsed = LS.Parse("group:R`A,i:1,i:2,group:R`B,i:1,group:R`Pets,p:5")
      assert.same({ { name = "R: A", items = { { itemID = 2, qty = 1 } } }, { name = "R: B", items = { { itemID = 1, qty = 1 } } } }, parsed.subgroups)
    end)
    it("has no subgroups when every item sits in one group", function()
      assert.is_nil(LS.Parse("group:R`A,i:1,i:2").subgroups)
      assert.is_nil(LS.Parse("i:1,i:2").subgroups)
      assert.is_nil(LS.Parse('L^"A"').subgroups)
    end)
    it("is not a TSM string when any token is something else", function()
      assert.is_nil(LS.Parse("i:2589,Linen Cloth"))
      assert.is_nil(LS.Parse("i:2589x"))
      assert.is_nil(LS.Parse("i:2589::x610"))
    end)

    -- TSM keeps a piece of gear in a group at an item level (ItemString.ToLevel writes
    -- `i:<id>::i<level>`). One such token made the whole paste unreadable.
    it("reads an item-level token as the item, with the level as the line's minimum", function()
      local parsed = LS.Parse("i:2589,i:190395::i610,i:190396:12:i600")
      assert.same({ { itemID = 2589, qty = 1 }, { itemID = 190395, qty = 1, minIlvl = 610 },
        { itemID = 190396, qty = 1, minIlvl = 600 } }, parsed.lists[1].items)
    end)
    it("reads TSM's older relative level tokens as the base item, with no minimum", function()
      assert.same({ { itemID = 7, qty = 1 }, { itemID = 8, qty = 1 } }, LS.Parse("i:7::+5,i:8::-3").lists[1].items)
    end)
    it("counts a pet kept at a level as a pet", function()
      local parsed = LS.Parse("i:1,p:2:i25,p:3:25:3")
      assert.same({ { itemID = 1, qty = 1 } }, parsed.lists[1].items)
      assert.same({ pets = 2, groups = 0 }, parsed.skipped)
    end)
    -- Variants of one item in one group are one line: any level the group lists will do, so the
    -- lowest is the minimum, and the item with no level in it takes any level.
    it("makes one item of a group's variants, at the lowest level it lists", function()
      assert.same({ { itemID = 5, qty = 1, minIlvl = 600 } }, LS.Parse("i:5::i610,i:5::i600").lists[1].items)
      assert.same({ { itemID = 5, qty = 1 } }, LS.Parse("i:5::i610,i:5").lists[1].items)
      local parsed = LS.Parse("group:R`A,i:7,group:R`B,i:6::i630,i:5::i610,i:6::i620,i:5::i600")
      assert.same({ { name = "R: A", items = { { itemID = 7, qty = 1 } } },
        { name = "R: B", items = { { itemID = 6, qty = 1, minIlvl = 620 }, { itemID = 5, qty = 1, minIlvl = 600 } } } },
        parsed.subgroups)
    end)
    it("carries an item's level into its line", function()
      local parsed = LS.Parse("i:190395::i610,i:2589")
      assert.same({ { i = 190395, q = 1, minIlvl = 610 }, { i = 2589, q = 1 } }, (LS.Resolve(parsed.lists[1].items)))
    end)
    it("reads one token as TSM does: an item and its level, a pet, a group, or nothing", function()
      assert.same({ id = 190395, minIlvl = 610 }, LS.Token("i:190395::i610"))
      assert.same({ id = 2589 }, LS.Token("2589"))
      assert.same({ pet = true }, LS.Token("p:2:i25"))
      assert.same({ group = "A`B" }, LS.Token("group:A`B"))
      assert.is_nil(LS.Token("i:0"))
      assert.is_nil(LS.Token("Linen Cloth"))
    end)

    -- TSM 4.10's packed export is deflated; Lua 5.1 has no inflate.
    it("says so about TSM's packed export rather than reading it as words", function()
      local _, why = LS.Parse("abcdefghijklmnopqrstuvwxyzABCDEF0123(())xyz")
      assert.equal("tsm_packed", why)
      _, why = LS.Parse("not a list at all")
      assert.equal("unknown", why)
      _, why = LS.Parse("   ")
      assert.equal("empty", why)
    end)
  end)

  -- WoW: Forever writes a random suffix ("Soldier's Shield of the Bear") as one bonus id, and TSM
  -- 4.15 keeps such a green in a group as `i:<id>::1:<bonus id>` (its ItemString run on the game's
  -- own links, 07.12). With keepVersions -- the BUY tab's choice on WoW: Forever only -- the line
  -- buys that suffix and no other; without it the token is the base item, as it always was.
  describe("a TSM string with versions kept", function()
    before_each(function()
      local GC = helper.loadModule("Core/ListStrings.lua")
      helper.loadModule("Core/AppRuns.lua", GC)
      LS = GC.ListStrings
    end)

    local KEEP = { keepVersions = true }
    local cases = {
      -- token, the item with versions kept, the item without
      { "i:10164::1:12753", { itemID = 10164, qty = 1, ver = "12753" }, { itemID = 10164, qty = 1 } },
      { "10164::1:12753", { itemID = 10164, qty = 1, ver = "12753" }, { itemID = 10164, qty = 1 } },
      { "i:10164:0:1:12753", { itemID = 10164, qty = 1, ver = "12753" }, { itemID = 10164, qty = 1 } },
      -- Two ids are one version, in BonusKey's order; modifiers after the ids are not read.
      { "i:2140::2:12729:6654", { itemID = 2140, qty = 1, ver = "6654.12729" }, { itemID = 2140, qty = 1 } },
      { "i:190395::2:1798:1810:1:9:70", { itemID = 190395, qty = 1, ver = "1798.1810" }, { itemID = 190395, qty = 1 } },
      -- No version in it: the item itself, any version.
      { "i:10164", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
      { "10164", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
      { "i:10164::i25", { itemID = 10164, qty = 1, minIlvl = 25 }, { itemID = 10164, qty = 1, minIlvl = 25 } },
      { "i:10164::+5", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
      { "i:10164:12:1:12753", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },   -- an old random enchant
      { "i:10164::2:12753", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },     -- one id short
      { "i:10164::0", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
      { "i:10164::1:-5", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
      { "i:10164:", { itemID = 10164, qty = 1 }, { itemID = 10164, qty = 1 } },
    }
    for _, case in ipairs(cases) do
      it(("reads %s as %s with versions kept, as the base item without"):format(case[1], tostring(case[2].ver)), function()
        assert.same({ case[2] }, LS.Parse(case[1], KEEP).lists[1].items)
        assert.same({ case[3] }, LS.Parse(case[1]).lists[1].items)
        assert.same({ case[3] }, LS.Parse(case[1], { keepVersions = false }).lists[1].items)
      end)
    end

    it("reads one token's version only when asked", function()
      assert.same({ id = 10164, bonus = "12753" }, LS.Token("i:10164::1:12753", KEEP))
      assert.same({ id = 10164 }, LS.Token("i:10164::1:12753"))
      assert.same({ id = 10164 }, LS.Token("i:10164", KEEP))
    end)

    it("makes one line of an item's versions, and the item itself anywhere in the group takes any", function()
      local parsed = LS.Parse("group:Greens,i:10164::1:12753,i:10164::1:12722,i:2140::1:12728", KEEP)
      assert.same({ { itemID = 10164, qty = 1, ver = "12722,12753" }, { itemID = 2140, qty = 1, ver = "12728" } },
        parsed.lists[1].items)
      assert.same({ { itemID = 10164, qty = 1 } }, LS.Parse("i:10164::1:12753,i:10164", KEEP).lists[1].items)
      assert.same({ { itemID = 10164, qty = 1 } }, LS.Parse("i:10164,i:10164::1:12753", KEEP).lists[1].items)
      -- A level is the item at any version; the suffix at no level takes any level, as before.
      assert.same({ { itemID = 10164, qty = 1 } }, LS.Parse("i:10164::1:12753,i:10164::i25", KEEP).lists[1].items)
      -- The same suffix twice is once.
      assert.same({ { itemID = 10164, qty = 1, ver = "12753" } },
        LS.Parse("i:10164::1:12753,i:10164::1:12753", KEEP).lists[1].items)
    end)

    it("carries an item's versions into its line", function()
      local parsed = LS.Parse("i:10164::1:12753,i:10164::1:12722,i:2589", KEEP)
      assert.same({ { i = 10164, q = 1, ver = "12722,12753" }, { i = 2589, q = 1 } }, (LS.Resolve(parsed.lists[1].items)))
    end)

    -- One list per subgroup gives an item to the last group that names it. By the item alone, the
    -- Bear in the first group would have been dropped for the Monkey in the second, without a word.
    it("gives each version to the last group that names it, one list per subgroup", function()
      local text = "group:Greens`Shields,i:10164::1:12753,i:2589,group:Greens`Swords,i:10164::1:12722,i:2140::1:12728"
      local parsed = LS.Parse(text, KEEP)
      assert.same({
        { name = "Greens: Shields", items = { { itemID = 10164, qty = 1, ver = "12753" }, { itemID = 2589, qty = 1 } } },
        { name = "Greens: Swords", items = { { itemID = 10164, qty = 1, ver = "12722" }, { itemID = 2140, qty = 1, ver = "12728" } } },
      }, parsed.subgroups)
      -- The one list holds every version of the item.
      assert.same({ itemID = 10164, qty = 1, ver = "12722,12753" }, parsed.lists[1].items[1])
      -- Without versions the item is the last group's alone, as before.
      assert.same({
        { name = "Greens: Shields", items = { { itemID = 2589, qty = 1 } } },
        { name = "Greens: Swords", items = { { itemID = 10164, qty = 1 }, { itemID = 2140, qty = 1 } } },
      }, LS.Parse(text).subgroups)
      -- A version named again later is that later group's; the item itself is its own group's.
      parsed = LS.Parse("group:R`A,i:10164::1:12753,i:10164,group:R`B,i:10164::1:12753", KEEP)
      assert.same({ { name = "R: A", items = { { itemID = 10164, qty = 1 } } },
        { name = "R: B", items = { { itemID = 10164, qty = 1, ver = "12753" } } } }, parsed.subgroups)
      -- Two versions of one item in two groups are two lists, where by the item they were one.
      assert.is_nil(LS.Parse("group:R`A,i:10164::1:12753,group:R`B,i:10164::1:12722").subgroups)
      assert.equal(2, #LS.Parse("group:R`A,i:10164::1:12753,group:R`B,i:10164::1:12722", KEEP).subgroups)
    end)

    it("never keeps more versions than a line holds, and never reads too many as any", function()
      local tokens = {}
      for n = 1, 30 do tokens[n] = "i:2140::1:" .. (12700 + n) end
      local ver = LS.Parse(table.concat(tokens, ","), KEEP).lists[1].items[1].ver
      assert.is_string(ver)
      assert.is_true(#ver <= 160)
      assert.equal("12701", ver:match("^(%d+)"))
    end)
  end)

  describe("an Auctionator list", function()
    it("reads the name, exact and plain searches, and the quantity in the fourteenth field", function()
      local parsed = LS.Parse('Cooking^"Plant Protein";;;;;;;;;;;#;;210^Tavern Fixings^"Linen Cloth";;;;;;;;;;;;')
      assert.equal("auctionator", parsed.format)
      assert.equal("Cooking", parsed.lists[1].name)
      assert.same({ { name = "Plant Protein", qty = 210 }, { name = "Tavern Fixings", qty = 1 },
        { name = "Linen Cloth", qty = 1 } }, parsed.lists[1].items)
    end)

    it("reads one list per line, and an item id as an item", function()
      local parsed = LS.Parse('First^"A"\r\n\nSecond^i:2589;;;;;;;;;;;#;;4')
      assert.equal(2, #parsed.lists)
      assert.equal("Second", parsed.lists[2].name)
      assert.same({ { itemID = 2589, qty = 4 } }, parsed.lists[2].items)
    end)

    it("has no name when its first segment is itself an item", function()
      local parsed = LS.Parse('"Linen Cloth"^"Wool Cloth"')
      assert.is_nil(parsed.lists[1].name)
      assert.equal(2, #parsed.lists[1].items)
    end)

    it("counts a quantity that is no whole positive number as one", function()
      local parsed = LS.Parse('L^"A";;;;;;;;;;;#;;0^"B";;;;;;;;;;;#;;x^"C";;;;;;;;;;;#;;2.7')
      local items = parsed.lists[1].items
      assert.same({ 1, 1, 2 }, { items[1].qty, items[2].qty, items[3].qty })
    end)
  end)

  describe("names", function()
    it("finds an item by its name, case-blind and with its spaces evened out", function()
      local index = LS.NameIndex()
      index:Add(2589, "Linen Cloth")
      assert.equal(2589, index:Find("linen  cloth "))
      assert.is_nil(index:Find("Wool Cloth"))
    end)

    -- Crafted reagents come in ranks under one name: a name two items share says which of them
    -- nobody can tell.
    it("refuses a name two items go by", function()
      local index = LS.NameIndex()
      index:Add(1, "Ore")
      index:Add(1, "Ore")
      assert.equal(1, index:Find("Ore"))
      index:Add(2, "Ore")
      assert.is_false(index:Find("Ore"))
    end)

    it("turns found names into lines and hands back each one it could not", function()
      local lookup = function(name) return ({ A = 10, B = false })[name] end
      local lines, unresolved = LS.Resolve({ { name = "A", qty = 3 }, { itemID = 7, qty = 1 },
        { name = "B", qty = 1 }, { name = "C", qty = 2 }, { name = "c", qty = 1 } }, lookup)
      assert.same({ { i = 10, q = 3 }, { i = 7, q = 1 } }, lines)
      assert.same({ "B", "C" }, unresolved)
    end)
  end)

  describe("writing", function()
    it("writes a TSM item string in the list's order, once per item", function()
      assert.equal("i:2589,i:2592", LS.TSM({ { i = 2589, q = 20 }, { i = 2592, q = 5 }, { i = 2589, q = 1 } }))
    end)

    it("writes an Auctionator list the way Auctionator writes one, leaving vendor lines out", function()
      local names = { [1] = "Plant Protein", [3] = 'Deckhand\'s "Shirt"' }
      local text, missing = LS.Auctionator("Cooking 1-100",
        { { i = 1, q = 210 }, { i = 2, q = 215, v = true }, { i = 3, q = 1 } },
        function(id) return names[id] end)
      -- goldcap.gg's own export of the same list (packages/tsm's runStrings.test.ts).
      assert.equal('Cooking 1-100^"Plant Protein";;;;;;;;;;;#;;210^"Deckhand\'s Shirt";;;;;;;;;;;#;;1', text)
      assert.same({}, missing)
    end)

    it("never writes an item the client has not named as a blank search", function()
      local text, missing = LS.Auctionator("", { { i = 1, q = 2 }, { i = 2, q = 1 } },
        function(id) return id == 2 and "Wool Cloth" or nil end)
      assert.equal('GoldCap^"Wool Cloth";;;;;;;;;;;#;;1', text)
      assert.same({ 1 }, missing)
    end)

    it("keeps a separator out of a name", function()
      local text = LS.Auctionator("a^b;c\nd", { { i = 1, q = 2 } }, function() return "x^y;z" end)
      assert.equal('abcd^"xyz";;;;;;;;;;;#;;2', text)
    end)
  end)

  describe("round trips", function()
    it("TSM string -> list -> TSM string", function()
      local source = "i:2589,i:2592,i:2996"
      local parsed = LS.Parse(source)
      local lines = LS.Resolve(parsed.lists[1].items)
      assert.equal(source, LS.TSM(lines))
    end)

    it("Auctionator string -> list -> Auctionator string, for names the client can resolve", function()
      local source = 'My list^"Linen Cloth";;;;;;;;;;;#;;20^"Wool Cloth";;;;;;;;;;;#;;5'
      local ids = { ["Linen Cloth"] = 2589, ["Wool Cloth"] = 2592 }
      local names = { [2589] = "Linen Cloth", [2592] = "Wool Cloth" }
      local parsed = LS.Parse(source)
      local lines, unresolved = LS.Resolve(parsed.lists[1].items, function(n) return ids[n] end)
      assert.same({}, unresolved)
      assert.equal(source, (LS.Auctionator(parsed.lists[1].name, lines, function(id) return names[id] end)))
    end)
  end)
end)
