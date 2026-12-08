local helper = require("spec.spec_helper")

-- WoW: Forever: the lots the auction house answered ItemNotFound to (Core/DeadLots.lua). The
-- refusal names no auction: the bid made just before it is the one it answers.
describe("DeadLots", function()
  local GC, D

  before_each(function()
    GC = helper.loadModule("Core/DeadLots.lua")
    D = GC.DeadLots
  end)

  describe("the session's set", function()
    -- Each case: the bids made and the refusals heard, in order, at their clocks; then the lots
    -- the set holds and what each refusal answered.
    local cases = {
      { name = "a refusal right after a bid marks that bid's lot",
        steps = { { "bid", 101, 10 }, { "refused", 10.4 } }, dead = { 101 }, answered = { 101 } },
      { name = "a refusal at the edge of the window still answers the bid",
        steps = { { "bid", 101, 10 }, { "refused", 15 } }, dead = { 101 }, answered = { 101 } },
      { name = "a refusal past the window marks nothing",
        steps = { { "bid", 101, 10 }, { "refused", 15.5 } }, dead = {}, answered = { false } },
      { name = "a refusal with no bid before it marks nothing",
        steps = { { "refused", 10 } }, dead = {}, answered = { false } },
      { name = "a clock that went back is no answer",
        steps = { { "bid", 101, 10 }, { "refused", 9 } }, dead = {}, answered = { false } },
      { name = "the last bid is the one answered",
        steps = { { "bid", 101, 10 }, { "bid", 102, 11 }, { "refused", 11.2 } }, dead = { 102 }, answered = { 102 } },
      { name = "a bid is answered once: a second refusal marks nothing",
        steps = { { "bid", 101, 10 }, { "refused", 10.3 }, { "refused", 10.6 } }, dead = { 101 },
        answered = { 101, false } },
      { name = "a refusal past the window uses the bid up",
        steps = { { "bid", 101, 10 }, { "refused", 20 }, { "refused", 10.5 } }, dead = {}, answered = { false, false } },
      { name = "lots marked one after another all stay dead",
        steps = { { "bid", 101, 10 }, { "refused", 10.3 }, { "bid", 102, 30 }, { "refused", 30.2 } },
        dead = { 101, 102 }, answered = { 101, 102 } },
      { name = "a bid on no whole auctionID is not taken",
        steps = { { "bid", 0, 10 }, { "refused", 10.2 } }, dead = {}, answered = { false } },
    }
    for _, case in ipairs(cases) do
      it(case.name, function()
        local set = D.New()
        local answered = {}
        for _, step in ipairs(case.steps) do
          if step[1] == "bid" then
            set:Bid(step[2], step[3])
          else
            answered[#answered + 1] = set:Refused(step[2]) or false
          end
        end
        assert.same(case.answered, answered)
        for _, id in ipairs({ 101, 102 }) do
          local want = false
          for _, d in ipairs(case.dead) do want = want or d == id end
          assert.equal(want, set:IsDead(id), "auction " .. id)
        end
      end)
    end

    it("marks a lot by hand, and answers what the last search showed of the lot it marks", function()
      local set = D.New()
      set:Mark(7)
      assert.is_true(set:IsDead(7))
      assert.is_false(set:IsDead(8))
      assert.is_false(set:IsDead(nil))
      set:Bid(8, 50, { key = "10383/61/14333", itemID = 10383, buyout = 25900 })
      local id, lot = set:Refused(50.5)
      assert.equal(8, id)
      assert.same({ key = "10383/61/14333", itemID = 10383, buyout = 25900 }, lot)
      assert.is_true(set:IsDead(8))
    end)

    it("keeps each session's set its own", function()
      local a, b = D.New(), D.New()
      a:Mark(7)
      assert.is_false(b:IsDead(7))
    end)
  end)

  describe("the save's record", function()
    it("is made by the first lot refused, as the gear loop's journal is", function()
      local root = {}
      assert.is_nil(D.Record(root, false))
      assert.is_false(D.Watching(root, "1/2/3"))
      D.Note(root, 1000, 101, "10383/61/14333", 25900)
      assert.same({ v = 1, lots = { { id = 101, at = 1000, key = "10383/61/14333", buyout = 25900, looks = 0,
        listed = 0 } } }, root.foreverDeadLots)
      assert.is_nil(D.Record("nope", true))
      root.foreverDeadLots = { v = 2 }
      assert.is_nil(D.Record(root, true))
    end)

    it("keeps a lot no search had shown, without its key or price", function()
      local root = {}
      D.Note(root, 1000, 101, nil, nil)
      assert.same({ id = 101, at = 1000, looks = 0, listed = 0 }, root.foreverDeadLots.lots[1])
      D.Note(root, 1000, 0, "1/2/3", 5)
      assert.equal(1, #root.foreverDeadLots.lots)
    end)

    it("keeps the latest 40 lots, oldest first", function()
      local root = {}
      for i = 1, 45 do D.Note(root, 1000 + i, 100 + i, "1/0/0", i) end
      local lots = root.foreverDeadLots.lots
      assert.equal(40, #lots)
      assert.equal(106, lots[1].id)
      assert.equal(145, lots[40].id)
    end)

    -- A later answer to a search of the key counts once per lot of that key: whether it still
    -- listed the lot, and when the last one that did came.
    it("counts a later search of the key that still lists the lot, and one that does not", function()
      local root = {}
      D.Note(root, 1000, 101, "10383/61/14333", 25900)
      D.Note(root, 1001, 102, "10383/61/14333", 26000)
      D.Note(root, 1002, 103, "999/10/0", 500)
      assert.is_true(D.Watching(root, "10383/61/14333"))
      assert.is_false(D.Watching(root, "10383/61/0"))
      D.Searched(root, 1010, "10383/61/14333", { [101] = true, [555] = true })
      D.Searched(root, 1020, "10383/61/14333", { [555] = true })
      D.Searched(root, 1030, "10383/0/0", { [101] = true })
      local lots = root.foreverDeadLots.lots
      assert.same({ 2, 1, 1010 }, { lots[1].looks, lots[1].listed, lots[1].lastListed })
      assert.same({ 2, 0 }, { lots[2].looks, lots[2].listed })
      assert.is_nil(lots[2].lastListed)
      assert.same({ 0, 0 }, { lots[3].looks, lots[3].listed })
    end)
  end)
end)
