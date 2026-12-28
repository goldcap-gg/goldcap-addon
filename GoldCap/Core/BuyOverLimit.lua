local _, GC = ...

-- The Deals buy window's "Buy anyway": a buy the player chooses to make past their own limits, the
-- price limit a row is measured against ("your limit": a WoW: Forever ceiling, or a YOUR PRICE cap)
-- and their "Max wallet per buy %". Never past the gold the character holds, and never on its own:
-- only the player's "+" or a number typed into the amount takes a buy past a limit
-- (UI/SniperFrame.lua), and the window warns while it is past one. The decisions themselves come
-- from the engines that make every other (GC.SniperDecision, GC.Caps); this file says what is past
-- the limits and in what words, and holds the two-click rule of a single lot.
GC.BuyOverLimit = {}
local BOL = GC.BuyOverLimit

local function positive(n) return type(n) == "number" and n > 0 end

-- A whole percent: rounded up for what a buy spends (a share just past the limit never reads as
-- the limit), to the nearest for the limit itself.
local function percent(part, whole, up)
  local pct = part * 100 / whole
  return ("%d%%"):format(up and math.ceil(pct - 1e-9) or math.floor(pct + 0.5))
end

-- The dearest unit a buy of `quantity` takes from `levels`, cheapest first; nil when the book
-- cannot fill it.
function BOL.Dearest(levels, quantity)
  if type(levels) ~= "table" or not positive(quantity) then return nil end
  local sorted = {}
  for _, level in ipairs(levels) do
    if positive(level.unitPrice) and positive(level.quantity) then sorted[#sorted + 1] = level end
  end
  table.sort(sorted, function(a, b) return a.unitPrice < b.unitPrice end)
  local left = quantity
  for _, level in ipairs(sorted) do
    left = left - level.quantity
    if left <= 0 then return level.unitPrice end
  end
  return nil
end

-- The price of the next listing a buy of `quantity` leaves on `levels`, cheapest first: the first
-- level with units left after it. nil when the buy takes the whole book.
function BOL.After(levels, quantity)
  if type(levels) ~= "table" or not positive(quantity) then return nil end
  local sorted = {}
  for _, level in ipairs(levels) do
    if positive(level.unitPrice) and positive(level.quantity) then sorted[#sorted + 1] = level end
  end
  table.sort(sorted, function(a, b) return a.unitPrice < b.unitPrice end)
  local left = quantity
  for _, level in ipairs(sorted) do
    if left < level.quantity then return level.unitPrice end
    left = left - level.quantity
  end
  return nil
end

-- The most units "+" and a typed amount may reach: every unit listed, cheapest first, that `gold`
-- pays for (GC.Caps.DecideCommodity with no price and no per-buy limit). 0 for none.
function BOL.Top(levels, gold)
  if type(levels) ~= "table" or not positive(gold) then return 0 end
  local all = GC.Caps.DecideCommodity({ c = math.huge, l = 0 }, levels, { maxQuantity = math.huge, budget = gold })
  return all and all.quantity or 0
end

-- A YOUR PRICE row's buy of exactly `quantity` units past the player's price and per-buy limits,
-- out of `gold`: GC.Caps.DecideCommodity with the price lifted. With `quotedTotal`, the server's
-- quote for them, which may cost no more than those units do on the book. nil when the book cannot
-- fill it or the quote costs more.
function BOL.CapPast(cap, levels, quantity, gold, quotedTotal)
  if type(cap) ~= "table" or type(levels) ~= "table" or not positive(quantity) or not positive(gold) then return nil end
  local lifted = { c = math.huge, l = 0, price = cap.price or cap.c, followed = cap.followed }
  local plan = GC.Caps.DecideCommodity(lifted, levels, { maxQuantity = quantity, budget = gold }, quantity)
  if not plan then return nil end
  if quotedTotal ~= nil then
    if not positive(quotedTotal) or quotedTotal > plan.entryTotal then return nil end
    plan.entryTotal = quotedTotal
    plan.entryUnitDisplay = math.floor(quotedTotal / quantity)
  end
  return plan
end

-- A market row (GC.SniperDecision.Evaluate) past the wallet share alone: `plain` is the decision at
-- the player's share, `lifted` the same with the gold the character holds as the budget. The lifted
-- one when only the share refused, else nil.
function BOL.PastWallet(plain, lifted)
  if type(plain) ~= "table" or type(lifted) ~= "table" or plain.buyable then return nil end
  if not (lifted.buyable and lifted.status == "SAFE") then return nil end
  return lifted
end

-- A buy the Check refused for the wallet share alone (`needsGold`), which the character's own gold
-- pays for: the window lets the player raise the amount past the share.
function BOL.Raisable(decision, gold)
  return type(decision) == "table" and not decision.buyable and positive(decision.needsGold)
    and positive(decision.entryTotal) and positive(gold) and decision.entryTotal <= gold
end

-- Marks `decision`, a buy of `f.quantity` decided past the limits, with what the window warns about,
-- and answers it; nil when nothing is past them. `f`: { quantity, under (the units the limits
-- allow), levels, gold, budget (what the per-buy limits let one buy spend), share, cap (the
-- player's "Max gold per buy", when set), ahValue, lot }.
function BOL.Mark(decision, f)
  if type(decision) ~= "table" or type(f) ~= "table" or not positive(f.quantity)
      or not positive(decision.entryTotal) then
    return nil
  end
  local units = math.max(0, f.quantity - (f.under or 0))
  local walletPast = type(f.budget) == "number" and decision.entryTotal > f.budget
  if units == 0 and not walletPast then return nil end
  local cost = decision.entryTotal + (decision.deposit or 0)
  local profit
  if positive(f.ahValue) then
    profit = GC.DealCard.AtPrice(f.quantity, cost, f.ahValue)
  end
  -- The listing the buy leaves first in line, and what the units make posted a copper under it: a
  -- buy past "your limit" is often made to clear the cheap lots before a repost (dustin, Discord
  -- 30.11; owner 01.12). Said beside the AH value, which stays the figure the window counts on, and
  -- only where there is one: a buy for a vendor is not reposted.
  local after = positive(f.ahValue) and BOL.After(f.levels, f.quantity) or nil
  local afterProfit = after and after > 1 and GC.DealCard.AtPrice(f.quantity, cost, after - 1) or nil
  decision.over = {
    quantity = f.quantity, units = units, dearest = units > 0 and BOL.Dearest(f.levels, f.quantity) or nil,
    spend = decision.entryTotal, gold = f.gold, walletPast = walletPast, share = f.share,
    cap = positive(f.cap) and f.cap or nil,
    ahValue = f.ahValue, profit = profit, lot = f.lot or nil,
    after = afterProfit and after or nil, afterProfit = afterProfit,
  }
  return decision
end

-- The warning the window shows while a buy is past the limits, in the player's language.
function BOL.Text(over)
  if type(over) ~= "table" then return "" end
  local money, lines = GC.Util.FormatMoney, {}
  if over.units > 0 and positive(over.dearest) then
    lines[#lines + 1] = (GC.L["%d past your limit, the dearest at %s."]):format(over.units, money(over.dearest))
  end
  -- Past the budget, by the share of the wallet, by the gold one buy may take, or by both: each line
  -- only for the limit the buy goes past, in the words Settings uses for it ("In one buy, take at most").
  if over.walletPast and positive(over.gold) and positive(over.share)
      and over.spend > math.floor(over.gold * over.share) then
    lines[#lines + 1] = (GC.L["This buy spends %s of your gold. One buy may take %s of it."]):format(
      percent(over.spend, over.gold, true), percent(over.share, 1))
  end
  if over.walletPast and positive(over.cap) and over.spend > over.cap then
    lines[#lines + 1] = (GC.L["This buy costs %s. One buy may take %s."]):format(money(over.spend), money(over.cap))
  end
  if positive(over.ahValue) and type(over.profit) == "number" then
    lines[#lines + 1] = (GC.L["Sold at the AH value of %s, the %d make %s."]):format(
      money(over.ahValue), over.quantity, (over.profit >= 0 and "+" or "") .. money(over.profit))
  end
  if positive(over.after) and type(over.afterProfit) == "number" then
    lines[#lines + 1] = (GC.L["After this buy the next listing is %s. Posted a copper under it, the %d make %s."])
      :format(money(over.after), over.quantity, (over.afterProfit >= 0 and "+" or "") .. money(over.afterProfit))
  end
  return table.concat(lines, " ")
end

-- Whether the window shows the warning: while a buy is past the limits, and for a single lot only
-- once its first click has asked (FirstClick).
function BOL.Shown(decision)
  local over = type(decision) == "table" and decision.over
  return type(over) == "table" and (not over.lot or over.warned == true)
end

-- A single lot's "Buy anyway" (one PlaceBid, no quote step to stop at): its first click only
-- warns, and answers true; the next one buys. A new decision starts over.
function BOL.FirstClick(decision)
  local over = type(decision) == "table" and decision.over
  if type(over) ~= "table" or not over.lot or over.warned then return false end
  over.warned = true
  return true
end

-- Whether the DEALS key or the mouse wheel may press the window's main button over `decision`:
-- never while the buy is past the limits. That buy is the player's own click.
function BOL.KeyMayPress(decision)
  return not (type(decision) == "table" and decision.over ~= nil)
end
