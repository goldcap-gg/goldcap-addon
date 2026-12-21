local _, GC = ...

-- GoldCap/Core/HeroView.lua: what HERO's window shows, worked out from the engine's overview
-- (Core/HeroEngine.lua's Overview, through Services/HeroClient_Camelot.lua) and the player's
-- Upgrades list. WoW: Forever only (GoldCap_Camelot.toc); pure: no client call, no frame. The tab
-- (UI/HeroFrame.lua) paints what this answers and writes the list.
--
--   local v = GC.HeroView.Build(ov, { r = result, lines = list lines, bought = { [itemID] = n },
--     level = the character's level, gear = { equipped = fn(slot), stats = fn(link) } })
--
-- ov: the overview, or nil (no job yet, no scan, no stats call). r: the live service's answer, for
-- what the overview does not say (no scan, no stats, no weights, a stale scan, whether the service
-- still weighs, the model and the source). The answer:
--   state     "ready", "loading" (the service still weighs: the plate makes way for its progress),
--             "noScan", "noStats" or "noWeights"
--   figure    { kind = "dps" | "points" | "picks" | "flbis", own }: the unit every gain is shown in.
--             "dps" with the DPS model (melee classes, hunters): what a piece adds to the character's
--             DPS, the model's own (offer.dps); "flbis" Forever Leveling BiS's score; "picks" the
--             stats the player picked, in points of them; "points" otherwise (a caster, a healer, a
--             tank, a cat: their models weigh, they give no figure of a piece; and weights of the
--             player's own, which rank by their sum, not by DPS), the gain on the weights' scale.
--             own: the player set the weights (picked or typed)
--   budget, money, share   the overview's
--   plate     the engine's set: count, cost, left, gain (in the figure), now and after (the
--             character's DPS with the DPS model, whatever the figure, else nil), pct (below 0 where
--             the set costs DPS), picks (with picked stats, up to PLATE_PICKS of them: what each
--             gains over the whole set, { name, change, loss, key, text }), missing (its picks the list
--             lacks and has not bought), held and heldCost (the slots whose piece is on the list,
--             what those pieces cost), nothing (no set, or an empty one), stats (SetStats: what
--             everything worn gives now and with the set on; nil without opts.gear, or while a piece
--             has not answered, and then statsWait: the ids it waits on)
--   progress  while it weighs: done and total compared slots, items in the scan
--   notes     lines to say beside the plate: a stale scan, items the service stopped asking for
--   strip     the slots as the character sheet reads them (STRIP), each { slot, art, group,
--             labelKey, worn, reason, badge = { kind, text }?, dim, row (index in rows)?, tip }
--   rows      { kind = "bag" | "offer" | "skeleton", slot, group, labelKey, worn, art, piece (the
--             piece as the list writes it), offer (an offer, or a bag piece), ticked, star, over,
--             dim, figure, why ("set", "budget", "over", "bag") }: the bag pieces first, then every
--             other slot in the strip's order (STRIP), whatever it holds, the rows neither ticked
--             nor picked dimmed; a skeleton in its slot's place while that slot is weighed
--   stale     the list's lines no row holds: { itemID, left, ver }, left the units still to buy
GC.HeroView = GC.HeroView or {}
local V = GC.HeroView

-- The slots in the strip, as the character sheet reads them: the inventory slot and the name the
-- client's GetInventorySlotInfo knows it by (its empty-slot art). The shirt and the tabard are
-- not shown: nothing is weighed for them.
V.STRIP = {
  { 1, "HeadSlot" }, { 2, "NeckSlot" }, { 3, "ShoulderSlot" }, { 15, "BackSlot" }, { 5, "ChestSlot" },
  { 9, "WristSlot" }, { 10, "HandsSlot" }, { 6, "WaistSlot" }, { 7, "LegsSlot" }, { 8, "FeetSlot" },
  { 11, "Finger0Slot" }, { 12, "Finger1Slot" }, { 13, "Trinket0Slot" }, { 14, "Trinket1Slot" },
  { 16, "MainHandSlot" }, { 17, "SecondaryHandSlot" }, { 18, "RangedSlot" },
}

local function U() return GC.ForeverUpgrades end

-- Whether the player set the weights the answer was weighed by (picked stats, or numbers typed).
local function ownWeights(r)
  return r.source ~= "flbis" and type(r.weights) == "table" and not U().Derived(r.weights)
    and (type(r.model) == "table" or U().Picked(r.weights))
end

-- The unit of every gain (see the header): the DPS model's figure, Forever Leveling BiS's score,
-- points of the stats the player picked, or points on the weights' scale. A player's own weights
-- never read as DPS: a shaman that wanted stamina was shown its best helmet as "-1.2 DPS" (22.12).
function V.FigureKind(r)
  r = type(r) == "table" and r or {}
  if r.source == "flbis" then return "flbis" end
  if U().Picked(r.weights) then return "picks" end
  if U().IsDpsModel(r.model) and not ownWeights(r) then return "dps" end
  return "points"
end

-- A piece's figure: with the DPS model what it adds to the character's DPS (0 where it moves no
-- stat the model counts), else its gain.
function V.FigureOf(kind, piece)
  if type(piece) ~= "table" then return 0 end
  if kind == "dps" then return tonumber(piece.dps) or 0 end
  return tonumber(piece.gain) or 0
end

-- A figure as the window writes it: signed, one decimal, "0.0" for less than 0.05 either way. In
-- points of picked stats a whole one is written whole: it is a count of them.
function V.FigureText(v, kind)
  if kind == "picks" and type(v) == "number" and v ~= 0 and math.abs(v - math.floor(v + 0.5)) < 0.05 then
    return ("%+d"):format(math.floor(v + 0.5))
  end
  return (U().DpsFigure(v))
end

-- The figure with its unit, for the plate and the tooltip.
function V.FigureWords(kind, v)
  local text = V.FigureText(v, kind)
  if kind == "dps" then return GC.L["%s DPS"]:format(text) end
  if kind == "flbis" then return GC.L["%s Forever Leveling BiS score"]:format(text) end
  return GC.L["%s points"]:format(text)
end

-- The figure's unit alone, from the same words without the number (the card's line under it).
function V.FigureUnit(kind)
  local key = kind == "dps" and "%s DPS" or (kind == "flbis" and "%s Forever Leveling BiS score" or "%s points")
  return (GC.L[key]:gsub("%%s", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- The stats a piece's card lists when the player set the weights, in order: { name, value (the change),
-- loss, token, key }: the stats that count, as the engine weighed them; then every other stat the
-- piece changes, read from what is worn (gear: the service's driver), gains before losses, so a pick
-- never hides its price; then what it does to the character's DPS by the model. nil when GoldCap or
-- Forever Leveling BiS set the weights: the card lists the piece's own diffs as it did.
function V.CardStats(row, figure, gear)
  figure = type(figure) == "table" and figure or {}
  local o = type(row) == "table" and row.offer or nil
  if not (figure.own and o) then return nil end
  local out = U().DiffParts(o.diffs)
  local function sum(into, link, sign)
    local stats = link and gear.stats(link)
    if link and type(stats) ~= "table" then return false end
    for key, n in pairs(stats or {}) do
      if type(n) == "number" then into[key] = (into[key] or 0) + sign * n end
    end
    return true
  end
  local all = {}
  if type(gear) == "table" and sum(all, o.itemString or o.link, 1) and sum(all, gear.equipped(row.slot), -1)
      and (not (o.twoHand and row.slot == 16) or sum(all, gear.equipped(17), -1)) then
    for key, n in pairs(all) do
      if n == 0 or (o.diffs or {})[key] then all[key] = nil end
    end
    local others = U().DiffParts(all)
    for _, loss in ipairs({ false, true }) do
      for _, part in ipairs(others) do
        if part.loss == loss then out[#out + 1] = part end
      end
    end
  end
  local _, sign = U().DpsFigure(o.dps)
  if sign ~= 0 then out[#out + 1] = { name = GC.L["Your DPS"], value = o.dps, loss = sign < 0, token = "DPS" } end
  return out
end

-- What the set gains of each stat the player picked, for the plate (stats: SetStats' answer; dps: what
-- the set adds to the character's DPS, or nil): { name, change, loss, key, text }, in the weights'
-- order. nil without the stats, with more of them than the plate has room for, or when none moves:
-- the plate then says the points.
V.PLATE_PICKS = 3
function V.PlatePicks(weights, stats, dps)
  if not (U().Picked(weights) and type(stats) == "table") then return nil end
  local diffs = {}
  for token in pairs(weights) do
    for _, key in ipairs(U().TOKENS[token] or {}) do
      for _, s in ipairs(stats) do
        if s.key == key and s.change ~= 0 then diffs[key] = s.change end
      end
    end
  end
  local out = {}
  for _, part in ipairs(U().DiffParts(diffs)) do
    out[#out + 1] = { name = part.name, change = part.value, loss = part.loss, key = part.key, text = part.text }
  end
  if weights.DPS then
    -- Weapon damage is no sum of the gear's (SetStats): the character's DPS stands for it.
    if type(dps) ~= "number" then return nil end
    out[#out + 1] = { name = GC.L["DPS"], change = dps, loss = dps < 0, text = V.FigureWords("dps", dps) }
  end
  if #out == 0 or #out > V.PLATE_PICKS then return nil end
  return out
end

-- The character's DPS now by the DPS model (its base, each hit's crit counted), or nil.
function V.DpsNow(model)
  if type(model) ~= "table" or model.kind == "role" then return nil end
  local base, crit = tonumber(model.base), tonumber(model.crit)
  if not (base and crit) then return nil end
  return base * (1 + crit)
end

local function coins(copper)
  local Util = GC.Util
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  return Util and Util.CoinText and Util.CoinText(copper) or tostring(copper)
end

-- Why a slot has no offer, in words, for its tooltip (s: the overview's slot), or nil. ctx: the
-- character's level (a level to go), and whether the main hand's pick is a two-hander (mainPick).
function V.ReasonText(s, ctx)
  ctx = type(ctx) == "table" and ctx or {}
  local why = type(s) == "table" and s.reason or nil
  if why == "none" then return GC.L["Nothing on the auction house beats what you wear at your level."] end
  if why == "not_compared" then return GC.L["GoldCap does not weigh trinket, shirt and tabard effects."] end
  if why == "loading" then return GC.L["Still weighing this slot."] end
  if why == "in_bags" then return GC.L["Already yours: equip it, it costs nothing."] end
  if why == "over_budget" then
    return GC.L["Every upgrade here costs more than your budget: the cheapest is %s."]:format(coins(s.cheapest))
  end
  if why == "two_hand" then
    return ctx.mainPick and GC.L["Your main hand's pick is a two-hander."]
      or GC.L["You wear a two-hander, so the off hand stays empty."]
  end
  if why == "needs_level" then
    local level = tonumber(s.level) or 0
    local to = level - (tonumber(ctx.level) or level)
    if to == 1 then return GC.L["Better ones need level %d: one level to go."]:format(level) end
    return GC.L["Better ones need level %d: %d levels to go."]:format(level, math.max(to, 0))
  end
  return nil
end

-- Why a row's piece is there, for the compare tooltip.
function V.WhyText(row)
  local why = type(row) == "table" and row.why or nil
  if why == "bag" then return GC.L["Already yours: equip it, it costs nothing."] end
  if why == "set" then return GC.L["In the best set for your gold."] end
  -- A piece for a level ahead, however strong: why GoldCap's set left it out (owner, 06.12).
  local o = type(row) == "table" and type(row.offer) == "table" and row.offer or nil
  if why ~= "chosen" and o and tonumber(o.later) then
    return GC.L["For later: the set buys only what you can wear at your level."]
  end
  if why == "over" then return GC.L["Costs more than your budget."] end
  if why == "chosen" then return GC.L["Your choice for this slot."] end
  if why == "alt" then return GC.L["Another choice for this slot."] end
  return GC.L["Fits your budget, but the set spends it on stronger buys."]
end

-- An offer as the list writes it (Core/ForeverUpgrades.lua's ListAdd, ListRemove, LineCap): the
-- lot's price as its unit.
function V.Piece(offer)
  if type(offer) ~= "table" then return nil end
  return { itemID = offer.itemID, itemString = offer.itemString, link = offer.link, version = offer.version,
    unit = tonumber(offer.price) or 0, twoHand = offer.twoHand }
end

-- Whether the answer is still being weighed: mid-job, or items left to read while the service
-- weighs or will ask the client again in a moment.
function V.Weighing(r, ov)
  r = type(r) == "table" and r or {}
  if r.partial then return true end
  local loading = tonumber(ov and ov.loading or r.loading) or 0
  return loading > 0 and (r.working or r.polling) and true or false
end

local function stateOf(ov, r)
  if r.noScan or (ov and ov.noScan) then return "noScan" end
  if r.noStats then return "noStats" end
  if r.noWeights or (ov and ov.noWeights) then return "noWeights" end
  if not ov or V.Weighing(r, ov) then return "loading" end
  return "ready"
end

-- A candidate of the engine's answer (Core/HeroEngine.lua's publish: the lot's price as `unit`) as
-- an offer the window draws (the lot's price as `price`), and why it is there: in the set, over
-- the budget, or another choice. `later`: the level it asks for, when that is above the
-- character's (a piece a level or two ahead; the set never takes one).
function V.ChoiceOffer(c, budget)
  if type(c) ~= "table" or not c.itemString then return nil end
  local price = tonumber(c.unit) or 0
  return { itemID = c.itemID, itemString = c.itemString, link = c.link, version = c.version, price = price,
    twoHand = c.twoHand, gain = c.gain, diffs = c.diffs, dps = c.dps, later = tonumber(c.later),
    why = c.inSet and "set" or (budget ~= nil and price > budget) and "over" or "alt" }
end

-- A slot's choices, as the old window's panel listed them: the slot's own offer, the set's pick,
-- its strongest piece, then the engine's other choices beside it, strongest first (ties to the
-- lower price, then the item string); each item string once.
local function choicesOf(row, s, pick, budget)
  local out, seen, rest = {}, {}, {}
  local function add(o)
    if o and o.itemString and not seen[o.itemString] then
      seen[o.itemString] = true
      out[#out + 1] = o
    end
  end
  if row.kind == "offer" then add(row.offer) end
  if type(s) ~= "table" then return out end
  add(V.ChoiceOffer(pick, budget))
  add(V.ChoiceOffer(s.best, budget))
  for _, c in ipairs(s.alts or {}) do
    if c.itemString and not seen[c.itemString] then rest[#rest + 1] = c end
  end
  table.sort(rest, function(a, b)
    if (a.gain or 0) ~= (b.gain or 0) then return (a.gain or 0) > (b.gain or 0) end
    if (a.unit or 0) ~= (b.unit or 0) then return (a.unit or 0) < (b.unit or 0) end
    return a.itemString < b.itemString
  end)
  for _, c in ipairs(rest) do add(V.ChoiceOffer(c, budget)) end
  return out
end

-- What everything the character wears gives, now and with the set on: each stat HERO knows, weighed
-- or not (a rogue's lost spirit is said too), in the stat weights' order: { token, key, name (the
-- client's), now, after, change, loss }. gear: the service's driver (equipped, stats). on: the set's
-- offers by inventory slot; a two-hander takes both hands. The gear's own numbers, never the
-- character sheet's: talents and buffs that scale a stat would make "after" a guess. Weapon damage
-- per second is left out: hands and a bow do not add up (the plate says the character's DPS). The
-- slots are the strip's: a shirt and a tabard give nothing. nil and the ids it waits on while a
-- piece has not answered: a total short of a piece would be a wrong one.
function V.SetStats(gear, on)
  local now, after, waits = {}, {}, {}
  local function add(sum, link)
    local stats = gear.stats(link)
    if type(stats) ~= "table" then
      local id = tonumber(link:match("item:(%d+)"))
      if id then waits[id] = true end
      return
    end
    for key, n in pairs(stats) do
      if type(n) == "number" then sum[key] = (sum[key] or 0) + n end
    end
  end
  local twoHand = on[16] ~= nil and on[16].twoHand == true
  for _, e in ipairs(V.STRIP) do
    local slot = e[1]
    local worn = gear.equipped(slot)
    if worn then add(now, worn) end
    if not (twoHand and slot == 17) then
      local link = on[slot] and on[slot].itemString or worn
      if link then add(after, link) end
    end
  end
  if next(waits) ~= nil then return nil, waits end
  local any = {}
  for _, sum in ipairs({ now, after }) do
    for key, n in pairs(sum) do
      if n ~= 0 then any[key] = n end
    end
  end
  local out = {}
  for _, part in ipairs(U().DiffParts(any)) do
    if part.token ~= "DPS" then
      local was, is = now[part.key] or 0, after[part.key] or 0
      out[#out + 1] = { token = part.token, key = part.key, name = part.name, now = was, after = is, change = is - was,
        loss = is < was, percent = part.percent }
    end
  end
  return out
end

function V.Build(ov, opts)
  opts = type(opts) == "table" and opts or {}
  local r = type(opts.r) == "table" and opts.r or {}
  local lines, bought = type(opts.lines) == "table" and opts.lines or {}, opts.bought or {}
  local kind = V.FigureKind(r)
  local v = { state = stateOf(ov, r), figure = { kind = kind }, rows = {}, strip = {}, stale = {}, notes = {},
    slotRows = {}, bySlot = {} }
  v.figure.own = ownWeights(r) or nil
  local Up = U()
  local weighing = v.state == "loading"
  ov = type(ov) == "table" and ov or { slots = {} }
  v.budget, v.money, v.share = ov.budget, ov.money, ov.share
  if r.stale then v.notes[#v.notes + 1] = GC.L["Scan again to read each version's own stats."] end
  local loading = tonumber(ov.loading or r.loading) or 0
  if loading > 0 and not weighing then
    v.notes[#v.notes + 1] = GC.L["Items still loading: %d. Open this again in a moment."]:format(loading)
  end

  -- Each slot of the overview by its inventory slot; the main hand's offer for the off hand's word.
  local bySlot, mainOffer = {}, nil
  for _, s in ipairs(ov.slots or {}) do
    if s.slot then bySlot[s.slot] = s end
    if s.group == "MAINHAND" then mainOffer = s.offer end
  end
  local ctx = { level = tonumber(opts.level), mainPick = mainOffer ~= nil and mainOffer.twoHand == true }

  -- The rows, before their order: a bag piece, an offer, an offer over the budget.
  local offers, rowFor = {}, {}
  for i, e in ipairs(V.STRIP) do
    local s = bySlot[e[1]]
    if s and s.group then
      local row = { slot = e[1], art = e[2], group = s.group, labelKey = s.labelKey, worn = s.worn, order = i }
      if s.reason == "in_bags" and s.bag then
        row.kind, row.offer, row.why = "bag", s.bag, "bag"
        row.figure = V.FigureOf(kind, s.bag)
      elseif s.offer or (s.reason == "over_budget" and s.dearer) then
        local o = s.offer or s.dearer
        row.kind, row.offer, row.why = "offer", o, s.offer and o.why or "over"
        row.piece = V.Piece(o)
        row.star = row.why == "set"
        row.over = v.budget ~= nil and (tonumber(o.price) or 0) > v.budget
        row.figure = V.FigureOf(kind, o)
        offers[#offers + 1] = row
      elseif weighing and s.reason == "loading" then
        row.kind = "skeleton"
      end
      rowFor[i] = row.kind and row or nil
    end
  end

  -- Each slot's choices (the engine's answer, by group). GoldCap's pick for a slot (setPick) stays
  -- its pick whatever the slot shows: the plate and Add count it.
  local resultBy = {}
  for _, s in ipairs(r.slots or {}) do
    if s.group then resultBy[s.group] = s end
  end
  local picks = type(r.set) == "table" and type(r.set.picks) == "table" and r.set.picks or {}
  for i = 1, #V.STRIP do
    local row = rowFor[i]
    if row and (row.kind == "offer" or row.kind == "bag") then
      row.choices = choicesOf(row, resultBy[row.group], picks[row.group], v.budget)
      if row.star then row.setPick = { piece = row.piece, figure = row.figure, itemString = row.offer.itemString } end
    end
  end

  -- What the list still buys of each item, handed to the rows that hold it, one unit a row (a ring
  -- listed once is on one finger). A list line says no slot, so: first the slot the player picked
  -- the piece for (opts.chosen, by slot: its radio or its box), then each slot's own piece, the
  -- set's picks first, then in the strip's order any other of a slot's choices the list holds.
  local open = {}
  for _, line in ipairs(lines) do
    local id = tonumber(line.i)
    if id then open[id] = math.max(0, (tonumber(line.q) or 0) - (tonumber(bought[id]) or 0)) end
  end
  local function take(row, o)
    local piece = V.Piece(o)
    if (open[o.itemID] or 0) <= 0 or Up.ListState(lines, bought, piece) ~= "listed" then return false end
    open[o.itemID] = open[o.itemID] - 1
    if o.itemString == row.offer.itemString then
      row.ticked = true
    else
      row.offer, row.piece, row.ticked, row.star, row.why = o, piece, true, false, "chosen"
      row.yours = true
      row.over = v.budget ~= nil and (tonumber(o.price) or 0) > v.budget
      row.figure = V.FigureOf(kind, o)
    end
    return true
  end
  local chosen = type(opts.chosen) == "table" and opts.chosen or {}
  for _, row in ipairs(offers) do
    local want = chosen[row.slot]
    if want then
      for _, o in ipairs(row.choices) do
        if o.itemString == want then take(row, o); break end
      end
    end
  end
  local claim = {}
  for _, row in ipairs(offers) do claim[#claim + 1] = row end
  table.sort(claim, function(a, b)
    if (a.star and 1 or 0) ~= (b.star and 1 or 0) then return a.star == true end
    return a.order < b.order
  end)
  for _, row in ipairs(claim) do
    if not row.ticked then take(row, row.offer) end
  end
  for _, row in ipairs(offers) do
    if not row.ticked then
      for _, o in ipairs(row.choices) do
        if o.itemString ~= row.offer.itemString and take(row, o) then break end
      end
    end
  end
  -- How many other choices each row's slot has, beside the piece the row shows: its opener's count.
  -- A bag piece's slot opens none: the bags already hold what beats them.
  for i = 1, #V.STRIP do
    local row = rowFor[i]
    if row and row.kind == "offer" and row.choices then
      local n = 0
      for _, o in ipairs(row.choices) do
        if not (row.offer and o.itemString == row.offer.itemString) then n = n + 1 end
      end
      row.others = n
    end
  end
  for _, line in ipairs(lines) do
    local id = tonumber(line.i)
    if id and (open[id] or 0) > 0 then
      v.stale[#v.stale + 1] = { itemID = id, left = open[id], ver = line.ver }
    end
  end

  -- The order, the same whatever the answer: the bag pieces first, then every other slot in the
  -- strip's order, a slot still weighed as a skeleton in its own place. What is picked shows on the
  -- row (its tick, GoldCap's star, the rest dimmed), never as a move: rows sorted by value swapped
  -- places under the cursor as each answer came in (owner, 06.12).
  local bags, slots = {}, {}
  for i = 1, #V.STRIP do
    local row = rowFor[i]
    if row then
      if row.kind == "bag" then
        bags[#bags + 1] = row
      else
        if row.kind ~= "skeleton" and not row.ticked and not row.star then row.dim = true end
        slots[#slots + 1] = row
      end
    end
  end
  -- An opened slot (opts.open, a row with other choices): its group in the row's place. A head that
  -- is the slot and what is worn there, never a piece to pick; then every piece of the slot as an
  -- equal option, GoldCap's pick first (its star and chip), the rest by what they add (ties to the
  -- lower price, then the item string), the one the list holds for the slot filled; then the
  -- group's foot. The rest of the list fades while it is open.
  local function group(row)
    local first = #v.rows + 1
    v.rows[#v.rows + 1] = { kind = "head", slot = row.slot, group = row.group, labelKey = row.labelKey, worn = row.worn,
      art = row.art, others = row.others, inGroup = true }
    local pick = row.setPick and row.setPick.itemString
    local opts2 = {}
    for _, o in ipairs(row.choices) do
      opts2[#opts2 + 1] = { o = o, figure = V.FigureOf(kind, o), pick = o.itemString == pick }
    end
    table.sort(opts2, function(a, b)
      if a.pick ~= b.pick then return a.pick end
      if a.figure ~= b.figure then return a.figure > b.figure end
      local pa, pb = tonumber(a.o.price) or 0, tonumber(b.o.price) or 0
      if pa ~= pb then return pa < pb end
      return a.o.itemString < b.o.itemString
    end)
    for _, e in ipairs(opts2) do
      local o = e.o
      local held = row.ticked == true and row.offer.itemString == o.itemString
      v.rows[#v.rows + 1] = { kind = "option", slot = row.slot, group = row.group, labelKey = row.labelKey,
        worn = row.worn, art = row.art, offer = o, piece = V.Piece(o), star = e.pick, ticked = held, inGroup = true,
        why = e.pick and "set" or (held and "chosen") or (o.why == "set" and "alt") or o.why,
        over = v.budget ~= nil and (tonumber(o.price) or 0) > v.budget, figure = e.figure }
    end
    v.rows[#v.rows + 1] = { kind = "done", slot = row.slot, group = row.group, labelKey = row.labelKey, inGroup = true }
    v.open = { slot = row.slot, first = first, last = #v.rows }
    return first
  end
  local rowAt = {}
  for _, part in ipairs({ bags, slots }) do
    for _, row in ipairs(part) do
      if opts.open ~= nil and opts.open == row.slot and row.kind == "offer" and (row.others or 0) > 0 then
        rowAt[row.slot] = group(row)
      else
        v.rows[#v.rows + 1] = row
        rowAt[row.slot] = #v.rows
      end
      if row.kind ~= "skeleton" then
        v.slotRows[#v.slotRows + 1] = row
        v.bySlot[row.slot] = row
      end
      row.order = nil
    end
  end
  if v.open then
    for _, row in ipairs(v.rows) do
      if not row.inGroup then row.faded = true end
    end
  end

  -- The strip.
  for _, e in ipairs(V.STRIP) do
    local s = bySlot[e[1]] or { slot = e[1], reason = "loading" }
    local cell = { slot = e[1], art = e[2], group = s.group, labelKey = s.labelKey, worn = s.worn, reason = s.reason,
      row = rowAt[e[1]] }
    local row = v.bySlot[e[1]]
    if row and row.kind == "offer" and row.ticked then
      cell.badge = { kind = "on", text = V.FigureText(row.figure, kind) }
    elseif row and row.kind == "offer" and row.why ~= "over" then
      cell.badge = { kind = "off", text = V.FigureText(row.figure, kind) }
    elseif s.reason == "in_bags" then
      cell.badge = { kind = "bags", text = GC.L["bags"] }
    elseif s.reason == "needs_level" then
      cell.badge = { kind = "level", text = GC.L["lvl %d"]:format(tonumber(s.level) or 0) }
    elseif s.reason == "loading" then
      cell.badge = { kind = "loading", text = "\226\128\166" } -- U+2026, every face has it
    end
    cell.dim = s.reason == "not_compared" or (weighing and s.reason == "loading" and s.group ~= nil)
    cell.tip = V.ReasonText(s, ctx)
    v.strip[#v.strip + 1] = cell
  end

  -- The plate: the set as the list makes it now, each slot once wherever it is drawn: the piece the
  -- list holds for the slot (GoldCap's pick or the player's own), else GoldCap's pick. Its count, gain
  -- and cost add up those pieces, the rows the player sees (owner, 06.12: it summed GoldCap's picks,
  -- "13 upgrades for 35g", while the list held his own pieces for 10g). `yours`: a slot holds a
  -- piece that is not GoldCap's pick, so the set is no longer GoldCap's. A slot the list holds any
  -- piece for is done; Add counts GoldCap's picks for the rest.
  local set = ov.set
  local plate = { count = 0, cost = 0, left = 0, gain = 0, missing = 0, held = 0, heldCost = 0 }
  local on, dps = {}, 0
  for _, row in ipairs(v.slotRows) do
    if row.ticked then
      plate.held = plate.held + 1
      plate.heldCost = plate.heldCost + (tonumber(row.offer.price) or 0)
    end
    local p = row.setPick
    if row.kind == "offer" and (row.ticked or p) then
      on[row.slot] = row.offer
      plate.count = plate.count + 1
      plate.gain = plate.gain + (row.figure or 0)
      dps = dps + (tonumber(row.offer.dps) or 0)
      plate.cost = plate.cost + (tonumber(row.offer.price) or 0)
      if not (p and row.offer.itemString == p.itemString) then plate.yours = true end
    end
    if p and not row.ticked and Up.ListState(lines, bought, p.piece) ~= "bought" then plate.missing = plate.missing + 1 end
  end
  if set then
    plate.left = (tonumber(v.budget) or (tonumber(set.cost) or 0) + (tonumber(set.left) or 0)) - plate.cost
  end
  plate.nothing = not set or plate.count == 0
  if opts.gear and not plate.nothing then plate.stats, plate.statsWait = V.SetStats(opts.gear, on) end
  if r.source ~= "flbis" and Up.IsDpsModel(r.model) then
    plate.now = V.DpsNow(r.model)
    if plate.now then
      plate.after = plate.now + dps
      plate.pct = plate.now > 0 and math.floor(100 * dps / plate.now + 0.5) or nil
    end
  end
  if kind == "picks" and not plate.nothing then
    plate.picks = V.PlatePicks(r.weights, plate.stats, plate.now and dps or nil)
  end
  v.plate = plate

  -- While it weighs: the compared slots weighed out of all of them, and the scan's size.
  local done, total = 0, 0
  for _, s in ipairs(ov.slots or {}) do
    if s.group then
      total = total + 1
      if s.reason ~= "loading" then done = done + 1 end
    end
  end
  if total == 0 then total = #(Up.GROUPS or {}) end
  v.progress = { done = done, total = total, items = ov.items }

  -- Each piece's quality and what is worn's, as their links say (GC.Util.LinkQuality): the window
  -- colours a name by it before it asks the client's cache, which WoW: Forever empties all the time.
  local linkQuality = GC.Util.LinkQuality
  for _, list in ipairs({ v.rows, v.slotRows }) do
    for _, row in ipairs(list) do
      if row.offer then row.quality = linkQuality(row.offer.link) end
      if row.worn then row.wornQuality = linkQuality(row.worn) end
    end
  end
  return v
end

-- The spec as the header names it (spec: Core/HeroSpec.lua's Resolve answer): the client's name for
-- its tree and, unless `short`, the points in each tree as the talent frame counts them ("Combat
-- (0 / 12 / 0)"). nil without a spec.
function V.SpecLine(spec, short)
  if type(spec) ~= "table" then return nil end
  local name = spec.name or U().SpecName(spec.spec) or ""
  local per = spec.points
  if short or not spec.answered or type(per) ~= "table" or #per == 0 then return name end
  local parts = {}
  for i, n in ipairs(per) do parts[i] = tostring(n) end
  return ("%s (%s)"):format(name, table.concat(parts, " / "))
end

-- The class's three talent trees for the weights panel, in the talent frame's order: each
-- { name, spent (its talent points), icon (the client's, or nil), on (the tree the spec is) }. Empty without a spec or
-- for a class with no trees.
function V.Trees(spec, class)
  local S = GC.HeroSpec
  local trees = S and class and S.TREES[class] or nil
  if type(spec) ~= "table" or not trees then return {} end
  local out = {}
  for i, t in ipairs(trees) do
    out[i] = { name = (spec.names and spec.names[i]) or U().SpecName(t.spec) or "",
      spent = spec.points and tonumber(spec.points[i]) or 0, icon = spec.icons and spec.icons[i] or nil,
      on = spec.at == i }
  end
  return out
end

-- A list line no row holds, as ListRemove takes it: its own version, so every unit of it comes off.
function V.LinePiece(stale)
  return { itemID = stale.itemID, version = stale.ver }
end

-- Where the hover's tooltips stand (UI/HeroFrame.lua measures, this decides), in screen pixels:
-- g = { screen (its width), left and right (the window's edges), main (the left edge of the
-- list's piece column: the name, then the gain and the price right of it), top and bottom (the
-- hovered row's or slot's), widths and heights (the tooltips, nearest the window first: the card
-- alone, or the piece and what is worn), gap }. The rule, the first that holds:
--   "right"       side by side right of the window, when the screen has room for all of them;
--   "left"        side by side left of it, when that side has the room;
--   "stackRight", "stackLeft": one under the other on the side with more room, when it holds the
--                 widest of them;
--   "over"        no side holds even one: over the window from its left, its right edge at the
--                 piece column's left edge, so it covers the rail, the boxes and the slot column
--                 and never the names, the gains or the prices; under the hovered row when the
--                 screen has room below it, else over it, never on the row itself.
-- The tops are level with the row's top, except "over". Answers the mode and, for "over", the top.
function V.Place(g)
  local widths, heights, gap = g.widths or {}, g.heights or {}, g.gap or 0
  local sum, widest, tall = 0, 0, 0
  for i, w in ipairs(widths) do
    sum = sum + w + (i > 1 and 0 or gap)
    widest = math.max(widest, w)
    tall = tall + (heights[i] or 0)
  end
  local right, left = g.screen - g.right, g.left
  if right >= sum then return "right" end
  if left >= sum then return "left" end
  local roomy = right >= left and "stackRight" or "stackLeft"
  if math.max(right, left) >= widest + gap then return roomy end
  local below = g.bottom - gap
  if below - tall >= 0 then return "over", below end
  return "over", g.top + gap + tall
end
