local _, GC = ...

-- GoldCap/Core/HeroView.lua: what HERO's window shows, worked out from the engine's overview
-- (Core/HeroEngine.lua's Overview, through Services/HeroClient_Camelot.lua) and the player's
-- Upgrades list. WoW: Forever only (GoldCap_Camelot.toc); pure: no client call, no frame. The tab
-- (UI/HeroFrame.lua) paints what this answers and writes the list.
--
--   local v = GC.HeroView.Build(ov, { r = result, lines = list lines, bought = { [itemID] = n },
--     level = the character's level })
--
-- ov: the overview, or nil (no job yet, no scan, no stats call). r: the live service's answer, for
-- what the overview does not say (no scan, no stats, no weights, a stale scan, whether the service
-- still weighs, the model and the source). The answer:
--   state     "ready", "loading" (the service still weighs: the plate makes way for its progress),
--             "noScan", "noStats" or "noWeights"
--   figure    { kind = "dps" | "points" | "flbis" }: the unit every gain is shown in. "dps" with the
--             DPS model (melee classes, hunters): what a piece adds to the character's DPS, the
--             model's own (offer.dps); "flbis" Forever Leveling BiS's score; "points" otherwise
--             (a caster, a healer, a tank, a cat: their models weigh, they give no figure of a
--             piece), the gain on the weights' scale
--   budget, money, share   the overview's
--   plate     the engine's set: count, cost, left, gain (in the figure), now and after (the
--             character's DPS with the DPS model, else nil), pct, missing (its picks the list
--             lacks and has not bought), nothing (no set, or an empty one)
--   progress  while it weighs: done and total compared slots, items in the scan
--   notes     lines to say beside the plate: a stale scan, items the service stopped asking for
--   strip     the slots as the character sheet reads them (STRIP), each { slot, art, group,
--             labelKey, worn, reason, badge = { kind, text }?, dim, row (index in rows)?, tip }
--   rows      { kind = "bag" | "offer" | "skeleton", slot, group, labelKey, worn, art, piece (the
--             piece as the list writes it), offer (an offer, or a bag piece), ticked, star, over,
--             dim, figure, why ("set", "budget", "over", "bag") }: the bag pieces first, then the
--             rows ticked, then the set's other picks, then the rest (dimmed), each part by gain
--             per gold; skeletons for the slots still weighed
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

-- The unit of every gain (see the header): the DPS model's figure, Forever Leveling BiS's score, or
-- points on the weights' scale.
function V.FigureKind(r)
  r = type(r) == "table" and r or {}
  if r.source == "flbis" then return "flbis" end
  local m = r.model
  if type(m) == "table" and m.kind ~= "role" and type(m.base) == "number" and type(m.crit) == "number" then
    return "dps"
  end
  return "points"
end

-- A piece's figure: with the DPS model what it adds to the character's DPS (0 where it moves no
-- stat the model counts), else its gain.
function V.FigureOf(kind, piece)
  if type(piece) ~= "table" then return 0 end
  if kind == "dps" then return tonumber(piece.dps) or 0 end
  return tonumber(piece.gain) or 0
end

-- A figure as the window writes it: signed, one decimal, "0.0" for less than 0.05 either way.
function V.FigureText(v)
  return (U().DpsFigure(v))
end

-- The figure with its unit, for the plate and the tooltip.
function V.FigureWords(kind, v)
  local text = V.FigureText(v)
  if kind == "dps" then return GC.L["%s DPS"]:format(text) end
  if kind == "flbis" then return GC.L["%s Forever Leveling BiS score"]:format(text) end
  return GC.L["%s points"]:format(text)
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
  if why == "over" then return GC.L["Costs more than your budget."] end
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

local function perGold(o)
  local v = type(o) == "table" and tonumber(o.perGold) or nil
  return v or math.huge
end

-- The rows in order: by gain per gold, highest first, then by slot.
local function byPerGold(a, b)
  local pa, pb = perGold(a.offer), perGold(b.offer)
  if pa ~= pb then return pa > pb end
  return a.order < b.order
end

local function stateOf(ov, r)
  if r.noScan or (ov and ov.noScan) then return "noScan" end
  if r.noStats then return "noStats" end
  if r.noWeights or (ov and ov.noWeights) then return "noWeights" end
  if not ov or V.Weighing(r, ov) then return "loading" end
  return "ready"
end

function V.Build(ov, opts)
  opts = type(opts) == "table" and opts or {}
  local r = type(opts.r) == "table" and opts.r or {}
  local lines, bought = type(opts.lines) == "table" and opts.lines or {}, opts.bought or {}
  local kind = V.FigureKind(r)
  local v = { state = stateOf(ov, r), figure = { kind = kind }, rows = {}, strip = {}, stale = {}, notes = {} }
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

  -- What the list still buys of each item, handed to the rows that hold it: the set's picks first,
  -- then the others in the strip's order, one unit a row (a ring listed once is on one finger).
  local open = {}
  for _, line in ipairs(lines) do
    local id = tonumber(line.i)
    if id then open[id] = math.max(0, (tonumber(line.q) or 0) - (tonumber(bought[id]) or 0)) end
  end
  local claim = {}
  for _, row in ipairs(offers) do claim[#claim + 1] = row end
  table.sort(claim, function(a, b)
    if (a.star and 1 or 0) ~= (b.star and 1 or 0) then return a.star == true end
    return a.order < b.order
  end)
  for _, row in ipairs(claim) do
    local id = row.piece.itemID
    if (open[id] or 0) > 0 and Up.ListState(lines, bought, row.piece) == "listed" then
      row.ticked, open[id] = true, open[id] - 1
    end
  end
  for _, line in ipairs(lines) do
    local id = tonumber(line.i)
    if id and (open[id] or 0) > 0 then
      v.stale[#v.stale + 1] = { itemID = id, left = open[id], ver = line.ver }
    end
  end

  -- The order: bags, ticked, the set's other picks, the rest dimmed; then the skeletons.
  local bags, ticked, picks, rest, skeletons = {}, {}, {}, {}, {}
  for i = 1, #V.STRIP do
    local row = rowFor[i]
    if row then
      if row.kind == "bag" then bags[#bags + 1] = row
      elseif row.kind == "skeleton" then skeletons[#skeletons + 1] = row
      elseif row.ticked then ticked[#ticked + 1] = row
      elseif row.star then picks[#picks + 1] = row
      else
        row.dim = true
        rest[#rest + 1] = row
      end
    end
  end
  for _, part in ipairs({ ticked, picks, rest }) do table.sort(part, byPerGold) end
  local rowAt = {}
  for _, part in ipairs({ bags, ticked, picks, rest, skeletons }) do
    for _, row in ipairs(part) do
      v.rows[#v.rows + 1] = row
      rowAt[row.slot] = #v.rows
      row.order = nil
    end
  end

  -- The strip.
  for _, e in ipairs(V.STRIP) do
    local s = bySlot[e[1]] or { slot = e[1], reason = "loading" }
    local cell = { slot = e[1], art = e[2], group = s.group, labelKey = s.labelKey, worn = s.worn, reason = s.reason,
      row = rowAt[e[1]] }
    local row = cell.row and v.rows[cell.row] or nil
    if row and row.kind == "offer" and row.ticked then
      cell.badge = { kind = "on", text = V.FigureText(row.figure) }
    elseif row and row.kind == "offer" and row.why ~= "over" then
      cell.badge = { kind = "off", text = V.FigureText(row.figure) }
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

  -- The plate: the engine's set, its gain in the figure, and the picks the list still lacks.
  local set = ov.set
  local plate = { count = 0, cost = 0, left = 0, gain = 0, missing = 0 }
  for _, row in ipairs(v.rows) do
    if row.star then
      plate.count = plate.count + 1
      plate.gain = plate.gain + row.figure
      if not row.ticked and Up.ListState(lines, bought, row.piece) ~= "bought" then plate.missing = plate.missing + 1 end
    end
  end
  if set then plate.cost, plate.left = tonumber(set.cost) or 0, tonumber(set.left) or 0 end
  plate.nothing = not set or plate.count == 0
  if kind == "dps" then
    plate.now = V.DpsNow(r.model)
    if plate.now then
      plate.after = plate.now + plate.gain
      plate.pct = plate.now > 0 and math.floor(100 * plate.gain / plate.now + 0.5) or nil
    end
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
