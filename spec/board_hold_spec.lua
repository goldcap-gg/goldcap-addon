local helper = require("spec.spec_helper")

-- Core/BoardHold.lua: the deals the live check has refused, held in their places on DEALS until they
-- leave together.
describe("Refused deals held on the board", function()
  local Hold
  before_each(function() Hold = helper.loadModule("Core/BoardHold.lua").BoardHold end)

  it("has nothing to let go of until something is held", function()
    assert.is_false(Hold.Any())
    assert.is_false(Hold.Due(1000, false))
  end)

  it("keeps what a row was ordered by before its refusal", function()
    local stood, last = { status = "SAFE" }, { status = "WATCH" }
    Hold.Put(7, 100, stood, last)
    assert.same({ stood = stood, last = last }, Hold.Of(7))
    assert.is_nil(Hold.Of(8))
  end)

  -- `at`: seconds since the first refusal; `waiting`: a deal on the screen still has no answer.
  for _, case in ipairs({
    { at = 1, waiting = false, due = false, what = "not before the eye has seen which ones go" },
    { at = 5, waiting = false, due = true, what = "once everything on the screen has its answer" },
    { at = 20, waiting = true, due = false, what = "not while one still waits for its own" },
    { at = 30, waiting = true, due = true, what = "however slow the answers are" },
  }) do
    it("lets them go: " .. case.what, function()
      Hold.Put(1, 100)
      Hold.Put(2, 100 + case.at)
      assert.equal(case.due, Hold.Due(100 + case.at, case.waiting))
    end)
  end

  it("starts its clock again with the next refusal after the last ones have gone", function()
    Hold.Put(1, 100)
    Hold.Clear()
    assert.is_nil(Hold.Of(1))
    Hold.Put(2, 200)
    assert.is_false(Hold.Due(201, false))
    Hold.Drop(2)
    assert.is_false(Hold.Any())
  end)
end)
