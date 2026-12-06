local _, GC = ...

GC.Util = {}

--- One guarded client call: its first answer (false kept as false), or nil when `fn` is not a
--- function or raises. The one copy for every file that reads the client so (the code review,
--- 2026-10-27).
function GC.Util.Ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, value = pcall(fn, ...)
  if ok then return value end
  return nil
end

--- An item's name, or nil while nobody can say it yet: the client's, else the one the client said
--- earlier this session, else (WoW: Forever) the one the full scan kept (Core/ForeverNames.lua).
--- With none, the client is asked to load the item, once every ITEM_NAME_ASK_AGAIN seconds an item.
--- The client keeps about two thousand names and lets the rest go, and a scan loads thousands
--- (measured 2026-11-16, Core/ForeverNames.lua): a name the client had a minute ago can be gone
--- now. Seen in the game 2026-11-22: the BLACKWATER board's names came and went, and a sold-out
--- Magic Resistance Potion read "Item 9036" on MY LOTS while the save held its name.
GC.Util.ITEM_NAME_ASK_AGAIN = 5
local saidNames, nameAsked = {}, {}
local function keptNames()
  local N = GC.ForeverNames
  local locale = type(_G.GetLocale) == "function" and _G.GetLocale() or nil
  local store = N and N.Store and locale and N.Store(GC.db, locale, false) or nil
  return store and store.names or nil
end
function GC.Util.ItemName(itemID)
  if type(itemID) ~= "number" then return nil end
  local api = _G.C_Item
  local name = api and GC.Util.Ask(api.GetItemNameByID, itemID) or nil
  if type(name) == "string" and name ~= "" then
    saidNames[itemID] = name
    local kept = keptNames()
    if kept then kept[itemID] = name end
    return name
  end
  name = saidNames[itemID]
  if not name then
    local kept = keptNames()
    name = kept and kept[itemID] or nil
  end
  if name then return name end
  local now = type(_G.GetTime) == "function" and _G.GetTime() or 0
  local at = nameAsked[itemID]
  if api and (at == nil or now - at >= GC.Util.ITEM_NAME_ASK_AGAIN) then
    nameAsked[itemID] = now
    GC.Util.Ask(api.RequestLoadItemDataByID, itemID)
  end
  return nil
end

--- Whether the client says the mailbox is open now (C_PlayerInteractionManager's
--- IsInteractingWithNpcOfType(Enum.PlayerInteractionType.MailInfo), in both games): true or false,
--- nil where it cannot say. Walking from the mailbox straight to an auctioneer can shut it with no
--- MAIL_CLOSED (in game 2026-09-23), so whoever acts on the mail events asks this too, and decides
--- what an unknown answer means (Core/MailStock.lua's IsOpenNow, UI/MailAltsFrame.lua, the Deals
--- board's mail pause in UI/SniperFrame.lua). Here, not in Core/MailStock.lua, because the Deals
--- board runs in WoW: Forever too, which does not load that file.
-- Where the cursor is now, for GC.Util.CursorStill to compare against later. The keys that move a
-- frame down a list (UI/SniperFrame.lua's MovePick, UI/Sell/Keys.lua's Dock.MoveKey) mark it: the
-- client sends a row OnEnter and OnLeave when the list slides under a cursor that has not moved,
-- and that is the keys scrolling, not the player pointing. nil where the client has no cursor.
function GC.Util.CursorMark()
  local at = _G.GetCursorPosition
  if not at then return nil end
  local x, y = at()
  return { x, y }
end

-- Whether the cursor is still where `mark` (GC.Util.CursorMark) found it.
function GC.Util.CursorStill(mark)
  local at = _G.GetCursorPosition
  if not (mark and at) then return false end
  local x, y = at()
  return x == mark[1] and y == mark[2]
end

function GC.Util.MailboxOpen()
  local manager, kinds = _G.C_PlayerInteractionManager, _G.Enum and _G.Enum.PlayerInteractionType
  if not (type(manager) == "table" and type(kinds) == "table" and kinds.MailInfo ~= nil) then return nil end
  local open = GC.Util.Ask(manager.IsInteractingWithNpcOfType, kinds.MailInfo)
  if type(open) ~= "boolean" then return nil end
  return open
end

-- WoW's string.format converts a %d/%i/%x/%c argument to a 32-bit integer and raises "integer
-- overflow attempting to store N" for anything outside +-2^31 (2,147,483,647 copper is about
-- 214,748g, and retail prices pass that routinely) -- a 1.5M-gold Forever troll listing crashed
-- a live scan on exactly this (Core/ForeverFold.lua's Encode). busted's own Lua has no such
-- ceiling, which is how it shipped behind a green suite; spec/support/wow_format.lua's shim is
-- what makes a spec able to catch it. %.0f has no ceiling either: it prints the same digits as
-- %d for any integer up to 2^53, the largest a Lua double still represents exactly -- more than
-- enough for any amount of copper this addon ever handles. Every %d/%i/%x whose argument can be
-- a copper amount, a price, a total, a deposit, or any other sum that can pass 214,748g goes
-- through this, not a bare string.format; counts, levels, percentages and indexes stay on %d,
-- since none of those can reach that range.
function GC.Util.IntText(n)
  return ("%.0f"):format(n)
end

function GC.Util.ApplyDefaults(dst, src)
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then dst[k] = {} end
      GC.Util.ApplyDefaults(dst[k], v)
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
end

-- A slash command's first word and the rest of the line, both trimmed. The word is returned as
-- typed; GC.OnSlash lowercases it to find the handler, and the rest goes to the handler untouched
-- (`/gc mount 12g 50s`, `/gc weights STR 1 STA 0.5`).
function GC.Util.SlashArgs(msg)
  if type(msg) ~= "string" then return "", "" end
  local cmd, rest = msg:match("^%s*(%S*)%s*(.-)%s*$")
  return cmd or "", rest or ""
end

function GC.Util.FormatAge(seconds)
  if seconds < 3600 then return "<1h" end
  if seconds < 48 * 3600 then return math.floor(seconds / 3600) .. "h" end
  return math.floor(seconds / 86400) .. "d"
end

-- Money with coin icons, in every client. Retail's global GetCoinTextureString renders this
-- today, so it is tried first -- byte-identical output there is the whole point. When it is
-- gone (WoW: Forever, probed 2026-09-24, where calling it throws), C_CurrencyInfo carries the
-- same texture-icon string; when neither exists this formats the same "12[g] 34[s] 56[c]"
-- shape itself. Every caller in the addon goes through here -- spec/coin_text_spec.lua fails
-- on a bare call.
local ICON = {
  g = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t",
  s = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
  c = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t",
}
-- The same three coins, for a caller that lays an amount out itself (the Sell tab's figures).
GC.Util.COIN = ICON

-- A whole number grouped in thousands with the player's own separator: "98,470", and "98.470" in
-- a German client. The client's BreakUpLargeNumbers (both games) where it exists, a plain comma
-- grouping where it does not, which is the spec suite.
function GC.Util.Grouped(n)
  n = math.floor(n + 0.5)
  local fn = _G.BreakUpLargeNumbers
  if type(fn) == "function" then
    local ok, text = pcall(fn, n)
    if ok and text ~= nil then return tostring(text) end
  end
  local text, found = GC.Util.IntText(n), 1
  while found > 0 do text, found = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2") end
  return text
end

-- Sales a day. Under ten the decimal carries the decision -- 3.5 a day against 3 -- so it
-- stays; from ten up it is noise, and "29728.0" is the figure this replaced. Decided on the
-- rounded figure, so 9.96 prints "10" rather than "10.0".
function GC.Util.PerDay(n)
  local tenths = ("%.1f"):format(n)
  if tonumber(tenths) < 10 then return tenths end
  return GC.Util.Grouped(n)
end

-- How often one listing of an item sells (GC.Data.SellChance), in words: the full line for the
-- tooltip and SELL, `short` for a DEALS row. nil unless a whole percent 0..100: a missing figure
-- means too few listings ended to say, and is never shown as 0%.
function GC.Util.SellChanceText(pct, short)
  if type(pct) ~= "number" or pct ~= math.floor(pct) or pct < 0 or pct > 100 then return nil end
  return (short and GC.L["%d%% of listings sell"] or GC.L["Sells from %d%% of listings"]):format(pct)
end

local function coinTextFallback(copper)
  -- Round first, sign the ROUNDED magnitude: a value that rounds to zero (e.g. -0.4) prints
  -- "0<copper icon>", never "-0<copper icon>".
  local magnitude = math.floor(math.abs(copper) + 0.5)
  local sign = (copper < 0 and magnitude > 0) and "-" or ""
  local gold = math.floor(magnitude / 10000)
  local silver = math.floor((magnitude % 10000) / 100)
  local rest = magnitude % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = GC.Util.IntText(gold) .. ICON.g end
  if silver > 0 then parts[#parts + 1] = ("%d%s"):format(silver, ICON.s) end
  if rest > 0 or #parts == 0 then parts[#parts + 1] = ("%d%s"):format(rest, ICON.c) end
  return sign .. table.concat(parts, " ")
end

function GC.Util.CoinText(copper)
  if type(_G.GetCoinTextureString) == "function" then return _G.GetCoinTextureString(copper) end
  local ci = _G.C_CurrencyInfo
  if ci and type(ci.GetCoinTextureString) == "function" then return ci.GetCoinTextureString(copper) end
  return coinTextFallback(copper)
end

-- Money as the game writes it, in its own coins, gold grouped in thousands (owner, 2026-10-09):
-- "2,450[g] 50[s]". From a thousand gold up the silver is dropped: it is noise there. Copper only
-- under a gold, where it is most of the figure. The Sell and BUY tabs' figures (each says what a
-- missing amount reads as itself). Never in a box that cuts its text: a FontString cuts an icon
-- escape mid-escape. Gold goes through GC.Util.Grouped, never %d: WoW's own string.format raises
-- "integer overflow" past +-2^31 copper (about 214,748g); silver is bounded 0-99 by the mod.
function GC.Util.Money(copper)
  if copper < 0 then return "-" .. GC.Util.Money(-copper) end
  if copper >= 10000 then
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local text = GC.Util.Grouped(gold) .. ICON.g
    if silver == 0 or gold >= 1000 then return text end
    return text .. (" %d"):format(silver) .. ICON.s
  end
  return GC.Util.CoinText(copper)
end

-- `text` in `color` ({ r, g, b }, 0-1) as an inline escape: part of one FontString lit, where
-- there is no region of its own to SetTextColor.
function GC.Util.Colored(color, text)
  return ("|cff%02x%02x%02x%s|r"):format(
    math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5), math.floor(color[3] * 255 + 0.5), text)
end

-- Compact gold display: whole gold past 100g, gold+silver below it, a coin-icon string
-- under a gold. Moved here (Sniper fast loop, phase 1) from UI/SniperFrame.lua's own
-- formatColumnAmount so Core/BoardRows.lua can format a verdict label without a WoW frame --
-- the sub-gold case goes through GC.Util.CoinText above, so a caller without the client
-- (this addon's own spec suite) still gets a string back, exactly as every
-- UI/SniperFrame.lua spec already does.
local GOLD_COMPACT_THRESHOLD = 100 * 10000 -- 100g in copper
function GC.Util.FormatMoney(copper)
  if copper < 0 then return "-" .. GC.Util.FormatMoney(-copper) end
  if copper >= GOLD_COMPACT_THRESHOLD then
    return GC.Util.IntText(math.floor(copper / 10000)) .. "g"
  end
  if copper >= 10000 then
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    if silver == 0 then return ("%dg"):format(gold) end
    return ("%dg%02ds"):format(gold, silver)
  end
  return GC.Util.CoinText(copper)
end

-- Whole gold, whole silver or whole copper: a context with room for ONE unit, never two, and no
-- coin icon (a plain string, for a FontString cell rather than a coin-texture readout). Sniper's
-- SAFE board label is the reason this exists -- FormatMoney's "61g35s" is two units wide, and the
-- 72px verdict cell it renders into clips it. Floors rather than rounds, same rule as
-- FormatAge/FormatElapsed above: a figure that rounds up promises gold the trade didn't clear.
-- The copper tier is WoW: Forever's (below).
function GC.Util.FormatGoldFloor(copper)
  if copper < 0 then return "-" .. GC.Util.FormatGoldFloor(-copper) end
  if copper >= 10000 then
    return GC.Util.IntText(math.floor(copper / 10000)) .. "g"
  end
  -- WoW: Forever's economy is copper: "SAFE +0s" on a 25c buy said nothing. Retail never gets
  -- here with a SAFE -- its profit floor is 1g (SniperDecision's normalizeConfig).
  if copper >= 100 then return ("%ds"):format(math.floor(copper / 100)) end
  return ("%dc"):format(math.floor(copper))
end

-- The gold a character must hold, rounded UP to whole gold: a figure that rounds down promises a
-- buy for less than the wallet limit lets through, and a player who fetches exactly that much is
-- refused anyway. The one formatter for it -- the Sniper's needs-gold cell, the check pane's
-- figure, caption and status line and the row tooltip all print the same figure through here.
-- `short` is for the cell, whose eleven characters cannot hold six digits: from 10,000g it counts
-- the same rounded-up gold in thousands, rounded up again, the way players write gold.
-- Under 1g, rounded up to the silver, then to the copper, as FormatGoldFloor steps down: WoW:
-- Forever's economy is copper, and "needs 1g" sent a character off for many times the few
-- silver a buy needed. Under 100g, gold and silver, rounded up to the silver: a Gold Ore buy that
-- needed 2g 24s read "needs 3g" (owner, WoW: Forever 2026-11-06), a third more than it takes.
function GC.Util.FormatGoldCeil(copper, short)
  if copper <= 9900 then
    if copper >= 100 then return ("%ds"):format(math.ceil(copper / 100)) end
    return ("%dc"):format(math.max(1, math.ceil(copper)))
  end
  if copper < 1000000 then
    local silver = math.ceil(copper / 100)
    local gold, rest = math.floor(silver / 100), silver % 100
    if rest == 0 then return ("%dg"):format(gold) end
    return ("%dg %ds"):format(gold, rest)
  end
  local gold = math.max(1, math.ceil(copper / 10000))
  if short and gold >= 10000 then return GC.Util.IntText(math.ceil(gold / 1000)) .. "k" end
  return GC.Util.IntText(gold) .. "g"
end

local MONEY_UNIT = { g = 10000, s = 100, c = 1 }

-- An amount as a player would type it back: "12g 50s", "1s 40c", "91c". Plain letters, never coin
-- icons: this is what goes INTO a box, and an icon escape is not something anybody can edit.
-- GC.Util.ParseMoney reads it back.
function GC.Util.PlainMoney(copper)
  copper = math.max(0, math.floor(tonumber(copper) or 0))
  local g, s, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
  local parts = {}
  if g > 0 then parts[#parts + 1] = GC.Util.IntText(g) .. "g" end
  if s > 0 then parts[#parts + 1] = s .. "s" end
  if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
  return table.concat(parts, " ")
end

-- "12g 50s", "12g50s", "3s 20c", "90" (a bare number is gold, "0.5" half of one). nil for anything
-- else, and for zero: a price of nothing is not a price. Every price box in the addon reads
-- through this one (BUY's cap box, Road to 40's mount cost).
function GC.Util.ParseMoney(text)
  if type(text) ~= "string" then return nil end
  text = text:lower():gsub("%s+", "")
  if text == "" then return nil end
  local bare = text:match("^(%d+%.?%d*)$")
  if bare then
    local copper = math.floor(tonumber(bare) * 10000 + 0.5)
    return copper > 0 and copper or nil
  end
  local total, rest, seen = 0, text, {}
  while rest ~= "" do
    local num, unit, tail = rest:match("^(%d+)([gsc])(.*)$")
    if not num or seen[unit] then return nil end
    seen[unit] = true
    total = total + tonumber(num) * MONEY_UNIT[unit]
    rest = tail
  end
  return total > 0 and total or nil
end

local function finitePositive(value)
  return type(value) == "number" and value == value
    and value ~= math.huge and value ~= -math.huge and value > 0
end

-- How long the shelf lasts at the rate the market is clearing it, for the tooltip's depth
-- line. Floors to whole days the way FormatAge does, so a number the player reads never
-- rounds up into a promise the market has not made. Past 99 days the figure stops carrying
-- information -- "400d" and "99d+" say the same thing to a seller, and the short one does
-- not stretch the tooltip. nil means the question has no answer, either because nothing is
-- listed or because there are no sales to divide by; the caller then prints the stock alone
-- rather than inventing a rate.
function GC.Util.FormatSupplyDays(qty, soldPerDay)
  if not finitePositive(qty) or not finitePositive(soldPerDay) then return nil end
  local days = qty / soldPerDay
  if days < 1 then return "<1d" end
  local whole = math.floor(days)
  if whole > 99 then return "99d+" end
  return whole .. "d"
end

-- How long ago, for a figure the player is reading while deciding. FormatAge above answers
-- a coarser question ("is my whole snapshot stale") and collapses everything under an hour
-- to "<1h" -- which is exactly the resolution that matters on a live check. The Sniper's
-- check panel printed a raw "3384s" instead; this is what it should have been saying.
--
-- Floors at every step: a freshness figure that rounds UP claims the data is older than it
-- is, which is harmless, while rounding down would claim it is fresher, which is not.
local function elapsed(seconds)
  if type(seconds) ~= "number" or seconds ~= seconds
      or seconds == math.huge or seconds == -math.huge or seconds < 0 then return nil end
  if seconds < 60 then return math.floor(seconds), "s" end
  if seconds < 3600 then return math.floor(seconds / 60), "m" end
  if seconds < 48 * 3600 then return math.floor(seconds / 3600), "h" end
  return math.floor(seconds / 86400), "d"
end

function GC.Util.FormatElapsed(seconds)
  local n, unit = elapsed(seconds)
  return n and n .. unit or nil
end

-- The unit letters of FormatElapsed, as the player's language writes them.
-- @localised-keys: literals in this table ARE GC.L keys, looked up in FormatElapsedWords.
local ELAPSED_UNIT = {
  s = "%ds", m = "%dm", h = "%dh", d = "%dd",
}

-- FormatElapsed's figure for a translated sentence ("last live price %s ago"): "3m" there is
-- English in eleven languages (final review m10, plan 3c). English reads exactly the same.
function GC.Util.FormatElapsedWords(seconds)
  local n, unit = elapsed(seconds)
  if not n then return nil end
  local key = ELAPSED_UNIT[unit]
  return ((GC.L and GC.L[key]) or key):format(n)
end

-- A count, in the width a panel cell actually has. Small numbers stay exact because they
-- carry the decision -- three sales a day is the difference between a trade and a trap --
-- while a region-wide commodity's turnover does not: the check panel was printing
-- "856146.0", where both the trailing .0 and the last five digits were noise.
function GC.Util.FormatCount(value)
  if type(value) ~= "number" or value ~= value
      or value == math.huge or value == -math.huge or value < 0 then return nil end
  if value < 1000 then return tostring(math.floor(value + 0.5)) end
  if value < 1000000 then
    local thousands = value / 1000
    if thousands < 10 then return ("%.1fk"):format(math.floor(thousands * 10) / 10) end
    return math.floor(thousands + 0.5) .. "k"
  end
  local millions = value / 1000000
  if millions < 10 then return ("%.1fM"):format(math.floor(millions * 10) / 10) end
  return math.floor(millions + 0.5) .. "M"
end

-- ---------------------------------------------------------------------------
-- The throttled message system's "ready" flag, with an expiry.
--
-- C_AuctionHouse.IsThrottledMessageSystemReady() is false for a beat after every throttled
-- request, and every sender in this addon waited for it to turn true again -- or for
-- AUCTION_HOUSE_THROTTLED_SYSTEM_READY, which is the same fact as an event. Observed on a live
-- client (2026-09-14): the flag stayed false for minutes with nothing of ours in flight,
-- Blizzard's own Browse answering searches the whole time, and the ready event never came.
-- The Sell tab sat at "PRICING…", the Deals scan never started. Blizzard's own UI never
-- consults the flag: a message sent while the system is busy is queued by the client
-- (AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED) and goes out when the slot frees.
--
-- So the flag is honoured for as long as a real request could still be pending, and no longer:
-- once it has been false for THROTTLE_STUCK_SECONDS the addon stops trusting it and paces
-- itself instead. A true flag clears the clock, so the ordinary beat-after-a-query case is
-- untouched, and so does the auction house answering anybody (RestartThrottleClock): a run of
-- posts is the flag false for seconds on end with nothing stuck.
--
-- ASKING and SPENDING are two calls, and that split is the fix for what shipped first. The
-- permit used to be handed out by ThrottleReady() itself, which meant it was spent by whoever
-- ASKED -- and every consumer here asks twice before it sends (the Sniper's ticker asks, then
-- the pre-warm it calls asks again 0 seconds into the window it just restarted and is told no),
-- while the one permit was global, so the consumer that happened to ask first starved the
-- other outright: the Sniper's arbiter runs immediately before the Sell tab's walk on every
-- ready event, and the Sell tab never got through. ThrottleReady() is now a pure read that
-- anybody may ask as often as they like, and ClaimThrottleSend(who) is what the code about to
-- call a Send*/Query* API asks -- once, per send, and fairly: one forced send per consumer per
-- window, never two within THROTTLE_CLAIM_SPACING of each other.
-- ---------------------------------------------------------------------------
GC.Util.THROTTLE_STUCK_SECONDS = 5
-- The shortest gap between two forced sends from DIFFERENT consumers. Without it the Sniper
-- and the Sell tab would both fire the instant the window opened, which is precisely the
-- back-to-back traffic the pacing exists to avoid.
GC.Util.THROTTLE_CLAIM_SPACING = 1
GC.Util.throttleStats = { queued = 0, dropped = 0, ready = 0, forced = 0 }
local notReadySince
local claimedAt = {} -- who -> when that consumer last forced a send under a stuck flag
local lastClaimAt    -- when ANY consumer last did

-- Timeline for `/gc board`: the last TRACE_CAP things the request slot and the Auto loop did,
-- with the client clock. Only what a human reading "why did it wait" needs -- a few entries
-- per second at most, never per tick.
local TRACE_CAP = 60
local trace = {}
function GC.Util.Trace(tag)
  local now = (GetTime or time)()
  trace[#trace + 1] = { at = now, tag = tag }
  if #trace > TRACE_CAP then table.remove(trace, 1) end
end
function GC.Util.TraceDump(n)
  n = n or TRACE_CAP
  local out = {}
  local first = math.max(1, #trace - n + 1)
  local base = trace[first] and trace[first].at or 0
  for i = first, #trace do
    out[#out + 1] = ("%6.2f %s"):format(trace[i].at - base, trace[i].tag)
  end
  return out
end

-- A pure read: whether a send is permitted right now. No side effect of any kind, so a
-- predicate can be asked at four ticks a second, by two consumers, without anybody's turn
-- being consumed by the asking.
function GC.Util.ThrottleReady()
  if not (C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady) then return false end
  if C_AuctionHouse.IsThrottledMessageSystemReady() then
    notReadySince = nil
    return true
  end
  local now = (GetTime or time)()
  if not notReadySince then
    notReadySince = now
    GC.Util.Trace("throttle: flag false, stuck clock started")
  end
  return (now - notReadySince) >= GC.Util.THROTTLE_STUCK_SECONDS
end

-- Asked by the code that is about to call a Send*/Query* API, and by nothing else. With the
-- flag true this is the flag, and nothing is paced. With the flag stuck it hands `who` one
-- forced send per THROTTLE_STUCK_SECONDS window, spaced at least THROTTLE_CLAIM_SPACING from
-- anybody else's -- so the Sniper's board and the Sell tab's pricing walk both keep moving on a
-- client whose flag has stopped meaning anything, instead of one of them taking every window.
function GC.Util.ClaimThrottleSend(who)
  if not (C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady) then return false end
  if C_AuctionHouse.IsThrottledMessageSystemReady() then
    notReadySince = nil
    return true
  end
  local now = (GetTime or time)()
  if not notReadySince then
    notReadySince = now
    GC.Util.Trace("throttle: flag false, stuck clock started")
  end
  if now - notReadySince < GC.Util.THROTTLE_STUCK_SECONDS then return false end
  if lastClaimAt and (now - lastClaimAt) < GC.Util.THROTTLE_CLAIM_SPACING then return false end
  who = who or "?"
  local mine = claimedAt[who]
  if mine and (now - mine) < GC.Util.THROTTLE_STUCK_SECONDS then return false end
  claimedAt[who], lastClaimAt = now, now
  GC.Util.throttleStats.forced = GC.Util.throttleStats.forced + 1
  GC.Util.Trace("throttle: forced send granted to " .. who .. " after " .. string.format("%.1f", now - notReadySince) .. "s stuck")
  return true
end

-- Event bookkeeping (Core/Init.lua routes the three events here): how the client has been
-- treating our messages, for `/gc sell`.
function GC.Util.NoteThrottleEvent(event)
  local stats = GC.Util.throttleStats
  if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" then stats.queued = stats.queued + 1
  elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then stats.dropped = stats.dropped + 1
  elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then stats.ready = stats.ready + 1; notReadySince = nil
  end
  GC.Util.Trace("event: " .. tostring(event):gsub("AUCTION_HOUSE_THROTTLED_", ""))
end

-- The stuck clock starts over whenever the auction house shows it is working, not stuck: a post or
-- a cancel sent (the Sell tab, after its call), an auction created or cancelled, whoever's (Core/Init.lua),
-- and the auction house opened. A run of posts holds the flag false for as long as the run lasts,
-- each press queued behind the one before, and the clock ran straight through it: the owner's
-- journal (2026-12-05) has a price check forced out 5.1 s into a run, at a creation, into the
-- client's queue, which holds one message, and the next press throwing it away. Twice. The clock
-- also ran on across closing and reopening the auction house, so a visit's first queries went out
-- forced, into the queue, over Blizzard's own.
function GC.Util.RestartThrottleClock(why)
  if notReadySince then GC.Util.Trace("throttle: stuck clock restarted, " .. tostring(why)) end
  notReadySince = nil
end

-- For the Sell journal: "1" while the flag is true, otherwise "0/" and how long it has read false
-- ("0/-" before anything has read it false). A pure read, like ThrottleReady.
function GC.Util.ThrottleState()
  if not (C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady) then return "-" end
  if C_AuctionHouse.IsThrottledMessageSystemReady() then return "1" end
  if not notReadySince then return "0/-" end
  return ("0/%.1f"):format((GetTime or time)() - notReadySince)
end

-- One count of every auction-house query the addon sends, whoever sends it: the searches (drills,
-- the player's Check, the Sell walk, BUY's reads), browse pages, keys and cap batches,
-- QueryOwnedAuctions and ReplicateItems, each noted under its sender's name where it goes out.
-- A rolling minute, for /gc board and the slot rules. It refuses nothing: the server paces us
-- (measured: about 130 a minute for the first minutes, then about 60), and the player's own sends
-- are counted like any other.
local SEND_WINDOW_SECONDS = 60
local sends = {} -- { at, who }, oldest first

local function pruneSends(now)
  local keep = 1
  while sends[keep] and now - sends[keep].at >= SEND_WINDOW_SECONDS do keep = keep + 1 end
  if keep > 1 then
    local kept = {}
    for i = keep, #sends do kept[#kept + 1] = sends[i] end
    sends = kept
  end
end

function GC.Util.NoteSend(who, now)
  now = now or (GetTime or time)()
  pruneSends(now)
  sends[#sends + 1] = { at = now, who = who or "?" }
end

-- How many queries went out in the last minute, and how many of them each sender's.
function GC.Util.SendsPerMinute(now)
  pruneSends(now or (GetTime or time)())
  local byWho = {}
  for _, send in ipairs(sends) do byWho[send.who] = (byWho[send.who] or 0) + 1 end
  return #sends, byWho
end

-- The same, in a line: "57/min (pass 30, search 12, keys 15)".
function GC.Util.SendsLine(now)
  local total, byWho = GC.Util.SendsPerMinute(now)
  local parts = {}
  for who, n in pairs(byWho) do parts[#parts + 1] = who .. " " .. n end
  table.sort(parts)
  return ("%d/min (%s)"):format(total, table.concat(parts, ", "))
end

-- Test seam: forget the not-ready clock and every consumer's claim with it.
function GC.Util._ResetThrottleClock()
  notReadySince, lastClaimAt = nil, nil
  for who in pairs(claimedAt) do claimedAt[who] = nil end
end

-- ---------------------------------------------------------------------------
-- The client's own words for what went wrong.
--
-- Blizzard's strings break paragraphs with |n, and every line that shows them here is one line
-- tall: word wrap off, so the second paragraph would draw over the first or not at all. Nil for
-- nothing worth saying, so a caller can fall back to its own sentence with `or`.
-- ---------------------------------------------------------------------------
function GC.Util.ClientLine(text)
  if type(text) ~= "string" then return nil end
  text = text:gsub("|n", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if text == "" then return nil end
  return text
end

-- ---------------------------------------------------------------------------
-- Text for a widget the CLIENT's font draws: a MenuUtil menu, a tooltip, the chat frame, a
-- Blizzard template, a Theme.Label (UI/Theme.lua's ClientFont routes those). The client's
-- faces miss glyphs GoldCap's own faces have, and a missing glyph draws as an empty box. GoldCap's
-- own are the bundled Fira faces (Fira Mono has · → ▲ ▼; Fira Sans and Fira Sans Condensed have ·
-- → and no triangles, so their text goes through GC.Util.ClientText).
--
-- Seen in game, 2026-10-01, Russian client: the BUY list menu read "• Quick list [] 2 lines
-- [] pasted" -- the bullet drawn, every middle dot a box. What the faces hold was then read
-- from the client's own font cache (Fonts/<id>.slug, its code point table), not guessed:
--   FRIZQT___CYR (menus, tooltips and labels on a Russian client): no U+00B7 ·, U+2192 →,
--     U+2212 −, U+2248 ≈, U+25B2 ▲, U+25BC ▼, U+25BE ▾, U+25B8 ▸ or U+21B3 ↳.
--   FRIZQT__ (the same widgets on every Latin client): has · − ≈; none of → ▲ ▼ ▾ ▸ ↳.
--   Both have • — – … × « » „ “ ” ’ ¿, which therefore pass untouched.
-- The chat face (ARIALN) and the Chinese tooltip faces are not in that cache and could not be
-- read; what reaches them is respelled the same way rather than trusted.
--
-- So: a middle dot BETWEEN SPACES is a separator and becomes ", ". One inside a word is left
-- alone -- that is how Chinese writes a transliterated name, and the Chinese faces have it. The
-- arrow becomes "->", and the triangles -- GoldCap only writes them in front of a percentage --
-- "+" and "-" (TriangleText below, which GoldCap's own Fira faces use on its own: they hold · and
-- →). − ≈ ▾ ▸ ↳ are no longer in GoldCap's text at all (spec/client_text_spec.lua's glyph
-- inventory keeps it that way), so they need no entry here.
-- ---------------------------------------------------------------------------
local TRIANGLE_GLYPHS = {
  { "\226\150\178", "+" }, -- U+25B2 ▲
  { "\226\150\188", "-" }, -- U+25BC ▼
}

--- Only the two triangles respelled ("+" and "-"), for text drawn by a face that has everything
-- else GoldCap writes: GoldCap's own Fira faces hold · → ≈ − and lack just ▲ and ▼.
function GC.Util.TriangleText(text)
  if type(text) ~= "string" or not text:find("\226", 1, true) then return text end
  for _, pair in ipairs(TRIANGLE_GLYPHS) do
    if text:find(pair[1], 1, true) then text = text:gsub(pair[1], pair[2]) end
  end
  return text
end

--- All of the respelling above, for text drawn by one of the client's own faces.
function GC.Util.ClientText(text)
  -- Every glyph handled here starts with one of these two bytes: ASCII and Cyrillic skip.
  if type(text) ~= "string" or not text:find("[\194\226]") then return text end
  text = text:gsub("%s+\194\183%s+", ", ")
  text = text:gsub("\226\134\146", "->")
  return GC.Util.TriangleText(text)
end

-- Breaks a long tooltip sentence into lines of at most `width` visible characters (default 60),
-- at spaces only. GameTooltip:AddLine's wrap flag did not hold the width on WoW: Forever: a
-- Sniper row's "Buy at or under ..." note stretched the item tooltip across the whole screen,
-- and every right-aligned line from other addons went with it. Escapes (|c...|r, |T...|t,
-- |A...|a) take no width except a texture's ~2, and a coin string's "1<silver> 83<copper>"
-- never splits between its coins. Text with no spaces (zhCN) is left as it is.
local function visibleLength(word)
  local s = word:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    :gsub("|T.-|t", "\2\2"):gsub("|A.-|a", "\2\2")
  local n = 0
  for i = 1, #s do
    local b = s:byte(i)
    if b < 0x80 or b >= 0xC0 then n = n + 1 end
  end
  return n
end

function GC.Util.WrapText(text, width)
  if type(text) ~= "string" then return text end
  width = width or 60
  local out = {}
  for paragraph in (text .. "\n"):gmatch("(.-)\n") do
    local indent = paragraph:match("^ *")
    local lines, line, len = {}, nil, #indent
    local glued = paragraph:gsub("|t (%d)", "|t\1%1")
    for raw in glued:gmatch("[^ ]+") do
      local word = raw:gsub("\1", " ")
      local wlen = visibleLength(word)
      if line and len + 1 + wlen > width then
        lines[#lines + 1] = line
        line, len = word, wlen
      elseif line then
        line, len = line .. " " .. word, len + 1 + wlen
      else
        line, len = indent .. word, len + wlen
      end
    end
    lines[#lines + 1] = line or paragraph
    out[#out + 1] = table.concat(lines, "\n")
  end
  return table.concat(out, "\n")
end

-- The Sold tab's tooltips were written against this name; one implementation, two names.
GC.Util.TooltipText = GC.Util.ClientText

-- The game's quality colours, by their hex, for a link older than the quality code (both games'
-- ITEM_QUALITY_COLORS, when the client has none).
local QUALITY_HEX = { ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5,
  ["e6cc80"] = 6, ["00ccff"] = 7 }

--- An item link's own quality, without the client's item cache: the number both games colour a
--- link by now (|cnIQ<quality>:, the owner's SavedVariables, WoW: Forever 2026-12-06), or an older
--- link's |cffRRGGBB matched to the client's quality colours. nil for a link that says neither (a
--- bare item string) or a colour no quality has.
function GC.Util.LinkQuality(link)
  if type(link) ~= "string" then return nil end
  local code = link:match("|cnIQ(%d+):")
  if code then return tonumber(code) end
  local hex = link:match("^|c%x%x(%x%x%x%x%x%x)") or link:match("|c%x%x(%x%x%x%x%x%x)|Hitem:")
  if not hex then return nil end
  hex = hex:lower()
  local colours = _G.ITEM_QUALITY_COLORS
  if type(colours) == "table" then
    for q, c in pairs(colours) do
      if type(q) == "number" and type(c) == "table" and type(c.hex) == "string" and c.hex:lower():sub(-6) == hex then
        return q
      end
    end
  end
  return QUALITY_HEX[hex]
end

--- `text` in capitals in every language the addon ships with a cased alphabet: Lua's string.upper
-- is byte-wise and leaves everything past ASCII as it was, so a capitalised button read "POST" in
-- English and "Выставить" in Russian (owner, 2026-10-09: Russian and Ukrainian in capitals too).
-- UTF-8 by its two-byte pairs: Latin-1's accented letters (é -> É), the Cyrillic of ruRU and ukUA
-- (а-я, ё, є, і, ї, ў) and ґ. CJK has no case and passes through.
function GC.Util.Upper(text)
  return (text:upper()
    :gsub("\195([\160-\182\184-\190])", function(c) return "\195" .. string.char(c:byte() - 32) end) -- not ÷
    :gsub("\208([\176-\191])", function(c) return "\208" .. string.char(c:byte() - 32) end)
    :gsub("\209([\128-\143])", function(c) return "\208" .. string.char(c:byte() + 32) end)
    :gsub("\209([\144-\159])", function(c) return "\208" .. string.char(c:byte() - 16) end)
    :gsub("\210\145", "\210\144"))
end

-- Whether a container click now would do something other than what the addon means: the cursor
-- carries something, or a spell waits for an item target (Disenchant, an enchant scroll, a vellum).
-- GetCursorInfo is nil then, and C_Container.UseContainerItem casts that spell on the item instead
-- of selling, depositing or withdrawing it: Blizzard's own bag click calls it for exactly that
-- (live Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1340-1342), and shows the sell cursor
-- over a bag item only while SpellIsTargeting() is false (same file, :1559). Every container move
-- asks it first: the Sell to vendor card's machine (UI/VendorSellCard.lua) and the bank route's
-- MoveStack (UI/BankRoute.lua). An error from either read counts as busy.
function GC.Util.CursorBusy()
  local okSpell, targeting = pcall(SpellIsTargeting)
  if not okSpell or targeting then return true end
  local ok, kind = pcall(GetCursorInfo)
  return not ok or kind ~= nil
end

-- AUCTION_HOUSE_SHOW_ERROR carries an Enum.AuctionHouseError. The default UI prints
-- AuctionHouseUtil.GetErrorText(error) for it (Blizzard_AuctionHouseFrame.lua's OnEvent), and
-- that lookup answers "" for a code it has no text for. The table lives in the auction house's
-- own load-on-demand addon, which is loaded whenever the auction house is open -- the only time
-- this event fires -- but a missing or broken one reads as "no words", never an error.
function GC.Util.AuctionHouseErrorText(code)
  local util = _G.AuctionHouseUtil
  if type(util) ~= "table" or type(util.GetErrorText) ~= "function" then return nil end
  local ok, text = pcall(util.GetErrorText, code)
  return ok and GC.Util.ClientLine(text) or nil
end
