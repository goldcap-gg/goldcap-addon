local _, GC = ...

-- Sniper fast loop, phase 1 (design doc §5 Board): the pure verdict-label and sort-order
-- rules the board renders by, split out of UI/SniperFrame.lua so they are testable without a
-- frame -- that file is at its 200-local ceiling (see the addon's engineering notes). Tier pills
-- (HOT/GOOD/WATCH/SUSPECT) are gone from what the player reads; Core/DealMath.lua's tiers
-- keep existing internally (the discovery-time pre-screen still uses them), never rendered
-- on a row again once a verdict exists.
GC.BoardRows = {}

local BUCKET_RANK = { CAP = 0, SAFE = 1, BUY = 1, GOLD = 2, GROUP = 2.5, WATCH = 3, PENDING = 4, UNVERIFIED = 5 }

-- SAFE only once the live Check actually approved it; anything else WITH a verdict is a
-- refusal. Without a verdict there are two different states, and conflating them was a lie:
-- PENDING means this exact row is queued for a live look (the drill queue) or sits inside the
-- verify walk's own window, and UNVERIFIED means nothing is looking at it right now. The board
-- used to promise "checking…" on every unverified row, including the ones far below the window
-- that no pass would reach for minutes.
--
-- Live price caps, addon task 6: CAP outranks every other bucket, including SAFE -- a listing
-- at or under the PLAYER'S OWN price is not merely a good market deal, it is exactly what they
-- asked to be told about, so it leads the board regardless of how a commodity cap deal's own
-- `buyable` field reads (GC.Caps.DecideCommodity sets both `cap` and `buyable`; checking `cap`
-- first keeps it out of the plain SAFE bucket it would otherwise also qualify for).
--
-- GOLD is a Check the wallet limit ALONE refused (SniperDecision.Evaluate's `needsGold`): every
-- other gate passed, so it is a deal the character cannot pay for yet, not a bad one -- ranked
-- under the buys and over the refusals. Owner report 2026-09-24: with no gold on the character
-- every row went to Hidden and the market read as having no deals.
--
-- GROUP is a deal from a group the player follows on goldcap.gg (owner, 2026-10-25: DEALS is for
-- deals, and the groups' rows sat over every one of them at 0% and a dash). It is a deal like any
-- other, measured and ranked by its profit: a commodity's, whose live book was read, under the
-- buys and over the refusals; a realm lot's with the realm rows, whose sale speed nothing measured
-- either (Rank).
--
-- BUY is a lot the Check found worth buying (`unverified`: WATCH with a candidate, the shape the
-- buy window arms Buy on) whose resale IS measured: a WoW: Forever "vendor" lot, which the vendor
-- pays exactly, a Forever "market" lot priced against its version's sales with a known pace
-- (`perDay`), or a Forever "gearflip" lot, which goldcap.gg's gear flips strategy measured. It reads
-- and ranks like SAFE. A retail realm lot carries none of these and stays WATCH.
function GC.BoardRows.Bucket(verdict, pending)
  if verdict and verdict.cap then return verdict.followed and "GROUP" or "CAP" end
  if verdict and verdict.buyable then return "SAFE" end
  if verdict and verdict.needsGold then return "GOLD" end
  if verdict and verdict.unverified and (verdict.forever == "vendor" or verdict.forever == "gearflip"
      or (verdict.forever == "market" and type(verdict.perDay) == "number" and verdict.perDay > 0)) then
    return "BUY"
  end
  if verdict then return "WATCH" end
  if pending then return "PENDING" end
  return "UNVERIFIED"
end

-- The bucket as a plain ascending number, so a header-click sort can order by it directly
-- instead of keeping a second copy of this ordering.
function GC.BoardRows.Rank(verdict, pending)
  local bucket = GC.BoardRows.Bucket(verdict, pending)
  if bucket == "GROUP" and not verdict.buyable then return BUCKET_RANK.WATCH end
  return BUCKET_RANK[bucket]
end

-- Whether the verdict is a buy: SAFE, BUY, the player's own price, or a followed group's buy. The
-- board's Buy button, the deal bell and AUTO's "deals" all ask this.
function GC.BoardRows.IsBuy(verdict)
  local bucket = GC.BoardRows.Bucket(verdict)
  return bucket == "SAFE" or bucket == "BUY" or bucket == "CAP" or (bucket == "GROUP" and verdict.buyable == true)
end

-- The answer a row keeps its place by while it waits for the next one: a buy, or a deal only the wallet
-- limit held. A price that moves takes the row's answer off it until the next Check, seconds later.
-- Ranked by no answer, the row fell under every checked one and climbed back, and a full scan, which
-- moves dozens of prices, shook the whole list (owner, 2026-12-28). Not a refusal: at a new price it is
-- a new question. Nor the player's own price: whether the new one is still under it, the Check says.
function GC.BoardRows.LastBuy(last)
  if not last or last.cap then return nil end
  return (last.needsGold or GC.BoardRows.IsBuy(last)) and last or nil
end

-- The profit a row is ordered by: its Check's (Figures). While it waits for the next Check, the last
-- one's: discovery's estimate runs far over what a Check finds, and ordered by it a row shot to the top
-- and dropped back. A lot that got cheaper since is a new find and goes up at once, by as much as the
-- estimate rose (`est`, what it was at that Check); one that got dearer stands still until its answer.
function GC.BoardRows.OrderProfit(deal, verdict, last)
  local _, _, profit = GC.BoardRows.Figures(deal, verdict)
  local kept = not verdict and GC.BoardRows.LastBuy(last) or nil
  if kept and type(kept.stressProfit) == "number" and type(kept.est) == "number" then
    return kept.stressProfit + math.max(0, profit - kept.est)
  end
  return profit
end

-- What the row's verdict cell says. SHORT, deliberately: it is one column on a row, and the
-- refusal sentence that used to be painted into it (WATCH <reason>) ran straight across the
-- discount and price columns beside it. The sentence has two places with room for it -- the
-- row tooltip and the check dialog -- and Reason below is where both get it.
--
-- Takes no deal: the label is entirely a function of the verdict now. The falling marker it
-- used to append is the trend column's own job (it prints the actual figure, in red), and a
-- second copy of that fact in a cell this narrow cost more than it said.
function GC.BoardRows.Label(verdict, pending)
  local bucket = GC.BoardRows.Bucket(verdict, pending)
  -- A group the player follows on goldcap.gg: its deal price, not one the player typed. The
  -- group's name is on the item cell, as an alert group's is. GROUP fits the chip's eleven
  -- characters in every language.
  if bucket == "GROUP" then return GC.L["GROUP"] end
  if bucket == "CAP" then
    return GC.L["YOUR PRICE"]
  elseif bucket == "SAFE" or bucket == "BUY" then
    -- GC.Util.FormatGoldFloor, not FormatMoney: this cell is a fixed width and FormatMoney's
    -- gold+silver form ("61g35s") is two units, wide enough to clip. Gold only, floored.
    return (GC.L["SAFE +%s"]):format(GC.Util.FormatGoldFloor(verdict.stressProfit or 0))
  elseif bucket == "GOLD" then
    -- The gold the character must hold, rounded up (GC.Util.FormatGoldCeil -- the same figure the
    -- pane and the tooltip print). The short form: the cell holds eleven characters ("SAFE
    -- +9999g"), and at a 5% wallet share a 600g buy already needs 12,000g.
    return (GC.L["needs %s"]):format(GC.Util.FormatGoldCeil(verdict.needsGold, true))
  elseif bucket == "WATCH" then
    -- AVOID gets its own word when the live verdict actually said AVOID -- everything else
    -- non-buyable (WATCH itself, Gone, any other refusal status) keeps the WATCH label. Bucket
    -- and sort are unchanged: both statuses are still the one non-buyable bucket, this only
    -- changes which word the cell prints.
    if verdict and verdict.status == "AVOID" then
      return GC.L["AVOID"]
    end
    return GC.L["WATCH"]
  elseif bucket == "PENDING" then
    return "…"
  end
  return "-"
end

-- The refusal in words, for the surfaces that can hold a sentence. nil whenever there is
-- nothing to explain: no verdict yet, or a verdict that said yes.
function GC.BoardRows.Reason(verdict)
  if not verdict or verdict.buyable then return nil end
  return verdict.reason
end

-- The refusal in a few words ("price went up"), for the line under the name where the board draws no
-- VERDICT column. nil for a reason with no short form, and for any answer but a refusal.
function GC.BoardRows.Short(verdict)
  if not verdict or GC.BoardRows.Bucket(verdict) ~= "WATCH" or verdict.unverified or not verdict.code then return nil end
  return GC.SniperDecision.ReasonShort(verdict.code)
end

local function isCount(v)
  return type(v) == "number" and v == math.floor(v) and v > 0
end

-- What the row's quantity, total and profit cells show: qty, total, profit, and whether a live
-- Check measured them. A browse result carries the cheapest price and the total count, never how
-- many are listed at that price, so discovery's figures put every suggested unit at the floor.
-- In game 2026-10-17 Glossy Stone read x85 for +2584g while its Check found one stone at the
-- floor and bought it for +22g58s. Once a Check has walked the book, its plan is what the row
-- says: what it would buy, what that costs, what selling it makes. A refusal that still planned
-- a buy (a profit under the minimum) carries its plan too. Before that, estProfit: the
-- stress-exit projection the board already sorted by, not the market-value one. A YOUR PRICE row
-- keeps its own figures, which its cap decision took from the levels it buys.
function GC.BoardRows.Figures(deal, verdict)
  if verdict and not verdict.cap and isCount(verdict.quantity)
      and isCount(verdict.entryTotal) and type(verdict.stressProfit) == "number" then
    return verdict.quantity, verdict.entryTotal, verdict.stressProfit, true
  end
  local qty = deal.qty or 1
  return qty, deal.capTotal or (deal.unitPrice or 0) * qty, deal.estProfit or deal.profit or 0, false
end

-- How the profit cell reads. "estimate" until anything has looked at the row live: muted, like a
-- watched row's figures, which are estimates too. "refused" for a row the live check turned down,
-- dimmer, the way the check panel shows a refused figure. "measured" for the rest, which the
-- caller colours by sign: a buy the check approved, one only the wallet limit stopped, a realm lot
-- it found, a YOUR PRICE row.
function GC.BoardRows.ProfitTone(deal, verdict)
  if deal and deal.cap then return "measured" end
  if not verdict then return "estimate" end
  if verdict.buyable or verdict.needsGold or verdict.unverified or verdict.cap then return "measured" end
  return "refused"
end

-- Board sort order: CAP, SAFE and BUY, a deal that needs gold, a followed group's commodity deal, WATCH (a
-- group's realm lot with it), pending, then everything else, by
-- the profit the row shows (Figures) descending within each bucket. Pins are partitioned ahead of
-- this by the caller (renderList), unchanged.
--
-- `lastA`, `lastB`: the answer a row last had, for one that waits for the next (LastBuy, OrderProfit).
function GC.BoardRows.Compare(dealA, verdictA, pendingA, dealB, verdictB, pendingB, lastA, lastB)
  local ra = GC.BoardRows.Rank(verdictA or GC.BoardRows.LastBuy(lastA), pendingA)
  local rb = GC.BoardRows.Rank(verdictB or GC.BoardRows.LastBuy(lastB), pendingB)
  if ra ~= rb then return ra < rb end
  return GC.BoardRows.OrderProfit(dealA, verdictA, lastA) > GC.BoardRows.OrderProfit(dealB, verdictB, lastB)
end
