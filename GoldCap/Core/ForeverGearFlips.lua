local _, GC = ...

-- WoW: Forever only: GoldCap_Camelot.toc loads this file and GoldCap.toc does not, so nothing here
-- runs on retail, and every shared caller asks `if GC.ForeverGearFlips` first. goldcap.gg's gear
-- flips strategy (GCF1's G, GC.Data.ForeverGear and ForeverGearRule) buys a blue or purple piece
-- whose lot is at or under its buy line and at or over 5% of its usual price, whatever the suffix,
-- one piece of an item at a time; posts it for 24 hours, the day it bought it at that day's post price
-- or under a cheaper copy of it (PostUnder), and each later day at a price for the lots up then, never
-- under what gives the piece's money back (Even); and once the piece has been held `holdDays` days,
-- sells it at market, at a loss if need be, but never under 5% of its usual price nor for less than a
-- vendor pays for it. This file is that rule as the addon plays it:
--   * the screen of the gear loop's browse (UI/SniperGearLoop_Camelot.lua's marketFor, Sighting);
--   * what the Items board's row and its Check make (Profit, on a 24-hour post's deposit, never on
--     a vendor price nobody knows);
--   * the record of the piece a character bought from such a row, and whether a piece is held;
--   * SELL's price, duration and days held for a recorded piece (ForPosition, Core/SellPositions.lua):
--     a piece with no record is SELL's as any other.
--
-- Saved in GoldCapDB.foreverGearFlips, reached through GC.ForeverScan.Root() and created on the
-- first write (no DEFAULTS entry, no Init), so a retail save never gains the key:
--   { v = 1, chars = { ["Name-Realm"] = { [itemID] = { at, post, holdDays, top, paid } } } }
-- `at` is when the buy went through, `post` the price its Check named, on the silver grid, `holdDays`
-- the day's hold. `top`, the strategy's post price of that day, and `paid`, what the piece cost, come
-- together or not at all: a record without them (one from before 0.60.0, or of a piece with other
-- keys, whose lots SELL does not read) is posted at `post` for its whole hold. A record is kept
-- KEEP_DAYS after its buy, is pruned past that at the next write, and ends at the ledger's first sale
-- of the item by that character after `at` (Sold, from Core/Ledger.lua's inbox scan). At most
-- MAX_PER_CHAR are kept a character, the oldest going first.
-- SELL prices the piece by it all its life (at market once past the hold); it holds the item
-- against a second buy only for its hold and KEEP_EXTRA_DAYS more.
-- A save with a newer `v` is a shape this build does not know: nothing reads it and nothing writes
-- to it.
--
-- Held is this character's alone, and counts too much rather than too little: a record within its
-- hold and KEEP_EXTRA_DAYS more (past that a piece that left some other way, sold to a vendor,
-- traded or destroyed, frees the item), or
-- any unit of the item in the bags or the bank (the bank place of GoldCapDB.holdings too while the
-- bank has not been opened this session, as the client counts a bank only from its opening), up on
-- the auction house (the SELL tab's owned list once it has been read this session, else the
-- auctions place), in the mail place, or bought this session from any row. Another character's
-- pieces are not counted, nor the warband bank.
GC.ForeverGearFlips = GC.ForeverGearFlips or {}
local M = GC.ForeverGearFlips

M.VERSION = 1
M.DAY = 86400
-- The least a lot may cost, a share of the usual price: the site's engine buys nothing under it.
M.FLOOR_PCT = 5
-- A gear flip posts for 24 hours: index 3 of Forever's 2, 8 and 24 hours.
M.DURATION_INDEX = 3
-- One 24-hour post's deposit, in 8-hour deposits (GC.ForeverItemMarket.Deposit, 20% of the vendor
-- price). Measured on a Forever save: 284 eight-hour posts put up about 20% of the vendor price and
-- the one 24-hour post 60% (1194c on a vendor price of 1991c).
M.DEPOSIT_SCALE = 3
-- A record holds the item against a second buy for its hold and this many days more, for a piece
-- still on its way back or still up; past that only a piece really there holds it.
M.KEEP_EXTRA_DAYS = 2
-- A piece posted under another copy of it (PostUnder) has to make this share of its lot's price, or
-- the player's minimum when that is more: a thinner one does not cover the copies that go lower still.
M.UNDER_MARGIN = 0.10
-- A record is kept this many days after its buy, the life of the mail the piece came in: SELL prices
-- a piece still unsold by it, at market, until then.
M.KEEP_DAYS = 30
M.MAX_PER_CHAR = 200

local function finite(v)
  return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function whole(v)
  return finite(v) and v == math.floor(v) and v > 0
end

local function days(v)
  return finite(v) and v == math.floor(v) and v >= 0
end

-- "Name-Realm" with both parts (Core/HoldingsRecord.lua's rule): a bare "Name" is no character.
local function isKey(char)
  return type(char) == "string" and char:match("^[^%-]+%-.+$") ~= nil
end

-- What the client is asked, through fields a spec replaces.

-- The character at the keyboard, kept once the client names its realm: a session is one character.
local charSeen
function M.Char()
  if charSeen then return charSeen end
  local ctx = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
  local char = type(ctx) == "table" and ctx.char or nil
  if isKey(char) then charSeen = char end
  return char
end

-- Units of the item in this character's bags and bank (Services/CraftClient.lua's count, which
-- asks C_Item.GetItemCount with the bank; Forever has no mail stock of its own there).
function M.CountOf(itemID)
  local CC = GC.CraftClient
  return CC and CC.CountOf and CC.CountOf(itemID) or 0
end

-- What a vendor pays for one, the deposit's base: the kept answer (GC.ForeverValue), else the
-- client's own (C_Item.GetItemInfo's sell price, kept once it answers; for an item it does not hold
-- yet it answers nothing and loads it). nil while neither knows. SELL's bound reads it.
function M.VendorUnit(itemID)
  local value = GC.ForeverValue
  return value and value.VendorUnit and value.VendorUnit(itemID) or nil
end

-- The same, for a buy: only the price the client gave this session (GC.ForeverValue's
-- ConfirmedVendorUnit), never one kept from before a hotfix. Asks the client as VendorUnit does,
-- unless `ask == false`. nil until it answers; the second answer says whether it has.
function M.ConfirmedVendorUnit(itemID, ask)
  local value = GC.ForeverValue
  if not (value and value.ConfirmedVendorUnit) then return nil, false end
  return value.ConfirmedVendorUnit(itemID, ask)
end

--- The least a lot of an item whose usual price is `usual` may cost: 5% of it, rounded up.
function M.Floor(usual)
  return math.ceil(usual * M.FLOOR_PCT / 100)
end

--- A post price on an item auction's grid, whole silver, rounded up (GC.Flips.SilverUp).
function M.PostGrid(post)
  return GC.Flips.SilverUp(post, false)
end

--- What a piece is posted at with another copy of it up at `other`: `post`, or one step of the grid
--- under the copy when it asks less. `other` nil: none is up.
function M.PostUnder(post, other)
  if not whole(other) or other >= post then return post end
  return GC.Flips.SilverUp(math.max(0, other - GC.Flips.PriceStep(false)), false)
end

--- One 24-hour post's deposit for an item a vendor pays `vendor` for: 0 without a vendor price.
function M.Deposit(vendor)
  return M.DEPOSIT_SCALE * GC.ForeverItemMarket.Deposit(vendor)
end

--- What a piece bought at `unit` makes posted at `post` (on the grid): after the 5% cut, less the
--- lot and one 24-hour deposit.
function M.Profit(post, unit, deposit)
  return math.floor(post * 95 / 100) - unit - (deposit or 0)
end

--- The least a piece bought at `paid` is posted at within its hold: what gives that back after the 5%
--- cut, on the silver grid, rounded up.
function M.Even(paid)
  return M.PostGrid(math.ceil(paid * 100 / 95))
end

--- The least SELL asks for a piece posted at `post` once it has been held its hold: 5% of its usual
--- price, read back from the post (95% of it, as the record keeps no usual price), and, when what a
--- vendor pays for one (`vendor`) is known, the least price whose sale beats the vendor after the 5%
--- cut and one 24-hour deposit, if that is more; on the silver grid, rounded up.
function M.SellBound(post, vendor)
  local bound = M.PostGrid(math.ceil(post * M.FLOOR_PCT / 95))
  if whole(vendor) then
    bound = math.max(bound, M.PostGrid(math.ceil((vendor + M.Deposit(vendor)) * 100 / 95)))
  end
  return bound
end

--- An item's rule today: { usual, buy, floor, post (on the grid), holdDays }, or nil when G does not
--- list it.
function M.Rule(itemID)
  local D = GC.Data
  local item = D and D.ForeverGear and D.ForeverGear(itemID) or nil
  local rule = item and D.ForeverGearRule and D.ForeverGearRule() or nil
  if not rule then return nil end
  return { usual = item.usual, buy = item.buy, floor = M.Floor(item.usual), post = M.PostGrid(item.post),
    holdDays = rule.holdDays }
end

-- The whole save while this file may use its key: nil on retail (no root) and over a newer save.
local function rootOf()
  local root = GC.ForeverScan and GC.ForeverScan.Root and GC.ForeverScan.Root()
  if type(root) ~= "table" then return nil end
  local s = root.foreverGearFlips
  if type(s) == "table" and type(s.v) == "number" and s.v > M.VERSION then return nil end
  return root
end

-- The save, when there is one to use: created with `create`, else nil while there is none.
local function store(create)
  local root = rootOf()
  if not root then return nil end
  local s = root.foreverGearFlips
  if type(s) ~= "table" or s.v ~= M.VERSION then
    if not create then return nil end
    s = { v = M.VERSION, chars = {} }
    root.foreverGearFlips = s
  end
  if type(s.chars) ~= "table" then s.chars = {} end
  return s
end

local function live(rec, now)
  return type(rec) == "table" and finite(rec.at) and days(rec.holdDays) and now - rec.at < M.KEEP_DAYS * M.DAY
end

-- Records older than KEEP_DAYS go, a character with none left goes, and a character keeps its
-- newest MAX_PER_CHAR.
local function prune(s, now)
  for char, items in pairs(s.chars) do
    local kept = {}
    if type(items) == "table" then
      for itemID, rec in pairs(items) do
        if live(rec, now) then kept[#kept + 1] = { itemID = itemID, at = rec.at } else items[itemID] = nil end
      end
    end
    if #kept == 0 then
      s.chars[char] = nil
    elseif #kept > M.MAX_PER_CHAR then
      table.sort(kept, function(a, b) return a.at < b.at end)
      for i = 1, #kept - M.MAX_PER_CHAR do items[kept[i].itemID] = nil end
    end
  end
end

--- `char` bought a piece of `itemID` at `now`, to post at `post` (on the silver grid) and hold
--- `holdDays` days. `top` (on the grid, `post` or more) and `paid`: the strategy's own post and what the
--- piece cost, kept only when both are right. True when it is written.
function M.Record(char, itemID, post, holdDays, now, top, paid)
  if not isKey(char) or not whole(itemID) or not whole(post) or post % 100 ~= 0 or not days(holdDays)
      or not finite(now) then
    return false
  end
  local s = store(true)
  if not s then return false end
  local items = s.chars[char]
  if type(items) ~= "table" then
    items = {}
    s.chars[char] = items
  end
  if not (whole(top) and top % 100 == 0 and top >= post and whole(paid)) then top, paid = nil, nil end
  items[itemID] = { at = now, post = post, holdDays = holdDays, top = top, paid = paid }
  prune(s, now)
  return true
end

--- `char`'s record of `itemID` at `now`, while it is kept (KEEP_DAYS): { at, post, holdDays, top, paid },
--- or nil.
function M.Live(char, itemID, now)
  if not isKey(char) or not finite(now) then return nil end
  local s = store(false)
  local items = s and s.chars[char]
  local rec = type(items) == "table" and items[itemID] or nil
  if not live(rec, now) then return nil end
  return { at = rec.at, post = rec.post, holdDays = rec.holdDays, top = rec.top, paid = rec.paid }
end

-- This session's buys, by item: { n, at }. A session is one character.
local session = {}

--- A buy went through (UI/SniperFrame.lua's recordPurchaseFacts): `qty` units of `deal.itemID` at
--- `now`, on the character `context` names. Counted as held this session whatever row it came from;
--- a gear flip row's (`deal.forever` "gearflip") is recorded with its post, the price its Check named,
--- its hold, and, where the Check read every copy of the piece, the strategy's post and what it cost
--- (UI/SniperFrame.lua's _LotPurchaseDeal).
function M.Bought(context, deal, qty, now)
  if type(deal) ~= "table" or not whole(deal.itemID) or not whole(qty) then return end
  now = finite(now) and now or time()
  local b = session[deal.itemID] or { n = 0 }
  b.n, b.at = b.n + qty, now
  session[deal.itemID] = b
  if deal.forever == "gearflip" and type(context) == "table" then
    M.Record(context.char, deal.itemID, deal.postUnit, deal.holdDays, now, deal.topUnit, deal.unitPrice)
  end
end

--- The ledger read a sale of `itemID` at `at` in the mailbox of the character `context` names
--- (Core/Ledger.lua): a piece bought before it is gone.
function M.Sold(itemID, at, context)
  if not whole(itemID) or not finite(at) then return end
  local b = session[itemID]
  if b and at >= b.at then session[itemID] = nil end
  local char = type(context) == "table" and context.char or nil
  if not isKey(char) then return end
  local s = store(false)
  local items = s and s.chars[char]
  local rec = type(items) == "table" and items[itemID] or nil
  if type(rec) == "table" and finite(rec.at) and at >= rec.at then
    items[itemID] = nil
    if next(items) == nil then s.chars[char] = nil end
  end
end

-- `char`'s units of `itemID` in a place of GoldCapDB.holdings (Core/HoldingsRecord.lua): 0 for a
-- place never read, and for a store a newer GoldCap wrote.
local function placeCount(char, place, itemID)
  local root = GC.ForeverScan and GC.ForeverScan.Root and GC.ForeverScan.Root()
  local s = type(root) == "table" and root.holdings or nil
  if type(s) ~= "table" or (tonumber(s.v) or 0) > 1 or type(s.chars) ~= "table" then return 0 end
  local c = isKey(char) and s.chars[char] or nil
  local reading = type(c) == "table" and c[place] or nil
  local n = type(reading) == "table" and type(reading.items) == "table" and reading.items[itemID] or nil
  return whole(n) and n or 0
end

--- The units of `itemID` this character holds: the bags and the bank, the lots up on the auction
--- house, the mail and this session's buys.
function M.Physical(char, itemID)
  local n = M.CountOf(itemID) or 0
  -- The client counts the bank only once it has been opened this session (Core/HoldingsRecord.lua's
  -- bankOpened); till then its last reading stands in.
  local HR = GC.HoldingsRecord
  if not (type(HR) == "table" and HR.bankOpened) then n = n + placeCount(char, "bank", itemID) end
  local state = GC.SellState
  if type(state) == "table" and state.ownedRead and GC.Holdings then
    n = n + (GC.Holdings.Listed(state.ownedLots)[itemID] or 0)
  else
    n = n + placeCount(char, "auctions", itemID)
  end
  n = n + placeCount(char, "mail", itemID)
  local b = session[itemID]
  return n + (b and b.n or 0)
end

--- Whether `char` holds a piece of `itemID` at `now`: a record within its hold and KEEP_EXTRA_DAYS
--- more, or any unit (Physical).
function M.Held(char, itemID, now)
  local rec = M.Live(char, itemID, now)
  if rec and now - rec.at < (rec.holdDays + M.KEEP_EXTRA_DAYS) * M.DAY then return true end
  return M.Physical(char, itemID) > 0
end

--- Held, for the character at the keyboard, now.
function M.HeldNow(itemID)
  return M.Held(M.Char(), itemID, time())
end

--- The gear loop's screen of a key of `itemID` whose cheapest lot is `unit`: nil when G does not
--- list the item, the lot is outside its window, or nobody knows what a vendor pays for it (the item
--- is judged as before); false when G lists it and a piece is held (the screen ends there); else the
--- sighting, { kind = "gearflip", usual, buy, floor, post, deposit, holdDays }, any suffix and no
--- version read. The deposit is on the vendor price the client gave this session (ConfirmedVendorUnit),
--- asked for only once the lot is in the window: until it answers, no sighting, and a second answer,
--- true, says the client was asked.
function M.Sighting(itemID, unit, now)
  local rule = M.Rule(itemID)
  if not rule then return nil end
  if M.Held(M.Char(), itemID, now or time()) then return false end
  if not (whole(unit) and unit >= rule.floor and unit <= rule.buy) then return nil end
  local vendor, answered = M.ConfirmedVendorUnit(itemID)
  if not whole(vendor) then return nil, answered == false end
  return { kind = "gearflip", usual = rule.usual, buy = rule.buy, floor = rule.floor, post = rule.post,
    deposit = M.Deposit(vendor), holdDays = rule.holdDays }
end

--- SELL's gear flip for a position (Core/SellPositions.lua's decoratePosition, handed it by
--- Services/Sell/Compose.lua): nil without G, and unless this character has a kept record of the
--- item, bought from a gear flip row. { post, named, holdDays, at, days, pastHold, bound, durationIndex },
--- all the record's: `post`, the most it is posted at, on the silver grid; its hold, its buy and the
--- whole days since; `bound`, the least SELL asks under a cheaper lot: past the hold SellBound, on the
--- vendor price known now, within it what gives the money back (Even), or nil for a record that keeps
--- no cost, which stays at its post. `named`: the price its Check named, when SELL is to post at that
--- one and not weigh the lots: the day it was bought, and within the hold while no read of its lots is
--- in hand (`empty`: the auction house answered that there are none).
function M.ForPosition(position, now, empty)
  if type(position) ~= "table" or not whole(position.itemID) or not finite(now) then return nil end
  if type(position.positionKey) == "string" and position.positionKey:find("^commodity:") then return nil end
  -- Without G the feature is silent, here as on the board: the piece is SELL's as any other's, and
  -- its record stays for a payload that carries G again. A G with no item today still prices it.
  local D = GC.Data
  if not (D and D.ForeverGearRule and D.ForeverGearRule()) then return nil end
  local rec = M.Live(M.Char(), position.itemID, now)
  if not rec then return nil end
  local held = math.max(0, now - rec.at)
  local pastHold = held >= rec.holdDays * M.DAY
  local post, bound, named = rec.top or rec.post, nil, nil
  if pastHold then
    bound = M.SellBound(post, M.VendorUnit(position.itemID))
  elseif rec.paid then
    bound = math.min(M.Even(rec.paid), post)
  end
  if rec.top and not pastHold and (held < M.DAY or type(position.levels) ~= "table" and not empty) then
    named = rec.post
  end
  return { post = post, named = named, holdDays = rec.holdDays, at = rec.at, days = math.floor(held / M.DAY),
    pastHold = pastHold, bound = bound, durationIndex = M.DURATION_INDEX }
end
