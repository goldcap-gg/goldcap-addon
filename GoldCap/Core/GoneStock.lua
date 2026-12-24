local _, GC = ...

-- Purchases no place holds any more stop counting as stock on their own. A player who buys to
-- disenchant, use or vendor (2026-12-21: a thousand purchases a night through another addon) has
-- every one of them booked from its "Auction won" mail, and nothing ever told GoldCap they were
-- gone: SELL listed them for good and every login and render walked them. The site already writes such
-- stock off its own books (apps/api/src/lib/ledgerHoldings/reconcile.ts in wow-auction), and this is
-- that rule, for this character's own batches.
--
-- An item's open units are short when the bags, the mailbox, the bank and the auctions together hold
-- fewer of them. Short is judged twice, at least three days apart, and the second time the bags and
-- the mailbox have been read again at least an auction's length after the first: a lot that expires
-- comes back by mail, and one that sells is reconciled from that same mailbox. Then the smaller of
-- the two shortfalls is written off, the oldest units first, those of a suffix in the bags last.
-- Whenever it is unsure, it waits.
--
-- Where this differs from the site: the site sees only uploads, so it waits for every place to be
-- read again after the purchase. This client is the witness itself. Nothing enters the bank while it
-- is closed, and while it is open every bag change reads it again (GC.HoldingsRecord.OnBags), so the
-- bank's last full reading holds today whatever its age. For the same reason a bank never read is
-- empty of whatever was bought after the client first found it unread: no visit since, or there would
-- be a reading (a player who deleted the saved variables, or never opens the bank, otherwise waited
-- for good). The mailbox is not like that (mail arrives on its own) and must be read after the newest
-- purchase; the bags are read on every change. The auctions' last reading counts what it shows and is
-- not required (only SELL reads it, Services/Sell/Owned.lua): a lot posted through another addon ends
-- within an auction's length, sold (its mail settles the units) or back in the mail, and a lot that
-- comes back passes the bags at the mailbox, where the visit's judgement finds it held and forgets
-- the first. An item any reading puts on another character, in the warband or a guild bank, or in a
-- mail this character sent, is not judged at all.
--
-- Store: GC.db.goneStock = { v = 1, chars = { ["Name-Realm"] = { [itemID] = { at, short } } },
-- bankUnread = { ["Name-Realm"] = at } }: the first judgement of each item still short, and when the
-- client first found each character's bank unread. Decide is pure; Run reads the stores and writes.
GC.GoneStock = GC.GoneStock or {}
local G = GC.GoneStock

local VERSION = 1
G.RULES = { gapSeconds = 3 * 86400, auctionSeconds = 48 * 3600 }
-- The places counted, in the order a wait names the first one missing.
local PLACES = { "bags", "mail", "bank" }

local function count(p, itemID)
  local n = type(p) == "table" and type(p.items) == "table" and p.items[itemID] or 0
  return type(n) == "number" and n > 0 and n or 0
end

local function readAt(p)
  return type(p) == "table" and type(p.at) == "number" and p.at or nil
end

--- The verdict on each item with open units or a first judgement, as { [itemID] = { verdict, why,
--- short, amount } }. `verdict`: "wait" (a place unread, partly read or read too early; the first
--- judgement stays), "clear" (held, or seen elsewhere; it goes), "first" (short, judged now), "keep"
--- (short again, too soon to write off) or "write_off" (`amount` units). Pure.
--- input = { now, open = { [itemID] = { units, newest, oldest } }, readings = { bags, mail, bank,
---   auctions }, elsewhere = { [itemID] = true }, state = { [itemID] = { at, short } }, bankUnreadSince }
function G.Decide(input)
  local now, rules = input.now, G.RULES
  local open, readings = input.open or {}, input.readings or {}
  local elsewhere, state = input.elsewhere or {}, input.state or {}
  local out = {}
  local items = {}
  for itemID in pairs(open) do items[itemID] = true end
  for itemID in pairs(state) do items[itemID] = true end
  for itemID in pairs(items) do
    local o = open[itemID]
    local units = o and o.units or 0
    local first = state[itemID]
    local function put(verdict, why, short, amount)
      out[itemID] = { verdict = verdict, why = why, short = short or 0, amount = amount or 0 }
    end
    if units <= 0 then
      put("clear", "no_open")
    elseif elsewhere[itemID] then
      put("clear", "elsewhere")
    else
      local blocked
      for _, place in ipairs(PLACES) do
        local p = readings[place]
        if type(p) ~= "table" then
          -- Bought after the bank was first found unread: never in it (above).
          local since = input.bankUnreadSince
          if not (place == "bank" and type(since) == "number" and (o.oldest or 0) > since) then
            blocked = "unread:" .. place
          end
        elseif p.full ~= true then
          blocked = "partial:" .. place
        elseif place ~= "bank" and (readAt(p) or 0) < (o.newest or 0) then
          blocked = "stale:" .. place
        end
        if blocked then break end
      end
      local auctions = readings.auctions
      if not blocked and type(auctions) == "table" and auctions.full ~= true then blocked = "partial:auctions" end
      if blocked then
        put("wait", blocked)
      else
        local held = count(readings.bags, itemID) + count(readings.mail, itemID)
          + count(readings.bank, itemID) + count(auctions, itemID)
        local short = units - held
        if short <= 0 then
          put("clear", "held")
        elseif type(first) ~= "table" or type(first.at) ~= "number" then
          put("first", "first", short)
        elseif now - first.at < rules.gapSeconds then
          put("keep", "gap", short)
        else
          local after = first.at + rules.auctionSeconds
          if (readAt(readings.mail) or 0) <= after then
            put("keep", "before_auction_end:mail", short)
          elseif (readAt(readings.bags) or 0) <= after then
            put("keep", "before_auction_end:bags", short)
          else
            local was = type(first.short) == "number" and first.short or short
            put("write_off", "second", short, math.min(was, short))
          end
        end
      end
    end
  end
  return out
end

local function store()
  local db = GC.db
  if type(db) ~= "table" then return nil end
  local s = db.goneStock
  if type(s) ~= "table" or (tonumber(s.v) or 0) ~= VERSION or type(s.chars) ~= "table" then
    s = { v = VERSION, chars = {} }
    db.goneStock = s
  end
  if type(s.bankUnread) ~= "table" then s.bankUnread = {} end
  return s
end

--- Judges the character at the keyboard's open purchases and writes off what is gone (above).
--- Returns the units written off. A moment after the mailbox's last word and once after login
--- (Core/Init.lua); does nothing while the character, its region or the stores are unknown.
function G.Run(now)
  local ctx = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
  local A, HR = GC.Acquisitions, GC.HoldingsRecord
  if type(now) ~= "number" or type(ctx) ~= "table" or type(ctx.char) ~= "string" or ctx.char == ""
      or type(ctx.region) ~= "string" or not (A and A.GetActive and A.WriteOff)
      or not (HR and HR.Places and HR.ElsewhereItems) then
    return 0
  end
  local s = store()
  if not s then return 0 end
  local readings = HR.Places(ctx.char) or {}
  if type(readings.bank) == "table" then
    s.bankUnread[ctx.char] = nil
  elseif type(s.bankUnread[ctx.char]) ~= "number" then
    s.bankUnread[ctx.char] = now
  end
  local open = {}
  local active = A.GetActive(ctx)
  for _, batch in ipairs(active) do
    local at = tonumber(batch.acquiredAt) or 0
    local o = open[batch.itemID] or { units = 0, newest = at, oldest = at }
    o.units = o.units + batch.remainingQty
    if at > o.newest then o.newest = at end
    if at < o.oldest then o.oldest = at end
    open[batch.itemID] = o
  end
  local all = s.chars
  local state = type(all[ctx.char]) == "table" and all[ctx.char] or {}
  local decisions = G.Decide({ now = now, open = open, readings = readings,
    elsewhere = HR.ElsewhereItems(ctx.char, ctx.region), state = state,
    bankUnreadSince = s.bankUnread[ctx.char] })
  local written = 0
  for itemID, d in pairs(decisions) do
    if d.verdict == "first" then
      state[itemID] = { at = now, short = d.short }
    elseif d.verdict == "clear" then
      state[itemID] = nil
    elseif d.verdict == "write_off" then
      local inHand = count(readings.bags, itemID) > 0 and HR.BagKeys and HR.BagKeys(itemID) or nil
      written = written + A.WriteOff(itemID, d.amount, now, ctx, active, inHand)
      state[itemID] = nil
    end
  end
  all[ctx.char] = next(state) ~= nil and state or nil
  if written > 0 and GC.Print and GC.L then
    GC.Print((GC.L["stopped counting %d units as stock: no character of yours holds them any more"]):format(written))
  end
  return written
end
